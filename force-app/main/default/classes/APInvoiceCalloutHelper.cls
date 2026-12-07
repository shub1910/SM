public with sharing class APInvoiceCalloutHelper implements Queueable, Database.AllowsCallouts {
    
    private Map<id,id> CpaySuplierIdLst = new Map<id,id>();
    private Set<Id> apInvoiceIdSet = new Set<Id>();
    private String invoiceType;
    
    public APInvoiceCalloutHelper(Map<id,id> CpaySuplierIdLst, Set<Id> apInvoiceIdSet,String invoiceType) {
        this.CpaySuplierIdLst = CpaySuplierIdLst;
        this.apInvoiceIdSet = apInvoiceIdSet;
        this.invoiceType = invoiceType;
    }
    
    public void execute(QueueableContext context) {
        if(invoiceType == 'Refund') {
            SupplierMasterOutbound.sendSupplierFromAccountToFusion(CpaySuplierIdLst.values());
            if(!Test.isRunningTest()) {
                System.enqueueJob(
                    new BankAndAPInvoiceSyncQueueable(CpaySuplierIdLst, apInvoiceIdSet, 'Refund')
                );
            }
        }
    }
    
    public static void processInvoices(Map<Id,AP_Invoice__c> apInvoiceNewMap,Map<Id,AP_Invoice__c> apInvoiceOldMap) {       
        Set<Id> accIdSet  = new Set<Id>();
        Set<Id> caseIdSet = new Set<Id>();
        Set<Id> apInvoiceIds = new Set<Id>(); 
        Map<Id,Id> caseIdToIdAccountMap = new Map<Id,Id>();
        
        for (AP_Invoice__c apInvoice : apInvoiceNewMap.values()) {
            if (apInvoice.Invoice_Type__c == 'Customer Refund') {
                if(((apInvoiceOldMap == null && apInvoice.Sync_AP_Invoive_to_Oracle__c == true) ||
                  (apInvoiceOldMap != null && 
                  apInvoice.Sync_AP_Invoive_to_Oracle__c != apInvoiceOldMap.get(apInvoice.Id).Sync_AP_Invoive_to_Oracle__c &&
                  apInvoice.Sync_AP_Invoive_to_Oracle__c == true && apInvoice.Oracle_Invoice_Id__c == null))) {
                        caseIdToIdAccountMap.put(apInvoice.Case__c, apInvoice.Account__c);
                        apInvoiceIds.add(apInvoice.Id); 
                }

            }
        }
        
        if (caseIdToIdAccountMap.isEmpty() || apInvoiceIds.isEmpty()) {
            return;
        }
        
        System.enqueueJob(new APInvoiceCalloutHelper(caseIdToIdAccountMap,apInvoiceIds,'Refund'));
    }
}