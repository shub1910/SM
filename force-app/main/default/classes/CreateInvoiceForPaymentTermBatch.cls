// Test Class --> CreateInvoiceForPaymentTermBatchTest
public class CreateInvoiceForPaymentTermBatch implements Database.Batchable<sObject>,Database.Stateful, Schedulable{
    public Date InvDate = System.today().addDays(30);
    public Database.QueryLocator start(Database.BatchableContext BC){
        
        String query = 'SELECT Id, Name, Payment_Date__c, Milestone__c, Milestone__r.Type__c, Milestone__r.Name, Milestone__r.Event_Type__c, Installment__c,Final_Amount__c, ' +
            'Milestone__r.Days__c, Milestone__r.Months__c, Invoice_Generated__c, VAT__c, Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__c,porformaInvoiceGenerationFailed__c, ' +
            'Invoice_Status__c, Balance_to_Pay__c, Selected_Payment_Plan__r.Sales_Booking__c, Due_Amount_Number__c,VAT_Rate__c, Payment_Milestone_Name__c,actualInvoiceGenerationFailed__c, ' +
            'Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c,isProformaInvoiceGenerated__c, ' +
            'Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c, Paid_Amount_Number__c, Selected_Payment_Plan__r.Customer_Unit__c '+
            'FROM Payment_Line_Item__c ' +
            'WHERE isProformaInvoiceGenerated__c = false ' +
            'AND Invoice_Generated__c = false ' +
            'AND Selected_Payment_Plan__r.Is_Active__c = true ' +
            'AND Selected_Payment_Plan__r.Customer_Unit__r.Unit_Active__c = \'Yes\' ' +
            'AND Payment_Date__c <= :InvDate '+
            'AND Due_Amount_Number__c > 0 ' + //Added by Vikas 18/03
            'AND (Selected_Payment_Plan__r.Sales_Booking__r.Token_Acknowledgement__c = true OR Selected_Payment_Plan__r.Sales_Booking__r.Is_Migrated__c = true) ';
        System.debug('Query @@@'+ query);
        System.debug('Query Locator @@@'+ Database.getQueryLocator(query));
        return Database.getQueryLocator(query); 
    }
    
    public void execute(Database.BatchableContext BC, List<Payment_Line_Item__c> paymentLineItemList) {
        
        List<String> pliIds = new List<String> ();
        
        for(Payment_Line_Item__c pl : paymentLineItemList){
            pliIds.add(pl.Id);
        }
        CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(pliIds, false);
        
    }
    
    public void finish(Database.BatchableContext BC){
        
    }
    
    public void execute(SchedulableContext SC) {
        Database.executeBatch(new CreateInvoiceForPaymentTermBatch(),20); 
    }
}