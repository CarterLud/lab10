<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%-- Reset password: opened from the link in a password reset email (forgotPassword.jsp), resetPassword.jsp?code=...
     A working code shows a form for the new password. Saving it uses up the code, and sends the customer
     to log in with the new password. --%>
<%@ include file="jdbc.jsp" %>
<%@ include file="email.jsp" %>
<%@ include file="profileFields.jsp" %>
<%!
	static final Field[] PASSWORD_FIELDS = {
		new Field("account", "newPassword",     "New password",         PASSWORD_MAX, true, true, "new-password").password()
				.hint(PASSWORD_MIN + " to " + PASSWORD_MAX + " characters"),
		new Field("account", "confirmPassword", "Confirm new password", PASSWORD_MAX, true, true, "new-password").password(),
	};
%>
<%
	request.setCharacterEncoding("UTF-8");
	String code = param(request, "code").trim();
	java.util.Map<String, String> errors = new java.util.HashMap<>();
	String formError = null;
	String forUser = null;     // the username whose password the code resets; null if the code doesn't work

	try (Connection conn = openConnection()) {
		if ("POST".equalsIgnoreCase(request.getMethod())) {
			checkNewPassword(request, errors);   // profileFields.jsp
			if (errors.isEmpty()) {
				conn.setAutoCommit(false);
				try {
					// Use up the code and change the password together: the link works only once
					int customerId = checkCode(Template.PASSWORD_RESET, code, -1, true, conn);
					if (customerId != -1) {
						// Opening the emailed link also proves the email address is theirs
						try (PreparedStatement ps = conn.prepareStatement(
								"UPDATE customer SET password = ?, emailVerified = 1 WHERE customerId = ?")) {
							ps.setString(1, param(request, "newPassword"));
							ps.setInt(2, customerId);
							ps.executeUpdate();
						}
						deleteCodes(Template.PASSWORD_RESET, customerId, conn);   // any other reset links stop working
						conn.commit();

						session.removeAttribute("loginMessage");
						session.setAttribute("loginNotice", "Your password has been changed. Log in with your new password.");
						response.sendRedirect("login.jsp");
						return;
					}
					conn.rollback();   // the code stopped working while they typed: fall through to "expired"
				} catch (SQLException e) {
					conn.rollback();
					throw e;
				} finally {
					conn.setAutoCommit(true);
				}
			}
		}

		// Whose password this link resets (shown on the form), or null if it doesn't work
		int customerId = checkCode(Template.PASSWORD_RESET, code, -1, false, conn);
		if (customerId != -1) {
			try (PreparedStatement ps = conn.prepareStatement("SELECT userid FROM customer WHERE customerId = ?")) {
				ps.setInt(1, customerId);
				ResultSet rs = ps.executeQuery();
				if (rs.next()) forUser = rs.getString(1);
			}
		}
	} catch (SQLException e) {
		formError = "Database error, your password was not changed: " + e.getMessage();
	}
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Reset Password &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page auth-wrap">
	<div class="card auth-card">
<% if (formError != null) { %>
		<span class="brand-mark brand-mark-lg"><%= icon("lock") %></span>
		<h1>Reset your password</h1>
		<div class="alert alert-error" role="alert">
			<%= icon("alert") %>
			<div><%= esc(formError) %></div>
		</div>
<% } else if (forUser == null) { %>
		<span class="brand-mark brand-mark-lg"><%= icon("lock") %></span>
		<h1>This link doesn't work</h1>
		<p class="lede">Password reset links work once, for <%= CODE_EXPIRY_MINUTES %> minutes after they're sent.
			This one has expired, was already used, or was copied incompletely.</p>
		<a class="btn btn-primary btn-block" href="forgotPassword.jsp" style="margin-top: 24px;"><%= icon("arrow") %>Send me a new link</a>
		<p class="auth-switch"><a href="login.jsp">Back to log in</a></p>
<% } else { %>
		<span class="brand-mark brand-mark-lg"><%= icon("lock") %></span>
		<h1>Choose a new password</h1>
		<p class="lede">For the account <strong><%= esc(forUser) %></strong>.</p>

	<% if (!errors.isEmpty()) { %>
		<div class="alert alert-error" role="alert">
			<%= icon("alert") %>
			<div>Please fix the highlighted fields. Your password hasn't been changed yet.</div>
		</div>
	<% } %>

		<form method="post" action="resetPassword.jsp" class="stack">
			<input type="hidden" name="code" value="<%= esc(code) %>">
			<%-- for password managers: which account the new password belongs to --%>
			<input type="text" name="username" value="<%= esc(forUser) %>" autocomplete="username" hidden>
	<% for (Field f : PASSWORD_FIELDS) { %>
			<%= fieldHtml(f, "", errors.get(f.name)) %>
	<% } %>
			<button class="btn btn-primary btn-block" type="submit"><%= icon("check") %>Save new password</button>
		</form>
		<%@ include file="passwordMatch.jsp" %>
<% } %>
	</div>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
