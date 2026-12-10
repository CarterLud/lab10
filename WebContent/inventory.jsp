<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.ArrayList, java.util.HashMap, java.util.List, java.util.Map" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="adminAuth.jsp" %>
<%!
	static final int WAREHOUSE_NAME_MAX = 30;   // warehouse.warehouseName is VARCHAR(30)

	static class Warehouse {
		int id, products, units;
		String name;
	}

	static class StockRow {
		int id;
		String name, category, imageUrl;
		boolean hasDbImage;
		Map<Integer, Integer> stock = new HashMap<>();   // warehouseId -> quantity, only where there's a record

		int total() { int t = 0; for (int q : stock.values()) t += q; return t; }

		// none (no record anywhere), out, low or ok; the script below works it out the same way
		String status() {
			if (stock.isEmpty()) return "none";
			int t = total();
			return t == 0 ? "out" : t <= LOW_STOCK ? "low" : "ok";
		}
	}

	static String statusBadge(String status) {
		switch (status) {
			case "none": return "<span class=\"badge badge-danger\">Not stocked</span>";
			case "out":  return "<span class=\"badge badge-danger\">Out of stock</span>";
			case "low":  return "<span class=\"badge badge-warning\">Low stock</span>";
			default:     return "<span class=\"badge badge-success\">In stock</span>";
		}
	}
%>
<%
	/*
		Warehouse inventory: how many of each product every warehouse has. Each number can be changed in place;
		the script at the bottom saves it in the background (updateInventory.jsp) and updates the totals.
		The form at the bottom adds a warehouse (posted here, then back to this page).
	*/
	request.setCharacterEncoding("UTF-8");

	String flash = (String) session.getAttribute("adminMessage");
	session.removeAttribute("adminMessage");
	String warehouseError = null, newWarehouse = "";

	if ("POST".equalsIgnoreCase(request.getMethod()) && "addWarehouse".equals(request.getParameter("action"))) {
		newWarehouse = request.getParameter("warehouseName") == null ? "" : request.getParameter("warehouseName").trim();
		if (newWarehouse.isEmpty()) warehouseError = "Enter a name for the warehouse.";
		else if (newWarehouse.length() > WAREHOUSE_NAME_MAX) warehouseError = "The name can be at most " + WAREHOUSE_NAME_MAX + " characters.";
		else {
			// Adds it only if no warehouse has that name (case is ignored); the locks stop two adds at once both getting in
			try (Connection conn = openConnection()) {
				PreparedStatement insert = conn.prepareStatement("INSERT INTO warehouse (warehouseName) SELECT ? "
						+ "WHERE NOT EXISTS (SELECT 1 FROM warehouse WITH (UPDLOCK, HOLDLOCK) WHERE warehouseName = ?)");
				insert.setString(1, newWarehouse);
				insert.setString(2, newWarehouse);
				if (insert.executeUpdate() == 0) {
					warehouseError = "There's already a warehouse called \"" + newWarehouse + "\".";
				} else {
					session.setAttribute("adminMessage", "Added the warehouse " + newWarehouse + ". Enter its stock in the new column.");
					response.sendRedirect("inventory.jsp");
					return;
				}
			} catch (SQLException e) {
				warehouseError = "Database error, the warehouse wasn't added: " + e.getMessage();
			}
		}
	}

	List<Warehouse> warehouses = new ArrayList<>();
	List<StockRow> products = new ArrayList<>();
	String dbError = null;

	try (Connection conn = openConnection(); Statement stmt = conn.createStatement()) {
		Map<Integer, Warehouse> byId = new HashMap<>();
		try (ResultSet rs = stmt.executeQuery("SELECT w.warehouseId, w.warehouseName, COUNT(pi.productId) AS products, "
				+ "ISNULL(SUM(pi.quantity), 0) AS units FROM warehouse w LEFT JOIN productinventory pi ON pi.warehouseId = w.warehouseId "
				+ "GROUP BY w.warehouseId, w.warehouseName ORDER BY w.warehouseId")) {
			while (rs.next()) {
				Warehouse w = new Warehouse();
				w.id = rs.getInt("warehouseId");
				w.name = rs.getString("warehouseName");
				w.products = rs.getInt("products");
				w.units = rs.getInt("units");
				warehouses.add(w);
				byId.put(w.id, w);
			}
		}

		Map<Integer, StockRow> rows = new HashMap<>();
		try (ResultSet rs = stmt.executeQuery("SELECT p.productId, p.productName, p.productImageURL, c.categoryName, "
				+ "CASE WHEN p.productImage IS NULL THEN 0 ELSE 1 END AS hasDbImage "
				+ "FROM product p LEFT JOIN category c ON c.categoryId = p.categoryId ORDER BY p.productName")) {
			while (rs.next()) {
				StockRow r = new StockRow();
				r.id = rs.getInt("productId");
				r.name = rs.getString("productName");
				r.imageUrl = rs.getString("productImageURL");
				r.category = rs.getString("categoryName");
				r.hasDbImage = rs.getInt("hasDbImage") == 1;
				products.add(r);
				rows.put(r.id, r);
			}
		}
		try (ResultSet rs = stmt.executeQuery("SELECT productId, warehouseId, quantity FROM productinventory")) {
			while (rs.next()) {
				StockRow r = rows.get(rs.getInt("productId"));
				if (r != null) r.stock.put(rs.getInt("warehouseId"), rs.getInt("quantity"));
			}
		}
	} catch (SQLException e) {
		dbError = e.getMessage();
	}

	int totalUnits = 0, outCount = 0, lowCount = 0;
	for (StockRow r : products) {
		totalUnits += r.total();
		String s = r.status();
		if (s.equals("none") || s.equals("out")) outCount++;
		else if (s.equals("low")) lowCount++;
	}
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Inventory &middot; Admin &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
	<div class="page-head">
		<h1>Warehouse inventory</h1>
		<p class="lede">How many of each product every warehouse has. Change a number and it's saved straight away.</p>
	</div>

	<%@ include file="adminNav.jsp" %>

