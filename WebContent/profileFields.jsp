<%--
	The customer profile form, shared by register.jsp (create an account) and editCustomer.jsp (edit profile):
	the customer columns a customer fills in, how a submitted form is checked, and the HTML for one field.
	A page that includes this must also include header.jsp, whose util.jsp has esc().
--%>
<%!
	// One input of a customer form. For a profile field, name is also the customer column it is saved in.
	static class Field {
		final String section, name, label, autocomplete;
		final int max;              // from the customer table DDL
		final boolean required;
		final boolean wide;         // spans both columns of the form
		String type;                // input type: email, tel or text from the name, unless password() is called
		String hint;                // help shown under the input when it has no error, or null

		Field(String section, String name, String label, int max, boolean required, boolean wide, String autocomplete) {
			this.section = section;
			this.name = name;
			this.label = label;
			this.max = max;
			this.required = required;
			this.wide = wide;
			this.autocomplete = autocomplete;
			this.type = name.equals("email") ? "email" : name.equals("phonenum") ? "tel" : "text";
		}

		Field password() { type = "password"; return this; }
		Field hint(String text) { hint = text; return this; }
	}

	// The customer's profile columns. userid and password are not here: each page handles them itself.
	// The column names are fixed constants, so it is safe to build SQL statements from them;
	// every value is still sent through PreparedStatement parameters.
	static final Field[] PROFILE_FIELDS = {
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

	// {key, heading, description} for each group of profile fields, in display order
	static final String[][] PROFILE_SECTIONS = {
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

	// Read the profile fields of a submitted form into values (trimmed), and put a message in errors
	// (field name -> message) for each one that isn't valid
	static void readProfileFields(HttpServletRequest request, java.util.Map<String, String> values,
			java.util.Map<String, String> errors) {
		for (Field f : PROFILE_FIELDS) {
			String v = param(request, f.name).trim();
			values.put(f.name, v);

			if (v.isEmpty()) {
				if (f.required) errors.put(f.name, f.label + " is required.");
			} else if (v.length() > f.max) {
				errors.put(f.name, f.label + " must be at most " + f.max + " characters.");
			}
		}

		String email = values.get("email");
		if (!errors.containsKey("email") && !email.matches("[^@\\s]+@[^@\\s]+\\.[^@\\s]+"))
			errors.put("email", "Enter a valid email address, like name@example.com.");

		String phone = values.get("phonenum");
		if (!errors.containsKey("phonenum") && !phone.isEmpty() && !phone.matches("[0-9+()\\-. ]+"))
			errors.put("phonenum", "Phone may only contain digits, spaces and + ( ) - .");
	}

	// Check the password typed into the form's newPassword and confirmPassword inputs, putting any problem
	// in errors. Passwords are not trimmed, and fieldHtml() never echoes them back into the form.
	static void checkNewPassword(HttpServletRequest request, java.util.Map<String, String> errors) {
		String password = param(request, "newPassword");
		if (password.length() < PASSWORD_MIN || password.length() > PASSWORD_MAX)
			errors.put("newPassword", "Password must be " + PASSWORD_MIN + " to " + PASSWORD_MAX + " characters.");
		else if (!password.equals(param(request, "confirmPassword")))
			errors.put("confirmPassword", "Passwords do not match.");
	}

	// Set the profile values as parameters first, first + 1, ... of ps, in PROFILE_FIELDS order, storing
	// blank ones as NULL. Returns the number of the next parameter.
	static int setProfileParams(java.sql.PreparedStatement ps, int first, java.util.Map<String, String> values)
			throws java.sql.SQLException {
		int p = first;
		for (Field f : PROFILE_FIELDS) {
			String v = values.get(f.name);
			if (v == null || v.isEmpty())
				ps.setNull(p++, java.sql.Types.VARCHAR);
			else
				ps.setString(p++, v);
		}
		return p;
	}

	// The label, input, and error (or else hint) of one field. A password input is always drawn empty.
	static String fieldHtml(Field f, String value, String error) {
		String id = f.name;
		StringBuilder sb = new StringBuilder();
		sb.append("<div class=\"field").append(f.wide ? " wide" : "").append(error != null ? " has-error" : "").append("\">");
		sb.append("<label for=\"").append(id).append("\">").append(esc(f.label));
		if (f.required) sb.append(" <span class=\"req\" aria-hidden=\"true\">*</span>");
		sb.append("</label>");

		sb.append("<input type=\"").append(f.type).append("\" id=\"").append(id).append("\" name=\"").append(id).append("\"");
		if (!f.type.equals("password")) sb.append(" value=\"").append(esc(value)).append("\"");
		sb.append(" maxlength=\"").append(f.max).append("\" autocomplete=\"").append(f.autocomplete).append("\"");
		if (f.required) sb.append(" required");
		if (error != null) sb.append(" aria-invalid=\"true\" aria-describedby=\"").append(id).append("-error\"");
		else if (f.hint != null) sb.append(" aria-describedby=\"").append(id).append("-hint\"");
		sb.append(">");

		if (error != null)
			sb.append("<div class=\"field-error\" id=\"").append(id).append("-error\">").append(esc(error)).append("</div>");
		else if (f.hint != null)
			sb.append("<div class=\"field-hint\" id=\"").append(id).append("-hint\">").append(esc(f.hint)).append("</div>");
		return sb.append("</div>").toString();
	}
%>
