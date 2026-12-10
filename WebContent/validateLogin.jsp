<%@ page language="java" import="java.io.*,java.sql.*"%>
<%@ include file="jdbc.jsp" %>
<%@ include file="util.jsp" %>
<%
	String authenticatedUser = null;
	session = request.getSession(true);

	String previousUser = (String) session.getAttribute("authenticatedUser");

	try
	{
		authenticatedUser = validateLogin(out,request,session);
	}
	catch(IOException e)
	{	System.err.println(e); }

	if(authenticatedUser != null)
	{	// Logged in as someone else without logging out first: the cart in this session is the previous
		// customer's (already saved in their account), so don't add it to the new customer's cart
		if (previousUser != null && !previousUser.equals(authenticatedUser))
			session.removeAttribute("productList");

		// Bring back the customer's saved cart, with anything added before logging in put into it (util.jsp)
		try (Connection conn = openConnection())
		{
			restoreSavedCart(conn, session, authenticatedUser);
		}
		catch (SQLException e)
		{	System.err.println("Could not load the saved cart of " + authenticatedUser + ": " + e); }   // keep the session's cart

		// Successful login: go back to the page that asked for a login (set by auth.jsp), or the main page
		String returnTo = (String) session.getAttribute("loginRedirect");
		session.removeAttribute("loginRedirect");
		response.sendRedirect(returnTo != null ? returnTo : "index.jsp");
	}
	else
		response.sendRedirect("login.jsp");		// Failed login - redirect back to login page with a message 
%>


<%!
	String validateLogin(JspWriter out,HttpServletRequest request, HttpSession session) throws IOException
	{
		String username = request.getParameter("username");
		String password = request.getParameter("password");
		String retStr = null;

		if(username == null || password == null)
				return null;
		if((username.length() == 0) || (password.length() == 0))
				return null;

		try
		{
			getConnection();
			String sql = "SELECT * FROM customer WHERE userid = ? AND password = ?";
			PreparedStatement ps = con.prepareStatement(sql);
			ps.setString(1, username);
			ps.setString(2, password);
			ResultSet rs = ps.executeQuery();

			// rs.next() is true if the query matched a row
			if (rs.next())
				retStr = username;
		}
		catch (SQLException ex) {
			System.err.println(ex);
		}
		finally
		{
			closeConnection();
		}	
		
		if(retStr != null)
		{	session.removeAttribute("loginMessage");
			session.setAttribute("authenticatedUser",username);
		}
		else
			session.setAttribute("loginMessage","Could not connect to the system using that username/password.");

		return retStr;
	}
%>

