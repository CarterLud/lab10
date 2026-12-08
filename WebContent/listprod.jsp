<%@ page import="java.sql.*, java.math.BigDecimal, java.util.ArrayList, java.util.List" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%!
	// One product card on the page
	static class ProductCard {
		int id, numReviews;
		String name, category, imageUrl, desc;
		double price, avgRating;
		boolean hasDbImage;
	}

	// A price from the query string, or null if it is missing or not a valid amount
	static Double parsePrice(String s) {
		if (s == null || s.trim().isEmpty()) return null;
		try {
			double d = Double.parseDouble(s.trim());
			return Double.isFinite(d) && d >= 0 ? d : null;
		} catch (NumberFormatException e) {
			return null;
		}
	}
%>
<%
	/*
		The page loads normally, and the script at the bottom then searches without reloading it:
		it fetches this same page with productName / minPrice / maxPrice in the background and swaps
		in the parts marked results-title, results-summary and results. Those parameters therefore
		still work on a direct visit too.
	*/
	String url = "jdbc:sqlserver://cosc304_sqlserver:1433;DatabaseName=orders;TrustServerCertificate=True";
	String uid = "sa";
	String pw = "304#sa#pw";

	String name = request.getParameter("productName");

	// No search yet (first page load) or a blank search: match every product
	if (name == null)
		name = "";
	name = name.trim();

	// Optional price filter; a missing value means no limit on that side
	Double minPrice = parsePrice(request.getParameter("minPrice"));
	Double maxPrice = parsePrice(request.getParameter("maxPrice"));

	// Ends of the price slider: cheapest and most expensive product, rounded out to whole dollars
	int priceFloor = 0, priceCeil = 0;

	List<ProductCard> products = new ArrayList<>();
	String dbError = null;

	// Load driver class (otherwise this page only works if another page already loaded it)
	try {
		Class.forName("com.microsoft.sqlserver.jdbc.SQLServerDriver");
	} catch (ClassNotFoundException e) {
		dbError = "ClassNotFoundException: " + e;
	}

	try (Connection conn = DriverManager.getConnection(url, uid, pw)) {
		try (Statement stmt = conn.createStatement();
			 ResultSet rs = stmt.executeQuery("SELECT MIN(productPrice) AS lo, MAX(productPrice) AS hi FROM product")) {
			if (rs.next()) {
				priceFloor = (int) Math.floor(rs.getDouble("lo"));
				priceCeil  = (int) Math.ceil(rs.getDouble("hi"));
			}
		}

		// A limit at or past the end of the slider filters nothing out, so drop it
		if (minPrice != null && minPrice <= priceFloor) minPrice = null;
		if (maxPrice != null && maxPrice >= priceCeil) maxPrice = null;

		// Each product's average rating and number of reviews come from the review table
		String sql = "SELECT p.productId, p.productName, p.productPrice, p.productImageURL, p.productDesc, c.categoryName, "
				+ "CASE WHEN p.productImage IS NULL THEN 0 ELSE 1 END AS hasDbImage, "
				+ "ISNULL(rv.avgRating, 0) AS avgRating, ISNULL(rv.numReviews, 0) AS numReviews "
				+ "FROM product p LEFT JOIN category c ON c.categoryId = p.categoryId "
				+ "LEFT JOIN (SELECT productId, AVG(CAST(reviewRating AS FLOAT)) AS avgRating, COUNT(*) AS numReviews "
				+ "  FROM review GROUP BY productId) rv ON rv.productId = p.productId "
				+ "WHERE (p.productName LIKE ? OR c.categoryName LIKE ?)"
				+ (minPrice != null ? " AND p.productPrice >= ?" : "")
				+ (maxPrice != null ? " AND p.productPrice <= ?" : "")
				+ " ORDER BY p.productId DESC, c.categoryName ASC";
		PreparedStatement pstmt = conn.prepareStatement(sql);
		int param = 1;
		pstmt.setString(param++, "%" + name + "%");
		pstmt.setString(param++, "%" + name + "%");
		if (minPrice != null) pstmt.setBigDecimal(param++, BigDecimal.valueOf(minPrice));
		if (maxPrice != null) pstmt.setBigDecimal(param++, BigDecimal.valueOf(maxPrice));
		ResultSet rs = pstmt.executeQuery();

		while (rs.next()) {
			ProductCard p = new ProductCard();
			p.id       = rs.getInt("productId");
			p.name     = rs.getString("productName");
			p.price    = rs.getDouble("productPrice");
			p.imageUrl = rs.getString("productImageURL");
			p.desc     = rs.getString("productDesc");
			p.category = rs.getString("categoryName");
			p.hasDbImage = rs.getInt("hasDbImage") == 1;
			p.avgRating = rs.getDouble("avgRating");
			p.numReviews = rs.getInt("numReviews");
			products.add(p);
		}
	}
	catch (SQLException e) {
		dbError = "Database error: " + e.getMessage();
	}

	boolean priceFiltered = minPrice != null || maxPrice != null;
	boolean filtering = !name.isEmpty() || priceFiltered;

	// Where the two slider thumbs start
	int sliderMin = minPrice == null ? priceFloor : (int) Math.max(priceFloor, Math.min(priceCeil, Math.round(minPrice)));
	int sliderMax = maxPrice == null ? priceCeil  : (int) Math.max(priceFloor, Math.min(priceCeil, Math.round(maxPrice)));
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Shop &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>
<%
	// e.g. "priced $10.00–$50.00", "priced $10.00 and up", "priced up to $50.00", "priced $10.00"
	String priceText = "";
	if (minPrice != null && minPrice.equals(maxPrice))
		priceText = "priced " + money(minPrice);
	else if (minPrice != null && maxPrice != null)
		priceText = "priced " + money(minPrice) + "&ndash;" + money(maxPrice);
	else if (minPrice != null)
		priceText = "priced " + money(minPrice) + " and up";
	else if (maxPrice != null)
		priceText = "priced up to " + money(maxPrice);