<% if (flash != null) { %>
	<div class="alert alert-success" role="status"><%= icon("check") %><div><%= esc(flash) %></div></div>
<% } %>

<% if (dbError != null) { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><strong>Couldn't load the inventory.</strong><%= esc(dbError) %></div></div>
<% } else { %>
	<section class="card stats stats-standalone stats-4" aria-label="Inventory totals">
		<div class="stat">
			<div class="stat-label">Units in stock</div>
			<div class="stat-value" id="stat-units"><%= String.format("%,d", totalUnits) %></div>
		</div>
		<div class="stat">
			<div class="stat-label">Out of stock</div>
			<div class="stat-value" id="stat-out"><%= outCount %></div>
			<div class="stat-sub">of <%= plural(products.size(), "product") %></div>
		</div>
		<div class="stat">
			<div class="stat-label">Low stock</div>
			<div class="stat-value" id="stat-low"><%= lowCount %></div>
			<div class="stat-sub"><%= LOW_STOCK %> or fewer left</div>
		</div>
		<div class="stat">
			<div class="stat-label">Warehouses</div>
			<div class="stat-value"><%= warehouses.size() %></div>
		</div>
	</section>

	<div class="toolbar section">
		<div class="search-box">
			<%= icon("search") %>
			<input class="input" type="search" id="stock-filter" placeholder="Filter products" aria-label="Filter products">
		</div>
		<fieldset class="segmented">
			<legend class="sr-only">Show</legend>
			<div class="segmented-options">
				<input type="radio" id="show-all" name="show" value="all" checked><label for="show-all">All</label>
				<input type="radio" id="show-low" name="show" value="low"><label for="show-low">Low stock</label>
				<input type="radio" id="show-out" name="show" value="out"><label for="show-out">Out of stock</label>
			</div>
		</fieldset>
		<span class="toolbar-count" id="stock-count" aria-live="polite"><%= plural(products.size(), "product") %></span>
	</div>

	<noscript><div class="alert alert-warning"><%= icon("alert") %><div>Changing stock here needs JavaScript.</div></div></noscript>

	<section class="card card-flush">
		<div class="table-wrap">
			<table class="table inventory-table" id="stock-table">
				<thead>
					<tr>
						<th>Product</th>
					<% for (Warehouse w : warehouses) { %>
						<th class="center"><%= esc(w.name) %></th>
					<% } %>
						<th class="num">Total</th>
						<th>Status</th>
					</tr>
				</thead>
				<tbody>
			<% for (StockRow r : products) {
				String picture = has(r.imageUrl) ? r.imageUrl : r.hasDbImage ? "displayImage.jsp?id=" + r.id : null; %>
					<tr data-id="<%= r.id %>" data-name="<%= esc(r.name.toLowerCase()) %>" data-status="<%= r.status() %>">
						<td>
							<div class="product-cell">
								<%= productImage(picture, r.name, r.category, "thumb thumb-sm") %>
								<div>
									<a href="editProduct.jsp?id=<%= r.id %>"><%= esc(r.name) %></a>
									<span class="cell-sub"><%= has(r.category) ? esc(r.category) : "No category" %></span>
								</div>
							</div>
						</td>
					<% for (Warehouse w : warehouses) {
						Integer q = r.stock.get(w.id);
						String label = r.name + " in " + w.name; %>
						<td class="center stock-cell">
							<div class="qty-stepper" data-warehouse="<%= w.id %>">
								<button class="qty-btn" type="button" data-step="-1" aria-label="One fewer: <%= esc(label) %>"<%= q == null || q == 0 ? " disabled" : "" %>><%= icon("minus") %></button>
								<input class="qty-input" type="number" inputmode="numeric" min="0" max="100000" step="1"
									value="<%= q == null ? "" : q %>" placeholder="&ndash;" data-saved="<%= q == null ? "" : q %>" aria-label="<%= esc(label) %>">
								<button class="qty-btn" type="button" data-step="1" aria-label="One more: <%= esc(label) %>"><%= icon("plus") %></button>
							</div>
							<span class="save-state" aria-hidden="true"></span>
						</td>
					<% } %>
						<td class="num"><strong class="row-total"><%= r.total() %></strong></td>
						<td class="row-status"><%= statusBadge(r.status()) %></td>
					</tr>
			<% } %>
					<tr class="no-match" id="no-match" hidden>
						<td colspan="<%= warehouses.size() + 3 %>">
							<div class="empty">
								<div class="empty-icon"><%= icon("search") %></div>
								<h3>No products match</h3>
								<p>Try a different name, or show all products.</p>
							</div>
						</td>
					</tr>
				</tbody>
			</table>
		</div>
	</section>
	<p class="sr-only" id="stock-status" role="status"></p>

	<section class="card section" id="warehouses">
		<div class="card-head">
			<h2>Warehouses</h2>
			<p>Each warehouse is a column above. Shipments (ship.jsp) come from the first one.</p>
		</div>
		<div class="card-body warehouse-body">
			<ul class="warehouse-list">
			<% for (Warehouse w : warehouses) { %>
				<li>
					<span class="tile-icon amber"><%= icon("warehouse") %></span>
					<div>
						<strong><%= esc(w.name) %></strong>
						<span class="cell-sub">#<%= w.id %> &middot; <%= plural(w.products, "product") %> &middot; <%= String.format("%,d", w.units) %> units</span>
					</div>
				</li>
			<% } %>
			</ul>
			<form class="warehouse-form" method="post" action="inventory.jsp#warehouses">
				<input type="hidden" name="action" value="addWarehouse">
				<div class="field<%= warehouseError != null ? " has-error" : "" %>">
					<label for="warehouseName">Add a warehouse</label>
					<div class="inline-form">
						<input type="text" id="warehouseName" name="warehouseName" value="<%= esc(newWarehouse) %>" maxlength="<%= WAREHOUSE_NAME_MAX %>"
							placeholder="e.g. Kelowna depot" required<%= warehouseError != null ? " aria-invalid=\"true\" aria-describedby=\"warehouseName-error\" autofocus" : "" %>>
						<button class="btn btn-primary" type="submit"><%= icon("plus") %>Add</button>
					</div>
					<% if (warehouseError != null) { %><div class="field-error" id="warehouseName-error"><%= esc(warehouseError) %></div><% } %>
				</div>
			</form>
		</div>
	</section>
<% } %>
</main>

