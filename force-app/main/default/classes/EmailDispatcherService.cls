/**********************************************************************************************************
* Class Name: EmailDispatcherService
* Description : Common Class for Sending an Email
* Test Class : EmailDispatcherServiceTest
*************************************************************************************************************/
public without sharing class EmailDispatcherService {
    
    /*********************************************************************************
* Method Name: SendEmailWithTemplateId
* Description : @InvocableMethod Tobe utilized from Flow
*****************************************************************************************************************************************/
    @InvocableMethod(label = 'SendEmailCustom' description = 'Common Class for Sending Email =>EmailDispatcherService.SendEmailCustom')
    public static void SendEmailCustom(List<EmailMessageWrapper> emailData){
        SendEmailInChunks(emailData);
    }
    
    /*****************************************************************************************************************************************
*  Method Name: SendEmailInChunks
* Description : Split he Wraper in chunks and Send Email Asychronously
******************************************************************************************************************************************/
    public static void  SendEmailInChunks(List<EmailMessageWrapper> EmailMessageList) {
        if(EmailMessageList.size() > Integer.valueOf(System.label.EmailDispatcher_Message_Size)){
            Database.ExecuteBatch(new EmailDispatcherBatch(EmailMessageList),Integer.valueOf(System.label.EmailDispatcher_Batch_Size));  
        }else{
            SendEmail(EmailMessageList);
        }
    }
    
    /****************************************************************************************************
* Method Name: SendEmail
* Description : Common Method To Decide which Email Message to be Utilized (Single /Mass)
******************************************************************************************************/
    public static void SendEmail(List<EmailMessageWrapper> emailDataLst){
        try{
            system.debug('System.OrgLimits.getMap()=='+System.OrgLimits.getMap().get('SingleEmail'));//OrgLimit[SingleEmail: consumed 0 of 5000]  == OrgLimit[SingleEmail: consumed 5000 of 5000] 
            system.debug('System.OrgLimits.getMap()=='+System.OrgLimits.getMap().get('MassEmail')); //OrgLimit[MassEmail: consumed 0 of 5000]
            Map<string,id> orgWideEmailVsIdMap = new Map<string,id>();
            Map<id,List<id>> ObjWhatIdVsContentVersionIdsMap = new Map<id,List<id>>();
            Map<id,string> orgWideIdVsEmailAddressMap = new Map<id,string>();
            List<string> senderDisplayNameLst = new List<string>();
            List<string> bccAddresssLst = new List<string>();
            List<Messaging.SingleEmailMessage> singleEmailMessageLst = new  List<Messaging.SingleEmailMessage>();
            List<Messaging.MassEmailMessage> MassEmailMessageLst = new  List<Messaging.MassEmailMessage>();
            Messaging.SingleEmailMessage email;
            Messaging.MassEmailMessage massEmail = new Messaging.MassEmailMessage();
            EmailFlagMaster__mdt emailFlagger = new EmailFlagMaster__mdt();
            for(EmailMessageWrapper eachEmailData: emailDataLst){
                senderDisplayNameLst.add(eachEmailData.senderDisplayName);
            }
            for(OrgWideEmailAddress eachOrgWideEmail : [select Id,Address,DisplayName from OrgWideEmailAddress where DisplayName IN:senderDisplayNameLst AND IsVerified = true ]){
                orgWideEmailVsIdMap.put(eachOrgWideEmail.DisplayName,eachOrgWideEmail.id);
                orgWideIdVsEmailAddressMap.put(eachOrgWideEmail.id, eachOrgWideEmail.Address);
            }
            
            for(EmailMessageWrapper eachEmailData: emailDataLst){
                emailFlagger =EmailFlagMaster__mdt.getInstance(eachEmailData.emailFlagMasterName);
                if(emailFlagger !=null  && !emailFlagger.Disable__c && !eachEmailData.toAddress.isEmpty()){
                    if(eachEmailData.isMassEmail && //eachEmailData.targetObjectId !=null && eachEmailData.whatId ==null && 
                       (eachEmailData.targetObjectId.getSObjectType().getDescribe().getName() =='Contact' || 
                        eachEmailData.targetObjectId.getSObjectType().getDescribe().getName() =='Lead' ||
                        eachEmailData.targetObjectId.getSObjectType().getDescribe().getName() =='User' ) ){ 
                            massEmail = new Messaging.MassEmailMessage();
                            massEmail.setTargetObjectIds(new List<id>{eachEmailData.targetObjectId});
                            if(eachEmailData.templateId !=null){
                                massEmail.setTemplateId(eachEmailData.templateId);
                            }
                            massEmail.setSaveAsActivity(false);
                            MassEmailMessageLst.add(massEmail);
                        }else{
                            email = new Messaging.SingleEmailMessage();
                            if (eachEmailData.senderDisplayName!=null && orgWideEmailVsIdMap.containsKey(eachEmailData.senderDisplayName)) {
                                email.setOrgWideEmailAddressId(orgWideEmailVsIdMap.get(eachEmailData.senderDisplayName));
                            }
                            if(!eachEmailData.toAddress.isEmpty()){
                                email.setToAddresses(eachEmailData.toAddress); 
                            }
                            if(!eachEmailData.ccAddress.isEmpty()){
                                email.setCcAddresses(eachEmailData.ccAddress); 
                            }
                            if(!eachEmailData.bccAddress.isEmpty()){
                                bccAddresssLst.addall(eachEmailData.bccAddress);
                            }
                            if(emailFlagger.Bcc__c !=null){
                                bccAddresssLst.addall(emailFlagger.Bcc__c.split(';'));
                            }
                            if(!bccAddresssLst.isEmpty()){
                                email.setBccAddresses(bccAddresssLst); 
                            }
                            if (eachEmailData.whatId != null) {
                                email.setWhatId(eachEmailData.whatId);
                            }
                            email.setTargetObjectId(eachEmailData.targetObjectId);
                            email.setTreatTargetObjectAsRecipient(false); 
                            if(eachEmailData.templateId != null){
                                Messaging.SingleEmailMessage renderResult = Messaging.renderStoredEmailTemplate(eachEmailData.templateId, NULL, eachEmailData.whatId );
                                email.setSubject(renderResult.getSubject());
                                if(renderResult.getHtmlBody() == NULL){
                                    email.setPlainTextBody(renderResult.getPlainTextBody());  
                                }else{
                                    email.setHtmlBody(renderResult.getHtmlBody());
                                }
                                email.setTemplateId(eachEmailData.templateId);   
                            } else {
                                email.setSubject(eachEmailData.emailSubject);
                                if(eachEmailData.isPlainText){
                                    email.setPlainTextBody(eachEmailData.emailbody);
                                }else{
                                    email.setHtmlBody(eachEmailData.emailbody);
                                }
                            }
                            // Attach the file using its ID
                            if(!eachEmailData.contentVersionIdLst.IsEmpty()){
                                email.setEntityAttachments(eachEmailData.contentVersionIdLst);
                                if (eachEmailData.whatId != null) {
                                    ObjWhatIdVsContentVersionIdsMap.put(eachEmailData.whatId,eachEmailData.contentVersionIdLst);
                                }
                            }
                            email.setSaveAsActivity(eachEmailData.SaveAsActivity);
                            singleEmailMessageLst.add(email);
                        }
                }
            }
            Messaging.SendEmailResult[] results;
            Messaging.SendEmailResult[] MassEmailResults;
            if(!singleEmailMessageLst.isEmpty()){
                if(string.valueOf(System.OrgLimits.getMap().get('SingleEmail')) == 'OrgLimit[SingleEmail: consumed 5000 of 5000]'){
                    createExceptionForEmail(emailDataLst,'SendEmail.singleEmailMessageLst', 'Single Email LIMIT Reached',null);
                }else{
                    results = Messaging.sendEmail(singleEmailMessageLst);
                }
            }
            if(!MassEmailMessageLst.isEmpty()){
                if(string.valueOf(System.OrgLimits.getMap().get('MassEmail')) == 'OrgLimit[MassEmail: consumed 5000 of 5000]'){
                    createExceptionForEmail(emailDataLst,'SendEmail.MassEmailMessageLst', 'Mass Email LIMIT Reached',null);
                }else{
                    MassEmailResults =Messaging.sendEmail(MassEmailMessageLst);
                }
            }
            
            logResults(results, MassEmailResults, singleEmailMessageLst, MassEmailMessageLst,orgWideIdVsEmailAddressMap,ObjWhatIdVsContentVersionIdsMap); 
            
        }catch(exception ex){
            string error ='Error in EmailDispatcherService.SendEmail=='+ex.getMessage()+'==ON LINE=='+ex.getLineNumber();
            createExceptionForEmail(null,'EmailDispatcherService.SendEmail',null,new List<string>{error});
            system.debug(LoggingLevel.DEBUG, error);
        }
    }
    
    /**************************************************************************************************************
* Method Name: logResults
* Description : Method to log the emails
**************************************************************************************************************/ 
    private static void logResults(Messaging.SendEmailResult[] results ,Messaging.SendEmailResult[] MassResultMail, 
                                   List<Messaging.SingleEmailMessage> singleEmailMessageLst, List<Messaging.MassEmailMessage> MassEmailMessageLst,
                                   Map<id,string> orgWideIdVsEmailAddressMap,Map<id,List<id>> ObjWhatIdVsContentVersionIdsMap )
    {
        string errorMessage;
        id parentEntityId;
        List<string> errorList = new List<string>(); 
        List<EmailDispatcherLoggerHelper.EmaiLogWrapper> EmailLogToInsert = new List<EmailDispatcherLoggerHelper.EmaiLogWrapper>();
        //convert ctv to cdMap
        Map<id,id> ctvIdVsLinkedEntityIdMap = new Map<id,id>();
        Map<id,List<id>> ObjWhatIdVsContentDocumentIdsMap  = new Map<id,List<id>>();
        if(results !=null){
            for (Messaging.SendEmailResult resultMail : results) {
                if (resultMail.isSuccess()) {
                    System.debug(LoggingLevel.DEBUG,'Single Email sent successfully.');
                } else {
                    errorMessage ='Failed to send Single email:==' + resultMail.getErrors()[0].getMessage();
                    errorList.add(errorMessage);
                    System.debug(LoggingLevel.DEBUG,errorMessage); 
                }
            }
        }
        if(MassResultMail !=null){
            for (Messaging.SendEmailResult resultMail : MassResultMail) {
                if (resultMail.isSuccess()) {
                    System.debug(LoggingLevel.DEBUG,'Mass Email sent successfully.');
                } else {
                    errorMessage ='Failed to send Mass email:==' + resultMail.getErrors()[0].getMessage();
                    errorList.add(errorMessage);
                    System.debug(LoggingLevel.DEBUG,errorMessage); 
                }
            }
        }
        if(!errorList.isEmpty()){
            createExceptionForEmail(null,'SendEmail.logResults', null,errorList);
        }
        
        for(id eachObjId: ObjWhatIdVsContentVersionIdsMap.Keyset()){
            for(id eachctvId: ObjWhatIdVsContentVersionIdsMap.get(eachObjId)){
                ctvIdVsLinkedEntityIdMap.put(eachctvId,eachObjId);
            }
        }
        for(ContentVersion eachCTV :[SELECT Id, ContentDocumentId FROM ContentVersion where id IN:ctvIdVsLinkedEntityIdMap.KeySet()]){
            if(ObjWhatIdVsContentDocumentIdsMap.containsKey(ctvIdVsLinkedEntityIdMap.get(eachCTV.id))){
                ObjWhatIdVsContentDocumentIdsMap.get(ctvIdVsLinkedEntityIdMap.get(eachCTV.id)).add(eachCTV.ContentDocumentId);
            }else{
                ObjWhatIdVsContentDocumentIdsMap.put(ctvIdVsLinkedEntityIdMap.get(eachCTV.id), new List<id> {eachCTV.ContentDocumentId });
            }
        }
        List<id>ContentDocumentIdLst = new List<id>();
        for (Messaging.SingleEmailMessage eachEmailMessageSent : singleEmailMessageLst) {
            parentEntityId =(eachEmailMessageSent.whatId !=null ?eachEmailMessageSent.whatId : eachEmailMessageSent.targetObjectId);
            ContentDocumentIdLst = new List<id>();
            if(parentEntityId !=null && ObjWhatIdVsContentDocumentIdsMap.containsKey(parentEntityId)){
                ContentDocumentIdLst =ObjWhatIdVsContentDocumentIdsMap.get(parentEntityId);
            }
            EmailLogToInsert.add(EmailDispatcherLoggerHelper.generateEmailLogWrapper(parentEntityId,eachEmailMessageSent,orgWideIdVsEmailAddressMap,
                                                                                     ContentDocumentIdLst));
        }
        for (Messaging.MassEmailMessage eachEmailMessageSent : MassEmailMessageLst) {
            system.debug(LoggingLevel.DEBUG,'Test ==>'+eachEmailMessageSent.getSubject());
            system.debug(LoggingLevel.DEBUG,'Test ==>'+eachEmailMessageSent.gettargetObjectIds());
            system.debug(LoggingLevel.DEBUG,'Test ==>'+eachEmailMessageSent.getTemplateId());
        }
        EmailDispatcherLoggerHelper.createEmailLogs(EmailLogToInsert);
    }
    
    
    /********************************************************************************************************************
* Method Name: createExceptionForEmail
* Description : Method to Create Exception Log , of the 
*************************************************************************************************************************/   
    Public static void createExceptionForEmail(List<EmailMessageWrapper> emailDataLst ,string MethodName, string Message,List<string> errorList){
        List<Exception__c> exceptionLstToInsert = new List<Exception__c>();
        Exception__c excepRec = new Exception__c();
        if(emailDataLst!=null && !emailDataLst.isEmpty()){
            for(EmailMessageWrapper eachEmailData: emailDataLst){
                excepRec = new Exception__c();
                excepRec.Class_Name__c='EmailDispatcherService';
                excepRec.Method_Name__c=MethodName;
                excepRec.Sobject_Id__c=(eachEmailData.whatId !=null && eachEmailData.targetObjectId !=null )? 
                    (eachEmailData.whatId !=null ?eachEmailData.whatId : eachEmailData.targetObjectId) : null;
                excepRec.Message__c =Message;
                exceptionLstToInsert.add(excepRec);
            }
        }else{
            for(String eachErrorMessage: errorList){
                excepRec = new Exception__c();
                excepRec.Class_Name__c='EmailDispatcherService'; 
                excepRec.Method_Name__c=MethodName;
                excepRec.Message__c =eachErrorMessage;
                exceptionLstToInsert.add(excepRec);  
            }
        }
        if(!exceptionLstToInsert.isEmpty()){
            insert exceptionLstToInsert;
        }
    }
    
    /*************************************************Wrapper Class***************************************************/
    public class EmailMessageWrapper{
        @InvocableVariable public string emailFlagMasterName;
        @InvocableVariable public List<string> toAddress = new List<string>();
        @InvocableVariable public List<string> ccAddress = new List<string>();
        @InvocableVariable public List<string> bccAddress = new List<string>();
        @InvocableVariable public List<Id> contentVersionIdLst = new List<Id>(); // Should be a ContentVersion Id  Only for Attaching Files in the email.
        @InvocableVariable public boolean isMassEmail =false;
        @InvocableVariable public string senderDisplayName ='Samana No Reply';
        @InvocableVariable public string emailSubject;
        @InvocableVariable public boolean isPlainText =false;
        @InvocableVariable public string emailbody;
        @InvocableVariable public id templateId;
        @InvocableVariable public id targetObjectId; //Contact/Lead //Person Account
        @InvocableVariable public id whatId;  //All Object
        @InvocableVariable public boolean SaveAsActivity =false;//email.setSaveAsActivity(false);
    }
}