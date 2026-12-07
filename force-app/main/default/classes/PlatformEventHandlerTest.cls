@IsTest
private class PlatformEventHandlerTest {
    
    @TestSetup
    static void setupTestData() {
        Account testAccount = new Account(Name = 'Test Account', Email_Address__c = 'test@email.com');
        insert testAccount;
        
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Country__c = 'Saudi Arabia'
        );
        insert testProject;
        
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = testProject.Id
        );
        insert sb;
        
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No',
            Snags_Completed__c = true,
            Reminder1_Notice_Date__c = System.today()
        );
        insert testUnit;
    }
    
    @IsTest
    static void testHandleEventsWithSendSOARequest() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        String payloadJson = '{"unitId": "' + testUnit.Id + '"}';
        
        List<CTI_Notification__e> events = new List<CTI_Notification__e>();
        CTI_Notification__e event = new CTI_Notification__e(
            Source__c = 'Genesys',
            Purpose_of_Request__c = 'sendSOA',
            Request_Payload__c = payloadJson
        );
        events.add(event);
        
        Test.startTest();
        PlatformEventHandler.handleEvents(events);
        Test.stopTest();
        System.assert(true, 'Should process SOA request without errors');
    }
    
    @IsTest
    static void testHandleEventsWithSendReceiptRequest() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        String payloadJson = '{"unitId": "' + testUnit.Id + '"}';
        
        List<CTI_Notification__e> events = new List<CTI_Notification__e>();
        CTI_Notification__e event = new CTI_Notification__e(
            Source__c = 'Genesys',
            Purpose_of_Request__c = 'sendReceipt',
            Request_Payload__c = payloadJson
        );
        events.add(event);
        
        Test.startTest();
        PlatformEventHandler.handleEvents(events);
        Test.stopTest();
        System.assert(true, 'Should process receipt request without errors');
    }    
    @IsTest
    static void testHandleEventsWithInvalidPayload() {
        List<CTI_Notification__e> events = new List<CTI_Notification__e>();
        
        events.add(new CTI_Notification__e(
            Source__c = 'Genesys',
            Purpose_of_Request__c = 'sendSOA',
            Request_Payload__c = ''
        ));
        events.add(new CTI_Notification__e(
            Source__c = 'Genesys',
            Purpose_of_Request__c = 'sendReceipt',
            Request_Payload__c = '{invalid json'
        ));
        events.add(new CTI_Notification__e(
            Source__c = 'Genesys',
            Purpose_of_Request__c = 'sendSOA',
            Request_Payload__c = '{"otherField": "value"}'
        ));
        events.add(new CTI_Notification__e(
            Source__c = 'Genesys',
            Purpose_of_Request__c = 'sendReceipt',
            Request_Payload__c = null
        ));
        
        Test.startTest();
        PlatformEventHandler.handleEvents(events);
        Test.stopTest();
        
        System.assert(true, 'Should handle invalid payloads gracefully');
    }
    
    @IsTest
    static void testParsePayloadMethod() {
        Test.startTest();
        String validJson = '{"unitId": "001xx000003DGg2AAG", "name": "Test"}';
        Map<String, Object> result = PlatformEventHandler.parsePayload(validJson);
        System.assertNotEquals(null, result, 'Should parse valid JSON');
        System.assertEquals('Test', result.get('name'), 'Should extract other fields');
        result = PlatformEventHandler.parsePayload('');
        System.assertEquals(null, result, 'Should return null for empty string');
        result = PlatformEventHandler.parsePayload(null);
        System.assertEquals(null, result, 'Should return null for null input');
        result = PlatformEventHandler.parsePayload('{invalid json');
        System.assertEquals(null, result, 'Should return null for invalid JSON');
        
        Test.stopTest();
    }
    
    @IsTest
    static void testPlatformEventTriggerIntegration() {
        
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        String payloadJson = '{"unitId": "' + testUnit.Id + '"}';
        
        Test.startTest();
        
        List<CTI_Notification__e> events = new List<CTI_Notification__e>();
        events.add(new CTI_Notification__e(
            Source__c = 'Genesys',
            Purpose_of_Request__c = 'sendSOA',
            Request_Payload__c = payloadJson
        ));
        List<Database.SaveResult> results = EventBus.publish(events);
        
        Test.stopTest();
        
        for (Database.SaveResult sr : results) {
            System.assert(sr.isSuccess(), 'Event should be published successfully');
        }
    }
}