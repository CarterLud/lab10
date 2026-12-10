<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.ArrayList, java.util.List, java.util.Locale" %>
<%@ page import="java.text.NumberFormat, java.text.SimpleDateFormat" %>
<%@ include file="auth.jsp"%>
<%@ include file="jdbc.jsp" %>
<%!
	// One row of the "top 5 most ordered items" report
	static class TopItem {
		int productId;
		String productName;
		String category;
		String imageUrl;
		int totalQty;             // total units ordered across all of the customer's orders
		int numOrders;            // number of separate orders that included this product
		double totalSpent;        // sum of quantity * price paid
		java.sql.Timestamp lastOrdered;
	}

	// Escaped value, or a grey "Not provided" placeholder when blank
	static String orBlank(String s) {
		return has(s) ? esc(s) : "<span class=\"blank\">Not provided</span>";
	}
%>
<%
	if (!authenticated) return;   // auth.jsp has already redirected to the login page

	String userName = (String) session.getAttribute("authenticatedUser");

	// One-time message left by editCustomer.jsp after a successful update
	String flash = (String) session.getAttribute("customerMessage");
	session.removeAttribute("customerMessage");

	boolean found = false;
	String dbError = null;
	int customerId = -1;
	String firstName = null, lastName = null, email = null, phoneNum = null, address = null,
	       city = null, state = null, postalCode = null, country = null, userId = null;
	boolean emailVerified = false;
	int numOrders = 0, itemsBought = 0;
	double lifetimeSpent = 0;
	List<TopItem> topItems = new ArrayList<>();

	String profileSql = "SELECT customerId, firstName, lastName, email, phonenum, address, city, state, "
			+ "postalCode, country, userid, emailVerified FROM customer WHERE userid = ?";

	// Order totals for the stats strip
	String statsSql = "SELECT COUNT(*) AS numOrders, ISNULL(SUM(totalAmount), 0) AS totalSpent, "
			+ "(SELECT ISNULL(SUM(op.quantity), 0) FROM orderproduct op "
			+ " JOIN ordersummary o2 ON o2.orderId = op.orderId WHERE o2.customerId = ?) AS itemsBought "
			+ "FROM ordersummary WHERE customerId = ?";

	// Top 5 products this customer has ordered, ranked by total quantity over all of their orders.
	// Ties are broken by how many separate orders included the product, then by product name.
	String topSql = "SELECT TOP 5 p.productId, p.productName, p.productPrice, p.productImageURL, c.categoryName, "
			+ "SUM(op.quantity) AS totalQty, COUNT(DISTINCT os.orderId) AS numOrders, "
			+ "SUM(op.quantity * op.price) AS totalSpent, MAX(os.orderDate) AS lastOrdered "
			+ "FROM ordersummary os "
			+ "JOIN orderproduct op ON op.orderId = os.orderId "
			+ "JOIN product p ON p.productId = op.productId "
			+ "LEFT JOIN category c ON c.categoryId = p.categoryId "
			+ "WHERE os.customerId = ? "
			+ "GROUP BY p.productId, p.productName, p.productPrice, p.productImageURL, c.categoryName "
			+ "ORDER BY totalQty DESC, numOrders DESC, p.productName";

	try (Connection conn = DriverManager.getConnection(url, uid, pw)) {
		PreparedStatement pstmt = conn.prepareStatement(profileSql);
		pstmt.setString(1, userName);
		ResultSet rs = pstmt.executeQuery();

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
			userId     = rs.getString("userid");
			emailVerified = rs.getBoolean("emailVerified");

			PreparedStatement statsStmt = conn.prepareStatement(statsSql);
			statsStmt.setInt(1, customerId);
			statsStmt.setInt(2, customerId);
			ResultSet statsRs = statsStmt.executeQuery();
			if (statsRs.next()) {
				numOrders     = statsRs.getInt("numOrders");
				lifetimeSpent = statsRs.getDouble("totalSpent");
				itemsBought   = statsRs.getInt("itemsBought");
			}

			PreparedStatement topStmt = conn.prepareStatement(topSql);
			topStmt.setInt(1, customerId);
			ResultSet topRs = topStmt.executeQuery();
			while (topRs.next()) {
				TopItem t = new TopItem();
				t.productId    = topRs.getInt("productId");
				t.productName  = topRs.getString("productName");
				t.category     = topRs.getString("categoryName");
				t.imageUrl     = topRs.getString("productImageURL");
				t.totalQty     = topRs.getInt("totalQty");
				t.numOrders    = topRs.getInt("numOrders");
				t.totalSpent   = topRs.getDouble("totalSpent");
				t.lastOrdered  = topRs.getTimestamp("lastOrdered");
				topItems.add(t);
			}
		}
	} catch (SQLException e) {
		dbError = e.getMessage();
	}

	// Shipping address as lines, skipping any blank parts (formatAddress is in util.jsp)
	List<String> addressLines = found
			? formatAddress(address, city, state, postalCode, country)
			: new ArrayList<String>();

	NumberFormat currFormat = NumberFormat.getCurrencyInstance(Locale.CANADA);
	SimpleDateFormat dateFormat = new SimpleDateFormat("MMM d, yyyy", Locale.US);
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>My Account &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
<% if (dbError != null) { %>
	<div class="alert alert-error" role="alert">
		<%= icon("alert") %>
		<div><strong>We couldn't load your account.</strong><%= esc(dbError) %></div>
	</div>
<% } else if (!found) { %>
	<div class="card empty">
		<div class="empty-icon"><%= icon("alert") %></div>
		<h3>Customer not found</h3>
		<p>We couldn't find a customer record for your login.</p>
		<a class="btn btn-primary" href="index.jsp">Back to home</a>
	</div>
<% } else { %>

	<% if (flash != null) { %>
	<div class="alert alert-success" role="status">
		<%= icon("check") %>
		<div><%= esc(flash) %></div>
	</div>
	<% } %>

	<% if (has(email) && !emailVerified) { %>
	<div class="alert alert-warning" role="status">
		<%= icon("message") %>
		<div><strong>Please verify your email address.</strong>Confirm that <%= esc(email) %> is yours, so we can reach you about your orders.
			<a href="verifyEmail.jsp">Verify now</a></div>
	</div>
	<% } %>

	<!-- Profile header with order stats -->
	<section class="card">
		<div class="hero">
			<div class="avatar" aria-hidden="true"><%= esc(initials(firstName + " " + lastName)) %></div>
			<div class="hero-text">
				<h1><%= esc(firstName) %> <%= esc(lastName) %></h1>
				<div class="hero-meta">
					<span class="pill">Customer #<%= customerId %></span>
					<span><%= has(email) ? esc(email) : "" %></span>
				</div>
			</div>
			<a class="btn btn-primary" href="editCustomer.jsp"><%= icon("pencil") %>Edit profile</a>
		</div>
		<div class="stats">
			<div class="stat">
				<div class="stat-label">Orders</div>
				<div class="stat-value"><%= numOrders %></div>
			</div>
			<div class="stat">
				<div class="stat-label">Items bought</div>
				<div class="stat-value"><%= itemsBought %></div>
			</div>
			<div class="stat">
				<div class="stat-label">Total spent</div>
				<div class="stat-value"><%= currFormat.format(lifetimeSpent) %></div>
			</div>
		</div>
	</section>

	<div class="grid-2">
		<section class="card">
			<div class="card-head"><h2>Contact details</h2></div>
			<div class="card-body">
				<dl class="details">
					<dt>Email</dt>       <dd><%= orBlank(email) %><% if (has(email)) { %>
						<%= emailVerified ? "<span class=\"badge badge-success\">Verified</span>"
								: "<a class=\"badge badge-warning\" href=\"verifyEmail.jsp\">Not verified</a>" %><% } %></dd>
					<dt>Phone</dt>       <dd><%= orBlank(phoneNum) %></dd>
					<dt>Username</dt>    <dd><%= esc(userId) %></dd>
					<dt>Customer id</dt> <dd><%= customerId %></dd>
				</dl>
			</div>
		</section>

		<section class="card">
			<div class="card-head"><h2>Shipping address</h2></div>
			<div class="card-body">
			<% if (addressLines.isEmpty()) { %>
				<p class="blank">No address on file yet.</p>
			<% } else { %>
				<address class="address">
				<% for (String line : addressLines) { %><%= esc(line) %><br><% } %>
				</address>
			<% } %>
			</div>
		</section>
	</div>

	<!-- Top 5 most ordered items -->
	<section class="card section">
		<div class="card-head">
			<h2>Your top 5 most ordered items</h2>
			<p>Ranked by total quantity across all of your orders</p>
		</div>

	<% if (topItems.isEmpty()) { %>
		<div class="empty">
			<div class="empty-icon"><%= icon("bag") %></div>
			<h3>No orders yet</h3>
			<p>Once you place an order, your favourite items will show up here.</p>
			<a class="btn btn-primary" href="listprod.jsp">Start shopping</a>
		</div>
	<% } else { %>
		<ol class="top-list">
		<%
			int maxQty = Math.max(1, topItems.get(0).totalQty);   // list is sorted, so the first item is the largest
			int rank = 0;
			for (TopItem t : topItems) {
				rank++;
				long barPct = Math.max(4, Math.round(100.0 * t.totalQty / maxQty));
				String cartLink = "addcart.jsp?id=" + t.productId;
		%>
			<li class="top-item">
				<span class="rank rank-<%= rank %>"><%= rank %></span>

				<%= productImage(t.imageUrl, t.productName, t.category, "thumb") %>

				<div class="item-main">
					<div class="item-title">
						<a class="item-name" href="product.jsp?id=<%= t.productId %>"><%= esc(t.productName) %></a>
						<% if (has(t.category)) { %><span class="pill"><%= esc(t.category) %></span><% } %>
					</div>
					<div class="bar-row">
						<div class="bar"><span style="width: <%= barPct %>%;"></span></div>
						<span class="qty"><strong><%= t.totalQty %></strong> <%= t.totalQty == 1 ? "unit" : "units" %></span>
					</div>
					<div class="item-meta">
						<%= plural(t.numOrders, "order") %><span class="dot">&bull;</span><%= currFormat.format(t.totalSpent) %> spent<% if (t.lastOrdered != null) { %><span class="dot">&bull;</span>Last ordered <%= dateFormat.format(t.lastOrdered) %><% } %>
					</div>
				</div>

				<a class="btn btn-ghost btn-sm" href="<%= esc(cartLink) %>"><%= icon("cart") %>Buy again</a>
			</li>
		<% } %>
		</ol>
	<% } %>
	</section>
<% } %>

	<p class="back"><a href="index.jsp"><%= icon("back") %>Back to home</a></p>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
