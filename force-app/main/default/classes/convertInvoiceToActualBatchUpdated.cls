global with sharing class convertInvoiceToActualBatchUpdated implements Database.Batchable<sObject>,Database.AllowsCallouts, Schedulable {

    global List<Id> processedIds = new List<Id>();
    public date todayDate = System.Today();
    global void execute(SchedulableContext SC) {
        Database.executeBatch(new convertInvoiceToActualBatchUpdated(),1);
    }

    global Database.QueryLocator start(Database.BatchableContext BC){ 

        
//String query = 'SELECT Id,Customer_Unit__r.Account__r.Account_Number__c,Transaction_Type__c,Invoice_Due_Date__c,Project_Name__c,Payment_Term__c FROM Invoice__c where  Invoice_Category__c = \'Proforma\' and Invoice_Due_Date__c<= TODAY and Payment_Term__c != null and Cancelled__c =false  and Customer_Unit__r.Unit_Active__c =\'Yes\' and Customer_Unit__r.Account__r.Account_Number__c != null and Transaction_Type__c != null';
        //String query ='SELECT Id,Invoice_Category__c,overdued__c,BalanceToPay__c,Customer_Unit__r.Account__r.Account_Number__c,Transaction_Type__c,Invoice_Due_Date__c,Project_Name__c,Payment_Term__c, Is_due_date_reached__c FROM Invoice__c where   Cancelled__c =false and Customer_Unit__r.Unit_Active__c =\'Yes\' and Customer_Unit__r.Account__r.Account_Number__c != null and Transaction_Type__c != null  and ( ( Invoice_Category__c = \'Proforma\' and Invoice_Due_Date__c<= TODAY and Payment_Term__c != null ) OR (Invoice_Category__c != \'Proforma\' and overdued__c =true and BalanceToPay__c<=0 ) OR (Invoice_Category__c != \'Proforma\' and overdued__c =false and BalanceToPay__c >0 and Invoice_Due_Date__c< TODAY)) ';    
          String query ='SELECT Id,Invoice_Category__c,overdued__c,BalanceToPay__c,Customer_Unit__r.Account__r.Account_Number__c,Transaction_Type__c,Invoice_Due_Date__c,Project_Name__c,Payment_Term__c, Is_due_date_reached__c FROM Invoice__c where   Cancelled__c =false and Customer_Unit__r.Unit_Active__c =\'Yes\' and Customer_Unit__r.Account__r.Account_Number__c != null and Transaction_Type__c != null  and ( ( Invoice_Category__c = \'Proforma\' and Invoice_Due_Date__c<= TODAY and Payment_Term__c != null ) OR (Invoice_Category__c != \'Proforma\' and overdued__c =true and BalanceToPay__c<=0 ) OR (Invoice_Category__c != \'Proforma\' and overdued__c =false and BalanceToPay__c >0 and Invoice_Due_Date__c< TODAY) OR (Invoice_Category__c != \'Proforma\' and Is_due_date_reached__c=false  and Invoice_Due_Date__c <= TODAY)) ';    
        return Database.getQueryLocator(query);    
    }

    global void execute(Database.BatchableContext BC, List<Invoice__c> invoiceList){
        List<ID> invoiceIdListToSync = new List<Id>();
        List<Payment_Line_Item__c> PaymentLineItemList = new List<Payment_Line_Item__c>();

        for(Invoice__c inv : invoiceList) {
            
            // for invoice convertion
            if(inv.Invoice_Category__c == 'Proforma' && inv.Invoice_Due_Date__c<= todayDate && inv.Payment_Term__c != null) {
                inv.Sync_Invoice_to_Oracle__c= true;
                inv.Invoice_Category__c= 'Actual';
                inv.Validated__c= true;
                inv.overdued__c  = true;
                
                Payment_Line_Item__c pli = new Payment_Line_Item__c();
                pli.Id = inv.Payment_Term__c;
                pli.Invoice_Generated__c = true;
                PaymentLineItemList.add(pli);
                invoiceIdListToSync.add(inv.id); 
            }
            
            // for overdue false
            if(inv.Invoice_Category__c != 'Proforma' && inv.overdued__c ==true && inv.BalanceToPay__c<=0){
                inv.overdued__c = false;
            }
                    
            // for overdue true
            if(inv.Invoice_Category__c != 'Proforma' && inv.overdued__c ==false && inv.BalanceToPay__c >0 && inv.Invoice_Due_Date__c< todayDate){
                inv.overdued__c = true;

            }
            //Due date Reached Field logic
             if(inv.Invoice_Category__c == 'Actual' && inv.Is_due_date_reached__c ==false && inv.Invoice_Due_Date__c != null && inv.Invoice_Due_Date__c <= todayDate) {
                inv.Is_due_date_reached__c = true;

            }
        }

        if(invoiceList.size() > 0) update invoiceList;
        
        if(PaymentLineItemList.size() > 0) update PaymentLineItemList;


    }

    global void finish(Database.BatchableContext BC){

        //if(processedIds.size() > 0) OracleCalloutController.GLInvoiceCalloutSync(processedIds);
        
    }


}