public class PDCDueReminderToCustomerBatch implements Database.Batchable<sObject>, Database.Stateful, Schedulable {
    private EmailTemplate template;
    public Date after7daysDate = System.today().addDays(7);
    public Date after1dayDate = System.today().addDays(1);
    public String query;
    public List<EmailDispatcherService.EmailMessageWrapper> emailWrapperList = new List<EmailDispatcherService.EmailMessageWrapper>();
    public List<String> inventoryCheckStatusLst = new List<string>();
        public void execute(SchedulableContext SC) {
            Database.executeBatch(new PDCDueReminderToCustomerBatch(),10);
        }
    
    public Database.QueryLocator start(Database.BatchableContext BC){
        inventoryCheckStatusLst =system.label.PDC_InventoryCheckStatus.split(',');
        query = 'SELECT Id, Name,Customer_Unit__r.Name,Customer_Unit__r.Sales_Booking__r.Name,Customer_Unit__r.Project__r.Name,Customer_Unit__r.Account__r.Name,Customer_Unit__r.Account__r.Email_Address__c,OwnerId, Cheque_Date__c, Bank_Name__c, Bounce_Reason__c, Cheque__c, Cheque_Amount__c, Customer_Unit__c,'+
            'Inventory_cheque_status__c, Is_Notified_To_Finance_Team__c FROM PDC__c WHERE (Cheque_Date__c =: after1dayDate OR Cheque_Date__c =: after7daysDate) and Inventory_cheque_status__c IN:inventoryCheckStatusLst';
        return Database.getQueryLocator(query); 
    }
    
    public void execute(Database.BatchableContext BC, List<PDC__c> pdcList) {
        
        Map<id,string> pdcIdVsToAddressMap = new Map<id,string>();
        EmailTemplate template = [ SELECT Id FROM EmailTemplate WHERE DeveloperName = :Constants.PDC_Due_Email_Reminder_Template LIMIT 1 ];
        EmailDispatcherService.EmailMessageWrapper wrapper = new EmailDispatcherService.EmailMessageWrapper();
        
        
        for (PDC__c eachPDC : pdcList) {
            if (eachPDC.Customer_Unit__r != null && eachPDC.Customer_Unit__r.Account__r != null && String.isNotBlank(eachPDC.Customer_Unit__r.Account__r.Email_Address__c)) {
                pdcIdVsToAddressMap.put(eachPDC.id,eachPDC.Customer_Unit__r.Account__r.Email_Address__c);
            }
        }
        system.debug('pdcIdVsToAddressMap=='+pdcIdVsToAddressMap);
        for(id eachPDCId :pdcIdVsToAddressMap.Keyset()){
            wrapper = new EmailDispatcherService.EmailMessageWrapper();
            wrapper.toAddress = new List<String>{pdcIdVsToAddressMap.get(eachPDCId)};
                wrapper.whatId = eachPDCId;
            wrapper.templateId = template.Id;
            wrapper.senderDisplayName = Constants.EMAIL_SENDER_NAME;
            wrapper.isMassEmail = false;
            wrapper.SaveAsActivity = false;
            wrapper.emailFlagMasterName = Constants.PDC_DUE_REMAINDER_EMAILFLAGMASTER;
            this.emailWrapperList.add(wrapper);
        }
        system.debug('emailWrapperList=='+ this.emailWrapperList);
    }
    
    public void finish(Database.BatchableContext BC){
        System.debug('RN Inside finish=='+ this.emailWrapperList.size());
        
        if(! this.emailWrapperList.isEmpty()){
            Database.ExecuteBatch(new EmailDispatcherBatch( this.emailWrapperList));
        }
    }
    
}