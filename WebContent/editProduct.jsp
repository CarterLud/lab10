<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.math.BigDecimal, java.util.ArrayList, java.util.HashMap, java.util.List, java.util.Map" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="adminAuth.jsp" %>
<%!
	// Limits from the product table DDL
	static final int NAME_MAX = 40, DESC_MAX = 1000, URL_MAX = 100;
	static final BigDecimal PRICE_MAX = new BigDecimal("99999999.99");   // DECIMAL(10,2)
	static final int IMAGE_MAX_BYTES = 1000000;                            // an uploaded picture, after resizing
	static final String JPEG_DATA_URL = "data:image/jpeg;base64,";

	// " has-error" for a field with an error
	static String errorClass(String error) { return error != null ? " has-error" : ""; }

	// aria attributes tying an input to its error or hint
	static String describedBy(String name, String error, boolean hasHint) {
		if (error != null) return " aria-invalid=\"true\" aria-describedby=\"" + name + "-error\"";
		return hasHint ? " aria-describedby=\"" + name + "-hint\"" : "";
	}

	// The error under a field, or else its hint
	static String fieldNote(String name, String error, String hint) {
		if (error != null) return "<div class=\"field-error\" id=\"" + name + "-error\">" + esc(error) + "</div>";
		if (hint != null) return "<div class=\"field-hint\" id=\"" + name + "-hint\">" + hint + "</div>";
		return "";
	}
