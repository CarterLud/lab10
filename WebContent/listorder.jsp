<%@ page import="java.sql.*" %>
<%@ page import="java.util.ArrayList, java.util.List, java.util.Locale" %>
<%@ page import="java.text.SimpleDateFormat" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%!
	// One product line inside an order
	static class OrderItem {
		int productId;
		String productName;
		int quantity;
		double price;
	}

	// One order with its products
	static class OrderRow {
		int orderId;
		Timestamp orderDate;
		int customerId;
		String customerName;
		double totalAmount;
		List<OrderItem> items = new ArrayList<>();
	}
%>
<%
String url = "jdbc:sqlserver://cosc304_sqlserver:1433;DatabaseName=orders;TrustServerCertificate=True";
String uid = "sa";
String pw = "304#sa#pw";

List<OrderRow> orders = new ArrayList<>();
String dbError = null;
double grandTotal = 0;

try
{	// Load driver class
	Class.forName("com.microsoft.sqlserver.jdbc.SQLServerDriver");
}
catch (java.lang.ClassNotFoundException e)
{
	dbError = "ClassNotFoundException: " + e;
}

// Make connection
try ( Connection con = DriverManager.getConnection(url, uid, pw) )
{
	// Retrieve all order summary records, with the customer's name
	String orderSql = "SELECT o.orderId, o.orderDate, o.totalAmount, c.customerId, c.firstName, c.lastName "
			+ "FROM ordersummary o JOIN customer c ON o.customerId = c.customerId "
			+ "ORDER BY o.orderId";

	// Retrieve the products in one order (PreparedStatement since it runs once per order)
	String productSql = "SELECT op.productId, p.productName, op.quantity, op.price "
			+ "FROM orderproduct op JOIN product p ON p.productId = op.productId "
			+ "WHERE op.orderId = ? "
			+ "ORDER BY op.productId";

	Statement orderStmt = con.createStatement();
	PreparedStatement productStmt = con.prepareStatement(productSql);
	ResultSet rs = orderStmt.executeQuery(orderSql);

	// For each order in the ResultSet
	while (rs.next())
	{
		OrderRow order = new OrderRow();
		order.orderId      = rs.getInt("orderId");
		order.orderDate    = rs.getTimestamp("orderDate");
		order.customerId   = rs.getInt("customerId");
		order.customerName = rs.getString("firstName") + " " + rs.getString("lastName");
		order.totalAmount  = rs.getDouble("totalAmount");
		grandTotal += order.totalAmount;

		// Products in this order
		productStmt.setInt(1, order.orderId);
		ResultSet products = productStmt.executeQuery();
		while (products.next())
		{
			OrderItem item = new OrderItem();
			item.productId   = products.getInt("productId");
			item.productName = products.getString("productName");
			item.quantity    = products.getInt("quantity");
			item.price       = products.getDouble("price");
			order.items.add(item);
		}
		products.close();

		orders.add(order);
	}
	// Connection is closed automatically by try-with-resources
}
catch (SQLException e)
{
	dbError = "SQLException: " + e.getMessage();
}

SimpleDateFormat dateFormat = new SimpleDateFormat("MMM d, yyyy 'at' h:mm a", Locale.US);
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Order List &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
	<div class="page-head">
		<h1>Order list</h1>
		<p class="lede"><%= orders.size() %> <%= orders.size() == 1 ? "order" : "orders" %> &middot; <%= money(grandTotal) %> in total sales</p>
	</div>

<% if (dbError != null) { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><%= esc(dbError) %></div></div>
<% } else if (orders.isEmpty()) { %>
	<div class="card empty">
		<div class="empty-icon"><%= icon("list") %></div>
		<h3>No orders yet</h3>
		<p>Orders will appear here once customers check out.</p>
		<a class="btn btn-primary" href="listprod.jsp">Start shopping</a>
	</div>
<% } else { %>
	<div class="order-list">
	<% for (OrderRow order : orders) { %>
		<section class="card card-flush">
			<div class="order-head">
				<div class="meta"><span class="meta-label">Order</span><span class="meta-value">#<%= order.orderId %></span></div>
				<div class="meta"><span class="meta-label">Order date</span><span class="meta-value"><%= order.orderDate != null ? dateFormat.format(order.orderDate) : "" %></span></div>
				<div class="meta"><span class="meta-label">Customer</span><span class="meta-value"><%= esc(order.customerName) %> <span class="muted">(#<%= order.customerId %>)</span></span></div>
				<div class="meta meta-end"><span class="meta-label">Total amount</span><span class="meta-value"><%= money(order.totalAmount) %></span></div>
			</div>
			<div class="table-wrap">
				<%-- fixed column widths so the columns line up from one order to the next --%>
				<table class="table table-fixed">
					<colgroup>
						<col style="width: 130px;">
						<col>
						<col style="width: 120px;">
						<col style="width: 130px;">
					</colgroup>
					<thead>
						<tr>
							<th>Product Id</th>
							<th>Product Name</th>
							<th class="num">Quantity</th>
							<th class="num">Price</th>
						</tr>
					</thead>
					<tbody>
					<% for (OrderItem item : order.items) { %>
						<tr>
							<td class="muted"><%= item.productId %></td>
							<td><a href="product.jsp?id=<%= item.productId %>"><%= esc(item.productName) %></a></td>
							<td class="num"><%= item.quantity %></td>
							<td class="num"><%= money(item.price) %></td>
						</tr>
					<% } %>
					</tbody>
				</table>
			</div>
		</section>
	<% } %>
	</div>
<% } %>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
