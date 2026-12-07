public class ProceedPaymentInvoiceController {
    
    @AuraEnabled
    public static void sendEmail(Id recordId, String dueAmount) {
        // Validate dueAmount before conversion
        if (String.isBlank(dueAmount)) {
            throw new AuraHandledException('Due Amount cannot be null or blank.');
        }

        Decimal newDueAmount;
        try {
            newDueAmount = Decimal.valueOf(dueAmount);
        } catch (Exception e) {
            throw new AuraHandledException('Invalid due amount value.');
        }

        // Construct the URL
        // String constructedUrl = 'https://samanadevelopers--partial--c.sandbox.vf.force.com/apex/APS_Invoice_Samana?recordId=' + recordId;

        String baseUrl = System.Label.InvoicePaymentURL;
        // Construct the URL dynamically
        String constructedUrl = baseUrl + '?recordId=' + recordId;

        Invoice_Item__c record;
        try {
            record = [SELECT Id, Due_Amount_Number__c, Invoice__r.Customer_Unit__r.Account__r.Email_Address__c FROM Invoice_Item__c WHERE Invoice__c = :recordId LIMIT 1];
        } catch (Exception e) {
            throw new AuraHandledException('No Invoice Item found for the given Invoice.');
        }


        record.Due_Amount_Number__c = newDueAmount;
        update record;

        String customerEmail = record.Invoice__r.Customer_Unit__r.Account__r.Email_Address__c;

        if (String.isBlank(customerEmail)) {
            throw new AuraHandledException('Customer email is missing.');
        }

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(new String[] { customerEmail });
        email.setCcAddresses(new String[] { UserInfo.getUserEmail() });
        email.setSubject('Proceed Payment Notification');
        email.setPlainTextBody('Your payment has been processed successfully. You can proceed with further actions using the link: ' + constructedUrl);
        
        //Messaging.sendEmail(new Messaging.SingleEmailMessage[] { email }); //Disabled_Email_Activity - 01/08/2025
    }    
}