<%@ page trimDirectiveWhitespaces="true" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="util.jsp" %>
<%@ include file="adminAuth.jsp" %>
<%@ include file="reportQueries.jsp" %>
<%
	// The sales report as JSON (see reportQueries.jsp). reports.jsp calls this in the background whenever
	// its filters change, e.g. reportData.jsp?period=y2019&group=month or ?period=custom&from=2019-10-01&to=2019-10-31
	java.sql.Date[] range;
	try {
		range = periodRange(request.getParameter("period"), request.getParameter("from"), request.getParameter("to"));
	} catch (IllegalArgumentException e) {
		sendJsonError(out, response, HttpServletResponse.SC_BAD_REQUEST, e.getMessage());
		return;
	}

	try (Connection conn = openConnection()) {
		sendJson(out, response, HttpServletResponse.SC_OK,
				reportJson(conn, range[0], range[1], "month".equals(request.getParameter("group"))));
	} catch (SQLException e) {
		System.err.println("Could not build the sales report: " + e);
		sendJsonError(out, response, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Couldn't load the report: " + e.getMessage());
	}
%>
