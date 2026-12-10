<%@ page import="java.util.ArrayList, java.util.List" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ include file="auth.jsp" %>
<%@ include file="jdbc.jsp" %>
<%
	if (!authenticated) {
		// auth.jsp has already redirected to the login page; replace its message with a friendlier one.
		// The cart stays in the session, and validateLogin.jsp sends the user back here after logging in.
		session.setAttribute("loginMessage", "Please log in to check out. Your cart has been saved.");
		return;
	}

	String userName = (String) session.getAttribute("authenticatedUser");

	// Cart contents (cartLines() is in util.jsp)
	List<CartLine> lines = cartLines(session);
	double total = 0;
	int itemCount = 0;
	for (CartLine line : lines) {
		total += line.subtotal();
		itemCount += line.qty;
	}

	// The logged-in customer, so they can confirm who the order is for and where it ships
	boolean found = false;
	String dbError = null;
	int customerId = -1;
	String firstName = null, lastName = null, email = null, phoneNum = null, address = null,
	       city = null, state = null, postalCode = null, country = null;

	try (Connection conn = DriverManager.getConnection(url, uid, pw)) {
		PreparedStatement ps = conn.prepareStatement(
				"SELECT customerId, firstName, lastName, email, phonenum, address, city, state, postalCode, country "
				+ "FROM customer WHERE userid = ?");
		ps.setString(1, userName);
		ResultSet rs = ps.executeQuery();
		if (rs.next()) {
			found = true;
			customerId = rs.getInt("customerId");
			firstName  = rs.getString("firstName");
			lastName   = rs.getString("lastName");
			email      = rs.getString("email");
			phoneNum   = rs.getString("phonenum");
			address    = rs.getString("address");
			city       = rs.getString("city");
			state      = rs.getString("state");
			postalCode = rs.getString("postalCode");
			country    = rs.getString("country");
		}
	} catch (SQLException e) {
		dbError = e.getMessage();
	}

	List<String> shipTo = found ? formatAddress(address, city, state, postalCode, country) : new ArrayList<String>();
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Checkout &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
	<div class="page-head">
		<div class="crumbs"><a href="showcart.jsp">Cart</a> &rsaquo; Checkout</div>
		<h1>Checkout</h1>
		<p class="lede">Review your order, then place it.</p>
	</div>

<% if (dbError != null) { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><strong>We couldn't load your account.</strong><%= esc(dbError) %></div></div>
<% } else if (!found) { %>
	<div class="card empty">
		<div class="empty-icon is-error"><%= icon("alert") %></div>
		<h3>Customer not found</h3>
		<p>Your login isn't linked to a customer record, so you can't check out.</p>
		<a class="btn btn-primary" href="index.jsp">Back to home</a>
	</div>
<% } else if (lines.isEmpty()) { %>
	<div class="card empty">
		<div class="empty-icon"><%= icon("cart") %></div>
		<h3>Your shopping cart is empty!</h3>
		<p>Add some products before checking out.</p>
		<a class="btn btn-primary" href="listprod.jsp">Continue shopping</a>
	</div>
<% } else { %>
	<div class="split">
		<div class="stack-lg">
			<section class="card">
				<div class="card-head card-head-row">
					<div>
						<h2>Shipping to</h2>
						<p>Ordering as <strong><%= esc(userName) %></strong> &middot; Customer #<%= customerId %></p>
					</div>
					<a class="btn btn-ghost btn-sm" href="editCustomer.jsp"><%= icon("pencil") %>Edit</a>
				</div>
				<div class="card-body ship-to">
					<div>
						<span class="meta-label">Name and address</span>
						<address class="address">
							<%= esc(firstName) %> <%= esc(lastName) %><br>
							<% for (String line : shipTo) { %><%= esc(line) %><br><% } %>
						</address>
					</div>
					<div>
						<span class="meta-label">Contact</span>
						<div class="address">
							<%= has(email) ? esc(email) : "<span class=\"blank\">No email</span>" %><br>
							<%= has(phoneNum) ? esc(phoneNum) : "<span class=\"blank\">No phone</span>" %>
						</div>
					</div>
				</div>
				<% if (shipTo.isEmpty()) { %>
				<div class="alert alert-warning alert-inline" role="alert">
					<%= icon("alert") %>
					<div><strong>No shipping address on file.</strong><a href="editCustomer.jsp">Add your address</a> so we know where to deliver your order.</div>
				</div>
				<% } %>
			</section>

			<section class="card card-flush">
				<div class="card-head"><h2>Items</h2></div>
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
		</div>

		<aside class="card summary">
			<h2>Order summary</h2>
			<div class="summary-row"><span>Items</span><span><%= itemCount %></span></div>
			<div class="summary-row summary-total"><span>Order total</span><span><%= money(total) %></span></div>

			<%-- The order is placed for the logged-in customer; no customer id is sent with the form.
			     The button is disabled once clicked so a double-click can't submit the order twice. --%>
			<form method="post" action="order.jsp" onsubmit="this.querySelector('button').disabled = true;">
				<button class="btn btn-primary btn-block" type="submit"><%= icon("lock") %>Place order</button>
			</form>
			<a class="btn btn-ghost btn-block" href="showcart.jsp">Back to cart</a>
			<p class="summary-note">Not <%= esc(userName) %>? <a href="logout.jsp">Log out</a></p>
		</aside>
	</div>
<% } %>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
