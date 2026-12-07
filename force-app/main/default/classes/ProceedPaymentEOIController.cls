public class ProceedPaymentEOIController {
    
    @AuraEnabled
    public static void sendEmail(Id recordId, String depositAmount) {
        // Construct the URL
        String constructedUrl = 'https://samanadevelopers--partial--c.sandbox.vf.force.com/apex/APS_Samana?recordId=' + recordId;
        EOI__c record = [SELECT Id, Email_Address__c, Deposit_Amount__c FROM EOI__c WHERE Id = :recordId LIMIT 1];
        record.Deposit_Amount__c = Decimal.valueOf(depositAmount);
        
        if (depositAmount != null) {
            update record;
        }
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(new String[] { record.Email_Address__c });
        email.setCcAddresses(new String[] { UserInfo.getUserEmail() });
        email.setSubject('Proceed Payment Notification');
        email.setPlainTextBody('Your payment has been processed successfully. You can proceed with further actions using the link: ' + constructedUrl);
        
        //Messaging.sendEmail(new Messaging.SingleEmailMessage[] { email }); //Disabled_Email_Activity - 01/08/2025
    }    
}