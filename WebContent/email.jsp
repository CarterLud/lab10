<%--
	Account emails, sent with EmailJS (https://www.emailjs.com), and the codes they carry, kept in email_code.
	Include this in a page that also includes jdbc.jsp. Used by forgotPassword.jsp, resetPassword.jsp,
	verifyEmail.jsp and register.jsp.

	Setup:
	- The EMAILJS_PRIVATE_KEY environment variable must hold the account's private key (EmailJS dashboard,
	  Account > API keys). docker-compose.yml passes it to the app container from a .env file next to it.
	- EmailJS dashboard, Account > Security: turn on "Allow EmailJS API for non-browser applications",
	  because these emails are sent from the server, not the browser.
	- Each template's "To Email" field must be {{email}}. The password reset template can use {{url}},
	  the verification template {{code}}, and both {{name}} (first name) and {{expiry}} (minutes).
--%>
<%!
	/**
	 * Enum for storing the type of template being sent to the user.
	 */
	public enum Template {
		PASSWORD_RESET("template_ndzyblv"),       // a link to resetPassword.jsp
		EMAIL_VERIFICATION("template_s8u98tf");   // a 6-digit code to type into verifyEmail.jsp

		private final String code;

		Template(String id) {
			this.code = id;
		}

		String getCode() {
			return code;
		}
	}

	static final String EMAILJS_URL = "https://api.emailjs.com/api/v1.0/email/send";
	static final String EMAILJS_SERVICE_ID = "service_gndai8z";
	static final String EMAILJS_PUBLIC_KEY = "TTNN4d3otcBNgrS5Q";

	static final int CODE_EXPIRY_MINUTES = 5;    // a code or reset link stops working this long after it is sent
	static final int RESEND_WAIT_SECONDS = 60;   // at most one email of each kind per customer this often
	static final int MAX_CODE_ATTEMPTS = 5;      // wrong verification codes allowed before the code is thrown away

	// An email that could not be sent. The message is safe to show the customer; the cause is logged.
	static class EmailException extends Exception {
		EmailException(String message, Throwable cause) { super(message, cause); }
	}

	/**
	 * Makes a new code for the customer, saves it in email_code and emails it to them with EmailJS:
	 * PASSWORD_RESET sends a link to resetPassword.jsp on siteUrl (this site's address, ending in "/"),
	 * EMAIL_VERIFICATION sends a 6-digit code. Older codes of the same kind for this customer stop working.
	 * Nothing is saved if the email can't be sent.
	 *
	 * Returns false, and sends nothing, if one of these emails went to the customer less than
	 * RESEND_WAIT_SECONDS ago, so a form can't be used to flood their inbox.
	 */
	static boolean sendEmail(Template template, int customerId, String siteUrl, java.sql.Connection conn)
			throws java.sql.SQLException, EmailException {
		boolean autoCommit = conn.getAutoCommit();
		conn.setAutoCommit(false);
		try {
			// The customer's address. UPDLOCK holds their row until commit, so two requests at once
			// can't both pass the resend check below and send two emails.
			String email, firstName;
			try (java.sql.PreparedStatement ps = conn.prepareStatement(
					"SELECT email, firstName FROM customer WITH (UPDLOCK) WHERE customerId = ?")) {
				ps.setInt(1, customerId);
				java.sql.ResultSet rs = ps.executeQuery();
				if (!rs.next()) throw new EmailException("This account no longer exists.", null);
				email = rs.getString("email");
				firstName = rs.getString("firstName");
			}
			if (email == null || email.trim().isEmpty())
				throw new EmailException("This account has no email address. Add one to your profile first.", null);

			try (java.sql.PreparedStatement ps = conn.prepareStatement("SELECT 1 FROM email_code "
					+ "WHERE customerId = ? AND template = ? AND timeSent > DATEADD(SECOND, -?, GETDATE())")) {
				ps.setInt(1, customerId);
				ps.setString(2, template.toString());
				ps.setInt(3, RESEND_WAIT_SECONDS);
				if (ps.executeQuery().next()) {
					conn.rollback();
					return false;
				}
			}

			// Only the newest code of each kind works
			try (java.sql.PreparedStatement ps = conn.prepareStatement(
					"DELETE FROM email_code WHERE customerId = ? AND template = ?")) {
				ps.setInt(1, customerId);
				ps.setString(2, template.toString());
				ps.executeUpdate();
			}

			// A reset link carries a long random token. A verification code is 6 digits to type in, so
			// another customer's code could be the same: try again with a new one if the key is taken.
			String code = null;
			java.security.SecureRandom random = new java.security.SecureRandom();
			for (int attempt = 0; code == null; attempt++) {
				String candidate = template == Template.PASSWORD_RESET
						? java.util.UUID.randomUUID().toString()
						: String.format("%06d", random.nextInt(1000000));
				try (java.sql.PreparedStatement ps = conn.prepareStatement(
						"INSERT INTO email_code (code, customerId, template, email, timeSent) VALUES (?, ?, ?, ?, GETDATE())")) {
					ps.setString(1, candidate);
					ps.setInt(2, customerId);
					ps.setString(3, template.toString());
					ps.setString(4, email);
					ps.executeUpdate();
					code = candidate;
				} catch (java.sql.SQLException e) {
					if (e.getErrorCode() != 2627 || attempt >= 5) throw e;   // 2627: primary key already used
				}
			}

			java.util.Map<String, String> params = new java.util.LinkedHashMap<>();
			params.put("email", email.trim());
			params.put("name", firstName == null ? "" : firstName);
			params.put("expiry", String.valueOf(CODE_EXPIRY_MINUTES));
			switch (template) {
				case PASSWORD_RESET:
					params.put("url", siteUrl + "resetPassword.jsp?code=" + code);
					break;
				case EMAIL_VERIFICATION:
					params.put("code", code);
					break;
			}

			postToEmailJs(template, params);   // throws EmailException, and the code is rolled back, if it fails
			conn.commit();
			return true;
		} catch (java.sql.SQLException | EmailException | RuntimeException e) {
			conn.rollback();
			throw e;
		} finally {
			conn.setAutoCommit(autoCommit);
		}
	}

	// Sends one email: POSTs the template and its values to the EmailJS REST API, which answers 200 "OK".
	static void postToEmailJs(Template template, java.util.Map<String, String> params) throws EmailException {
		String privateKey = System.getenv("EMAILJS_PRIVATE_KEY");
		if (privateKey == null || privateKey.trim().isEmpty())
			throw new EmailException("Email isn't set up on this server yet, so nothing was sent.",
					new IllegalStateException("The EMAILJS_PRIVATE_KEY environment variable is not set"));

		StringBuilder templateParams = new StringBuilder("{");
		for (java.util.Map.Entry<String, String> e : params.entrySet())
			templateParams.append(templateParams.length() > 1 ? "," : "")
					.append(jsonString(e.getKey())).append(':').append(jsonString(e.getValue()));
		templateParams.append('}');

		String body = "{\"service_id\":" + jsonString(EMAILJS_SERVICE_ID)
				+ ",\"template_id\":" + jsonString(template.getCode())
				+ ",\"user_id\":" + jsonString(EMAILJS_PUBLIC_KEY)
				+ ",\"accessToken\":" + jsonString(privateKey.trim())
				+ ",\"template_params\":" + templateParams + "}";

		java.net.HttpURLConnection http = null;
		try {
			http = (java.net.HttpURLConnection) new java.net.URL(EMAILJS_URL).openConnection();
			http.setRequestMethod("POST");
			http.setConnectTimeout(10000);
			http.setReadTimeout(15000);
			http.setDoOutput(true);
			http.setRequestProperty("Content-Type", "application/json; charset=UTF-8");
			byte[] bytes = body.getBytes(java.nio.charset.StandardCharsets.UTF_8);
			http.setFixedLengthStreamingMode(bytes.length);
			try (java.io.OutputStream os = http.getOutputStream()) {
				os.write(bytes);
			}

			int status = http.getResponseCode();
			if (status != 200) {
				String reply = readAll(http.getErrorStream());
				throw new EmailException("The email service didn't accept the email, so nothing was sent. Please try again later.",
						new java.io.IOException("EmailJS answered " + status + ": " + reply));
			}
		} catch (java.io.IOException e) {
			throw new EmailException("The email service couldn't be reached, so nothing was sent. Please try again later.", e);
		} finally {
			if (http != null) http.disconnect();
		}
	}

	static String readAll(java.io.InputStream in) throws java.io.IOException {
		if (in == null) return "";
		try (java.io.InputStream s = in) {
			java.io.ByteArrayOutputStream buf = new java.io.ByteArrayOutputStream();
			byte[] chunk = new byte[1024];
			for (int n; (n = s.read(chunk)) > 0; ) buf.write(chunk, 0, n);
			return new String(buf.toByteArray(), java.nio.charset.StandardCharsets.UTF_8);
		}
	}

	// s as a JSON string literal, quotes included
	static String jsonString(String s) {
		StringBuilder sb = new StringBuilder("\"");
		for (char c : s.toCharArray()) {
			switch (c) {
				case '"':  sb.append("\\\""); break;
				case '\\': sb.append("\\\\"); break;
				case '\n': sb.append("\\n"); break;
				case '\r': sb.append("\\r"); break;
				case '\t': sb.append("\\t"); break;
				default:
					if (c < 0x20) sb.append(String.format("\\u%04x", (int) c));
					else sb.append(c);
			}
		}
		return sb.append('"').toString();
	}

	/**
	 * The customer a code belongs to, or -1 if it isn't a working code of this kind: wrong, used, more than
	 * CODE_EXPIRY_MINUTES old, or sent to an address the customer has since changed. With use, the code is
	 * also deleted, so it works only once. If customerId isn't -1, the code must belong to that customer.
	 */
	static int checkCode(Template template, String code, int customerId, boolean use, java.sql.Connection conn)
			throws java.sql.SQLException {
		if (code == null || code.trim().isEmpty()) return -1;
		String where = "WHERE ec.code = ? AND ec.template = ? AND ec.timeSent >= DATEADD(MINUTE, -?, GETDATE()) "
				+ "AND ec.email = (SELECT c.email FROM customer c WHERE c.customerId = ec.customerId)"
				+ (customerId != -1 ? " AND ec.customerId = ?" : "");
		String sql = use
				? "DELETE ec OUTPUT DELETED.customerId FROM email_code ec " + where
				: "SELECT ec.customerId FROM email_code ec " + where;
		try (java.sql.PreparedStatement ps = conn.prepareStatement(sql)) {
			ps.setString(1, code.trim());
			ps.setString(2, template.toString());
			ps.setInt(3, CODE_EXPIRY_MINUTES);
			if (customerId != -1) ps.setInt(4, customerId);
			java.sql.ResultSet rs = ps.executeQuery();
			return rs.next() ? rs.getInt(1) : -1;
		}
	}

	// True if the customer has a working code of this kind (to say "we sent a code" rather than offer to send one)
	static boolean hasLiveCode(Template template, int customerId, java.sql.Connection conn) throws java.sql.SQLException {
		try (java.sql.PreparedStatement ps = conn.prepareStatement("SELECT 1 FROM email_code ec "
				+ "WHERE ec.customerId = ? AND ec.template = ? AND ec.timeSent >= DATEADD(MINUTE, -?, GETDATE()) "
				+ "AND ec.email = (SELECT c.email FROM customer c WHERE c.customerId = ec.customerId)")) {
			ps.setInt(1, customerId);
			ps.setString(2, template.toString());
			ps.setInt(3, CODE_EXPIRY_MINUTES);
			return ps.executeQuery().next();
		}
	}

	// Throw away the customer's codes of this kind (after a reset, or too many wrong guesses)
	static void deleteCodes(Template template, int customerId, java.sql.Connection conn) throws java.sql.SQLException {
		try (java.sql.PreparedStatement ps = conn.prepareStatement(
				"DELETE FROM email_code WHERE customerId = ? AND template = ?")) {
			ps.setInt(1, customerId);
			ps.setString(2, template.toString());
			ps.executeUpdate();
		}
	}

	/**
	 * This site's address, ending in "/", for links in emails. Set the SITE_URL environment variable on a
	 * real server: otherwise it is read from the request, whose Host header the visitor controls.
	 */
	static String siteUrl(HttpServletRequest request) {
		String fixed = System.getenv("SITE_URL");
		if (fixed != null && !fixed.trim().isEmpty())
			return fixed.trim().endsWith("/") ? fixed.trim() : fixed.trim() + "/";
		String scheme = request.getScheme();
		int port = request.getServerPort();
		boolean defaultPort = (scheme.equals("http") && port == 80) || (scheme.equals("https") && port == 443);
		return scheme + "://" + request.getServerName() + (defaultPort ? "" : ":" + port) + request.getContextPath() + "/";
	}
%>
