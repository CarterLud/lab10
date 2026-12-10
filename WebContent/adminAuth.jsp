<%--
	Only administrators (customers with isAdmin = 1) may use a page that includes this.
	Include it at the very top, after jdbc.jsp. The page must also include util.jsp, directly or through header.jsp.

	- Not logged in: like auth.jsp, go to the login page and come back here afterwards.
	- Logged in, but not an administrator: show adminOnly.jsp instead of the page (HTTP 403).
	A request that asked for JSON gets {"error": ...} with 401 or 403 instead.
	Every request checks the database, so taking away isAdmin takes effect at once.
--%>
<%
	String adminUser = (String) session.getAttribute("authenticatedUser");

	if (adminUser == null) {
		if (wantsJson(request)) {
			sendJsonError(out, response, HttpServletResponse.SC_UNAUTHORIZED, "Your session has ended. Please log in again.");
			return;
		}
		session.setAttribute("loginMessage", "Please log in with an administrator account to continue.");
		// Come back here after logging in (a POST can't be repeated, so a form page goes back to itself)
		String adminReturnTo = request.getServletPath().substring(1);
		if ("GET".equalsIgnoreCase(request.getMethod()) && request.getQueryString() != null)
			adminReturnTo += "?" + request.getQueryString();
		session.setAttribute("loginRedirect", adminReturnTo);
		response.sendRedirect("login.jsp");
		return;
	}

	boolean adminAllowed = false;
	try (Connection adminConn = openConnection()) {
		adminAllowed = isAdmin(adminConn, adminUser);
	} catch (SQLException e) {
		System.err.println("Could not check whether " + adminUser + " is an administrator: " + e);
	}

	if (!adminAllowed) {
		if (wantsJson(request)) {
			sendJsonError(out, response, HttpServletResponse.SC_FORBIDDEN, "Only administrators can do that.");
			return;
		}
		response.setStatus(HttpServletResponse.SC_FORBIDDEN);
		pageContext.forward("adminOnly.jsp");
		return;
	}
%>
