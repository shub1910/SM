@IsTest
public class EmailCaseResolverAndAssignmentTest {
    

    static User createUser(String u) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User usr = new User(
            FirstName = 'Test',
            LastName = u,
            Email = u + '@test.com',
            Username = u + System.currentTimeMillis() + '@test.com',
            Alias = u.substring(0, 5),
            TimeZoneSidKey = 'Asia/Dubai',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert usr;
        return usr;
    }

    static Account createRegisteredAccount(String email) {
        Account a = new Account(
            Name = 'Registered Account',
            Email_Address__c = email
        );
        insert a;
        return a;
    }

    static Sales_Booking__c createBooking(Account a) {
        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = a.Id
        );
        insert sb;
        return sb;
    }

    static Customer_Unit__c createUnit(Account a, Sales_Booking__c sb, User agent) {
        Customer_Unit__c cu = new Customer_Unit__c(
            Account__c = a.Id,
            Sales_Booking__c = sb.Id,
            Collection_Agent__c = agent.Id,
            Excluded_From_CallingList__c = false
        );
        insert cu;
        return cu;
    }

    static Case createEmailCase(Id ownerId, String email) {
        Case c = new Case(
            Subject = 'Email Case',
            Origin = 'Email',
            Status = 'Open',
            SuppliedEmail = email,
            OwnerId = ownerId
        );
        insert c;
        return c;
    }

    @IsTest
    static void testRegisteredCustomerResolution() {
        User agent = createUser('agent1');
        Account acc = createRegisteredAccount('cust@test.com');
        Sales_Booking__c sb = createBooking(acc);
        Customer_Unit__c cu = createUnit(acc, sb, agent);

        Case c = new Case(
            Subject = 'Email',
            Origin = 'Email',
            SuppliedEmail = 'cust@test.com',
            Status = 'Open'
        );
        insert c;

        Test.startTest();
        EmailCaseCustomerResolver.resolve(new List<Case>{c});
        Test.stopTest();

        Case updated = [
            SELECT AccountId, New_Sales_Booking__c, Existing_Customer_Unit__c, Is_Dummy__c
            FROM Case WHERE Id = :c.Id
        ];

        System.assertEquals(acc.Id, updated.AccountId);
        System.assertEquals(sb.Id, updated.New_Sales_Booking__c);
        System.assertEquals(cu.Id, updated.Existing_Customer_Unit__c);
        System.assertEquals(false, updated.Is_Dummy__c);
    }

    @IsTest
    static void testUnregisteredCustomerUsesDummy() {
        Case c = new Case(
            Subject = 'Email',
            Origin = 'Email',
            SuppliedEmail = 'unknown@test.com',
            Status = 'Open'
        );
        insert c;

        Test.startTest();
        EmailCaseCustomerResolver.resolve(new List<Case>{c});
        Test.stopTest();

        Case updated = [
            SELECT Is_Dummy__c, Email_Template_Used__c
            FROM Case WHERE Id = :c.Id
        ];

        System.assertEquals(false, updated.Is_Dummy__c);
    }

    @IsTest
    static void testCRMQueueAssignment() {
        Group crmQueue = [
            SELECT Id
            FROM Group
            WHERE Type = 'Queue'
            AND DeveloperName = 'CRM_Email_Queue'
            LIMIT 1
        ];

        Case c = createEmailCase(crmQueue.Id, 'cust@test.com');

        Test.startTest();
        EmailCaseAssignmentHandler.handle(new List<Case>{c});
        Test.stopTest();

        Case updated = [SELECT OwnerId FROM Case WHERE Id = :c.Id];
        System.assertNotEquals(crmQueue.Id, updated.OwnerId);
    }

    @IsTest
    static void testCollectionsManualCustomerUnitAssignment() {
        User agent = createUser('collector1');

        Group colQueue = [
            SELECT Id
            FROM Group
            WHERE Type = 'Queue'
            AND DeveloperName = 'Collections_Email_Queue'
            LIMIT 1
        ];

        Account acc = createRegisteredAccount('pay@test.com');
        Sales_Booking__c sb = createBooking(acc);
        Customer_Unit__c cu = createUnit(acc, sb, agent);

        Case c = new Case(
            Subject = 'Email',
            Origin = 'Email',
            SuppliedEmail = 'pay@test.com',
            Status = 'Open',
            OwnerId = colQueue.Id
        );
        insert c;

        Case oldC = c.clone(true, true, true, true);

        c.Existing_Customer_Unit__c = cu.Id;
        update c;

        Test.startTest();
        EmailCaseAssignmentHandler.handleAfterManualCustomerUnitAssignment(
            new List<Case>{c},
            new Map<Id, Case>{c.Id => oldC}
        );
        Test.stopTest();

        Case updated = [SELECT OwnerId FROM Case WHERE Id = :c.Id];
        System.assertEquals(agent.Id, updated.OwnerId);
    }
@IsTest
static void testPersonEmailMatching() {

    Account acc = new Account(
        LastName = 'Person Account',
        PersonEmail = 'person@test.com'
    );
    insert acc;

    Case c = new Case(
        Subject = 'Email',
        Origin = 'Email',
        SuppliedEmail = 'person@test.com',
        Status = 'Open'
    );
    insert c;

    Test.startTest();
    EmailCaseCustomerResolver.resolve(new List<Case>{c});
    Test.stopTest();

    Case updated = [
        SELECT AccountId, Is_Dummy__c
        FROM Case
        WHERE Id = :c.Id
    ];

    System.assertEquals(acc.Id, updated.AccountId);
}
@IsTest
static void testDummyCustomerResolution() {

    Account dummyAcc = new Account(Name='Valued Client');
    insert dummyAcc;

    Sales_Booking__c sb = new Sales_Booking__c(
        Account__c = dummyAcc.Id,
        Dummy__c = true
    );
    insert sb;

    Customer_Unit__c cu = new Customer_Unit__c(
        Sales_Booking__c = sb.Id
    );
    insert cu;

    Case c = new Case(
        Subject = 'Email',
        Origin = 'Email',
        SuppliedEmail = 'unknowncustomer@test.com',
        Status = 'Open'
    );
    insert c;

    Test.startTest();
    EmailCaseCustomerResolver.resolve(new List<Case>{c});
    Test.stopTest();

    Case updated = [
        SELECT Is_Dummy__c, Email_Template_Used__c
        FROM Case
        WHERE Id = :c.Id
    ];

    System.assertEquals(true, updated.Is_Dummy__c);
}

}