//Test class :-  BankAndAPInvoiceSyncQueueableTest


public with sharing class BankAndAPInvoiceSyncQueueable implements Queueable, Database.AllowsCallouts {

    private string supType = '';
    private Map<id,id> CpaySuplierIdLst = new Map<id,id>();
    private Set<Id> apInvoiceIdSet = new Set<Id>();

    public BankAndAPInvoiceSyncQueueable(Map<id,id> CpaySuplierIdLst, Set<Id> apInvoiceIdSet, String supType) {
        this.supType= supType;
        this.CpaySuplierIdLst = CpaySuplierIdLst;
        this.apInvoiceIdSet = apInvoiceIdSet;
    }

    public void execute(QueueableContext context) {
        if(supType=='Refund') {
            SupplierBankMasterOutbound.sendSupplierBankFromAccountToFusion(
                new List<ID>(CpaySuplierIdLst.keySet())
            );
            
            if(!apInvoiceIdSet.isEmpty()) {
                InvoiceCreationOutbound.APInvoiceCallout(
                    new List<Id>(apInvoiceIdSet)
                );
            }
        }
    }
}