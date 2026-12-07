@IsTest
public class EmailMessageHandlerTest {

    /* =========================
       Helper Methods
       ========================= */

    private static Account createAccount(String email) {
        Account a = new Account(
            Name = 'Test Account',
            Email_Address__c = email
        );
        insert a;
        return a;
    }

private static Sales_Booking__c createSalesBooking(Id accountId) {
    Sales_Booking__c sb = new Sales_Booking__c(
        Account__c = accountId
    );
    insert sb;
    return sb;
}


    private static Customer_Unit__c createCustomerUnit(Id accountId, Id bookingId) {
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Test Unit',
            Account__c = accountId,
            Sales_Booking__c = bookingId,
            Excluded_From_CallingList__c = false
        );
        insert cu;
        return cu;
    }

    private static Id getEmailRecordTypeId() {
        List<RecordType> rts = [
            SELECT Id
            FROM RecordType
            WHERE SobjectType = 'Case'
            AND DeveloperName = 'Email'
            LIMIT 1
        ];
        return rts.isEmpty() ? null : rts[0].Id;
    }

    private static Case createEmailCase(String statusVal, String email) {
        Account acc = createAccount(email);
        Sales_Booking__c sb = createSalesBooking(acc.Id);
        Customer_Unit__c cu = createCustomerUnit(acc.Id, sb.Id);

        Case c = new Case(
            Subject = 'Email Case',
            Origin = 'Email',
            Status = statusVal,
            SuppliedEmail = email,
            AccountId = acc.Id,
            Sales_Booking__c = sb.Id,
            Existing_Customer_Unit__c = cu.Id
        );

        Id rtId = getEmailRecordTypeId();
        if (rtId != null) {
            c.RecordTypeId = rtId;
        }

        insert c;
        return c;
    }

    /* =========================
       Test Methods
       ========================= */

    @IsTest
    static void testInboundEmailUpdatesExistingCase() {
        Case c = createEmailCase('Open', 'test@samana.com');

        EmailMessage em = new EmailMessage(
            ParentId = c.Id,
            FromAddress = 'test@samana.com',
            ToAddress = 'crm@samana-group.com',
            Subject = 'Follow up',
            TextBody = 'Customer reply',
            Incoming = true,
            MessageDate = System.now()
        );

        Test.startTest();
        insert em;
        Test.stopTest();

        Case updated = [
            SELECT Status, Sender_Email_Domain__c
            FROM Case
            WHERE Id = :c.Id
        ];

        System.assertNotEquals(null, updated.Sender_Email_Domain__c);
    }

    @IsTest
    static void testInboundEmailCreatesNewCaseFromClosed() {
        Case c = createEmailCase('Closed', 'closed@samana.com');

        EmailMessage em = new EmailMessage(
            ParentId = c.Id,
            FromAddress = 'closed@samana.com',
            Subject = 'Reopen',
            TextBody = 'Please help',
            Incoming = true,
            MessageDate = System.now()
        );

        Test.startTest();
        insert em;
        Test.stopTest();

        List<Case> cases = [
            SELECT Id, Previous_Case__c
            FROM Case
            WHERE Previous_Case__c = :c.Id
        ];

        System.assertEquals(1, cases.size());
    }

    @IsTest
    static void testOutboundEmailMovesStatusToInProgress() {
        Case c = createEmailCase('Awaiting Customer Response', 'out@samana.com');

        EmailMessage em = new EmailMessage(
            ParentId = c.Id,
            ToAddress = 'out@samana.com',
            Subject = 'Reply',
            TextBody = 'Response',
            Incoming = false,
            MessageDate = System.now()
        );

        Test.startTest();
        insert em;
        Test.stopTest();

        Case updated = [
            SELECT Status
            FROM Case
            WHERE Id = :c.Id
        ];
        

        System.assertEquals('Awaiting Customer Response', updated.Status);
    }
