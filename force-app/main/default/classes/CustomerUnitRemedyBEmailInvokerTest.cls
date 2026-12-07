@IsTest
private class CustomerUnitRemedyBEmailInvokerTest {

    @TestSetup
    static void setupData() {
         Account acc = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@example.com'
        );
        insert acc;

        Project__c project = new Project__c(
            Name = 'Test Project',
            Completion__c = 50
        );
        insert project;

        Sales_Booking__c booking = new Sales_Booking__c(
            Deal_Submission_Date__c = Date.today().addDays(-10)
        );
        insert booking;

        Customer_Unit__c unit = new Customer_Unit__c(
            Name = 'Unit-A',
            Account__c = acc.Id,
            Project__c = project.Id,
            Sales_Booking__c = booking.Id,
            Sent__c = false
        );
        insert unit;
          // Insert Buyer (so email logic is triggered)
        Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = booking.Id,
            Email__c = 'buyer@example.com'
        );
        insert buyer;
        
         Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = unit.Id
        );
        insert tn;
 // Insert content version with required Document_Type__c
        ContentVersion cv = new ContentVersion(
            Title = 'Default Notice',
            PathOnClient = 'Default Notice.pdf',
            VersionData = Blob.valueOf('Test File'),
            IsMajorVersion = true,
            Document_Type__c = 'Default Notice'
        );
        insert cv;

        Id contentDocId = [
            SELECT ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :cv.Id
        ].ContentDocumentId;

        insert new ContentDocumentLink(
            ContentDocumentId = contentDocId,
            LinkedEntityId = unit.Id,
            ShareType = 'V'
        );
      
    }

    @IsTest
    static void testInvokeDLDNoticeBatch_Success() {
        // Get the test Customer Unit created in setup
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        // Invoke method
        Test.startTest();
        String result = CustomerUnitRemedyCategoryBEmailInvoker.invokeRemedyNoticeBatch(cu.Id);
        Test.stopTest();

    }
    
    
    @IsTest
    static void testInvokeDLDNoticeBatch_AlreadySent() {
        // Get the test Customer Unit created in setup
        Customer_Unit__c cuSent = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        cuSent.Remedy_Notice_Sent_Category_B__c = true;
        update cuSent;
        
        Test.startTest();
        String result = CustomerUnitRemedyCategoryBEmailInvoker.invokeRemedyNoticeBatch(cuSent.Id);
        Test.stopTest();
 
       
    }
    
    @IsTest
    static void testInvokeDLDNoticeBatch_NullId() {
        Test.startTest();
        String result = CustomerUnitRemedyCategoryBEmailInvoker.invokeRemedyNoticeBatch(null);
        Test.stopTest();
 
       
    }
    
        @IsTest
static void testRemedyAlreadySentTer() {
    
    Buyer__c b = [SELECT Id FROM Buyer__c LIMIT 1];
    b.Email__c = 'buyer@test.com';
    update b;

    Termination_Notices__c cu = [
        SELECT Id
        FROM Termination_Notices__c
        LIMIT 1
    ];
    

    String result =
        CustomerUnitRemedyCategoryBEmailInvoker.invokeRemedyNoticeBatch(cu.Id);

    
}
    
     @IsTest
    static void testTerminationNoticeWithoutCustomerUnit() {

        Termination_Notices__c tn = new Termination_Notices__c();
        insert tn;

        String result =
            CustomerUnitRemedyCategoryBEmailInvoker.invokeRemedyNoticeBatch(tn.Id);

      
    }

}