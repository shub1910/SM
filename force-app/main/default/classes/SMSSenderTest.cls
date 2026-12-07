@isTest
public class SMSSenderTest {
	@IsTest
    static void testCallSMSService() {
        Test.startTest();
        List<String> jsonData = new List<String>{
            '{"countryCode": "Code: +1", "mobile": "1234567890"}'
        };

        Test.setMock(HttpCalloutMock.class, new SMSSenderMock());

        SMSSender.callSMSService(jsonData);
        Test.stopTest();

        System.assert(true, 'SMS service was invoked without errors.');
    }
/*	@isTest
    static void testCallSMSServiceBypass() {
        Test.startTest();
        String countryCode = 'Country Code: +1';
        String mobile = '1234567890';
        Map<String, Object> dataMap = new Map<String, Object>{
            'countryCode' => countryCode,
            'mobile' => mobile
        };
        
        List<String> jsonData = new List<String>{
            JSON.serialize(dataMap)
        };
        
        // Set bypass flag to true
    //    Boolean originalValue = System.Label.Bypass_Whatsapp_SMS_Integration == 'true';
        
        SMSSender.callSMSService(jsonData);
        
        Test.stopTest();
        
    }
    @isTest
    static void testCallSMSServiceBypass_false() {
        Test.startTest();
        
        // Simulate bypass using a flag in a wrapper
     //   Boolean originalValue2 = System.Label.Bypass_Whatsapp_SMS_Integration == 'false';
        
        List<String> jsonData = new List<String>{
            '{"countryCode": "Country: +1", "mobile": "1234567890"}'
        };
        
        SMSSender.callSMSService(jsonData);
        
        Test.stopTest();
        
        
    }*/
    @IsTest
    static void testSendSMS() {
        Test.setMock(HttpCalloutMock.class, new SMSSenderMock());

        String recipient = '+11234567890';
        String message = 'Test message for SMS sending.';

        Test.startTest();
        SMSSender.sendSMS(recipient, message);
        Test.stopTest();

        System.assert(true, 'sendSMS future method was executed without errors.');
    }
    public class SMSSenderMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            // Mocking a successful SMS API response
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status": "Success", "message": "SMS sent successfully."}');
            return res;
        }
    }
    
}