%>

<main class="page">
	<div class="page-head">
		<h1 id="results-title"><%= filtering ? "Search results" : "All products" %></h1>
		<p class="lede" id="results-summary" aria-live="polite">
			<% if (!filtering) { %>
			Search for the products you want to buy.
			<% } else { %>
			Products<% if (!name.isEmpty()) { %> matching &ldquo;<%= esc(name) %>&rdquo;<% } %><% if (priceFiltered) { %> <%= priceText %><% } %>
			<% } %>
			&middot; <%= products.size() %> <%= products.size() == 1 ? "product" : "products" %>
		</p>
	</div>

	<form class="toolbar" id="product-search" method="get" action="listprod.jsp" role="search">
		<div class="search-box">
			<%= icon("search") %>
			<input class="input" type="search" id="search-name" name="productName" value="<%= esc(name) %>"
				placeholder="Search products (leave blank for all)" aria-label="Search products">
		</div>
		<button class="btn btn-ghost" type="button" data-clear-filters<%= filtering ? "" : " hidden" %>>Clear</button>

		<div class="price-range" id="price-range">
			<span class="price-track"></span>
			<span class="price-fill"></span>
			<span class="price-bubble" id="price-min-value" aria-hidden="true">$<%= sliderMin %></span>
			<span class="price-bubble" id="price-max-value" aria-hidden="true">$<%= sliderMax %></span>
			<input type="range" id="price-min" name="minPrice" min="<%= priceFloor %>" max="<%= priceCeil %>" step="1"
				value="<%= sliderMin %>" aria-label="Minimum price">
			<input type="range" id="price-max" name="maxPrice" min="<%= priceFloor %>" max="<%= priceCeil %>" step="1"
				value="<%= sliderMax %>" aria-label="Maximum price">
		</div>
	</form>

	<div class="results" id="results">
