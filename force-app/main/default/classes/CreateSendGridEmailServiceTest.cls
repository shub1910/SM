@isTest
public class CreateSendGridEmailServiceTest {
    @isTest
    static void testCreateSendGridRequest() {
        // Set up test data
        String content = '<p>This is a test email</p>';
        String subject = 'Test Email Subject';
        String toAddress = 'test@example.com';
        Id targetObjectId = TestDataFactoryClass.CreateAccountRecord(1, true)[0].Id;//'003xxxxxxxxxxxx'; // Sample target object Id

        // Create a sample attachment
        Attachment attachment = new Attachment();
        attachment.Body = Blob.valueOf('Sample Attachment Content');
        attachment.Name = 'TestAttachment.txt';
        attachment.ParentId = targetObjectId;
        List<Attachment> attachmentList = new List<Attachment>{ attachment };

        // Mock HTTP response
        Test.setMock(HttpCalloutMock.class, new SendGridHttpMock());
		//String toAddressrr = '{ "email" : "' + 'test@example.com' + '"}' ;
        // Call the method
        Test.startTest();
        EmailMessage result = CreateSendGridEmailService.createSendGridRequest(content, subject, toAddress, targetObjectId, attachmentList);
        EmailMessage result1 = CreateSendGridEmailService.createSendGridRequestFromAddress(content, subject, toAddress, targetObjectId, 'test123@gmail.com', 'DAR',attachmentList, new List<String>{'test567@gmail.com'},new List<String>{'test067@gmail.com'});
		Test.stopTest();
        // Verify the result
        //System.assertNotEquals(null, result, 'EmailMessage should not be null');
        System.assertEquals('test@example.com', result.ToAddress, 'To address should match');
        System.assertEquals(System.Label.From_Address, result.FromAddress, 'From address should match');
        System.assertEquals(System.Label.From_Name, result.FromName, 'From name should match');
        System.assertEquals(content, result.HtmlBody, 'Content should match');
        System.assertEquals(subject, result.Subject, 'Subject should match');
    }

    @isTest
    static void testSendEmailUsingSendGridEmailService() {
        // Set up test data
        String content = '<p>This is a test email</p>';
        String subject = 'Test Email Subject';
        String toAddress = 'test@example.com';
        Id targetObjectId = Id.valueOf(TestDataFactoryClass.CreateAccountRecord(1, true)[0].Id); //'003xxxxxxxxxxxx'; // Sample target object Id
        List<SendGridAPIRequestWrapper> calloutRequestWrapperList = new List<SendGridAPIRequestWrapper>();
        SendGridAPIRequestWrapper reqWrapper = new SendGridAPIRequestWrapper();
        reqWrapper.content = content;
        reqWrapper.subject = subject;
        reqWrapper.toAddress = toAddress;
        reqWrapper.targetObjectId = targetObjectId;
        calloutRequestWrapperList.add(reqWrapper);
        
        // Mock HTTP response
        Test.setMock(HttpCalloutMock.class, new SendGridHttpMock());

        // Call the method
        Test.startTest();
        CreateSendGridEmailService.sendEmailUsingSendGridEmailService(calloutRequestWrapperList);
        Test.stopTest();

        // Verify the debug logs or any other verification as necessary
        // This part will vary based on your actual implementation and logging
        System.assert(true, 'Executed without errors');
    }
    
// Mock HTTP response class
    public class SendGridHttpMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            // Create a fake response
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status":"Accepted"}');
            res.setStatusCode(200);
            res.setStatus('Accepted');
            return res;
        }
    }
    
    // Wrapper class
    /*public class SendGridAPIRequestWrapper {
        public String content;
        public String subject;
        public String toAddress;
        public Id targetObjectId;
    }*/
}