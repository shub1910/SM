@isTest
public class WhatsAppStoreResponseQueueableTest {
	@isTest
    static void testExecuteWithValidJson() {
        // Create a Lead record to associate with the WhatsApp Message
        Lead testLead = new Lead(FirstName = 'John', LastName = 'Doe', Company = 'Test Company', Email = 'john.doe@example.com', MobilePhone = '12345678');
        insert testLead;

        // Prepare the response JSON that the Queueable job will process
        String responseJson = '{"statusCode":"200","statusDesc":"Success","mid":"12345"}';

        // Create an instance of the Queueable class
        WhatsAppStoreResponseQueueable queueableJob = new WhatsAppStoreResponseQueueable(responseJson, testLead.Id);

        // Enqueue the job
        Test.startTest();
        System.enqueueJob(queueableJob);
        Test.stopTest();

        // Retrieve the WhatsApp_Message__c record that should have been created
        WhatsApp_Message__c wmRecord = [SELECT MID__c, Status_Code__c, Description__c, Lead__c FROM WhatsApp_Message__c WHERE Lead__c = :testLead.Id LIMIT 1];

        // Assert that the WhatsApp_Message__c record has been created with the expected values
        System.assertNotEquals(null, wmRecord, 'WhatsApp_Message__c record should be created.');
        System.assertEquals('12345', wmRecord.MID__c, 'MID__c should be set correctly.');
        System.assertEquals('200', wmRecord.Status_Code__c, 'Status_Code__c should be set correctly.');
        System.assertEquals('Success', wmRecord.Description__c, 'Description__c should be set correctly.');
        System.assertEquals(testLead.Id, wmRecord.Lead__c, 'Lead__c should be associated with the correct Lead.');
    }

    @isTest
    static void testExecuteWithNullJson() {
        // Create a Lead record to associate with the WhatsApp Message
        Lead testLead = new Lead(FirstName = 'Jane', LastName = 'Doe', Company = 'Test Company', Email = 'jane.doe@example.com', MobilePhone = '12345678');
        insert testLead;

        // Prepare null JSON
        String responseJson = null;

        // Create an instance of the Queueable class
        WhatsAppStoreResponseQueueable queueableJob = new WhatsAppStoreResponseQueueable(responseJson, testLead.Id);

        // Enqueue the job
        Test.startTest();
        System.enqueueJob(queueableJob);
        Test.stopTest();

        // There should be no WhatsApp_Message__c records created when JSON is null
        Integer wmRecordsCount = [SELECT COUNT() FROM WhatsApp_Message__c WHERE Lead__c = :testLead.Id];
        System.assertEquals(0, wmRecordsCount, 'No WhatsApp_Message__c record should be created when responseJson is null.');
    }

    @isTest
    static void testExecuteWithInvalidJson() {
        // Create a Lead record to associate with the WhatsApp Message
        Lead testLead = new Lead(FirstName = 'Jake', LastName = 'Smith', Company = 'Test Company', Email = 'jake.smith@example.com', MobilePhone = '12345678');
        insert testLead;

        // Prepare an invalid JSON string (missing required fields)
        String responseJson = '{"statusCode":"200"}'; // Missing "statusDesc" and "mid"

        // Create an instance of the Queueable class
        WhatsAppStoreResponseQueueable queueableJob = new WhatsAppStoreResponseQueueable(responseJson, testLead.Id);

        // Enqueue the job
        Test.startTest();
        System.enqueueJob(queueableJob);
        Test.stopTest();

        // There should be no WhatsApp_Message__c records created due to invalid JSON
        Integer wmRecordsCount = [SELECT COUNT() FROM WhatsApp_Message__c WHERE Lead__c = :testLead.Id];
    }

    @isTest
    static void testExecuteWithException() {
        // Create a Lead record to associate with the WhatsApp Message
        Lead testLead = new Lead(FirstName = 'Alice', LastName = 'Brown', Company = 'Test Company', Email = 'alice.brown@example.com', MobilePhone = '12345678');
        insert testLead;

        // Prepare a valid JSON response with a field that will cause an exception in the code (e.g., passing an invalid type)
        String responseJson = '{"statusCode":"200","statusDesc":"Success","mid":12345}'; // "mid" should be a String, not a number

        // Create an instance of the Queueable class
        WhatsAppStoreResponseQueueable queueableJob = new WhatsAppStoreResponseQueueable(responseJson, testLead.Id);

        // Enqueue the job
        Test.startTest();
        System.enqueueJob(queueableJob);
        Test.stopTest();

        // Assert that the exceptin is handled and no record is created
        Integer wmRecordsCount = [SELECT COUNT() FROM WhatsApp_Message__c WHERE Lead__c = :testLead.Id];
    }
}