<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.ArrayList, java.util.List" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="adminAuth.jsp" %>
<%@ include file="reportQueries.jsp" %>
<%
	/*
		Sales reports with charts. The page loads with the report for the period in its URL; after that,
		changing a filter fetches reportData.jsp in the background and re-draws every chart and figure
		(see the script at the bottom). The charts are drawn by js/charts.js from the report's JSON.
	*/
	String period = request.getParameter("period");
	String fromParam = request.getParameter("from");
	String toParam = request.getParameter("to");
	if (period == null || period.isEmpty()) period = has(fromParam) || has(toParam) ? "custom" : "all";
	boolean byMonth = "month".equals(request.getParameter("group"));

	String filterError = null;
	java.sql.Date[] range;
	try {
		range = periodRange(period, fromParam, toParam);
	} catch (IllegalArgumentException e) {
		filterError = e.getMessage();
		period = "all";
		range = new java.sql.Date[] { null, null };
	}

	String report = null, dbError = null;
	List<Integer> years = new ArrayList<>();   // years with orders, for the period menu
	try (Connection conn = openConnection()) {
		try (Statement stmt = conn.createStatement();
			 ResultSet rs = stmt.executeQuery("SELECT DISTINCT YEAR(orderDate) AS y FROM ordersummary WHERE orderDate IS NOT NULL ORDER BY y DESC")) {
			while (rs.next()) years.add(rs.getInt("y"));
		}
		report = reportJson(conn, range[0], range[1], byMonth);
	} catch (SQLException e) {
		dbError = e.getMessage();
	}

	// {value, label} for the period menu
	List<String[]> periods = new ArrayList<>();
	periods.add(new String[] {"all", "All time"});
	periods.add(new String[] {"30d", "Last 30 days"});
	periods.add(new String[] {"90d", "Last 90 days"});
	periods.add(new String[] {"12m", "Last 12 months"});
	for (int y : years) periods.add(new String[] {"y" + y, String.valueOf(y)});
	if (period.matches("y\\d{4}") && !years.contains(Integer.valueOf(period.substring(1))))
		periods.add(new String[] {period, period.substring(1)});   // a year from the URL with no orders
	periods.add(new String[] {"custom", "Custom range…"});
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Sales Reports &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
	<div class="page-head">
		<h1>Sales reports</h1>
		<p class="lede">How the store is selling: revenue over time, by category, product and customer.</p>
	</div>

	<%@ include file="adminNav.jsp" %>

