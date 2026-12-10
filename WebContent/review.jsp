<%@ page trimDirectiveWhitespaces="true" import="java.util.LinkedHashMap, java.util.Map" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="util.jsp" %>
<%!
	static final int COMMENT_MIN = 10, COMMENT_MAX = 1000;   // review.reviewComment is VARCHAR(1000)

	// {"error": message, "errors": {field: message}}
	static String errorsJson(String message, Map<String, String> errors) {
		StringBuilder sb = new StringBuilder("{\"error\": ").append(json(message)).append(", \"errors\": {");
		boolean first = true;
		for (Map.Entry<String, String> e : errors.entrySet()) {
			sb.append(first ? "" : ", ").append(json(e.getKey())).append(": ").append(json(e.getValue()));
			first = false;
		}
		return sb.append("}}").toString();
	}
%>
<%
	/*
		Post a review of a product: POST productId=..&rating=1..5&comment=...
		Who may review: a logged-in customer who has bought the product (it is in one of their orders), once per product.
		The rating must be 1 to 5 stars and the comment 10 to 1000 characters. The database checks the rating and
		one-review-per-customer too (constraints on the review table).

		product.jsp sends the form in the background and asks for JSON: {"ok": true}, or {"error", "errors": {field: message}}.
		A plain form post goes back to the product page, with the outcome kept in the session for it to show.
		Opening review.jsp?productId=.. (e.g. the "Log in to review" link) goes to the product's review form.
	*/
	request.setCharacterEncoding("UTF-8");
	boolean replyJson = wantsJson(request);
	String userid = (String) session.getAttribute("authenticatedUser");

	int productId;
	try {
		productId = Integer.parseInt(request.getParameter("productId").trim());
	} catch (NumberFormatException | NullPointerException e) {
		if (replyJson) sendJsonError(out, response, HttpServletResponse.SC_BAD_REQUEST, "Choose a product to review.");
		else response.sendRedirect("listprod.jsp");
		return;
	}
	String productPage = "product.jsp?id=" + productId + "#write-review";

	// Reviewing needs a login; come back to the product's review form afterwards
	if (userid == null) {
		if (replyJson) {
			sendJsonError(out, response, HttpServletResponse.SC_UNAUTHORIZED, "Please log in to write a review.");
			return;
		}
		session.setAttribute("loginMessage", "Please log in to write a review.");
		session.setAttribute("loginRedirect", "review.jsp?productId=" + productId);
		response.sendRedirect("login.jsp");
		return;
	}

	if (!"POST".equalsIgnoreCase(request.getMethod())) {
		response.sendRedirect(productPage);
		return;
	}

	// ---------- 1. Check the rating and comment ----------
	Map<String, String> errors = new LinkedHashMap<>();
	String ratingParam = request.getParameter("rating");
	String comment = request.getParameter("comment") == null ? "" : request.getParameter("comment").trim();
	int rating = 0;
	try {
		rating = Integer.parseInt(ratingParam.trim());
	} catch (NumberFormatException | NullPointerException e) { /* checked below */ }
	if (rating < 1 || rating > 5) errors.put("rating", "Choose a rating from 1 to 5 stars.");
	if (comment.isEmpty()) errors.put("comment", "Tell other shoppers what you thought.");
	else if (comment.length() < COMMENT_MIN) errors.put("comment", "Write at least " + COMMENT_MIN + " characters.");
	else if (comment.length() > COMMENT_MAX) errors.put("comment", "Keep it to " + COMMENT_MAX + " characters (it has " + comment.length() + ").");

	int status = HttpServletResponse.SC_OK;
	String error = errors.isEmpty() ? null : "Please fix the highlighted fields.";
	if (!errors.isEmpty()) status = HttpServletResponse.SC_BAD_REQUEST;

	// ---------- 2. Check who is reviewing, then save ----------
	if (error == null) {
		try (Connection conn = openConnection()) {
			PreparedStatement who = conn.prepareStatement(
					"SELECT c.customerId, p.productName, "
					+ "(SELECT COUNT(*) FROM orderproduct op JOIN ordersummary os ON os.orderId = op.orderId "
					+ " WHERE os.customerId = c.customerId AND op.productId = p.productId) AS timesBought "
					+ "FROM customer c CROSS JOIN product p WHERE c.userid = ? AND p.productId = ?");
			who.setString(1, userid);
			who.setInt(2, productId);
			ResultSet rs = who.executeQuery();

			if (!rs.next()) {
				status = HttpServletResponse.SC_NOT_FOUND;
				error = "That product no longer exists.";
			} else if (rs.getInt("timesBought") == 0) {
				status = HttpServletResponse.SC_FORBIDDEN;
				error = "Only customers who have bought " + rs.getString("productName") + " can review it.";
			} else {
				// Adds the review only if they haven't reviewed this product; the locks stop two posts at once both getting in
				int customerId = rs.getInt("customerId");
				PreparedStatement insert = conn.prepareStatement(
						"INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) "
						+ "SELECT ?, ?, ?, ?, ? WHERE NOT EXISTS "
						+ "(SELECT 1 FROM review WITH (UPDLOCK, HOLDLOCK) WHERE customerId = ? AND productId = ?)");
				insert.setInt(1, rating);
				insert.setTimestamp(2, new Timestamp(System.currentTimeMillis()));
				insert.setInt(3, customerId);
				insert.setInt(4, productId);
				insert.setString(5, comment);
				insert.setInt(6, customerId);
				insert.setInt(7, productId);
				if (insert.executeUpdate() == 0) {
					status = HttpServletResponse.SC_CONFLICT;
					error = "You've already reviewed " + rs.getString("productName") + ". Each customer can review a product once.";
				}
			}
		} catch (SQLException e) {
			status = HttpServletResponse.SC_INTERNAL_SERVER_ERROR;
			error = "Database error, your review wasn't posted: " + e.getMessage();
		}
	}

	// ---------- 3. Reply ----------
	if (replyJson) {
		if (error == null) sendJson(out, response, HttpServletResponse.SC_OK, "{\"ok\": true}");
		else sendJson(out, response, status, errorsJson(error, errors));
		return;
	}

	// Without JavaScript: the product page shows the outcome once (see product.jsp)
	session.setAttribute("reviewProduct", productId);
	if (error == null) {
		session.setAttribute("reviewMessage", "Thanks! Your review has been posted.");
	} else {
		Map<String, String> values = new LinkedHashMap<>();
		values.put("rating", ratingParam == null ? "" : ratingParam);
		values.put("comment", comment);
		session.setAttribute("reviewError", error);
		session.setAttribute("reviewErrors", errors);
		session.setAttribute("reviewValues", values);
	}
	response.sendRedirect(productPage);
%>
