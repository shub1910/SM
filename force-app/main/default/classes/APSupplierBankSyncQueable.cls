public with sharing class APSupplierBankSyncQueable implements Queueable, Database.AllowsCallouts {

    private string supType = '';
    private Map<id,id> CpaySuplierIdLst = new Map<id,id>();

    public APSupplierBankSyncQueable(Map<id,id> CpaySuplierIdLst,String supType) {
        this.supType= supType;
        this.CpaySuplierIdLst = CpaySuplierIdLst;
    }

    public void execute(QueueableContext context) {        
        
        if(supType=='Agency'){
            SupplierBankMasterOutbound.sendSupplierBankFromAgencyToFusion(CpaySuplierIdLst.values());// Passing Agency
            InvoiceCreationOutbound.APInvoiceCreationCallout( new List<ID>(CpaySuplierIdLst.keySet())); // Passing CP
        }

        else if(supType=='Account'){
           // SupplierBankMasterOutbound.sendSupplierBankFromAccountToFusion(CpaySuplierIdLst.values());
           SupplierBankMasterOutbound.sendSupplierBankFromAccountToFusion(new List<ID>(CpaySuplierIdLst.keySet()));
           InvoiceCreationOutbound.APInvoiceCalloutFromSRdetails( new List<ID>(CpaySuplierIdLst.keySet()));
        }
        else if(supType=='FGR'){
           // SupplierBankMasterOutbound.sendSupplierBankFromAccountToFusion(CpaySuplierIdLst.values());
           SupplierBankMasterOutbound.sendFGRSupplierBankFromAccountToFusion(new List<ID>(CpaySuplierIdLst.keySet()));
           InvoiceCreationOutbound.APInvoiceCalloutFromFGRdetails( new List<ID>(CpaySuplierIdLst.keySet()));
        }   
    }  

}