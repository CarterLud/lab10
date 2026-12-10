<%@ page trimDirectiveWhitespaces="true" import="java.sql.*,java.io.*" %><%@ include file="jdbc.jsp" %><%

	// Indicate that we are sending a JPG picture
	response.setContentType("image/jpeg");

// Get the image id
	String id = request.getParameter("id");

	if (id == null)
		return;

	int idVal = -1;
	try{
		idVal = Integer.parseInt(id);
	}
	catch(Exception e)
	{	out.println("Invalid image id: "+id+" Error: "+e);
		return;
	}

	String sql = "SELECT productImage FROM Product P  WHERE productId = ?";

	// A connection of its own: a page showing several pictures loads them at the same time,
	// and the shared connection of getConnection() would be closed under the others
	try (Connection imageCon = openConnection())
	{
		PreparedStatement stmt = imageCon.prepareStatement(sql);
		stmt.setInt(1,idVal);
		ResultSet rst = stmt.executeQuery();

		int BUFFER_SIZE = 10000;
		byte[] data = new byte[BUFFER_SIZE];

		InputStream istream = rst.next() ? rst.getBinaryStream(1) : null;   // null if the product has no picture
		if (istream != null)
		{
			// Copy stream of bytes from database to output stream for JSP/Servlet
			OutputStream ostream = response.getOutputStream();

			int count;
			while ( (count = istream.read(data, 0, BUFFER_SIZE)) != -1)
				ostream.write(data, 0, count);

			ostream.close();
			istream.close();
		}
		else
			response.sendError(HttpServletResponse.SC_NOT_FOUND);	// no such product, or it has no picture
	}
	catch (SQLException ex) {
		out.println(ex);
	}
%>