<%--
	The sales report as JSON, for reports.jsp (first load) and reportData.jsp (each change of the filters).
	Include after jdbc.jsp and util.jsp. Every figure covers the orders placed from `from` to `to`
	(whole days, both included; null means no limit on that side):

	{"from": "2019-10-01" or null, "to": ..., "group": "day" or "month",
	 "kpis": {"revenue", "orders", "customers", "units"},
	 "timeline":   [{"period": "2019-10-15", "revenue", "orders"}],         one per day (or month) with orders
	 "weekdays":   [{"day": 0 (Monday) .. 6 (Sunday), "revenue", "orders"}], all seven days
	 "categories": [{"name", "revenue", "units"}],                           by revenue
	 "products":   [{"id", "name", "revenue", "units"}],                     top 8 by revenue
	 "customers":  [{"id", "name", "revenue", "orders"}]}                    top 5 by spend
--%>
<%!
	// A yyyy-MM-dd date from the request, or null if it is missing or not a real date
	static java.sql.Date parseDay(String s) {
		if (s == null || s.trim().isEmpty()) return null;
		try {
			return java.sql.Date.valueOf(java.time.LocalDate.parse(s.trim()));
		} catch (java.time.format.DateTimeParseException e) {
			return null;
		}
	}

	// The first and last day of a period chosen on reports.jsp, either may be null (no limit):
	// all (all time), 30d / 90d (the last 30 / 90 days), 12m (the last 12 months), y2019 (one year),
	// or custom (fromParam to toParam). Throws IllegalArgumentException with a message for the user.
	static java.sql.Date[] periodRange(String period, String fromParam, String toParam) {
		java.time.LocalDate today = java.time.LocalDate.now();
		if (period == null || period.isEmpty())
			period = has(fromParam) || has(toParam) ? "custom" : "all";

		if (period.equals("all")) return new java.sql.Date[] { null, null };
		if (period.equals("30d")) return new java.sql.Date[] { java.sql.Date.valueOf(today.minusDays(29)), java.sql.Date.valueOf(today) };
		if (period.equals("90d")) return new java.sql.Date[] { java.sql.Date.valueOf(today.minusDays(89)), java.sql.Date.valueOf(today) };
		if (period.equals("12m")) return new java.sql.Date[] { java.sql.Date.valueOf(today.minusMonths(12).plusDays(1)), java.sql.Date.valueOf(today) };
		if (period.matches("y\\d{4}")) {
			int year = Integer.parseInt(period.substring(1));
			return new java.sql.Date[] { java.sql.Date.valueOf(java.time.LocalDate.of(year, 1, 1)), java.sql.Date.valueOf(java.time.LocalDate.of(year, 12, 31)) };
		}
		if (!period.equals("custom")) throw new IllegalArgumentException("Unknown period \"" + period + "\".");

		java.sql.Date from = parseDay(fromParam), to = parseDay(toParam);
		if ((has(fromParam) && from == null) || (has(toParam) && to == null))
			throw new IllegalArgumentException("Dates must be real dates, written like 2019-10-15.");
		if (from != null && to != null && from.after(to))
			throw new IllegalArgumentException("The start date must be on or before the end date.");
		return new java.sql.Date[] { from, to };
	}

	// SQL that limits ordersummary os to the period; bindPeriod() fills in its parameters
	static String periodWhere(java.sql.Date from, java.sql.Date to) {
		return " WHERE 1 = 1"
				+ (from != null ? " AND os.orderDate >= ?" : "")
				+ (to != null ? " AND os.orderDate < DATEADD(day, 1, ?)" : "");   // up to the end of that day
	}

	static void bindPeriod(PreparedStatement ps, java.sql.Date from, java.sql.Date to) throws SQLException {
		int p = 1;
		if (from != null) ps.setDate(p++, from);
		if (to != null) ps.setDate(p++, to);
	}

	static String amount(java.math.BigDecimal d) {
		return d == null ? "0" : d.setScale(2, java.math.RoundingMode.HALF_UP).toPlainString();
	}

	static String reportJson(Connection conn, java.sql.Date from, java.sql.Date to, boolean byMonth) throws SQLException {
		String where = periodWhere(from, to);
		String period = byMonth ? "DATEFROMPARTS(YEAR(os.orderDate), MONTH(os.orderDate), 1)" : "CAST(os.orderDate AS DATE)";
		// 0 = Monday ... 6 = Sunday, whatever the server's first day of the week (@@DATEFIRST) is
		String weekday = "(DATEPART(weekday, os.orderDate) + @@DATEFIRST + 5) % 7";

		// The period the figures cover, as the page shows it
		StringBuilder sb = new StringBuilder("{\"from\": ").append(json(from == null ? null : from.toString()))
				.append(", \"to\": ").append(json(to == null ? null : to.toString()))
				.append(", \"group\": ").append(json(byMonth ? "month" : "day")).append(", ");

		// Headline figures
		String kpiSql = "SELECT COUNT(*) AS orders, ISNULL(SUM(os.totalAmount), 0) AS revenue, "
				+ "COUNT(DISTINCT os.customerId) AS customers, "
				+ "ISNULL((SELECT SUM(op.quantity) FROM orderproduct op JOIN ordersummary os ON os.orderId = op.orderId"
				+ where + "), 0) AS units "
				+ "FROM ordersummary os" + where;
		try (PreparedStatement ps = conn.prepareStatement(kpiSql)) {
			// The period's parameters appear twice: in the subquery, then in the outer query
			int p = 1;
			for (int i = 0; i < 2; i++) {
				if (from != null) ps.setDate(p++, from);
				if (to != null) ps.setDate(p++, to);
			}
			try (ResultSet rs = ps.executeQuery()) {
				rs.next();
				sb.append("\"kpis\": {\"revenue\": ").append(amount(rs.getBigDecimal("revenue")))
				  .append(", \"orders\": ").append(rs.getInt("orders"))
				  .append(", \"customers\": ").append(rs.getInt("customers"))
				  .append(", \"units\": ").append(rs.getInt("units")).append("}");
			}
		}

		// Sales over time
		sb.append(", \"timeline\": [");
		try (PreparedStatement ps = conn.prepareStatement(
				"SELECT " + period + " AS period, SUM(os.totalAmount) AS revenue, COUNT(*) AS orders "
				+ "FROM ordersummary os" + where + " GROUP BY " + period + " ORDER BY period")) {
			bindPeriod(ps, from, to);
			try (ResultSet rs = ps.executeQuery()) {
				for (boolean first = true; rs.next(); first = false)
					sb.append(first ? "" : ", ")
					  .append("{\"period\": ").append(json(rs.getDate("period").toString()))
					  .append(", \"revenue\": ").append(amount(rs.getBigDecimal("revenue")))
					  .append(", \"orders\": ").append(rs.getInt("orders")).append("}");
			}
		}

		// Sales by day of the week: all seven days, 0 for days without orders
		String[] dayRevenue = new String[7];
		int[] dayOrders = new int[7];
		try (PreparedStatement ps = conn.prepareStatement(
				"SELECT " + weekday + " AS day, SUM(os.totalAmount) AS revenue, COUNT(*) AS orders "
				+ "FROM ordersummary os" + where + " GROUP BY " + weekday)) {
			bindPeriod(ps, from, to);
			try (ResultSet rs = ps.executeQuery()) {
				while (rs.next()) {
					int d = rs.getInt("day");
					dayRevenue[d] = amount(rs.getBigDecimal("revenue"));
					dayOrders[d] = rs.getInt("orders");
				}
			}
		}
		sb.append("], \"weekdays\": [");
		for (int d = 0; d < 7; d++)
			sb.append(d == 0 ? "" : ", ").append("{\"day\": ").append(d)
			  .append(", \"revenue\": ").append(dayRevenue[d] == null ? "0" : dayRevenue[d])
			  .append(", \"orders\": ").append(dayOrders[d]).append("}");

		// Revenue by category, from the order lines
		sb.append("], \"categories\": [");
		try (PreparedStatement ps = conn.prepareStatement(
				"SELECT ISNULL(c.categoryName, 'Uncategorized') AS name, SUM(op.quantity * op.price) AS revenue, "
				+ "SUM(op.quantity) AS units "
				+ "FROM orderproduct op JOIN ordersummary os ON os.orderId = op.orderId "
				+ "JOIN product p ON p.productId = op.productId LEFT JOIN category c ON c.categoryId = p.categoryId"
				+ where + " GROUP BY c.categoryName ORDER BY revenue DESC, name")) {
			bindPeriod(ps, from, to);
			try (ResultSet rs = ps.executeQuery()) {
				for (boolean first = true; rs.next(); first = false)
					sb.append(first ? "" : ", ")
					  .append("{\"name\": ").append(json(rs.getString("name")))
					  .append(", \"revenue\": ").append(amount(rs.getBigDecimal("revenue")))
					  .append(", \"units\": ").append(rs.getInt("units")).append("}");
			}
		}

		// Best-selling products
		sb.append("], \"products\": [");
		try (PreparedStatement ps = conn.prepareStatement(
				"SELECT TOP 8 p.productId, p.productName, SUM(op.quantity * op.price) AS revenue, SUM(op.quantity) AS units "
				+ "FROM orderproduct op JOIN ordersummary os ON os.orderId = op.orderId "
				+ "JOIN product p ON p.productId = op.productId"
				+ where + " GROUP BY p.productId, p.productName ORDER BY revenue DESC, units DESC, p.productName")) {
			bindPeriod(ps, from, to);
			try (ResultSet rs = ps.executeQuery()) {
				for (boolean first = true; rs.next(); first = false)
					sb.append(first ? "" : ", ")
					  .append("{\"id\": ").append(rs.getInt("productId"))
					  .append(", \"name\": ").append(json(rs.getString("productName")))
					  .append(", \"revenue\": ").append(amount(rs.getBigDecimal("revenue")))
					  .append(", \"units\": ").append(rs.getInt("units")).append("}");
			}
		}

		// Top customers
		sb.append("], \"customers\": [");
		try (PreparedStatement ps = conn.prepareStatement(
				"SELECT TOP 5 c.customerId, c.firstName, c.lastName, SUM(os.totalAmount) AS revenue, COUNT(*) AS orders "
				+ "FROM ordersummary os JOIN customer c ON c.customerId = os.customerId"
				+ where + " GROUP BY c.customerId, c.firstName, c.lastName ORDER BY revenue DESC, orders DESC, c.lastName")) {
			bindPeriod(ps, from, to);
			try (ResultSet rs = ps.executeQuery()) {
				for (boolean first = true; rs.next(); first = false) {
					String name = (has(rs.getString("firstName")) ? rs.getString("firstName") + " " : "")
							+ (has(rs.getString("lastName")) ? rs.getString("lastName") : "");
					sb.append(first ? "" : ", ")
					  .append("{\"id\": ").append(rs.getInt("customerId"))
					  .append(", \"name\": ").append(json(has(name) ? name.trim() : "Customer #" + rs.getInt("customerId")))
					  .append(", \"revenue\": ").append(amount(rs.getBigDecimal("revenue")))
					  .append(", \"orders\": ").append(rs.getInt("orders")).append("}");
				}
			}
		}

		return sb.append("]}").toString();
	}
%>
