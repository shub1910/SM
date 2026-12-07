public with sharing class APCommissionHandler implements Queueable, Database.AllowsCallouts {
    
    private string supType = '';
    private Map<id,id> CpaySuplierIdLst = new Map<id,id>();
    
    public APCommissionHandler( ) { }
    
    public APCommissionHandler(Map<id,id> CpaySuplierIdLst,String supType) {
        this.supType= supType;
        this.CpaySuplierIdLst = CpaySuplierIdLst;
    }
    
    public void execute(QueueableContext context) {
        
        if(supType=='Employee'){//User
            SupplierMasterOutbound.sendSupplierFromEMPToFusion(CpaySuplierIdLst.values());
            InvoiceCreationOutbound.APInvoiceCreationCallout( new List<ID>(CpaySuplierIdLst.keySet()));
        }
        else if(supType=='Agency'){
            SupplierMasterOutbound.sendSupplierFromAgencyToFusion(CpaySuplierIdLst.values());
            
            if (!Test.isRunningTest()) {
                System.enqueueJob(new APSupplierBankSyncQueable(CpaySuplierIdLst,'Agency'));
            }
            //InvoiceCreationOutbound.APInvoiceCreationCallout( new List<ID>(CpaySuplierIdLst.keySet()));
        }
        
        else if(supType=='Account'){
            SupplierMasterOutbound.sendSupplierFromAccountToFusion(CpaySuplierIdLst.values());
            if (!Test.isRunningTest()) 
                System.enqueueJob(new APSupplierBankSyncQueable(CpaySuplierIdLst,'Account'));
            //InvoiceCreationOutbound.APInvoiceCalloutFromSRdetails( new List<ID>(CpaySuplierIdLst.keySet()));
        }
         else if(supType=='FGR'){
            SupplierMasterOutbound.sendFGRSupplierFromAccountToFusion(CpaySuplierIdLst.values());
            if (!Test.isRunningTest()) 
                System.enqueueJob(new APSupplierBankSyncQueable(CpaySuplierIdLst,'FGR'));
            //InvoiceCreationOutbound.APInvoiceCalloutFromSRdetails( new List<ID>(CpaySuplierIdLst.keySet()));
        }
    }
    
    
    // APCommissionHandler.CommissionPayableSyncCallout(new List<ID>{});
    public static void CommissionPayableSyncCallout( List<CommissionPayable__c> CommissionPayableList){
        
        List<CommissionPayable__c> cpLst = new List<CommissionPayable__c>();
        List<id> cpIdLst = new List<id>();
        List<id> CustomIdLst = new List<id>();
        List<id> UserIdLst = new List<id>();
        List<id> AgencyIdLst = new List<id>();
        
        Map<id,id> CpayAgencyIdMap = new Map<id,id>();
        Map<id,id> CpayEmpIdMap = new Map<id,id>();
        
        for(CommissionPayable__c cp: CommissionPayableList){
            if(cp.Agency__c!=null){
                AgencyIdLst.add(cp.Agency__c);
                CpayAgencyIdMap.put(cp.id,cp.Agency__c);
            }
            if(cp.User__c!=null){
                UserIdLst.add(cp.User__c);
                CpayEmpIdMap.put(cp.id,cp.User__c);
            }
            cpIdLst.add(cp.id);
        }
        
        if(AgencyIdLst!=null && AgencyIdLst.size()>0 && !Test.isRunningTest() ){
            ID jobID = System.enqueueJob(new APCommissionHandler(CpayAgencyIdMap,'Agency'));
        }
        
        if(UserIdLst!=null && UserIdLst.size()>0 && !Test.isRunningTest() ){
            ID jobID = System.enqueueJob(new APCommissionHandler(CpayEmpIdMap,'Employee'));
        }
        
    }
    
    // APCommissionHandler.CaseAccountSyncCallout(new List<ID>{'500dx00000Dg97ZAAR'});
    public static void CaseAccountSyncCallout( List<Case> caseList){
        System.debug('Inside CaseAccountSync');
        List<id> CustomIdLst = new List<id>();
        Map<id,id> CaseAccountIdLst = new Map<id,id>();
        
        for(Case cse: caseList){
            if(cse.AccountId!=null){
                CustomIdLst.add(cse.AccountId);
                CaseAccountIdLst.put(cse.Id, cse.AccountId);
            }
        }
        if(CustomIdLst!=null && CustomIdLst.size()>0 && !Test.isRunningTest() ){
            ID jobID = System.enqueueJob(new APCommissionHandler(CaseAccountIdLst,'Account'));
        }
        
    }
    
    public static void CaseAccountSyncCallout( List<id> caseIDList){
        List<Case> caseLst = [Select id,AccountId from Case where id IN:caseIDList];
        if(caseLst!=null && caseLst.size()>0){
            CaseAccountSyncCallout( caseLst);
        }
    }
    
    
}