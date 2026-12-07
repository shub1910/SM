public class creditMemoTriggerHandler {
     List<Credit_Memo__c> recordNewList = new List<Credit_Memo__c>();
    List<Credit_Memo__c> recordOldList = new List<Credit_Memo__c>();
    Map<Id, Credit_Memo__c> recordNewMap = new Map<Id, Credit_Memo__c>();
    Map<Id, Credit_Memo__c> recordOldMap = new Map<Id,Credit_Memo__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;
    
    public creditMemoTriggerHandler(List<Credit_Memo__c> newList, List<Credit_Memo__c> oldList, Map<Id, Credit_Memo__c> newMap, Map<Id, Credit_Memo__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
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
        InvoiceDocumentIdentifierService.populateCreditMemoIdentifiers(recordNewList);
        for(Credit_Memo__c cm:recordNewList){
            cm.Synch_Credit_Memo_to_Oracle__c=true;
        }
        CreditMemoTriggerHelper.updateCreditMemoTransactionType(recordNewList);
        CreditMemoTriggerHelper.checkValidGLDateForCM(recordNewList);
        CreditMemoTriggerHelper.updateSalesBooking(recordNewList);
        checkUpdatedCreditAmount();
        CreditMemoTriggerHelper.updateValueDate(recordNewList);
    }
    
    public void BeforeUpdateEvent() {
        CreditMemoTriggerHelper.updateCreditMemoTransactionType(recordNewList);
        CreditMemoTriggerHelper.updateSalesBooking(recordNewList);
    }
    
    public void BeforeDeleteEvent() {
    }
    
    public void AfterInsertEvent() {
        CreditMemoTriggerHelper.syncToOracle(recordNewMap,recordOldMap);
        updateUnappliedCreditMemoAmountOnCustomerUnit();
        generateQrCodes();
       //CreditMemoTriggerHelper.updateCreditMemoTransactionType(recordNewList);
       CreditMemoTriggerHelper.updateUnitRealizedCollection(recordNewList);
    }
    
    public void AfterUpdateEvent() {
       CreditMemoTriggerHelper.syncToOracle(recordNewMap,recordOldMap);
       //synchCMToOracle();
       updateUnappliedCreditMemoAmountOnCustomerUnit();
       generateQrCodes();
       CreditMemoTriggerHelper.updateUnitRealizedCollection(recordNewList);
           
    }
    
    public void AfterDeleteEvent(){
    }
    
    public void AfterUndeleteEvent(){
    }
    
    public void checkUpdatedCreditAmount(){
        set<Id> creditMemoIds = new set<Id>();
        list<Credit_Memo__c> creditMemoToUpdates = new list<Credit_Memo__c>();
        for(Credit_Memo__c crm : recordNewList){
                crm.Exchange_Rate__c = 1;
                crm.Exchange_Date__c = date.today();
        }
    }
    
    
    
    public static List<Credit_Memo__c> getCreditMemos(set<Id> cmIds){
        return [SELECT Id, Invoice__r.Oracle_Invoice__c, Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name,
                Invoice__r.Memo_Line_Name__c, Invoice__r.Customer_Unit__r.Sales_Booking__r.Project__c, Invoice__r.Customer_Unit__r.Inventory__r.Usage_Type__c,
                Credit_Amount_Number__c,Invoice__r.Currency__c,Vat__c
                FROM Credit_Memo__c WHERE Id IN : cmIds];
    }

    public void updateUnappliedCreditMemoAmountOnCustomerUnit(){
        system.debug('Inside updateUnappliedAmountonCustomerUnit');
        set<Id> customerUnitIds = new Set<id>();
        List<Customer_Unit__c> CustomerUnitsToUpdate = new List<Customer_Unit__c>();

        for(Credit_Memo__c creditMemo:recordNewList){
            if(isInsert){
                if((recordOldMap == null && creditMemo.Unapplied_Amount__c != null) || 
                (recordOldMap != null && creditMemo.Unapplied_Amount__c != null && creditMemo.Unapplied_Amount__c != recordOldMap.get(creditMemo.Id).Unapplied_Amount__c)){
                    customerUnitIds.add(creditMemo.Customer_Unit__c);
                }
            }
            if(isUpdate){
                if((recordOldMap == null && creditMemo.Unapplied_Amount__c != null) || 
                (recordOldMap != null && creditMemo.Unapplied_Amount__c != null && (creditMemo.Unapplied_Amount__c != recordOldMap.get(creditMemo.Id).Unapplied_Amount__c || creditMemo.Status__c != recordOldMap.get(creditMemo.Id).Status__c))){
                    customerUnitIds.add(creditMemo.Customer_Unit__c);
                }
            }
            
        }

        List <AggregateResult> AggregateResultList = [select Customer_Unit__c, SUM(Unapplied_Amount__c) totalUnappliedAmount 
                                                        from Credit_Memo__c where Customer_Unit__c in:customerUnitIds group by Customer_Unit__c]; 
       for(AggregateResult ar : AggregateResultList){
            System.debug(ar);
            if(ar.get('Customer_Unit__c') != null) {
                CustomerUnitsToUpdate.add(new Customer_Unit__c(Id = (Id) ar.get('Customer_Unit__c'),Unapplied_Credit_Memo_Amount__c = (decimal) ar.get('totalUnappliedAmount')));
            }
        }
        system.debug('CustomerUnitsToUpdate-->'+CustomerUnitsToUpdate);

        if(CustomerUnitsToUpdate != null && !CustomerUnitsToUpdate.isEmpty()){
            update CustomerUnitsToUpdate;
        }
    }

    public void generateQrCodes(){
        set<Id> invoiceIds = new set<Id>();
        for(Credit_Memo__c cr : recordNewList){
            // if((cr.Customer_Unit__c != null && cr.Invoice__c != null && cr.Credit_Memo_Number__c != null && cr.oracleTimeStamp__c != null && RecordOldMap == null) || (cr.Credit_Memo_Number__c != null  && cr.Invoice__c != null && cr.oracleTimeStamp__c != null && RecordOldMap != null 
            // && RecordOldMap.get(cr.Id).Credit_Memo_Number__c != RecordNewMap.get(cr.Id).Credit_Memo_Number__c)){
            //     invoiceIds.add(cr.id);
            // }
            if((cr.Customer_Unit__c != null && cr.Invoice__c != null && cr.Credit_Memo_Number__c != null && RecordOldMap == null) || (cr.Credit_Memo_Number__c != null  && cr.Invoice__c != null && RecordOldMap != null 
            && RecordOldMap.get(cr.Id).Credit_Memo_Number__c != RecordNewMap.get(cr.Id).Credit_Memo_Number__c)){
                invoiceIds.add(cr.id);
            }
        }
        if(!invoiceIds.isEmpty()){
            generateQrCode(invoiceIds);
        }
    }

    public static void generateQrCode(set<Id> invoiceIds){
        list<Credit_Memo__c> invList = new list<Credit_Memo__c>();
        // for(Credit_Memo__c inv : [SELECT Id,name,Customer_Unit__c,Customer_Unit__r.Project__c,Customer_Unit__r.Project__r.Country__c,
        // Customer_Unit__r.Account__c,Customer_Unit__r.Account__r.recordtype.Name,CreatedDate,VAT_Amount__c,
        // Customer_Unit__r.Account__r.Name,Credit_Amount_Number__c,oracleTimeStamp__c,Customer_Unit__r.Project__r.TRN__c
        //                       FROM Credit_Memo__c WHERE ID IN :invoiceIds
        //                       AND Customer_Unit__r.Project__r.Country__c = 'Saudi Arabia'])
        // {
            for(Credit_Memo__c inv : [SELECT Id,name,Customer_Unit__c,Customer_Unit__r.Project__c,Customer_Unit__r.Project__r.Country__c,
            Customer_Unit__r.Account__c,Customer_Unit__r.Account__r.recordtype.Name,CreatedDate,
            Customer_Unit__r.Account__r.Name,Credit_Amount_Number__c,Customer_Unit__r.Project__r.TRN__c
                                  FROM Credit_Memo__c WHERE ID IN :invoiceIds
                                  AND Customer_Unit__r.Project__r.Country__c = 'Saudi Arabia'])
            {
            String sellerName = inv.Customer_Unit__r.Account__r.Name;
            String vatNumber = inv.Customer_Unit__r.Project__r?.TRN__c;  
            // String timestamp = inv.oracleTimeStamp__c; 
            String timestamp = '';
            String invoiceTotal = string.valueof(inv.Credit_Amount_Number__c); 
            // String vatTotal = string.valueof(inv.VAT_Amount__c); 
            String vatTotal = ''; 
            //String qrCodePayload = InvoiceTriggerHandler.generateQRCodePayload(sellerName, vatNumber, timestamp, invoiceTotal, vatTotal);
            //String qrUrl = 'https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=' + EncodingUtil.urlEncode(qrCodePayload, 'UTF-8');
            // inv.QR_Code__c = '<img src="https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=' + EncodingUtil.urlEncode(qrCodePayload, 'UTF-8')+'" alt="QR Code"/>';
            // inv.QR_Code_Image_URL__c  = 'https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=' + EncodingUtil.urlEncode(qrCodePayload, 'UTF-8');
            invList.add(inv);
        }
        if(!invList.isEmpty()){
            update invList;
        }
    }
    
    
    public class CreateCreditMemo
    {
        public string trX_TYPE;
        public string currencyCode;
        public string customerNumber;
        public string invoiceId;
        public string milestoneDescription;
        public string organizationName;
        public string registrationNumber;
        public string registrationID;
        public string projectName;
        public string unitNumber;
        public string invoiceType;
        public string instalmentNumber;
        public string invoiceDate;
        public string memoLineName;
        public string taxCode;
        public string invoiceAmount;
        public string glDate;
    }
}