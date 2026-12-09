<%@ page import="java.util.Map" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.UUID" %>
<%@ page import="java.sql.*" %>
<%@ page import="java.time.LocalDate" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>

<%!
    /**
     * Enum for storing the type of template being sent to the user.
     */
    public enum Template{
        PASSWORD_RESET("template_ndzyblv"),
        EMAIL_VERIFICATION("template_s8u98tf");

        private final String code;

        Template(String id){
            this.code = id;
        }

        String getCode(){
            return code;
        }
    }
%>

<%!
    static void sendEmail(Template template, String customerId, Connection conn) throws SQLException {
        Map<String, String> params = new HashMap<>();

        // this will be used to store the reference to the code
        String uuid = UUID.randomUUID().toString();

        String user_id = "TTNN4d3otcBNgrS5Q";
        String template_id = template.getCode();
        String service_id = "service_gndai8z";
        String private_key = System.getenv("EMAILJS_PRIVATE_KEY");

        try {
            conn.setAutoCommit(false);

            PreparedStatement psCustomerInfo = conn.prepareStatement("SELECT * FROM customer WHERE customerId = ? LIMIT 1");
            psCustomerInfo.setString(1, customerId);
            ResultSet customerInfo = psCustomerInfo.executeQuery();

            if (!customerInfo.next()) return;
            params.put("email", customerInfo.getString("email"));
            params.put("expiry", "5"); // 5 mins


            PreparedStatement ps = conn.prepareStatement("INSERT INTO email_code VALUES(?,?,?,?,?)");

            ps.setString(1, uuid);
            ps.setString(2, customerId);
            ps.setString(3, template.toString());
            ps.setString(4, customerInfo.getString("email"));
            ps.setDate(5, Date.valueOf(LocalDate.now()));

            switch (template) {
                case PASSWORD_RESET:
                    params.put("url", "site url");
                    // do something
                    break;
                case EMAIL_VERIFICATION:
                    params.put("code", uuid);
                    // do another thing
                    break;
            }

        } catch (RuntimeException | SQLException e) {
            conn.rollback();
            throw new RuntimeException(e);
        } finally {
            conn.setAutoCommit(true);
        }
    }
%>
