//TestClass --> createPorformaInvoiceForPaymentTermTest
public class createPorformaInvoiceForPaymentTermBatch implements Database.Batchable<sObject>,Database.Stateful, Schedulable{
    
    public Date InvDate = System.today().addDays(30);
    public Set<Id> successPtIds = new Set<Id>();
    
    public void execute(SchedulableContext SC) {
        Database.executeBatch(new createPorformaInvoiceForPaymentTermBatch(),1); 
    }
    
    public Database.QueryLocator start(Database.BatchableContext BC){
        
        String filter;
        Date nextDate ;
        String projCode ='';
        
        String  query = 'select id , Allow_Auto_Invoice_Generation__c from project__c where Allow_Auto_Invoice_Generation__c=true';
        if (String.isNotBlank(filter)) {
       //     query += filter;
        }
        System.debug('Inside Start query '+query);
        
        
        return Database.getQueryLocator(query);    
    }
    
    public void execute(Database.BatchableContext BC, List<project__c> projectLst) {
        System.debug('Inside Execute');
        System.debug('projectLst'+ projectLst);
        
        String filter = ' AND Payment_Date__c <= :InvDate';
        
        //List<String> statusList = new List<String>{'Booking Under Approval','Rejected','Timed Out','Cancelled','Transferred','KYC Rejected','Refund Cancellation','Auto Rejected','Token Payment Rejected'};
        List<String> statusList = Label.Invoices_Status_List.split(',');
        
        List<Id> projectIdLst = new List<ID>();
        for(project__c pro: projectLst){
            projectIdLst.add(pro.id);
        }
        System.debug('projectIdLst'+ projectIdLst);
        
        String query ='';
        if(projectIdLst!=null && projectIdLst.size()>0){
            
            query = 'SELECT Id, Name, Payment_Date__c, Milestone__c, Milestone__r.Type__c, Milestone__r.Name, Milestone__r.Event_Type__c, Installment__c,Final_Amount__c, ' +
                'Milestone__r.Days__c, Milestone__r.Months__c, Invoice_Generated__c, VAT__c, Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__c,porformaInvoiceGenerationFailed__c, ' +
                'Invoice_Status__c, Balance_to_Pay__c, Selected_Payment_Plan__r.Sales_Booking__c, Due_Amount_Number__c,VAT_Rate__c, Payment_Milestone_Name__c,actualInvoiceGenerationFailed__c, ' +
                'Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c,isProformaInvoiceGenerated__c, ' +
                'Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c, Paid_Amount_Number__c, Selected_Payment_Plan__r.Customer_Unit__c,'+
                '(SELECT Id, Name, Sync_Invoice_to_Oracle__c, Payment_Term__r.Invoice_Generated__c,Invoice_Category__c,Auto_created_by_Batch__c,Payment_Term__r.Payment_Date__c,Due_Amount_Inclusive_VAT__c FROM Invoices__r WHERE Invoice_Status__c != \'Canceled\')' +
                'FROM Payment_Line_Item__c WHERE Invoice_Generated__c = false and Payment_Date__c != null AND Selected_Payment_Plan__r.Customer_Unit__r.Status__c != \'Transferred\' AND Selected_Payment_Plan__r.Is_Active__c = true AND '+
                ' Selected_Payment_Plan__r.Customer_Unit__r.Unit_Active__c = \'Yes\' AND Installment__c != \'DP\' AND Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Deal_Status__c not in: statusList and Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.id in:projectIdLst '+
                ' AND Selected_Payment_Plan__r.Sales_Booking__r.Token_Acknowledgement__c=true ';

            
            if (String.isNotBlank(filter)) {
                query += filter;
            }
            System.debug('Inside Start query '+query);
            
        }
        
        List<Payment_Line_Item__c> paymentTermList = Database.query(query);         
        
        if(paymentTermList!=null && paymentTermList.size()>0){
            Map<Id, Decimal> paymentTermIdTotalDueAmountMap = new Map<Id, Decimal>();
            List<Payment_Line_Item__c> pTList = new List<Payment_Line_Item__c>();
            
            for(Payment_Line_Item__c pl : paymentTermList){
                Decimal FinalAmt = 0.0;
                if(pl.Invoices__r.size() >0){
                    for(Invoice__c inv : pl.Invoices__r){
                        System.debug('inv '+ inv);
                        if(inv.Invoice_Category__c != 'Proforma' && pl.Invoice_Generated__c == true){
                            FinalAmt = FinalAmt + inv.Due_Amount_Inclusive_VAT__c;
                        }
                    }
                    if(FinalAmt > 0){
                        paymentTermIdTotalDueAmountMap.put(pl.Id, FinalAmt);
                    } 
                    if(FinalAmt > 0 && FinalAmt < pl.Final_Amount__c && pl.isProformaInvoiceGenerated__c == false){
                        pTList.add(pl);
                    }
                }else if(pl.Invoices__r.size() == 0){
                    System.debug('inv 0');
                    if(pl.isProformaInvoiceGenerated__c == false && pl.Invoice_Generated__c == false && pl.Final_Amount__c == pl.Balance_to_Pay__c){
                        pTList.add(pl);   
                    }
                }
                
                
            }        
            System.debug('pTList '+ pTList);
            
            Set<Id> paymentTermIds = PaymentLineItemTriggerHandler.createPorformaInvoiceForPaymentTerms(pTList,false,paymentTermIdTotalDueAmountMap,false);
            successPtIds = paymentTermIds;
            
        }
        
    }
    
    public void finish(Database.BatchableContext BC){
        
    }
}