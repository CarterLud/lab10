<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.ArrayList, java.util.List, java.util.Locale, java.util.Map, java.text.SimpleDateFormat" %>
<%@ include file="jdbc.jsp" %>
<%!
	// One published review
	static class Review {
		int rating, customerId;
		String reviewer, comment;
		java.sql.Timestamp date;
	}

	static final String[] RATING_WORDS = {"", "Poor", "Fair", "Good", "Very good", "Excellent"};
%>
<%
	// Retrieve the product by id. hasDbImage tells us whether the binary productImage column has a picture.
	String sql = "SELECT p.productId, p.productName, p.productPrice, p.productImageURL, p.productDesc, c.categoryName, "
			+ "CASE WHEN p.productImage IS NULL THEN 0 ELSE 1 END AS hasDbImage "
			+ "FROM product p LEFT JOIN category c ON c.categoryId = p.categoryId "
			+ "WHERE p.productId = ?";

	String error = null;
	String productId = null, productName = null, productImageURL = null, productDesc = null, category = null;
	double productPrice = 0;
	boolean hasDbImage = false;

	// Reviews: the list, how many there are of each rating (index 1 to 5), and what the signed-in customer may do
	List<Review> reviews = new ArrayList<>();
	int[] ratingCounts = new int[6];
	double avgRating = 0;
	String userName = (String) session.getAttribute("authenticatedUser");
	int myCustomerId = -1;
	boolean boughtIt = false;
	Review myReview = null;

	try (Connection conn = openConnection()) {
		PreparedStatement pstmt = conn.prepareStatement(sql);
		pstmt.setInt(1, Integer.parseInt(request.getParameter("id")));
		ResultSet rs = pstmt.executeQuery();

		if (rs.next()) {
			productId       = rs.getString("productId");
			productName     = rs.getString("productName");
			productPrice    = rs.getDouble("productPrice");
			productImageURL = rs.getString("productImageURL");
			productDesc     = rs.getString("productDesc");
			category        = rs.getString("categoryName");
			hasDbImage      = rs.getInt("hasDbImage") == 1;

			// Newest reviews first
			PreparedStatement reviewStmt = conn.prepareStatement(
					"SELECT r.reviewRating, r.reviewDate, r.reviewComment, c.customerId, c.firstName, c.lastName "
					+ "FROM review r JOIN customer c ON c.customerId = r.customerId "
					+ "WHERE r.productId = ? ORDER BY r.reviewDate DESC, r.reviewId DESC");
			reviewStmt.setInt(1, rs.getInt("productId"));
			ResultSet reviewRs = reviewStmt.executeQuery();
			int ratingSum = 0;
			while (reviewRs.next()) {
				Review r = new Review();
				r.rating     = Math.max(1, Math.min(5, reviewRs.getInt("reviewRating")));
				r.date       = reviewRs.getTimestamp("reviewDate");
				r.comment    = reviewRs.getString("reviewComment");
				r.customerId = reviewRs.getInt("customerId");
				r.reviewer   = reviewerName(reviewRs.getString("firstName"), reviewRs.getString("lastName"));
				reviews.add(r);
				ratingCounts[r.rating]++;
				ratingSum += r.rating;
			}
			if (!reviews.isEmpty()) avgRating = (double) ratingSum / reviews.size();

			// May the signed-in customer review it? Only if they bought it, and once.
			if (userName != null) {
				PreparedStatement me = conn.prepareStatement(
						"SELECT c.customerId, (SELECT COUNT(*) FROM orderproduct op JOIN ordersummary os ON os.orderId = op.orderId "
						+ "WHERE os.customerId = c.customerId AND op.productId = ?) AS timesBought FROM customer c WHERE c.userid = ?");
				me.setInt(1, rs.getInt("productId"));
				me.setString(2, userName);
				ResultSet meRs = me.executeQuery();
				if (meRs.next()) {
					myCustomerId = meRs.getInt("customerId");
					boughtIt = meRs.getInt("timesBought") > 0;
				}
				for (Review r : reviews)
					if (r.customerId == myCustomerId) myReview = r;
			}
		} else {
			error = "We couldn't find a product with that id.";
		}
	} catch (SQLException e) {
		error = "Database error: " + e.getMessage();
	} catch (NumberFormatException e) {
		error = "Invalid product id.";
	}

	// The outcome of a review posted without JavaScript (review.jsp), shown once
	String reviewMessage = null, reviewError = null;
	Map<String, String> reviewErrors = null, reviewValues = null;
	if (productId != null && productId.equals(String.valueOf(session.getAttribute("reviewProduct")))) {
		reviewMessage = (String) session.getAttribute("reviewMessage");
		reviewError = (String) session.getAttribute("reviewError");
		@SuppressWarnings("unchecked") Map<String, String> e1 = (Map<String, String>) session.getAttribute("reviewErrors");
		@SuppressWarnings("unchecked") Map<String, String> v1 = (Map<String, String>) session.getAttribute("reviewValues");
		reviewErrors = e1;
		reviewValues = v1;
		for (String a : new String[] {"reviewProduct", "reviewMessage", "reviewError", "reviewErrors", "reviewValues"})
			session.removeAttribute(a);
	}
	if (reviewErrors == null) reviewErrors = new java.util.HashMap<>();
	String typedRating = reviewValues != null ? reviewValues.get("rating") : "";
	String typedComment = reviewValues != null ? reviewValues.get("comment") : "";

	SimpleDateFormat reviewDate = new SimpleDateFormat("MMMM d, yyyy", Locale.US);
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title><%= productName != null ? esc(productName) : "Product" %> &middot; Group 42 Grocery</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
<% if (error != null) { %>
	<div class="card empty">
		<div class="empty-icon is-error"><%= icon("alert") %></div>
		<h3>Product not available</h3>
		<p><%= esc(error) %></p>
		<a class="btn btn-primary" href="listprod.jsp">Continue shopping</a>
	</div>
<% } else {
	String cartLink = "addcart.jsp?id=" + productId; %>
	<div class="page-head">
		<div class="crumbs">
			<a href="listprod.jsp">Shop</a>
			<% if (has(category)) { %>&rsaquo; <%= esc(category) %><% } %>
			&rsaquo; <%= esc(productName) %>
		</div>
	</div>

	<section class="card product-detail">
		<div class="gallery">
		<% if (has(productImageURL)) { %>
			<figure class="gallery-item">
				<img src="<%= esc(productImageURL) %>" alt="<%= esc(productName) %>">
				<figcaption>Image from URL</figcaption>
			</figure>
		<% } %>
		<% if (hasDbImage) { %>
			<figure class="gallery-item">
				<img src="displayImage.jsp?id=<%= productId %>" alt="<%= esc(productName) %>">
				<figcaption>Image from database</figcaption>
			</figure>
		<% } %>
		<% if (!has(productImageURL) && !hasDbImage) { %>
			<%= productImage(null, productName, category, "gallery-tile") %>
		<% } %>
		</div>

		<div class="detail-info">
			<% if (has(category)) { %><span class="pill"><%= esc(category) %></span><% } %>
			<h1><%= esc(productName) %></h1>
			<a class="rating-summary" id="rating-summary" href="#reviews">
			<% if (reviews.isEmpty()) { %>
				<%= stars(0, null) %><span>No reviews yet</span>
			<% } else { %>
				<%= stars(avgRating, null) %><strong><%= ratingText(avgRating) %></strong><span><%= plural(reviews.size(), "review") %></span>
			<% } %>
			</a>
			<div class="detail-price"><%= money(productPrice) %></div>
			<dl class="details">
				<dt>Product id</dt><dd><%= esc(productId) %></dd>
				<% if (has(productDesc)) { %><dt>Pack size</dt><dd><%= esc(productDesc) %></dd><% } %>
			</dl>
			<div class="detail-actions">
				<a class="btn btn-primary" href="<%= esc(cartLink) %>" data-add-to-cart data-name="<%= esc(productName) %>"><%= icon("cart") %>Add to cart</a>
				<a class="btn btn-ghost" href="listprod.jsp">Continue shopping</a>
			</div>
		</div>
	</section>

	<%-- Reviews. After a review is posted in the background, the script below loads this page again
	     and swaps in this section and the rating summary above. --%>
	<section class="card section reviews" id="reviews" aria-labelledby="reviews-title">
		<div class="card-head">
			<h2 id="reviews-title">Customer reviews</h2>
			<p>From customers who bought <%= esc(productName) %></p>
		</div>
		<div class="reviews-layout">
			<div class="review-summary">
			<% if (reviews.isEmpty()) { %>
				<div class="review-average">&ndash;</div>
				<%= stars(0, "stars-lg") %>
				<p class="review-count">No reviews yet</p>
			<% } else { %>
				<div class="review-average"><%= ratingText(avgRating) %></div>
				<%= stars(avgRating, "stars-lg") %>
				<p class="review-count">Based on <%= plural(reviews.size(), "review") %></p>
			<% } %>
				<ol class="rating-bars" aria-label="Reviews by rating">
				<% for (int s = 5; s >= 1; s--) {
					long pct = reviews.isEmpty() ? 0 : Math.round(100.0 * ratingCounts[s] / reviews.size()); %>
					<li aria-label="<%= plural(s, "star") %>: <%= plural(ratingCounts[s], "review") %>">
						<span class="rating-bars-label" aria-hidden="true"><%= s %> &#9733;</span>
						<span class="rating-bars-track" aria-hidden="true"><span style="width: <%= pct %>%;"></span></span>
						<span class="rating-bars-count" aria-hidden="true"><%= ratingCounts[s] %></span>
					</li>
				<% } %>
				</ol>
			</div>

			<div class="review-main">
				<div class="write-review" id="write-review">
				<% if (reviewMessage != null) { %>
					<div class="alert alert-success" role="status" tabindex="-1" id="review-thanks"><%= icon("check") %><div><%= esc(reviewMessage) %></div></div>
				<% } %>
				<% if (userName == null) { %>
					<div class="review-gate">
						<%= icon("message") %>
						<div>
							<strong>Bought this product?</strong>
							<span><a href="review.jsp?productId=<%= productId %>">Log in to write a review</a>. Reviews come from customers who bought it.</span>
						</div>
					</div>
				<% } else if (myReview != null) { %>
					<% if (reviewMessage == null) { %>
					<div class="review-gate is-done">
						<%= icon("check") %>
						<div>
							<strong>You reviewed this product</strong>
							<span>on <%= reviewDate.format(myReview.date) %>. Each customer can review a product once.</span>
						</div>
					</div>
					<% } %>
				<% } else if (!boughtIt) { %>
					<div class="review-gate">
						<%= icon("bag") %>
						<div>
							<strong>Only customers who bought <%= esc(productName) %> can review it.</strong>
							<span>Once you've ordered it, come back to tell other shoppers what you thought.</span>
						</div>
					</div>
				<% } else { %>
					<form class="review-form" id="review-form" method="post" action="review.jsp" novalidate>
						<h3>Write a review</h3>
						<input type="hidden" name="productId" value="<%= productId %>">

						<div class="alert alert-error" id="review-error" role="alert"<%= reviewError == null ? " hidden" : "" %>>
							<%= icon("alert") %><div id="review-error-text"><%= reviewError != null ? esc(reviewError) : "" %></div>
						</div>

						<fieldset class="field star-field<%= reviewErrors.containsKey("rating") ? " has-error" : "" %>" id="rating-field">
							<legend>Your rating <span class="req" aria-hidden="true">*</span></legend>
							<div class="star-row">
								<div class="star-picker">
								<% for (int s = 1; s <= 5; s++) { %>
									<input type="radio" id="rating-<%= s %>" name="rating" value="<%= s %>"<%= String.valueOf(s).equals(typedRating) ? " checked" : "" %>
										<%= reviewErrors.containsKey("rating") ? " aria-describedby=\"rating-error\"" : "" %>><label for="rating-<%= s %>" title="<%= RATING_WORDS[s] %>"><span class="sr-only"><%= plural(s, "star") %>, <%= RATING_WORDS[s] %></span></label>
								<% } %>
								</div>
								<span class="star-word" id="star-word" aria-hidden="true"></span>
							</div>
							<% if (reviewErrors.containsKey("rating")) { %><div class="field-error" id="rating-error"><%= esc(reviewErrors.get("rating")) %></div><% } %>
						</fieldset>

						<div class="field<%= reviewErrors.containsKey("comment") ? " has-error" : "" %>" id="comment-field">
							<label for="comment">Your review <span class="req" aria-hidden="true">*</span></label>
							<textarea id="comment" name="comment" rows="4" maxlength="1000" placeholder="What did you like or not like? How did you use it?"
								<%= reviewErrors.containsKey("comment") ? "aria-invalid=\"true\" aria-describedby=\"comment-error\"" : "aria-describedby=\"comment-hint\"" %>><%= esc(typedComment) %></textarea>
							<% if (reviewErrors.containsKey("comment")) { %><div class="field-error" id="comment-error"><%= esc(reviewErrors.get("comment")) %></div><% } %>
							<div class="field-hint" id="comment-hint"><span id="comment-count"><%= typedComment.length() %></span> / 1000 characters &middot; at least 10</div>
						</div>

						<button class="btn btn-primary" type="submit" id="review-submit"><%= icon("message") %>Post review</button>
					</form>
				<% } %>
				</div>

			<% if (reviews.isEmpty()) { %>
				<p class="reviews-empty">Nobody has reviewed <%= esc(productName) %> yet.</p>
			<% } else { %>
				<ol class="review-list">
				<% for (Review r : reviews) { %>
					<li class="review<%= r == myReview ? " is-mine" : "" %>">
						<div class="review-head">
							<%= stars(r.rating, "stars-sm") %>
							<strong><%= RATING_WORDS[r.rating] %></strong>
							<% if (r == myReview) { %><span class="badge badge-success">Your review</span><% } %>
						</div>
						<p class="review-text"><%= esc(r.comment) %></p>
						<div class="review-meta">
							<span><%= esc(r.reviewer) %></span><span class="dot">&bull;</span>
							<span class="verified"><%= icon("tick") %>Verified buyer</span><span class="dot">&bull;</span>
							<time datetime="<%= new SimpleDateFormat("yyyy-MM-dd").format(r.date) %>"><%= reviewDate.format(r.date) %></time>
						</div>
					</li>
				<% } %>
				</ol>
			<% } %>
			</div>
		</div>
	</section>
<% } %>
</main>

