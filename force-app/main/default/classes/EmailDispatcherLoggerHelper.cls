/**********************************************************************************************************
* Class Name: EmailDispatcherLoggerHelper
* Description : Class for Logging the Emails Sent
* Test Class : EmailDispatcherServiceTest
*************************************************************************************************************/
public class EmailDispatcherLoggerHelper {
    public static String apiName;
    
    /**********************************************************************************************************
* Method Name: generateEmailLogWrapper
* Description : Method to generate the Wrapper
*************************************************************************************************************/
    public static EmaiLogWrapper generateEmailLogWrapper(String recordId, Messaging.SingleEmailMessage mail, Map<id,string> orgWideIdVsEmailAddressMap,
                                                         List<id> ContentDocumentIdLst) 
    {
        EmaiLogWrapper wrapper = new EmaiLogWrapper();
        EmailMessage em = new EmailMessage();
        em.Subject = mail.getSubject();
        em.HtmlBody = mail.getHtmlBody();
        em.TextBody = mail.getPlainTextBody();
        em.FromAddress = orgWideIdVsEmailAddressMap.get(mail.getOrgWideEmailAddressId());
        em.ToAddress = (mail.getToAddresses() != null) ? String.join(mail.getToAddresses(), ';') : null;
        em.CcAddress = (mail.getCcAddresses() != null) ? String.join(mail.getCcAddresses(), ';') : null;
        em.BccAddress = (mail.getBccAddresses() != null) ? String.join(mail.getBccAddresses(), ';') : null;
        em.Status = '3';
        em.Incoming = false;
        em.MessageDate = System.now();
        wrapper.messagedata = em;
        if(recordId !=null){
            wrapper.parentId = recordId;
            apiName = wrapper.parentId.getSObjectType().getDescribe().getName();
            if(!apiName.equalsIgnoreCase('Customer_Unit__c') && !apiName.equalsIgnoreCase('Contact') &&   //Customer Unit is a not of Related Id Polymorpic field
               !apiName.equalsIgnoreCase('Lead')  &&  !apiName.equalsIgnoreCase('User')){    
                   em.RelatedToId = recordId; 
               }
            if(apiName !=null){                                               
                if( apiName.equalsIgnoreCase('Customer_Unit__c')) {
                    em.Customer_Unit__c =recordId;
                }else if( apiName.equalsIgnoreCase('Agency__c')){
                    em.Agency__c =recordId;
                }else if( apiName.equalsIgnoreCase('Buyer__c')){
                    em.Buyer__c =recordId;
                }else if( apiName.equalsIgnoreCase('Agency_Onboarding__c')){
                    em.Agency_Onboarding__c =recordId;
                }else if( apiName.equalsIgnoreCase('Receipt__c')){
                    em.Receipt__c =recordId;
                }else if( apiName.equalsIgnoreCase('Case__c')){
                    em.Case__c =recordId;
                }else if( apiName.equalsIgnoreCase('Calling_List__c')){
                    em.Calling_List__c =recordId;
                }else if( apiName.equalsIgnoreCase('Account')){
                    em.Account__c =recordId;
                }
            }
             wrapper.messagedata = em;
        }
        if(ContentDocumentIdLst !=null && !ContentDocumentIdLst.isEmpty()){
            wrapper.contentDocumentIds = ContentDocumentIdLst;
        }
        return wrapper;
    }
    
    /**********************************************************************************************************
* Method Name: createEmailLogs
* Description : Method to  Insert emails and attachments based on parentId, using a single list of wrappers
*************************************************************************************************************/
    public static void createEmailLogs(List<EmaiLogWrapper> EamilLogwrapperLst) {
        try {
            if (EamilLogwrapperLst == null || EamilLogwrapperLst.isEmpty()){
                return;  
            } 
            List<EmailMessage> emailsToInsert = new List<EmailMessage>();
            Map<String, Id> parentIdToEmailIdMap = new Map<String, Id>();
            List<ContentDocumentLink> allCDLlstToInsert= new List<ContentDocumentLink>();
            ContentDocumentLink cdLinkObj = new ContentDocumentLink();
            
            for (EmaiLogWrapper eachEmailLogMessage : EamilLogwrapperLst) {
                emailsToInsert.add(eachEmailLogMessage.messagedata);
            }
            if(!emailsToInsert.isEmpty()){
                insert emailsToInsert; 
                for (EmailMessage em : emailsToInsert) {
                    if (em.RelatedToId != null) {
                        parentIdToEmailIdMap.put(em.RelatedToId, em.Id);
                    }else if(em.Customer_Unit__c !=null){
                        parentIdToEmailIdMap.put(em.Customer_Unit__c, em.Id);
                    }
                }
                system.debug(LoggingLevel.DEBUG,'parentIdToEmailIdMap=='+parentIdToEmailIdMap);
                for (EmaiLogWrapper eachWrapper : EamilLogwrapperLst) {
                    if(!eachWrapper.contentDocumentIds.isEmpty() && eachWrapper.parentId!=null && parentIdToEmailIdMap.containsKey(eachWrapper.parentId)){
                        for (id eachCDId : eachWrapper.contentDocumentIds) {
                            cdLinkObj = new ContentDocumentLink();
                            cdLinkObj.ContentDocumentId =eachCDId;     //The DocumentId Passed
                            cdLinkObj.LinkedEntityId =parentIdToEmailIdMap.get(eachWrapper.parentId);
                            allCDLlstToInsert.add(cdLinkObj);
                        }
                    }                   
                }
                if(!allCDLlstToInsert.IsEmpty()){
                    insert allCDLlstToInsert;
                }
            }   
        } catch (Exception e) {
            string errorMessage ='Error in Email Logs Insertion ==>' + e.getMessage()+'==ON LINE=='+e.getLineNumber();
            System.debug(LoggingLevel.DEBUG,errorMessage);
        }
    }
    /*************************************************Wrapper Class***************************************************/
    public class EmaiLogWrapper {
        public id parentId { get; set; }
        public EmailMessage messagedata { get; set; }
        public List<id> contentDocumentIds = new List<id>();
    }
}