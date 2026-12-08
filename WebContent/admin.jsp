<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.ArrayList, java.util.List, java.util.Locale" %>
<%@ page import="java.text.SimpleDateFormat" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="adminAuth.jsp" %>
<%!
	// Total sales for one day
	static class DaySales {
		java.sql.Date day;
		double total;
		int numOrders;
	}
%>
<%
	// adminAuth.jsp has already sent anyone who isn't an administrator elsewhere

	List<DaySales> days = new ArrayList<>();
	String dbError = null;
	double grandTotal = 0, bestTotal = 0;
	int totalOrders = 0;
	DaySales bestDay = null;
	int numProducts = 0, lowStock = 0, outOfStock = 0, numReviews = 0;
	double avgRating = 0;

	String sql = "SELECT CAST(orderDate AS DATE) AS orderDate, SUM(totalAmount) AS dayTotal, COUNT(*) AS numOrders "
			+ "FROM ordersummary GROUP BY CAST(orderDate AS DATE) ORDER BY CAST(orderDate AS DATE)";

	// For the tool cards: how many products are low on / out of stock, and how many reviews there are
	String stockSql = "SELECT COUNT(*) AS numProducts, "
			+ "SUM(CASE WHEN ISNULL(s.stock, 0) = 0 THEN 1 ELSE 0 END) AS outOfStock, "
			+ "SUM(CASE WHEN ISNULL(s.stock, 0) BETWEEN 1 AND " + LOW_STOCK + " THEN 1 ELSE 0 END) AS lowStock "
			+ "FROM product p LEFT JOIN (SELECT productId, SUM(quantity) AS stock FROM productinventory GROUP BY productId) s "
			+ "ON s.productId = p.productId";
	String reviewSql = "SELECT COUNT(*) AS numReviews, ISNULL(AVG(CAST(reviewRating AS FLOAT)), 0) AS avgRating FROM review";

	try (Connection conn = openConnection(); Statement stmt = conn.createStatement()) {
		try (ResultSet rs = stmt.executeQuery(sql)) {
			while (rs.next()) {
				DaySales d = new DaySales();
				d.day       = rs.getDate("orderDate");
				d.total     = rs.getDouble("dayTotal");
				d.numOrders = rs.getInt("numOrders");
				days.add(d);

				grandTotal += d.total;
				totalOrders += d.numOrders;
				if (bestDay == null || d.total > bestDay.total) bestDay = d;
			}
		}
		try (ResultSet rs = stmt.executeQuery(stockSql)) {
			if (rs.next()) {
				numProducts = rs.getInt("numProducts");
				outOfStock  = rs.getInt("outOfStock");
				lowStock    = rs.getInt("lowStock");
			}
		}
		try (ResultSet rs = stmt.executeQuery(reviewSql)) {
			if (rs.next()) {
				numReviews = rs.getInt("numReviews");
				avgRating  = rs.getDouble("avgRating");
			}
		}
	} catch (SQLException e) {
		dbError = e.getMessage();
	}
	if (bestDay != null) bestTotal = bestDay.total;

	SimpleDateFormat isoFormat = new SimpleDateFormat("yyyy-MM-dd");
	SimpleDateFormat dayFormat = new SimpleDateFormat("EEEE", Locale.US);
	SimpleDateFormat shortFormat = new SimpleDateFormat("MMM d, yyyy", Locale.US);
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Administrator Page &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
	<div class="page-head">
		<h1>Administrator dashboard</h1>
		<p class="lede">Signed in as <%= esc(adminUser) %>. Manage the store and see how it's selling.</p>
	</div>

	<%@ include file="adminNav.jsp" %>

<% if (dbError != null) { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><strong>Couldn't load the dashboard.</strong><%= esc(dbError) %></div></div>
<% } else { %>
	<div class="tile-grid admin-tools">
		<a class="card tile" href="reports.jsp">
			<span class="tile-icon teal"><%= icon("chart") %></span>
			<div><h3>Sales reports</h3><p>Charts of revenue over time, by category, product and customer.</p></div>
		</a>
		<a class="card tile" href="adminProducts.jsp">
			<span class="tile-icon blue"><%= icon("package") %></span>
			<div>
				<h3>Products</h3>
				<p><%= plural(numProducts, "product") %> for sale<% if (numReviews > 0) { %> &middot; <%= plural(numReviews, "review") %>, <%= ratingText(avgRating) %> average<% } %>. Add, edit or delete.</p>
			</div>
		</a>
		<a class="card tile" href="inventory.jsp">
			<span class="tile-icon amber"><%= icon("warehouse") %></span>
			<div>
				<h3>Warehouse inventory</h3>
				<p>
				<% if (outOfStock + lowStock == 0) { %>Everything is well stocked.
				<% } else { %><strong><%= outOfStock %></strong> out of stock, <strong><%= lowStock %></strong> running low.<% } %>
				View and update stock.</p>
			</div>
		</a>
	</div>

	<% if (days.isEmpty()) { %>
	<div class="card empty section">
		<div class="empty-icon"><%= icon("chart") %></div>
		<h3>No orders have been made yet</h3>
		<p>The daily sales report will appear here once customers place orders.</p>
	</div>
	<% } else { %>
	<section class="card stats stats-standalone section">
		<div class="stat">
			<div class="stat-label">Total sales</div>
			<div class="stat-value"><%= money(grandTotal) %></div>
		</div>
		<div class="stat">
			<div class="stat-label">Orders</div>
			<div class="stat-value"><%= totalOrders %></div>
			<div class="stat-sub">over <%= days.size() %> <%= days.size() == 1 ? "day" : "days" %></div>
		</div>
		<div class="stat">
			<div class="stat-label">Best day</div>
			<div class="stat-value"><%= money(bestTotal) %></div>
			<div class="stat-sub"><%= shortFormat.format(bestDay.day) %></div>
		</div>
	</section>

	<section class="card card-flush section">
		<div class="card-head card-head-row">
			<div>
				<h2>Daily sales report</h2>
				<p>Sum of order totals for each day</p>
			</div>
			<a class="btn btn-ghost btn-sm" href="reports.jsp"><%= icon("chart") %>See charts</a>
		</div>
		<div class="table-wrap">
			<table class="table">
				<thead>
					<tr>
						<th>Order Date</th>
						<th class="num">Orders</th>
						<th>Share of best day</th>
						<th class="num">Total Order Amount</th>
					</tr>
				</thead>
				<tbody>
				<% for (DaySales d : days) {
					long pct = bestTotal > 0 ? Math.max(2, Math.round(100.0 * d.total / bestTotal)) : 0; %>
					<tr>
						<td><%= isoFormat.format(d.day) %><span class="cell-sub"><%= dayFormat.format(d.day) %></span></td>
						<td class="num"><%= d.numOrders %></td>
						<td style="width: 40%;"><div class="bar" style="max-width: none;"><span style="width: <%= pct %>%;"></span></div></td>
						<td class="num"><strong><%= money(d.total) %></strong></td>
					</tr>
				<% } %>
				</tbody>
				<tfoot>
					<tr>
						<td>Total</td>
						<td class="num"><%= totalOrders %></td>
						<td></td>
						<td class="num"><%= money(grandTotal) %></td>
					</tr>
				</tfoot>
			</table>
		</div>
	</section>
	<% } %>
<% } %>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
