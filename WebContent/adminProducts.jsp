<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.ArrayList, java.util.List, java.util.LinkedHashSet, java.util.Set" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="adminAuth.jsp" %>
<%!
	// One row of the product table
	static class ProductRow {
		int id, stock, unitsSold, numOrders, numReviews;
		String name, desc, category, imageUrl;
		boolean hasDbImage, stocked;   // stocked: has an inventory record in some warehouse
		double price, avgRating;
	}
%>
<%
	// Products: every product with its stock, sales and rating, to add, edit or delete.
	// Searching and the category menu filter the table in the browser; Delete asks first, then deletes in the background.

	// One-time messages left by editProduct.jsp / deleteProduct.jsp
	String flash = (String) session.getAttribute("adminMessage");
	String flashError = (String) session.getAttribute("adminError");
	session.removeAttribute("adminMessage");
	session.removeAttribute("adminError");

	List<ProductRow> products = new ArrayList<>();
	Set<String> categories = new LinkedHashSet<>();
	String dbError = null;

	String sql = "SELECT p.productId, p.productName, p.productDesc, p.productPrice, p.productImageURL, c.categoryName, "
			+ "CASE WHEN p.productImage IS NULL THEN 0 ELSE 1 END AS hasDbImage, "
			+ "inv.stock, ISNULL(sold.units, 0) AS unitsSold, ISNULL(sold.orders, 0) AS numOrders, "
			+ "ISNULL(rv.avgRating, 0) AS avgRating, ISNULL(rv.numReviews, 0) AS numReviews "
			+ "FROM product p LEFT JOIN category c ON c.categoryId = p.categoryId "
			+ "LEFT JOIN (SELECT productId, SUM(quantity) AS stock FROM productinventory GROUP BY productId) inv ON inv.productId = p.productId "
			+ "LEFT JOIN (SELECT productId, SUM(quantity) AS units, COUNT(DISTINCT orderId) AS orders FROM orderproduct GROUP BY productId) sold "
			+ "  ON sold.productId = p.productId "
			+ "LEFT JOIN (SELECT productId, AVG(CAST(reviewRating AS FLOAT)) AS avgRating, COUNT(*) AS numReviews FROM review GROUP BY productId) rv "
			+ "  ON rv.productId = p.productId "
			+ "ORDER BY p.productName";

	try (Connection conn = openConnection()) {
		try (Statement stmt = conn.createStatement(); ResultSet rs = stmt.executeQuery("SELECT categoryName FROM category ORDER BY categoryName")) {
			while (rs.next()) categories.add(rs.getString(1));
		}
		try (Statement stmt = conn.createStatement(); ResultSet rs = stmt.executeQuery(sql)) {
			while (rs.next()) {
				ProductRow p = new ProductRow();
				p.id         = rs.getInt("productId");
				p.name       = rs.getString("productName");
				p.desc       = rs.getString("productDesc");
				p.price      = rs.getDouble("productPrice");
				p.imageUrl   = rs.getString("productImageURL");
				p.category   = rs.getString("categoryName");
				p.hasDbImage = rs.getInt("hasDbImage") == 1;
				p.stock      = rs.getInt("stock");
				p.stocked    = !rs.wasNull();
				p.unitsSold  = rs.getInt("unitsSold");
				p.numOrders  = rs.getInt("numOrders");
				p.avgRating  = rs.getDouble("avgRating");
				p.numReviews = rs.getInt("numReviews");
				products.add(p);
			}
		}
	} catch (SQLException e) {
		dbError = e.getMessage();
	}
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Products &middot; Admin &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
	<div class="page-head page-head-row">
		<div>
			<h1>Products</h1>
			<p class="lede">Add new products, change prices and details, or remove products you no longer sell.</p>
		</div>
		<a class="btn btn-primary" href="editProduct.jsp"><%= icon("plus") %>Add product</a>
	</div>

	<%@ include file="adminNav.jsp" %>

<% if (flash != null) { %>
	<div class="alert alert-success" role="status"><%= icon("check") %><div><%= esc(flash) %></div></div>
<% } %>
<% if (flashError != null) { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><strong>Not deleted.</strong><%= esc(flashError) %></div></div>
<% } %>
	<div class="alert" id="action-status" role="status" hidden></div>