%>
<%
	/*
		Add a product (editProduct.jsp) or edit one (editProduct.jsp?id=3). The form posts back here; if every
		field is valid the product is saved and we go back to the product list, otherwise the form is shown again
		with a message under each field to fix. The script at the bottom checks the fields as they are typed,
		previews the product as the shop will show it, and shrinks an uploaded picture before it is sent.
	*/
	request.setCharacterEncoding("UTF-8");

	Map<String, String> values = new HashMap<>();   // what the form shows
	Map<String, String> errors = new HashMap<>();   // field name -> message
	String formError = null;
	boolean isPost = "POST".equalsIgnoreCase(request.getMethod());

	// Which product: none when adding
	String idParam = request.getParameter("id");
	Integer productId = null;
	boolean badId = false;
	if (has(idParam)) {
		try { productId = Integer.valueOf(idParam.trim()); } catch (NumberFormatException e) { badId = true; }
	}

	List<String[]> categories = new ArrayList<>();   // {id, name}
	boolean found = productId == null && !badId;     // adding needs no product
	boolean hasDbImage = false;
	String originalName = null;

	try (Connection conn = openConnection()) {
		try (Statement stmt = conn.createStatement(); ResultSet rs = stmt.executeQuery("SELECT categoryId, categoryName FROM category ORDER BY categoryName")) {
			while (rs.next()) categories.add(new String[] { rs.getString("categoryId"), rs.getString("categoryName") });
		}

		if (productId != null) {
			PreparedStatement ps = conn.prepareStatement("SELECT productName, categoryId, productPrice, productDesc, productImageURL, "
					+ "CASE WHEN productImage IS NULL THEN 0 ELSE 1 END AS hasDbImage FROM product WHERE productId = ?");
			ps.setInt(1, productId);
			ResultSet rs = ps.executeQuery();
			if (rs.next()) {
				found = true;
				originalName = rs.getString("productName");
				hasDbImage = rs.getInt("hasDbImage") == 1;
				if (!isPost) {   // first visit: show the product as it is
					values.put("productName", originalName);
					values.put("categoryId", rs.getString("categoryId") == null ? "" : rs.getString("categoryId"));
					values.put("productPrice", rs.getBigDecimal("productPrice") == null ? "" : rs.getBigDecimal("productPrice").toPlainString());
					values.put("productDesc", rs.getString("productDesc") == null ? "" : rs.getString("productDesc"));
					values.put("productImageURL", rs.getString("productImageURL") == null ? "" : rs.getString("productImageURL"));
				}
			}
		}

		if (isPost && found) {
			// ---------- 1. Read and check every field ----------
			for (String f : new String[] {"productName", "categoryId", "productPrice", "productDesc", "productImageURL", "imageData"}) {
				String v = request.getParameter(f);
				values.put(f, v == null ? "" : v.trim());
			}
			boolean removeImage = "1".equals(request.getParameter("removeImage"));
			if (removeImage) values.put("removeImage", "1");

			String name = values.get("productName");
			if (name.isEmpty()) errors.put("productName", "Enter the product's name.");
			else if (name.length() > NAME_MAX) errors.put("productName", "The name can be at most " + NAME_MAX + " characters.");
			else {
				// Names are unique, so customers can tell products apart (case is ignored)
				PreparedStatement dup = conn.prepareStatement("SELECT 1 FROM product WHERE productName = ? AND productId <> ?");
				dup.setString(1, name);
				dup.setInt(2, productId == null ? -1 : productId);
				if (dup.executeQuery().next()) errors.put("productName", "Another product is already called \"" + name + "\".");
			}

			Integer categoryId = null;
			for (String[] c : categories)
				if (c[0].equals(values.get("categoryId"))) categoryId = Integer.valueOf(c[0]);
			if (categoryId == null) errors.put("categoryId", "Choose a category.");

			BigDecimal price = null;
			String priceText = values.get("productPrice").replace("$", "").replace(",", "").trim();
			if (priceText.isEmpty()) errors.put("productPrice", "Enter a price.");
			else {
				try {
					price = new BigDecimal(priceText);
					if (price.signum() <= 0) errors.put("productPrice", "The price must be more than $0.00.");
					else if (price.compareTo(PRICE_MAX) > 0) errors.put("productPrice", "The price can be at most " + money(PRICE_MAX.doubleValue()) + ".");
					else if (price.stripTrailingZeros().scale() > 2) errors.put("productPrice", "Use at most two decimal places (cents).");
				} catch (NumberFormatException e) {
					errors.put("productPrice", "Enter the price as a number, like 18.50.");
				}
			}

			String desc = values.get("productDesc");
			if (desc.length() > DESC_MAX) errors.put("productDesc", "The description can be at most " + DESC_MAX + " characters (it has " + desc.length() + ").");

			// A picture's address: a web address, or a path on this site such as img/6.jpg
			String imageUrl = values.get("productImageURL");
			if (imageUrl.length() > URL_MAX) errors.put("productImageURL", "The address can be at most " + URL_MAX + " characters.");
			else if (!imageUrl.isEmpty() && !imageUrl.matches("https?://[^\\s\"'<>]+|[A-Za-z0-9][A-Za-z0-9._/-]*"))
				errors.put("productImageURL", "Enter a web address starting with http:// or https://, or a path on this site like img/6.jpg.");

			// An uploaded picture, already resized to a JPEG by the script below
			byte[] image = null;
			String imageData = values.get("imageData");
			if (!imageData.isEmpty()) {
				try {
					if (!imageData.startsWith(JPEG_DATA_URL)) throw new IllegalArgumentException();
					image = java.util.Base64.getDecoder().decode(imageData.substring(JPEG_DATA_URL.length()).replace(' ', '+'));
					if (image.length < 3 || (image[0] & 0xFF) != 0xFF || (image[1] & 0xFF) != 0xD8 || (image[2] & 0xFF) != 0xFF)
						throw new IllegalArgumentException();   // every JPEG starts with FF D8 FF
					if (image.length > IMAGE_MAX_BYTES)
						errors.put("imageData", "That picture is too large (" + (image.length / 1000) + " KB). The most is " + (IMAGE_MAX_BYTES / 1000) + " KB.");
				} catch (IllegalArgumentException e) {
					errors.put("imageData", "The uploaded picture couldn't be read. Please choose it again.");
					values.put("imageData", "");
				}
			}

			// ---------- 2. Save ----------
			if (errors.isEmpty()) {
				String descValue = desc.isEmpty() ? null : desc;
				String urlValue = imageUrl.isEmpty() ? null : imageUrl;
				if (productId == null) {
					PreparedStatement insert = conn.prepareStatement("INSERT INTO product "
							+ "(productName, categoryId, productPrice, productDesc, productImageURL, productImage) "
							+ "OUTPUT INSERTED.productId VALUES (?, ?, ?, ?, ?, ?)");
					insert.setString(1, name);
					insert.setInt(2, categoryId);
					insert.setBigDecimal(3, price);
					insert.setString(4, descValue);
					insert.setString(5, urlValue);
					if (image != null) insert.setBytes(6, image); else insert.setNull(6, Types.VARBINARY);
					ResultSet keys = insert.executeQuery();
					keys.next();
					productId = keys.getInt(1);
					session.setAttribute("adminMessage", "Added " + name + ". Give it some stock on the Inventory page so it can be shipped.");
				} else {
					String imageSql = image != null ? ", productImage = ?" : removeImage ? ", productImage = NULL" : "";
					PreparedStatement update = conn.prepareStatement("UPDATE product SET productName = ?, categoryId = ?, "
							+ "productPrice = ?, productDesc = ?, productImageURL = ?" + imageSql + " WHERE productId = ?");
					int p = 1;
					update.setString(p++, name);
					update.setInt(p++, categoryId);
					update.setBigDecimal(p++, price);
					update.setString(p++, descValue);
					update.setString(p++, urlValue);
					if (image != null) update.setBytes(p++, image);
					update.setInt(p, productId);
					if (update.executeUpdate() == 0) formError = "This product was deleted while you were editing it, so nothing was saved.";
					else session.setAttribute("adminMessage", "Saved your changes to " + name + ".");
				}

				if (formError == null) {   // Post/Redirect/Get: going back or refreshing won't post the form again
					response.sendRedirect("adminProducts.jsp#product-" + productId);
					return;
				}
			}
		}
	} catch (SQLException e) {
		formError = "Database error, nothing was saved: " + e.getMessage();
	}

	boolean adding = productId == null;
	String heading = adding ? "Add a product" : "Edit " + (originalName != null ? originalName : "product");
	for (String f : new String[] {"productName", "categoryId", "productPrice", "productDesc", "productImageURL", "imageData"})
		values.putIfAbsent(f, "");
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title><%= esc(heading) %> &middot; Admin &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
	<div class="page-head">
		<div class="crumbs"><a href="admin.jsp">Admin</a> &rsaquo; <a href="adminProducts.jsp">Products</a> &rsaquo; <%= adding ? "Add" : "Edit" %></div>
		<h1><%= esc(heading) %></h1>
		<p class="lede">Fields marked <span class="req">*</span> are required. The preview shows the product as customers will see it in the shop.</p>
	</div>

	<%@ include file="adminNav.jsp" %>

