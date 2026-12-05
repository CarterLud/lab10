<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.ArrayList, java.util.List, java.util.Locale" %>
<%@ page import="java.text.SimpleDateFormat" %>
<%@ include file="auth.jsp" %>
<%@ include file="jdbc.jsp" %>
<%!
	// Total sales for one day
	static class DaySales {
		java.sql.Date day;
		double total;
		int numOrders;
	}
%>
<%
	if (!authenticated) return;   // auth.jsp has already redirected to the login page

	List<DaySales> days = new ArrayList<>();
	String dbError = null;
	double grandTotal = 0, bestTotal = 0;
	int totalOrders = 0;
	DaySales bestDay = null;

	String sql = "SELECT CAST(orderDate AS DATE) AS orderDate, SUM(totalAmount) AS dayTotal, COUNT(*) AS numOrders "
			+ "FROM ordersummary GROUP BY CAST(orderDate AS DATE) ORDER BY CAST(orderDate AS DATE)";
	try {
		getConnection();
		ResultSet rs = con.createStatement().executeQuery(sql);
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
	} catch (SQLException e) {
		dbError = e.getMessage();
	} finally {
		closeConnection();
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
	<title>Administrator Page &middot; Group 42 Grocery</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
	<div class="page-head">
		<h1>Administrator dashboard</h1>
		<p class="lede">Total sales for each day.</p>
	</div>

<% if (dbError != null) { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><strong>Couldn't load the sales report.</strong><%= esc(dbError) %></div></div>
<% } else if (days.isEmpty()) { %>
	<div class="card empty">
		<div class="empty-icon"><%= icon("chart") %></div>
		<h3>No orders have been made yet</h3>
		<p>The daily sales report will appear here once customers place orders.</p>
	</div>
<% } else { %>
	<section class="card stats stats-standalone">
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
		<div class="card-head">
			<h2>Daily sales report</h2>
			<p>Sum of order totals for each day</p>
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
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
