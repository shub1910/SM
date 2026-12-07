@IsTest
public class TerminationNotificationSendTest {

    /* =========================================================
       Test Setup
       ========================================================= */
    @testSetup
    static void setupData() {

        Account acc = new Account(Name = 'Test Account', Email_Address__c = 'testacc@example.com');
        insert acc;

        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;

        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = acc.Id,
            Project__c = proj.Id,
            Deal_Status__c = 'Sold'
        );
        insert sb;

        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'CU-1',
            Account__c = acc.Id,
            Project__c = proj.Id,
            Sales_Booking__c = sb.Id,
            Outstanding_Installment_Amount__c = 15000
        );
        insert cu;
        
          Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Email__c = 'buyer@example.com',
              Status__c = 'Active',
              Account__c = acc.Id
        );
        insert buyer;

        Id categoryARTId =
            Schema.SObjectType.Termination_Schema__c
                .getRecordTypeInfosByDeveloperName()
                .get('Category_A')
                .getRecordTypeId();

        Termination_Schema__c schemaA = new Termination_Schema__c(
            Name = 'Schema A',
            RecordTypeId = categoryARTId
        );
        insert schemaA;

        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = cu.Id,
            Termination_Schema__c = schemaA.Id,
            Developer_Notice_Sent_to_Customer__c = false
        );
        insert tn;
    }

    /* =========================================================
       getCustomerUnits
       ========================================================= */
    @IsTest
    static void testGetCustomerUnits() {

        Test.startTest();
        List<Termination_Notices__c> result =
            TerminationNotificationSendController.getCustomerUnits();
        Test.stopTest();

       
    }

    /* =========================================================
       uploadFile
       ========================================================= */
  
  	@IsTest
    static void testUploadFile() {
    
        Termination_Notices__c tn =
            [SELECT Id, Customer_Unit__c FROM Termination_Notices__c LIMIT 1];
    
        String base64Data =
            EncodingUtil.base64Encode(Blob.valueOf('Test File'));
    
        Test.startTest();
        TerminationNotificationSendController.uploadFile(
            base64Data,
            'test.pdf',
            tn.Id,
            'Defaulter Notice'
        );
        Test.stopTest();
    
        Integer linkCount = [
            SELECT COUNT()
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :tn.Customer_Unit__c
        ];
    
       
    }


    /* =========================================================
       runBatch
       ========================================================= */
    @IsTest
    static void testRunBatch() {

        Termination_Notices__c tn =
            [SELECT Id FROM Termination_Notices__c LIMIT 1];

        Test.startTest();
        TerminationNotificationSendController.runBatch(
            new List<Id>{ tn.Id }
        );
        Test.stopTest();

     
    }
}