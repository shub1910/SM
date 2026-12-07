public class convertInvoiceToActualBatch implements Database.Batchable<sObject>,Database.AllowsCallouts, Schedulable {
    
    public Date dueDate = System.today();
    
    public void execute(SchedulableContext SC) {
        Database.executeBatch(new ConvertInvoiceToActualBatch(),1);
    }
    
    
    
    public Database.QueryLocator start(Database.BatchableContext BC){ 
        
        date todayDate = System.Today();
        
        List<String> statusList = new List<String>{'Booking Under Approval','Rejected','Timed Out','Cancelled','KYC Rejected','Refund Cancellation','Auto Rejected','Token Payment Rejected'};
            
            String query = 'select id,name , Sync_Invoice_to_Oracle__c, Validated__c,GL_Date__c, Payment_Term__r.id,Payment_Term__r.Invoice_Generated__c, Invoice_Category__c from Invoice__c  where Invoice_Status__c != \'Canceled\' and Invoice_Category__c=\'Proforma\' AND Payment_Term__r.Payment_Date__c != null AND Payment_Term__r.Selected_Payment_Plan__r.Customer_Unit__r.Status__c != \'Cancelled\' AND Payment_Term__r.Selected_Payment_Plan__r.Is_Active__c = true and Payment_Term__r.Installment__c != \'DP\' and Payment_Term__r.Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Deal_Status__c not in: statusList and Payment_Term__r.Payment_Date__c<=:todayDate';
        
        System.debug('Inside Start query '+query);
        
        return Database.getQueryLocator(query);    
    }
    
    public void execute(Database.BatchableContext BC, List<Invoice__c> InvoiceList){
        
        List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
        Map<id,Invoice__c> InvoiceMap = new map<id,Invoice__c>();
        
        List<Payment_Line_Item__c> PaymentLineItemList = new List<Payment_Line_Item__c>();
        for(Invoice__c inv:InvoiceList){
            if(inv.Invoice_Category__c == 'Proforma'){
                inv.Sync_Invoice_to_Oracle__c= true;
                inv.Invoice_Category__c= 'Actual';
                inv.Validated__c= true;
                //inv.GL_Date__c = pl.Payment_Date__c;
                
                Payment_Line_Item__c pi = new Payment_Line_Item__c();
                pi.id = inv.Payment_Term__r.id;
                pi.Invoice_Generated__c = true;
                PaymentLineItemList.add(pi);	
                
                invoicesToUpdate.add(inv);
            }
            
        }
        
        System.debug('invoicesToUpdate'+invoicesToUpdate.size());            
        if(invoicesToUpdate!=null && invoicesToUpdate.size()>0 ){
            update invoicesToUpdate;           
        }
        
        if(PaymentLineItemList.size() > 0)
            update PaymentLineItemList;
    }
    
    
    
    
    public void finish(Database.BatchableContext BC){
        
    }
    
    /*

public Database.QueryLocator start(Database.BatchableContext BC){ 
System.debug('Inside start');
Payment_Call_Filter__mdt paymentMdtDetails = [SELECT Id, Label, Project_Codes__c, DueDate__c, oracleSynch__c FROM Payment_Call_Filter__mdt WHERE Label = 'Actual Invoice Generation' LIMIT 1];
Date nextDate = paymentMdtDetails.DueDate__c;
List<String> statusList = new List<String>{'Booking Under Approval','Rejected','Timed Out','Cancelled','KYC Rejected','Refund Cancellation','Auto Rejected','Token Payment Rejected'};


String filter;

date todayDate = System.Today();        
filter = ' AND Payment_Date__c <= :todayDate';

String query = 'SELECT Id, Name,Payment_Date__c,Milestone__c, Milestone__r.Type__c, Milestone__r.Name,Milestone__r.Event_Type__c, Installment__c,Milestone__r.Days__c, Milestone__r.Months__c,Final_Amount__c, ' +
'Invoice_Generated__c, VAT__c, Invoice_Status__c, Balance_to_Pay__c, Selected_Payment_Plan__r.Sales_Booking__c, Due_Amount_Number__c, Payment_Milestone_Name__c,isProformaInvoiceGenerated__c, ' +
'Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c, Paid_Amount_Number__c, Selected_Payment_Plan__r.Customer_Unit__c, Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__c, ' +
'Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c, (Select Id, Name, Sync_Invoice_to_Oracle__c, Payment_Term__r.Invoice_Generated__c,Invoice_Category__c,Auto_created_by_Batch__c,Payment_Term__r.Payment_Date__c,Due_Amount_Inclusive_VAT__c ' +
'from Invoices__r where Invoice_Status__c != \'Canceled\' and Invoice_Category__c=\'Proforma\') ' +
'FROM Payment_Line_Item__c WHERE Payment_Date__c != null AND Selected_Payment_Plan__r.Customer_Unit__r.Status__c != \'Cancelled\' AND Selected_Payment_Plan__r.Is_Active__c = true AND Installment__c != \'DP\' AND Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Deal_Status__c not in: statusList '; // removing AND Invoice_Generated__c=false

if (String.isNotBlank(filter)) {
query += filter;
}
System.debug('Inside Start query '+query);

return Database.getQueryLocator(query);    
}

public void execute(Database.BatchableContext BC, List<Payment_Line_Item__c> paymentTermList){

List<Invoice__c> invoiceList = new List<Invoice__c>();
List<ID> invoiceIdListToSync = new List<Id>();
Map<id,Invoice__c> InvoiceMap = new map<id,Invoice__c>();

List<Payment_Line_Item__c> PaymentLineItemList = new List<Payment_Line_Item__c>();

for(Payment_Line_Item__c pl : paymentTermList){	
if(pl.Invoices__r.size() >0){
System.debug('Inside Invoices__r');
Decimal FinalAmt = 0.0;
for(Invoice__c inv : pl.Invoices__r){
if(inv.Invoice_Category__c == 'Proforma'){ //removed && pl.Invoice_Generated__c == false check
inv.Sync_Invoice_to_Oracle__c= true;
inv.Invoice_Category__c= 'Actual';
inv.Validated__c= true;
inv.Billing_Date__c = pl.Payment_Date__c;
inv.Invoice_Due_Date__c = pl.Payment_Date__c;
inv.GL_Date__c = pl.Payment_Date__c;
invoiceList.add(inv);
invoiceIdListToSync.add(inv.id);
InvoiceMap.put(inv.id,inv);
pl.Invoice_Generated__c = true;
PaymentLineItemList.add(pl);
}
}
}
}

if(invoiceList.size() > 0){

System.debug('invoiceList'+invoiceList.size());            
if(invoiceList!=null ){
update invoiceList;           
OracleCalloutController.GLInvoiceCalloutSync(invoiceIdListToSync);
}

if(PaymentLineItemList.size() > 0)
update PaymentLineItemList;
}
}

*/
    
    
    
}