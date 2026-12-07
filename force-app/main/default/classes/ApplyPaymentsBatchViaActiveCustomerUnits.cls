/**
* @File Name : AutoApplicationCMandReceipt.cls
* @Description : new class to apply CM and Receipt in on class
* @Author : Jayprakash Bharti
* @Last Modified By : Jayprakash Bharti
* @Last Modified On : MAy 9, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | June 9, 2025 |   | Initial Version
**/

global class ApplyPaymentsBatchViaActiveCustomerUnits implements Database.Batchable<SObject> {
    List<Id> unitIds = new List<Id>();
    //global List<Transaction__c> insertTransations = new List<Transaction__c>();
    
    global ApplyPaymentsBatchViaActiveCustomerUnits(List<Id> unitIds){
        if(unitIds != null)
            this.unitIds = unitIds;
    }
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        if(unitIds.size() > 0){
            return Database.getQueryLocator([
                SELECT Id, Name
                FROM Customer_Unit__c
                WHERE Unit_Active__c = 'Yes'
                AND id in:unitIds
                AND Unapplied_Amounts__c > 0
            ]);
        }
        // Query active Customer Units
        return Database.getQueryLocator([
            SELECT Id, Name
            FROM Customer_Unit__c
            WHERE Unit_Active__c = 'Yes'
            AND Unapplied_Amounts__c > 0
        ]);
    }
    
    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        Set<Id> customerUnitIds = new Set<Id>();
        
        
        for (Customer_Unit__c cu : (List<Customer_Unit__c>) scope) {
            customerUnitIds.add(cu.Id);
        }
        
        
        if(!customerUnitIds.isEmpty() && customerUnitIds.size() > 0) { //Changes were implemented to prevent multiple customer units from being processed
            for(Id customerUnitId : customerUnitIds) {
                processCustomerUnit(customerUnitId);
            }
        }
    }
    
    global void finish(Database.BatchableContext bc) {
        
    }
    
    Public static Map<Id,Invoice_Item__c> InvoiceItemMap = new Map<Id,Invoice_Item__c>();
    Public static Map<ID,Debit_Memo__c> debitMap = new Map<Id,Debit_Memo__c>();
    Public static List<Transaction__c> insertTransations = new List<Transaction__c>();
    
    public void processCustomerUnit(Id customerUnitId) {
        
        // Collect Invoice Ids
        Set<Id> customerUnitIds = new Set<Id>{customerUnitId};
            
            
            //=========Creditor Creation =================//
            // Query Receipts for Customer Unit
            Map<Id, Receipt__c> receipts = new Map<Id, Receipt__c>(
                [
                    SELECT Id,Receipt_Date__c, Name, Unapplied_Amount__c, Applied_Amount_Number__c ,Refund_Amount__c, Fund_Transfer_Amount__c,Customer_Unit__c, Customer_Unit__r.Account__c, Has_Open_Cases__c  
                    FROM Receipt__c WHERE 
                    (
                        ( Unapplied_Amount__c > 0 
                         AND Receipt_Status__c != 'Cancelled'  
                         AND Is_Receipt_Reversed__c = false 
                         and Oracle_Receipt_Status__c = 'CLEARED'
                         AND Has_Open_Cases__c = false) //Added by vikas
                    )
                    and Customer_Unit__c!=null
                    and Customer_Unit__r.Account__c !=null
                    and Customer_Unit__c  in :customerUnitIds
                    and Is_Receipt_Not_Realized__c = false
                    order by Receipt_Date__c asc
                ]
            );
        
        //make credit memo types dynamic using custom label
        //String labelValue = Label.Credit_Memo_Types_for_SOA;
        String labelValue = Label.Credit_Memo_Types_for_RC;
        // Convert label string to list
        List<String> memoTypes = new List<String>();
        for (String ind : labelValue.split(',')) {
            memoTypes.add(ind.trim());
        }
        
        Map<Id, Credit_Memo__c> creditMemos = new Map<Id, Credit_Memo__c>(
            [
                Select Id,Unapplied_Amount__c,Applied_Amount_Number__c,Credit_Memo_Date__c,RecordType.Name,Credit_Memo_Type__c,Refund_Amount__c, Fund_Transfer_Amount__c  from Credit_Memo__c 
                where 
                RecordType.Name= 'Applicable' and 
                ( not Credit_Memo_Type__c like '%Penalty%') and 
                Status__c not in ('Applied','Cancelled') and Unapplied_Amount__c >0
                and Customer_Unit__c  in :customerUnitIds
                AND Has_Open_Cases__c = false
                order by Credit_Memo_Date__c
            ]);
        
        //arrange receipt and CM according to date in Sobject
        List<PaymentWrapper> paymentWrappers = new List<PaymentWrapper>();
        
        if(receipts.size() > 0){
            for (Receipt__c r : receipts.values()) {
                paymentWrappers.add(new PaymentWrapper(r, r.Receipt_Date__c));
            }
        }
        
        if(creditMemos.size() > 0){
            for (Credit_Memo__c c : creditMemos.values()) {
                paymentWrappers.add(new PaymentWrapper(c, c.Credit_Memo_Date__c));
            }
        }
        
        // 2. Sort payments by date
        paymentWrappers.sort();
        
        List<CreditorWrapper> CreditorWrapperList =  new List<CreditorWrapper>();
        
       

         for(PaymentWrapper pw:paymentWrappers){
            
            CreditorWrapper cw = new CreditorWrapper();         
            cw.recordId = (Id) pw.payment.get('Id');
            cw.doctype =  (String)getObjectTypeById(cw.recordId);
            cw.appliedAmount = pw.payment.get('Applied_Amount_Number__c')!=null? (Decimal) pw.payment.get('Applied_Amount_Number__c'):0;
            cw.unappliedAmount = pw.payment.get('Unapplied_Amount__c')!=null ? (Decimal) pw.payment.get('Unapplied_Amount__c'):0;
            
            cw.refundAmount = pw.payment.get('Refund_Amount__c')!=null ? (Decimal) pw.payment.get('Refund_Amount__c'):0;
            cw.ftAmount = pw.payment.get('Fund_Transfer_Amount__c')!=null ? (Decimal) pw.payment.get('Fund_Transfer_Amount__c'):0;            
            CreditorWrapperList.add(cw);
        }
        
        //=========Creditor Creation End=================//
        
        
        //=========Debitor Creation =================/
        Set<Id> invoiceIds = new Set<Id>();
        
        List<String> invoiceStatus = new List<String>{'Open','Partially Paid'};
            List<String> invoiceCategory = new List<String>{'Actual','Advance'};
                
                Map<Id, Invoice__c> invoiceMap = new Map<Id, Invoice__c>(
                    
                    [SELECT Id, Name, BalanceToPay__c, VAT_Amount__c, Payment_Term__c, 
                     Invoice_Due_Date__c, GL_Date__c,Amount_Paid__c,Due_Amount_Inclusive_VAT__c,
                     Payment_Term__r.Installment__c,Additional_Charge_Line_Item__c,
                     Additional_Charge_Line_Item__r.Additional_Charges__r.Other_Charge__r.Charges_Name__c,
                     Invoice_Description__c,Transaction_Type__r.Oracle_Transaction_Type_Name__c, 
                     (SELECT Id, Name, Invoice__c,BalanceToPay__c, Paid_Amount__c, Due_Amount_Number__c , Total_Due_Amount_inclusive_vat__c, Adjust_Amount__c
                      FROM Invoice_Items__r )
                     FROM Invoice__c where Customer_Unit__c  in :customerUnitIds
                     and (
                         BalanceToPay__c > 0 
                         AND Invoice_Category__c IN: invoiceCategory 
                         AND Invoice_Status__c IN: invoiceStatus   
                         and Transaction_Type__r.Oracle_Transaction_Type_Name__c!=null
                     )
                     ORDER BY Invoice_Due_Date__c ASC]
                );
        
        //sort invoices according to description as they should be applied according to priority
        List<Invoice__c> adminFeeInvoices = new List<Invoice__c>();
        List<Invoice__c> oqudFeesInvoices = new List<Invoice__c>();
        List<Invoice__c> DPInvoices = new List<Invoice__c>();
        List<Invoice__c> otherInvoices = new List<Invoice__c>();
        
        
        Map<Id,List<Invoice_Item__c>> invIdToInvoiceItemMap = new Map<Id,List<Invoice_Item__c>>();
        Map<ID,Decimal> invoiceItemIdBalanceToPay = new Map<Id,Decimal>();
        
        if(invoiceMap.size() > 0){
            for(Invoice__c inv : invoiceMap.values()){
                if((inv.Transaction_Type__c != Null && inv.Transaction_Type__r.Oracle_Transaction_Type_Name__c=='Admin fee Invoice') ||(inv.Invoice_Description__c != Null && inv.Invoice_Description__c.containsIgnoreCase('Admin')))
                    adminFeeInvoices.add(inv);
                else if((inv.Transaction_Type__c != Null && inv.Transaction_Type__r.Oracle_Transaction_Type_Name__c=='Oqood Invoice') ||(inv.Invoice_Description__c != Null && (inv.Invoice_Description__c.containsIgnoreCase('Oqood') || inv.Invoice_Description__c.containsIgnoreCase('Registration'))))
                    oqudFeesInvoices.add(inv);
                else if(inv.Invoice_Description__c != Null && (inv.Invoice_Description__c == 'DP' || inv.Invoice_Description__c.containsIgnoreCase('Down')))
                    DPInvoices.add(inv);
                
                else
                    otherInvoices.add(inv);
                
                //make inv line item map
                if(inv.Invoice_Items__r.size() > 0){
                    // invIdToInvoiceItemMap.put(inv.Id, inv.Invoice_Items__r);
                    //invoiceItemIdBalanceToPay.put(inv.Invoice_Items__r[0].id,inv.Invoice_Items__r[0].BalanceToPay__c);
                    
                    for(Invoice_Item__c itm: inv.Invoice_Items__r){
                        
                        itm.Paid_Amount__c = itm.Paid_Amount__c!=null? itm.Paid_Amount__c:0;
                        itm.Adjust_Amount__c = itm.Adjust_Amount__c!=null? itm.Adjust_Amount__c:0;
                        
                        InvoiceItemMap.put(itm.id, itm);
                    }
                    
                }
            }
        }
        
        // Version 2: Debit memo logic added by Shafeen
        List<String> debitMemoStatus = new List<String>{'Open','Partially Applied'};
            
            List<Debit_Memo__c> debitMemos = [
                SELECT Id, Name, Unapplied_Amount__c, Applied_Amount_Number__c, 
                Debit_Memo_Date__c, Invoice__c, Debit_Amount_Number__c,Debit_Memo_Type__c
                FROM Debit_Memo__c
                WHERE Customer_Unit__c IN :customerUnitIds
                AND Unapplied_Amount__c > 0 AND Debit_Memo_Category__c = 'Actual'
                AND Status__c IN :debitMemoStatus
            ];
        
        Map<ID,Debit_Memo__c> debitMap = new Map<Id,Debit_Memo__c>();
        List<Debit_Memo__c> penaltyMemos = new List<Debit_Memo__c>();
        List<Debit_Memo__c> penaltyRefundMemos = new List<Debit_Memo__c>();
        List<Debit_Memo__c> fundTransferMemos = new List<Debit_Memo__c>();
        List<Debit_Memo__c> otherMemos = new List<Debit_Memo__c>();
        
        for (Debit_Memo__c dm : debitMemos) {
            if (dm.Debit_Memo_Type__c != null) {
                if (dm.Debit_Memo_Type__c.containsIgnoreCase('Penalty')) {
                    penaltyMemos.add(dm);
                } else if (dm.Debit_Memo_Type__c.containsIgnoreCase('Refund')) {
                    penaltyRefundMemos.add(dm);
                } else if (dm.Debit_Memo_Type__c == 'Fund Transfer') {
                    fundTransferMemos.add(dm);
                } else {
                    otherMemos.add(dm);
                }
            } else {
                otherMemos.add(dm); // If null, put in others
            }
            debitMap.put(dm.id,dm);
        }
        
        //=========Debitor Creation End =================/
        
        // Final List to be updated:
        List<Receipt__c> recToUpdate = new List<Receipt__c>();
        List<Credit_Memo__c> cmToUpdate = new List<Credit_Memo__c>();
        Map<ID,Invoice_Item__c> updateInvoiceItems = new Map<Id,Invoice_Item__c>();        
        Map<ID,Debit_Memo__c> updateDebitMemos = new Map<Id,Debit_Memo__c>(); 
        
        
        //=== Call Method to create TransactionList ====//
        
        /*Application Sequence
        ------------------------
        
        Oqood
        addmin
        DP
        Others
        
        Penality 
        Refund
        FT
        otherMemos
        
        */
        
        //OQUD Fees
        if(oqudFeesInvoices.size() > 0 ){
            for(Invoice__c inv : oqudFeesInvoices){
                CreditorWrapperList = DoApplicationInvoice( inv,CreditorWrapperList);
            }
        }
        //Admin fees
        if(adminFeeInvoices.size() > 0 ){
            for(Invoice__c inv : adminFeeInvoices){
                CreditorWrapperList = DoApplicationInvoice( inv,CreditorWrapperList);           
            }
        }
        //DP fees
        if(DPInvoices.size() > 0 ){
            for(Invoice__c inv : DPInvoices){
                CreditorWrapperList = DoApplicationInvoice( inv,CreditorWrapperList);       
            }
        }
        // Other Invoices
        if(otherInvoices.size() > 0 ){
            for(Invoice__c inv : otherInvoices){
                CreditorWrapperList = DoApplicationInvoice( inv,CreditorWrapperList);       
            }
        }
        
        if(penaltyMemos.size() > 0) {
            for(Debit_Memo__c dm : penaltyMemos){
                CreditorWrapperList = DoApplicationDM(dm,CreditorWrapperList);
            }
        }
        /*else if(penaltyRefundMemos.size() > 0) {
            for(Debit_Memo__c dm : penaltyRefundMemos){
                CreditorWrapperList = DoApplicationDM(dm,CreditorWrapperList);
            }
        }
        else if(fundTransferMemos.size() > 0) {
            for(Debit_Memo__c dm : fundTransferMemos){
                CreditorWrapperList = DoApplicationDM(dm,CreditorWrapperList);
            }
        }*/
        else if(otherMemos.size() > 0) {
            for(Debit_Memo__c dm : otherMemos){
                CreditorWrapperList = DoApplicationDM(dm,CreditorWrapperList);
            }
        }
        
        //-----------Update Records =======//
        if(InvoiceItemMap!=null && InvoiceItemMap.size()>0){
            update InvoiceItemMap.values();
        }
        if(debitMap!=null && debitMap.size()>0){
            update debitMap.values();
        }       
        
        if(insertTransations.size() > 0)
            insert insertTransations;
        
        if(CreditorWrapperList!=null && CreditorWrapperList.size()>0){
            for(CreditorWrapper cw: CreditorWrapperList){
                
                if(getObjectTypeById(cw.recordId)=='Receipt__c'){
                    Receipt__c  rec= new Receipt__c();
                    rec.id =cw.recordId;
                    rec.Applied_Amount_Number__c = cw.appliedAmount;
                    rec.Refund_Amount__c = cw.refundAmount;
                    rec.Fund_Transfer_Amount__c = cw.ftAmount;
                    recToUpdate.add(rec);
                }
                if(getObjectTypeById(cw.recordId)=='Credit_Memo__c'){
                    Credit_Memo__c cm = new Credit_Memo__c();
                    cm.id =cw.recordId;
                    cm.Applied_Amount_Number__c = cw.appliedAmount;
                    cm.Refund_Amount__c = cw.refundAmount;
                    cm.Fund_Transfer_Amount__c = cw.ftAmount;
                    cmToUpdate.add(cm);
                }
            }
        }
        
        if(recToUpdate.size() > 0)
            update recToUpdate;
        
        if(cmToUpdate.size() > 0)
            update cmToUpdate;
        
        //update payment plan on unit
        
         List<ID> invoiceLst = new List<ID>();
        for(Invoice_Item__c item : InvoiceItemMap.values()){
            invoiceLst.add(item.Invoice__c);
        }
        
        List<invoice__c> invToUpdate  = [select id, Invoice_Description__c,Due_Amount_Inclusive_VAT__c,Amount_Paid_Including_Adjusted_Amount__c, Payment_Term__c, Payment_Term__r.Paid_Amount__c, Payment_Term__r.Paid_Amount_Number__c, Adjusted_Amount__c,  Amount_Paid__c, Invoice_Status__c, Invoice_Category__c, Is_Migrated__c 
                                         from invoice__c  where id  in:invoiceLst ];
        
        List<Payment_Line_Item__c> ptToUpdate = new List<Payment_Line_Item__c>();
        List<Id> ptIdUniq = new List<Id>();
        Map<id,Payment_Line_Item__c> ptermMap = new Map<id,Payment_Line_Item__c>();
        
        for(invoice__c inv : invToUpdate){
            if(!ptermMap.keySet().contains(inv.Payment_Term__c) && inv.Payment_Term__c!=null ){
                Decimal newAmt = inv.Amount_Paid_Including_Adjusted_Amount__c;
                
                Payment_Line_Item__c tempPt = new Payment_Line_Item__c();
                tempPt.Id = inv.Payment_Term__c;
                tempPt.Paid_Amount__c = newAmt;
                tempPt.Paid_Amount_Number__c = newAmt;
                ptermMap.put(inv.Payment_Term__c,tempPt);
            }
        }
        update ptermMap.values();
        //-----------Update Records Ends =======//
    }
    
    
    public  List<CreditorWrapper>  DoApplicationInvoice(invoice__c invoice, List<CreditorWrapper> Creditors){
               
        for(Invoice_Item__c invItem : invoice.Invoice_Items__r){
            invItem = InvoiceItemMap.get(invItem.id); 
            Decimal balacetoPay = invItem.Total_Due_Amount_inclusive_vat__c - (invItem.Paid_Amount__c + invItem.Adjust_Amount__c);
            
            For(CreditorWrapper cr : Creditors){
                
                if(balacetoPay <=0)
                    break;
                if(cr.UnappliedAmount<=0)
                    continue;
                
                if(balacetoPay<=cr.UnappliedAmount){
                    
                    //create Transaction 
                    insertTransations.add(createTransaction(balacetoPay,cr.recordId, invItem.id,'' ));
                    
                    //Upodate Debitor
                    invItem.Paid_Amount__c += balacetoPay;
                    InvoiceItemMap.put(invItem.id, invItem);
                    
                    //Update Creditor
                    cr.UnappliedAmount -= balacetoPay;
                    cr.appliedAmount += balacetoPay;
                    balacetoPay=0;
                }
                else if( balacetoPay>cr.UnappliedAmount){
                    
                    //create Transaction 
                    insertTransations.add(createTransaction(cr.UnappliedAmount,cr.recordId, invItem.id, '' ));
                    
                    //Upodate Debitor
                    invItem.Paid_Amount__c += cr.UnappliedAmount;
                    InvoiceItemMap.put(invItem.id, invItem);
                    
                    //Update Creditor
                    balacetoPay -= cr.UnappliedAmount;
                    cr.appliedAmount += cr.UnappliedAmount;
                    cr.UnappliedAmount =0;
                }
            }
        }
        return Creditors;
    }
    
    public List<CreditorWrapper>  DoApplicationDM(Debit_Memo__c dm, List<CreditorWrapper> Creditors) {
        
        //dm = debitMap.get(dm.id);
        system.debug('debitMap>>'+debitMap);
        Decimal debitAmountNumber = dm.Debit_Amount_Number__c != null ? dm.Debit_Amount_Number__c : 0;
        Decimal appliedAmountNumber = dm.Applied_Amount_Number__c != null ? dm.Applied_Amount_Number__c : 0;
        Decimal balacetoPay = debitAmountNumber  - appliedAmountNumber;
        String dmType = dm.Debit_Memo_Type__c=='Fund Transfer'?'Fund Transfer':(dm.Debit_Memo_Type__c=='Customer Refund'? 'Refund' :'');
            For(CreditorWrapper cr : Creditors){
                
                if(balacetoPay <=0)
                    break;
                if(cr.UnappliedAmount<=0)
                    continue;
                
                if(balacetoPay<=cr.UnappliedAmount){
                    
                    //create Transaction 
                    insertTransations.add(createTransaction(balacetoPay,cr.recordId, dm.id , dmType));
                    
                    //Update Debitor
                    dm.Applied_Amount_Number__c = appliedAmountNumber + balacetoPay;
                    debitMap.put(dm.id, dm);
                    
                    //Update Creditor
                    if(dmType=='Fund Transfer') cr.ftAmount += balacetoPay;
                    else if(dmType=='Refund') cr.refundAmount += balacetoPay;
                    else cr.appliedAmount += balacetoPay;
                    cr.UnappliedAmount -= balacetoPay;
                    balacetoPay=0;
                }
                else if( balacetoPay>cr.UnappliedAmount){
                   
                    //create Transaction  
                    insertTransations.add(createTransaction(cr.UnappliedAmount,cr.recordId, dm.id , dmType));
                    
                    //Update Debitor
                    dm.Applied_Amount_Number__c = appliedAmountNumber + cr.UnappliedAmount;
                    debitMap.put(dm.id, dm);
                    
                    //Update Creditor
                    if(dmType=='Fund Transfer')  cr.ftAmount += cr.UnappliedAmount;  
                    else if(dmType=='Refund') cr.refundAmount += cr.UnappliedAmount;
                    else cr.appliedAmount += cr.UnappliedAmount;
                    balacetoPay -= cr.UnappliedAmount;                    
                    cr.UnappliedAmount =0;
                }
            }
        
        return Creditors;
    }
    
    public Transaction__c createTransaction(Decimal appliedAmount, String CreditorId, String DebitorId, String trType){
        
        Transaction__c tr = new Transaction__c();
        
        if(getObjectTypeById(CreditorId)=='Receipt__c') tr.Receipt__c   = CreditorId;
        if(getObjectTypeById(CreditorId)=='Credit_Memo__c') tr.Credit_Memo__c = CreditorId;
        if(getObjectTypeById(DebitorId)=='Invoice_Item__c') tr.Invoice_Item__c = DebitorId;
        if(getObjectTypeById(DebitorId)=='Debit_Memo__c') tr.Debit_Memo__c = DebitorId;
        
        tr.Amount_Number__c = appliedAmount;
        tr.Type__c=trType!=null? trType:'';
        tr.Sync_Transaction_to_Oracle__c = true;
        tr.Trnasaction_Date__c = System.today();
        tr.GL_Date__c = System.today();
        return tr;                    
    }
    
    public Boolean getObjectTypeByIdCredit(Id recordId) {
        
        String creditMemoPrefix = Credit_Memo__c.sObjectType.getDescribe().getKeyPrefix();
        String receiptPrefix = Receipt__c.sObjectType.getDescribe().getKeyPrefix();
        
        if (recordId.getSObjectType() == Credit_Memo__c.SObjectType)
            return true;
        else
            return false;
    }
    
    public String getObjectTypeById(Id recordId) {
        
        if (recordId.getSObjectType() == Receipt__c.SObjectType)
            return 'Receipt__c';
        if (recordId.getSObjectType() == Credit_Memo__c.SObjectType)
            return 'Credit_Memo__c';
        if (recordId.getSObjectType() == Debit_Memo__c.SObjectType)
            return 'Debit_Memo__c';
        if (recordId.getSObjectType() == invoice__c.SObjectType)
            return 'invoice__c';
        if (recordId.getSObjectType() == Invoice_Item__c.SObjectType)
            return 'Invoice_Item__c';
        else
            return 'Object Name not found';
    }
    
    public class CreditorWrapper {
        public Id recordId { get; set; }
        public String doctype {get; set;}
        public Decimal appliedAmount { get; set; }
        public Decimal unappliedAmount { get; set; }
        public Decimal refundAmount { get; set; }
        public Decimal ftAmount { get; set; }
    }
    
}