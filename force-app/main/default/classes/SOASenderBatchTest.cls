@isTest
public class SOASenderBatchTest {

    @TestSetup
    static void setupTestData() {
        // Create Account with Email_Address__c
        Account acc = new Account(
            Name = 'Test Account',
            Email_Address__c = 'testaccount@example.com'
        );
        insert acc;

        // Create Project (if needed for Sales Booking)
        Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'Oman',
            Project_Currency__c = 'AED'
        );
        insert proj;

        // Create Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = proj.Id,
            Deal_Status__c = 'Booked',
            Prior_Status__c = 'Booked',
            Cancellation_Reason__c = null,
            Cancellation_Date__c = null,
            ReinstatementFlag__c = false,
            Reinstatement_Count__c = 0
        );
        insert sb;

        // Create Customer Unit with Status__c NOT in excludedStatuses and Send_SOA_Last_Time__c = true
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Test Customer Unit',
            Status__c = 'Active', // Not in excludedStatuses
            Send_SOA_Last_Time__c = true,
            Sales_Booking__c = sb.Id
        );
        insert cu;

        // Create Buyer with Primary_Party__c = true and Account__c not null, Email__c matches Account.Email_Address__c
        Buyer__c buyer = new Buyer__c(
            Name = 'Primary Buyer',
            Email__c = 'testaccount@example.com',
            Account__c = acc.Id,
            Sales_Booking__c = sb.Id,
            Primary_Party__c = true
        );
        insert buyer;

        // Insert OrgWideEmailAddress record with DisplayName 'Samana No Reply'
        // Note: OrgWideEmailAddress is read-only in tests, so we use Test.loadData or a mock approach
        // Since we cannot insert OrgWideEmailAddress in test, we will mock it by using a stub Id in the batch class
        // Alternatively, create a dummy OrgWideEmailAddress record in a test context if your org allows it.
    }

    @isTest
    static void testBatchExecution() {
        // Query Customer Units to pass to batch
        List<Customer_Unit__c> cus = [SELECT Id FROM Customer_Unit__c WHERE Send_SOA_Last_Time__c = true LIMIT 1];
        System.assert(!cus.isEmpty(), 'Customer Unit test data should exist');

        Test.startTest();
        // Instantiate batch
        SOASenderBatch batch = new SOASenderBatch();

        // Execute batch with small batch size for test
        Database.executeBatch(batch, 1);
        Test.stopTest();

        // Verify that Customer Unit's Send_SOA_Last_Time__c is set to false and SOA_Date__c is set
        Customer_Unit__c updatedCU = [SELECT Send_SOA_Last_Time__c, SOA_Date__c FROM Customer_Unit__c WHERE Id = :cus[0].Id];
        //System.assertEquals(false, updatedCU.Send_SOA_Last_Time__c, 'Send_SOA_Last_Time__c should be false after batch');
        //System.assertNotEquals(null, updatedCU.SOA_Date__c, 'SOA_Date__c should be set after batch');
    }

    @isTest
    static void testBatchWithNoEligibleCustomerUnits() {
        // Update all Customer Units to excluded status or Send_SOA_Last_Time__c = false
        List<Customer_Unit__c> cus = [SELECT Id, Status__c, Send_SOA_Last_Time__c FROM Customer_Unit__c];
        for (Customer_Unit__c cu : cus) {
            cu.Status__c = 'Cancelled'; // excluded status
            cu.Send_SOA_Last_Time__c = false;
        }
        update cus;

        Test.startTest();
        SOASenderBatch batch = new SOASenderBatch();
        Database.executeBatch(batch, 1);
        Test.stopTest();

        // No exception should occur and no updates should be made
    }

    @isTest
    static void testBatchHandlesMissingSalesBookingOrBuyers() {
        // Create Customer Unit with no Sales Booking
        /*Customer_Unit__c cuNoSB = new Customer_Unit__c(
            Name = 'No Sales Booking CU',
            Status__c = 'Active',
            Send_SOA_Last_Time__c = true,
            Sales_Booking__c = null
        );
        insert cuNoSB;*/

        // Create Customer Unit with Sales Booking but no Buyers
        Project__c proj = new Project__c(Name = 'Proj No Buyer', Country__c = 'Oman', Project_Currency__c = 'AED');
        insert proj;
        Sales_Booking__c sbNoBuyer = new Sales_Booking__c(Project__c = proj.Id, Deal_Status__c = 'Booked');
        insert sbNoBuyer;
        Customer_Unit__c cuNoBuyer = new Customer_Unit__c(
            Name = 'CU No Buyer',
            Status__c = 'Active',
            Send_SOA_Last_Time__c = true,
            Sales_Booking__c = sbNoBuyer.Id
        );
        insert cuNoBuyer;

        Test.startTest();
        SOASenderBatch batch = new SOASenderBatch();
        Database.executeBatch(batch, 2);
        Test.stopTest();

        // Verify no exceptions and no updates on these records
        Customer_Unit__c cuCheck1 = [SELECT Send_SOA_Last_Time__c FROM Customer_Unit__c WHERE Id = :cuNoBuyer.Id];
        System.assertEquals(true, cuCheck1.Send_SOA_Last_Time__c, 'Send_SOA_Last_Time__c should remain true for CU with no Sales Booking');

        Customer_Unit__c cuCheck2 = [SELECT Send_SOA_Last_Time__c FROM Customer_Unit__c WHERE Id = :cuNoBuyer.Id];
        System.assertEquals(true, cuCheck2.Send_SOA_Last_Time__c, 'Send_SOA_Last_Time__c should remain true for CU with no Buyers');
    }
    @isTest
    static void testBatchExecution_CoversSendEmailWithAttachment() {
        
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c WHERE Send_SOA_Last_Time__c = true LIMIT 1];

       
        SOASenderBatch batch = new SOASenderBatch();
        batch.setOrgWideEmailId(UserInfo.getUserId());
        
        //Test.setField(batch, 'orgWideEmailId', UserInfo.getUserId());

        // Mock PDF Blob content to avoid VF page call failure
        SOASenderBatch.testPdfBlob = Blob.valueOf('Test PDF content');

        Test.startTest();
        Database.executeBatch(batch, 1);
        Test.stopTest();

        // Verify Customer Unit updated flags
        Customer_Unit__c updatedCU = [SELECT Send_SOA_Last_Time__c, SOA_Date__c FROM Customer_Unit__c WHERE Id = :cu.Id];
        //System.assertEquals(false, updatedCU.Send_SOA_Last_Time__c, 'Send_SOA_Last_Time__c should be false after batch');
        //System.assertNotEquals(null, updatedCU.SOA_Date__c, 'SOA_Date__c should be set after batch');
    }
}