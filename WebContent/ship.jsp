<%@ page import="java.sql.*" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.List" %>
<%@ page import="java.text.SimpleDateFormat" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ include file="jdbc.jsp" %>
<%!
	// One line of the order being shipped
	static class ShipItem {
		int productId;
		String productName;
		int qtyOrdered;
		int qtyBefore;       // inventory in the warehouse before shipping (0 if there is no inventory record)
		int qtyAfter = -1;   // inventory after the update, read back from the database

		boolean hasEnough() { return qtyBefore >= qtyOrdered; }
	}
%>
<%
	final int warehouseId = 1;   // all items ship from the main warehouse

	// Validate the order id before touching the database
	String orderIdParam = request.getParameter("orderId");
	Integer orderId = null;
	if (orderIdParam != null) {
		try {
			orderId = Integer.valueOf(orderIdParam.trim());
		} catch (NumberFormatException ignored) { }
	}

	List<ShipItem> items = new ArrayList<>();
	String error = null;          // set when the order can't be processed at all (already HTML-escaped)
	boolean shipped = false;      // true once the transaction commits
	int shipmentId = -1;
	String customerName = null;
	Timestamp orderDate = null;

	if (orderIdParam == null || orderIdParam.trim().isEmpty()) {
		error = "No order id given. Use a URL like ship.jsp?orderId=1";
	} else if (orderId == null) {
		error = "Invalid order id \"" + esc(orderIdParam) + "\". Use a URL like ship.jsp?orderId=1";
	} else {
		try {
			getConnection();
			con.setAutoCommit(false);   // start the transaction: everything below commits or rolls back together

			// 1. Check that the order exists
			PreparedStatement orderStmt = con.prepareStatement(
					"SELECT os.orderDate, c.firstName, c.lastName FROM ordersummary os " +
					"LEFT JOIN customer c ON os.customerId = c.customerId WHERE os.orderId = ?");
			orderStmt.setInt(1, orderId);
			ResultSet orderRs = orderStmt.executeQuery();

			if (!orderRs.next()) {
				error = "Order #" + orderId + " does not exist.";
			} else {
				orderDate = orderRs.getTimestamp("orderDate");
				if (orderRs.getString("firstName") != null)
					customerName = orderRs.getString("firstName") + " " + orderRs.getString("lastName");

				// 2. Retrieve every item in the order along with its warehouse inventory.
				//    UPDLOCK holds those inventory rows until commit/rollback, so two shipments
				//    running at the same time can't both use the same stock.
				PreparedStatement itemStmt = con.prepareStatement(
						"SELECT op.productId, p.productName, op.quantity, pi.quantity AS inventory " +
						"FROM orderproduct op " +
						"JOIN product p ON op.productId = p.productId " +
						"LEFT JOIN productinventory pi WITH (UPDLOCK) " +
						"  ON pi.productId = op.productId AND pi.warehouseId = ? " +
						"WHERE op.orderId = ? ORDER BY op.productId");
				itemStmt.setInt(1, warehouseId);
				itemStmt.setInt(2, orderId);
				ResultSet itemRs = itemStmt.executeQuery();
				while (itemRs.next()) {
					ShipItem item = new ShipItem();
					item.productId = itemRs.getInt("productId");
					item.productName = itemRs.getString("productName");
					item.qtyOrdered = itemRs.getInt("quantity");
					item.qtyBefore = itemRs.getInt("inventory");   // NULL (no inventory row) reads as 0
					items.add(item);
				}

				if (items.isEmpty())
					error = "Order #" + orderId + " has no items to ship.";
			}

			// 3. Verify there is enough of every item before changing anything
			boolean allInStock = error == null;
			for (ShipItem item : items)
				if (!item.hasEnough()) allInStock = false;

			if (allInStock) {
				// 4. Create the shipment record
				PreparedStatement shipStmt = con.prepareStatement(
						"INSERT INTO shipment (shipmentDate, shipmentDesc, warehouseId) VALUES (?, ?, ?)",
						Statement.RETURN_GENERATED_KEYS);
				shipStmt.setTimestamp(1, new Timestamp(System.currentTimeMillis()));
				shipStmt.setString(2, "Shipment for order " + orderId);
				shipStmt.setInt(3, warehouseId);
				shipStmt.executeUpdate();
				ResultSet keys = shipStmt.getGeneratedKeys();
				if (keys.next()) shipmentId = keys.getInt(1);

				// 5. Update inventory; OUTPUT returns the new quantity straight from the database
				PreparedStatement updateStmt = con.prepareStatement(
						"UPDATE productinventory SET quantity = quantity - ? " +
						"OUTPUT INSERTED.quantity " +
						"WHERE productId = ? AND warehouseId = ?");
				for (ShipItem item : items) {
					updateStmt.setInt(1, item.qtyOrdered);
					updateStmt.setInt(2, item.productId);
					updateStmt.setInt(3, warehouseId);
					ResultSet updRs = updateStmt.executeQuery();
					if (updRs.next()) item.qtyAfter = updRs.getInt(1);
				}

				con.commit();
				shipped = true;
			} else {
				con.rollback();   // not enough inventory (or bad order): undo everything
			}
		} catch (SQLException e) {
			try { if (con != null) con.rollback(); } catch (SQLException ignored) { }
			error = "Database error, shipment cancelled: " + esc(e.getMessage());
		} finally {
			try { if (con != null) con.setAutoCommit(true); } catch (SQLException ignored) { }
			closeConnection();
		}
	}

	SimpleDateFormat dateFormat = new SimpleDateFormat("yyyy-MM-dd HH:mm");
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Shipment Processing &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
	<div class="page-head">
		<div class="crumbs"><a href="admin.jsp">Admin</a> &rsaquo; Shipment</div>
		<h1>Shipment processing<%= orderId != null ? " &middot; Order #" + orderId : "" %></h1>
		<p class="lede">Ships every item in the order in one transaction, or rolls back if any item is short.</p>
	</div>

