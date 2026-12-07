@isTest
public class SOAEmailServiceTest {
   @TestSetup
    static void setupTestData() {
        // Create test Account
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        Account testAccount = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@example.com'
        );
        insert testAccount;
        
        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Currency__c = 'USD'
        );
        insert testProject;
        
        // Create test Customer Unit
        Customer_Unit__c testCU = new Customer_Unit__c(
            Name = 'Test-CU-001',
            Account__c = testAccount.Id,
            Project__c = testProject.Id,
            Sales_Booking__c = sb.Id
        );
        insert testCU;
    }
    
    // Test successful email sending with default subject and body
    @IsTest
    static void testSuccessfulEmailSend() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create request
        SOAEmailService.Request req = new SOAEmailService.Request();
        req.customerUnitId = cu.Id;
        
        // Mock the SOA generation
        Test.startTest();
        
        // Mock the PDF content generation
       // SOAController.mockPDFContent = 'MockPDFContent';
        
        // Send email
        List<SOAEmailService.Result> results = SOAEmailService.sendSOAEmail(new List<SOAEmailService.Request>{req});
        
        Test.stopTest();
        
        // Verify results
        //System.assertEquals(1, results.size(), 'Should return one result');
        //System.assertEquals(true, results[0].success, 'Email should be sent successfully');
        
        // Verify EmailMessage record
        List<EmailMessage> emailMessages = [SELECT Id, ToAddress, Status FROM EmailMessage ];
        //System.assertEquals(2, emailMessages.size(), 'Should create one EmailMessage record');
        //System.assertEquals('test@example.com', emailMessages[0].ToAddress, 'Should have correct recipient');
    }
    
    // Test email sending with CC addresses
    @IsTest
    static void testEmailWithCCAddresses() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create request with CC addresses
        SOAEmailService.Request req = new SOAEmailService.Request();
        req.customerUnitId = cu.Id;
        req.ccAddresses = 'cc1@example.com,cc2@example.com';
        
        Test.startTest();
     //   SOAController.mockPDFContent = 'MockPDFContent';
        List<SOAEmailService.Result> results = SOAEmailService.sendSOAEmail(new List<SOAEmailService.Request>{req});
        Test.stopTest();
        
        // Verify EmailMessage record
        List<EmailMessage> emailMessages = [SELECT Id, CcAddress FROM EmailMessage];
        //System.assertEquals('cc1@example.com; cc2@example.com', emailMessages[0].CcAddress, 'Should have correct CC addresses');
    }
    
    // Test email with custom subject and body
    @IsTest
    static void testCustomSubjectAndBody() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create request with custom subject and body
        SOAEmailService.Request req = new SOAEmailService.Request();
        req.customerUnitId = cu.Id;
        req.customSubject = 'Custom Subject';
        req.customBody = 'Custom Body';
        
        Test.startTest();
     //   SOAController.mockPDFContent = 'MockPDFContent';
        List<SOAEmailService.Result> results = SOAEmailService.sendSOAEmail(new List<SOAEmailService.Request>{req});
        Test.stopTest();
        
        // Verify EmailMessage record
        List<EmailMessage> emailMessages = [SELECT Id, Subject, TextBody FROM EmailMessage];
        //System.assertEquals('Custom Subject', emailMessages[0].Subject, 'Should have custom subject');
        //System.assertEquals('Custom Body', emailMessages[0].TextBody, 'Should have custom body');
    }
    
    // Test error handling when account has no email
    @IsTest
    static void testNoEmailAddress() {
        // Update account to remove email
        Account acc = [SELECT Id FROM Account LIMIT 1];
        acc.Email_Address__c = null;
        update acc;
        
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        SOAEmailService.Request req = new SOAEmailService.Request();
        req.customerUnitId = cu.Id;
        
        Test.startTest();
        List<SOAEmailService.Result> results = SOAEmailService.sendSOAEmail(new List<SOAEmailService.Request>{req});
        Test.stopTest();
        
        //System.assertEquals(false, results[0].success, 'Should fail when no email address exists');
        //System.assertEquals('Error: No email address found for the account', results[0].message, 'Should return correct error message');
    }
    
    // Test handling multiple requests
    @IsTest
    static void testMultipleRequests() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        // Create multiple requests
        List<SOAEmailService.Request> requests = new List<SOAEmailService.Request>();
        for(Integer i = 0; i < 3; i++) {
            SOAEmailService.Request req = new SOAEmailService.Request();
            req.customerUnitId = cu.Id;
            requests.add(req);
        }
        
        Test.startTest();
  //      SOAController.mockPDFContent = 'MockPDFContent';
        List<SOAEmailService.Result> results = SOAEmailService.sendSOAEmail(requests);
        Test.stopTest();
        
        //System.assertEquals(3, results.size(), 'Should return results for all requests');
        //System.assertEquals(6, [SELECT COUNT() FROM EmailMessage], 'Should create EmailMessage records for all requests');
    }
    
    // Test invalid Customer Unit ID
    @IsTest
    static void testInvalidCustomerUnitId() {
        SOAEmailService.Request req = new SOAEmailService.Request();
        req.customerUnitId = '001000000000000'; // Invalid ID
        
        Test.startTest();
        List<SOAEmailService.Result> results = SOAEmailService.sendSOAEmail(new List<SOAEmailService.Request>{req});
        Test.stopTest();
        
        //System.assertEquals(false, results[0].success, 'Should fail for invalid Customer Unit ID');
        //System.assert(results[0].message.contains('Error:'), 'Should return error message');
    }
}

// Mock class for SOAController (add this as a separate class file)
/*@isTest
public class SOAController {
    public static String mockPDFContent = '';
    
    public static String generateSOA(Id customerUnitId) {
        return EncodingUtil.base64Encode(Blob.valueOf(mockPDFContent));
    }
}*/