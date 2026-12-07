@isTest
public class docusignServiceHandlerBatchTest {
    
    @isTest
    static void testBatchExecutesAndVoidsEnvelopes() {
        
        Account acct = new Account(Name = 'Test Account');
        insert acct;
        Sales_Booking__c sb = new Sales_Booking__c(Deal_Status__c = 'URF Time Out');
        insert sb;
        
        Customer_Unit__c cu = new Customer_Unit__c (
            Name = 'Test Unit',
            Account__c = acct.Id,
            Sales_Booking__c = sb.Id
        );
        insert cu;
        
        
        dfsle__Envelope__c env = new dfsle__Envelope__c (dfsle__DocuSignId__c = '123e4567-e89b-12d3-a456-426614174000');
        insert env;
        dfsle__EnvelopeStatus__c envStatus = new dfsle__EnvelopeStatus__c (Customer_Unit__c = cu.Id, dfsle__Status__c = 'Sent', Docusign_Envelope__c = env.Id);
        insert envStatus;
        
        Test.startTest();
        Set<Id> customerUnitId = new Set<Id> ();
		List<Customer_Unit__c> customerUnit = [SELECT Id, Name FROM Customer_Unit__c WHERE Id =:cu.Id];
        customerUnitId.add(customerUnit[0].Id);
        docuSignServiceHandlerBatch batch = new docuSignServiceHandlerBatch(customerUnitId);
        Database.executeBatch(batch, 1);
        Test.stopTest();
    }
    // Wrap in startTest/stopTest to handle future method
    // 
    @isTest
    static void docuSignServiceHandlerScheduler() {
        Test.startTest();
            docuSignServiceHandlerScheduler scheduler = new docuSignServiceHandlerScheduler();
            String jobId = System.schedule('Test docuSignServiceHandlerScheduler Job', '0 0 2 * * ?', scheduler);
        Test.stopTest();
    }

    @isTest
    static void testDocusignServiceHandlerBatch () {
        Account acct = new Account(Name = 'Test Account');
        insert acct;
        Sales_Booking__c sb = new Sales_Booking__c(Deal_Status__c = 'URF Time Out');
        insert sb;
        
        Customer_Unit__c cu = new Customer_Unit__c (
            Name = 'Test Unit',
            Account__c = acct.Id,
            Sales_Booking__c = sb.Id
        );
        insert cu;
        
        
        dfsle__Envelope__c env = new dfsle__Envelope__c (dfsle__DocuSignId__c = '123e4567-e89b-12d3-a456-426614174000');
        insert env;
        dfsle__EnvelopeStatus__c envStatus = new dfsle__EnvelopeStatus__c (Customer_Unit__c = cu.Id, dfsle__Status__c = 'Sent', Docusign_Envelope__c = env.Id);
        insert envStatus;

        Test.StartTest();
        Set<Id> customerUnitid = new Set<Id> {cu.Id};
            docuSignServiceHandlerBatch batch = new docuSignServiceHandlerBatch(customerUnitid);
            Database.executeBatch(batch, 1);
        Test.Stoptest();

    }
}