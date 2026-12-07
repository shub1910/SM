public without sharing class GenerateReceiptAndSendMail {
    public static void sendPDFEmailAttachment(Id recordId) {

        String customerName;
        String emailAddress;
        OrgWideEmailAddress owea = [SELECT Id, DisplayName FROM OrgWideEmailAddress WHERE DisplayName = 'Samana No Reply' LIMIT 1];
        Receipt__c receipt=[SELECT Id,Name,Sales_Booking__c,EOI__r.First_Name__c,EOI__r.Email_Address__c,   Customer_Unit__c from Receipt__c where id=: recordId];
        if(receipt.Sales_Booking__c !=null){
            List<Buyer__c> buyerList= [SELECT Id,Name,Email__c from Buyer__c where Sales_Booking__c =:receipt.Sales_Booking__c AND Primary_Party__c = true ];
            customerName=buyerList[0].Name;
            emailAddress=buyerList[0].Email__c;
        }else{
            customerName=receipt.EOI__r.First_Name__c;
            emailAddress=receipt.EOI__r.Email_Address__c;
        }
        PageReference pdfPage = Page.PrintReceipt;
        pdfPage.getParameters().put('id', recordId);
        
        Blob pdfBlob;
        if (Test.isRunningTest()) {
            pdfBlob = Blob.valueOf('Test PDF Content');
        } else {
            pdfBlob = pdfPage.getContent();
        }
        System.debug('pdfBlob ==>'+pdfBlob);
        ContentVersion contentVersion = new ContentVersion(
            // Title = 'Record_' + recordId + '_PDF',
            // PathOnClient = 'Record_' + recordId + '.pdf',
            Title = receipt.Name + '_PDF',
            PathOnClient =receipt.Name + '.pdf',
            VersionData = pdfBlob,
            Origin = 'H',
            Document_Type__c = 'Generated Receipt'
        );
        insert contentVersion;
        System.debug('contentVersion ==>'+contentVersion);

        contentVersion = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id];

        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.LinkedEntityId = recordId; // Attach to a specific record (e.g., Account, Opportunity)
        cdl.ContentDocumentId = contentVersion.ContentDocumentId; // File (ContentDocument) ID
        cdl.ShareType = 'V'; // Viewer ('V'), Collaborator ('C'), Inferred ('I')
        cdl.Visibility = 'AllUsers'; // Options: AllUsers, InternalUsers, SharedUsers
        insert cdl; 

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setSubject('Your Receipt ' + receipt.Name + ' has been Generated');
        String emailBody =  '<html><body style="font-family: Arial, sans-serif; line-height: 1.5; color: #333;">' +
                            '<p>Dear '+customerName+',</p>' +
                            '<p>Thank you for your recent transaction. Please find your receipt attached for your reference.</p>' +
                            // '<p>If you have any questions, feel free to reach out.</p>' +
                            '<p>Best regards,<br>' +
                            'Samana Developers</p>' +
                            '</body></html>';

        // email.setPlainTextBody(emailBody);
        email.setHtmlBody(emailBody);
        String testMailAddress = System.Label.TestingMailAddress;
        Set<String> ccMailAddresses = new Set<String> ();
        String[] toAddresses = new String[]{emailAddress};
        if(String.isNotBlank(testMailAddress) && testMailAddress != ',')  {
            ccMailAddresses.add(testMailAddress);
        }
        email.setToAddresses(toAddresses);

        List<String> ccaddress = new List<String>();
        if(!ccMailAddresses.isEmpty()) {
            ccaddress.addAll(ccMailAddresses);
            email.setBccAddresses(ccaddress);
        }
        email.setOrgWideEmailAddressId(owea.Id);
        Messaging.EmailFileAttachment efa = new Messaging.EmailFileAttachment();
        // efa.setFileName('Record_' + recordId + '.pdf');
        efa.setFileName(receipt.Name + '.pdf');
        efa.setBody(pdfBlob);
        email.setFileAttachments(new Messaging.EmailFileAttachment[]{efa});
        
        try {
            //Messaging.sendEmail(new Messaging.SingleEmailMessage[]{email}); //Disabled_Email_Activity - 01/08/2025
            System.debug('Email with PDF receipt sent successfully');
        } catch (Exception e) {
            System.debug('Error sending email: ' + e.getMessage());
        }
    }
    @InvocableMethod(label='Generate Receipt And Send mail' description='Generate Receipt And Send mail')
    public static void sendReceiptForRecord(List<Id> recordId) {
       
        system.debug('recordId: '+recordId);
        if(recordId != null && recordId[0] != null){
            sendPDFEmailAttachment(recordId[0]);
        }
       
    }
}