<% if (dbError != null) { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><strong>Couldn't load the products.</strong><%= esc(dbError) %></div></div>
<% } else { %>
	<div class="toolbar">
		<div class="search-box">
			<%= icon("search") %>
			<input class="input" type="search" id="product-filter" placeholder="Filter by name or description" aria-label="Filter products">
		</div>
		<select class="input select select-auto" id="category-filter" aria-label="Category">
			<option value="">All categories</option>
		<% for (String c : categories) { %>
			<option value="<%= esc(c) %>"><%= esc(c) %></option>
		<% } %>
		</select>
		<span class="toolbar-count" id="product-count" aria-live="polite"><%= plural(products.size(), "product") %></span>
	</div>

	<section class="card card-flush">
		<div class="table-wrap">
			<table class="table admin-table" id="product-table">
				<thead>
					<tr>
						<th>Product</th>
						<th>Category</th>
						<th class="num">Price</th>
						<th class="num">Stock</th>
						<th class="num">Sold</th>
						<th>Rating</th>
						<th class="cell-action"><span class="sr-only">Actions</span></th>
					</tr>
				</thead>
				<tbody>
			<% for (ProductRow p : products) {
				String picture = has(p.imageUrl) ? p.imageUrl : p.hasDbImage ? "displayImage.jsp?id=" + p.id : null;
				String searchText = (p.name + " " + (p.desc == null ? "" : p.desc)).toLowerCase(); %>
					<tr id="product-<%= p.id %>" data-search="<%= esc(searchText) %>" data-category="<%= esc(p.category) %>">
						<td>
							<div class="product-cell">
								<%= productImage(picture, p.name, p.category, "thumb thumb-sm") %>
								<div>
									<a href="product.jsp?id=<%= p.id %>"><%= esc(p.name) %></a>
									<span class="cell-sub">#<%= p.id %><% if (has(p.desc)) { %> &middot; <%= esc(p.desc) %><% } %></span>
								</div>
							</div>
						</td>
						<td><% if (has(p.category)) { %><span class="pill"><%= esc(p.category) %></span><% } else { %><span class="muted">&mdash;</span><% } %></td>
						<td class="num"><%= money(p.price) %></td>
						<td class="num">
						<% if (!p.stocked || p.stock == 0) { %><span class="badge badge-danger"><%= p.stocked ? "Out of stock" : "Not stocked" %></span>
						<% } else if (p.stock <= LOW_STOCK) { %><span class="badge badge-warning">Low &middot; <%= p.stock %></span>
						<% } else { %><%= p.stock %><% } %>
						</td>
						<td class="num"><%= p.unitsSold %><span class="cell-sub"><%= plural(p.numOrders, "order") %></span></td>
						<td>
						<% if (p.numReviews > 0) { %>
							<span class="rating-inline"><%= stars(p.avgRating, "stars-sm") %><span><%= ratingText(p.avgRating) %></span></span>
							<span class="cell-sub"><%= plural(p.numReviews, "review") %></span>
						<% } else { %><span class="muted">No reviews</span><% } %>
						</td>
						<td class="cell-action">
							<div class="row-actions">
								<a class="btn btn-ghost btn-sm" href="editProduct.jsp?id=<%= p.id %>"><%= icon("pencil") %>Edit</a>
								<form method="post" action="deleteProduct.jsp" data-delete-form>
									<input type="hidden" name="id" value="<%= p.id %>">
									<button class="icon-btn icon-btn-danger" type="submit" aria-label="Delete <%= esc(p.name) %>"
										data-name="<%= esc(p.name) %>" data-orders="<%= p.numOrders %>"><%= icon("trash") %></button>
								</form>
							</div>
						</td>
					</tr>
			<% } %>
					<tr class="no-match" id="no-match" hidden>
						<td colspan="7">
							<div class="empty">
								<div class="empty-icon"><%= icon("search") %></div>
								<h3>No products match</h3>
								<p>Try a different name, or choose All categories.</p>
							</div>
						</td>
					</tr>
				</tbody>
			</table>
		</div>
	</section>
<% } %>
</main>

<%-- Asks before deleting. Opened by the script below; Delete sends deleteProduct.jsp in the background. --%>
<dialog class="dialog" id="delete-dialog" aria-labelledby="delete-title" aria-describedby="delete-text">
	<div class="dialog-icon"><%= icon("trash") %></div>
	<h2 id="delete-title">Delete product?</h2>
	<p id="delete-text"></p>
	<div class="dialog-actions">
		<button class="btn btn-ghost" type="button" value="cancel" data-close>Cancel</button>
		<button class="btn btn-danger" type="button" id="delete-confirm"><%= icon("trash") %>Delete</button>
	</div>
</dialog>

<%@ include file="footer.jsp" %>