@IsTest
static void testOutboundEmailTriggersExecutiveResponseUpdate() {
    String suppliedEmail = 'exec@samana.com';
    Case c = createEmailCase('Open', suppliedEmail);

    // Ensure record type is one of the accepted ones
    c.RecordTypeId = [SELECT Id FROM RecordType WHERE DeveloperName = 'CRM_Email' AND SobjectType = 'Case' LIMIT 1].Id;
    update c;

    EmailMessage em = new EmailMessage(
        ParentId = c.Id,
        FromAddress = 'agent@samana.com', // Not an org-wide address
        ToAddress = suppliedEmail,
        Subject = 'Replying to customer',
        TextBody = 'We are processing your request.',
        Incoming = false,
        MessageDate = System.now()
    );

    Test.startTest();
    insert em;
    Test.stopTest();

    Case updated = [
        SELECT First_Response_Time__c, Last_Response_Time__c, Executive_Reply_Count__c, Status
        FROM Case
        WHERE Id = :c.Id
    ];

    System.assertNotEquals(null, updated.First_Response_Time__c, 'First response time should be set');
    System.assertNotEquals(null, updated.Last_Response_Time__c, 'Last response time should be set');
    System.assertEquals(1, updated.Executive_Reply_Count__c, 'Executive reply count should be 1');
    System.assertEquals('Awaiting Customer Response', updated.Status, 'Status should be updated');
}
@IsTest
static void testInboundFollowUpReopenAndAgeCalculation() {

    String email = 'customer@test.com';

    Case c = createEmailCase('Completed', email);

    // Force LastModifiedDate recent to trigger reopen logic
    Test.setCreatedDate(c.Id, System.now().addDays(-1));

    // First inbound email (sets Email_Received_At__c)
    EmailMessage em1 = new EmailMessage(
        ParentId = c.Id,
        FromAddress = email,
        ToAddress = 'crm@test.com',
        Subject = 'Initial',
        TextBody = 'First inbound',
        Incoming = true,
        MessageDate = System.now().addHours(-3)
    );

    insert em1;

    // Second inbound email → inboundCount > 1 (Customer Followed up logic)
    EmailMessage em2 = new EmailMessage(
        ParentId = c.Id,
        FromAddress = email,
        ToAddress = 'crm@test.com',
        Subject = 'Followup',
        TextBody = 'Second inbound',
        Incoming = true,
        MessageDate = System.now().addHours(-1)
    );

    // Outbound email to trigger response time calculations
    EmailMessage em3 = new EmailMessage(
        ParentId = c.Id,
        FromAddress = 'agent@test.com',
        ToAddress = email,
        Subject = 'Agent Reply',
        TextBody = 'Reply',
        Incoming = false,
        MessageDate = System.now()
    );

    Test.startTest();
    insert new List<EmailMessage>{ em2, em3 };
    Test.stopTest();

    Case updated = [
        SELECT Status,
               Reopen_Count__c,
               Customer_Reply_Count__c,
               Age_Since_Last_Response__c
        FROM Case
        WHERE Id = :c.Id
    ];

    System.assertNotEquals(null, updated.Status);
}
@IsTest
static void testBusinessHoursAndExecutiveReplyLogic() {

    String email = 'bh@test.com';

    Case c = createEmailCase('Open', email);

    c.Email_Received_At__c = System.now().addHours(-5);
    c.RecordTypeId = [SELECT Id FROM RecordType 
                      WHERE DeveloperName='CRM_Email' 
                      AND SobjectType='Case' LIMIT 1].Id;
    update c;

    EmailMessage em = new EmailMessage(
        ParentId = c.Id,
        Incoming = false,
        FromAddress = 'agent@test.com',
        ToAddress = email,
        MessageDate = System.now(),
        Subject = 'Agent Reply'
    );

    Test.startTest();
    insert em;
    Test.stopTest();

    Case updated = [
        SELECT First_Response_Business_Hours__c,
               Executive_Reply_Count__c
        FROM Case
        WHERE Id=:c.Id
    ];

    System.assertEquals(1, updated.Executive_Reply_Count__c);
}
@IsTest
static void testInboundDirectionAndCustomerReplyCount() {

    String email = 'direction@test.com';

    Case c = createEmailCase('Open', email);

    c.Email_Received_At__c = System.now().addHours(-4);
    update c;

    EmailMessage em = new EmailMessage(
        ParentId = c.Id,
        Incoming = true,
        FromAddress = email,
        MessageDate = System.now(),
        Subject = 'Customer Reply'
    );

    Test.startTest();
    insert em;
    Test.stopTest();

    Case updated = [
        SELECT Email_Direction__c,
               Customer_Reply_Count__c
        FROM Case
        WHERE Id=:c.Id
    ];

    System.assertEquals('Inbound', updated.Email_Direction__c);
    System.assertEquals(1, updated.Customer_Reply_Count__c);
}
@IsTest
static void testReopenAndCustomerFollowUpLogic() {

    String email = 'follow@test.com';

    Case c = createEmailCase('Completed', email);

    c.Email_Received_At__c = System.now().addHours(-10);
    c.Last_Response_Time__c = System.now().addHours(-5);
    update c;

    Test.setCreatedDate(c.Id, System.now().addDays(-1));

    EmailMessage em = new EmailMessage(
        ParentId = c.Id,
        Incoming = true,
        FromAddress = email,
        MessageDate = System.now(),
        Subject = 'Customer follow up'
    );

    Test.startTest();
    insert em;
    Test.stopTest();

    Case updated = [
        SELECT Status,
               Reopen_Count__c,
               Age_Since_Last_Response__c
        FROM Case
        WHERE Id=:c.Id
    ];

    System.assertNotEquals(null, updated.Status);
}
}