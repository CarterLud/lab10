<%@ page import="java.sql.*" %>
<%@ page import="java.util.Scanner" %>
<%@ page import="java.io.File" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ include file="jdbc.jsp" %>
<%
// NOTE: opening this page re-creates the whole orders database from the DDL file.
String fileName = "/usr/local/tomcat/webapps/shop/ddl/SQLServer_orderdb.ddl";

StringBuilder log = new StringBuilder();   // HTML-escaped commands and errors shown below
String failure = null;

try
{	// Load driver class
    Class.forName("com.microsoft.sqlserver.jdbc.SQLServerDriver");

    try ( Connection con = DriverManager.getConnection(urlForLoadData, uid, pw); )
    {
        // Create statement
        Statement stmt = con.createStatement();

        Scanner scanner = new Scanner(new File(fileName));
        // Read commands separated by ;
        scanner.useDelimiter(";");
        while (scanner.hasNext())
        {
            String command = scanner.next();
            if (command.trim().equals("") || command.trim().equals("go"))
                continue;

            if (command.trim().indexOf("go") == 0)
                command = command.substring(3, command.length());

            // Hack to make sure variable is declared
            if (command.contains("INSERT INTO ordersummary") && !command.contains("DECLARE @orderId"))
                command = "DECLARE @orderId int \n"+command;

            log.append(esc(command.trim())).append("\n\n");   // show each command executed
            try
            {
                stmt.execute(command);
            }
            catch (Exception e)
            {	// Keep running on exception.  This is mostly for DROP TABLE if table does not exist.
                if (!e.toString().contains("Database 'orders' already exists"))    // Ignore error when database already exists
                    log.append("<span class=\"log-error\">").append(esc(e.toString())).append("</span>\n\n");
            }
        }
        scanner.close();
    }
}
catch (Exception e)
{
    failure = e.toString();
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Loading Data &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
	<div class="page-head">
		<div class="crumbs"><a href="admin.jsp">Admin</a> &rsaquo; Load data</div>
		<h1>Loading data</h1>
		<p class="lede">Re-creates the orders database from <code>ddl/SQLServer_orderdb.ddl</code>.</p>
	</div>

<% if (failure == null) { %>
	<div class="alert alert-success" role="status"><%= icon("check") %><div><strong>Database loaded.</strong>All commands in the DDL file were run.</div></div>
<% } else { %>
	<div class="alert alert-error" role="alert"><%= icon("alert") %><div><strong>Loading failed.</strong><%= esc(failure) %></div></div>
<% } %>

	<section class="card">
		<div class="card-head">
			<h2>Commands executed</h2>
			<p>Errors (in red) are expected for DROP TABLE when a table doesn't exist yet.</p>
		</div>
		<pre class="log"><%= log %></pre>
	</section>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
