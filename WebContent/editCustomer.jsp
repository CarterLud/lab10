<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.HashMap, java.util.Map" %>
<%@ include file="auth.jsp"%>
<%@ include file="jdbc.jsp" %>
<%!
	// One editable column of the customer table
	static class Field {
		final String section, col, label, autocomplete, type;
		final int max;              // from the customer table DDL
		final boolean required;
		final boolean wide;         // spans both columns of the form

		Field(String section, String col, String label, int max, boolean required, boolean wide, String autocomplete) {
			this.section = section;
			this.col = col;
			this.label = label;
			this.max = max;
			this.required = required;
			this.wide = wide;
			this.autocomplete = autocomplete;
			this.type = col.equals("email") ? "email" : col.equals("phonenum") ? "tel" : "text";
		}
	}

	// userid is not editable because it is the login name stored in the session.
	// The column names here are fixed constants, so it is safe to build the UPDATE statement from them;
	// every value is still sent through PreparedStatement parameters.
	static final Field[] EDIT_FIELDS = {
		//        section     column        label               max  required wide   autocomplete
		new Field("personal", "firstName",  "First name",       40,  true,    false, "given-name"),
		new Field("personal", "lastName",   "Last name",        40,  true,    false, "family-name"),
		new Field("contact",  "email",      "Email",            50,  true,    false, "email"),
		new Field("contact",  "phonenum",   "Phone",            20,  false,   false, "tel"),
		new Field("address",  "address",    "Street address",   50,  false,   true,  "street-address"),
		new Field("address",  "city",       "City",             40,  false,   false, "address-level2"),
		new Field("address",  "state",      "State / Province", 20,  false,   false, "address-level1"),
		new Field("address",  "postalCode", "Postal code",      20,  false,   false, "postal-code"),
		new Field("address",  "country",    "Country",          40,  false,   false, "country-name"),
	};

	// {key, heading, description} for each group of fields, in display order
	static final String[][] SECTIONS = {
		{"personal", "Personal details", "How we address you on orders and receipts."},
		{"contact",  "Contact",          "We'll use these to reach you about your orders."},
		{"address",  "Shipping address", "Where your groceries get delivered."},
	};

	static final int PASSWORD_MIN = 6;
	static final int PASSWORD_MAX = 30;   // customer.password is VARCHAR(30)

	static String param(HttpServletRequest request, String name) {
		String v = request.getParameter(name);
		return v == null ? "" : v;
	}
%>
<%
	if (!authenticated) return;   // auth.jsp has already redirected to the login page

	request.setCharacterEncoding("UTF-8");   // so names with accents are read correctly
	String userName = (String) session.getAttribute("authenticatedUser");

	Map<String, String> values = new HashMap<>();   // what to show in the form
	Map<String, String> errors = new HashMap<>();   // field name -> error message
	String formError = null;                        // problem not tied to one field
	boolean found = true;

	if ("POST".equalsIgnoreCase(request.getMethod())) {
		// 1. Read and validate the submitted values
		for (Field f : EDIT_FIELDS) {
			String v = param(request, f.col).trim();
			values.put(f.col, v);

			if (v.isEmpty()) {
				if (f.required) errors.put(f.col, f.label + " is required.");
			} else if (v.length() > f.max) {
				errors.put(f.col, f.label + " must be at most " + f.max + " characters.");
			}
		}

		String email = values.get("email");
		if (!errors.containsKey("email") && !email.matches("[^@\\s]+@[^@\\s]+\\.[^@\\s]+"))
			errors.put("email", "Enter a valid email address, like name@example.com.");

		String phone = values.get("phonenum");
		if (!errors.containsKey("phonenum") && !phone.isEmpty() && !phone.matches("[0-9+()\\-. ]+"))
			errors.put("phonenum", "Phone may only contain digits, spaces and + ( ) - .");

		// Optional password change (passwords are not trimmed and never echoed back into the form)
		String currentPassword = param(request, "currentPassword");
		String newPassword = param(request, "newPassword");
		String confirmPassword = param(request, "confirmPassword");
		boolean changePassword = !newPassword.isEmpty() || !confirmPassword.isEmpty();

		if (changePassword) {
			if (currentPassword.isEmpty())
				errors.put("currentPassword", "Enter your current password to change it.");
			if (newPassword.length() < PASSWORD_MIN || newPassword.length() > PASSWORD_MAX)
				errors.put("newPassword", "New password must be " + PASSWORD_MIN + " to " + PASSWORD_MAX + " characters.");
			else if (!newPassword.equals(confirmPassword))
				errors.put("confirmPassword", "Passwords do not match.");
		}

		// 2. Save the changes if everything is valid
		if (errors.isEmpty()) {
			try (Connection conn = DriverManager.getConnection(url, uid, pw)) {
				boolean passwordOk = true;
				if (changePassword) {
					PreparedStatement check = conn.prepareStatement(
							"SELECT 1 FROM customer WHERE userid = ? AND password = ?");
					check.setString(1, userName);
					check.setString(2, currentPassword);
					passwordOk = check.executeQuery().next();
					if (!passwordOk)
						errors.put("currentPassword", "Current password is incorrect.");
				}

				if (passwordOk) {
					StringBuilder sql = new StringBuilder("UPDATE customer SET ");
					for (int i = 0; i < EDIT_FIELDS.length; i++)
						sql.append(i == 0 ? "" : ", ").append(EDIT_FIELDS[i].col).append(" = ?");
					if (changePassword)
						sql.append(", password = ?");
					sql.append(" WHERE userid = ?");

					PreparedStatement update = conn.prepareStatement(sql.toString());
					int p = 1;
					for (Field f : EDIT_FIELDS) {
						String v = values.get(f.col);
						if (v.isEmpty())
							update.setNull(p++, Types.VARCHAR);   // store blank optional fields as NULL
						else
							update.setString(p++, v);
					}
					if (changePassword)
						update.setString(p++, newPassword);
					update.setString(p, userName);

					if (update.executeUpdate() > 0) {
						// Post/Redirect/Get: refreshing the profile page won't resubmit the form
						session.setAttribute("customerMessage", changePassword
								? "Your profile and password were updated."
								: "Your profile was updated.");
						response.sendRedirect("customer.jsp");
						return;
					}
					formError = "Your customer record could not be found, so nothing was saved.";
				}
			} catch (SQLException e) {
				formError = "Database error, changes were not saved: " + e.getMessage();
			}
		}
	} else {
		// First visit: fill the form with the customer's current information
		try (Connection conn = DriverManager.getConnection(url, uid, pw)) {
			PreparedStatement ps = conn.prepareStatement(
					"SELECT firstName, lastName, email, phonenum, address, city, state, postalCode, country "
					+ "FROM customer WHERE userid = ?");
			ps.setString(1, userName);
			ResultSet rs = ps.executeQuery();
			if (rs.next()) {
				for (Field f : EDIT_FIELDS) {
					String v = rs.getString(f.col);
					values.put(f.col, v == null ? "" : v);
				}
			} else {
				found = false;
			}
		} catch (SQLException e) {
			formError = "Database error: " + e.getMessage();
			found = false;
		}
	}

	// {name, label, autocomplete, hint} for the password fields
	String[][] pwFields = {
		{"currentPassword", "Current password",     "current-password", null},
		{"newPassword",     "New password",         "new-password",     PASSWORD_MIN + " to " + PASSWORD_MAX + " characters"},
		{"confirmPassword", "Confirm new password", "new-password",     null},
	};
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Edit Profile &middot; Group 42 Grocery</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page page-narrow">
	<div class="page-head">
		<div class="crumbs"><a href="customer.jsp">My account</a> &rsaquo; Edit profile</div>
		<h1>Edit profile</h1>
		<p class="lede">Keep your contact and shipping details up to date.</p>
	</div>

