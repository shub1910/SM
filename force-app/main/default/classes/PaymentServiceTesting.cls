public class PaymentServiceTesting {
	@auraEnabled
    public static string makeCallout(){
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        
        // Set endpoint URL with query parameters
        String endpoint = 'https://sbcheckout.payfort.com/FortAPI/paymentPage?command=PURCHASE&access_code=3bK61VyP5osH38aPNpdu&merchant_identifier=cbd4fa3d&merchant_reference=ORDER-yu898&amount=10000&currency=AED&language=en&customer_email=test@gmail.com&signature=46e0212fbdfb8279b0ed6a5dd300d9d0607e2d4efffe2a2ac6c6777108efdcb5&order_description=iPhone%206-S';
    
            
        request.setEndpoint(endpoint);
        
        // Set request method
        request.setMethod('POST');
        
        // Set headers
      
        // Set timeout
        request.setTimeout(120000); // 120 seconds
            // Send the request and get response
 request.setHeader('proxyPort','50001');
        request.setHeader('proxyHost','https://samanadevelopers--samanadev.sandbox.my.salesforce.com/');
        request.setHeader('proxySet','true');
            HttpResponse response = http.send(request);
system.debug(response.getHeader('proxyPort')+response.getHeader('proxyHost')+response.getHeader('proxySet'));

system.debug(response.getHeader('Location'));
system.debug('response'+response.getStatusCode());
	return Json.serialize(response.getbody());
    }
}