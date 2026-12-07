@isTest
public class sendEmailControllerTest {
    @isTest
    static void testSendEmailToQueueMembers() {
        OrgWideEmailAddress orgWideEmail = [SELECT Id, Address, DisplayName FROM OrgWideEmailAddress WHERE DisplayName = 'Samana No Reply' LIMIT 1];

        Account acc = new Account(Name = 'Test Account', Email_Address__c = 'test@example.com');
        insert acc;
        
        Agency_Onboarding__c agencyOnboarding = new Agency_Onboarding__c(
            Agency_Name__c = 'Test Agency'
        );
        insert agencyOnboarding;
        
        sendEmailController.flowInputs input = new sendEmailController.flowInputs();
        input.userEmailIds = new List<String>{'user1@example.com', 'user2@example.com'};
        input.recordId = agencyOnboarding.Id;
        input.subject = 'Test Subject';
        input.agencyName = 'Test Agency';
        
        EOI__c eoi = new EOI__c();
        insert eoi;
        
        sendEmailController.flowInputs input2 = new sendEmailController.flowInputs();
        input.userEmailIds = new List<String>{'user1@example.com', 'user2@example.com'};
        input.recordId = eoi.Id;
        input.subject = 'Test Subject';
        
        Test.startTest();
        sendEmailController.sendEmailToQueueMembers(new List<sendEmailController.flowInputs>{input});
        sendEmailController.sendEmailToQueueMembers(new List<sendEmailController.flowInputs>{input});
        Test.stopTest();

        List<EmailMessage> emailMessages = [SELECT Id, Subject, ToAddress, Status, HtmlBody 
                                            FROM EmailMessage 
                                            WHERE Subject = :input.subject];
        
       
        System.assertEquals('Test Subject', emailMessages[0].Subject, 'Email subject does not match.');
        
        
    }

    @isTest
    static void testSendEmailWithError() {
        OrgWideEmailAddress orgWideEmail = [SELECT Id, Address, DisplayName FROM OrgWideEmailAddress WHERE DisplayName = 'Samana No Reply' LIMIT 1];

        Account acc = new Account(Name = 'Test Account', Email_Address__c = 'test@example.com');
        insert acc;

        Agency_Onboarding__c agencyOnboarding = new Agency_Onboarding__c(
            Agency_Name__c = 'Test Agency'
        );
        insert agencyOnboarding;

        sendEmailController.flowInputs input = new sendEmailController.flowInputs();
        input.userEmailIds = new List<String>{'user1@example.com'};
        input.recordId = agencyOnboarding.Id;
        input.subject = 'Test Subject';
        input.agencyName = 'Test Agency';

        Test.startTest();
        sendEmailController.sendEmailToQueueMembers(new List<sendEmailController.flowInputs>{input});
        Test.stopTest();

        List<EmailMessage> emailMessages = [SELECT Id, Subject, ToAddress, Status, HtmlBody 
                                            FROM EmailMessage 
                                            WHERE Subject LIKE 'Email Error%' AND ToAddress = :String.join(input.userEmailIds, ',')];

    }
}