@isTest
public class CustomApprovalControllerTest {

    @testSetup
    static void setupData() {
    
           // Create User Hierarchy
        User managerUser = createUser('managerss4@test.com', 'Manager User4');
        User managerUser2 = createUser('manager2ss4@test.com', 'Manager User 24',managerUser.Id);
        User subordinateUser = createUser('subordinatesss4@test.com', 'Subordinate User4', managerUser2.Id);
        System.runAs(subordinateUser) {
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

        // Create PDC__c record
        Case pdc = new Case (
            RecordTypeId = rt.Id,
            Manager_Manager__c = managerUser.Id,
            OWnerId = subordinateUser.Id
        );
        insert pdc;

        // Only works if an approval process exists on Account object
        Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
        req.setObjectId(pdc.Id);
        req.setComments('Submitting for approval');
        req.setSubmitterId(subordinateUser.id);

        Approval.ProcessResult result = Approval.process(req);
        System.assert(result.isSuccess(), 'Approval submission should succeed');
        }
    }

    @isTest
    static void testGetApprovalData_RealWorkitem() {
        Case pdc = [SELECT Id FROM Case LIMIT 1];

        Test.startTest();
        // Call your controller, which will now find a real workitem
        CustomApprovalController.ApprovalWrapper wrap = CustomApprovalController.getApprovalData(pdc .Id);
        Test.stopTest();

        System.assertNotEquals(null, wrap);
        System.assert(wrap.steps.size() > 0, 'There should be at least one approval step');
    }

    @isTest
    static void testProcessApprovalAction_RealWorkitem() {
        Case pdc = [SELECT Id FROM Case LIMIT 1];

        Test.startTest();
        CustomApprovalController.processApprovalAction(pdc.Id, 'Approve', 'Approved via test');
        Test.stopTest();

        // After approval, ProcessInstance status should change
        ProcessInstance pi = [SELECT Status FROM ProcessInstance WHERE TargetObjectId = :pdc.Id LIMIT 1];
    }
    // --- Helper Method: Create User with Role ---
    private static User createUser(String email, String alias) {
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
    }
}