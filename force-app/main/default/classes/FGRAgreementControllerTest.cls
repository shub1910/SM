@isTest
public class FGRAgreementControllerTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount = new Account(Name = 'Test Account', Email_Address__c = 'FGRAgreement@yopmail.com');
        insert testAccount;
        
        // Create test Sales Booking
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(Account__c = testAccount.Id);
        insert testSalesBooking;
        
        // Create test Customer Units
        Customer_Unit__c existingCU = new Customer_Unit__c(Name = 'Existing CU', Sales_Booking__c = testSalesBooking.Id, Account__c = testAccount.Id);
        insert existingCU;
        
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Sales_Booking__c = testSalesBooking.Id,
            Account__c = testAccount.Id,
            Customer_Unit__c = existingCU.Id
        );
        INSERT fgr;
        
        // Create Buyer
        Buyer__c buyer = new Buyer__c(
            First_Name__c = 'John',
            Last_Name__c = 'Doe',
            Email__c = 'john.doe@test.com',
            Mobile__c = '501234567',
            Primary_Party__c = true,
            Sales_Booking__c = testSalesBooking.Id,
            Buyer_Type__c = 'Individual',
            Nationality__c = 'Afghanistan',
            Passport_Number__c = 'P123456',
            Passport_Expiry_Date__c = Date.today().addYears(5),
            status__c = 'Active'
        );
        insert buyer;
        
        Buyer__c buyer2 = new Buyer__c(
            First_Name__c = 'John2',
            Last_Name__c = 'Doe',
            Email__c = 'john.doe@test2.com',
            Mobile__c = '891234567',
            Primary_Party__c = true,
            Sales_Booking__c = testSalesBooking.Id,
            Buyer_Type__c = 'Individual',
            Nationality__c = 'Afghanistan',
            Passport_Number__c = 'Q123456',
            Passport_Expiry_Date__c = Date.today().addYears(5),
            status__c = 'Active'
        );
        insert buyer2;
        
        Buyer__c buyer3 = new Buyer__c(
            First_Name__c = 'John3',
            Last_Name__c = 'Doe',
            Email__c = 'john.doe@test2.com',
            Mobile__c = '501234567',
            Primary_Party__c = true,
            Sales_Booking__c = testSalesBooking.Id,
            Buyer_Type__c = 'Individual',
            Nationality__c = 'Afghanistan',
            Passport_Number__c = 'R123456',
            Passport_Expiry_Date__c = Date.today().addYears(5),
            status__c = 'Active'
        );
        insert buyer3;
        
        // Create Content Version for Agency Agreement
        ContentVersion cv = new ContentVersion(
            Title = 'FGR_Agreement',
            PathOnClient = 'FGR_Agreement.pdf',
            VersionData = Blob.valueOf('Test FGR Content'),
            IsMajorVersion = true,
            Document_Type__c = 'FGR Agreement'
        );
        insert cv;
        
        // Get Content Document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create Content Document Link
        ContentDocumentLink cdl = new ContentDocumentLink(
            LinkedEntityId = fgr.Id,
            ContentDocumentId = conDocId,
            ShareType = 'V'
        );
        insert cdl;
    }
    
     // Test to verify sending document for signature
    @isTest
    static void testStandradMethod() {
        
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id FROM Fixed_Guaranteed_Returns__c limit 1];
        PageReference pageRef = Page.FGR_ROI;
        pageRef.getParameters().put('Id', fgr.Id);
        Test.setCurrentPage(pageRef);
        
        ApexPages.StandardController sc = new ApexPages.StandardController(fgr);
        FGRAgreementController testAccPlan = new FGRAgreementController(sc);
    }
}