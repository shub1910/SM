public class PDCTriggerHandler {

    List<PDC__c> recordNewList = new List<PDC__c>();
    List<PDC__c> recordOldList = new List<PDC__c>();
    Map<Id, PDC__c> recordNewMap = new Map<Id, PDC__c>();
    Map<Id, PDC__c> recordOldMap = new Map<Id, PDC__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;  
    
    public PDCTriggerHandler(List<PDC__c> newList, List<PDC__c> oldList, Map<Id, PDC__c> newMap, Map<Id, PDC__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
        this.recordNewList = newList;
        this.recordOldList = oldList;
        this.recordNewMap = newMap;
        this.recordOldMap = oldMap;
        this.isInsert = isInsert;
        this.isUpdate = isUpdate;
        this.isDelete = isDelete;
        this.isUndelete = isUndelete;
    }
    
    public void BeforeInsertEvent() {
        for(PDC__c cm : recordNewList){
            cm.Synch_PDC_to_Oracle__c = true;
        }
        PDCTriggerHelper.assignBatchNumbers(recordNewList);
        
    }
    
    public void BeforeUpdateEvent() {
        
    }
    
    public void BeforeDeleteEvent() {
    }
    
    public void AfterInsertEvent() {
        PDCTriggerHelper.syncToOracle(recordNewMap,recordOldMap);
    }
    
    public void AfterUpdateEvent() {
    //    PDCTriggerHelper.handleBounceCheck(recordNewList, recordOldMap);
       PDCTriggerHelper.SendChequeBounceIntimationEmail(recordNewMap,recordOldMap); //K1
       PDCTriggerHelper.syncToOracle(recordNewMap,recordOldMap);
    }
    
    public void AfterDeleteEvent(){
    }
    
    public void AfterUndeleteEvent(){
    }

    /*public static void handleBounceCheck(List<PDC__c> newPDCs, Map<Id, PDC__c> oldMap) {
        List<Case> casesToInsert = new List<Case>();
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        List<EmailMessage> emailMessagesToSave = new List<EmailMessage>();
        
        List<Group> lstCollectionQue = [SELECT Id FROM Group WHERE DeveloperName = 'Collection_Queue' LIMIT 1];
        
        for(PDC__c pdc : newPDCs) {
            PDC__c oldPDC = oldMap.get(pdc.Id);
            
            if(pdc.Inventory_cheque_status__c == 'Bounce' && 
               oldPDC.Inventory_cheque_status__c != 'Bounce' && pdc.Customer_Unit__c != null &&  !lstCollectionQue.isEmpty()) {
                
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
}