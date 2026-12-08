<%
	// A logged-in customer's cart is saved in the database and comes back when they log in again, so take
	// it out of the session: whoever uses this browser next doesn't see it, or get it added to their own cart
	if (session.getAttribute("authenticatedUser") != null)
		session.removeAttribute("productList");

	// Remove the user from the session to log them out
	session.setAttribute("authenticatedUser",null);
	response.sendRedirect("index.jsp");		// Re-direct to main page
%>