<%@ include file="cartbutton.jsp" %>

<%@ include file="footer.jsp" %>

<script>
// Reviews: the star picker, checking the review as it's written, and posting it without leaving the page.
// review.jsp checks everything again. Without JavaScript the form posts normally and the page reloads.
(function () {
	var WORDS = ['', 'Poor', 'Fair', 'Good', 'Very good', 'Excellent'];
	var COMMENT_MIN = 10, COMMENT_MAX = 1000;
	var section = document.getElementById('reviews');
	if (!section) return;

	// Messages under a field: show one, or clear it with ''
	function setFieldError(field, control, id, message) {
		var old = document.getElementById(id);
		if (old) old.remove();
		field.classList.toggle('has-error', !!message);
		var hint = field.querySelector('.field-hint');
		if (message) {
			var note = document.createElement('div');
			note.className = 'field-error';
			note.id = id;
			note.textContent = message;
			if (hint) field.insertBefore(note, hint); else field.appendChild(note);
		}
		[].concat(control).forEach(function (c) {
			if (message) { c.setAttribute('aria-invalid', 'true'); c.setAttribute('aria-describedby', id); }
			else { c.removeAttribute('aria-invalid'); if (hint) c.setAttribute('aria-describedby', hint.id); else c.removeAttribute('aria-describedby'); }
		});
	}

	function commentProblem(text) {
		text = text.trim();
		if (!text) return 'Tell other shoppers what you thought.';
		if (text.length < COMMENT_MIN) return 'Write at least ' + COMMENT_MIN + ' characters (' + (COMMENT_MIN - text.length) + ' more).';
		if (text.length > COMMENT_MAX) return 'Keep it to ' + COMMENT_MAX + ' characters.';
		return '';
	}

	// The form is replaced after posting, so everything is set up again on the new one
	function setUp() {
		var form = document.getElementById('review-form');
		if (!form) return;
		var radios = Array.prototype.slice.call(form.querySelectorAll('input[name="rating"]'));
		var ratingField = document.getElementById('rating-field');
		var word = document.getElementById('star-word');
		var comment = document.getElementById('comment');
		var commentField = document.getElementById('comment-field');
		var count = document.getElementById('comment-count');
		var submit = document.getElementById('review-submit');
		var errorBox = document.getElementById('review-error');
		var errorText = document.getElementById('review-error-text');

		function chosen() { var r = form.querySelector('input[name="rating"]:checked'); return r ? Number(r.value) : 0; }
		function showWord(n) { word.textContent = n ? WORDS[n] : 'Choose 1 to 5 stars'; }
		showWord(chosen());

		// The word for the stars under the pointer, then back to the chosen rating
		form.querySelectorAll('.star-picker label').forEach(function (label, i) {
			label.addEventListener('pointerenter', function () { showWord(i + 1); });
			label.addEventListener('pointerleave', function () { showWord(chosen()); });
		});
		radios.forEach(function (r) {
			r.addEventListener('change', function () {
				showWord(chosen());
				setFieldError(ratingField, radios, 'rating-error', '');
			});
		});

		comment.addEventListener('input', function () {
			var n = comment.value.trim().length;
			count.textContent = n;
			count.parentNode.classList.toggle('is-short', n > 0 && n < COMMENT_MIN);
			if (commentField.classList.contains('has-error')) setFieldError(commentField, comment, 'comment-error', commentProblem(comment.value));
		});
		comment.addEventListener('blur', function () {
			if (comment.value.trim()) setFieldError(commentField, comment, 'comment-error', commentProblem(comment.value));
		});

		form.addEventListener('submit', function (event) {
			event.preventDefault();
			var ratingProblem = chosen() ? '' : 'Choose a rating from 1 to 5 stars.';
			var textProblem = commentProblem(comment.value);
			setFieldError(ratingField, radios, 'rating-error', ratingProblem);
			setFieldError(commentField, comment, 'comment-error', textProblem);
			if (ratingProblem || textProblem) {
				errorBox.hidden = true;
				(ratingProblem ? radios[0] : comment).focus();
				return;
			}

			submit.disabled = true;
			submit.classList.add('is-busy');
			fetch(form.action, {
				method: 'POST',
				headers: { Accept: 'application/json' },
				body: new URLSearchParams(new FormData(form))   // URL-encoded, which the JSP reads with getParameter
			})
				.then(function (response) {
					return response.json().catch(function () { return {}; }).then(function (json) {
						if (!response.ok) { var e = new Error(json.error || 'The server answered ' + response.status + '.'); e.fields = json.errors; throw e; }
						return json;
					});
				})
				.then(refresh)
				.catch(function (error) {
					submit.disabled = false;
					submit.classList.remove('is-busy');
					var fields = error.fields || {};
					if (fields.rating) setFieldError(ratingField, radios, 'rating-error', fields.rating);
					if (fields.comment) setFieldError(commentField, comment, 'comment-error', fields.comment);
					errorText.textContent = fields.rating || fields.comment ? 'Please fix the highlighted fields.' : error.message;
					errorBox.hidden = false;
				});
		});
	}

	// Load this page again and swap in the new reviews and rating, with a thank-you in place of the form
	function refresh() {
		return fetch(location.pathname + location.search, { headers: { Accept: 'text/html' } })
			.then(function (response) { return response.text(); })
			.then(function (html) {
				var page = new DOMParser().parseFromString(html, 'text/html');
				['reviews', 'rating-summary'].forEach(function (id) {
					var fresh = page.getElementById(id);
					if (fresh) document.getElementById(id).innerHTML = fresh.innerHTML;
				});
				var gate = section.querySelector('.write-review');
				gate.insertAdjacentHTML('afterbegin', '<div class="alert alert-success" role="status" tabindex="-1" id="review-thanks">'
					+ '<%= icon("check") %><div>Thanks! Your review has been posted.</div></div>');
				var mine = gate.querySelector('.review-gate.is-done');
				if (mine) mine.remove();
				var thanks = document.getElementById('review-thanks');
				thanks.focus();
				var newReview = section.querySelector('.review.is-mine');
				if (newReview) newReview.classList.add('is-new');
				setUp();   // in case the new section has a form again
			});
	}

	setUp();
	var thanks = document.getElementById('review-thanks');
	if (thanks) thanks.focus();
})();
</script>

</body>
</html>
