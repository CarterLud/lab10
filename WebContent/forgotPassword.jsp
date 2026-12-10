<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%-- Forgot password: the customer gives their username or email, and each matching account is emailed a link
     to resetPassword.jsp (email.jsp). The page says the same thing whether or not an account matched,
     so it can't be used to find out who has an account. --%>
<%@ include file="jdbc.jsp" %>
<%@ include file="email.jsp" %>
<%
	request.setCharacterEncoding("UTF-8");
	String account = "";      // the username or email they typed
	String error = null;      // problem to show (already safe to print once escaped)
	boolean done = false;     // the form was accepted: show the "check your email" message

	if ("POST".equalsIgnoreCase(request.getMethod())) {
		account = request.getParameter("account") == null ? "" : request.getParameter("account").trim();
		if (account.isEmpty()) {
			error = "Enter your username or email address.";
		} else {
			try (Connection conn = openConnection()) {
				// The account with this username, or else every account with this email address
				java.util.List<Integer> ids = new java.util.ArrayList<>();
				try (PreparedStatement ps = conn.prepareStatement("SELECT customerId FROM customer WHERE userid = ?")) {
					ps.setString(1, account);
					ResultSet rs = ps.executeQuery();
					while (rs.next()) ids.add(rs.getInt(1));
				}
				if (ids.isEmpty()) {
					try (PreparedStatement ps = conn.prepareStatement("SELECT TOP 5 customerId FROM customer WHERE email = ?")) {
						ps.setString(1, account);
						ResultSet rs = ps.executeQuery();
						while (rs.next()) ids.add(rs.getInt(1));
					}
				}

				// The page doesn't say when nothing matched, so note it here (without what was typed) for whoever runs the site
				if (ids.isEmpty())
					System.err.println("Password reset requested, but no account has that username or email address.");
				for (int id : ids)
					if (!sendEmail(Template.PASSWORD_RESET, id, siteUrl(request), conn))
						System.err.println("Password reset email for customer " + id + " not sent: one was sent less than "
								+ RESEND_WAIT_SECONDS + " seconds ago.");
				done = true;
			} catch (EmailException e) {
				System.err.println("Password reset email for \"" + account + "\" not sent: " + e.getCause());
				error = e.getMessage();
			} catch (SQLException e) {
				error = "Database error, no email was sent: " + e.getMessage();
			}
		}
	}
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Forgot Password &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page auth-wrap">
	<div class="card auth-card">
		<span class="brand-mark brand-mark-lg"><%= icon("lock") %></span>
<% if (done) { %>
		<h1>Check your email</h1>
		<div class="alert alert-success" role="status">
			<%= icon("check") %>
			<div>If an account matches <strong><%= esc(account) %></strong>, we've emailed it a link to reset the password.
				The link works for <%= CODE_EXPIRY_MINUTES %> minutes.</div>
		</div>
		<p class="auth-switch">No email? Check your spam folder, or <a href="forgotPassword.jsp">try again</a>.</p>
		<p class="auth-switch"><a href="login.jsp">Back to log in</a></p>
<% } else { %>
		<h1>Forgot your password?</h1>
		<p class="lede">Enter your username or the email address on your account, and we'll email you a link to choose a new password.</p>

	<% if (error != null) { %>
		<div class="alert alert-error" role="alert">
			<%= icon("alert") %>
			<div><%= esc(error) %></div>
		</div>
	<% } %>

		<form method="post" action="forgotPassword.jsp" class="stack">
			<div class="field">
				<label for="account">Username or email</label>
				<input type="text" id="account" name="account" value="<%= esc(account) %>" maxlength="50"
					autocomplete="username" autofocus required>
			</div>
			<button class="btn btn-primary btn-block" type="submit"><%= icon("arrow") %>Email me a reset link</button>
		</form>

		<p class="auth-switch">Remembered it? <a href="login.jsp">Log in</a></p>
<% } %>
	</div>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
