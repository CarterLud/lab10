<%-- Floating "View cart" button, shown while the cart has something in it. Pages with Add to cart
     buttons (listprod.jsp, product.jsp) include this just before footer.jsp.
     Add to cart links marked data-add-to-cart (and data-name="product name") then add in the
     background instead of going to the cart, and this button updates. --%>
<%
	int fabCount = cartCount(session);
	String fabTotal = money(cartTotal(session));
%>
<a class="cart-fab" id="cart-fab" href="showcart.jsp"
	aria-label="View cart: <%= fabCount %> <%= fabCount == 1 ? "item" : "items" %>, <%= fabTotal %>"<%= fabCount > 0 ? "" : " hidden" %>>
	<%= icon("cart") %>
	<span>View cart</span>
	<span class="cart-fab-count" id="cart-fab-count"><%= fabCount %></span>
	<span class="cart-fab-total" id="cart-fab-total"><%= fabTotal %></span>
</a>
<p class="sr-only" id="cart-status" role="status"></p>

<script>
(function () {
	var fab = document.getElementById('cart-fab');
	var fabCount = document.getElementById('cart-fab-count');
	var fabTotal = document.getElementById('cart-fab-total');
	var status = document.getElementById('cart-status');

	function itemsText(count) { return count + (count === 1 ? ' item' : ' items'); }

	// Show the cart's size on the button (hidden when empty) and next to Cart in the navigation bar
	function showCart(count, total, animate) {
		var wasHidden = fab.hidden;
		fab.hidden = count === 0;
		fabCount.textContent = count;
		fabTotal.textContent = total;
		fab.setAttribute('aria-label', 'View cart: ' + itemsText(count) + ', ' + total);
		setNavCartCount(count);

		if (animate && count > 0) {
			fab.classList.remove('is-entering', 'is-bumping');
			void fab.offsetWidth;   // restart the animation if it is still running
			fab.classList.add(wasHidden ? 'is-entering' : 'is-bumping');
		}
	}

	// Briefly swap an Add to cart button's label, e.g. to "Added"
	function flashButton(link, html, state) {
		if (!link.dataset.label) link.dataset.label = link.innerHTML;
		link.style.minWidth = link.offsetWidth + 'px';   // keep it the same width while the label changes
		link.classList.remove('is-added', 'is-failed');
		link.classList.add(state);
		link.innerHTML = html;
		clearTimeout(link.resetTimer);
		link.resetTimer = setTimeout(function () {
			link.innerHTML = link.dataset.label;
			link.classList.remove(state);
			link.style.minWidth = '';
		}, 1500);
	}

	// addcart.jsp replies with {count, total} as JSON when asked for it, instead of showing the cart
	function addToCart(link) {
		fetch(link.href, { headers: { Accept: 'application/json' } })
			.then(function (response) {
				if (!response.ok) throw new Error('HTTP ' + response.status);
				return response.json();
			})
			.then(function (cart) {
				showCart(cart.count, cart.total, true);
				status.textContent = 'Added ' + link.dataset.name + ' to your cart. ' + itemsText(cart.count) + ' in your cart.';
				flashButton(link, '<%= icon("check") %>Added', 'is-added');
			})
			.catch(function () {
				status.textContent = 'Could not add ' + link.dataset.name + ' to your cart.';
				flashButton(link, '<%= icon("alert") %>Try again', 'is-failed');
			});
	}

	// Listen on the whole page, since the shop page replaces its Add to cart buttons on every search.
	// Ctrl/Cmd/Shift-click still opens the link the usual way.
	document.addEventListener('click', function (event) {
		var link = event.target.closest('[data-add-to-cart]');
		if (!link || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
		event.preventDefault();
		addToCart(link);
	});

	// Coming back with Back, the browser may show this page exactly as it was left, but the cart
	// may have changed since (e.g. on the cart page): ask for its current size
	window.addEventListener('pageshow', function (event) {
		if (!event.persisted) return;
		fetch('updatecart.jsp', { headers: { Accept: 'application/json' } })
			.then(function (response) { return response.ok ? response.json() : null; })
			.then(function (cart) { if (cart) showCart(cart.count, cart.total, false); })
			.catch(function () { /* keep what is shown */ });
	});
})();
</script>
