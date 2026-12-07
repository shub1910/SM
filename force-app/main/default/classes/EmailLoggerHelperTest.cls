@isTest
public class EmailLoggerHelperTest {
    
    @testSetup
    static void setupTestData() {
       
        // Create Account (to test RelatedToId path)
        Account acc = new Account(
            Name = 'Test Account'
        );
        insert acc;
    }

    


    @isTest
    static void testCreateEmailLogs_WithRelatedToId_AndAttachment() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        // Prepare email
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setSubject('Account Subject');
        mail.setPlainTextBody('Account Body');
        mail.setToAddresses(new String[] {'acc@example.com'});

        // Attachment
        Messaging.EmailFileAttachment efa = new Messaging.EmailFileAttachment();
        efa.setFileName('AccFile.txt');
        efa.setBody(Blob.valueOf('AccBody'));

        EmailLoggerHelper.EmaiLogWrapper wrapper = EmailLoggerHelper.getEmailLog(
            acc.Id, mail, new List<Messaging.EmailFileAttachment>{efa}
        );

        Test.startTest();
        EmailLoggerHelper.createEmailLogs(new List<EmailLoggerHelper.EmaiLogWrapper>{wrapper});
        Test.stopTest();

        // Validate EmailMessage
        EmailMessage em = [SELECT Id, Subject, ToAddress, RelatedToId FROM EmailMessage LIMIT 1];
        System.assertEquals('Account Subject', em.Subject);
        System.assertEquals(acc.Id, em.RelatedToId);

     
    }

    @isTest
    static void testCreateEmailLogs_NullInput() {
        // Should just return without error
        Test.startTest();
        EmailLoggerHelper.createEmailLogs(null);
        EmailLoggerHelper.createEmailLogs(new List<EmailLoggerHelper.EmaiLogWrapper>());
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM EmailMessage]);
    }
}