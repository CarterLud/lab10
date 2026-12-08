<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>
<%
	String userName = (String) session.getAttribute("authenticatedUser");
%>

<main class="page">
	<section class="home-hero">
	<% if (userName != null) { %>
		<p class="eyebrow"><%= icon("user") %>Signed in as <%= esc(userName) %></p>
		<h1>Welcome back, <%= esc(userName) %>!</h1>
	<% } else { %>
		<p class="eyebrow"><%= icon("cpu") %>Welcome to Group 42 PC Parts</p>
		<h1>Pick the parts for your next PC.</h1>
	<% } %>
		<p>Browse CPUs, graphics cards, memory, storage and more, add them to your cart, and check out in seconds.</p>
		<div class="hero-actions">
			<a class="btn btn-light" href="listprod.jsp"><%= icon("bag") %>Begin shopping</a>
		<% if (userName == null) { %>
			<a class="btn btn-outline-light" href="login.jsp"><%= icon("login") %>Log in</a>
		<% } else { %>
			<a class="btn btn-outline-light" href="customer.jsp"><%= icon("user") %>My account</a>
		<% } %>
		</div>
	</section>

	<h2 class="section-title">Explore</h2>
	<div class="tile-grid">
		<a class="card tile" href="listprod.jsp">
			<span class="tile-icon"><%= icon("bag") %></span>
			<div><h3>Shop products</h3><p>Search and browse everything we sell.</p></div>
		</a>
		<a class="card tile" href="showcart.jsp">
			<span class="tile-icon amber"><%= icon("cart") %></span>
			<div>
				<h3>Shopping cart<% if (navCartCount > 0) { %> <span class="nav-count"><%= navCartCount %></span><% } %></h3>
				<p>Review your items and check out.</p>
			</div>
		</a>
		<a class="card tile" href="listorder.jsp">
			<span class="tile-icon blue"><%= icon("list") %></span>
			<div><h3>List all orders</h3><p>Every order with the products in it.</p></div>
		</a>
		<a class="card tile" href="customer.jsp">
			<span class="tile-icon purple"><%= icon("user") %></span>
			<div><h3>Customer info</h3><p>Your profile and top 5 most ordered items.</p></div>
		</a>
		<a class="card tile" href="admin.jsp">
			<span class="tile-icon teal"><%= icon("chart") %></span>
			<div><h3>Administrators</h3><p>Sales reports and charts, products and warehouse inventory.</p></div>
		</a>
	<% if (userName == null) { %>
		<a class="card tile" href="login.jsp">
			<span class="tile-icon pink"><%= icon("login") %></span>
			<div><h3>Log in</h3><p>Sign in to see your account.</p></div>
		</a>
	<% } else { %>
		<a class="card tile" href="logout.jsp">
			<span class="tile-icon pink"><%= icon("logout") %></span>
			<div><h3>Log out</h3><p>Sign out of <%= esc(userName) %>.</p></div>
		</a>
	<% } %>
	</div>

	<h2 class="section-title">Shipment testing</h2>
	<div class="tile-grid">
		<a class="card tile" href="ship.jsp?orderId=1">
			<span class="tile-icon"><%= icon("truck") %></span>
			<div><h3>Test ship order #1</h3><p>Run the shipment transaction for order 1.</p></div>
		</a>
		<a class="card tile" href="ship.jsp?orderId=3">
			<span class="tile-icon"><%= icon("truck") %></span>
			<div><h3>Test ship order #3</h3><p>Run the shipment transaction for order 3.</p></div>
		</a>
	</div>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
