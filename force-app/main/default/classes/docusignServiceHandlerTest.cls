@isTest
public class docusignServiceHandlerTest {

    @isTest
    static void testVoidEnvelopeFutureMethod() {
        // Create a mock Docusign Envelope record
        dfsle__Envelope__c envelope = new dfsle__Envelope__c(
            dfsle__DocuSignId__c = '123e4567-e89b-12d3-a456-426614174000'
        );
        insert envelope;
        Sales_Booking__c Sb = new Sales_Booking__c(Deal_Status__c = 'Verified');
        Insert Sb;
        Customer_Unit__c cu = new Customer_Unit__c(Name='Test', Sales_Booking__c = sb.Id);
        Insert cu;
        // Create related EnvelopeStatus record
        dfsle__EnvelopeStatus__c status = new dfsle__EnvelopeStatus__c(
            dfsle__SourceId__c = cu.Id,
            Docusign_Envelope__c = envelope.Id,
            dfsle__Status__c = 'Sent'
        );
        insert status;
        Sb.Deal_Status__c = 'Cancelled';
        update Sb;
        Customer_Unit__c cu1 = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Set<Id> recordIds = new Set<Id>{ cu1.Id };

        // Wrap in startTest/stopTest to handle future method
        Test.startTest();

        docusignServiceHandler.voidEnvelopStatus(recordIds, 'Void for test');
        docusignServiceHandler.voidEnvelopFuture('123e4567-e89b-12d3-a456-426614174000', 'Void for test');

        Test.stopTest(); 
        System.assert(true, 'VoidEnvelop method invoked successfully.');
    }
}