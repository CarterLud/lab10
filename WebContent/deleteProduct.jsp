<%@ page trimDirectiveWhitespaces="true" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="util.jsp" %>
<%@ include file="adminAuth.jsp" %>
<%
	/*
		Delete a product: POST id=<productId>. adminProducts.jsp sends it in the background and asks for JSON:
		{"name": "NZXT H5 Flow"} once deleted, or {"error": "..."}. A plain form post goes back to adminProducts.jsp with a message.

		A product that is in any order is not deleted: orders keep a record of what was bought (orderproduct's
		foreign key doesn't allow it either). Otherwise its warehouse inventory is deleted with it, and the
		database deletes its reviews and the saved carts that hold it (ON DELETE CASCADE). All in one transaction.
	*/
	boolean replyJson = wantsJson(request);

	if (!"POST".equalsIgnoreCase(request.getMethod())) {
		if (replyJson) sendJsonError(out, response, HttpServletResponse.SC_METHOD_NOT_ALLOWED, "Use POST to delete a product.");
		else response.sendRedirect("adminProducts.jsp");
		return;
	}

	int productId;
	try {
		productId = Integer.parseInt(request.getParameter("id").trim());
	} catch (NumberFormatException | NullPointerException e) {
		if (replyJson) sendJsonError(out, response, HttpServletResponse.SC_BAD_REQUEST, "No product was chosen to delete.");
		else response.sendRedirect("adminProducts.jsp");
		return;
	}

	int status = HttpServletResponse.SC_OK;
	String error = null, name = null;

	try (Connection conn = openConnection()) {
		conn.setAutoCommit(false);
		try {
			// UPDLOCK holds the product row until the end, so nobody changes it while it is being deleted
			PreparedStatement find = conn.prepareStatement(
					"SELECT productName, (SELECT COUNT(DISTINCT orderId) FROM orderproduct WHERE productId = ?) AS numOrders "
					+ "FROM product WITH (UPDLOCK) WHERE productId = ?");
			find.setInt(1, productId);
			find.setInt(2, productId);
			ResultSet rs = find.executeQuery();

			if (!rs.next()) {
				status = HttpServletResponse.SC_NOT_FOUND;
				error = "That product no longer exists. It may already have been deleted.";
			} else {
				name = rs.getString("productName");
				int numOrders = rs.getInt("numOrders");
				if (numOrders > 0) {
					status = HttpServletResponse.SC_CONFLICT;
					error = name + " is in " + plural(numOrders, "order") + ", so it can't be deleted: orders keep a record "
							+ "of what was bought. To stop selling it, set its stock to 0 on the Inventory page.";
				} else {
					PreparedStatement inventory = conn.prepareStatement("DELETE FROM productinventory WHERE productId = ?");
					inventory.setInt(1, productId);
					inventory.executeUpdate();

					PreparedStatement product = conn.prepareStatement("DELETE FROM product WHERE productId = ?");
					product.setInt(1, productId);
					product.executeUpdate();
				}
			}

			if (error == null) conn.commit();
			else conn.rollback();
		} catch (SQLException e) {
			conn.rollback();
			throw e;
		}
	} catch (SQLException e) {
		status = HttpServletResponse.SC_INTERNAL_SERVER_ERROR;
		error = "Database error, nothing was deleted: " + e.getMessage();
	}

	if (replyJson) {
		if (error != null) sendJsonError(out, response, status, error);
		else sendJson(out, response, status, "{\"name\": " + json(name) + "}");
	} else {
		session.setAttribute(error != null ? "adminError" : "adminMessage", error != null ? error : "Deleted " + name + ".");
		response.sendRedirect("adminProducts.jsp");
	}
%>
