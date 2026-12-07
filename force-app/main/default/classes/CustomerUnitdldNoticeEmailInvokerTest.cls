@IsTest
private class CustomerUnitdldNoticeEmailInvokerTest {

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
        
            Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = booking.Id,
            Name = 'Test Buyer',
            Email__c = 'buyer@test.com'
        );
        insert buyer;
        
          Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = unit.Id
        );
        insert tn;

        // -------- Content Document --------
        ContentVersion cv = new ContentVersion(
            Title = 'DLD Termination Notice',
            PathOnClient = 'DLD Termination Notice.pdf',
            VersionData = Blob.valueOf('Test File'),
            IsMajorVersion = true,
            Document_Type__c = 'DLD Termination Notice'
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
        CustomerUnitdldNoticeEmailInvoker.invokeDLDNoticeBatch(cu.Id);

    
}

    @IsTest
    static void testInvokeDLDNoticeBatch_Success() {

        Customer_Unit__c cu = [
            SELECT Id
            FROM Customer_Unit__c
            LIMIT 1
        ];

        Test.startTest();
        String result =
            CustomerUnitdldNoticeEmailInvoker.invokeDLDNoticeBatch(cu.Id);
        Test.stopTest();

        System.assert(
            result.contains('Success'),
            'Expected success message but got: ' + result
        );
    }

    @IsTest
    static void testInvokeDLDNoticeBatch_AlreadySent() {

        Customer_Unit__c cu = [
            SELECT Id, DLD_Notice_Sent__c
            FROM Customer_Unit__c
            LIMIT 1
        ];
        cu.DLD_Notice_Sent__c = true;
        update cu;

        Test.startTest();
        String result =
            CustomerUnitdldNoticeEmailInvoker.invokeDLDNoticeBatch(cu.Id);
        Test.stopTest();

        System.assert(
            result.contains('already been sent'),
            'Expected already sent error.'
        );
    }

    @IsTest
    static void testInvokeDLDNoticeBatch_NullId() {

        Test.startTest();
        String result =
            CustomerUnitdldNoticeEmailInvoker.invokeDLDNoticeBatch(null);
        Test.stopTest();

        System.assert(
            result.contains('Record Id is missing'),
            'Expected missing record Id error.'
        );
    }

  @IsTest
static void testInvokeDLDNoticeBatch_TerminationNotice() {

    Customer_Unit__c cu = [
        SELECT Id
        FROM Customer_Unit__c
        LIMIT 1
    ];

    Termination_Notices__c tn = new Termination_Notices__c(
        Customer_Unit__c = cu.Id
    );
    insert tn;

    ContentVersion cv = new ContentVersion(
        Title = 'DLD Termination Notice',
        PathOnClient = 'DLD Termination Notice.pdf',
        VersionData = Blob.valueOf('Test File'),
        IsMajorVersion = true,
        Document_Type__c = 'DLD Termination Notice'
    );
    insert cv;

    Id contentDocId = [
        SELECT ContentDocumentId
        FROM ContentVersion
        WHERE Id = :cv.Id
    ].ContentDocumentId;

    insert new ContentDocumentLink(
        ContentDocumentId = contentDocId,
        LinkedEntityId = tn.Id,
        ShareType = 'V'
    );

    Test.startTest();
    String result =
        CustomerUnitdldNoticeEmailInvoker.invokeDLDNoticeBatch(tn.Id);
    Test.stopTest();

    System.assert(
        result.contains('Success'),
        'Expected success for Termination Notice, got: ' + result
    );
}

    @IsTest
    static void testInvokeDLDNoticeBatch_UnsupportedObject() {

        Account acc = new Account(Name = 'Unsupported Test');
        insert acc;

        Test.startTest();
        String result =
            CustomerUnitdldNoticeEmailInvoker.invokeDLDNoticeBatch(acc.Id);
        Test.stopTest();

        System.assert(
            result.contains('Unsupported record type'),
            'Expected unsupported record type error.'
        );
    }
}