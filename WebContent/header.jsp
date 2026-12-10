<%-- Site navigation bar. Every page includes this at the top of <body>.
     It also includes util.jsp, so pages get esc(), money(), icon(), cartLines() and the other helpers. --%>
<%@ include file="util.jsp" %>
<%
	String navUser = (String) session.getAttribute("authenticatedUser");
	int navCartCount = cartCount(session);

	// Highlight the nav link for the section this page belongs to
	String navPath = request.getServletPath();
	String navSection = "";
	if (navPath.equals("/listprod.jsp") || navPath.equals("/product.jsp"))
		navSection = "shop";
	else if (navPath.equals("/showcart.jsp") || navPath.equals("/checkout.jsp") || navPath.equals("/order.jsp"))
		navSection = "cart";
	else if (navPath.equals("/listorder.jsp"))
		navSection = "orders";
	else if (navPath.equals("/customer.jsp") || navPath.equals("/editCustomer.jsp") || navPath.equals("/verifyEmail.jsp"))
		navSection = "account";
	else if (navPath.equals("/admin.jsp") || navPath.equals("/ship.jsp") || navPath.equals("/loaddata.jsp")
			|| navPath.equals("/reports.jsp") || navPath.equals("/adminProducts.jsp") || navPath.equals("/editProduct.jsp")
			|| navPath.equals("/inventory.jsp") || navPath.equals("/adminOnly.jsp"))
		navSection = "admin";
%>
<header class="topbar">
	<div class="topbar-inner">
		<a class="brand" href="index.jsp">
			<span class="brand-mark"><%= icon("cpu") %></span>
			Group 42 PC Parts
		</a>
		<nav class="nav-links" aria-label="Main">
			<a href="listprod.jsp"<%= navSection.equals("shop") ? " class=\"active\" aria-current=\"page\"" : "" %>>Shop</a>
			<a href="showcart.jsp"<%= navSection.equals("cart") ? " class=\"active\" aria-current=\"page\"" : "" %>>Cart<% if (navCartCount > 0) { %><span class="nav-count"><%= navCartCount %></span><% } %></a>
			<a href="listorder.jsp"<%= navSection.equals("orders") ? " class=\"active\" aria-current=\"page\"" : "" %>>Orders</a>
			<a href="customer.jsp"<%= navSection.equals("account") ? " class=\"active\" aria-current=\"page\"" : "" %>>My Account</a>
			<a href="admin.jsp"<%= navSection.equals("admin") ? " class=\"active\" aria-current=\"page\"" : "" %>>Admin</a>
		</nav>
		<div class="nav-user">
<%	if (navUser != null) { %>
			<span class="signed-in">Signed in as <strong><%= esc(navUser) %></strong></span>
			<a class="btn btn-ghost btn-sm" href="logout.jsp">Log out</a>
<%	} else { %>
			<a class="btn btn-ghost btn-sm" href="register.jsp">Sign up</a>
			<a class="btn btn-primary btn-sm" href="login.jsp">Log in</a>
<%	} %>
		</div>
	</div>
</header>
<script>
	// Pages that change the cart without reloading call this to update the count next to Cart above
	function setNavCartCount(count) {
		var link = document.querySelector('.nav-links a[href="showcart.jsp"]');
		if (!link) return;
		var badge = link.querySelector('.nav-count');
		if (count > 0 && !badge) {
			badge = document.createElement('span');
			badge.className = 'nav-count';
			link.appendChild(badge);
		}
		if (badge && count > 0) badge.textContent = count;
		else if (badge) badge.remove();
	}
</script>
