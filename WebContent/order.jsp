<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>
<%@ page import="java.sql.Timestamp" %>
<%@ page import="java.time.LocalDateTime" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ include file="auth.jsp" %>
<%
if (!authenticated) {
    // auth.jsp has already redirected to the login page; replace its message with a friendlier one
    // and return to checkout (rather than this page) after logging in
    session.setAttribute("loginMessage", "Please log in to check out. Your cart has been saved.");
    session.setAttribute("loginRedirect", "checkout.jsp");
    return;
}

// Orders are only placed by the checkout form's POST, never just by opening this URL
if (!"POST".equalsIgnoreCase(request.getMethod())) {
    response.sendRedirect("checkout.jsp");
    return;
}

// The order is for the logged-in customer (no customer id is taken from the request)
String userName = (String) session.getAttribute("authenticatedUser");
@SuppressWarnings({"unchecked"})
HashMap<String, ArrayList<Object>> productList = (HashMap<String, ArrayList<Object>>) session.getAttribute("productList");

String url = "jdbc:sqlserver://cosc304_sqlserver:1433;DatabaseName=orders;TrustServerCertificate=True";
String uid = "sa";
String pw = "304#sa#pw";

final class OrderProduct {
    // does not contain orderId as that is determined later
    private String productId;
    private String name;
    private int quantity;
    private double price;

    // cart entries from addcart.jsp: 0-id (String), 1-name (String), 2-price (String), 3-quantity (Integer)
    OrderProduct(ArrayList<Object> arr) {
        this.productId = arr.get(0).toString();
        this.name = arr.get(1).toString();
        this.price = Double.parseDouble(arr.get(2).toString());
        this.quantity = ((Integer) arr.get(3)).intValue();
    }

    String getProductId() {
        return productId;
    }

    String getName() {
        return name;
    }

    int getQuantity() {
        return quantity;
    }

    double getPrice() {
        return price;
    }

}

String custCheck = "SELECT customerId, firstName, lastName, address, city, state, postalCode, country "
        + "FROM customer WHERE userid = ?";

// Results shown in the page below
String error = null;                                        // set when the order could not be placed
int orderId = -1;
int customerId = -1;
String customerName = null;
String shipTo = null;                                       // shipping address on one line
double totalAmount = 0;
ArrayList<OrderProduct> orderProducts = new ArrayList<>();  // kept for the order summary

// Load driver class (otherwise this page only works if another page already loaded it)
try {
    Class.forName("com.microsoft.sqlserver.jdbc.SQLServerDriver");
} catch (ClassNotFoundException e) {
    // the connection below will fail and report the problem
}

