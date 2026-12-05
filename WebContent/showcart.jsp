<%@ page import="java.util.List" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Your Shopping Cart &middot; Group 42 Grocery</title>
</head>
<body>

<%@ include file="header.jsp" %>
<%
	// Get the current list of products (stored in the session by addcart.jsp; cartLines() is in util.jsp)
	List<CartLine> lines = cartLines(session);

	double total = 0;
	int itemCount = 0;
	for (CartLine line : lines) {
		total += line.subtotal();
		itemCount += line.qty;
	}
%>

<main class="page">
	<div class="page-head">
		<h1>Your shopping cart</h1>
		<p class="lede"><%= itemCount %> <%= itemCount == 1 ? "item" : "items" %> in your cart</p>
	</div>

<% if (lines.isEmpty()) { %>
	<div class="card empty">
		<div class="empty-icon"><%= icon("cart") %></div>
		<h3>Your shopping cart is empty!</h3>
		<p>Find something you like and add it to your cart.</p>
		<a class="btn btn-primary" href="listprod.jsp">Continue shopping</a>
	</div>
<% } else { %>
	<div class="split">
		<section class="card card-flush">
			<div class="table-wrap">
				<table class="table">
					<thead>
						<tr>
							<th>Product</th>
							<th class="num">Price</th>
							<th class="num">Quantity</th>
							<th class="num">Subtotal</th>
						</tr>
					</thead>
					<tbody>
					<% for (CartLine line : lines) { %>
						<tr>
							<td>
								<a href="product.jsp?id=<%= esc(line.id) %>"><%= esc(line.name) %></a>
								<span class="cell-sub">Product #<%= esc(line.id) %></span>
							</td>
							<td class="num"><%= money(line.price) %></td>
							<td class="num"><%= line.qty %></td>
							<td class="num"><%= money(line.subtotal()) %></td>
						</tr>
					<% } %>
					</tbody>
				</table>
			</div>
		</section>

		<aside class="card summary">
			<h2>Order summary</h2>
			<div class="summary-row"><span>Items</span><span><%= itemCount %></span></div>
			<div class="summary-row summary-total"><span>Order total</span><span><%= money(total) %></span></div>
			<a class="btn btn-primary btn-block" href="checkout.jsp">Check out<%= icon("arrow") %></a>
			<a class="btn btn-ghost btn-block" href="listprod.jsp">Continue shopping</a>
			<% if (navUser == null) { %>
			<p class="summary-note">You'll be asked to log in before checking out.</p>
			<% } %>
		</aside>
	</div>
<% } %>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