<% if (formError != null) { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><strong>Something went wrong.</strong><%= esc(formError) %></div></div>
<% } %>

<% if (!found) { %>
	<div class="card empty">
		<div class="empty-icon is-error"><%= icon("alert") %></div>
		<h3>Product not found</h3>
		<p>There's no product with that id. It may have been deleted.</p>
		<a class="btn btn-primary" href="adminProducts.jsp">Back to products</a>
	</div>
<% } else { %>
	<% if (!errors.isEmpty()) { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><strong>Please fix the highlighted fields.</strong>Nothing has been saved yet.</div></div>
	<% } %>
	<div class="alert alert-error" id="client-errors" role="alert" hidden><%= icon("alert") %><div><strong>Please fix the highlighted fields.</strong>Nothing has been saved yet.</div></div>

	<form class="split product-form" id="product-form" method="post" action="editProduct.jsp" novalidate>
		<% if (!adding) { %><input type="hidden" name="id" value="<%= productId %>"><% } %>

		<div class="card">
			<section class="form-section">
				<div class="form-section-intro">
					<h2>Details</h2>
					<p>What the product is called, where it's listed and what it costs.</p>
				</div>
				<div class="fields">
					<div class="field wide<%= errorClass(errors.get("productName")) %>">
						<label for="productName">Name <span class="req" aria-hidden="true">*</span></label>
						<input type="text" id="productName" name="productName" value="<%= esc(values.get("productName")) %>"
							maxlength="<%= NAME_MAX %>" required autocomplete="off"<%= describedBy("productName", errors.get("productName"), false) %>>
						<%= fieldNote("productName", errors.get("productName"), null) %>
					</div>
					<div class="field<%= errorClass(errors.get("categoryId")) %>">
						<label for="categoryId">Category <span class="req" aria-hidden="true">*</span></label>
						<select class="input select" id="categoryId" name="categoryId" required<%= describedBy("categoryId", errors.get("categoryId"), false) %>>
							<option value="">Choose a category</option>
						<% for (String[] c : categories) {
							String[] colour = tileColour(c[1]); %>
							<option value="<%= c[0] %>" data-bg="<%= colour[0] %>" data-fg="<%= colour[1] %>"<%= c[0].equals(values.get("categoryId")) ? " selected" : "" %>><%= esc(c[1]) %></option>
						<% } %>
						</select>
						<%= fieldNote("categoryId", errors.get("categoryId"), null) %>
					</div>
					<div class="field<%= errorClass(errors.get("productPrice")) %>">
						<label for="productPrice">Price (CAD) <span class="req" aria-hidden="true">*</span></label>
						<div class="input-prefix">
							<span aria-hidden="true">$</span>
							<input type="text" inputmode="decimal" id="productPrice" name="productPrice" value="<%= esc(values.get("productPrice")) %>"
								placeholder="0.00" required autocomplete="off"<%= describedBy("productPrice", errors.get("productPrice"), false) %>>
						</div>
						<%= fieldNote("productPrice", errors.get("productPrice"), null) %>
					</div>
				</div>
			</section>

			<section class="form-section">
				<div class="form-section-intro">
					<h2>Description</h2>
					<p>Shown on the product card and as the specs on the product page.</p>
				</div>
				<div class="fields">
					<div class="field wide<%= errorClass(errors.get("productDesc")) %>">
						<label for="productDesc">Description</label>
						<textarea id="productDesc" name="productDesc" rows="3" maxlength="<%= DESC_MAX %>"
							placeholder="e.g. 8 cores / 16 threads, Socket AM5"<%= describedBy("productDesc", errors.get("productDesc"), true) %>><%= esc(values.get("productDesc")) %></textarea>
						<%= fieldNote("productDesc", errors.get("productDesc"), "<span id=\"desc-count\">" + values.get("productDesc").length() + "</span> / " + DESC_MAX + " characters") %>
					</div>
				</div>
			</section>

			<section class="form-section">
				<div class="form-section-intro">
					<h2>Picture</h2>
					<p>Link to a picture, upload one to keep in the database, or both. The shop shows the linked picture first.</p>
				</div>
				<div class="fields">
					<div class="field wide<%= errorClass(errors.get("productImageURL")) %>">
						<label for="productImageURL">Picture address</label>
						<input type="text" id="productImageURL" name="productImageURL" value="<%= esc(values.get("productImageURL")) %>"
							maxlength="<%= URL_MAX %>" placeholder="img/6.jpg or https://&hellip;" autocomplete="off"<%= describedBy("productImageURL", errors.get("productImageURL"), true) %>>
						<%= fieldNote("productImageURL", errors.get("productImageURL"), "A path on this site, like img/1.jpg, or a full web address.") %>
					</div>

					<div class="field wide<%= errorClass(errors.get("imageData")) %>">
						<span class="field-label" id="upload-label">Uploaded picture</span>
						<div class="upload">
							<div class="upload-thumb" id="upload-thumb">
								<img id="upload-img" alt="" <%= has(values.get("imageData")) ? "src=\"" + esc(values.get("imageData")) + "\""
										: hasDbImage ? "src=\"displayImage.jsp?id=" + productId + "\"" : "hidden" %>>
								<span class="upload-none" id="upload-none"<%= has(values.get("imageData")) || hasDbImage ? " hidden" : "" %>><%= icon("image") %></span>
							</div>
							<div class="upload-body">
								<div class="upload-buttons">
									<input class="sr-only" type="file" id="image-file" accept="image/*" aria-labelledby="upload-label upload-choose">
									<label class="btn btn-ghost btn-sm" for="image-file" id="upload-choose"><%= icon("upload") %><%= hasDbImage ? "Replace picture" : "Choose picture" %></label>
									<button class="btn btn-ghost btn-sm" type="button" id="upload-undo" hidden>Don't use this picture</button>
								</div>
								<p class="field-hint" id="upload-info"><%= has(values.get("imageData")) ? "New picture, saved when you save the product."
										: hasDbImage ? "The picture in the database now." : "JPEG, PNG, GIF or WebP. It's resized to at most 800 pixels and saved as a JPEG." %></p>
							<% if (hasDbImage) { %>
								<label class="check"><input type="checkbox" name="removeImage" value="1" id="removeImage"<%= values.containsKey("removeImage") ? " checked" : "" %>>Remove the uploaded picture</label>
							<% } %>
							</div>
						</div>
						<input type="hidden" name="imageData" id="imageData" value="<%= esc(values.get("imageData")) %>">
						<%= fieldNote("imageData", errors.get("imageData"), null) %>
						<noscript><p class="field-hint">Uploading a picture needs JavaScript.</p></noscript>
					</div>
				</div>
			</section>

			<div class="form-actions">
				<a class="btn btn-ghost" href="adminProducts.jsp">Cancel</a>
				<button class="btn btn-primary" type="submit"><%= icon("check") %><%= adding ? "Add product" : "Save changes" %></button>
			</div>
		</div>

		<%-- How the shop's product card will look (listprod.jsp), updated as the form changes --%>
		<aside class="preview" aria-label="Shop preview">
			<p class="preview-label">Shop preview</p>
			<article class="card product-card preview-card" aria-hidden="true">
				<div class="product-media-link" id="preview-media"></div>
				<div class="product-body">
					<span class="pill" id="preview-category"></span>
					<h3 class="product-name" id="preview-name"></h3>
					<p class="product-desc" id="preview-desc"></p>
					<div class="product-foot">
						<span class="price" id="preview-price"></span>
						<span class="btn btn-primary btn-sm"><%= icon("plus") %>Add to cart</span>
					</div>
				</div>
			</article>
			<% if (!adding) { %><p class="preview-link"><a href="product.jsp?id=<%= productId %>">View the product page <%= icon("arrow") %></a></p><% } %>
		</aside>
	</form>
<% } %>
</main>