<% if (dbError != null) { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><%= esc(dbError) %></div></div>
<% } else if (products.isEmpty()) { %>
	<div class="card empty">
		<div class="empty-icon"><%= icon("search") %></div>
		<h3>No products found</h3>
		<p>
			<% if (!filtering) { %>There are no products in the store yet.
			<% } else if (name.isEmpty()) { %>No products are <%= priceText %>. Try widening the price range.
			<% } else { %>Nothing matches &ldquo;<%= esc(name) %>&rdquo;<% if (priceFiltered) { %> <%= priceText %><% } %>.
			Try a different search<%= priceFiltered ? " or widen the price range" : "" %>.<% } %>
		</p>
		<a class="btn btn-primary" href="listprod.jsp" data-clear-filters>Show all products</a>
	</div>
<% } else { %>
	<div class="product-grid">
	<% for (ProductCard p : products) {
		String cartLink = "addcart.jsp?id=" + p.id;
		// The linked picture, else the one uploaded to the database, else productImage() draws a tile
		String picture = has(p.imageUrl) ? p.imageUrl : p.hasDbImage ? "displayImage.jsp?id=" + p.id : null; %>
		<article class="card product-card">
			<a class="product-media-link" href="product.jsp?id=<%= p.id %>" tabindex="-1">
				<%= productImage(picture, p.name, p.category, "product-media") %>
			</a>
			<div class="product-body">
				<% if (has(p.category)) { %><span class="pill"><%= esc(p.category) %></span><% } %>
				<h3 class="product-name"><a href="product.jsp?id=<%= p.id %>"><%= esc(p.name) %></a></h3>
				<% if (p.numReviews > 0) { %>
				<div class="card-rating"><%= stars(p.avgRating, "stars-sm") %><span><%= ratingText(p.avgRating) %> (<%= p.numReviews %>)</span></div>
				<% } %>
				<% if (has(p.desc)) { %><p class="product-desc"><%= esc(p.desc) %></p><% } %>
				<div class="product-foot">
					<span class="price"><%= money(p.price) %></span>
					<a class="btn btn-primary btn-sm" href="<%= esc(cartLink) %>" data-add-to-cart data-name="<%= esc(p.name) %>"><%= icon("plus") %>Add to cart</a>
				</div>
			</div>
		</article>
	<% } %>
	</div>
<% } %>
	</div>
</main>

<%@ include file="cartbutton.jsp" %>

<%@ include file="footer.jsp" %>

