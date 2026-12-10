<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.HashMap, java.util.Map" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="profileFields.jsp" %>
<%@ include file="email.jsp" %>
<%!
	static final int USERID_MIN = 3;
	static final int USERID_MAX = 20;   // customer.userid is VARCHAR(20)

	// Login details, shown above the profile sections. The password inputs have the names checkNewPassword() reads.
	static final Field[] ACCOUNT_FIELDS = {
		new Field("account", "userid",          "Username",         USERID_MAX,   true, true,  "username")
				.hint(USERID_MIN + " to " + USERID_MAX + " letters, numbers, dots, dashes or underscores. You'll use it to log in."),
		new Field("account", "newPassword",     "Password",         PASSWORD_MAX, true, false, "new-password").password()
				.hint(PASSWORD_MIN + " to " + PASSWORD_MAX + " characters"),
		new Field("account", "confirmPassword", "Confirm password", PASSWORD_MAX, true, false, "new-password").password(),
	};
%>
<%
	request.setCharacterEncoding("UTF-8");   // so names with accents are read correctly
	String signedInAs = (String) session.getAttribute("authenticatedUser");

	Map<String, String> values = new HashMap<>();   // what to show in the form
	Map<String, String> errors = new HashMap<>();   // field name -> error message
	String formError = null;                        // problem not tied to one field

	if (signedInAs == null && "POST".equalsIgnoreCase(request.getMethod())) {
		// 1. Read and validate the submitted values
		String userid = param(request, "userid").trim();
		values.put("userid", userid);
		if (userid.isEmpty())
			errors.put("userid", "Username is required.");
		else if (!userid.matches("[A-Za-z0-9._-]{" + USERID_MIN + "," + USERID_MAX + "}"))
			errors.put("userid", "Username must be " + USERID_MIN + " to " + USERID_MAX
					+ " letters, numbers, dots, dashes or underscores.");

		checkNewPassword(request, errors);           // profileFields.jsp
		readProfileFields(request, values, errors);

		// 2. Create the customer if everything is valid
		if (errors.isEmpty()) {
			// Inserts the row only if no customer has this username yet. UPDLOCK, HOLDLOCK keeps that check locked
			// until the insert is done, so two people signing up with the same id at once can't both get it.
			StringBuilder columns = new StringBuilder(), marks = new StringBuilder();
			for (Field f : PROFILE_FIELDS) {
				columns.append(f.name).append(", ");
				marks.append("?, ");
			}
			String sql = "INSERT INTO customer (" + columns + "userid, password) "
					+ "SELECT " + marks + "?, ? "
					+ "WHERE NOT EXISTS (SELECT 1 FROM customer WITH (UPDLOCK, HOLDLOCK) WHERE userid = ?)";

			try (Connection conn = openConnection(); PreparedStatement insert = conn.prepareStatement(sql)) {
				int p = setProfileParams(insert, 1, values);   // blank optional fields are stored as NULL
				insert.setString(p++, userid);
				insert.setString(p++, param(request, "newPassword"));
				insert.setString(p, userid);

				if (insert.executeUpdate() == 0) {
					errors.put("userid", "That username is already taken. Please choose another.");
				} else {
					// 3. Log the new customer in, as validateLogin.jsp does, and save anything already in their cart
					session.removeAttribute("loginMessage");
					session.setAttribute("authenticatedUser", userid);
					try {
						restoreSavedCart(conn, session, userid);   // util.jsp
					} catch (SQLException e) {
						System.err.println("Could not save the cart of new customer " + userid + ": " + e);   // keep the session's cart
					}

					// 4. Email them a code to verify their address and show verifyEmail.jsp. Verifying is optional:
					//    that page continues (or skips) to the page that asked for a login (set by auth.jsp), or to the new account.
					String returnTo = (String) session.getAttribute("loginRedirect");
					session.removeAttribute("loginRedirect");
					session.setAttribute("verifyNext", returnTo != null ? returnTo : "customer.jsp");

					String welcome = "Welcome to Group 42 PC Parts, " + values.get("firstName") + "! Your account is ready.";
					try (PreparedStatement idQuery = conn.prepareStatement("SELECT customerId FROM customer WHERE userid = ?")) {
						idQuery.setString(1, userid);
						ResultSet idRs = idQuery.executeQuery();
						idRs.next();
						sendEmail(Template.EMAIL_VERIFICATION, idRs.getInt(1), siteUrl(request), conn);   // email.jsp
						session.setAttribute("verifyMessage", new String[] {"success", welcome});
					} catch (EmailException | SQLException e) {
						System.err.println("Verification email for new customer " + userid + " not sent: "
								+ (e instanceof EmailException ? e.getCause() : e));
						session.setAttribute("verifyMessage", new String[] {"error", welcome + " We couldn't email your verification code: "
								+ (e instanceof EmailException ? e.getMessage() : "a database error stopped it.") + " You can send it again below."});
					}
					response.sendRedirect("verifyEmail.jsp");
					return;
				}
			} catch (SQLException e) {
				formError = "Database error, your account was not created: " + e.getMessage();
			}
		}
	}
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Create Account &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page page-narrow">
<% if (signedInAs != null) { %>
	<div class="card empty">
		<div class="empty-icon"><%= icon("user") %></div>
		<h3>You're already signed in</h3>
		<p>You're signed in as <strong><%= esc(signedInAs) %></strong>. Log out first to create a different account.</p>
		<a class="btn btn-primary" href="customer.jsp">Go to my account</a>
		<a class="btn btn-ghost" href="logout.jsp">Log out</a>
	</div>
<% } else { %>
	<div class="page-head">
		<h1>Create your account</h1>
		<p class="lede">Already have one? <a href="login.jsp">Log in</a> instead. Fields marked <span class="req">*</span> are required.</p>
	</div>

	<% if (formError != null) { %>
	<div class="alert alert-error" role="alert">
		<%= icon("alert") %>
		<div><strong>Something went wrong.</strong><%= esc(formError) %></div>
	</div>
	<% } else if (!errors.isEmpty()) { %>
	<div class="alert alert-error" role="alert">
		<%= icon("alert") %>
		<div><strong>Please fix the highlighted fields.</strong>Your account hasn't been created yet.</div>
	</div>
	<% } %>

	<form class="card" method="post" action="register.jsp">
		<section class="form-section">
			<div class="form-section-intro">
				<h2>Login details</h2>
				<p>What you'll use to log in.</p>
			</div>
			<div class="fields">
<%	for (Field f : ACCOUNT_FIELDS) { %>
				<%= fieldHtml(f, values.get(f.name), errors.get(f.name)) %>
<%	} %>
			</div>
		</section>

<%	for (String[] s : PROFILE_SECTIONS) { %>
		<section class="form-section">
			<div class="form-section-intro">
				<h2><%= s[1] %></h2>
				<p><%= s[2] %><%= s[0].equals("address") ? " You can add it later." : "" %></p>
			</div>
			<div class="fields">
<%		for (Field f : PROFILE_FIELDS) {
			if (f.section.equals(s[0])) { %>
				<%= fieldHtml(f, values.get(f.name), errors.get(f.name)) %>
<%			}
		} %>
			</div>
		</section>
<%	} %>

		<div class="form-actions">
			<a class="btn btn-ghost" href="login.jsp">I already have an account</a>
			<button type="submit" class="btn btn-primary"><%= icon("user") %>Create account</button>
		</div>
	</form>
	<%@ include file="passwordMatch.jsp" %>
<% } %>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
