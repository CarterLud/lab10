<%@ page import="java.util.List" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Your Shopping Cart &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>
<%
	// Get the current list of products (stored in the session by addcart.jsp; cartLines() is in util.jsp)
	List<CartLine> lines = cartLines(session);

	double total = 0;
	int itemCount = 0;
	for (CartLine line : lines) {
		total += line.subtotal();
		itemCount += line.qty;
	}
%>

<main class="page">
	<div class="page-head">
		<h1>Your shopping cart</h1>
		<p class="lede" id="cart-lede"><%= itemCount %> <%= itemCount == 1 ? "item" : "items" %> in your cart</p>
	</div>

	<div class="alert alert-error" id="cart-error" role="alert" hidden>
		<%= icon("alert") %><div>We couldn't update your cart. Check your connection and try again.</div>
	</div>

	<%-- Shown straight away for an empty cart, or once the last product is removed --%>
	<div class="card empty" id="cart-empty"<%= lines.isEmpty() ? "" : " hidden" %>>
		<div class="empty-icon"><%= icon("cart") %></div>
		<h3>Your shopping cart is empty!</h3>
		<p>Find something you like and add it to your cart.</p>
		<a class="btn btn-primary" href="listprod.jsp">Continue shopping</a>
	</div>

<% if (!lines.isEmpty()) { %>
	<div class="split" id="cart-contents">
		<section class="card card-flush">
			<div class="table-wrap">
				<table class="table" id="cart-lines">
					<thead>
						<tr>
							<th>Product</th>
							<th class="num">Price</th>
							<th class="center">Quantity</th>
							<th class="num">Subtotal</th>
							<th class="cell-action"><span class="sr-only">Remove</span></th>
						</tr>
					</thead>
					<tbody>
					<% for (CartLine line : lines) { %>
						<tr data-id="<%= esc(line.id) %>" data-name="<%= esc(line.name) %>" data-quantity="<%= line.qty %>">
							<td>
								<a href="product.jsp?id=<%= esc(line.id) %>"><%= esc(line.name) %></a>
								<span class="cell-sub">Product #<%= esc(line.id) %></span>
							</td>
							<td class="num"><%= money(line.price) %></td>
							<td class="center">
								<div class="qty-stepper">
									<button class="qty-btn" type="button" data-step="-1" aria-label="One fewer <%= esc(line.name) %>"<%= line.qty <= 1 ? " disabled" : "" %>><%= icon("minus") %></button>
									<input class="qty-input" type="number" inputmode="numeric" min="1" max="999" step="1"
										value="<%= line.qty %>" aria-label="Quantity of <%= esc(line.name) %>">
									<button class="qty-btn" type="button" data-step="1" aria-label="One more <%= esc(line.name) %>"<%= line.qty >= 999 ? " disabled" : "" %>><%= icon("plus") %></button>
								</div>
							</td>
							<td class="num line-subtotal"><%= money(line.subtotal()) %></td>
							<td class="cell-action">
								<button class="icon-btn icon-btn-danger" type="button" data-remove
									aria-label="Remove <%= esc(line.name) %> from your cart" title="Remove from cart"><%= icon("trash") %></button>
							</td>
						</tr>
					<% } %>
					</tbody>
				</table>
			</div>
		</section>

		<aside class="card summary">
			<h2>Order summary</h2>
			<div class="summary-row"><span>Items</span><span id="cart-count"><%= itemCount %></span></div>
			<div class="summary-row summary-total"><span>Order total</span><span id="cart-total"><%= money(total) %></span></div>
			<a class="btn btn-primary btn-block" href="checkout.jsp">Check out<%= icon("arrow") %></a>
			<a class="btn btn-ghost btn-block" href="listprod.jsp">Continue shopping</a>
			<% if (navUser == null) { %>
			<p class="summary-note">You'll be asked to log in before checking out.</p>
			<% } %>
		</aside>
	</div>
<% } %>
	<p class="sr-only" id="cart-status" role="status"></p>
</main>

<%@ include file="footer.jsp" %>

