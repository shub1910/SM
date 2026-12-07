//Test:ReceiptAutoApplyButtonControllerTest
global class ScheduleSettleReceiptIntoInvoices implements Schedulable {
    
    
    global void execute(SchedulableContext sc) {
        
        List<Id> unitIds = new List<Id>();
        for(Customer_Unit__c unit : [SELECT Id, Name FROM Customer_Unit__c WHERE Unit_Active__c = 'Yes' AND Unapplied_Amounts__c > 0]){
            
            if(unit.Receipts__r.size() > 0 && unit.Invoices__r.size() > 0){ unitIds.add(unit.Id);}
            
        }
        
        Id batchJobId = Database.executeBatch(new ApplyPaymentsBatchViaActiveCustomerUnits(unitIds) , 1);
        System.debug('ApplyPaymentsBatchViaActiveCustomerUnits Id : '+batchJobId);
        
    }
    
    /*
    global void execute(SchedulableContext sc) {
        List<String> invoiceStatus = new List<String>{'Open','Partially Paid'};
        List<String> invoiceCategory = new List<String>{'Actual','Advance'};
        List<Id> unitIds = new List<Id>();

        for(Customer_Unit__c unit : [SELECT Id, Name, (SELECT Id,Receipt_Date__c, Name, Unapplied_Amount__c, Applied_Amount_Number__c FROM Receipts__r WHERE (OIC_Paas_Id__c != null AND Unapplied_Amount__c > 0 AND Receipt_Status__c != 'Cancelled'  AND Sync_Receipt_Reversal_to_Oracle__c = false and Oracle_Receipt_Status__c = 'CLEARED') OR (is_migrated__c = true AND Unapplied_Amount__c > 0 AND Receipt_Status__c != 'Cancelled'  AND Sync_Receipt_Reversal_to_Oracle__c = false AND Oracle_Receipt_Status__c = 'CLEARED') order by Receipt_Date__c asc), 
                                    (SELECT Id, Name, BalanceToPay__c, VAT_Amount__c, Payment_Term__c, Invoice_Due_Date__c, GL_Date__c,Amount_Paid__c,Due_Amount_Inclusive_VAT__c,Payment_Term__r.Installment__c,Additional_Charge_Line_Item__c,Additional_Charge_Line_Item__r.Additional_Charges__r.Other_Charge__r.Charges_Name__c,Invoice_Description__c FROM Invoices__r 
                                    WHERE (OIC_Paas_Id__c != null AND BalanceToPay__c > 0 AND Invoice_Category__c IN: invoiceCategory AND Invoice_Status__c IN: invoiceStatus) OR (is_migrated__c = true AND BalanceToPay__c > 0 AND Invoice_Category__c IN: invoiceCategory AND Invoice_Status__c IN: invoiceStatus) ORDER BY Invoice_Due_Date__c ASC) 
                                    FROM Customer_Unit__c WHERE Unit_Active__c = 'Yes']){
                                        
                                        if(unit.Receipts__r.size() > 0 && unit.Invoices__r.size() > 0)
                                            unitIds.add(unit.Id);
            
        }
         

        if (!unitIds.isEmpty()) {
            Database.executeBatch(new SettleReceiptIntoInvoicesBatch(unitIds) , 1);
        }
    }*/
}