<% if (dbError != null) { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><strong>Couldn't load the report.</strong><%= esc(dbError) %></div></div>
<% } else { %>
	<%-- Filters scope everything below them. Without JavaScript, Apply reloads the page with them. --%>
	<form class="report-filters" id="report-filters" method="get" action="reports.jsp">
		<div class="filter">
			<label for="period">Period</label>
			<select class="input select" id="period" name="period">
			<% for (String[] p : periods) { %>
				<option value="<%= esc(p[0]) %>"<%= p[0].equals(period) ? " selected" : "" %>><%= esc(p[1]) %></option>
			<% } %>
			</select>
		</div>
		<div class="filter filter-dates" id="custom-range"<%= period.equals("custom") ? "" : " hidden" %>>
			<div>
				<label for="from">From</label>
				<input class="input" type="date" id="from" name="from" value="<%= range[0] != null ? range[0] : "" %>">
			</div>
			<div>
				<label for="to">To</label>
				<input class="input" type="date" id="to" name="to" value="<%= range[1] != null ? range[1] : "" %>">
			</div>
		</div>
		<fieldset class="filter segmented">
			<legend>Sales over time by</legend>
			<div class="segmented-options">
				<input type="radio" id="group-day" name="group" value="day"<%= byMonth ? "" : " checked" %>><label for="group-day">Day</label>
				<input type="radio" id="group-month" name="group" value="month"<%= byMonth ? " checked" : "" %>><label for="group-month">Month</label>
			</div>
		</fieldset>
		<noscript><button class="btn btn-primary" type="submit">Apply</button></noscript>
		<p class="filter-range" id="report-range" aria-live="polite"></p>
	</form>

	<div class="alert alert-error" id="report-error" role="alert"<%= filterError == null ? " hidden" : "" %>>
		<%= icon("alert") %><div id="report-error-text"><%= filterError != null ? esc(filterError) + " Showing all time instead." : "" %></div>
	</div>

	<div class="report-body" id="report-body">
		<section class="card stats stats-standalone stats-4" aria-label="Totals for the period">
			<div class="stat">
				<div class="stat-label">Revenue</div>
				<div class="stat-value" id="kpi-revenue">&ndash;</div>
			</div>
			<div class="stat">
				<div class="stat-label">Orders</div>
				<div class="stat-value" id="kpi-orders">&ndash;</div>
				<div class="stat-sub" id="kpi-customers"></div>
			</div>
			<div class="stat">
				<div class="stat-label">Average order</div>
				<div class="stat-value" id="kpi-average">&ndash;</div>
			</div>
			<div class="stat">
				<div class="stat-label">Items sold</div>
				<div class="stat-value" id="kpi-units">&ndash;</div>
			</div>
		</section>

<%
	// {id, heading, description, wide}. Each card holds its chart and, behind the Table button, the same numbers as a table.
	String[][] charts = {
		{"timeline",   "Sales over time",       "", "wide"},
		{"categories", "Revenue by category",   "Value of the items sold in each category", ""},
		{"products",   "Best-selling products", "Top 8 by revenue", ""},
		{"customers",  "Top customers",         "Top 5 by total spent", ""},
		{"weekdays",   "Sales by day of week",  "Revenue on each day of the week", ""},
	};
	for (String[] c : charts) { %>
		<section class="card chart-card<%= c[3].equals("wide") ? " chart-card-wide" : "" %>" id="card-<%= c[0] %>">
			<div class="card-head card-head-row">
				<div>
					<h2 id="title-<%= c[0] %>"><%= c[1] %></h2>
					<p id="sub-<%= c[0] %>"><%= c[2] %></p>
				</div>
				<button class="btn btn-ghost btn-sm" type="button" data-view-toggle="<%= c[0] %>" aria-pressed="false"><%= icon("table") %><span>Table</span></button>
			</div>
			<div class="card-body">
				<div class="chart" id="chart-<%= c[0] %>"><noscript><p class="chart-empty">Turn on JavaScript to see this chart.</p></noscript></div>
				<div class="chart-table table-wrap" id="table-<%= c[0] %>" hidden></div>
			</div>
		</section>
<%	} %>
	</div>

	<script type="application/json" id="report-data"><%= report %></script>
<% } %>
</main>

<%@ include file="footer.jsp" %>

