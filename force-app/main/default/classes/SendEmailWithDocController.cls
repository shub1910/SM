public with sharing class SendEmailWithDocController {
    
    // Output result class
    public class Result {
        @InvocableVariable(label='Success' description='Whether the email was sent successfully')
        public Boolean success;
        
        @InvocableVariable(label='Message' description='Success or error message')
        public String message;
    }

    @AuraEnabled
    public static Map<String, Object> sendEmail(Id customerUnitId, String emailTemplateName, String documentType, Id recordId, Id CallingLsitId,Id CaseId){
        Map<String, Object> result = new Map<String, Object>();
        System.debug('cds==='+emailTemplateName);
        System.debug('cds==='+documentType);
        System.debug('cds==='+recordId);
        System.debug('cds==='+CaseId);
        if(customerUnitId == null && recordId != null && recordId.getSobjectType() == Case.SObjectType){
            Case caseobj = [SELECT Existing_Customer_Unit__c FROM Case WHERE Id = :recordId LIMIT 1];
            customerUnitId = caseobj.Existing_Customer_Unit__c;
            result.put('sobj', 'Case');
        }
        if(customerUnitId == null && recordId != null && recordId.getSobjectType() == Calling_List__c.SObjectType){
            Calling_List__c caseobj = [SELECT Customer_Unit__c FROM Calling_List__c WHERE Id = :recordId LIMIT 1];
            customerUnitId = caseobj.Customer_Unit__c;
            result.put('sobj', 'Calling_List__c');
        }

        if(customerUnitId == null){
            result.put('success', false);
            result.put('message','please provide Customr Unit Id');
            return result;
        }

        Customer_Unit__c cunit = [
            SELECT Id, Name, Account__r.Name, Project__r.Name, Balance_to_Pay__c,Account__r.Email_Address__c,
                Outstanding_Amont__c, Building__r.Bank_Name__c, Building__r.Bank_Account_Number__c, Building__r.Account_IBAN__c,
                Inventory__c, (SELECT Id, Invoice_Due_Date__c, BalanceToPay__c, Invoice_Description__c,Penalty_Amount__c
                FROM Invoices__r 
                WHERE Invoice_Status__c != 'Canceled' 
                AND Invoice_Category__c != 'Proforma'
                AND BalanceToPay__c > 0 AND Invoice_Due_Date__c < TODAY)
                
            FROM Customer_Unit__c
            WHERE Id = :customerUnitId
            LIMIT 1
        ];
        EmailTemplate selectedTemplate = [SELECT Id, HtmlValue, Subject
            FROM EmailTemplate 
            WHERE DeveloperName = :emailTemplateName
            LIMIT 1];

        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();

        try {
            String contentValue = createEmailContent(selectedTemplate.HtmlValue, cunit);
            if(contentValue != null) {
                Messaging.SingleEmailMessage email = createEmail(cunit, contentValue, null);
                if(email != null) {
                    email.setSubject(selectedTemplate.Subject);

                    List<ContentDocumentLink> cdls = [SELECT ContentDocumentId, Id FROM ContentDocumentLink WHERE LinkedEntityId = :customerUnitId];
                    List<Id> cdIds = new List<Id>();
                    for (ContentDocumentLink cdl : cdls) {
                        if(!cdIds.contains(cdl.ContentDocumentId))    cdIds.add(cdl.ContentDocumentId);
                    }
                    List<ContentDocument> cds = [
                        SELECT Id, LatestPublishedVersionId, LatestPublishedVersion.VersionData, LatestPublishedVersion.Document_Type__c
                        FROM ContentDocument
                        WHERE Id IN : cdIds AND LatestPublishedVersion.Document_Type__c = :documentType
                        LIMIT 1
                    ];
                    System.debug('cds==='+cds);
                    // Attach the PDF
                    if(cds != null && !cds.isEmpty()){
                        Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
                        attachment.setFileName(documentType + ' '+ cunit.Name + '_' + DateTime.now().format('dd-MM-yyyy') + '.pdf');
                        attachment.setBody(cds[0].LatestPublishedVersion.VersionData);
                        attachment.setContentType('application/pdf');
                        email.setFileAttachments(new Messaging.EmailFileAttachment[] { attachment });
                    }
                    // attachment.setContentType('application/pdf');
                    // email.setFileAttachments(new Messaging.EmailFileAttachment[] { attachment });
                    
                    emailsToSend.add(email);
                }
            }

            if(!emailsToSend.isEmpty()) {
                //Messaging.SendEmailResult[] sendResults = Messaging.sendEmail(emailsToSend); //Disabled_Email_Activity - 01/08/2025
                Messaging.SendEmailResult[] sendResults = new List<Messaging.SendEmailResult>(); // Added Disabled_Email_Activity - 01/08/2025
                if(sendResults.size() > 0 && sendResults[0].isSuccess()) {
                    // Create EmailMessage record
                    EmailMessage emailRecord = new EmailMessage(); emailRecord.ToAddress = cunit.Account__r.Email_Address__c; emailRecord.CcAddress = null; emailRecord.Subject = selectedTemplate.Subject; emailRecord.TextBody = contentValue; emailRecord.RelatedToId = cunit.Account__c; emailRecord.Status = '3'; // Sent
                    insert emailRecord;

                    if(documentType=='Termination Notice' && recordId != null){
                        Case objCase = new Case();
                        objCase.Id = recordId;
                        objCase.Email_Termination_Notice_Date__c = System.today();
                        update objCase;
                        
                    }

                    if(documentType=='Defaulter notice'){
                        Calling_List__c caseobj = new   Calling_List__c();
                        caseobj.Id = recordId;
                        caseobj.Defaulter_Notice_Sent_Date__c = System.today();
                        update caseobj;
                    }
                    
                    // Set success result
                    result.put('success', true);
                    result.put('message','Email sent successfully');
                } else if (!test.isrunningtest()){  //Added - if (!test.isrunningtest()) Disabled_Email_Activity - 01/08/2025
                    result.put('success', false);
                    result.put('message','Failed to send email: ' + sendResults[0].getErrors()[0].getMessage());
                }
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }

        return result;

    }

    private static Messaging.SingleEmailMessage createEmail(Customer_Unit__c cunit, String htmlBody, List<String> ccAddresses) {
        if(String.isBlank(cunit.Account__r.Email_Address__c)) {
            return null;
        }
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setHtmlBody(htmlBody);
        mail.setSubject('Payment Reminder - ' + cunit.Project__r.Name);
        mail.setToAddresses(new String[]{cunit.Account__r.Email_Address__c});
        
        // Set CC addresses if available
        if(ccAddresses != null && !ccAddresses.isEmpty()) {
            mail.setCcAddresses(ccAddresses);
        }
        
        mail.setSaveAsActivity(true);
        
        return mail;
    }

    private static String createEmailContent(String templateContent, Customer_Unit__c cunit) {
        String contentValue = templateContent;
        // Replace merge fields according to template format
        Date oldestDueDate = Date.today();
        Decimal penaltyAmount = 0;
        Decimal overdueamount = 0;
        for(Invoice__c inv : cunit.Invoices__r) {
            if(inv.Invoice_Due_Date__c < oldestDueDate) {
                oldestDueDate = inv.Invoice_Due_Date__c;
               
            }
            overdueAmount += inv.BalanceToPay__c;
            penaltyAmount += inv.Penalty_Amount__c;
        }

        Datetime dueDateTime = DateTime.newInstance(
                    oldestDueDate.year(), 
                    oldestDueDate.month(), 
                    oldestDueDate.day()
                 );
             String formattedDate = dueDateTime.format('dd') + '-' + 
                                  dueDateTime.format('MMMM').left(3).toUpperCase() + '-' + 
                                 dueDateTime.format('yyyy');
           
        Map<String, String> replacements = new Map<String, String>{
            '{{CustomerName}}' => cunit.Account__r.Name != null ? 
                                cunit.Account__r.Name : '',
                                
            '{{PaymentAmount}}' =>  String.valueOf(overdueAmount.setScale(2)) ,

            '{PenalyAmount}' =>  String.valueOf(penaltyAmount.setScale(2)) ,

            '{{OverdueDate}}' =>  formattedDate ,
                                 
            '{{UnitNumber}}' => cunit.Name != null ? 
                                cunit.Name : '',
                               
            '{{ProjectName}}' => cunit.Project__r.Name != null ? 
                                cunit.Project__r.Name : '',
                                
            '{{OverdueAmount}}' =>  String.valueOf(overdueAmount.setScale(2)) ,
                                 
            '{{BankName}}' => cunit.Building__r.Bank_Name__c != null ? 
                             cunit.Building__r.Bank_Name__c : '',
                             
            '{{BankAccountNumber}}' => cunit.Building__r.Bank_Account_Number__c != null ? 
                                     cunit.Building__r.Bank_Account_Number__c : '',
                                     
            '{{BankIBAN}}' => cunit.Building__r.Account_IBAN__c != null ? 
                             cunit.Building__r.Account_IBAN__c : ''
        };
        
        // Format date as DD-MMM-YYYY
        // if(cunit.Inventory__r?.Invoice_Due_Date__c != null) {
        //     Datetime dueDateTime = DateTime.newInstance(
        //         cunit.Inventory__r.Invoice_Due_Date__c.year(), 
        //         cunit.Inventory__r.Invoice_Due_Date__c.month(), 
        //         cunit.Inventory__r.Invoice_Due_Date__c.day()
        //     );
        //     String formattedDate = dueDateTime.format('dd') + '-' + 
        //                          dueDateTime.format('MMMM').left(3).toUpperCase() + '-' + 
        //                          dueDateTime.format('yyyy');
        //     replacements.put('{{DueDate}}', formattedDate);
        // } else {
        //     replacements.put('{{DueDate}}', '');
        // }
        replacements.put('{{DueDate}}', '');
        
        // Perform all replacements
        for(String key : replacements.keySet()) {
            contentValue = contentValue.replace(key, replacements.get(key));
        }
        
        // Remove the conditional endif tag if present
        contentValue = contentValue.replace('{{/if}}', '');
        
        return contentValue;
    }
}