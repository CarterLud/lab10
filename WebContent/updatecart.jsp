<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.ArrayList" %>
<%@ include file="util.jsp" %>
<%
// Change how many of a product are in the cart. The cart page calls this in the background with
// POST id=...&quantity=...; a quantity of 0 removes the product. Replies with JSON:
//   {"count": items in cart, "total": "$...", "quantity": the product's quantity now, "subtotal": "$..."}
// Any other request changes nothing and just reports the cart (count and total).

final int MAX_QUANTITY = 999;

@SuppressWarnings({"unchecked"})
HashMap<String, ArrayList<Object>> productList = (HashMap<String, ArrayList<Object>>) session.getAttribute("productList");
String id = request.getParameter("id");

if ("POST".equals(request.getMethod()) && id != null) {
	int quantity;
	try {
		quantity = Integer.parseInt(request.getParameter("quantity").trim());
	} catch (NumberFormatException | NullPointerException e) {
		response.sendError(HttpServletResponse.SC_BAD_REQUEST, "quantity must be a whole number");
		return;
	}

	// Products are stored as {id, name, price, quantity}, as addcart.jsp adds them
	if (productList != null && productList.containsKey(id)) {
		if (quantity <= 0)
			productList.remove(id);
		else
			productList.get(id).set(3, Integer.valueOf(Math.min(quantity, MAX_QUANTITY)));
		session.setAttribute("productList", productList);
	}
}

int lineQuantity = 0;
double lineSubtotal = 0;
for (CartLine line : cartLines(session)) {
	if (line.id.equals(id)) {
		lineQuantity = line.qty;
		lineSubtotal = line.subtotal();
	}
}

out.clearBuffer();
response.setContentType("application/json;charset=UTF-8");
out.print("{\"count\": " + cartCount(session) + ", \"total\": \"" + money(cartTotal(session)) + "\""
		+ ", \"quantity\": " + lineQuantity + ", \"subtotal\": \"" + money(lineSubtotal) + "\"}");
%>
