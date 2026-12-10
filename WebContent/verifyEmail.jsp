<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%-- Verify email: the signed-in customer types in the 6-digit code emailed to them (email.jsp), which marks
     their address as verified. Verifying is optional. register.jsp sends the first code and comes here, and
     customer.jsp links here until the address is verified. "Send a new code" emails another one. --%>
<%@ include file="auth.jsp" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="email.jsp" %>
<%
	if (!authenticated) return;   // auth.jsp has already redirected to the login page

	request.setCharacterEncoding("UTF-8");
	String userName = (String) session.getAttribute("authenticatedUser");

	// Where "Continue" and "Skip for now" go: set by register.jsp to the page that asked for the login, if any
	String next = (String) session.getAttribute("verifyNext");
	if (next == null) next = "customer.jsp";

	// One-time message from register.jsp: {"success" or "error", text}
	String[] flash = (String[]) session.getAttribute("verifyMessage");
	session.removeAttribute("verifyMessage");
	String notice = flash != null && flash[0].equals("success") ? flash[1] : null;
	String error = flash != null && flash[0].equals("error") ? flash[1] : null;
	String codeError = null;   // problem with the code they typed, shown under the input

	int customerId = -1;
	String email = null;
	boolean verified = false, codeSent = false;

	try (Connection conn = openConnection()) {
		try (PreparedStatement ps = conn.prepareStatement(
				"SELECT customerId, email, emailVerified FROM customer WHERE userid = ?")) {
			ps.setString(1, userName);
			ResultSet rs = ps.executeQuery();
			if (rs.next()) {
				customerId = rs.getInt("customerId");
				email = rs.getString("email");
				verified = rs.getBoolean("emailVerified");
			}
		}

		String action = request.getParameter("action");
		if (customerId != -1 && !verified && "POST".equalsIgnoreCase(request.getMethod()) && action != null) {
			// Wrong codes typed for this customer in this session, so the 6 digits can't simply be guessed
			Integer tries = (Integer) session.getAttribute("verifyAttempts");
			int attempts = tries == null ? 0 : tries;

			if (action.equals("send")) {
				try {
					if (sendEmail(Template.EMAIL_VERIFICATION, customerId, siteUrl(request), conn)) {
						session.removeAttribute("verifyAttempts");
						notice = "We sent a new code to " + email + ".";
					} else {
						notice = "We sent you a code less than a minute ago. Check your inbox, or try again in a minute.";
					}
				} catch (EmailException e) {
					System.err.println("Verification email for " + userName + " not sent: " + e.getCause());
					error = e.getMessage();
				}
			} else if (action.equals("verify")) {
				String code = request.getParameter("code") == null ? "" : request.getParameter("code").replaceAll("\\s", "");
				if (!code.matches("\\d{6}")) {
					codeError = "Enter the 6-digit code from the email.";
				} else if (attempts >= MAX_CODE_ATTEMPTS) {
					codeError = "Too many wrong codes. Send yourself a new code and try again.";
				} else if (checkCode(Template.EMAIL_VERIFICATION, code, customerId, true, conn) != -1) {
					try (PreparedStatement ps = conn.prepareStatement(
							"UPDATE customer SET emailVerified = 1 WHERE customerId = ?")) {
						ps.setInt(1, customerId);
						ps.executeUpdate();
					}
					session.removeAttribute("verifyAttempts");
					session.removeAttribute("verifyNext");
					session.setAttribute("customerMessage", "Thanks! Your email address is verified.");
					response.sendRedirect(next);
					return;
				} else {
					attempts++;
					session.setAttribute("verifyAttempts", attempts);
					if (attempts >= MAX_CODE_ATTEMPTS) {
						deleteCodes(Template.EMAIL_VERIFICATION, customerId, conn);   // that code can't be used any more
						codeError = "That code isn't right, and that was the last try. Send yourself a new code.";
					} else {
						codeError = "That code isn't right, or it has expired. Check the email and try again.";
					}
				}
			}
		}

		if (customerId != -1 && !verified)
			codeSent = hasLiveCode(Template.EMAIL_VERIFICATION, customerId, conn);
	} catch (SQLException e) {
		error = "Database error: " + e.getMessage();
	}

	if (verified) session.removeAttribute("verifyNext");
	boolean noEmail = email == null || email.trim().isEmpty();
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Verify Your Email &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page auth-wrap">
	<div class="card auth-card">
