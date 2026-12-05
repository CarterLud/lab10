<%@ page import="java.sql.*, java.net.URLEncoder, java.util.ArrayList, java.util.List" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%!
	// One product card on the page
	static class ProductCard {
		int id;
		String name, category, imageUrl, desc;
		double price;
	}
%>
<%
	String url = "jdbc:sqlserver://cosc304_sqlserver:1433;DatabaseName=orders;TrustServerCertificate=True";
	String uid = "sa";
	String pw = "304#sa#pw";

	String name = request.getParameter("productName");

	// No search yet (first page load) or a blank search: match every product
	if (name == null)
		name = "";
	name = name.trim();

	List<ProductCard> products = new ArrayList<>();
	String dbError = null;

	// Load driver class (otherwise this page only works if another page already loaded it)
	try {
		Class.forName("com.microsoft.sqlserver.jdbc.SQLServerDriver");
	} catch (ClassNotFoundException e) {
		dbError = "ClassNotFoundException: " + e;
	}

	try (Connection conn = DriverManager.getConnection(url, uid, pw)) {
		PreparedStatement pstmt = conn.prepareStatement(
				"SELECT p.productId, p.productName, p.productPrice, p.productImageURL, p.productDesc, c.categoryName "
				+ "FROM product p LEFT JOIN category c ON c.categoryId = p.categoryId "
				+ "WHERE p.productName LIKE ? ORDER BY p.productId");
		pstmt.setString(1, "%" + name + "%");
		ResultSet rs = pstmt.executeQuery();

		while (rs.next()) {
			ProductCard p = new ProductCard();
			p.id       = rs.getInt("productId");
			p.name     = rs.getString("productName");
			p.price    = rs.getDouble("productPrice");
			p.imageUrl = rs.getString("productImageURL");
			p.desc     = rs.getString("productDesc");
			p.category = rs.getString("categoryName");
			products.add(p);
		}
	}
	catch (SQLException e) {
		dbError = "Database error: " + e.getMessage();
	}
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Shop &middot; Group 42 Grocery</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
	<div class="page-head">
		<h1><%= name.isEmpty() ? "All products" : "Search results" %></h1>
		<p class="lede">
			<%= name.isEmpty() ? "Search for the products you want to buy." : "Products matching &ldquo;" + esc(name) + "&rdquo;" %>
			&middot; <%= products.size() %> <%= products.size() == 1 ? "product" : "products" %>
		</p>
	</div>

	<form class="toolbar" method="get" action="listprod.jsp" role="search">
		<div class="search-box">
			<%= icon("search") %>
			<input class="input" type="search" name="productName" value="<%= esc(name) %>"
				placeholder="Search products (leave blank for all)" aria-label="Search products">
		</div>
		<button class="btn btn-primary" type="submit">Search</button>
		<% if (!name.isEmpty()) { %><a class="btn btn-ghost" href="listprod.jsp">Clear</a><% } %>
	</form>

<% if (dbError != null) { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><%= esc(dbError) %></div></div>
<% } else if (products.isEmpty()) { %>
	<div class="card empty">
		<div class="empty-icon"><%= icon("search") %></div>
		<h3>No products found</h3>
		<p>Nothing matches &ldquo;<%= esc(name) %>&rdquo;. Try a different search.</p>
		<a class="btn btn-primary" href="listprod.jsp">Show all products</a>
	</div>
<% } else { %>
	<div class="product-grid">
	<% for (ProductCard p : products) {
		String cartLink = "addcart.jsp?id=" + p.id + "&name=" + URLEncoder.encode(p.name, "UTF-8") + "&price=" + p.price; %>
		<article class="card product-card">
			<a class="product-media-link" href="product.jsp?id=<%= p.id %>" tabindex="-1">
				<%= productImage(p.imageUrl, p.name, p.category, "product-media") %>
			</a>
			<div class="product-body">
				<% if (has(p.category)) { %><span class="pill"><%= esc(p.category) %></span><% } %>
				<h3 class="product-name"><a href="product.jsp?id=<%= p.id %>"><%= esc(p.name) %></a></h3>
				<% if (has(p.desc)) { %><p class="product-desc"><%= esc(p.desc) %></p><% } %>
				<div class="product-foot">
					<span class="price"><%= money(p.price) %></span>
					<a class="btn btn-primary btn-sm" href="<%= esc(cartLink) %>"><%= icon("plus") %>Add to cart</a>
				</div>
			</div>
		</article>
	<% } %>
	</div>
<% } %>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