<script>
// Changing a quantity or removing a product saves it in the background (updatecart.jsp) without reloading.
(function () {
	var SAVE_DELAY_MS = 400;   // wait this long after the last click / keystroke before saving a quantity
	var MAX_QUANTITY = 999;    // same limit as updatecart.jsp

	var table = document.getElementById('cart-lines');
	var contents = document.getElementById('cart-contents');
	var emptyState = document.getElementById('cart-empty');
	var errorAlert = document.getElementById('cart-error');
	var status = document.getElementById('cart-status');
	var saves = 0;   // numbers each save, so only the newest reply updates the totals

	// Coming back with Back, the browser may show this page exactly as it was left; the cart may have changed since
	window.addEventListener('pageshow', function (event) {
		if (event.persisted) location.reload();
	});

	if (!table) return;   // empty cart: nothing to edit

	function itemsText(count) { return count + (count === 1 ? ' item' : ' items'); }

	function showTotals(cart) {
		document.getElementById('cart-lede').textContent = itemsText(cart.count) + ' in your cart';
		document.getElementById('cart-count').textContent = cart.count;
		document.getElementById('cart-total').textContent = cart.total;
		setNavCartCount(cart.count);
		if (cart.count === 0) {
			contents.hidden = true;
			emptyState.hidden = false;
		}
	}

	// Send a product's new quantity (0 removes it); resolves with the reply {count, total, quantity, subtotal}
	function send(row, quantity) {
		var save = ++saves;
		errorAlert.hidden = true;
		return fetch('updatecart.jsp', {
			method: 'POST',
			headers: { Accept: 'application/json' },
			body: new URLSearchParams({ id: row.dataset.id, quantity: quantity })
		})
			.then(function (response) {
				if (!response.ok) throw new Error('HTTP ' + response.status);
				return response.json();
			})
			.then(function (cart) {
				if (save === saves) showTotals(cart);
				return cart;
			})
			.catch(function (error) {
				errorAlert.hidden = false;
				throw error;
			});
	}

	// ---------- Quantities ----------

	function quantityInput(row) { return row.querySelector('.qty-input'); }

	// The quantity typed in, or null if it isn't a whole number of at least 1
	function typedQuantity(row) {
		var text = quantityInput(row).value.trim();
		if (!/^\d+$/.test(text) || Number(text) < 1) return null;
		return Math.min(Number(text), MAX_QUANTITY);
	}

	function updateStepButtons(row, quantity) {
		row.querySelector('[data-step="-1"]').disabled = quantity <= 1;
		row.querySelector('[data-step="1"]').disabled = quantity >= MAX_QUANTITY;
	}

	function scheduleSave(row) {
		clearTimeout(row.saveTimer);
		row.saveTimer = setTimeout(function () { saveQuantity(row); }, SAVE_DELAY_MS);
	}

	function saveQuantity(row) {
		clearTimeout(row.saveTimer);
		var quantity = typedQuantity(row);
		if (quantity === null || String(quantity) === row.dataset.quantity) return;
		var previous = row.dataset.quantity;
		row.dataset.quantity = quantity;   // what the cart will hold once this save lands
		var attempt = row.saveAttempt = (row.saveAttempt || 0) + 1;
		row.classList.add('is-saving');
		send(row, quantity)
			.then(function (cart) {
				if (attempt !== row.saveAttempt) return;   // a newer save for this product is on its way
				row.querySelector('.line-subtotal').textContent = cart.subtotal;
				row.classList.remove('is-saving');
			})
			.catch(function () {
				if (attempt !== row.saveAttempt) return;
				row.dataset.quantity = previous;   // so trying the same quantity again saves it
				row.classList.remove('is-saving');
			});
	}

	// The - and + buttons
	table.addEventListener('click', function (event) {
		var button = event.target.closest('[data-step]');
		if (!button) return;
		var row = button.closest('tr');
		var current = typedQuantity(row) || Number(row.dataset.quantity);
		var quantity = Math.max(1, Math.min(MAX_QUANTITY, current + Number(button.dataset.step)));
		quantityInput(row).value = quantity;
		updateStepButtons(row, quantity);
		scheduleSave(row);
	});

	// Typing a quantity; a blank or invalid one waits until the box is left, then goes back to the saved quantity
	table.addEventListener('input', function (event) {
		if (!event.target.classList.contains('qty-input')) return;
		var row = event.target.closest('tr');
		var quantity = typedQuantity(row);
		clearTimeout(row.saveTimer);
		if (quantity === null) return;
		updateStepButtons(row, quantity);
		scheduleSave(row);
	});

	table.addEventListener('change', function (event) {
		if (!event.target.classList.contains('qty-input')) return;
		var row = event.target.closest('tr');
		var quantity = typedQuantity(row);
		if (quantity === null) quantity = Number(row.dataset.quantity);
		event.target.value = quantity;   // also caps it at the maximum
		updateStepButtons(row, quantity);
		saveQuantity(row);
	});

	// Enter saves straight away
	table.addEventListener('keydown', function (event) {
		if (event.key === 'Enter' && event.target.classList.contains('qty-input')) event.target.blur();
	});

	// ---------- Removing ----------

	table.addEventListener('click', function (event) {
		var button = event.target.closest('[data-remove]');
		if (!button) return;
		var row = button.closest('tr');
		clearTimeout(row.saveTimer);
		row.classList.add('is-removing');

		send(row, 0)
			.then(function () {
				// Keep keyboard focus nearby: the next product's remove button, else the previous one's
				var neighbour = row.nextElementSibling || row.previousElementSibling;
				row.remove();
				status.textContent = row.dataset.name + ' removed from your cart.';
				if (neighbour) neighbour.querySelector('[data-remove]').focus();
				else emptyState.querySelector('a').focus();
			})
			.catch(function () { row.classList.remove('is-removing'); });
	});
})();
</script>

</body>
</html>