<% if (formError != null) { %>
	<div class="alert alert-error" role="alert">
		<%= icon("alert") %>
		<div><strong>Something went wrong.</strong><%= esc(formError) %></div>
	</div>
<% } %>

<% if (!found) { %>
	<div class="card empty">
		<div class="empty-icon"><%= icon("alert") %></div>
		<h3>Customer not found</h3>
		<p>We couldn't find a customer record for your login.</p>
		<a class="btn btn-primary" href="index.jsp">Back to home</a>
	</div>
<% } else { %>
	<% if (!errors.isEmpty()) { %>
	<div class="alert alert-error" role="alert">
		<%= icon("alert") %>
		<div><strong>Please fix the highlighted fields.</strong>Nothing has been saved yet.</div>
	</div>
	<% } %>

	<form class="card" method="post" action="editCustomer.jsp">
<%	for (String[] s : SECTIONS) { %>
		<section class="form-section">
			<div class="form-section-intro">
				<h2><%= s[1] %></h2>
				<p><%= s[2] %></p>
			</div>
			<div class="fields">
<%		if (s[0].equals("personal")) { %>
				<div class="field wide">
					<label for="userid">User id</label>
					<input type="text" id="userid" value="<%= esc(userName) %>" disabled>
					<div class="field-hint">Your login name can't be changed.</div>
				</div>
<%		}
		for (Field f : EDIT_FIELDS) {
			if (!f.section.equals(s[0])) continue;
			String err = errors.get(f.col); %>
				<div class="field<%= f.wide ? " wide" : "" %><%= err != null ? " has-error" : "" %>">
					<label for="<%= f.col %>"><%= f.label %><% if (f.required) { %> <span class="req" aria-hidden="true">*</span><% } %></label>
					<input type="<%= f.type %>" id="<%= f.col %>" name="<%= f.col %>"
						value="<%= esc(values.get(f.col)) %>" maxlength="<%= f.max %>" autocomplete="<%= f.autocomplete %>"
						<%= f.required ? "required" : "" %> <%= err != null ? "aria-invalid=\"true\" aria-describedby=\"" + f.col + "-error\"" : "" %>>
					<% if (err != null) { %><div class="field-error" id="<%= f.col %>-error"><%= esc(err) %></div><% } %>
				</div>
<%		} %>
			</div>
		</section>
<%	} %>

		<section class="form-section">
			<div class="form-section-intro">
				<h2>Password</h2>
				<p>Leave these blank to keep your current password.</p>
			</div>
			<div class="fields">
<%	for (String[] f : pwFields) {
		String err = errors.get(f[0]);
		boolean wide = f[0].equals("currentPassword"); %>
				<div class="field<%= wide ? " wide" : "" %><%= err != null ? " has-error" : "" %>">
					<label for="<%= f[0] %>"><%= f[1] %></label>
					<input type="password" id="<%= f[0] %>" name="<%= f[0] %>" maxlength="<%= PASSWORD_MAX %>" autocomplete="<%= f[2] %>"
						<%= err != null ? "aria-invalid=\"true\" aria-describedby=\"" + f[0] + "-error\"" : "" %>>
					<% if (err != null) { %><div class="field-error" id="<%= f[0] %>-error"><%= esc(err) %></div>
					<% } else if (f[3] != null) { %><div class="field-hint"><%= f[3] %></div><% } %>
				</div>
<%	} %>
			</div>
		</section>

		<div class="form-actions">
			<a class="btn btn-ghost" href="customer.jsp">Cancel</a>
			<button type="submit" class="btn btn-primary">Save changes</button>
		</div>
	</form>
<% } %>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
