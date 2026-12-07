/*https://samanadevelopers--partial.sandbox.my.salesforce.com/_ui/common/apex/debug/ApexCSIPage#
* Author:   Jayprakash Bharti
* Desc:     Hold commounly used Method related to update Cutomer Unit
* ==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | October 08, 2025 | Jayprakash Bharti | added method UpdateUnitRealizedCollection()

**/
global class CustomerUnitUtility implements Database.Batchable<sObject>, Schedulable{
    
    
    global void execute(SchedulableContext sc) {
        
        CustomerUnitUtility batchJob = new CustomerUnitUtility();
        Database.executeBatch(batchJob, 10);
    }
    
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        
        return Database.getQueryLocator([
            select id from Customer_Unit__c where Unit_Active__c ='Yes'
        ]);
        
    }
    
    global void execute(Database.BatchableContext BC, List<Customer_Unit__c> scope) {
        
        List<ID> custUnitIds = new List<ID>();
        for(Customer_Unit__c sc: scope){
            custUnitIds.add(sc.id);
        }
        
        UpdateUnitRealizedCollection(custUnitIds,true);
    }
    global void finish(Database.BatchableContext BC) {
       
        
    }
    
    
    @future
    public static void UpdateUnitFinanaceData(List<String> unitIdList, Boolean updateCU){
        List<Customer_unit__c> cuListToUpdate = new List<Customer_unit__c>();
        
        UpdateUnitRealizedCollection(unitIdList,updateCU);
        
    }
    // CustomerUnitUtility.UpdateUnitFinanaceData(new list<String>{cu.id},true);
    public static List<Customer_unit__c> UpdateUnitRealizedCollection(List<String> unitIdList, Boolean updateCU){
        List<Customer_unit__c> cuListToUpdate = new List<Customer_unit__c>();
        String labelValue = Label.Credit_Memo_Types_for_SOA;
        
        try{
            String cmType;
            if(unitIdList != null && unitIdList.size() > 0){
                List<Customer_unit__c> unitList = [select id,Realise_Collection__c,Credit_Discount__c,Applied_Amount__c,Unapplied_Receipt_Amount__c,Unapplied_Credit_Memo_Amount__c,Unapplied_PDCs__c,Un_Realized_Collection_PDCs__c,Un_Realized_Collection_DDS__c,Realised_Escrow_Inflow__c, 
                                             Refund__c,Fund_Transfer__c,Penalty_Paid__c,Penalty__c,Proforma_Penalty__c,Proforma_Penalty_Paid__c,
                                             (select id,Receipt_Amount_Project_Currency__c,Unapplied_Amount__c,Refund_Amount__c,Fund_Transfer_Amount__c,Applied_Amount_Number__c, Receipt_Method__c, Receipt_Method__r.BankAccount__c, Receipt_Method__r.BankAccount__r.Account_Type__c from Receipts__r where Oracle_Receipt_Status__c='CLEARED' and Is_Receipt_Reversed__c=false),
                                             (select id, Inventory_cheque_status__c, Cheque_Date__c, Cheque_Amount__c  from PDCs__r where Receipt__r.Oracle_Receipt_Status__c ='REMITTED' and Receipt__r.Is_Receipt_Reversed__c=false ),
                                             (select id, Claimed_Amount__c, DDS_Status__c from DDS_Records__r ),
                                             (select id,Credit_Amount_Number__c,Credit_Memo_Type__c,Fund_Transfer_Amount__c,Refund_Amount__c,Applied_Amount_Number__c,Unapplied_Amount__c  from Credit_Memos__r Where cancelled__c = false and  RecordType.DeveloperName = 'Applicable'  ),
                                             (select id,Due_Amount__c,Due_Amount_Inclusive_VAT__c,BalanceToPay__c,Amount_Paid_Including_Adjusted_Amount__c,Amount_Paid__c,Adjusted_Amount__c,VAT_Amount__c,Transaction_Type__r.Oracle_Transaction_Type_Name__c, Transaction_Type_Name__c,Payment_Term__r.Installment__c, Payment_Term__r.Percent__c, Payment_Term__r.Due_Type__c   from Invoices__r Where cancelled__c = false and  Invoice_Category__c = 'Actual'  ),
                                             (select id,Debit_Amount_Number__c,Debit_Memo_Category__c,Debit_Memo_Type__c,Applied_Amount_Number__c from Debit_Memos__r where cancelled__c=false and  waived_off__c=false) from 
                                             Customer_unit__c where id in:unitIdList ];
                                            //  Added By akshay
                Set<Id> ddsIdsToCheck = new Set<Id>();
                for (Customer_unit__c unit : unitList) {
                    for (DDS__c dds : unit.DDS_Records__r) {
                        if (dds.DDS_Status__c == 'Cleared' || dds.DDS_Status__c == 'Paid') {
                            ddsIdsToCheck.add(dds.Id);
                        }
                    }
                }
                
                Map<Id, Boolean> ddsHasClearedReceipt = new Map<Id, Boolean>();
                if (!ddsIdsToCheck.isEmpty()) {
                    for (Receipt__c rec : [SELECT DDS__c FROM Receipt__c WHERE DDS__c IN :ddsIdsToCheck AND Oracle_Receipt_Status__c = 'CLEARED' AND Is_Receipt_Reversed__c = false]) {
                        ddsHasClearedReceipt.put(rec.DDS__c, true);
                    }
                }

                for(Customer_unit__c unit : unitList){
                                                 Decimal realizedCollection = 0;
                                                 Decimal DiscountAmt = 0;
                                                 Decimal AppliedAmount  = 0;
                                                 Decimal UnappliedAmountRec  = 0;
                                                 Decimal UnappliedAmountCM  = 0;
                                                 Decimal UnRealizedCollection = 0;
                                                 Decimal UnRealizedCollectionDDS = 0;
                                                 Decimal dpAmt = 0;
                                                 Decimal dpAmtVat = 0;                                                 
                                                 Decimal dpPaid = 0;                                                 
                                                 Decimal FundTransfer = 0;                                                 
                                                 Decimal Refund = 0;                                                 
                                                 Decimal Penality = 0;                                                 
                                                 Decimal PenalityPaid = 0;
                                                 Decimal ProformaPenality = 0;                                                 
                                                 Decimal ProformaPenalityPaid = 0;
                                                 Decimal realisedEscrowInflowAmount = 0;
                                                 
                                                 Boolean updateFlag = false;
                                                 for(Receipt__c rec : unit.Receipts__r){
                                                     realizedCollection += rec.Receipt_Amount_Project_Currency__c != null ? rec.Receipt_Amount_Project_Currency__c : 0;
                                                     UnappliedAmountRec += rec.Unapplied_Amount__c != null ? rec.Unapplied_Amount__c : 0;
                                                    // AppliedAmount += rec.Receipt_Amount_Project_Currency__c - rec.Unapplied_Amount__c;
                                                     AppliedAmount += rec.Applied_Amount_Number__c != null ? rec.Applied_Amount_Number__c : 0;

                                                    if(rec.Receipt_Method__c != null && rec.Receipt_Method__r.BankAccount__c != null && rec.Receipt_Method__r.BankAccount__r.Account_Type__c == 'Escrow Account') {
														realisedEscrowInflowAmount += (rec.Receipt_Amount_Project_Currency__c != null ? rec.Receipt_Amount_Project_Currency__c : 0)
                                                            							- (
                                                                                            	(rec.Fund_Transfer_Amount__c != null ? rec.Fund_Transfer_Amount__c : 0) + 
                                                                                            	(rec.Refund_Amount__c != null ? rec.Refund_Amount__c : 0)
                                                                                          );                                                    }
                                                 }
                                                 for(Credit_Memo__c cm : unit.Credit_Memos__r){
                                                     cmType = cm.Credit_Memo_Type__c!=null ? cm.Credit_Memo_Type__c : '';
                                                     
                                                     if(cmType.containsIgnoreCase('Discount') ){
                                                         DiscountAmt +=cm.Credit_Amount_Number__c != null ? cm.Credit_Amount_Number__c : 0;
                                                         UnappliedAmountCM +=cm.Unapplied_Amount__c != null ? cm.Unapplied_Amount__c : 0;
                                                         AppliedAmount +=cm.Applied_Amount_Number__c != null ? cm.Applied_Amount_Number__c : 0;
                                                     }
                                                     else if( !cmType.containsIgnoreCase('Penalty')){
                                                         realizedCollection += cm.Credit_Amount_Number__c != null ? cm.Credit_Amount_Number__c : 0;
                                                         UnappliedAmountCM +=cm.Unapplied_Amount__c != null ? cm.Unapplied_Amount__c : 0;
                                                         AppliedAmount +=cm.Applied_Amount_Number__c != null ? cm.Applied_Amount_Number__c : 0;
                                                     }
                                                 }
                                                 for(Debit_Memo__c db : unit.Debit_Memos__r){
                                                     
                                                     if(db.Debit_Memo_Type__c =='Fund Transfer') {
                                                         FundTransfer += db.Debit_Amount_Number__c != null ? db.Debit_Amount_Number__c : 0;
                                                     }
                                                     
                                                     if(db.Debit_Memo_Type__c =='Customer Refund'){
                                                         Refund += db.Debit_Amount_Number__c != null ? db.Debit_Amount_Number__c : 0;
                                                     }
                                                     
                                                     if(db.Debit_Memo_Type__c.containsIgnoreCase('Penalty') && db.Debit_Memo_Category__c=='Actual'){
                                                         Penality += db.Debit_Amount_Number__c != null ? db.Debit_Amount_Number__c : 0;                                            
                                                         PenalityPaid += db.Applied_Amount_Number__c != null ? db.Applied_Amount_Number__c : 0;
                                                     }
                                                     if(db.Debit_Memo_Type__c.containsIgnoreCase('Penalty') && db.Debit_Memo_Category__c=='Proforma'){
                                                         ProformaPenality += db.Debit_Amount_Number__c != null ? db.Debit_Amount_Number__c : 0;                                            
                                                         ProformaPenalityPaid += db.Applied_Amount_Number__c != null ? db.Applied_Amount_Number__c : 0;
                                                     }
                                                 }
                                                 realizedCollection = realizedCollection-Refund-FundTransfer;
                                                 
                                                 for(PDC__c obj : unit.PDCs__r){
                                                     UnRealizedCollection += obj.Cheque_Amount__c != null ? obj.Cheque_Amount__c : 0;
                                                 }
                                                 
                                                 // Logic: Sums the Claimed_Amount__c of DDS records that are NOT Cleared, Cancelled, or Bounced
                                                 // Modified: If Cleared, we still sum it UNLESS it has a Cleared Receipt
                                                 for(DDS__c obj : unit.DDS_Records__r){
                                                     if (obj.DDS_Status__c == 'Cancelled' || obj.DDS_Status__c == 'Bounced') {
                                                         continue; // Never include these in UnRealized
                                                     }
                                                     
                                                     if (obj.DDS_Status__c == 'Cleared' || obj.DDS_Status__c == 'Paid') {
                                                         if (ddsHasClearedReceipt.containsKey(obj.Id)) {
                                                             continue; // Exclude from UnRealized because it has a truly cleared receipt
                                                         }
                                                     }
                                                     
                                                     // If it's DDS Secure, DDS Uploaded, or Cleared WITHOUT a Cleared Receipt, it stays in UnRealized!
                                                     UnRealizedCollectionDDS += obj.Claimed_Amount__c != null ? obj.Claimed_Amount__c : 0;
                                                 }
                                                 /*   
for(PDC__c obj : unit.PDCs__r){
UnRealizedCollection += obj.Cheque_Amount__c != null ? obj.Cheque_Amount__c : 0;
}*/
                                                 
                                                 for(Invoice__c obj : unit.Invoices__r){
                                                     //Payment_Term__r.Installment__c, Payment_Term__r.Percent__c
                                                     if(obj.Payment_Term__r.Installment__c!=null && obj.Payment_Term__r.Installment__c=='DP'){
                                                         dpAmt += obj.Due_Amount__c != null ? obj.Due_Amount__c : 0;
                                                         dpAmtVat += obj.Due_Amount_Inclusive_VAT__c != null ? obj.Due_Amount_Inclusive_VAT__c : 0;
                                                         dpPaid += obj.Amount_Paid_Including_Adjusted_Amount__c != null ? obj.Amount_Paid_Including_Adjusted_Amount__c : 0;
                                                     }
                                                 }
                                                 
                                                 
                                                 if(unit.Realise_Collection__c != realizedCollection||
                                                    unit.Credit_Discount__c != DiscountAmt||
                                                    unit.Unapplied_Receipt_Amount__c != UnappliedAmountRec||
                                                    unit.Unapplied_Credit_Memo_Amount__c != UnappliedAmountCM||
                                                    unit.Un_Realized_Collection_PDCs__c != UnRealizedCollection||
                                                    unit.Un_Realized_Collection_DDS__c != UnRealizedCollectionDDS||
                                                    unit.Applied_Amount__c != AppliedAmount||
                                                    unit.Refund__c != Refund||
                                                    unit.Fund_Transfer__c != FundTransfer||
                                                    unit.Penalty_Paid__c != PenalityPaid ||
                                                    unit.Penalty__c != Penality ||
                                                    unit.Proforma_Penalty__c != ProformaPenality ||
                                                    unit.Proforma_Penalty_Paid__c != ProformaPenalityPaid ||
                                                    unit.Realised_Escrow_Inflow__c != realisedEscrowInflowAmount
                                                    
                                                   ){
                                                       unit.Realise_Collection__c = realizedCollection;
                                                       unit.Unapplied_Receipt_Amount__c = UnappliedAmountRec;
                                                       unit.Credit_Discount__c = DiscountAmt;
                                                       unit.Unapplied_Credit_Memo_Amount__c = UnappliedAmountCM;
                                                       unit.Un_Realized_Collection_PDCs__c = UnRealizedCollection;
                                                       unit.Un_Realized_Collection_DDS__c = UnRealizedCollectionDDS;
                                                       unit.Applied_Amount__c = AppliedAmount;
                                                       unit.Refund__c = Refund;
                                                       unit.Fund_Transfer__c = FundTransfer;
                                                       unit.Penalty_Paid__c = PenalityPaid;
                                                       unit.Penalty__c = Penality;
                                                       unit.Proforma_Penalty__c = ProformaPenality;
                                                       unit.Proforma_Penalty_Paid__c = ProformaPenalityPaid;  
                                                       unit.Realised_Escrow_Inflow__c = realisedEscrowInflowAmount;                                                       
                                                       updateFlag=true;
                                                   }
                                                 
                                                 if(updateFlag)
                                                     cuListToUpdate.add(unit);
                                             }
                
            }
        }
        
        catch(Exception e) {
            System.debug('Error while calculating relalized amount: ' + e.getMessage());
        }
        
        system.debug('cuListToUpdate.size() >> '+cuListToUpdate.size());
        if(cuListToUpdate.size() > 0 && updateCU) 
            update cuListToUpdate;
        return cuListToUpdate;
    }
    
}