<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Hello World in JSP</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page page-narrow">
	<div class="card empty">
		<div class="empty-icon"><%= icon("check") %></div>
		<h3><% out.println("Hello World!"); %></h3>
		<p>Tomcat is running and compiling JSP pages.</p>
		<a class="btn btn-primary" href="index.jsp">Go to the main page</a>
	</div>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
