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

	static String plural(int n, String word) { return n + " " + word + (n == 1 ? "" : "s"); }

	// ---------- JSON replies ----------
	// Pages that the browser calls in the background (fetch) answer with JSON when asked for it.

	// A JSON string literal (with quotes), or null. '<' is escaped too, so the result is also
	// safe inside a <script> element.
	static String json(Object o) {
		if (o == null) return "null";
		String s = o.toString();
		StringBuilder sb = new StringBuilder(s.length() + 2).append('"');
		for (int i = 0; i < s.length(); i++) {
			char c = s.charAt(i);
			switch (c) {
				case '"':  sb.append("\\\""); break;
				case '\\': sb.append("\\\\"); break;
				case '\n': sb.append("\\n"); break;
				case '\r': sb.append("\\r"); break;
				case '\t': sb.append("\\t"); break;
				case '<':  sb.append("\\u003c"); break;
				default:
					if (c < 0x20 || c == 0x2028 || c == 0x2029) sb.append(String.format("\\u%04x", (int) c));
					else sb.append(c);
			}
		}
		return sb.append('"').toString();
	}

	// True if the request asked for a JSON reply (fetch(..., { headers: { Accept: 'application/json' } }))
	static boolean wantsJson(javax.servlet.http.HttpServletRequest request) {
		String accept = request.getHeader("Accept");
		return accept != null && accept.contains("application/json");
	}

	// Replace anything the page has written so far with a JSON reply
	static void sendJson(javax.servlet.jsp.JspWriter out, javax.servlet.http.HttpServletResponse response,
			int status, String body) throws java.io.IOException {
		out.clearBuffer();
		response.setStatus(status);
		response.setContentType("application/json;charset=UTF-8");
		out.print(body);
	}

	// {"error": message}, for a request that could not be done
	static void sendJsonError(javax.servlet.jsp.JspWriter out, javax.servlet.http.HttpServletResponse response,
			int status, String message) throws java.io.IOException {
		sendJson(out, response, status, "{\"error\": " + json(message) + "}");
	}

	// ---------- Administrators ----------

	// A product is low on stock at or below this many units over all warehouses (admin pages)
	static final int LOW_STOCK = 5;

	// True if this login belongs to a customer with isAdmin set (adminAuth.jsp)
	static boolean isAdmin(java.sql.Connection conn, String userid) throws java.sql.SQLException {
		if (userid == null) return false;
		try (java.sql.PreparedStatement ps = conn.prepareStatement("SELECT isAdmin FROM customer WHERE userid = ?")) {
			ps.setString(1, userid);
			try (java.sql.ResultSet rs = ps.executeQuery()) {
				return rs.next() && rs.getBoolean("isAdmin");
			}
		}
	}

	// ---------- Ratings ----------

	// Five stars filled to the rating (0 to 5, fractions allowed); css/site.css draws them
	static String stars(double rating, String cssClass) {
		double r = Math.max(0, Math.min(5, rating));
		String text = String.format(java.util.Locale.US, "%.1f", r).replace(".0", "");
		return "<span class=\"stars" + (has(cssClass) ? " " + cssClass : "") + "\" style=\"--rating: "
				+ String.format(java.util.Locale.US, "%.2f", r) + ";\" role=\"img\" aria-label=\"Rated " + text + " out of 5\"></span>";
	}

	// e.g. 4.3333 -> "4.3", 4.0 -> "4.0"
	static String ratingText(double rating) {
		return String.format(java.util.Locale.US, "%.1f", rating);
	}

	// How a reviewer is shown publicly: first name and last initial, e.g. "Arnold A."
	static String reviewerName(String firstName, String lastName) {
		String first = has(firstName) ? firstName.trim() : "Customer";
		return has(lastName) ? first + " " + Character.toUpperCase(lastName.trim().charAt(0)) + "." : first;
	}

	// ---------- Icons (from the Lucide icon set, ISC licence) ----------

	static String icon(String name) {
		String body;
		switch (name) {
			case "cpu":      body = "<rect width=\"16\" height=\"16\" x=\"4\" y=\"4\" rx=\"2\"/><rect width=\"6\" height=\"6\" x=\"9\" y=\"9\" rx=\"1\"/><path d=\"M15 2v2\"/><path d=\"M15 20v2\"/><path d=\"M2 15h2\"/><path d=\"M2 9h2\"/><path d=\"M20 15h2\"/><path d=\"M20 9h2\"/><path d=\"M9 2v2\"/><path d=\"M9 20v2\"/>"; break;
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
			case "star":     body = "<polygon points=\"12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2\"/>"; break;
			case "message":  body = "<path d=\"M7.9 20A9 9 0 1 0 4 16.1L2 22Z\"/>"; break;
			case "package":  body = "<path d=\"m7.5 4.27 9 5.15\"/><path d=\"M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16Z\"/><path d=\"m3.3 7 8.7 5 8.7-5\"/><path d=\"M12 22V12\"/>"; break;
			case "warehouse": body = "<path d=\"M22 8.35V20a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V8.35A2 2 0 0 1 3.26 6.5l8-3.2a2 2 0 0 1 1.48 0l8 3.2A2 2 0 0 1 22 8.35Z\"/><path d=\"M6 18h12\"/><path d=\"M6 14h12\"/><rect width=\"12\" height=\"12\" x=\"6\" y=\"10\"/>"; break;
			case "image":    body = "<rect width=\"18\" height=\"18\" x=\"3\" y=\"3\" rx=\"2\" ry=\"2\"/><circle cx=\"9\" cy=\"9\" r=\"2\"/><path d=\"m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21\"/>"; break;
			case "upload":   body = "<path d=\"M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4\"/><polyline points=\"17 8 12 3 7 8\"/><line x1=\"12\" x2=\"12\" y1=\"3\" y2=\"15\"/>"; break;
			case "table":    body = "<path d=\"M12 3v18\"/><rect width=\"18\" height=\"18\" x=\"3\" y=\"3\" rx=\"2\"/><path d=\"M3 9h18\"/><path d=\"M3 15h18\"/>"; break;
			case "dashboard": body = "<rect width=\"7\" height=\"9\" x=\"3\" y=\"3\" rx=\"1\"/><rect width=\"7\" height=\"5\" x=\"14\" y=\"3\" rx=\"1\"/><rect width=\"7\" height=\"9\" x=\"14\" y=\"12\" rx=\"1\"/><rect width=\"7\" height=\"5\" x=\"3\" y=\"16\" rx=\"1\"/>"; break;
			case "shield":   body = "<path d=\"M20 13c0 5-3.5 7.5-7.66 8.95a1 1 0 0 1-.67-.01C7.5 20.5 4 18 4 13V6a1 1 0 0 1 1-1c2 0 4.5-1.2 6.24-2.72a1.17 1.17 0 0 1 1.52 0C14.51 3.81 17 5 19 5a1 1 0 0 1 1 1z\"/>"; break;
			case "tick":     body = "<path d=\"M20 6 9 17l-5-5\"/>"; break;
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
			case "CPUs":           return new String[] {"#e7f0fd", "#1e4f91"};   // blue
			case "Graphics Cards": return new String[] {"#e6f4ea", "#1d6b3e"};   // green
			case "Motherboards":   return new String[] {"#efeafd", "#4b3a99"};   // lavender
			case "Memory":         return new String[] {"#fdf3dc", "#8a5a00"};   // amber
			case "Storage":        return new String[] {"#e2f4f4", "#0f5f63"};   // teal
			case "Power Supplies": return new String[] {"#fdeaea", "#9b2c2c"};   // red
			case "Cases":          return new String[] {"#f5ede1", "#7a5a32"};   // tan
			case "Cooling":        return new String[] {"#fbe9f0", "#8b2252"};   // pink
			default:               return new String[] {"#eef1ef", "#5d6b66"};   // grey
		}
	}

	// Up to two initials, e.g. "Fractal Design North" -> "FD"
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