<% if (dbError == null) { %>
<script src="js/charts.js"></script>
<script>
(function () {
	var form = document.getElementById('report-filters');
	var periodSelect = document.getElementById('period');
	var customRange = document.getElementById('custom-range');
	var fromInput = document.getElementById('from');
	var toInput = document.getElementById('to');
	var rangeText = document.getElementById('report-range');
	var body = document.getElementById('report-body');
	var errorBox = document.getElementById('report-error');
	var errorText = document.getElementById('report-error-text');

	// ---------- Formatting ----------

	var money = new Intl.NumberFormat('en-CA', { style: 'currency', currency: 'CAD' });
	var wholeMoney = new Intl.NumberFormat('en-CA', { style: 'currency', currency: 'CAD', maximumFractionDigits: 0 });
	var number = new Intl.NumberFormat('en-CA');
	var MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
	var MONTH_NAMES = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
	var DAYS = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

	function formatMoney(v) { return money.format(v); }
	// Axis ticks: whole dollars, compact from $10K
	function axisMoney(v) {
		if (v >= 10000) return '$' + number.format(v / 1000) + 'K';
		return v % 1 === 0 ? wholeMoney.format(v) : money.format(v);
	}
	function count(n, word) { return number.format(n) + ' ' + word + (n === 1 ? '' : 's'); }

	// "2019-10-15" -> {y: 2019, m: 9, d: 15}, read as a calendar date (new Date() would shift it by time zone)
	function parts(iso) { var p = iso.split('-'); return { y: +p[0], m: +p[1] - 1, d: +p[2] }; }
	function weekdayOf(p) { return DAYS[(new Date(p.y, p.m, p.d).getDay() + 6) % 7]; }
	function dayText(iso) { var p = parts(iso); return MONTHS[p.m] + ' ' + p.d + ', ' + p.y; }

	// ---------- Drawing the report ----------

	function setText(id, text) { document.getElementById(id).textContent = text; }

	// The same numbers as a table, for the Table button. Cells are set with textContent.
	function fillTable(id, headings, rows, numeric) {
		var container = document.getElementById('table-' + id);
		container.replaceChildren();
		var table = document.createElement('table');
		table.className = 'table';
		var head = table.createTHead().insertRow();
		headings.forEach(function (h, i) {
			var th = document.createElement('th');
			th.textContent = h;
			if (numeric[i]) th.className = 'num';
			head.appendChild(th);
		});
		var tbody = table.createTBody();
		rows.forEach(function (cells) {
			var tr = tbody.insertRow();
			cells.forEach(function (text, i) {
				var td = tr.insertCell();
				td.textContent = text;
				if (numeric[i]) td.className = 'num';
			});
		});
		if (!rows.length) {
			var td = tbody.insertRow().insertCell();
			td.colSpan = headings.length;
			td.className = 'muted';
			td.textContent = 'No orders in this period.';
		}
		container.appendChild(table);
	}

	function render(data) {
		var k = data.kpis;
		var byMonth = data.group === 'month';
		var empty = 'No orders in this period.';

		// The period, e.g. "Oct 15, 2019 – Oct 17, 2019"
		var range = !data.from && !data.to ? 'All time'
			: !data.from ? 'Up to ' + dayText(data.to)
			: !data.to ? 'From ' + dayText(data.from)
			: dayText(data.from) + ' – ' + dayText(data.to);
		rangeText.textContent = range + ' · ' + count(k.orders, 'order');

		setText('kpi-revenue', money.format(k.revenue));
		setText('kpi-orders', number.format(k.orders));
		setText('kpi-customers', k.orders ? 'from ' + count(k.customers, 'customer') : '');
		setText('kpi-average', k.orders ? money.format(k.revenue / k.orders) : '–');
		setText('kpi-units', number.format(k.units));

		// Sales over time. Only days (months) with orders have a column, so label them with their dates.
		var years = {};
		data.timeline.forEach(function (r) { years[r.period.slice(0, 4)] = true; });
		var manyYears = Object.keys(years).length > 1;
		var timeLabel = byMonth
			? function (iso) { var p = parts(iso); return MONTHS[p.m] + (manyYears ? " '" + String(p.y).slice(2) : ''); }
			: function (iso) { var p = parts(iso); return MONTHS[p.m] + ' ' + p.d + (manyYears ? " '" + String(p.y).slice(2) : ''); };
		var timeLong = byMonth
			? function (iso) { var p = parts(iso); return MONTH_NAMES[p.m] + ' ' + p.y; }
			: function (iso) { return weekdayOf(parts(iso)) + ', ' + dayText(iso); };
		setText('sub-timeline', 'Revenue per ' + (byMonth ? 'month' : 'day') + ', for ' + (byMonth ? 'months' : 'days') + ' with orders');

		Charts.columns(document.getElementById('chart-timeline'), data.timeline.map(function (r) {
			return { label: r.period, value: r.revenue, detail: count(r.orders, 'order') };
		}), {
			label: 'Revenue per ' + (byMonth ? 'month' : 'day'),
			format: formatMoney, axisFormat: axisMoney, shortLabel: timeLabel, longLabel: timeLong, empty: empty
		});
		fillTable('timeline', [byMonth ? 'Month' : 'Day', 'Orders', 'Revenue'], data.timeline.map(function (r) {
			return [timeLong(r.period), number.format(r.orders), money.format(r.revenue)];
		}), [false, true, true]);

		// Revenue by category, with each one's share of all category revenue
		var categoryTotal = 0;
		data.categories.forEach(function (r) { categoryTotal += r.revenue; });
		function share(v) { return categoryTotal > 0 ? Math.round(100 * v / categoryTotal) + '%' : '0%'; }
		Charts.bars(document.getElementById('chart-categories'), data.categories.map(function (r) {
			return { label: r.name, value: r.revenue, detail: count(r.units, 'item') + ' · ' + share(r.revenue) + ' of revenue' };
		}), { format: formatMoney, empty: empty });
		fillTable('categories', ['Category', 'Items sold', 'Revenue', 'Share'], data.categories.map(function (r) {
			return [r.name, number.format(r.units), money.format(r.revenue), share(r.revenue)];
		}), [false, true, true, true]);

		Charts.bars(document.getElementById('chart-products'), data.products.map(function (r) {
			return { label: r.name, value: r.revenue, detail: count(r.units, 'item') + ' sold', id: r.id };
		}), { format: formatMoney, empty: empty, href: function (r) { return 'product.jsp?id=' + r.id; } });
		fillTable('products', ['Product', 'Items sold', 'Revenue'], data.products.map(function (r) {
			return [r.name, number.format(r.units), money.format(r.revenue)];
		}), [false, true, true]);

		Charts.bars(document.getElementById('chart-customers'), data.customers.map(function (r) {
			return { label: r.name, value: r.revenue, detail: count(r.orders, 'order') };
		}), { format: formatMoney, empty: empty });
		fillTable('customers', ['Customer', 'Orders', 'Total spent'], data.customers.map(function (r) {
			return [r.name, number.format(r.orders), money.format(r.revenue)];
		}), [false, true, true]);

		// Every day of the week has a column (0 when nothing sold), unless the period has no orders at all
		var weekdays = k.orders ? data.weekdays : [];
		Charts.columns(document.getElementById('chart-weekdays'), weekdays.map(function (r) {
			return { label: DAYS[r.day], value: r.revenue, detail: count(r.orders, 'order') };
		}), {
			label: 'Revenue by day of week',
			format: formatMoney, axisFormat: axisMoney, shortLabel: function (d) { return d.slice(0, 3); }, empty: empty
		});
		fillTable('weekdays', ['Day', 'Orders', 'Revenue'], weekdays.map(function (r) {
			return [DAYS[r.day], number.format(r.orders), money.format(r.revenue)];
		}), [false, true, true]);
	}

	// ---------- Chart / table toggle ----------

	document.addEventListener('click', function (event) {
		var button = event.target.closest('[data-view-toggle]');
		if (!button) return;
		var id = button.getAttribute('data-view-toggle');
		var showTable = button.getAttribute('aria-pressed') !== 'true';
		button.setAttribute('aria-pressed', String(showTable));
		button.querySelector('span').textContent = showTable ? 'Chart' : 'Table';
		document.getElementById('chart-' + id).hidden = showTable;
		document.getElementById('table-' + id).hidden = !showTable;
		Charts.hideTip();
		if (!showTable) Charts.redraw(document.getElementById('chart-' + id));   // its width may have changed while hidden
	});

	// ---------- Filters ----------

	var pending = null;

	function groupValue() { return form.querySelector('input[name="group"]:checked').value; }

	function showError(message) {
		errorText.textContent = message;
		errorBox.hidden = !message;
	}

	function load() {
		var params = new URLSearchParams();
		params.set('period', periodSelect.value);
		if (periodSelect.value === 'custom') {
			if (fromInput.value) params.set('from', fromInput.value);
			if (toInput.value) params.set('to', toInput.value);
			if (fromInput.value && toInput.value && fromInput.value > toInput.value) {
				showError('The start date must be on or before the end date.');
				return;
			}
		}
		params.set('group', groupValue());
		history.replaceState(null, '', 'reports.jsp?' + params);   // so reloading or sharing the link keeps the filters

		if (pending) pending.abort();
		var request = pending = new AbortController();
		body.setAttribute('aria-busy', 'true');   // keep the old report, dimmed, until the new one arrives

		fetch('reportData.jsp?' + params, { headers: { Accept: 'application/json' }, signal: request.signal })
			.then(function (response) {
				return response.json().catch(function () { return {}; }).then(function (json) {
					if (!response.ok) throw new Error(json.error || 'The server answered ' + response.status + '.');
					return json;
				});
			})
			.then(function (data) {
				showError('');
				render(data);
			})
			.catch(function (error) {
				if (error.name === 'AbortError') return;
				showError('Couldn’t update the report. ' + error.message);
			})
			.finally(function () {
				if (pending === request) {
					pending = null;
					body.removeAttribute('aria-busy');
				}
			});
	}

	periodSelect.addEventListener('change', function () {
		customRange.hidden = periodSelect.value !== 'custom';
		if (periodSelect.value === 'custom') fromInput.focus();
		load();
	});
	fromInput.addEventListener('change', load);
	toInput.addEventListener('change', load);
	form.addEventListener('change', function (event) { if (event.target.name === 'group') load(); });
	form.addEventListener('submit', function (event) { event.preventDefault(); load(); });

	render(JSON.parse(document.getElementById('report-data').textContent));
})();
</script>
<% } %>

</body>
</html>