<script>
// Live search: typing or moving the price slider updates the results without reloading the page.
// (Add to cart and the floating cart button are handled in cartbutton.jsp.)
(function () {
	var DEBOUNCE_MS = 300;   // wait this long after the last keystroke / slider move before searching
	var THUMB_PX = 18;       // slider thumb size; keep in step with --thumb in site.css

	var form = document.getElementById('product-search');
	var nameInput = document.getElementById('search-name');
	var clearButton = form.querySelector('[data-clear-filters]');
	var range = document.getElementById('price-range');
	var minInput = document.getElementById('price-min');
	var maxInput = document.getElementById('price-max');
	var minBubble = document.getElementById('price-min-value');
	var maxBubble = document.getElementById('price-max-value');
	var results = document.getElementById('results');
	var floor = Number(minInput.min);
	var ceil = Number(minInput.max);

	var timer = null;
	var pending = null;   // AbortController of the search in progress

	// The query string for a search; a slider left at its end is no limit, so it is left out
	function queryFor(name, lo, hi) {
		var params = new URLSearchParams();
		name = name.trim();
		if (name) params.set('productName', name);
		if (Number(lo) > floor) params.set('minPrice', lo);
		if (Number(hi) < ceil) params.set('maxPrice', hi);
		return params.toString();
	}
	function currentQuery() { return queryFor(nameInput.value, minInput.value, maxInput.value); }

	// What the server rendered, i.e. what the results on screen show
	var shownQuery = queryFor(nameInput.defaultValue, minInput.defaultValue, maxInput.defaultValue);

	// ---------- Price slider ----------

	function fraction(value) { return ceil > floor ? (value - floor) / (ceil - floor) : 0; }

	function updateSlider(moved) {
		var lo = Number(minInput.value);
		var hi = Number(maxInput.value);
		// The thumbs may meet but not cross
		if (lo > hi) {
			if (moved === maxInput) { maxInput.value = lo; hi = lo; }
			else { minInput.value = hi; lo = hi; }
		}

		range.style.setProperty('--lo', fraction(lo));
		range.style.setProperty('--hi', fraction(hi));
		minInput.setAttribute('aria-valuetext', '$' + lo);
		maxInput.setAttribute('aria-valuetext', '$' + hi);
		minBubble.textContent = '$' + lo;
		maxBubble.textContent = '$' + hi;
		// When the thumbs overlap, the one on top is the one you grab: in the upper half that
		// should be the minimum, or it could never be dragged back down
		minInput.classList.toggle('on-top', fraction(lo) > 0.5);

		placeBubbles(lo, hi);
	}

	// Centre each value over its thumb, keep both inside the slider, and push them apart if they would overlap
	function placeBubbles(lo, hi) {
		var width = range.clientWidth;
		var minWidth = minBubble.offsetWidth;
		var maxWidth = maxBubble.offsetWidth;
		var gap = 4;

		var minLeft = THUMB_PX / 2 + fraction(lo) * (width - THUMB_PX) - minWidth / 2;
		var maxLeft = THUMB_PX / 2 + fraction(hi) * (width - THUMB_PX) - maxWidth / 2;
		minLeft = Math.max(0, Math.min(width - minWidth, minLeft));
		maxLeft = Math.max(0, Math.min(width - maxWidth, maxLeft));

		var overlap = minLeft + minWidth + gap - maxLeft;
		if (overlap > 0) {
			minLeft -= overlap / 2;
			maxLeft += overlap / 2;
			if (minLeft < 0) { maxLeft -= minLeft; minLeft = 0; }
			if (maxLeft + maxWidth > width) { minLeft -= maxLeft + maxWidth - width; maxLeft = width - maxWidth; }
		}

		minBubble.style.left = minLeft + 'px';
		maxBubble.style.left = maxLeft + 'px';
	}

	// ---------- Searching ----------

	function scheduleSearch() {
		clearButton.hidden = currentQuery() === '';
		clearTimeout(timer);
		timer = setTimeout(search, DEBOUNCE_MS);
	}

	function search() {
		clearTimeout(timer);
		var query = currentQuery();
		clearButton.hidden = query === '';
		if (query === shownQuery) return;   // nothing changed, e.g. only a trailing space was typed
		shownQuery = query;

		if (pending) pending.abort();       // a newer search replaces one still loading
		var request = pending = new AbortController();
		results.setAttribute('aria-busy', 'true');

		fetch(form.action + (query ? '?' + query : ''), { signal: request.signal })
			.then(function (response) {
				if (!response.ok) throw new Error('HTTP ' + response.status);
				return response.text();
			})
			.then(function (html) {
				var page = new DOMParser().parseFromString(html, 'text/html');
				['results-title', 'results-summary', 'results'].forEach(function (id) {
					var fresh = page.getElementById(id);
					if (fresh) document.getElementById(id).innerHTML = fresh.innerHTML;
				});
			})
			.catch(function (error) {
				if (error.name === 'AbortError') return;
				shownQuery = null;   // so the next search runs even if it is the same one
				results.innerHTML = '<div class="alert alert-error" role="alert"><%= icon("alert") %>'
					+ '<div>Could not load products. Check your connection and try again.</div></div>';
			})
			.finally(function () {
				if (pending === request) {
					pending = null;
					results.removeAttribute('aria-busy');
				}
			});
	}

	function clearFilters() {
		nameInput.value = '';
		minInput.value = floor;
		maxInput.value = ceil;
		updateSlider();
		search();
		nameInput.focus();
	}

	nameInput.addEventListener('input', scheduleSearch);
	minInput.addEventListener('input', function () { updateSlider(minInput); scheduleSearch(); });
	maxInput.addEventListener('input', function () { updateSlider(maxInput); scheduleSearch(); });

	// Enter searches straight away instead of reloading the page
	form.addEventListener('submit', function (event) {
		event.preventDefault();
		search();
	});

	// The Clear button, and "Show all products" when nothing is found (which is replaced on every search)
	document.addEventListener('click', function (event) {
		if (event.target.closest('[data-clear-filters]')) {
			event.preventDefault();
			clearFilters();
		}
	});

	window.addEventListener('resize', function () { updateSlider(); });
	if (document.fonts) document.fonts.ready.then(function () { updateSlider(); });

	// Coming back with Back, the browser may restore what was typed while showing the unfiltered page
	window.addEventListener('pageshow', function () {
		updateSlider();
		if (currentQuery() !== shownQuery) search();
	});

	updateSlider();
})();
</script>

</body>
</html>