<% if (error != null) { %>
	<div class="alert alert-error" role="alert">
		<%= icon("alert") %>
		<div><strong>Shipment not done.</strong><%= error %></div>
	</div>
<% } else { %>

	<%	if (shipped) { %>
	<div class="alert alert-success" role="status">
		<%= icon("check") %>
		<div>
			<strong>Shipment #<%= shipmentId %> successfully processed.</strong>
			All <%= items.size() %> item(s) in order #<%= orderId %> shipped from warehouse <%= warehouseId %>
			and inventory was updated.
		</div>
	</div>
	<%	} else { %>
	<div class="alert alert-error" role="alert">
		<%= icon("alert") %>
		<div>
			<strong>Shipment not done. Insufficient inventory for:</strong>
			<ul>
		<%	for (ShipItem item : items) {
				if (!item.hasEnough()) { %>
				<li>Product id <%= item.productId %> (<%= esc(item.productName) %>):
					ordered <%= item.qtyOrdered %>, only <%= item.qtyBefore %> available</li>
		<%		}
			} %>
			</ul>
			The transaction was rolled back, so no inventory was changed and no shipment was recorded.
		</div>
	</div>
	<%	} %>

	<section class="card card-flush">
		<div class="order-head">
			<div class="meta"><span class="meta-label">Customer</span><span class="meta-value"><%= customerName != null ? esc(customerName) : "Unknown" %></span></div>
			<div class="meta"><span class="meta-label">Order date</span><span class="meta-value"><%= orderDate != null ? dateFormat.format(orderDate) : "Unknown" %></span></div>
			<div class="meta"><span class="meta-label">Warehouse</span><span class="meta-value"><%= warehouseId %></span></div>
			<div class="meta meta-end">
				<span class="meta-label">Status</span>
				<span class="meta-value"><span class="badge <%= shipped ? "badge-success" : "badge-danger" %>"><%= shipped ? "Shipped" : "Rolled back" %></span></span>
			</div>
		</div>
		<div class="table-wrap">
			<table class="table">
				<thead>
					<tr>
						<th>Product Id</th>
						<th>Product Name</th>
						<th class="num">Qty Ordered</th>
						<th class="num">Previous Inventory</th>
						<th class="num">New Inventory</th>
						<th>Status</th>
					</tr>
				</thead>
				<tbody>
	<%		for (ShipItem item : items) {
				String rowClass, status;
				if (shipped) {
					rowClass = "row-success";
					status = "<span class=\"badge badge-success\">Shipped</span>";
				} else if (item.hasEnough()) {
					rowClass = "";
					status = "<span class=\"badge badge-neutral\">In stock &mdash; not shipped</span>";
				} else {
					rowClass = "row-danger";
					status = "<span class=\"badge badge-danger\">Short by " + (item.qtyOrdered - item.qtyBefore) + "</span>";
				}
	%>
					<tr class="<%= rowClass %>">
						<td class="muted"><%= item.productId %></td>
						<td><a href="product.jsp?id=<%= item.productId %>"><%= esc(item.productName) %></a></td>
						<td class="num"><%= item.qtyOrdered %></td>
						<td class="num"><%= item.qtyBefore %></td>
						<td class="num"><%= shipped ? String.valueOf(item.qtyAfter) : "&mdash;" %></td>
						<td><%= status %></td>
					</tr>
	<%		} %>
				</tbody>
			</table>
		</div>
	</section>
<% } %>

	<p class="back"><a href="index.jsp"><%= icon("back") %>Back to main page</a></p>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
