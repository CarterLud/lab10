<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.ArrayList" %>
<%@ include file="util.jsp" %>
<%@ include file="jdbc.jsp" %>
<%
// Change how many of a product are in the cart. The cart page calls this in the background with
// POST id=...&quantity=...; a quantity of 0 removes the product. Replies with JSON:
//   {"count": items in cart, "total": "$...", "quantity": the product's quantity now, "subtotal": "$..."}
// Any other request changes nothing and just reports the cart (count and total).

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
		String price = String.valueOf(productList.get(id).get(2));
		quantity = Math.min(quantity, MAX_CART_QUANTITY);
		if (quantity <= 0)
			productList.remove(id);
		else
			productList.get(id).set(3, Integer.valueOf(quantity));
		session.setAttribute("productList", productList);

		// A logged-in customer's cart is also saved in the database, so it is kept between sessions (util.jsp)
		String cartOwner = (String) session.getAttribute("authenticatedUser");
		if (cartOwner != null) {
			try (Connection conn = openConnection()) {
				setSavedCartQuantity(conn, cartOwner, id, quantity, price);
			} catch (SQLException e) {
				System.err.println("Could not save the cart of " + cartOwner + ": " + e);   // it still works for this session
			}
		}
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
