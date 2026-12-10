<%@ page trimDirectiveWhitespaces="true" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="util.jsp" %>
<%@ include file="adminAuth.jsp" %>
<%!
	static final int MAX_STOCK = 100000;   // most units of one product a warehouse can hold
%>
<%
	/*
		Set how many of a product a warehouse has: POST productId=..&warehouseId=..&quantity=..
		inventory.jsp sends this in the background as each number is changed. Replies with JSON:
		{"quantity": the warehouse's quantity now, "total": the product's quantity in all warehouses}, or {"error": ...}.
		A product the warehouse has never stocked gets an inventory record, priced at the product's price.
	*/
	if (!"POST".equalsIgnoreCase(request.getMethod())) {
		sendJsonError(out, response, HttpServletResponse.SC_METHOD_NOT_ALLOWED, "Use POST to change inventory.");
		return;
	}

	int productId, warehouseId, quantity;
	try {
		productId = Integer.parseInt(request.getParameter("productId").trim());
		warehouseId = Integer.parseInt(request.getParameter("warehouseId").trim());
	} catch (NumberFormatException | NullPointerException e) {
		sendJsonError(out, response, HttpServletResponse.SC_BAD_REQUEST, "Choose a product and a warehouse.");
		return;
	}
	try {
		quantity = Integer.parseInt(request.getParameter("quantity").trim());
	} catch (NumberFormatException | NullPointerException e) {
		sendJsonError(out, response, HttpServletResponse.SC_BAD_REQUEST, "The quantity must be a whole number.");
		return;
	}
	if (quantity < 0 || quantity > MAX_STOCK) {
		sendJsonError(out, response, HttpServletResponse.SC_BAD_REQUEST, "The quantity must be from 0 to " + String.format("%,d", MAX_STOCK) + ".");
		return;
	}

	try (Connection conn = openConnection()) {
		PreparedStatement check = conn.prepareStatement(
				"SELECT (SELECT COUNT(*) FROM product WHERE productId = ?) AS products, "
				+ "(SELECT COUNT(*) FROM warehouse WHERE warehouseId = ?) AS warehouses");
		check.setInt(1, productId);
		check.setInt(2, warehouseId);
		ResultSet rs = check.executeQuery();
		rs.next();
		if (rs.getInt("products") == 0 || rs.getInt("warehouses") == 0) {
			sendJsonError(out, response, HttpServletResponse.SC_NOT_FOUND,
					rs.getInt("products") == 0 ? "That product no longer exists." : "That warehouse no longer exists.");
			return;
		}

		// Update the record, or add one. MERGE ... HOLDLOCK does it in one step, so two changes at once can't both insert.
		PreparedStatement merge = conn.prepareStatement(
				"MERGE productinventory WITH (HOLDLOCK) AS t "
				+ "USING (SELECT productId, ? AS warehouseId, ? AS quantity, productPrice AS price FROM product WHERE productId = ?) AS s "
				+ "ON t.productId = s.productId AND t.warehouseId = s.warehouseId "
				+ "WHEN MATCHED THEN UPDATE SET quantity = s.quantity "
				+ "WHEN NOT MATCHED THEN INSERT (productId, warehouseId, quantity, price) "
				+ "VALUES (s.productId, s.warehouseId, s.quantity, s.price);");
		merge.setInt(1, warehouseId);
		merge.setInt(2, quantity);
		merge.setInt(3, productId);
		merge.executeUpdate();

		PreparedStatement total = conn.prepareStatement("SELECT ISNULL(SUM(quantity), 0) FROM productinventory WHERE productId = ?");
		total.setInt(1, productId);
		ResultSet totalRs = total.executeQuery();
		totalRs.next();

		sendJson(out, response, HttpServletResponse.SC_OK,
				"{\"quantity\": " + quantity + ", \"total\": " + totalRs.getInt(1) + "}");
	} catch (SQLException e) {
		System.err.println("Could not update inventory of product " + productId + " in warehouse " + warehouseId + ": " + e);
		sendJsonError(out, response, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Database error, not saved: " + e.getMessage());
	}
%>
