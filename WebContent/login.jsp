<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Log In &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page auth-wrap">
	<div class="card auth-card">
		<span class="brand-mark brand-mark-lg"><%= icon("cpu") %></span>
		<h1>Please log in to the system</h1>
		<p class="lede">Use your Group 42 PC Parts username and password.</p>

<%
	// One-time success message, e.g. from resetPassword.jsp after a password change
	String loginNotice = (String) session.getAttribute("loginNotice");
	session.removeAttribute("loginNotice");
	if (loginNotice != null) {
%>
		<div class="alert alert-success" role="status">
			<%= icon("check") %>
			<div><%= esc(loginNotice) %></div>
		</div>
<%	}

	// Print prior error login message if present
	if (session.getAttribute("loginMessage") != null) {
%>
		<div class="alert alert-error" role="alert">
			<%= icon("alert") %>
			<div><%= esc(session.getAttribute("loginMessage")) %></div>
		</div>
<%	} %>

		<form name="MyForm" method="post" action="validateLogin.jsp" class="stack">
			<div class="field">
				<label for="username">Username</label>
				<input type="text" id="username" name="username" maxlength="20" autocomplete="username" autofocus required>
			</div>
			<div class="field">
				<div class="label-row">
					<label for="password">Password</label>
					<a href="forgotPassword.jsp">Forgot password?</a>
				</div>
				<input type="password" id="password" name="password" maxlength="30" autocomplete="current-password" required>
			</div>
			<button class="btn btn-primary btn-block" type="submit" name="Submit2" value="Log In"><%= icon("login") %>Log in</button>
		</form>

		<p class="auth-switch">New to Group 42 PC Parts? <a href="register.jsp">Create an account</a></p>
	</div>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
