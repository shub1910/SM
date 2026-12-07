@IsTest
public class SendReceiptPdfEmailInvocableTest {

    @testSetup
    static void setupData() {

        Account acc = new Account(
            Name = 'Test Business Account',
            Email_Address__c = 'test@samanadev.com'
        );
        insert acc;

        Contact con = new Contact(
            LastName = 'Test',
            Email = 'test@samanadev.com',
            AccountId = acc.Id
        );
        insert con;
        
        Sales_Booking__c booking = new Sales_Booking__c(
            City__c = 'Dubai'
        );
        insert booking;

        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Test Customer Unit',
            Account__c = acc.Id,
            Sales_Booking__c = booking.Id
        );
        insert cu;
       
     

        List<Receipt__c> receipts = new List<Receipt__c>();
        for (Integer i = 0; i < 3; i++) {
            receipts.add(new Receipt__c(
                Customer_Unit__c = cu.Id,
                Sales_Booking__c = booking.Id
            ));
        }
        insert receipts;
    }

    @IsTest
    static void testSendReceiptPdfs_success() {

        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        List<Receipt__c> receipts = [SELECT Id FROM Receipt__c LIMIT 3];

        SendReceiptPdfEmailInvocable.FlowInput input = new SendReceiptPdfEmailInvocable.FlowInput();
        input.customerUnitId = cu.Id;
        input.receiptIds = new List<Id>();

        for (Receipt__c r : receipts) {
            input.receiptIds.add(r.Id);
        }

        Test.startTest();
        SendReceiptPdfEmailInvocable.sendReceiptPdfs(
            new List<SendReceiptPdfEmailInvocable.FlowInput>{ input }
        );
        Test.stopTest();

        // EmailMessage created
        List<EmailMessage> emails = [SELECT Id, Customer_Unit__c FROM EmailMessage WHERE Customer_Unit__c = :cu.Id
        ];
        System.assertEquals(1, emails.size());

        // PDFs stored
        List<ContentVersion> cvs = [SELECT Id FROM ContentVersion WHERE Title LIKE 'Receipt_%'];
        System.assertEquals(receipts.size(), cvs.size());

        // PDFs linked to EmailMessage
        List<ContentDocumentLink> links = [SELECT Id FROM ContentDocumentLink WHERE LinkedEntityId = :emails[0].Id];
        System.assertEquals(receipts.size(), links.size());
    }
}