<script>
(function () {
	var table = document.getElementById('product-table');
	if (!table) return;
	var filterInput = document.getElementById('product-filter');
	var categorySelect = document.getElementById('category-filter');
	var countText = document.getElementById('product-count');
	var noMatch = document.getElementById('no-match');
	var statusBox = document.getElementById('action-status');

	function rows() { return Array.prototype.slice.call(table.tBodies[0].rows).filter(function (r) { return r !== noMatch; }); }
	function plural(n, word) { return n + ' ' + word + (n === 1 ? '' : 's'); }

	// ---------- Filtering (in the browser) ----------

	function applyFilter() {
		var words = filterInput.value.trim().toLowerCase().split(/\s+/).filter(Boolean);
		var category = categorySelect.value;
		var all = rows(), shown = 0;
		all.forEach(function (row) {
			var text = row.getAttribute('data-search');
			var match = (!category || row.getAttribute('data-category') === category)
				&& words.every(function (w) { return text.indexOf(w) >= 0; });
			row.hidden = !match;
			if (match) shown++;
		});
		noMatch.hidden = shown > 0 || all.length === 0;
		countText.textContent = shown === all.length ? plural(all.length, 'product') : shown + ' of ' + plural(all.length, 'product');
	}
	filterInput.addEventListener('input', applyFilter);
	categorySelect.addEventListener('change', applyFilter);

	// ---------- Deleting ----------

	var dialog = document.getElementById('delete-dialog');
	var dialogTitle = document.getElementById('delete-title');
	var dialogText = document.getElementById('delete-text');
	var confirmButton = document.getElementById('delete-confirm');
	var cancelButton = dialog.querySelector('[data-close]');
	var pendingForm = null;

	function showStatus(ok, message) {
		statusBox.className = 'alert ' + (ok ? 'alert-success' : 'alert-error');
		statusBox.setAttribute('role', ok ? 'status' : 'alert');
		statusBox.replaceChildren();
		statusBox.insertAdjacentHTML('afterbegin', ok ? '<%= icon("check") %>' : '<%= icon("alert") %>');
		var text = document.createElement('div');
		text.textContent = message;
		statusBox.appendChild(text);
		statusBox.hidden = false;
	}

	// Delete asks first. A product that is in orders can't be deleted, so the dialog just explains why.
	table.addEventListener('submit', function (event) {
		var form = event.target.closest('[data-delete-form]');
		if (!form || !dialog.showModal) return;   // no <dialog> support: post the form as it is
		event.preventDefault();
		var button = form.querySelector('button');
		var name = button.getAttribute('data-name');
		var orders = Number(button.getAttribute('data-orders'));
		pendingForm = form;

		if (orders > 0) {
			dialogTitle.textContent = 'Can’t delete ' + name;
			dialogText.textContent = name + ' is in ' + plural(orders, 'order') + ', and orders keep a record of what was bought. '
				+ 'To stop selling it, set its stock to 0 on the Inventory page.';
			confirmButton.hidden = true;
			cancelButton.textContent = 'Close';
		} else {
			dialogTitle.textContent = 'Delete ' + name + '?';
			dialogText.textContent = 'This removes the product, its warehouse stock and its reviews. It can’t be undone.';
			confirmButton.hidden = false;
			cancelButton.textContent = 'Cancel';
		}
		dialog.showModal();
		cancelButton.focus();   // Cancel, the safe choice, has the focus
	});

	dialog.addEventListener('click', function (event) {
		if (event.target.closest('[data-close]') || event.target === dialog) dialog.close();   // Cancel, or a click outside
	});

	confirmButton.addEventListener('click', function () {
		var form = pendingForm;
		var row = form.closest('tr');
		dialog.close();
		row.classList.add('is-removing');

		fetch(form.action, {
			method: 'POST',
			headers: { Accept: 'application/json' },
			body: new URLSearchParams(new FormData(form))   // URL-encoded, which the JSP reads with getParameter
		})
			.then(function (response) {
				return response.json().catch(function () { return {}; }).then(function (json) {
					if (!response.ok) throw new Error(json.error || 'The server answered ' + response.status + '.');
					return json;
				});
			})
			.then(function (result) {
				row.remove();
				applyFilter();
				showStatus(true, 'Deleted ' + result.name + '.');
				filterInput.focus();
			})
			.catch(function (error) {
				row.classList.remove('is-removing');
				showStatus(false, 'Not deleted. ' + error.message);
			});
	});

	// Coming back with Back, the browser may have kept what was typed in the filter
	window.addEventListener('pageshow', applyFilter);
})();
</script>

</body>
</html>
