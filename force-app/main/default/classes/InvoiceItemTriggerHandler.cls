public class InvoiceItemTriggerHandler {
    List<Invoice_Item__c> recordNewList = new List<Invoice_Item__c>();
    List<Invoice_Item__c> recordOldList = new List<Invoice_Item__c>();
    Map<Id, Invoice_Item__c> recordNewMap = new Map<Id, Invoice_Item__c>();
    Map<Id, Invoice_Item__c> recordOldMap = new Map<Id,Invoice_Item__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;
    
    public InvoiceItemTriggerHandler(List<Invoice_Item__c> newList, List<Invoice_Item__c> oldList, Map<Id, Invoice_Item__c> newMap, Map<Id, Invoice_Item__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
        this.recordNewList = newList;
        this.recordOldList = oldList;
        this.recordNewMap = newMap;
        this.recordOldMap = oldMap;
        this.isInsert = isInsert;
        this.isUpdate = isUpdate;
        this.isDelete = isDelete;
        this.isUndelete = isUndelete;
    }
    
    public void BeforeInsertEvent() {
        updateDescription();
    }
    
    public void BeforeUpdateEvent() {
        updateDescription();
    }
    
    public void BeforeDeleteEvent() {
    }
    
    public void AfterInsertEvent() {
        InvoiceItemTriggerHelper.updateInvoiceTransactionType(recordNewMap);
        //InvoiceItemTriggerHelper.invokeInviceSync(recordNewList); // Commented by Akshay - Moved to controller methods to ensure Due_Amount__c rollup is populated before syncToOracle runs
        
        // Process fee payments for newly created invoice items with payments
        if (!recursionController) {
            recursionController = true;
            InvoiceItemTriggerHelper.processFeePayments(recordNewList, null);
            recursionController = false;
        }
    }
    
    public void AfterUpdateEvent() {
        InvoiceItemTriggerHelper.updateInvoiceTransactionType(recordNewMap);
        
        // Process fee payments when Paid_Amount__c is updated
        if (!recursionController) {
            recursionController = true;
            InvoiceItemTriggerHelper.processFeePayments(recordNewList, recordOldMap);
            recursionController = false;
        }
    }
    
    public void AfterDeleteEvent(){
    }
    
    public void AfterUndeleteEvent(){
    }

    public void updateDescription(){
        set<Id> InvoiceIds = new set<id>();
        Map<Id,String> InvoiceMap = new Map<Id,String>();
        Map<String,String> unitTypeMap = new Map<String,String>();
        Map<Id,String> InvoiceArMap = new Map<Id,String>();
        List<English_to_Arabic_Unit_type__mdt> unitTypeArabicList = [Select Id,Label,Arabic_Unit_Type__c from English_to_Arabic_Unit_type__mdt];
        for(English_to_Arabic_Unit_type__mdt unitTypeArabic:unitTypeArabicList){
            unitTypeMap.put(unitTypeArabic.Label,unitTypeArabic.Arabic_Unit_Type__c);
        }
        for(Invoice_Item__c item:recordNewList){
            if(item.Description__c == null){
                InvoiceIds.add(item.Invoice__c);
            }
        }
        
        for(Invoice__c invoice:[Select Id,Payment_Term__c,Payment_Term__r.Installment__c, Payment_Term__r.Percent__c,Memo_Line_Name__c,Sales_Booking__r.Project__r.Country__c,
                                    Customer_Unit__r.Inventory__r.Usage_Type__c,Customer_Unit__r.Inventory__r.Unit_Type__c,Customer_Unit__r.Inventory__r.Project__r.Property_Status__c,
                                    Payment_Term__r.Payment_Milestone_Name__c, Payment_Term__r.Milestone_Arabic_Name__c,Customer_Unit__r.Name,Customer_Unit__r.Project__r.Name,Customer_Unit__r.Project__r.Project_Name_Arabic__c
                                    from Invoice__c where Id IN:InvoiceIds AND (Invoice_Category__c = 'Advance' OR Invoice_Category__c = 'Actual')]){
            String description ='';
            String desArabic = '';
            system.debug('invoice--> '+invoice);
            system.debug('payment term -->'+invoice.Payment_Term__c);
            if(invoice.Payment_Term__c != null){
                if(invoice.Sales_Booking__r != null && invoice.Sales_Booking__r.Project__r != null && invoice.Sales_Booking__r.Project__r.Country__c == 'Oman' && invoice.Customer_Unit__r.Inventory__r != null){
                    system.debug('Inside Oman-->');

                    description = invoice.Customer_Unit__r.Inventory__r.Usage_Type__c + ' ' + 
                                            invoice.Customer_Unit__r.Inventory__r.Unit_Type__c + ' - ' + 
                                            invoice.Customer_Unit__r.Inventory__r.Project__r.Property_Status__c + ' - ' +
                                            invoice.Payment_Term__r.Installment__c;
                    system.debug('Oman description --> '+description);
                }else if(invoice.Sales_Booking__r != null && invoice.Sales_Booking__r.Project__r != null && invoice.Sales_Booking__r.Project__r.Country__c == 'Saudi Arabia'){
                    description = invoice.Payment_Term__r.Payment_Milestone_Name__c + ' - ' + 'Installment' + ' ' + invoice.Customer_Unit__r.Inventory__r.Unit_Type__c + ' ' + 'Sales' + ' - ' + invoice.Customer_Unit__r.Project__r.Name + ' - ' + invoice.Customer_Unit__r.Name;
                    desArabic = 'تقسيط' + ' - ' + invoice.Payment_Term__r.Milestone_Arabic_Name__c + ' ' + 'مبيعات' + ' ' +  unitTypeMap.get(invoice.Customer_Unit__r.Inventory__r.Unit_Type__c) + ' - ' + invoice.Customer_Unit__r.Project__r.Project_Name_Arabic__c + ' - ' + invoice.Customer_Unit__r.Name;
                    InvoiceArMap.put(invoice.id,desArabic);
                }
                else {
                    description = invoice.Payment_Term__r.Installment__c + ' - '+ invoice.Payment_Term__r.Percent__c+'%';
                }
            } 
            else {
                description =  invoice.Memo_Line_Name__c;
            }
            InvoiceMap.put(invoice.id,description);
        }

        for(Invoice_Item__c item:recordNewList){
            if(item.Description__c == null && InvoiceMap.containsKey(item.Invoice__c)){
                item.Description__c = (item.Item_Type__c != 'Installment') ? item.Item_Type__c : InvoiceMap.get(item.Invoice__c);
            }  
            if(item.Description_Arabic__c == null && InvoiceArMap.containsKey(item.Invoice__c)){
                item.Description_Arabic__c =  InvoiceArMap.get(item.Invoice__c);
            }
        }    
    }
}