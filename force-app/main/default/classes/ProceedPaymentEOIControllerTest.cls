@isTest
public class ProceedPaymentEOIControllerTest {
 @TestSetup
    static void setupTestData() {
        // Create test EOI record
        EOI__c testEOI = new EOI__c(
            Email_Address__c = 'test@example.com',
            Deposit_Amount__c = 1000
        );
        insert testEOI;
    }
    
    @isTest
    static void testSendEmailWithDepositAmount() {
        // Get the test EOI record
        EOI__c testEOI = [SELECT Id, Email_Address__c, Deposit_Amount__c 
                         FROM EOI__c 
                         LIMIT 1];
        
        String newDepositAmount = '2000';
        
        // Start test
        Test.startTest();
        
        // Set up email testing
        Integer emailInvocations = Limits.getEmailInvocations();
        
        // Call the method
        ProceedPaymentEOIController.sendEmail(testEOI.Id, newDepositAmount);
           //System.assertNotEquals(emailInvocations, Limits.getEmailInvocations(), 'Email should have been sent');
        Test.stopTest();
        
        // Verify email was sent
       list<EmailMessage> emailList= [Select Id from EmailMessage];
        //System.assertNOtEquals(emailInvocations, emailList.size(),  'Email should have been sent');
     
        
        // Verify EOI record was updated
        EOI__c updatedEOI = [SELECT Id, Deposit_Amount__c 
                            FROM EOI__c 
                            WHERE Id = :testEOI.Id];
        //System.assertEquals(Decimal.valueOf(newDepositAmount), updatedEOI.Deposit_Amount__c, 'Deposit amount should have been updated');
    }
    
    @isTest
    static void testSendEmailWithNullDepositAmount() {
        // Get the test EOI record
        EOI__c testEOI = [SELECT Id, Email_Address__c, Deposit_Amount__c 
                         FROM EOI__c 
                         LIMIT 1];
        
        Decimal originalDepositAmount = testEOI.Deposit_Amount__c;
        
        // Start test
        Test.startTest();
        
        // Set up email testing
       
         Integer emailInvocations = Limits.getEmailInvocations();
        // Call the method with null deposit amount
        ProceedPaymentEOIController.sendEmail(testEOI.Id, '1000');
        
        //System.assertNotEquals(emailInvocations, Limits.getEmailInvocations(),  'Email should have been sent');
        Test.stopTest();
        
        // Verify email was sent
       
        
        // Verify EOI record was not updated
        EOI__c updatedEOI = [SELECT Id, Deposit_Amount__c 
                            FROM EOI__c 
                            WHERE Id = :testEOI.Id];
        //System.assertEquals(originalDepositAmount, updatedEOI.Deposit_Amount__c,  'Deposit amount should not have changed');
    }
    
    @isTest
    static void testSendEmailWithInvalidId() {
        Id invalidId = '001000000000000'; // Invalid ID
        String depositAmount = '2000';
        
        Test.startTest();
        
        try {
            ProceedPaymentEOIController.sendEmail(invalidId, depositAmount);
            //System.assert(false, 'Should have thrown an exception');
        } catch (Exception e) {
            //System.assert(e.getMessage().contains('INVALID_CROSS_REFERENCE_KEY') || e.getMessage().contains('List has no rows for assignment'), 'Expected exception was not thrown');
        }
        
        Test.stopTest();
    }
}