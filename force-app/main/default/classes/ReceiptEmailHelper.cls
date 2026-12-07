public without sharing class ReceiptEmailHelper {

    // -----------------------------
    // Synchronous entry point
    // -----------------------------
    public static void prepareAndSendEmails(List<Id> receiptIds) {
        if (receiptIds == null || receiptIds.isEmpty()) return;
        List<Receipt__c> receipts = queryReceipts(receiptIds);
        if (receipts.isEmpty()) return;
        Map<Id, Id> receiptToContentVerId = generateAndLinkDocuments(receipts);
        sendEmails(receipts, receiptToContentVerId);

        receiptToContentVerId.clear();
    }

    // -----------------------------
    // Query receipts
    // -----------------------------
    public static List<Receipt__c> queryReceipts(List<Id> receiptIds) {
        return [SELECT Id, Name, Customer_Unit__r.Account__r.Email_Address__c, Customer_Unit__r.Account__r.Name, 
                    Customer_Unit__r.Account__r.PersonContactId, Customer_Unit__r.Sales_Booking__c, 
                    Sales_Booking__c,Sales_Booking__r.SB_Number__c  FROM Receipt__c 
                    WHERE Id IN :receiptIds
                    AND Is_Receipt_Not_Realized__c = false];
    }

    // -----------------------------
    // Generate PDFs & link ContentVersion
    // -----------------------------
    public static Map<Id, Id> generateAndLinkDocuments(List<Receipt__c> receipts) {
        Map<Id, Id> receiptToContentVerId = new Map<Id, Id>();
        Map<String, Id> receiptNameToId = new Map<String, Id>();
        List<ContentVersion> contentVersionsToInsert = new List<ContentVersion>();

        for (Receipt__c rc : receipts) {
            Blob pdfBlob;
            if (Test.isRunningTest()) {
                pdfBlob = Blob.valueOf('Test PDF Content');
            } else {
                PageReference pdfPage = Page.PrintReceipt;
                pdfPage.getParameters().put('id', rc.Id);
                pdfBlob = pdfPage.getContent();
            }

            ContentVersion cv = new ContentVersion (
                Title = rc.Name + '_PDF',
                PathOnClient = rc.Name + '.pdf',
                VersionData = pdfBlob,
                Origin = 'H',
                Document_Type__c = 'Generated Receipt'
            );
            contentVersionsToInsert.add(cv);
            receiptNameToId.put(rc.Name + '_PDF', rc.Id);
        }

        insert contentVersionsToInsert;

        Map<Id, Id> receiptToContentDocId = new Map<Id, Id>();

        for (ContentVersion cv : [SELECT Id, ContentDocumentId, Title FROM ContentVersion WHERE Id IN :contentVersionsToInsert]) {
            Id receiptId = receiptNameToId.get(cv.Title);
            if (receiptId != null) {
                receiptToContentVerId.put(receiptId, cv.Id);
                receiptToContentDocId.put(receiptId, cv.ContentDocumentId);
            }
        }

        // Create ContentDocumentLinks
        List<ContentDocumentLink> cdlToInsert = new List<ContentDocumentLink>();
        for (Id rcId : receiptToContentDocId.keySet()) {
            cdlToInsert.add(new ContentDocumentLink(
                LinkedEntityId = rcId,
                ContentDocumentId = receiptToContentDocId.get(rcId),
                ShareType = 'V',
                Visibility = 'AllUsers'
            ));
        }
        if (!cdlToInsert.isEmpty()) insert cdlToInsert;
        return receiptToContentVerId;
    }

    // -----------------------------
    // Send emails
    // -----------------------------
    public static void sendEmails(List<Receipt__c> receipts, Map<Id, Id> receiptToContentVerId) {
        if (receipts.isEmpty() || receiptToContentVerId.isEmpty()) return;
        Set<Id> sbIds = new Set<Id>();
        for (Receipt__c rc : receipts) {
            Id sbId = rc.Sales_Booking__c != null ? rc.Sales_Booking__c : rc.Customer_Unit__r.Sales_Booking__c;
            if (sbId != null) sbIds.add(sbId);
        }
        Map<Id, List<String>> buyerEmailMap = new Map<Id, List<String>>();
        for (Buyer__c byr : [SELECT Id, Sales_Booking__c, Email__c, Account__r.Email_Address__c FROM Buyer__c WHERE Sales_Booking__c IN :sbIds AND Status__c = 'Active']) {
            String buyerEmail = String.isNotBlank(byr.Account__r?.Email_Address__c) ? byr.Account__r.Email_Address__c : byr.Email__c;
            if (String.isBlank(buyerEmail)) continue;
            if (!buyerEmailMap.containsKey(byr.Sales_Booking__c)) {
                buyerEmailMap.put(byr.Sales_Booking__c, new List<String>());
            }
            buyerEmailMap.get(byr.Sales_Booking__c).add(buyerEmail);
        }
        String emailTemplateName = '';
        if (RestContext.request != null) {
            String uri = RestContext.request.requestURI;
            system.debug('uri::: '+uri);
            if (uri != null && uri.toLowerCase().contains('sendreceipt')) {
                emailTemplateName = 'CRM_IVR_Payment_Confirmation';
            }else{
                emailTemplateName = Constants.PAYMENT_CONFIRMATION_TEMPLATE;
            }
        }else{
            emailTemplateName = Constants.PAYMENT_CONFIRMATION_TEMPLATE;
        }
        system.debug('emailTemplateName:: '+emailTemplateName);
        EmailTemplate template = [ SELECT Id FROM EmailTemplate WHERE DeveloperName = :emailTemplateName LIMIT 1 ];
        List<EmailDispatcherService.EmailMessageWrapper> emailWrapperList = new List<EmailDispatcherService.EmailMessageWrapper>();
        for (Receipt__c rc : receipts) {
            Id sbId = rc.Sales_Booking__c != null ? rc.Sales_Booking__c : rc.Customer_Unit__r.Sales_Booking__c;
            List<String> toEmails = sbId != null && buyerEmailMap.containsKey(sbId) ? buyerEmailMap.get(sbId) : null;
            toEmails = toEmails != null ? new List<String>(new Set<String>(toEmails)) : null;
            if (toEmails == null || toEmails.isEmpty()) continue;
            EmailDispatcherService.EmailMessageWrapper wrapper = new EmailDispatcherService.EmailMessageWrapper();
            wrapper.toAddress = toEmails;
            wrapper.whatId = rc.Id;
            wrapper.templateId = template.Id;
            wrapper.senderDisplayName = Constants.EMAIL_SENDER_NAME;
            wrapper.isMassEmail = false;
            wrapper.SaveAsActivity = true;
            wrapper.emailFlagMasterName = Constants.EMAIL_FLAG_PRINT_RECEIPT;
            if (receiptToContentVerId.containsKey(rc.Id)) {
                wrapper.contentVersionIdLst = new List<Id>{ receiptToContentVerId.get(rc.Id) };
            }
            emailWrapperList.add(wrapper);
        }

        if (!emailWrapperList.isEmpty()) {
            EmailDispatcherService.SendEmailInChunks(emailWrapperList);
            System.debug('Emails sent for receipts: ' + emailWrapperList.size());
        }
        buyerEmailMap.clear();
    }
}