<%@ include file="footer.jsp" %>

<% if (found) { %>
<script>
(function () {
	var form = document.getElementById('product-form');
	var nameInput = document.getElementById('productName');
	var categorySelect = document.getElementById('categoryId');
	var priceInput = document.getElementById('productPrice');
	var descInput = document.getElementById('productDesc');
	var urlInput = document.getElementById('productImageURL');
	var fileInput = document.getElementById('image-file');
	var imageData = document.getElementById('imageData');
	var uploadImg = document.getElementById('upload-img');
	var uploadNone = document.getElementById('upload-none');
	var uploadInfo = document.getElementById('upload-info');
	var undoButton = document.getElementById('upload-undo');
	var removeBox = document.getElementById('removeImage');
	var clientErrors = document.getElementById('client-errors');

	var MAX_SIDE = 800;   // longest side of an uploaded picture, in pixels
	var NAME_MAX = <%= NAME_MAX %>, DESC_MAX = <%= DESC_MAX %>;
	var dbImage = <%= hasDbImage ? "'displayImage.jsp?id=" + productId + "'" : "null" %>;
	var savedInfo = uploadInfo.textContent;
	var money = new Intl.NumberFormat('en-CA', { style: 'currency', currency: 'CAD' });

	// ---------- Checking fields (the server checks them again when the form is posted) ----------

	// The message for a field, or '' if it is fine
	function problem(input) {
		var v = input.value.trim();
		switch (input.id) {
			case 'productName':
				if (!v) return 'Enter the product’s name.';
				if (v.length > NAME_MAX) return 'The name can be at most ' + NAME_MAX + ' characters.';
				return '';
			case 'categoryId':
				return v ? '' : 'Choose a category.';
			case 'productPrice':
				v = v.replace(/[$,]/g, '');
				if (!v) return 'Enter a price.';
				if (!/^\d+(\.\d+)?$|^\.\d+$/.test(v)) return 'Enter the price as a number, like 18.50.';
				if (Number(v) <= 0) return 'The price must be more than $0.00.';
				if (Number(v) > 99999999.99) return 'The price can be at most $99,999,999.99.';
				if (/\.\d*[1-9]\d*$/.test(v) && v.split('.')[1].replace(/0+$/, '').length > 2) return 'Use at most two decimal places (cents).';
				return '';
			case 'productDesc':
				return input.value.trim().length > DESC_MAX ? 'The description can be at most ' + DESC_MAX + ' characters.' : '';
			case 'productImageURL':
				if (v && !/^(https?:\/\/[^\s"'<>]+|[A-Za-z0-9][A-Za-z0-9._\/-]*)$/.test(v))
					return 'Enter a web address starting with http:// or https://, or a path on this site like img/6.jpg.';
				return '';
		}
		return '';
	}

	// Show (or clear) a field's message, in place of the server's
	function showProblem(input, message) {
		var field = input.closest('.field');
		var old = document.getElementById(input.id + '-error');
		if (old) old.remove();
		var hint = document.getElementById(input.id + '-hint');
		field.classList.toggle('has-error', !!message);
		if (message) {
			var note = document.createElement('div');
			note.className = 'field-error';
			note.id = input.id + '-error';
			note.textContent = message;
			(input.closest('.input-prefix') || input).insertAdjacentElement('afterend', note);
			input.setAttribute('aria-invalid', 'true');
			input.setAttribute('aria-describedby', note.id);
			if (hint) hint.hidden = true;
		} else {
			input.removeAttribute('aria-invalid');
			if (hint) { hint.hidden = false; input.setAttribute('aria-describedby', hint.id); }
			else input.removeAttribute('aria-describedby');
		}
		return !message;
	}

	var checked = [nameInput, categorySelect, priceInput, descInput, urlInput];
	checked.forEach(function (input) {
		// Check a field when leaving it; once it shows a problem, re-check as they type so it clears straight away
		input.addEventListener('blur', function () { showProblem(input, problem(input)); });
		input.addEventListener('input', function () {
			if (input.closest('.field').classList.contains('has-error')) showProblem(input, problem(input));
		});
	});

	form.addEventListener('submit', function (event) {
		var first = null;
		checked.forEach(function (input) {
			if (!showProblem(input, problem(input)) && !first) first = input;
		});
		clientErrors.hidden = !first;
		if (first) {
			event.preventDefault();
			first.focus();
		}
	});

	// ---------- Description length ----------

	var descCount = document.getElementById('desc-count');
	descInput.addEventListener('input', function () {
		if (descCount) descCount.textContent = descInput.value.length;
	});

	// ---------- Uploading a picture: shrink it to a JPEG here, so a small file is sent ----------

	function showUpload(src, info) {
		uploadImg.hidden = !src;
		if (src) uploadImg.src = src; else uploadImg.removeAttribute('src');
		uploadNone.hidden = !!src;
		uploadInfo.textContent = info;
	}

	fileInput.addEventListener('change', function () {
		var file = fileInput.files[0];
		if (!file) return;
		var field = fileInput.closest('.field');
		var oldError = document.getElementById('imageData-error');
		if (oldError) oldError.remove();
		field.classList.remove('has-error');

		if (!/^image\//.test(file.type)) {
			uploadInfo.textContent = 'That file isn’t a picture. Choose a JPEG, PNG, GIF or WebP image.';
			field.classList.add('has-error');
			fileInput.value = '';
			return;
		}

		var url = URL.createObjectURL(file);
		var img = new Image();
		img.onload = function () {
			var scale = Math.min(1, MAX_SIDE / Math.max(img.naturalWidth, img.naturalHeight));
			var canvas = document.createElement('canvas');
			canvas.width = Math.round(img.naturalWidth * scale);
			canvas.height = Math.round(img.naturalHeight * scale);
			var ctx = canvas.getContext('2d');
			ctx.fillStyle = '#fff';   // a transparent PNG becomes white, not black, as a JPEG
			ctx.fillRect(0, 0, canvas.width, canvas.height);
			ctx.drawImage(img, 0, 0, canvas.width, canvas.height);
			URL.revokeObjectURL(url);

			var data = canvas.toDataURL('image/jpeg', 0.85);
			imageData.value = data;
			var kb = Math.round((data.length - 23) * 3 / 4 / 1000);   // size once decoded from base64
			showUpload(data, file.name + ': ' + canvas.width + ' × ' + canvas.height + ' pixels, ' + kb + ' KB. Saved when you save the product.');
			undoButton.hidden = false;
			if (removeBox) removeBox.checked = false;
			updatePreview();
		};
		img.onerror = function () {
			URL.revokeObjectURL(url);
			uploadInfo.textContent = 'That picture couldn’t be opened. Try another file.';
			field.classList.add('has-error');
		};
		img.src = url;
		fileInput.value = '';   // so choosing the same file again still counts as a change
	});

	undoButton.addEventListener('click', function () {
		imageData.value = '';
		undoButton.hidden = true;
		showUpload(dbImage, savedInfo);
		updatePreview();
		document.getElementById('upload-choose').focus();
	});

	if (removeBox) removeBox.addEventListener('change', function () {
		uploadImg.classList.toggle('is-removed', removeBox.checked);
		updatePreview();
	});
	if (imageData.value) undoButton.hidden = false;

	// ---------- Live preview of the shop card ----------

	var preview = {
		media: document.getElementById('preview-media'),
		category: document.getElementById('preview-category'),
		name: document.getElementById('preview-name'),
		desc: document.getElementById('preview-desc'),
		price: document.getElementById('preview-price')
	};
	var urlFailed = false;   // the picture address didn't load: show the next picture instead

	// Up to two initials, like initials() in util.jsp
	function initials(text) {
		var out = '';
		text.trim().split(/\s+/).forEach(function (w) {
			if (out.length < 2 && w && /[A-Za-z0-9]/.test(w.charAt(0))) out += w.charAt(0).toUpperCase();
		});
		return out || '?';
	}

	// The picture the shop would show: the linked one, else the uploaded one, else a coloured tile with initials
	function pictureSource() {
		var url = urlInput.value.trim();
		if (url && !urlFailed && !problem(urlInput)) return url;
		if (imageData.value) return imageData.value;
		if (dbImage && !(removeBox && removeBox.checked)) return dbImage;
		return null;
	}

	var shownSource;
	function updatePreview() {
		var name = nameInput.value.trim() || 'Product name';
		var option = categorySelect.options[categorySelect.selectedIndex];
		preview.name.textContent = name;
		preview.category.textContent = option.value ? option.text : 'Category';
		preview.desc.textContent = descInput.value.trim();
		preview.desc.hidden = !descInput.value.trim();
		var price = Number(priceInput.value.replace(/[$,]/g, ''));
		preview.price.textContent = priceInput.value.trim() && isFinite(price) ? money.format(price) : '$0.00';

		var src = pictureSource();
		if (src) {
			if (src !== shownSource) {
				var img = document.createElement('img');
				img.className = 'product-media';
				img.alt = '';
				img.onerror = function () { if (src === urlInput.value.trim()) { urlFailed = true; updatePreview(); } };
				img.src = src;
				preview.media.replaceChildren(img);
			}
		} else {
			var tile = preview.media.querySelector('span.product-media') || document.createElement('span');
			tile.className = 'product-media';
			tile.style.background = option.getAttribute('data-bg') || '#eef1ef';
			tile.style.color = option.getAttribute('data-fg') || '#5d6b66';
			tile.textContent = initials(name);
			if (!tile.parentNode) preview.media.replaceChildren(tile);
		}
		shownSource = src;
	}

	[nameInput, priceInput, descInput].forEach(function (input) { input.addEventListener('input', updatePreview); });
	categorySelect.addEventListener('change', updatePreview);
	urlInput.addEventListener('input', function () { urlFailed = false; updatePreview(); });
	updatePreview();
})();
</script>
<% } %>

</body>
</html>
