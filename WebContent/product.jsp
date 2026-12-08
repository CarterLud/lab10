<%@ page import="java.net.URLEncoder" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ include file="jdbc.jsp" %>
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

	try (Connection conn = DriverManager.getConnection(url, uid, pw)) {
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
		} else {
			error = "We couldn't find a product with that id.";
		}
	} catch (SQLException e) {
		error = "Database error: " + e.getMessage();
	} catch (NumberFormatException e) {
		error = "Invalid product id.";
	}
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
	String encodedName = URLEncoder.encode(productName, "UTF-8");
	String cartLink = "addcart.jsp?id=" + productId + "&name=" + encodedName + "&price=" + productPrice; %>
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
<% } %>
</main>

<%@ include file="cartbutton.jsp" %>

<%@ include file="footer.jsp" %>

</body>
</html>
