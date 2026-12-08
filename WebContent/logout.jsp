<%
	// A logged-in customer's cart is saved in the database and comes back when they log in again, so take
	// it out of the session: whoever uses this browser next doesn't see it, or get it added to their own cart
	if (session.getAttribute("authenticatedUser") != null)
		session.removeAttribute("productList");

	// Remove the user from the session to log them out
	session.setAttribute("authenticatedUser",null);

	// logout.jsp?returnTo=admin.jsp switches accounts (adminOnly.jsp): log in again, then go back to that page.
	// Only a page of this site (a plain name like admin.jsp) is accepted, so the link can't send anyone elsewhere.
	String returnTo = request.getParameter("returnTo");
	if (returnTo != null && returnTo.matches("[A-Za-z][A-Za-z0-9]*\\.jsp")) {
		session.setAttribute("loginRedirect", returnTo);
		session.setAttribute("loginMessage", "Log in with an administrator account to continue.");
		response.sendRedirect("login.jsp");
	} else
		response.sendRedirect("index.jsp");		// Re-direct to main page
%>
