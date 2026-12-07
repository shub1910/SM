@isTest
public class CreateDdsMandateControllerTest {
    @TestSetup
    static void setupData() {
        // Create basic data needed
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        Customer_Unit__c cu = new Customer_Unit__c();
        cu.Sales_Booking__c = sb.Id;
        insert cu;
        
        ContentVersion cv = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDocument.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true
        );
        insert cv;
    }
    
    @isTest
    static void testSaveSchedule() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        ContentVersion cv = [SELECT ContentDocumentId FROM ContentVersion LIMIT 1];
        
        Test.startTest();
        CreateDdsMandateController.saveSchedule(
            cu.Id, 
            Date.today(), 
            Date.today().addDays(30), 
            'DP', 
            'Fully Secured DDS', 
            'OrigRef123', 
            'OrigId456', 
            new List<Id>{cv.ContentDocumentId}
        );
        Test.stopTest();
        
        // Asserts
        List<DDS_Mandate__c> mandates = [SELECT Id, Sales_Booking__c, Customer_Unit__c, Type__c, Originators_Reference_Number__c FROM DDS_Mandate__c];
        System.assertEquals(1, mandates.size());
        System.assertEquals('DP', mandates[0].Type__c);
        
        Sales_Booking__c sb = [SELECT DDS_Secure_Type__c FROM Sales_Booking__c LIMIT 1];
        System.assertEquals('Fully Secured DDS', sb.DDS_Secure_Type__c);
        
        List<ContentDocumentLink> cdls = [SELECT Id, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId = :mandates[0].Id];
        System.assertEquals(1, cdls.size());
    }

    @isTest
    static void testSaveSchedule_Exception_NoDocument() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        try {
            CreateDdsMandateController.saveSchedule(
                cu.Id, 
                Date.today(), 
                Date.today().addDays(30), 
                'DP', 
                'Fully Secured DDS', 
                'OrigRef123', 
                'OrigId456', 
                new List<Id>() // Empty list
            );
            System.assert(false, 'Exception should have been thrown');
        } catch (Exception e) {
            System.assert(e.getTypeName() == 'System.AuraHandledException', 'Expected AuraHandledException');
        }
        Test.stopTest();
    }
}