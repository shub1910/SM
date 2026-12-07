@istest
public class SendGridAPIRequestWrapperTest {
	@isTest
    static void testSendGridAPIRequestWrapper() {
        String testContent = 'This is a test email content';
        String testSubject = 'Test Subject';
        String testToAddress = 'test@example.com';
        List<String> testCcAddress = new List<String>{'cc1@example.com', 'cc2@example.com'};
        List<String> testBccAddress = new List<String>{'bcc1@example.com', 'bcc2@example.com'};
        
        SendGridAPIRequestWrapper wrapper = new SendGridAPIRequestWrapper();
        wrapper.content = testContent;
        wrapper.subject = testSubject;
        wrapper.toAddress = testToAddress;
     //   wrapper.targetObjectId = testTargetObjectId;
        wrapper.ccAddress = testCcAddress;
        wrapper.bccAddress = testBccAddress;
        
        System.assertEquals(wrapper.content, testContent, 'Content should match');
        System.assertEquals(wrapper.subject, testSubject, 'Subject should match');
        System.assertEquals(wrapper.toAddress, testToAddress, 'To Address should match');
   //     System.assertEquals(wrapper.targetObjectId, testTargetObjectId, 'Target Object ID should match');
        System.assertEquals(wrapper.ccAddress, testCcAddress, 'CC Address should match');
        System.assertEquals(wrapper.bccAddress, testBccAddress, 'BCC Address should match');
    }
}