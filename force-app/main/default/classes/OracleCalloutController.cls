public with sharing class OracleCalloutController {
    
    //GL Invoice callout 
    @future(callout=true)
    public static void GLInvoiceCalloutAsync(List<ID> recIdLst){
        system.debug('recIdLst.size>>'+recIdLst.size());
        JLPaymentCalloutService.InvoicePushCallout(recIdLst);
    } 
    
    public static void GLInvoiceCalloutSync(List<ID> recIdLst){
        system.debug('recIdLst.size>>'+recIdLst.size());
        JLPaymentCalloutService.InvoicePushCallout(recIdLst);
    }
    
    //GL Reciept UnIdentified callout
    @future(callout=true)
    public static void GLRecieptUnidentifiedCalloutAsync(List<ID> recIdLst){ 
        system.debug('recIdLst.size>>'+recIdLst.size());
        JLPaymentCalloutService.RecieptCallout(recIdLst,'unidentified');
    }
    
    //GL Reciept Identified callout
    @future(callout=true)
    public static void GLRecieptIdentifiedCalloutAsync(List<ID> recIdLst){ 
        system.debug('recIdLst.size>>'+recIdLst.size());
        JLPaymentCalloutService.RecieptCallout(recIdLst,'Identified');
    }
    
    //GL RecieptApply callout
    @future(callout=true)
    public static void GLRecieptApplyCalloutAsync(List<ID> recIdLst){
        system.debug('recIdLst.size>>'+recIdLst.size());
        JLPaymentCalloutService.RecieptCallout(recIdLst,'Application');
    } 
    
    //GL RecieptApply callout Sync
    public static void GLRecieptApplyCalloutSync(List<ID> recIdLst){
        system.debug('recIdLst.size>>'+recIdLst.size());
        JLPaymentCalloutService.RecieptCallout(recIdLst,'Application');
    } 
    
    //GL RecieptUnapply callout
    @future(callout=true)
    public static void GLRecieptUnapplyCalloutAsync(List<ID> recIdLst){
        system.debug('recIdLst.size>>'+recIdLst.size());
        JLPaymentCalloutService.RecieptCallout(recIdLst,'Unapplication');
    } 
    
    //GL CreditMemo callout
    @future(callout=true)
    public static void GLCreditMemoCalloutAsync(List<ID> recIdLst){
        system.debug('recIdLst.size>>'+recIdLst.size());
        JLPaymentCalloutService.CreditMemoCallout(recIdLst,'');
    }
    //GL CreditMemo Apply callout
    @future(callout=true)
    public static void GLCreditMemoApplyCalloutAsync(List<ID> recIdLst){
        system.debug('recIdLst.size>>'+recIdLst.size());
        JLPaymentCalloutService.CreditMemoCallout(recIdLst,'Application');
    } 
    
    //GL CreditMemo Unapply callout
    @future(callout=true)
    public static void GLCreditMemoUnapplyCalloutAsync(List<ID> recIdLst){
        system.debug('recIdLst.size>>'+recIdLst.size());
        JLPaymentCalloutService.CreditMemoCallout(recIdLst,'Unapplication');
    } 
    
    //GL DebitMemo callout
    @future(callout=true)
    public static void GLDebitMemoCalloutAsync(List<ID> recIdLst){
        system.debug('GLDebitMemoCalloutAsync recIdLst.size>>'+recIdLst.size());
        JLPaymentCalloutService.DebitMemoCallout(recIdLst,'');
        //SupplierMasterOutbound.syncSupplierToFusion(recIdLst);
    } 
    
    
    public static void Screen_PropertyMasterCallOutSync(List<ID> recIdLst){
        system.debug('GLPDCCalloutAsync recIdLst.size>>'+recIdLst.size());
        PM_PropertyMasterService.postData(new Set<ID>(recIdLst));
    } 
    
    public static void Screen_PDCCalloutSync(List<ID> recIdLst){
        system.debug('GLPDCCalloutAsync recIdLst.size>>'+recIdLst.size());
        PDC_Inventory_Outbound.PDCCallout(recIdLst);
    } 
    
    //AP Invoice/brokerCommission Creation callout
    //@future(callout=true)
    public static void CommissionInvoiceCreationCalloutAsync(List<ID> recIdLst){
        system.debug('recIdLst.size>>'+recIdLst.size());
        InvoiceCreationOutbound.APInvoiceCreationCallout(recIdLst);
    } 
    
    //AP Agency/Supplier Creation callout
    @future(callout=true)
    public static void SupplierCreationCalloutAsync(List<ID> recIdLst){
        system.debug('recIdLst.size>>'+recIdLst.size());
        if(!recIdLst.isEmpty())
            //SupplierMasterOutbound.syncSupplierToFusion(recIdLst);
            SupplierMasterOutbound.sendNewSuplliersToFusion(recIdLst); //Added by Ghouse
    }
    
    
    public static void run(String integrationType, List<Sobject> recordList){
        
        Set<ID> recordIdSet = new set<id>();
        for(Sobject sobj: recordList){
            recordIdSet.add(sobj.id);
        }
        
        switch on String.valueOf(integrationType) {
            
            when 'PDC_Inventory_Callout' { //1
                system.debug(' recIdLst.size>>'+recordIdSet.size());
                PDC_Inventory_Outbound.PDCCallout(new List<ID>(recordIdSet));
            }    
            
            when 'PropertyMaster_Callout' {//2
                system.debug(' recordIdSet.size>>'+recordIdSet.size());
                PM_PropertyMasterService.postData(new Set<ID>(recordIdSet));
            }
            
            when 'InvoiceSync_2Oracle' { //3
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                JLPaymentCalloutService.InvoicePushCallout(new List<ID>(recordIdSet));
            } 
            
            when 'RecieptUnidentifiedGLSync_2Oracle' { //4
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                JLPaymentCalloutService.RecieptCallout(new List<ID>(recordIdSet),'unidentified');
            }
            
            when 'RecieptIdentifiedGLSync_2Oracle' { //5
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                JLPaymentCalloutService.RecieptCallout(new List<ID>(recordIdSet),'Identified');
            }  
            
            when 'ReceiptApplySync_2Oracle' { //6
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                JLPaymentCalloutService.RecieptCallout(new List<ID>(recordIdSet),'Application');
            }
            
            when 'ReceiptUnapplySync_2Oracle' { //7
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                JLPaymentCalloutService.RecieptCallout(new List<ID>(recordIdSet),'Unapplication');
            }
            when 'RecieptReversalUnidentifiedGLSync_2Oracle' { //4
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                JLPaymentCalloutService.RecieptCallout(new List<ID>(recordIdSet),'ReversalUnidentified');
            }
            when 'RecieptReversalIdentifiedGLSync_2Oracle' { //4
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                JLPaymentCalloutService.RecieptCallout(new List<ID>(recordIdSet),'ReversalIdentified');
            }
            
            
            when 'DebitMemoSync_2Oracle' { //8
                  system.debug('recordIdSet.size>>'+recordIdSet.size());
                JLPaymentCalloutService.DebitMemoCallout(new List<ID>(recordIdSet),'');
            }            
            
            when 'CreditMemoSync_2Oracle' { //9
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                JLPaymentCalloutService.CreditMemoCallout(new List<ID>(recordIdSet),'');
            }
            when 'CreditApplySync_2Oracle' { //10
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                JLPaymentCalloutService.CreditMemoCallout(new List<ID>(recordIdSet),'Application');           
            }              
            when 'CreditUnapplySync_2Oracle' { //11
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                JLPaymentCalloutService.CreditMemoCallout(new List<ID>(recordIdSet),'Unapplication');
            }  
            when 'AP_SupplierCreationCallout' { //12
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                SupplierMasterOutbound.sendNewSuplliersToFusion(new List<ID>(recordIdSet));
            } 
            when 'AP_SupplierBankCreationCallout' { //13
                system.debug('recordIdSet.size>>'+recordIdSet.size());
            }  
            when 'AP_InvoiceCreationCallout' { //14
                system.debug('recordIdSet.size>>'+recordIdSet.size());
            } 
            when 'CreditMemoReversalSync_2Oracle' { //15 //Added by Komal S
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                JLPaymentCalloutService.CreditMemoCallout(new List<ID>(recordIdSet),'Reversal');
            }
            when 'DebitMemoReversalSync_2Oracle' { //15 //Added by Komal S
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                 JLPaymentCalloutService.DebitMemoCallout(new List<ID>(recordIdSet),'Reversal');
            }
            when 'MerchantSettlementSync_2Oracle' { //16 //Added by Komal S
                system.debug('recordIdSet.size>>'+recordIdSet.size());
                 JLPaymentCalloutService.MerchantSettlementCallout(new List<ID>(recordIdSet));
            }
        }
    }
    
}