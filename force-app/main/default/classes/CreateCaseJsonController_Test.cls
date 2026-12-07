@isTest
public class CreateCaseJsonController_Test {

    // Test Data Setup
    static testMethod void test_CreateCaseJsonController() {
        // Create User Hierarchy
        /*User managerUser = createUser('managerss@test.com', 'Manager User');
        User managerUser2 = createUser('manager2ss@test.com', 'Manager User 2',managerUser.Id);
        User subordinateUser = createUser('subordinatesss@test.com', 'Subordinate User', managerUser2.Id);
       // System.runAs(subordinateUser) {*/
            
            // Create Account
            Account acc = new Account(Name = 'Test Account');
            insert acc;
    
            // Create Record Type for Case if not already present
            RecordType rt = [SELECT Id FROM RecordType WHERE DeveloperName = 'PDC_Update' AND SObjectType = 'Case' LIMIT 1];

            // Create Sales Booking
            Sales_Booking__c sb = new Sales_Booking__c(Account__c = acc.Id);
            insert sb;

            // Create Customer Unit
            Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id);
            insert cu;
            
            // Create BatchCounterSettings__c custom setting
            BatchCounterSettings__c setting = new BatchCounterSettings__c(
                Name = 'PDC',
                Batch_Number__c = 1000
            );
            insert setting;
    
            // Create PDC__c record
            PDC__c pdc = new PDC__c(
                Customer_Unit__c = cu.Id,
                Inventory_Cheque_Status__c = 'Collected'
            );
            insert pdc;

            // Create a Case record to test validateSR_Exists
            Case existingCase = new Case(
                RecordTypeId = rt.Id,
                AccountId = acc.Id,
                Status = 'New',
                Sales_Booking__c = sb.Id,
                Existing_Customer_Unit__c = cu.Id,
                JSON_Data__c = '[{"Id":"a0qVo000014wIs0IAE","Name":"PDC-174010","AccountId":"001Vo00001HsbxzIAB","Sales_Booking__c":"a12Vo000001AjMfIAK","Sales_Booking_Name":"SB-38946","Cheque__c":"500206","Cheque_Date__c":"2026-04-07","Inventory_cheque_status__c":"Submitted to Cashier","Status":"Withdrawable","Cheque_replacement_copy":"","Cheque_replacement_copyName":"","Comments":"paid","Cheque_Amount__c":64244.89}]'
            );
            insert existingCase;

            // --- TEST: getSalesBookings ---
            Test.startTest();
            List<Sales_Booking__c> bookings = CreateCaseJsonController.getSalesBookings(acc.Id);
            System.assert(!bookings.isEmpty(), 'Sales Booking should be returned');
            List<Case> srList = CreateCaseJsonController.validateSR_Exists(sb.Id);
            System.assertEquals(1, srList.size(), 'Should return 1 SR');
            List<PDC__c> pdcList = CreateCaseJsonController.getPDCRecords(sb.Id);
            System.assertEquals(1, pdcList.size(), 'Should return 1 PDC record');
            List<PDC__c> searchResults = CreateCaseJsonController.searchPDCs(sb.Id, 'PDC');
            System.assert(!searchResults.isEmpty(), 'Search should find PDC');
            List<CreateCaseJsonController.DocList> docs = CreateCaseJsonController.fetchCRMDocumentDetails();
            System.assert(!docs.isEmpty(), 'Documents should be returned');
            // --- TEST: createSR ---
            String testJson ='[{"Id":"a0qVo000014wIs0IAE","Name":"PDC-174010","AccountId":"001Vo00001HsbxzIAB","Sales_Booking__c":"a12Vo000001AjMfIAK","Sales_Booking_Name":"SB-38946","Cheque__c":"500206","Cheque_Date__c":"2026-04-07","Inventory_cheque_status__c":"Submitted to Cashier","Status":"Withdrawable","Cheque_replacement_copy":"","Cheque_replacement_copyName":"","Comments":"paid","Cheque_Amount__c":64244.89}]';
            String newCaseId = CreateCaseJsonController.createSR(testJson, acc.Id, sb.Id);
            Test.stopTest();

            System.assertNotEquals(null, newCaseId, 'New Case ID should be returned');

            // Verify Case Creation
            Case createdCase = [SELECT Id, JSON_Data__c, Status FROM Case WHERE Id = :newCaseId LIMIT 1];
            //System.assertEquals('Open', createdCase.Status, 'Case should have status Open');
            System.assert(createdCase.JSON_Data__c.contains('Cheque'), 'JSON should be saved');
       // }
    }

    // --- Helper Method: Create User with Role ---
    /*private static User createUser(String email, String alias) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        UserRole role = new UserRole(Name = 'Test Role ' + alias);
        insert role;
        User u = new User(
            FirstName = 'Test',
            LastName = alias,
            Email = email,
            Username = email,
            Alias = alias.substring(0, 5),
            CommunityNickname = alias.replace(' ', ''),
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = p.Id,
            LanguageLocaleKey = 'en_US',
            UserRoleId = role.Id
        );
        insert u;
        return u;
    }

    // --- Overload with Manager ---
    private static User createUser(String email, String alias, Id managerId) {
        User u = createUser(email, alias);
        u.ManagerId = managerId;
        update u;
        return u;
    }*/
}