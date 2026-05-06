<%@ tag trimDirectiveWhitespaces="true" %>
<%@ taglib prefix="petclinic" tagdir="/WEB-INF/tags" %>

<%@ attribute name="pageName" required="true" %>
<%@ attribute name="customScript" required="false" fragment="true"%>

<!doctype html>
<html>
<petclinic:htmlHeader/>

<body>
<petclinic:bodyHeader menuName="${pageName}"/>

<div class="container-fluid">
    <div class="container xd-container">

        <jsp:doBody/>
<%-- AWS *************************************************************************** --%>
<%
    String awsZone = "N/A (Local/Non-AWS)";
    try {
        // AWS IMDSv2: 먼저 토큰 발급
        java.net.URL tokenUrl = new java.net.URL("http://169.254.169.254/latest/api/token");
        java.net.HttpURLConnection tokenConn = (java.net.HttpURLConnection) tokenUrl.openConnection();
        tokenConn.setRequestMethod("PUT");
        tokenConn.setRequestProperty("X-aws-ec2-metadata-token-ttl-seconds", "21600");
        tokenConn.setConnectTimeout(1000);
        tokenConn.setReadTimeout(1000);
        tokenConn.setDoOutput(true);

        String imdsToken = "";
        if (tokenConn.getResponseCode() == 200) {
            java.util.Scanner ts = new java.util.Scanner(tokenConn.getInputStream(), "UTF-8").useDelimiter("\\A");
            imdsToken = ts.hasNext() ? ts.next() : "";
        }

        // AWS Instance Metadata Service (IMDS) API 호출 - Availability Zone 조회
        java.net.URL url = new java.net.URL("http://169.254.169.254/latest/meta-data/placement/availability-zone");
        java.net.HttpURLConnection conn = (java.net.HttpURLConnection) url.openConnection();
        conn.setRequestMethod("GET");
        conn.setRequestProperty("X-aws-ec2-metadata-token", imdsToken); // IMDSv2 필수 헤더
        conn.setConnectTimeout(1000);
        conn.setReadTimeout(1000);

        if (conn.getResponseCode() == 200) {
            java.util.Scanner s = new java.util.Scanner(conn.getInputStream(), "UTF-8").useDelimiter("\\A");
            awsZone = s.hasNext() ? s.next() : "Unknown";
        }
    } catch (Exception e) {
        awsZone = "Error or Non-AWS: " + e.getMessage();
    }
%>
<%
    String dbHost = "Unknown";
    try {
        // Spring의 ApplicationContext에서 DataSource 빈을 직접 가져옵니다.
        org.springframework.web.context.WebApplicationContext context = 
            org.springframework.web.context.support.WebApplicationContextUtils.getWebApplicationContext(application);
        javax.sql.DataSource ds = (javax.sql.DataSource) context.getBean(javax.sql.DataSource.class);
        
        try (java.sql.Connection conn = ds.getConnection();
             java.sql.Statement stmt = conn.createStatement();
             java.sql.ResultSet rs = stmt.executeQuery("SELECT @@hostname")) {
            if (rs.next()) {
                dbHost = rs.getString(1);
            }
        }
    } catch (Exception e) {
        dbHost = "Error: " + e.getMessage();
    }
%>

<div style="margin-top: 20px; padding: 15px; border: 1px solid #ddd; background-color: #fcfcfc; border-radius: 8px; font-family: sans-serif;">
    <h4 style="color: #0078d4; margin-top: 0;">🌐 Server Deployment Info</h4>
    <hr style="border: 0; border-top: 1px solid #eee;">
    <p><strong>Host Name:</strong> <%= java.net.InetAddress.getLocalHost().getHostName() %></p>
    <p><strong>Server IP:</strong> <%= java.net.InetAddress.getLocalHost().getHostAddress() %></p>
    <p><strong>LB Header (X-Forwarded-For):</strong> ${header["x-forwarded-for"] != null ? header["x-forwarded-for"] : "None"}</p>
    <p><strong>Azure Availability Zone:</strong> <span style="color: #d9534f;"><%= awsZone %></span></p>
    <p><strong>Database Host (@@hostname):</strong> <%= dbHost %></p>
</div>

<%-- Azure *************************************************************************** --%>
<%--
    String azureZone = "N/A (Local/Non-Azure)";
    try {
        // Azure Instance Metadata Service (IMDS) API 호출
        java.net.URL url = new java.net.URL("http://169.254.169.254/metadata/instance/compute/zone?api-version=2021-02-01&format=text");
        java.net.HttpURLConnection conn = (java.net.HttpURLConnection) url.openConnection();
        conn.setRequestMethod("GET");
        conn.setRequestProperty("Metadata", "true"); // Azure 필수 헤더
        conn.setConnectTimeout(1000);
        conn.setReadTimeout(1000);

        if (conn.getResponseCode() == 200) {
            java.util.Scanner s = new java.util.Scanner(conn.getInputStream(), "UTF-8").useDelimiter("\\A");
            azureZone = s.hasNext() ? s.next() : "Unknown";
        }
    } catch (Exception e) {
        azureZone = "Error or Non-Azure: " + e.getMessage();
    }

    String dbHost = "Unknown";
    try {
        // Spring의 ApplicationContext에서 DataSource 빈을 직접 가져옵니다.
        org.springframework.web.context.WebApplicationContext context = 
            org.springframework.web.context.support.WebApplicationContextUtils.getWebApplicationContext(application);
        javax.sql.DataSource ds = (javax.sql.DataSource) context.getBean(javax.sql.DataSource.class);
        
        try (java.sql.Connection conn = ds.getConnection();
             java.sql.Statement stmt = conn.createStatement();
             java.sql.ResultSet rs = stmt.executeQuery("SELECT @@hostname")) {
            if (rs.next()) {
                dbHost = rs.getString(1);
            }
        }
    } catch (Exception e) {
        dbHost = "Error: " + e.getMessage();
    }
--%>

<%--
<div style="margin-top: 20px; padding: 15px; border: 1px solid #ccc; background-color: #f9f9f9; border-radius: 5px;">
    <h4 style="color: #007bff;"> Server Deployment Info</h4>
    <p><strong>Host Name:</strong> <%= java.net.InetAddress.getLocalHost().getHostName() %></p>
    <p><strong>Server IP:</strong> <%= java.net.InetAddress.getLocalHost().getHostAddress() %></p>
    <p><strong>LB Header (X-Forwarded-For):</strong> ${header["x-forwarded-for"]}</p>
    <p><strong>Azure Availability Zone:</strong> <%= azureZone %></p>
    <p><strong>DBHost:</strong> <%= dbHost %></p>
</div>

--%>
        <petclinic:pivotal/>
    </div>
</div>

<petclinic:footer/>
<jsp:invoke fragment="customScript" />

</body>

</html>
