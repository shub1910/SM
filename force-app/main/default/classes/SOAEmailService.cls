public without sharing class SOAEmailService {
    
    @InvocableMethod(label='Send Statement of Account Email' 
                     description='Generates and sends SOA PDF via email to the account contact')
    public static List<Result> sendSOAEmail(List<Request> requests) {
        List<Result> results = new List<Result>();
        
        for(Request req : requests) {
            Result result = new Result();
            try {
                // Get the customer unit with account details
                Customer_Unit__c cu = [SELECT Id, Name, Account__c, Account__r.Email_Address__c, 
                                     Account__r.Name, Project__r.Project_Currency__c
                                     FROM Customer_Unit__c 
                                     WHERE Id = :req.customerUnitId];
                
                if(String.isBlank(cu.Account__r.Email_Address__c)) {
                    throw new CustomException('No email address found for the account');
                }
                
                // Generate SOA PDF content
                String pdfContent = SOAController.generateSOA(req.customerUnitId);
                Blob pdfBlob = EncodingUtil.base64Decode(pdfContent);
                
                // Create email message
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                email.setToAddresses(new String[] { cu.Account__r.Email_Address__c });
                
                // Add CC recipients if provided
                if(req.ccAddresses != null && String.isNotBlank(req.ccAddresses)) {
                    email.setCcAddresses(req.ccAddresses.split(','));
                }
                
                // Set email subject
                String subject = req.customSubject != null ? req.customSubject : 
                               'Statement of Account - ' + cu.Name;
                email.setSubject(subject);
                
                // Set email body
                String body = req.customBody != null ? req.customBody :
                            'Please find attached your Statement of Account for ' + cu.Name + '.\n\n' +
                            'Amount details are in ' + cu.Project__r.Project_Currency__c + '.\n\n' +
                            'This is a system generated email.';
                email.setPlainTextBody(body);
                
                // Attach the PDF
                Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
                attachment.setFileName('Statement_of_Account_' + cu.Name + '_' + 
                                    DateTime.now().format('dd-MM-yyyy') + '.pdf');
                attachment.setBody(pdfBlob);
                attachment.setContentType('application/pdf');
                email.setFileAttachments(new Messaging.EmailFileAttachment[] { attachment });
                
                // Send email
                //Messaging.SendEmailResult[] sendResults = Messaging.sendEmail(new Messaging.SingleEmailMessage[] { email }); //Disabled_Email_Activity - 01/08/2025
                Messaging.SendEmailResult[] sendResults = new list<Messaging.SendEmailResult>(); // Added Disabled_Email_Activity - 01/08/2025 
                
                if(sendResults[0].isSuccess()) {
                    // Create EmailMessage record
                    EmailMessage emailRecord = new EmailMessage();emailRecord.ToAddress = cu.Account__r.Email_Address__c; emailRecord.CcAddress = req.ccAddresses; emailRecord.Subject = subject; emailRecord.TextBody = body; emailRecord.RelatedToId = cu.Account__c; emailRecord.Status = '3'; // Sent
                    insert emailRecord;
                    
                    // Set success result
                    result.success = true;
                    result.message = 'Email sent successfully';
                } else {
                    result.success = false;
                    result.message = 'Failed to send email: ' + sendResults[0].getErrors()[0].getMessage();
                }
                
            } catch(Exception e) {
                result.success = false;
                result.message = 'Error: ' + e.getMessage();
            }
            
            results.add(result);
        }
        
        return results;
    }
    
    // Input request class
    public class Request {
        @InvocableVariable(required=true label='Customer Unit ID' description='ID of the Customer Unit')
        public Id customerUnitId;
        
        @InvocableVariable(required=false label='CC Email Addresses' 
                          description='Comma-separated list of CC email addresses')
        public String ccAddresses;
        
        @InvocableVariable(required=false label='Custom Subject' 
                          description='Custom email subject line')
        public String customSubject;
        
        @InvocableVariable(required=false label='Custom Body' 
                          description='Custom email body text')
        public String customBody;
    }
    
    // Output result class
    public class Result {
        @InvocableVariable(label='Success' description='Whether the email was sent successfully')
        public Boolean success;
        
        @InvocableVariable(label='Message' description='Success or error message')
        public String message;
    }
    
    // Custom exception class
    public class CustomException extends Exception {}
}