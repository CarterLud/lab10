<%-- Tabs between the admin pages. Admin pages include this at the top of <main>, after header.jsp. --%>
<%
	String adminTab = request.getServletPath();
	String[][] adminTabs = {
		// page                 label        icon         also highlighted on
		{"admin.jsp",         "Overview",  "dashboard", ""},
		{"reports.jsp",       "Reports",   "chart",     ""},
		{"adminProducts.jsp", "Products",  "package",   "/editProduct.jsp"},
		{"inventory.jsp",     "Inventory", "warehouse", ""},
	};
%>
<nav class="admin-tabs" aria-label="Administration">
<%	for (String[] t : adminTabs) {
		boolean current = adminTab.equals("/" + t[0]) || adminTab.equals(t[3]); %>
	<a href="<%= t[0] %>"<%= current ? " class=\"active\" aria-current=\"page\"" : "" %>><%= icon(t[2]) %><%= t[1] %></a>
<%	} %>
</nav>