<% if (customerId == -1 && error == null) { %>
		<span class="brand-mark brand-mark-lg"><%= icon("alert") %></span>
		<h1>Customer not found</h1>
		<p class="lede">We couldn't find a customer record for your login.</p>
		<a class="btn btn-primary btn-block" href="index.jsp" style="margin-top: 24px;">Back to home</a>
<% } else if (verified) { %>
		<span class="brand-mark brand-mark-lg"><%= icon("check") %></span>
		<h1>Your email is verified</h1>
		<p class="lede"><strong><%= esc(email) %></strong> is confirmed as your email address.</p>
		<a class="btn btn-primary btn-block" href="<%= esc(next) %>" style="margin-top: 24px;"><%= icon("arrow") %>Continue</a>
<% } else { %>
		<span class="brand-mark brand-mark-lg"><%= icon("message") %></span>
		<h1>Verify your email</h1>
	<% if (noEmail) { %>
		<p class="lede">Your account doesn't have an email address yet. Add one to your profile, then come back to verify it.</p>
		<a class="btn btn-primary btn-block" href="editCustomer.jsp" style="margin-top: 24px;"><%= icon("pencil") %>Edit profile</a>
	<% } else if (codeSent) { %>
		<p class="lede">We emailed a 6-digit code to <strong><%= esc(email) %></strong>. Enter it below.
			It works for <%= CODE_EXPIRY_MINUTES %> minutes.</p>
	<% } else { %>
		<p class="lede">Confirm that <strong><%= esc(email) %></strong> is yours: we'll email you a 6-digit code to enter here.</p>
	<% } %>

	<% if (notice != null) { %>
		<div class="alert alert-success" role="status">
			<%= icon("check") %>
			<div><%= esc(notice) %></div>
		</div>
	<% } %>
	<% if (error != null) { %>
		<div class="alert alert-error" role="alert">
			<%= icon("alert") %>
			<div><%= esc(error) %></div>
		</div>
	<% } %>

	<% if (!noEmail && (codeSent || codeError != null)) { %>
		<form method="post" action="verifyEmail.jsp" class="stack">
			<input type="hidden" name="action" value="verify">
			<div class="field<%= codeError != null ? " has-error" : "" %>">
				<label for="code">Verification code</label>
				<input type="text" id="code" name="code" class="code-input" inputmode="numeric" pattern="[0-9 ]*"
					maxlength="7" autocomplete="one-time-code" autofocus required
					<%= codeError != null ? "aria-invalid=\"true\" aria-describedby=\"code-error\"" : "" %>>
			<% if (codeError != null) { %>
				<div class="field-error" id="code-error"><%= esc(codeError) %></div>
			<% } %>
			</div>
			<button class="btn btn-primary btn-block" type="submit"><%= icon("check") %>Verify email</button>
		</form>
	<% } else if (!noEmail) { %>
		<form method="post" action="verifyEmail.jsp" style="margin-top: 24px;">
			<input type="hidden" name="action" value="send">
			<button class="btn btn-primary btn-block" type="submit"><%= icon("message") %>Email me a code</button>
		</form>
	<% } %>

		<div class="auth-actions">
	<% if (!noEmail && (codeSent || codeError != null)) { %>
			<form method="post" action="verifyEmail.jsp">
				<input type="hidden" name="action" value="send">
				<button class="link-button" type="submit">Send a new code</button>
			</form>
	<% } %>
			<a href="<%= esc(next) %>"><%= next.equals("customer.jsp") ? "Not now" : "Skip for now" %></a>
		</div>
<% } %>
	</div>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
