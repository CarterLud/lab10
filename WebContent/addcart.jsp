<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.ArrayList" %>
<%@ include file="util.jsp" %>
<%
// Get the current list of products
@SuppressWarnings({"unchecked"})
HashMap<String, ArrayList<Object>> productList = (HashMap<String, ArrayList<Object>>) session.getAttribute("productList");

if (productList == null)
{	// No products currently in list.  Create a list.
	productList = new HashMap<String, ArrayList<Object>>();
}

// Add new product selected
// Get product information
String id = request.getParameter("id");
String name = request.getParameter("name");
String price = request.getParameter("price");
Integer quantity = new Integer(1);

// Store product information in an ArrayList
ArrayList<Object> product = new ArrayList<Object>();
product.add(id);
product.add(name);
product.add(price);
product.add(quantity);

// Update quantity if add same item to order again
if (productList.containsKey(id))
{	product = (ArrayList<Object>) productList.get(id);
	int curAmount = ((Integer) product.get(3)).intValue();
	product.set(3, new Integer(curAmount+1));
}
else
	productList.put(id,product);

session.setAttribute("productList", productList);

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