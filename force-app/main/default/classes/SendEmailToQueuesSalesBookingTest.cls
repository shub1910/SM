@isTest
public class SendEmailToQueuesSalesBookingTest {
	@isTest
    static void testSendEmailToQueueMembersSalesBooking() {
        String recordUrl = 'http://example.com/record123';
        String subject = 'Task Assigned for Review';
        List<String> userEmailIds = new List<String>{'user1@example.com', 'user2@example.com'};

        SendEmailToQueuesSalesBooking.flowInputs input = new SendEmailToQueuesSalesBooking.flowInputs();
        input.recordUrl = recordUrl;
        input.subject = subject;
        input.userEmailIds = userEmailIds;

        OrgWideEmailAddress orgWideEmail = [SELECT Id, Address, DisplayName FROM OrgWideEmailAddress WHERE DisplayName = 'Samana No Reply' LIMIT 1];

        Send_Booking_Assigned_Emails__c customSetting = new Send_Booking_Assigned_Emails__c(
            Send_Emails__c = true
        );
        insert customSetting;

        Test.startTest();
        SendEmailToQueuesSalesBooking.sendEmailToQueueMembersSalesBooking(new List<SendEmailToQueuesSalesBooking.flowInputs>{input});
        Test.stopTest();

    }

    @isTest
    static void testSendEmailToQueueMembersSalesBookingNoEmailsToSend() {
        String recordUrl = 'http://example.com/record123';
        String subject = 'Task Assigned for Review';
        List<String> userEmailIds = new List<String>(); // Empty list of email IDs

        SendEmailToQueuesSalesBooking.flowInputs input = new SendEmailToQueuesSalesBooking.flowInputs();
        input.recordUrl = recordUrl;
        input.subject = subject;
        input.userEmailIds = userEmailIds;

        OrgWideEmailAddress orgWideEmail = [SELECT Id, Address, DisplayName FROM OrgWideEmailAddress WHERE DisplayName = 'Samana No Reply' LIMIT 1];

        Send_Booking_Assigned_Emails__c customSetting = new Send_Booking_Assigned_Emails__c(
            Send_Emails__c = true
        );
        insert customSetting;

        Test.startTest();
        SendEmailToQueuesSalesBooking.sendEmailToQueueMembersSalesBooking(new List<SendEmailToQueuesSalesBooking.flowInputs>{input});
        Test.stopTest();

    
    }

    @isTest
    static void testSendEmailToQueueMembersSalesBookingWithCustomSettingOff() {
        String recordUrl = 'http://example.com/record123';
        String subject = 'Task Assigned for Review';
        List<String> userEmailIds = new List<String>{'user1@example.com', 'user2@example.com'};

        SendEmailToQueuesSalesBooking.flowInputs input = new SendEmailToQueuesSalesBooking.flowInputs();
        input.recordUrl = recordUrl;
        input.subject = subject;
        input.userEmailIds = userEmailIds;

       OrgWideEmailAddress orgWideEmail = [SELECT Id, Address, DisplayName FROM OrgWideEmailAddress WHERE DisplayName = 'Samana No Reply' LIMIT 1];

        Send_Booking_Assigned_Emails__c customSetting = new Send_Booking_Assigned_Emails__c(
            Send_Emails__c = false
        );
        insert customSetting;

        Test.startTest();
        SendEmailToQueuesSalesBooking.sendEmailToQueueMembersSalesBooking(new List<SendEmailToQueuesSalesBooking.flowInputs>{input});
        Test.stopTest();

       
    }
}