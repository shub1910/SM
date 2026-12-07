@isTest
public class Handover_GenerateNoticeForCUBatchTest {
     public class MockMetadataProvider {
        public List<Handover_Notice__mdt> getHandoverNotices() {
            Handover_Notice__mdt mockNotice = new Handover_Notice__mdt();
            mockNotice.Notice_Type__c = 'Test Notice 0';
            mockNotice.Package_Id__c = 'PKG-001';
            mockNotice.Deployment_Id__c = 'DEP-001';
            return new List<Handover_Notice__mdt>{mockNotice};
        }
        
        public SFIntegration_User_Detail__mdt getSFUserDetails() {
            SFIntegration_User_Detail__mdt mockUserDetail = new SFIntegration_User_Detail__mdt();
            mockUserDetail.DeveloperName = 'SysAdmin';
            mockUserDetail.Username__c = 'test@example.com';
            mockUserDetail.Password__c = 'testpassword123';
            return mockUserDetail;
        }
    }
	@isTest
    static void testBatchExecution() {
		Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;
        
        List<Customer_Unit__c> customerUnits = new List<Customer_Unit__c>();
        for (Integer i = 0; i < 5; i++) {
            customerUnits.add(new Customer_Unit__c(
                Name = 'Test CU ' + i,
                Notice_Type__c = 'Type' + i,
                Notice_Generated_Date__c = System.today(),
                Sales_Booking__c = salesBooking.id
            ));
        }
        insert customerUnits;

        Test.startTest();

     	List<Id> cuIds = new List<Id>();
        for(Customer_Unit__c cu : customerUnits) {
            cuIds.add(cu.Id);
        }
        
        Handover_GenerateNoticeForCUBatch batchJob = new Handover_GenerateNoticeForCUBatch(cuIds);
        
        
        List<Handover_Notice__mdt> mockHandoverNotices = new List<Handover_Notice__mdt>();
        Handover_Notice__mdt mockNotice = (Handover_Notice__mdt)JSON.deserialize(
            '{"Notice_Type__c": "Test Notice 0", "Package_Id__c": "PKG-001", "Deployment_Id__c": "DEP-001"}',
            Handover_Notice__mdt.class
        );
        mockHandoverNotices.add(mockNotice);
        
        // Mock SFIntegration_User_Detail__mdt
        SFIntegration_User_Detail__mdt mockSFUserDetail = (SFIntegration_User_Detail__mdt)JSON.deserialize(
            '{"DeveloperName": "SysAdmin", "Username__c": "test@example.com", "Password__c": "testpassword123"}',
            SFIntegration_User_Detail__mdt.class
        );
        
        MockMetadataProvider mockProvider = new MockMetadataProvider();
        Test.setMock(HttpCalloutMock.class, new HandoverNoticeMock());
        Database.executeBatch(batchJob);
        Test.stopTest();
        
        List<Customer_Unit__c> processedCUs = [SELECT Id, Notice_Generated_Date__c 
                                             FROM Customer_Unit__c 
                                             WHERE Id IN :cuIds];
        
      

    }
    @isTest
    static void testGetSessionId() {
        String testUsername = 'test@example.com';
        String testPassword = 'testPassword123';
        
        Test.startTest();
        
        Test.setMock(HttpCalloutMock.class, new HandoverNoticeMock());
        
        String sessionId = Handover_GenerateNoticeForCUBatch.getSessionId(testUsername, testPassword);
        
        Test.stopTest();
        
      
    }
    @isTest
    static void testAuthenticateByUsernamePassword() {
        // Test data setup
        String testUsername = 'test@example.com';
        String testPassword = 'testPassword123';
        
        Test.startTest();
        
        // Set mock callout response
        Test.setMock(HttpCalloutMock.class, new HandoverNoticeMock());
        
        // Test the authentication
        HttpResponse response = Handover_GenerateNoticeForCUBatch.authenticateByUsernamePassword(
            testUsername, 
            testPassword
        );
        
        Test.stopTest();
        
      
    }
    @isTest
    static void testFinishMethod() {
        Handover_GenerateNoticeForCUBatch batch = new Handover_GenerateNoticeForCUBatch(new List<Id>());
        
        Test.startTest();
        
        Database.BatchableContext bc;
        batch.finish(bc);
        
        Test.stopTest();
        
    }
    // Mock class for HTTP callouts
    public class HandoverNoticeMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            
            // Create mock SOAP response
            String mockResponse = 
                '<?xml version="1.0" encoding="UTF-8"?>' +
                '<soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/">' +
                '<soapenv:Body>' +
                '<loginResponse xmlns="urn:partner.soap.sforce.com">' +
                '<result>' +
                '<sessionId>00D3z000001234567890</sessionId>' +
                '</result>' +
                '</loginResponse>' +
                '</soapenv:Body>' +
                '</soapenv:Envelope>';
            
            res.setBody(mockResponse);
            res.setHeader('Content-Type', 'text/xml');
            return res;
        }
    }
}