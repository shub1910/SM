public with sharing class sendReceiptEmailController {

    @AuraEnabled
    public static String checkReceiptGeneratedOrNot(String recId){
        try {
            List<Document__c> documentsList = [SELECT Id, Name,Document_Type__c,Receipt__c,Receipt__r.Id, 
                                           (SELECT ContentDocumentId, ContentDocument.Title FROM ContentDocumentLinks)
                                           FROM Document__c 
                                           WHERE Document_Type__c = 'Receipt' AND Receipt__c = :recId
                                           ];
            Receipt__c rec = [Select Id, Name,Customer_Unit__c, Customer_Unit__r.Account__c from Receipt__c where id =: recId];
            String returnStr = '{"isDocGenerated" : ';
            returnStr += documentsList.size() > 0 ? 'true' : 'false';
            returnStr += ', "isCustomerExist" : ';
            returnStr += rec.Customer_Unit__r.Account__c != null ? 'true' : 'false';
            returnStr += '}';
            return returnStr;
        }catch(Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static string sendEmailForReceiptACK(String recId){
        try {
            EmailMessage mail = new EmailMessage();
            String contentValue = '';
            Receipt__c recDetails = [Select Id, Name, Customer_Unit__r.Project__r.Name, Customer_Unit__r.Name, Receipt_Amount_Number__c, Applied_Amount_Number__c, Receipt_Category__c,Receipt_Date__c, Currency__c,
                                     Sales_Booking__c,Customer_Unit__r.Account__r.Name, Customer_Unit__r.Account__r.Email_Address__c,
                                     Customer_Unit__r.Sales_Booking__r.Sales_Executive_1__r.Email,Customer_Unit__r.Sales_Booking__r.Sales_Manager__r.Email,
                                     (SELECT Id,Receipt__c,Document_Type__c,File_URL__c,FileExtension__c FROM Documents__r WHERE Document_Type__c = 'Receipt' LIMIT 1)
                                    from Receipt__c where Customer_Unit__c != null and Id =:recId];
            
            String primaryBuyerEmailAddress = recDetails.Customer_Unit__r.Account__r.Email_Address__c;
            String salesManagerEmailAddress = recDetails.Customer_Unit__r.Sales_Booking__r.Sales_Manager__r.Email;
            String salesExecutiveEmailAddress = recDetails.Customer_Unit__r.Sales_Booking__r.Sales_Executive_1__r.Email;
            List<String> ccAddressList = new List<String>();
            //ccAddressList.add('crm@samana-group.com');
            if(!String.isBlank(salesManagerEmailAddress)){
                ccAddressList.add(salesManagerEmailAddress);
            }
            if(!String.isBlank(salesExecutiveEmailAddress)){
                ccAddressList.add(salesExecutiveEmailAddress);
            }
            String fromAddress = 'crm@samana-group.com';
            String fromName  = 'Samana Developers';
            EmailTemplate selectedTemplate = [SELECT ID, Subject, Body, HtmlValue, TemplateType FROM EmailTemplate WHERE DeveloperName = 'Receipt_Acknowledgement' limit 1];
            List<Attachment> attachmentList = new List<Attachment>();
            for(Document__c files : recDetails.Documents__r){
               /* System.debug('files'+ files);
                SendEmailBatch.FileData data = new SendEmailBatch.FileData();
                String spData = '';
                
                if(files.Document_Type__c == 'Receipt'){
                    if(!test.isRunningTest()){
                        spData = JSON.serialize(SharepointIntegrationHelper.getSharepointFileByUniqueId(files.Id));
                    }else{
                        SharepointIntegrationHelper.FileDataResponse wrap = new SharepointIntegrationHelper.FileDataResponse();
                        wrap.FileName = 'test - Receipt';
                        wrap.ContentType = 'application/pdf';
                        wrap.Content = 'JVBERi0xLjUNCiW1tbW1DQoxIDAgb2JqDQo8PC9UeXBlL0NhdGFsb2cvUGFnZXMgMiAwIFIvTGFuZyhlbi1VUykgL1N0cnVjdFRyZWVSb290IDQwIDAgUi9NYXJrSW5mbzw8L01hcmtlZCB0cnVlPj4+Pg0KZW5kb2JqDQoyIDAgb2JqDQo8PC9UeXBlL1BhZ2VzL0NvdW50IDEvS2lkc1sgMyAwIFJdID4+DQplbmRvYmoNCjMgMCBvYmoNCjw8L1R5cGUvUGFnZS9QYXJlbnQgMiAwIFIvUmVzb3VyY2VzPDwvRm9udDw8L0YxIDUgMCBSL0YyIDkgMCB';
                        spData = JSON.serialize(wrap);
                    }
                    if(spData != null) {
                        data = (SendEmailBatch.FileData) JSON.deserialize(spData, SendEmailBatch.FileData.class);
                        System.debug('data '+data);
                        Attachment att=new Attachment();
                        if(data != null) {
                            att.Body= EncodingUtil.base64Decode(data.Content);
                            att.Name=data.FileName+'.'+data.ContentType.substringAfter('/');
                            att.parentId=files.Receipt__c;
                            attachmentList.add(att);
                        }
                    }
                }*/
                
            }
            System.debug('attachmentList '+attachmentList);
            if(selectedTemplate.HtmlValue != null){
                contentValue = selectedTemplate.HtmlValue;
                contentValue = recDetails.Customer_Unit__r.Account__c != null ? contentValue.replace('BuyerName', recDetails.Customer_Unit__r.Account__r.Name) : contentValue.replace('BuyerName', '');
                contentValue = recDetails.Customer_Unit__r.Project__r.Name != null ? contentValue.replace('projName', String.valueOf(recDetails.Customer_Unit__r.Project__r.Name)) : contentValue.replace('projName', '');
                contentValue = contentValue.replace('unitNo', recDetails.Customer_Unit__r.Name);
                contentValue = contentValue.replace('recAmount', String.valueOf(recDetails.Receipt_Amount_Number__c));
                Datetime glDateTime = DateTime.newInstance(recDetails.Receipt_Date__c.year(), recDetails.Receipt_Date__c.month(), recDetails.Receipt_Date__c.day());
                	String glformattedDate = glDateTime.format('dd')+'-'+glDateTime.format('MMMM').left(3).toUpperCase()+'-'+glDateTime.format('yyyy');
                contentValue = contentValue.replace('recDate', glformattedDate);
              /*  mail.HtmlBody = contentValue; */
            }
            selectedTemplate.Subject = selectedTemplate.Subject.replace('UnitNumber', recDetails.Customer_Unit__r.Name);
            //mail = CreateSendGridEmailService.createSendGridRequest(contentValue, selectedTemplate.Subject, primaryBuyerEmailAddress , recDetails.Id , attachmentList);
            //mail = CreateSendGridEmailService.createSendGridRequestFromAddress(contentValue,selectedTemplate.Subject, primaryBuyerEmailAddress, recDetails.Id, fromAddress, fromName, attachmentList, ccAddressList, null);
            /* update customer unit to Cancellation_Notice_Sent__c as a true */
            if(recDetails.Documents__r.size() > 0 && mail != null){
                Receipt__c recUp = new Receipt__c();
                recUp.Id = recId;
                recUp.Receipt_ACK_Sent__c = true;
                update recUp;
                return 'success';
            }else{
                return 'failure';
            }

            
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

}