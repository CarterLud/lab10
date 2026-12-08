<%--
	Shared helper methods for every page.
	header.jsp includes this file, so every page that includes the header can call these.
	(JSP declarations become members of the page class, so they can be used anywhere in the page.)
--%>
<%!
	// ---------- Text and formatting ----------

	// Escape text before writing it into an HTML page or attribute
	static String esc(Object o) {
		if (o == null) return "";
		return o.toString().replace("&", "&amp;").replace("<", "&lt;")
				.replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
	}

	static boolean has(String s) { return s != null && !s.trim().isEmpty(); }

	static String money(double amount) {
		return java.text.NumberFormat.getCurrencyInstance(java.util.Locale.CANADA).format(amount);
	}

	// A mailing address as display lines, skipping blank parts, e.g.
	// ["222 Bush Avenue", "Boston, MA 22222", "United States"]
	static java.util.List<String> formatAddress(String address, String city, String state, String postalCode, String country) {
		java.util.List<String> lines = new java.util.ArrayList<>();
		if (has(address)) lines.add(address);
		StringBuilder cityLine = new StringBuilder();
		if (has(city)) cityLine.append(city);
		if (has(state)) cityLine.append(cityLine.length() > 0 ? ", " : "").append(state);
		if (has(postalCode)) cityLine.append(cityLine.length() > 0 ? " " : "").append(postalCode);
		if (cityLine.length() > 0) lines.add(cityLine.toString());
		if (has(country)) lines.add(country);
		return lines;
	}

	// ---------- Icons (from the Lucide icon set, ISC licence) ----------

	static String icon(String name) {
		String body;
		switch (name) {
			case "leaf":     body = "<path d=\"M11 20A7 7 0 0 1 9.8 6.1C15.5 5 17 4.48 19 2c1 2 2 4.18 2 8 0 5.5-4.78 10-10 10Z\"/><path d=\"M2 21c0-3 1.85-5.36 5.08-6C9.5 14.52 12 13 13 12\"/>"; break;
			case "check":    body = "<circle cx=\"12\" cy=\"12\" r=\"10\"/><path d=\"m9 12 2 2 4-4\"/>"; break;
			case "alert":    body = "<circle cx=\"12\" cy=\"12\" r=\"10\"/><line x1=\"12\" x2=\"12\" y1=\"8\" y2=\"12\"/><line x1=\"12\" x2=\"12.01\" y1=\"16\" y2=\"16\"/>"; break;
			case "pencil":   body = "<path d=\"M21.17 6.81a1 1 0 0 0-3.99-3.99L3.84 16.17a2 2 0 0 0-.5.83l-1.32 4.35a.5.5 0 0 0 .62.62l4.35-1.32a2 2 0 0 0 .83-.5z\"/><path d=\"m15 5 4 4\"/>"; break;
			case "cart":     body = "<circle cx=\"8\" cy=\"21\" r=\"1\"/><circle cx=\"19\" cy=\"21\" r=\"1\"/><path d=\"M2.05 2.05h2l2.66 12.42a2 2 0 0 0 2 1.58h9.78a2 2 0 0 0 1.95-1.57l1.65-7.43H5.12\"/>"; break;
			case "bag":      body = "<path d=\"M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4Z\"/><path d=\"M3 6h18\"/><path d=\"M16 10a4 4 0 0 1-8 0\"/>"; break;
			case "back":     body = "<path d=\"m12 19-7-7 7-7\"/><path d=\"M19 12H5\"/>"; break;
			case "arrow":    body = "<path d=\"M5 12h14\"/><path d=\"m12 5 7 7-7 7\"/>"; break;
			case "search":   body = "<circle cx=\"11\" cy=\"11\" r=\"8\"/><path d=\"m21 21-4.3-4.3\"/>"; break;
			case "user":     body = "<path d=\"M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2\"/><circle cx=\"12\" cy=\"7\" r=\"4\"/>"; break;
			case "chart":    body = "<path d=\"M3 3v18h18\"/><path d=\"M18 17V9\"/><path d=\"M13 17V5\"/><path d=\"M8 17v-3\"/>"; break;
			case "list":     body = "<rect width=\"8\" height=\"4\" x=\"8\" y=\"2\" rx=\"1\" ry=\"1\"/><path d=\"M16 4h2a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2\"/><path d=\"M12 11h4\"/><path d=\"M12 16h4\"/><path d=\"M8 11h.01\"/><path d=\"M8 16h.01\"/>"; break;
			case "truck":    body = "<path d=\"M14 18V6a2 2 0 0 0-2-2H4a2 2 0 0 0-2 2v11a1 1 0 0 0 1 1h2\"/><path d=\"M15 18H9\"/><path d=\"M19 18h2a1 1 0 0 0 1-1v-3.65a1 1 0 0 0-.22-.62l-3.48-4.35A1 1 0 0 0 17.52 8H14\"/><circle cx=\"17\" cy=\"18\" r=\"2\"/><circle cx=\"7\" cy=\"18\" r=\"2\"/>"; break;
			case "login":    body = "<path d=\"M15 3h4a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2h-4\"/><polyline points=\"10 17 15 12 10 7\"/><line x1=\"15\" x2=\"3\" y1=\"12\" y2=\"12\"/>"; break;
			case "logout":   body = "<path d=\"M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4\"/><polyline points=\"16 17 21 12 16 7\"/><line x1=\"21\" x2=\"9\" y1=\"12\" y2=\"12\"/>"; break;
			case "database": body = "<ellipse cx=\"12\" cy=\"5\" rx=\"9\" ry=\"3\"/><path d=\"M3 5V19A9 3 0 0 0 21 19V5\"/><path d=\"M3 12A9 3 0 0 0 21 12\"/>"; break;
			case "lock":     body = "<rect width=\"18\" height=\"11\" x=\"3\" y=\"11\" rx=\"2\" ry=\"2\"/><path d=\"M7 11V7a5 5 0 0 1 10 0v4\"/>"; break;
			case "x":        body = "<circle cx=\"12\" cy=\"12\" r=\"10\"/><path d=\"m15 9-6 6\"/><path d=\"m9 9 6 6\"/>"; break;
			case "plus":     body = "<path d=\"M5 12h14\"/><path d=\"M12 5v14\"/>"; break;
			case "minus":    body = "<path d=\"M5 12h14\"/>"; break;
			case "trash":    body = "<path d=\"M3 6h18\"/><path d=\"M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6\"/><path d=\"M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2\"/><line x1=\"10\" x2=\"10\" y1=\"11\" y2=\"17\"/><line x1=\"14\" x2=\"14\" y1=\"11\" y2=\"17\"/>"; break;
			default:         body = "";
		}
		return "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"20\" height=\"20\" viewBox=\"0 0 24 24\" fill=\"none\""
				+ " stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\""
				+ " aria-hidden=\"true\">" + body + "</svg>";
	}

	// ---------- Product pictures ----------

	// {background, text} colours for the tile shown when a product has no picture, chosen by category
	static String[] tileColour(String category) {
		if (category == null) category = "";
		switch (category) {
			case "Beverages":      return new String[] {"#e7f0fd", "#1e4f91"};   // blue
			case "Condiments":     return new String[] {"#fdf3dc", "#8a5a00"};   // amber
			case "Dairy Products": return new String[] {"#efeafd", "#4b3a99"};   // lavender
			case "Produce":        return new String[] {"#e6f4ea", "#1d6b3e"};   // green
			case "Meat/Poultry":   return new String[] {"#fdeaea", "#9b2c2c"};   // red
			case "Seafood":        return new String[] {"#e2f4f4", "#0f5f63"};   // teal
			case "Confections":    return new String[] {"#fbe9f0", "#8b2252"};   // pink
			case "Grains/Cereals": return new String[] {"#f5ede1", "#7a5a32"};   // wheat
			default:               return new String[] {"#eef1ef", "#5d6b66"};   // grey
		}
	}

	// Up to two initials, e.g. "Chef Anton's Gumbo Mix" -> "CA"
	static String initials(String text) {
		StringBuilder sb = new StringBuilder();
		if (text != null)
			for (String w : text.trim().split("\\s+"))
				if (sb.length() < 2 && !w.isEmpty() && Character.isLetterOrDigit(w.charAt(0)))
					sb.append(Character.toUpperCase(w.charAt(0)));
		return sb.length() == 0 ? "?" : sb.toString();
	}

	// The product's picture from productImageURL, or a coloured tile with its initials if it has none.
	// cssClass sets the size (e.g. "thumb" or "product-media").
	static String productImage(String imageUrl, String name, String category, String cssClass) {
		if (has(imageUrl))
			return "<img class=\"" + cssClass + "\" src=\"" + esc(imageUrl) + "\" alt=\"" + esc(name) + "\" loading=\"lazy\">";
		String[] c = tileColour(category);
		return "<span class=\"" + cssClass + "\" style=\"background: " + c[0] + "; color: " + c[1] + ";\" aria-hidden=\"true\">"
				+ esc(initials(name)) + "</span>";
	}

	// ---------- Shopping cart ----------

	// One line of the cart. addcart.jsp stores each product in the session's "productList" map as an
	// ArrayList of {id, name, price (String), quantity (Integer)}.
	static class CartLine {
		String id, name;
		double price;
		int qty;
		double subtotal() { return price * qty; }
	}

	static java.util.List<CartLine> cartLines(javax.servlet.http.HttpSession session) {
		java.util.List<CartLine> lines = new java.util.ArrayList<>();
		Object cart = session.getAttribute("productList");
		if (!(cart instanceof java.util.Map)) return lines;

		for (Object entry : ((java.util.Map<?, ?>) cart).values()) {
			if (!(entry instanceof java.util.List) || ((java.util.List<?>) entry).size() < 4) continue;
			java.util.List<?> p = (java.util.List<?>) entry;
			CartLine line = new CartLine();
			line.id = String.valueOf(p.get(0));
			line.name = String.valueOf(p.get(1));
			try {
				line.price = Double.parseDouble(String.valueOf(p.get(2)));
				line.qty = Integer.parseInt(String.valueOf(p.get(3)));
			} catch (NumberFormatException e) {
				continue;   // skip a malformed entry
			}
			lines.add(line);
		}
		return lines;
	}

	static int cartCount(javax.servlet.http.HttpSession session) {
		int count = 0;
		for (CartLine line : cartLines(session)) count += line.qty;
		return count;
	}

	static double cartTotal(javax.servlet.http.HttpSession session) {
		double total = 0;
		for (CartLine line : cartLines(session)) total += line.subtotal();
		return total;
	}

	// ---------- Saved carts (incart table) ----------
	// A logged-in customer's cart is also saved in the incart table, so it is still there after they log out
	// or their session ends. The session's "productList" stays the working copy that pages read:
	// addcart.jsp and updatecart.jsp save each change, validateLogin.jsp loads the saved cart at login,
	// and order.jsp empties it once the order is placed. Customers are found by their login (userid).

	static final int MAX_CART_QUANTITY = 999;

	// Add quantity of a product to the customer's saved cart; price is only kept if the product is new to it.
	static void addToSavedCart(java.sql.Connection conn, String userid, String productId, int quantity, String price)
			throws java.sql.SQLException {
		mergeSavedCartLine(conn, userid, productId, quantity, price,
				"CASE WHEN t.quantity + s.quantity > " + MAX_CART_QUANTITY + " THEN " + MAX_CART_QUANTITY
				+ " ELSE t.quantity + s.quantity END");
	}

	// Set how many of a product are in the customer's saved cart; 0 or less takes it out.
	static void setSavedCartQuantity(java.sql.Connection conn, String userid, String productId, int quantity, String price)
			throws java.sql.SQLException {
		if (quantity > 0) {
			mergeSavedCartLine(conn, userid, productId, quantity, price, "s.quantity");
			return;
		}
		int id;
		try { id = Integer.parseInt(productId.trim()); } catch (NumberFormatException | NullPointerException e) { return; }
		try (java.sql.PreparedStatement ps = conn.prepareStatement(
				"DELETE FROM incart WHERE productId = ? AND customerId IN (SELECT customerId FROM customer WHERE userid = ?)")) {
			ps.setInt(1, id);
			ps.setString(2, userid);
			ps.executeUpdate();
		}
	}

	// Insert the product into the saved cart, or set its quantity to newQuantity (SQL using t, the saved
	// row, and s, the one sent) if it is already there. MERGE ... HOLDLOCK does this in one step, so two
	// requests at once can't both insert. A product id or price that isn't a number can't be a product: skipped.
	private static void mergeSavedCartLine(java.sql.Connection conn, String userid, String productId, int quantity,
			String price, String newQuantity) throws java.sql.SQLException {
		int id;
		java.math.BigDecimal unitPrice;
		try {
			id = Integer.parseInt(productId.trim());
			unitPrice = new java.math.BigDecimal(price.trim());
		} catch (NumberFormatException | NullPointerException e) {
			return;
		}
		String sql = "MERGE incart WITH (HOLDLOCK) AS t "
				+ "USING (SELECT customerId, ? AS productId, ? AS quantity, ? AS price FROM customer WHERE userid = ?) AS s "
				+ "ON t.customerId = s.customerId AND t.productId = s.productId "
				+ "WHEN MATCHED THEN UPDATE SET quantity = " + newQuantity + " "
				+ "WHEN NOT MATCHED THEN INSERT (customerId, productId, quantity, price) "
				+ "VALUES (s.customerId, s.productId, s.quantity, s.price);";
		try (java.sql.PreparedStatement ps = conn.prepareStatement(sql)) {
			ps.setInt(1, id);
			ps.setInt(2, Math.min(quantity, MAX_CART_QUANTITY));
			ps.setBigDecimal(3, unitPrice);
			ps.setString(4, userid);
			ps.executeUpdate();
		}
	}

	// The customer's saved cart, in the session's "productList" form: product id -> {id, name, price, quantity}
	static java.util.HashMap<String, java.util.ArrayList<Object>> loadSavedCart(java.sql.Connection conn, String userid)
			throws java.sql.SQLException {
		java.util.HashMap<String, java.util.ArrayList<Object>> cart = new java.util.HashMap<>();
		try (java.sql.PreparedStatement ps = conn.prepareStatement(
				"SELECT ic.productId, p.productName, ic.price, ic.quantity FROM incart ic "
				+ "JOIN customer c ON c.customerId = ic.customerId JOIN product p ON p.productId = ic.productId "
				+ "WHERE c.userid = ?")) {
			ps.setString(1, userid);
			try (java.sql.ResultSet rs = ps.executeQuery()) {
				while (rs.next()) {
					java.util.ArrayList<Object> product = new java.util.ArrayList<>();
					String id = String.valueOf(rs.getInt("productId"));
					product.add(id);
					product.add(rs.getString("productName"));
					product.add(rs.getBigDecimal("price").toPlainString());
					product.add(Integer.valueOf(rs.getInt("quantity")));
					cart.put(id, product);
				}
			}
		}
		return cart;
	}

	// At login: add what was put in the cart before logging in to the customer's saved cart, then make the
	// saved cart the session's cart. All or nothing, so a failure can't leave products added twice.
	static void restoreSavedCart(java.sql.Connection conn, javax.servlet.http.HttpSession session, String userid)
			throws java.sql.SQLException {
		boolean autoCommit = conn.getAutoCommit();
		conn.setAutoCommit(false);
		try {
			for (CartLine line : cartLines(session))
				addToSavedCart(conn, userid, line.id, line.qty, String.valueOf(line.price));
			java.util.HashMap<String, java.util.ArrayList<Object>> cart = loadSavedCart(conn, userid);
			conn.commit();
			session.setAttribute("productList", cart);
		} catch (java.sql.SQLException e) {
			conn.rollback();
			throw e;
		} finally {
			conn.setAutoCommit(autoCommit);
		}
	}

	static void clearSavedCart(java.sql.Connection conn, String userid) throws java.sql.SQLException {
		try (java.sql.PreparedStatement ps = conn.prepareStatement(
				"DELETE FROM incart WHERE customerId IN (SELECT customerId FROM customer WHERE userid = ?)")) {
			ps.setString(1, userid);
			ps.executeUpdate();
		}
	}
%>
