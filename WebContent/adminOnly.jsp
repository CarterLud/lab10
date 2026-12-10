<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%-- Shown by adminAuth.jsp, in place of an admin page, to a customer who isn't an administrator --%>
<%
	// The admin page they asked for, to come back to after logging in as an administrator
	String deniedPath = (String) request.getAttribute("javax.servlet.forward.servlet_path");
	String deniedPage = deniedPath != null ? deniedPath.substring(1) : "admin.jsp";
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Administrators Only &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page page-narrow">
	<div class="card empty">
		<div class="empty-icon is-error"><%= icon("shield") %></div>
		<h3>Administrators only</h3>
		<p>
			You're signed in as <strong><%= esc(navUser) %></strong>, which isn't an administrator account.<br>
			Log in as an administrator to manage products, inventory and reports.
		</p>
		<a class="btn btn-primary" href="logout.jsp?returnTo=<%= esc(java.net.URLEncoder.encode(deniedPage, "UTF-8")) %>"><%= icon("login") %>Log in as an administrator</a>
		<a class="btn btn-ghost" href="index.jsp">Back to home</a>
	</div>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
