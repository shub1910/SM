global class ScheduleSettleCreditMemoIntoInvoices implements Schedulable {
    global void execute(SchedulableContext sc) {
        List<String> invoiceStatus = new List<String>{'Open','Partially Paid'};
        List<String> invoiceCategory = new List<String>{'Actual','Advance'};
        List<Id> unitIds = new List<Id>();

        for(Customer_Unit__c unit : [SELECT Id, Name,(select id,Unapplied_Amount__c,Applied_Amount_Number__c from Credit_Memos__r where (Credit_Memo_Type__c = 'Fund Transfer' or Odoo_Description__c in ('Manual Receipt Adjustment','Discount Given')) and Status__c not in ('Applied') order by Credit_Memo_Date__c),
                             (SELECT Id, Name, BalanceToPay__c, VAT_Amount__c, Payment_Term__c, Invoice_Due_Date__c, GL_Date__c,Amount_Paid__c,Due_Amount_Inclusive_VAT__c,Payment_Term__r.Installment__c,Additional_Charge_Line_Item__c,Additional_Charge_Line_Item__r.Additional_Charges__r.Other_Charge__r.Charges_Name__c,Invoice_Description__c FROM Invoices__r 
                              WHERE (OIC_Paas_Id__c != null AND BalanceToPay__c > 0 AND Invoice_Category__c IN: invoiceCategory AND Invoice_Status__c IN: invoiceStatus) OR (is_migrated__c = true AND BalanceToPay__c > 0 AND Invoice_Category__c IN: invoiceCategory AND Invoice_Status__c IN: invoiceStatus) ORDER BY Invoice_Due_Date__c ASC) 
                             FROM Customer_Unit__c where Unit_Active__c = 'Yes']){
                                            
                                            if(unit.Credit_Memos__r.size() > 0 && unit.Invoices__r.size() > 0){
                                                unitIds.add(unit.id);
                                            }
                
            }
        

        if (!unitIds.isEmpty()) {
            Database.executeBatch(new SettleCreditMemoIntoInvoicesBatch(unitIds) , 1);
        }
    }
}