<%@ include file="footer.jsp" %>

<script>
(function () {
	var table = document.getElementById('stock-table');
	if (!table) return;
	var LOW_STOCK = <%= LOW_STOCK %>;
	var MAX_STOCK = 100000;
	var SAVE_DELAY = 600;   // wait this long after the last +/- click before saving, so several clicks are one save

	var filterInput = document.getElementById('stock-filter');
	var countText = document.getElementById('stock-count');
	var noMatch = document.getElementById('no-match');
	var status = document.getElementById('stock-status');
	var number = new Intl.NumberFormat('en-CA');

	var BADGES = {
		none: '<span class="badge badge-danger">Not stocked</span>',
		out: '<span class="badge badge-danger">Out of stock</span>',
		low: '<span class="badge badge-warning">Low stock</span>',
		ok: '<span class="badge badge-success">In stock</span>'
	};

	function rows() { return Array.prototype.filter.call(table.tBodies[0].rows, function (r) { return r !== noMatch; }); }
	function plural(n, word) { return n + ' ' + word + (n === 1 ? '' : 's'); }
	function productName(row) { return row.querySelector('.product-cell a').textContent; }

	// ---------- Totals, status and the figures at the top ----------

	function refreshRow(row) {
		var total = 0, stocked = false;
		row.querySelectorAll('.qty-input').forEach(function (input) {
			if (input.dataset.saved !== '') { stocked = true; total += Number(input.dataset.saved); }
		});
		var state = !stocked ? 'none' : total === 0 ? 'out' : total <= LOW_STOCK ? 'low' : 'ok';
		row.querySelector('.row-total').textContent = number.format(total);
		row.querySelector('.row-status').innerHTML = BADGES[state];
		row.dataset.status = state;
	}

	function refreshStats() {
		var units = 0, out = 0, low = 0;
		rows().forEach(function (row) {
			units += Number(row.querySelector('.row-total').textContent.replace(/,/g, ''));
			if (row.dataset.status === 'none' || row.dataset.status === 'out') out++;
			else if (row.dataset.status === 'low') low++;
		});
		document.getElementById('stat-units').textContent = number.format(units);
		document.getElementById('stat-out').textContent = out;
		document.getElementById('stat-low').textContent = low;
	}

	// ---------- Filtering ----------

	function applyFilter() {
		var words = filterInput.value.trim().toLowerCase().split(/\s+/).filter(Boolean);
		var show = document.querySelector('input[name="show"]:checked').value;
		var all = rows(), shown = 0;
		all.forEach(function (row) {
			var s = row.dataset.status;
			var match = words.every(function (w) { return row.dataset.name.indexOf(w) >= 0; })
				&& (show === 'all' || (show === 'low' && s === 'low') || (show === 'out' && (s === 'out' || s === 'none')));
			// Keep a row that's being edited in view, even if its new number moves it out of the filter
			if (!match && row.contains(document.activeElement)) match = true;
			row.hidden = !match;
			if (match) shown++;
		});
		noMatch.hidden = shown > 0;
		countText.textContent = shown === all.length ? plural(all.length, 'product') : shown + ' of ' + plural(all.length, 'product');
	}
	filterInput.addEventListener('input', applyFilter);
	document.querySelectorAll('input[name="show"]').forEach(function (r) { r.addEventListener('change', applyFilter); });

	// ---------- Changing stock ----------

	function setState(cell, state, title) {
		var mark = cell.querySelector('.save-state');
		cell.classList.remove('is-saving', 'is-saved', 'is-error');
		if (state) cell.classList.add(state);
		mark.title = title || '';
		clearTimeout(cell.stateTimer);
		if (state === 'is-saved') cell.stateTimer = setTimeout(function () { cell.classList.remove('is-saved'); }, 1600);
	}

	function updateButtons(cell) {
		var input = cell.querySelector('.qty-input');
		cell.querySelector('[data-step="-1"]').disabled = !(Number(input.value) > 0);
		cell.querySelector('[data-step="1"]').disabled = Number(input.value) >= MAX_STOCK;
	}

	// Save the cell's number if it differs from what's saved. One save at a time per cell; a change made
	// while one is on its way is saved when it gets back.
	function save(cell) {
		clearTimeout(cell.saveTimer);
		var input = cell.querySelector('.qty-input');
		var row = cell.closest('tr');
		var text = input.value.trim();

		if (text === '' && input.dataset.saved === '') { setState(cell, null); return; }   // still not stocked here
		if (!/^\d+$/.test(text) || Number(text) > MAX_STOCK) {
			setState(cell, 'is-error', 'Enter a whole number from 0 to ' + number.format(MAX_STOCK) + '.');
			status.textContent = productName(row) + ': enter a whole number from 0 to ' + number.format(MAX_STOCK) + '.';
			return;
		}
		var quantity = Number(text);
		if (String(quantity) === input.dataset.saved) { setState(cell, null); return; }
		if (cell.inFlight) { cell.again = true; return; }

		cell.inFlight = true;
		setState(cell, 'is-saving', 'Saving…');
		var body = new URLSearchParams({
			productId: row.dataset.id,
			warehouseId: cell.querySelector('.qty-stepper').dataset.warehouse,
			quantity: quantity
		});

		fetch('updateInventory.jsp', { method: 'POST', headers: { Accept: 'application/json' }, body: body })
			.then(function (response) {
				return response.json().catch(function () { return {}; }).then(function (json) {
					if (!response.ok) throw new Error(json.error || 'The server answered ' + response.status + '.');
					return json;
				});
			})
			.then(function (result) {
				input.dataset.saved = String(result.quantity);
				refreshRow(row);
				refreshStats();
				setState(cell, 'is-saved', 'Saved');
				status.textContent = 'Saved: ' + input.getAttribute('aria-label') + ', ' + result.quantity + '. '
					+ productName(row) + ' total ' + result.total + '.';
			})
			.catch(function (error) {
				// Put back the last saved number, so what's shown is what's in the database
				input.value = input.dataset.saved;
				updateButtons(cell);
				setState(cell, 'is-error', error.message);
				status.textContent = 'Not saved: ' + input.getAttribute('aria-label') + '. ' + error.message;
			})
			.finally(function () {
				cell.inFlight = false;
				if (cell.again) { cell.again = false; save(cell); }
			});
	}

	table.addEventListener('click', function (event) {
		var button = event.target.closest('.qty-btn');
		if (!button) return;
		var cell = button.closest('td');
		var input = cell.querySelector('.qty-input');
		var value = Math.max(0, Math.min(MAX_STOCK, (Number(input.value) || 0) + Number(button.dataset.step)));
		input.value = value;
		updateButtons(cell);
		setState(cell, 'is-saving', 'Saving…');
		clearTimeout(cell.saveTimer);
		cell.saveTimer = setTimeout(function () { save(cell); }, SAVE_DELAY);
	});

	table.addEventListener('input', function (event) {
		if (!event.target.classList.contains('qty-input')) return;
		var cell = event.target.closest('td');
		updateButtons(cell);
		if (cell.classList.contains('is-error')) setState(cell, null);
	});

	// Typing a number saves it when leaving the box or pressing Enter; Escape puts back the saved number
	table.addEventListener('change', function (event) {
		if (event.target.classList.contains('qty-input')) save(event.target.closest('td'));
	});
	table.addEventListener('keydown', function (event) {
		if (!event.target.classList.contains('qty-input')) return;
		if (event.key === 'Enter') { event.preventDefault(); save(event.target.closest('td')); }
		if (event.key === 'Escape') {
			event.target.value = event.target.dataset.saved;
			updateButtons(event.target.closest('td'));
			setState(event.target.closest('td'), null);
		}
	});
	table.addEventListener('focusout', function () { setTimeout(applyFilter, 0); });   // re-apply once the edit is done

	window.addEventListener('pageshow', applyFilter);
})();
</script>

</body>
</html>
