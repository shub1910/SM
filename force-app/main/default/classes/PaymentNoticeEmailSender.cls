public class PaymentNoticeEmailSender {
    
    private static final String TEMPLATE_NAME = 'Payment_Notice_Email_Template';
    
    public static void sendPaymentNoticeEmails(Map<Id,Decimal> mapCuIDsViaOverdue) {
        // First get the email template
        EmailTemplate emailTemplate = [
            SELECT Id, Subject, HtmlValue, Body 
            FROM EmailTemplate 
            WHERE DeveloperName = :TEMPLATE_NAME 
            LIMIT 1
        ];
        
        if(emailTemplate == null) {
            System.debug('Error: Email template ' + TEMPLATE_NAME + ' not found');
            return;
        }
        
        // Query Customer Units with related Project and Account information
        List<Customer_Unit__c> customerUnits = [
            SELECT Id, Name,
                   Project_Name__c,
                   Project__r.Bank_Account_Name__c,
                   Project__r.Account_IBAN__c,
                   Project__r.Swift_Code__c,
                   Project__r.Bank_Name__c,
                   Project__r.Project_Currency__c,
                   Inventory__r.Anticipated_Completion_Date__c,
                   Account__r.Email_Address__c,
                   Account__r.Name,
                   Account__c
            FROM Customer_Unit__c
            WHERE Account__r.Email_Address__c != null AND Id IN: mapCuIDsViaOverdue.keySet()
        ];
        
        List<Messaging.SingleEmailMessage> emailMessages = new List<Messaging.SingleEmailMessage>();
        Map<Id, EmailMessage> emailRecordsToInsert = new Map<Id, EmailMessage>();
        
        for(Customer_Unit__c cu : customerUnits) {
            // Validate required fields before processing
            if(!isValidForEmailSend(cu)) {
                System.debug('Skipping email for Customer Unit: ' + cu.Id + ' due to missing required fields');
                continue;
            }

            try {
                // Create email message
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                
                // Set email recipients
                email.setToAddresses(new List<String>{ cu.Account__r.Email_Address__c });
                
                // Set email subject
                String projectName = String.isNotBlank(cu.Project_Name__c) ? cu.Project_Name__c : 'Unknown Project';
                String emailSubject = 'Payment Notice - ' + projectName;
                email.setSubject(emailSubject);
                
                // Get the completion percentage
                Decimal completionPercentage = calculateCompletionPercentage(cu.Id);
                
                // Get template content and replace merge fields
                String emailBody = emailTemplate.HtmlValue;
                emailBody = emailBody
                    .replace('{{CUSTOMER_NAME}}', getSafeString(cu.Account__r?.Name, 'Valued Customer'))
                    .replace('{{UNIT_NUMBER}}', getSafeString(cu.Name, 'N/A'))
                    .replace('{{PROJECT_NAME}}', getSafeString(cu.Project_Name__c, 'N/A'))
                    .replace('{{COMPLETION_PERCENTAGE}}', String.valueOf(completionPercentage))
                    .replace('{{COMPLETION_DATE}}', getFormattedDate(cu.Inventory__r?.Anticipated_Completion_Date__c))
                    .replace('{{PAYMENT_AMOUNT}}', getFormattedAmount(mapCuIDsViaOverdue.get(cu.Id)))
                    .replace('{{BANK_NAME}}', getSafeString(cu.Project__r?.Bank_Name__c, 'N/A'))
                    .replace('{{ACCOUNT_NUMBER}}', getSafeString(cu.Project__r?.Bank_Account_Name__c, 'N/A'))
                    .replace('{{IBAN}}', getSafeString(cu.Project__r?.Account_IBAN__c, 'N/A'))
                    .replace('{{SWIFT_CODE}}', getSafeString(cu.Project__r?.Swift_Code__c, 'N/A'))
                    .replace('{{CURRENCY}}', getSafeString(cu.Project__r?.Project_Currency__c, 'AED'))
                    .replace('{{CONTACT_EMAIL}}', 'collections@samanadevelopers.com');
                
                email.setHtmlBody(emailBody);
                email.setSaveAsActivity(true);  // This will save the email as an activity
                
                // Prepare EmailMessage record
                EmailMessage emailRecord = new EmailMessage(
                    Subject = emailSubject,
                    HtmlBody = emailBody,
                    ToAddress = cu.Account__r.Email_Address__c,
                    Status = '3', // Sent status
                    RelatedToId = cu.Account__c,  // Link to Account
                    MessageDate = System.now()
                );
                
                emailRecordsToInsert.put(cu.Account__c, emailRecord);
                emailMessages.add(email);
                
            } catch(Exception e) {
                System.debug('Error preparing email for Customer Unit: ' + cu.Id + '. Error: ' + e.getMessage());
            }
        }
        
        // Send emails and save records
        if(!emailMessages.isEmpty()) {
            try {
                // Send the emails
                //Messaging.SendEmailResult[] results = Messaging.sendEmail(emailMessages); //Disabled_Email_Activity - 01/08/2025
                
                // Process results and insert email records
                if(!emailRecordsToInsert.isEmpty()) {
                    try {
                        insert emailRecordsToInsert.values();
                    } catch(Exception e) {
                        System.debug('Error inserting email records: ' + e.getMessage());
                    }
                }
                
            } catch(Exception e) {
                System.debug('Error sending emails: ' + e.getMessage());
            }
        }
    }
    
    // [Rest of the existing methods remain unchanged]
    private static Boolean isValidForEmailSend(Customer_Unit__c cu) {
        if(cu == null) return false;
        if(String.isBlank(cu.Account__r?.Email_Address__c)) return false;
        return true;
    }
    
    private static String getSafeString(String value, String defaultValue) {
        return String.isNotBlank(value) ? value : defaultValue;
    }
    
    private static String getFormattedDate(Date dateValue) {
        if(dateValue == null) return 'TBD';
        return dateValue.format();
    }
    
    private static String getFormattedAmount(Decimal amount) {
        if(amount == null) return '0.00';
        return amount.setScale(2).format();
    }
    
    private static Decimal calculateCompletionPercentage(Id customerUnitId) {
        if(customerUnitId == null) return 0;
        try {
            return 36.47; // Placeholder value
        } catch(Exception e) {
            System.debug('Error calculating completion percentage: ' + e.getMessage());
            return 0;
        }
    }
}