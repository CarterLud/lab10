<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.ArrayList" %>
<%@ include file="util.jsp" %>
<%@ include file="jdbc.jsp" %>
<%
// Add one of a product to the cart: addcart.jsp?id=<productId>. The product's name and price are read
// from the product table, never taken from the request, so a changed link can't set its own price.

// Get the current list of products
@SuppressWarnings({"unchecked"})
HashMap<String, ArrayList<Object>> productList = (HashMap<String, ArrayList<Object>>) session.getAttribute("productList");

if (productList == null)
{	// No products currently in list.  Create a list.
	productList = new HashMap<String, ArrayList<Object>>();
}

int productId;
try {
	productId = Integer.parseInt(request.getParameter("id").trim());
} catch (NumberFormatException | NullPointerException e) {
	response.sendError(HttpServletResponse.SC_BAD_REQUEST, "id must be a product id");
	return;
}
String id = String.valueOf(productId);
String cartOwner = (String) session.getAttribute("authenticatedUser");

try (Connection conn = openConnection()) {
	// Get product information from the database
	PreparedStatement ps = conn.prepareStatement("SELECT productName, productPrice FROM product WHERE productId = ?");
	ps.setInt(1, productId);
	ResultSet rs = ps.executeQuery();
	if (!rs.next() || rs.getBigDecimal("productPrice") == null) {
		response.sendError(HttpServletResponse.SC_NOT_FOUND, "No product " + id + " for sale");
		return;
	}
	String name = rs.getString("productName");
	String price = rs.getBigDecimal("productPrice").toPlainString();

	// Store product information in an ArrayList
	ArrayList<Object> product = new ArrayList<Object>();
	product.add(id);
	product.add(name);
	product.add(price);
	product.add(Integer.valueOf(1));

	// Update quantity if add same item to order again
	if (productList.containsKey(id))
	{	product = (ArrayList<Object>) productList.get(id);
		int curAmount = ((Integer) product.get(3)).intValue();
		product.set(3, Integer.valueOf(curAmount+1));
	}
	else
		productList.put(id,product);

	session.setAttribute("productList", productList);

	// A logged-in customer's cart is also saved in the database, so it is kept between sessions (util.jsp)
	if (cartOwner != null) {
		try {
			addToSavedCart(conn, cartOwner, id, 1, price);
		} catch (SQLException e) {
			System.err.println("Could not save the cart of " + cartOwner + ": " + e);   // it still works for this session
		}
	}
} catch (SQLException e) {
	System.err.println("Could not add product " + id + " to the cart: " + e);
	response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Could not add the product to your cart");
	return;
}

// The shop page adds to the cart in the background and asks for JSON: reply with the cart's
// new size and total instead of showing the cart page
String accept = request.getHeader("Accept");
if (accept != null && accept.contains("application/json")) {
	out.clearBuffer();
	response.setContentType("application/json;charset=UTF-8");
	out.print("{\"count\": " + cartCount(session) + ", \"total\": \"" + money(cartTotal(session)) + "\"}");
	return;
}
%>
<jsp:forward page="showcart.jsp" />