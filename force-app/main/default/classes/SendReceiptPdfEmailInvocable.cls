/**
* @Test Class Name : SendReceiptPdfEmailInvocableTes.cls
* @Description : Invocable class to send Reciept Emails
* @Author :Akshay Khairnar
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Jan 18, 2026 |   | Initial Version
**/

public class SendReceiptPdfEmailInvocable {

    public class FlowInput {
        @InvocableVariable(required=true)
        public Id customerUnitId;

        @InvocableVariable(required=true)
        public List<Id> receiptIds;
    }

    @InvocableMethod(label='Send Receipt Emails')
    public static void sendReceiptPdfs(List<FlowInput> inputs) {

        if (inputs == null || inputs.isEmpty()) {
            return;
        }

        FlowInput input = inputs[0];

        // Validation
        if (input.receiptIds == null || input.receiptIds.isEmpty()) {
            throw new AuraHandledException('No receipts selected.');
        }

        if (input.receiptIds.size() > 5) {
            throw new AuraHandledException('You can select a maximum of 5 receipts.');
        }

        //  CUSTOMER UNIT 
        Customer_Unit__c cu = [
            SELECT Id, Name, Project_Name__c, Sales_Booking__c,Sales_Booking__r.Name, Account__c, Account__r.Email_Address__c
            FROM Customer_Unit__c
            WHERE Id = :input.customerUnitId
            LIMIT 1
        ];

        if (cu.Account__r == null || String.isBlank(cu.Account__r.Email_Address__c)) {
            throw new AuraHandledException('The related Account does not have an Email Address.');
        }

        String toEmail = cu.Account__r.Email_Address__c;

       
        // ORG WIDE EMAIL
        OrgWideEmailAddress owea = [ SELECT Id, Address  FROM OrgWideEmailAddress WHERE Address = 'samana_noreply@samanadevelopers.com' LIMIT 1 ];


        //  EMAIL TEMPLATE
        EmailTemplate template = [SELECT Id, Subject,HtmlValue, Body FROM EmailTemplate WHERE DeveloperName = 'Send_Receipt_HTML_Email_Template' LIMIT 1  ];

        String finalSubject = template.Subject;
        String finalBody    = template.HtmlValue;

        Map<String, String> mergeMap = new Map<String, String>{
            '{!Customer_Unit__c.Name}' =>
                cu.Name != null ? cu.Name : '',
            '{!Customer_Unit__c.Project_Name__c}' =>
                cu.Project_Name__c != null ? cu.Project_Name__c : '',
            '{!Customer_Unit__c.Sales_Booking__c}' =>
                cu.Sales_Booking__r.Name != null ? String.valueOf(cu.Sales_Booking__r.Name) : ''
        };

        for (String key : mergeMap.keySet()) {
            finalSubject = finalSubject.replace(key, mergeMap.get(key));
            finalBody    = finalBody.replace(key, mergeMap.get(key));
        }

        //    PDF GENERATION
        Map<String, Blob> pdfFiles = new Map<String, Blob>();
        List<Messaging.EmailFileAttachment> emailAttachments =
            new List<Messaging.EmailFileAttachment>();

        for (Id receiptId : input.receiptIds) {

            Blob pdfBlob;
            if (Test.isRunningTest()) {
                pdfBlob = Blob.valueOf('TEST_PDF_CONTENT');
            } else {
                PageReference pdfPage = Page.PrintReceipt;
                pdfPage.getParameters().put('recordId', receiptId);
                pdfBlob = pdfPage.getContentAsPDF();
            }

            String fileName = 'Receipt_' + receiptId + '.pdf';

            Messaging.EmailFileAttachment efa = new Messaging.EmailFileAttachment();
            efa.setFileName(fileName);
            efa.setBody(pdfBlob);
            efa.setContentType('application/pdf');
            emailAttachments.add(efa);

            pdfFiles.put(fileName, pdfBlob);
        }

        // SEND EMAIL
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(new List<String>{ toEmail });
        email.setOrgWideEmailAddressId(owea.Id);
        email.setSubject(finalSubject);
        email.setHtmlBody(finalBody);
        email.setWhatId(input.customerUnitId);
        email.setTreatTargetObjectAsRecipient(false);
        email.setSaveAsActivity(false);
        email.setFileAttachments(emailAttachments);

        if (!Test.isRunningTest()) {
            Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ email });
        }

        // EMAIL MESSAGE
        EmailMessage em = new EmailMessage();
        em.Subject = finalSubject;
        em.HtmlBody = finalBody;
        em.FromAddress = owea.Address;
        em.FromName = 'Samana Developers';
        em.ToAddress = toEmail;
        em.Incoming = false;
        em.Status = '3';
        em.Customer_Unit__c = input.customerUnitId;
        em.RelatedToId = input.customerUnitId;
        em.MessageDate = System.now();

        insert em;


        // ATTACH PDFs TO EMAILMESSAGE
        List<ContentVersion> contentVersions = new List<ContentVersion>();

        for (String fileName : pdfFiles.keySet()) {
            ContentVersion cv = new ContentVersion();
            cv.Title = fileName;
            cv.PathOnClient = fileName;
            cv.VersionData = pdfFiles.get(fileName);
            contentVersions.add(cv);
        }

        insert contentVersions;

        List<ContentDocumentLink> links = new List<ContentDocumentLink>();

        for (ContentVersion cv :
             [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id IN :contentVersions]) {

            ContentDocumentLink cdl = new ContentDocumentLink();
            cdl.ContentDocumentId = cv.ContentDocumentId;
            cdl.LinkedEntityId = em.Id;
            cdl.ShareType = 'V';
            links.add(cdl);
        }

        insert links;
    }
}