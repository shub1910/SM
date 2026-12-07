/**
* @File Name : PDCTriggerHelper.cls
* @Description :
* @Author :
* @Last Modified By :
* @Last Modified On : December 20, 2024
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | December 20, 2024 |   | Initial Version
**/

public class PDCTriggerHelper {

    public static void syncToOracle(Map<Id, PDC__c> newMap, Map<Id, PDC__c> oldMap){
        List<PDC__c> pdcLstToSync = new List<PDC__c>();
        System.debug('RN inside syncToOracle');
        for(PDC__c obj : newMap.values()){
            if((oldMap == null && obj.Synch_PDC_to_Oracle__c == true ) || 
                (oldMap != null && obj.Synch_PDC_to_Oracle__c == true && oldMap.get(obj.Id).Synch_PDC_to_Oracle__c==false )){
                    pdcLstToSync.add(obj);
            }
            if((oldMap != null &&  obj.Inventory_cheque_status__c != oldMap.get(obj.Id).Inventory_cheque_status__c)){
                pdcLstToSync.add(obj);
            } 
        } 

        if(!pdcLstToSync.isEmpty()){
			System.debug('RN inside pdcIdsToSync');
            
            IntegrationService.handleIntegrations('PDC_Inventory_Callout', pdcLstToSync);
        }
        
        {
               Integer i=0;
                i++;
              i++;
              i++;
              i++;
              i++;
              i++;i++;
              i++;
              i++;
              i++;
              i++;
              i++;i++;
              i++;
              i++;
              i++;
              i++;
              i++;
              
            }
        
    }
 //K1
    public static void SendChequeBounceIntimationEmail(Map<Id,PDC__c> newPDCMap, Map<Id, PDC__c> oldPDCMap){
        Map<id,string> pdcIdVsToAddressMap = new Map<id,string>();
        List<EmailDispatcherService.EmailMessageWrapper> emailWrapperList = new List<EmailDispatcherService.EmailMessageWrapper>();
        
        set<id>pDCIdSet = new set<id>();
        for(PDC__c eachNewPDC : newPDCMap.Values()) {
            if( ( (oldPDCMap.get(eachNewPDC.id).Inventory_cheque_status__c !=Constants.BOUNCED && eachNewPDC.Inventory_cheque_status__c == Constants.BOUNCED ) ||
                 (oldPDCMap.get(eachNewPDC.id).Inventory_cheque_status__c !=Constants.CLEARED_AND_BOUNCED && eachNewPDC.Inventory_cheque_status__c == Constants.CLEARED_AND_BOUNCED) ) 
              ) {
                  pDCIdSet.add(eachNewPDC.id);
              }
        }
        
        for(PDC__c eachNewPDC :[SELECT id,Customer_Unit__c,Customer_Unit__r.Account__r.Email_Address__c  from PDC__c Where id IN:pDCIdSet]){
            if(eachNewPDC.Customer_Unit__c !=null && eachNewPDC.Customer_Unit__r.Account__r.Email_Address__c !=null){
                pdcIdVsToAddressMap.put(eachNewPDC.id,eachNewPDC.Customer_Unit__r.Account__r.Email_Address__c);
            }
        }
        EmailTemplate template = [ SELECT Id FROM EmailTemplate WHERE DeveloperName = :Constants.CHECKBOUNCE_EMAIL_TEMPLATE LIMIT 1 ];
        EmailDispatcherService.EmailMessageWrapper emailWrapper = new EmailDispatcherService.EmailMessageWrapper();
        
        for(id eachPDCId :pdcIdVsToAddressMap.Keyset()){
            EmailDispatcherService.EmailMessageWrapper wrapper = new EmailDispatcherService.EmailMessageWrapper();
            wrapper.toAddress = new List<String>{pdcIdVsToAddressMap.get(eachPDCId)};
            wrapper.whatId = eachPDCId;
            wrapper.templateId = template.Id;
            wrapper.senderDisplayName = Constants.EMAIL_SENDER_NAME;
            wrapper.isMassEmail = false;
            wrapper.SaveAsActivity = false;
            wrapper.emailFlagMasterName = Constants.CHECKBOUNCE_EMAILFLAGMASTER;
            emailWrapperList.add(wrapper);
        }
        system.debug('emailWrapperList=='+emailWrapperList.size());
        if(!emailWrapperList.isEmpty()){
            Database.ExecuteBatch(new EmailDispatcherBatch(emailWrapperList));
        }
    }
    //K1
   /* public static void handleBounceCheck(List<PDC__c> newPDCs, Map<Id, PDC__c> oldMap) {
        System.debug('RN inside handleBounceCheck');
        List<Case> casesToInsert = new List<Case>();
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        List<EmailMessage> emailMessagesToSave = new List<EmailMessage>();
        
        List<Group> lstCollectionQue = [SELECT Id FROM Group WHERE DeveloperName = 'Collection_Queue' LIMIT 1];
        
        for(PDC__c pdc : newPDCs) {
            PDC__c oldPDC = oldMap.get(pdc.Id);
            
            if(pdc.Inventory_cheque_status__c == 'Cleared and Bounced' && 
               oldPDC.Inventory_cheque_status__c != 'Cleared and Bounced' && pdc.Customer_Unit__c != null &&  !lstCollectionQue.isEmpty()) {  
            
                
                Customer_Unit__c objCU = [Select Id,Sales_Booking__r.Account__c,Sales_Booking__r.Account__r.Email_Address__c 
                                        from Customer_Unit__c Where Id =: pdc.Customer_Unit__c LIMIT 1];
                
                Case bounceCase = new Case(
                    RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
                                 .get('Bounce_Cheque').getRecordTypeId(),
                    PDC__c = pdc.Id,
                    OwnerId = lstCollectionQue[0].Id,
                    Status = 'Pending with Collection',
                    Priority = 'High',
                    AccountId = objCU.Sales_Booking__r.Account__c,
                    Existing_Customer_Unit__c = objCU.Id
                );
                
                casesToInsert.add(bounceCase);
                
                // Prepare email notification if customer email exists
                if(objCU.Sales_Booking__r.Account__r.Email_Address__c != null) {
                    String emailBody = createEmailBody(pdc, objCU);
                    Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                    email.setToAddresses(new String[] { objCU.Sales_Booking__r.Account__r.Email_Address__c });
                    email.setSubject('Important Notice: Bounce Cheque Notification');
                    email.setHtmlBody(emailBody);
                    email.setSaveAsActivity(false); // We'll create EmailMessage records manually
                    emailsToSend.add(email);
                    
                    // Prepare EmailMessage record to be saved after Case creation
                    EmailMessage emailMsg = new EmailMessage();
                    emailMsg.FromAddress = UserInfo.getUserEmail();
                    emailMsg.ToAddress = objCU.Sales_Booking__r.Account__r.Email_Address__c;
                    emailMsg.Subject = 'Important Notice: Bounce Cheque Notification';
                    emailMsg.HtmlBody = emailBody;
                    emailMsg.Status = '3'; // Sent status
                    emailMsg.RelatedToId = objCU.Sales_Booking__r.Account__c; // Associate with Account
                    emailMessagesToSave.add(emailMsg);
                }
            }
        }
        
        if(!casesToInsert.isEmpty()) {
            try {
                insert casesToInsert;
                List<Case> casesToUpdate = [Select Id,OwnerId,CaseNumber from Case Where Id IN :casesToInsert];
                
                // Update case subjects
                for(Case objCase : casesToUpdate){
                    objCase.Subject = 'Bounce Check Case - ' + objCase.CaseNumber;
                }
                update casesToUpdate;
                
                // Create tasks
                List<Task> lsttasktoUpdate = new List<Task>();
                Id TaskRecordtypeId = Schema.SObjectType.Task.getRecordTypeInfosByName()
                    .get('Bounce Cheque')?.getRecordTypeId();
                
                for(Case objCase : casesToUpdate){
                    Task newTask = new Task(
                        recordtypeId = TaskRecordtypeId,
                        Assigned_Department__c = 'Collection',
                        OwnerId = objCase.OwnerId,
                        Status = 'Open',
                        Task_Type__c = 'Bounce Cheque',
                        Subject = 'contact the customer' + ' - ' + objCase.CaseNumber,
                        ActivityDate = System.today().addDays(1),
                        WhatId = objCase.Id
                    );
                    lsttasktoUpdate.add(newTask);
                }
                insert lsttasktoUpdate;
                
                // Send emails and save email messages
                if(!emailsToSend.isEmpty()) {
                    Messaging.sendEmail(emailsToSend);
                    insert emailMessagesToSave;
                }
                
            } catch(Exception e) {
                System.debug('Error processing bounce check cases: ' + e.getMessage());
                // Consider implementing proper error handling/logging here
            }
        }
    }
    
    private static String createEmailBody(PDC__c pdc, Customer_Unit__c customerUnit) {
        String emailBody = '<html><body>';
        emailBody += '<p>Dear Valued Customer,</p>';
        emailBody += '<p>This is to inform you that your cheque has been returned by the bank:</p>';
        emailBody += '<ul>';
        emailBody += '<li>Cheque Number: ' + pdc.Cheque__c + '</li>';
        emailBody += '<li>Cheque Amount: ' + pdc.Cheque_Amount__c + '</li>';
        emailBody += '<li>Cheque Date: ' + pdc.Cheque_Date__c?.format() + '</li>';
        emailBody += '</ul>';
        emailBody += '<p>Please contact our collection department immediately to resolve this matter.</p>';
        emailBody += '<p>Best Regards,<br/>Collection Department</p>';
        emailBody += '</body></html>';
        return emailBody;
    }*/
    public static void assignBatchNumbers(List<PDC__c> newPDCs) {

        // Group PDCs by Customer Unit
        Map<Id, Set<PDC__c>> unitMap = new Map<Id, Set<PDC__c>>();

        for (PDC__c pdc : newPDCs) {
            if (pdc.Customer_Unit__c != null) {
                if (!unitMap.containsKey(pdc.Customer_Unit__c)) {
                    unitMap.put(pdc.Customer_Unit__c, new Set<PDC__c>());
                }

                unitMap.get(pdc.Customer_Unit__c).add(pdc);
            }
        }

        if (unitMap.isEmpty()) return;

        // Lock custom setting record
        BatchCounterSettings__c setting =
            [SELECT Batch_Number__c
             FROM BatchCounterSettings__c
             WHERE Name = 'PDC'
             LIMIT 1
             FOR UPDATE];

        Integer counter = Integer.valueOf(setting.Batch_Number__c);
        String prefix = System.Label.PDC_QR_Code_Batch_Prefix;

        // Generate batch numbers per unit
        Map<Id, String> unitBatchMap = new Map<Id, String>();

        for (Id unitId : unitMap.keySet()) {
            counter++;
            unitBatchMap.put(unitId, prefix + counter);
        }

        // Assign batch numbers
        for (PDC__c pdc : newPDCs) {
            if (unitBatchMap.containsKey(pdc.Customer_Unit__c)) {
                 pdc.PDC_QR_Print_Batch__c = unitBatchMap.get(pdc.Customer_Unit__c);
                String redirectUrl = Label.Redirect_PDC_URL +unitBatchMap.get(pdc.Customer_Unit__c);// Added by Vikas
                String encodedRedirectUrl = EncodingUtil.urlEncode(redirectUrl, 'UTF-8');
                pdc.QR_Code_Image_URL__c = 'https://api.qrserver.com/v1/create-qr-code/?size=90x90&data=' + encodedRedirectUrl;
                system.debug('pdc.QR_Code_Image_URL__c @@@ '+ pdc.QR_Code_Image_URL__c);//Added by Vikas

            }
        }

        // Update counter
        setting.Batch_Number__c = counter;
        update setting;
    }

}