// Make connection
try (
    Connection conn = DriverManager.getConnection(url, uid, pw);
) {
    // customer and product check: find the customer record for the logged-in user
    PreparedStatement check = conn.prepareStatement(custCheck);
    check.setString(1, userName);
    ResultSet customer = check.executeQuery();

    // a row back means the customer exists; keep the id, name and address for the order
    boolean isCustomer = customer.next();
    if (isCustomer) {
        customerId = customer.getInt("customerId");
        customerName = customer.getString("firstName") + " " + customer.getString("lastName");
        shipTo = String.join(", ", formatAddress(customer.getString("address"), customer.getString("city"),
                customer.getString("state"), customer.getString("postalCode"), customer.getString("country")));
    }

    if (!isCustomer || productList == null || productList.isEmpty()) {
        String customerMessage = "You must be a registered customer in order to checkout!";
        String productMessage = "You must select product(s) before checking out!";
        error = !isCustomer ? customerMessage : productMessage;
    } else {
        // Save order information to database (total starts at 0 and is updated once the products are saved)
        String sql = "INSERT INTO ordersummary (orderDate, totalAmount, customerId) VALUES (?, ?, ?)";
        PreparedStatement savingStmt = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);

        // Timestamp keeps the time of day (java.sql.Date drops it, giving midnight)
        savingStmt.setTimestamp(1, Timestamp.valueOf(LocalDateTime.now()));
        savingStmt.setDouble(2, 0);
        savingStmt.setInt(3, customerId);
        savingStmt.executeUpdate();

        // Retrieve the auto-generated order id
        ResultSet keys = savingStmt.getGeneratedKeys();
        keys.next();
        orderId = keys.getInt(1);

        // Insert each item into OrderProduct table using OrderId from previous INSERT (sent as a batch)
        PreparedStatement orderSaving = conn.prepareStatement("INSERT INTO orderproduct VALUES(?,?,?,?)");

        Iterator<Map.Entry<String, ArrayList<Object>>> iterator = productList.entrySet().iterator();
        while (iterator.hasNext())
        {
            // convert entry to java object
            Map.Entry<String, ArrayList<Object>> entry = iterator.next();
            OrderProduct op = new OrderProduct(entry.getValue());

            orderSaving.setInt(1, orderId);
            orderSaving.setString(2, op.getProductId());
            orderSaving.setInt(3, op.getQuantity());
            orderSaving.setDouble(4, op.getPrice());
            orderSaving.addBatch();

            totalAmount += op.getPrice() * op.getQuantity();
            orderProducts.add(op);
        }

        orderSaving.executeBatch();

        // Update total amount for order record
        PreparedStatement totalStmt = conn.prepareStatement("UPDATE ordersummary SET totalAmount = ? WHERE orderId = ?");
        totalStmt.setDouble(1, totalAmount);
        totalStmt.setInt(2, orderId);
        totalStmt.executeUpdate();

        // Clear cart (session variable and the customer's saved cart in incart) since the order was placed successfully
        session.removeAttribute("productList");
        try {
            clearSavedCart(conn, userName);
        } catch (SQLException e) {
            System.err.println("Could not empty the saved cart of " + userName + ": " + e);   // the order itself is placed
        }
    }
} catch (Exception e) {
    error = "Exception " + e;
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Order Processing &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page page-narrow">
<% if (error != null) { %>
	<section class="card">
		<div class="confirm-head" style="border-bottom: 0;">
			<div class="confirm-icon is-error"><%= icon("x") %></div>
			<h1>We couldn't place your order</h1>
			<p class="lede"><%= esc(error) %></p>
		</div>
		<div class="form-actions">
			<a class="btn btn-ghost" href="index.jsp">Return to main menu</a>
			<a class="btn btn-primary" href="checkout.jsp">Back to checkout</a>
		</div>
	</section>
<% } else { %>
	<section class="card card-flush">
		<div class="confirm-head">
			<div class="confirm-icon"><%= icon("check") %></div>
			<h1>Order completed</h1>
			<p class="lede">Thanks, <%= esc(customerName) %>! Your order will be shipped soon.</p>
			<div class="confirm-meta">
				<div class="meta"><span class="meta-label">Order reference</span><span class="meta-value">#<%= orderId %></span></div>
				<div class="meta"><span class="meta-label">Customer</span><span class="meta-value">#<%= customerId %> &middot; <%= esc(customerName) %></span></div>
				<div class="meta"><span class="meta-label">Order total</span><span class="meta-value"><%= money(totalAmount) %></span></div>
			</div>
			<% if (has(shipTo)) { %>
			<p class="lede" style="margin-top: 16px;">Shipping to <%= esc(shipTo) %></p>
			<% } %>
		</div>

		<div class="table-wrap">
			<table class="table">
				<thead>
					<tr>
						<th>Product</th>
						<th class="num">Quantity</th>
						<th class="num">Price</th>
						<th class="num">Subtotal</th>
					</tr>
				</thead>
				<tbody>
				<% for (OrderProduct op : orderProducts) { %>
					<tr>
						<td>
							<a href="product.jsp?id=<%= esc(op.getProductId()) %>"><%= esc(op.getName()) %></a>
							<span class="cell-sub">Product #<%= esc(op.getProductId()) %></span>
						</td>
						<td class="num"><%= op.getQuantity() %></td>
						<td class="num"><%= money(op.getPrice()) %></td>
						<td class="num"><%= money(op.getPrice() * op.getQuantity()) %></td>
					</tr>
				<% } %>
				</tbody>
				<tfoot>
					<tr><td colspan="3">Order total</td><td class="num"><%= money(totalAmount) %></td></tr>
				</tfoot>
			</table>
		</div>

		<div class="form-actions">
			<a class="btn btn-ghost" href="customer.jsp">View my account</a>
			<a class="btn btn-primary" href="listprod.jsp">Continue shopping</a>
		</div>
	</section>
<% } %>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
