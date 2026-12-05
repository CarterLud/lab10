<%
	boolean authenticated = session.getAttribute("authenticatedUser") == null ? false : true;

	if (!authenticated)
	{
		String loginMessage = "You have not been authorized to access the URL "+request.getRequestURL().toString();
        session.setAttribute("loginMessage",loginMessage);

		// Remember this page so validateLogin.jsp can send the user back here after they log in.
		// It is built from this app's own path (e.g. "checkout.jsp"), so it can't point to another site.
		String returnTo = request.getServletPath().substring(1);
		if (request.getQueryString() != null)
			returnTo += "?" + request.getQueryString();
		session.setAttribute("loginRedirect", returnTo);

		response.sendRedirect("login.jsp");
	}
%>
