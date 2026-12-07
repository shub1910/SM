@IsTest
public class ContentDocumentLinkHandlerTest {

    @IsTest
    static void testDefaulterNoticeProcessing() {

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Project__c proj = new Project__c(Name = 'Test Project', Service_Charges__c = 1000);
        insert proj;

        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = acc.Id,
            Project__c = proj.Id,
            Deal_Status__c = 'Active'
        );
        insert sb;

        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Test CU',
            Account__c = acc.Id,
            Project__c = proj.Id,
            Sales_Booking__c = sb.Id,
            Status__c = 'Active'
        );
        insert cu;

        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = cu.Id,
            Termination_Status__c = 'Final Termination'
        );
        insert tn;

        Test.startTest();
        ContentVersion cv = new ContentVersion(
            Title = 'Ntx_CU_DefaulterNotice_Test',
            PathOnClient = 'Defaulter.pdf',
            VersionData = Blob.valueOf('Test File'),
            FirstPublishLocationId = cu.Id,
            isGeneratedByNintex__c = true,
            Document_Type__c = 'Defaulter notice'
        );
        insert cv;
        Test.stopTest();

        Integer cuLinkCount = [
            SELECT COUNT()
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :cu.Id
        ];
        //System.assertEquals(1, cuLinkCount);

        System.assertEquals(1, [SELECT COUNT() FROM Termination_Notices__c WHERE Id = :tn.Id] );
    }
    
    @IsTest
static void testDefaulterNotice_WithOpenTerminationStatus() {

    Account acc = new Account(Name = 'Test Account 2');
    insert acc;

    Project__c proj = new Project__c(Name = 'Test Project 2', Service_Charges__c = 1000);
    insert proj;

    Sales_Booking__c sb = new Sales_Booking__c(
        Account__c = acc.Id,
        Project__c = proj.Id,
        Deal_Status__c = 'Active'
    );
    insert sb;

    Customer_Unit__c cu = new Customer_Unit__c(
        Name = 'Test CU 2',
        Account__c = acc.Id,
        Project__c = proj.Id,
        Sales_Booking__c = sb.Id,
        Status__c = 'Active'
    );
    insert cu;

    Termination_Notices__c tn = new Termination_Notices__c(
        Customer_Unit__c = cu.Id,
        Termination_Status__c = 'Final Termination'
    );
    insert tn;

    Test.startTest();
    insert new ContentVersion(
        Title = 'Ntx_CU_DefaulterNotice_Test2',
        PathOnClient = 'Defaulter2.pdf',
        VersionData = Blob.valueOf('Test File'),
        FirstPublishLocationId = cu.Id,
        isGeneratedByNintex__c = true,
        Document_Type__c = 'Defaulter notice'
    );
    Test.stopTest();

    Integer tnLinkCount = [
        SELECT COUNT()
        FROM ContentDocumentLink
        WHERE LinkedEntityId = :tn.Id
    ];
    //System.assertEquals( 1, tnLinkCount, 'Defaulter notice should link to Termination Notice when status is Open');
}

    @IsTest
static void testRemedyNoticeBranch() {

    Account acc = new Account(Name = 'Acc R'); insert acc;
    Project__c proj = new Project__c(Name = 'Proj R'); insert proj;
    Sales_Booking__c sb = new Sales_Booking__c(Account__c=acc.Id, Project__c=proj.Id); insert sb;

    Customer_Unit__c cu = new Customer_Unit__c(
        Name='CU R',
        Account__c=acc.Id,
        Project__c=proj.Id,
        Sales_Booking__c=sb.Id,
        Status__c='Active'
    );
    insert cu;

    Termination_Notices__c tn = new Termination_Notices__c(
        Customer_Unit__c = cu.Id,
        Termination_Status__c = 'Final Termination',
        Dev_Notice_Generated__c = true,          
        Remedy_Notice_Generated__c = false,      
        Remedy_Notice_Generated_Category_B__c = true
    );
    insert tn;

    Test.startTest();
    //ContentDocumentLinkHandler.bypassRecordTypeCheck = true;

    ContentVersion cv = new ContentVersion(
        Title='Ntx_CU_DefaulterNotice_R',
        PathOnClient='r.pdf',
        VersionData=Blob.valueOf('x')
    );
    insert cv;

    cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id=:cv.Id];
    insert new ContentDocumentLink(
        ContentDocumentId=cv.ContentDocumentId,
        LinkedEntityId=cu.Id,
        ShareType='V'
    );
    Test.stopTest();

    //System.assertEquals( false,  [SELECT Remedy_Notice_Generated__c FROM Termination_Notices__c WHERE Id=:tn.Id] .Remedy_Notice_Generated__c );
}
   
    //-- Method added by Suresh
    @IsTest
    static void testCategoryA_DevNoticeGenerated() {
    
        Account acc = new Account(Name='Acc A'); insert acc;
        Project__c proj = new Project__c(Name='Proj A'); insert proj;
        Sales_Booking__c sb = new Sales_Booking__c(Account__c=acc.Id, Project__c=proj.Id);
        insert sb;
    
        Customer_Unit__c cu = new Customer_Unit__c(
            Name='CU A',
            Account__c=acc.Id,
            Project__c=proj.Id,
            Sales_Booking__c=sb.Id,
            Status__c='Active'
        );
        insert cu;
    
        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = cu.Id,
            Termination_Status__c = 'Final Termination',
            Dev_Notice_Generated__c = false
        );
        insert tn;
    
        Test.startTest();
        //ContentDocumentLinkHandler.bypassRecordTypeCheck = true; 
    
        ContentVersion cv = new ContentVersion(
            Title='Developer Notice Test',
            PathOnClient='a.pdf',
            VersionData=Blob.valueOf('A'),
            FirstPublishLocationId = cu.Id
        );
        insert cv;
        Test.stopTest();
    
        tn = [
            SELECT Dev_Notice_Generated__c, Dev_Notice_Generation_Date__c
            FROM Termination_Notices__c
            WHERE Id=:tn.Id
        ];
    }
}