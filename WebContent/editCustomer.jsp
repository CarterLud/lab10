<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.HashMap, java.util.Map" %>
<%@ include file="auth.jsp"%>
<%@ include file="jdbc.jsp" %>
<%@ include file="profileFields.jsp" %>
<%!
	// Changing the password is optional: leave all three blank to keep the current one
	static final Field[] PASSWORD_FIELDS = {
		new Field("password", "currentPassword", "Current password",     PASSWORD_MAX, false, true,  "current-password").password(),
		new Field("password", "newPassword",     "New password",         PASSWORD_MAX, false, false, "new-password").password()
				.hint(PASSWORD_MIN + " to " + PASSWORD_MAX + " characters"),
		new Field("password", "confirmPassword", "Confirm new password", PASSWORD_MAX, false, false, "new-password").password(),
	};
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
		// 1. Read and validate the submitted values (profileFields.jsp)
		readProfileFields(request, values, errors);

		// Optional password change
		String currentPassword = param(request, "currentPassword");
		String newPassword = param(request, "newPassword");
		boolean changePassword = !newPassword.isEmpty() || !param(request, "confirmPassword").isEmpty();

		if (changePassword) {
			if (currentPassword.isEmpty())
				errors.put("currentPassword", "Enter your current password to change it.");
			checkNewPassword(request, errors);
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
					for (int i = 0; i < PROFILE_FIELDS.length; i++)
						sql.append(i == 0 ? "" : ", ").append(PROFILE_FIELDS[i].name).append(" = ?");
					if (changePassword)
						sql.append(", password = ?");
					// A new email address needs verifying again (verifyEmail.jsp). The right side reads the old email.
					sql.append(", emailVerified = CASE WHEN email = ? THEN emailVerified ELSE 0 END");
					sql.append(" WHERE userid = ?");

					PreparedStatement update = conn.prepareStatement(sql.toString());
					int p = setProfileParams(update, 1, values);   // blank optional fields are stored as NULL
					if (changePassword)
						update.setString(p++, newPassword);
					update.setString(p++, values.get("email"));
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
				for (Field f : PROFILE_FIELDS) {
					String v = rs.getString(f.name);
					values.put(f.name, v == null ? "" : v);
				}
			} else {
				found = false;
			}
		} catch (SQLException e) {
			formError = "Database error: " + e.getMessage();
			found = false;
		}
	}
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Edit Profile &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page page-narrow">
	<div class="page-head">
		<div class="crumbs"><a href="customer.jsp">My account</a> &rsaquo; Edit profile</div>
		<h1>Edit profile</h1>
		<p class="lede">Keep your contact and shipping details up to date. Fields marked <span class="req">*</span> are required.</p>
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
<%	for (String[] s : PROFILE_SECTIONS) { %>
		<section class="form-section">
			<div class="form-section-intro">
				<h2><%= s[1] %></h2>
				<p><%= s[2] %></p>
			</div>
			<div class="fields">
<%		if (s[0].equals("personal")) { %>
				<div class="field wide">
					<label for="userid">Username</label>
					<input type="text" id="userid" value="<%= esc(userName) %>" disabled>
					<div class="field-hint">Your username can't be changed.</div>
				</div>
<%		}
		for (Field f : PROFILE_FIELDS) {
			if (f.section.equals(s[0])) { %>
				<%= fieldHtml(f, values.get(f.name), errors.get(f.name)) %>
<%			}
		} %>
			</div>
		</section>
<%	} %>

		<section class="form-section">
			<div class="form-section-intro">
				<h2>Password</h2>
				<p>Leave these blank to keep your current password.</p>
			</div>
			<div class="fields">
<%	for (Field f : PASSWORD_FIELDS) { %>
				<%= fieldHtml(f, null, errors.get(f.name)) %>
<%	} %>
			</div>
		</section>

		<div class="form-actions">
			<a class="btn btn-ghost" href="customer.jsp">Cancel</a>
			<button type="submit" class="btn btn-primary">Save changes</button>
		</div>
	</form>
	<%@ include file="passwordMatch.jsp" %>
<% } %>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
