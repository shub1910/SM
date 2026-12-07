public class InvoiceTriggerHandler {
    
    List<Invoice__c> recordNewList = new List<Invoice__c>();
    List<Invoice__c> recordOldList = new List<Invoice__c>();
    Map<Id, Invoice__c> recordNewMap = new Map<Id, Invoice__c>();
    Map<Id, Invoice__c> recordOldMap = new Map<Id,Invoice__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;
    
    public InvoiceTriggerHandler(List<Invoice__c> newList, List<Invoice__c> oldList, Map<Id, Invoice__c> newMap, Map<Id, Invoice__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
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
        InvoiceDocumentIdentifierService.populateInvoiceIdentifiers(recordNewList);
        InvoiceTriggerHelper.setGLDate(recordNewList,null); //Added by Komal S      
        //convertAmountToWords();
        //chnages added by Arundhati on 9-Nov-2024 to Make Invoice status Open
        for(Invoice__c inv : recordNewList){
            //inv.Validated__c = true;
            if(inv.Payment_Term__c != null){
                inv.Is_Invoice_Related_To_Installment__c = true;
            }
            /*if(inv.Invoice_Category__c=='Actual'){
                inv.Sync_Invoice_to_Oracle__c=true; // added to sync Invoice to Oracle
            }*///Commented by Komal S
            
            // Added by Vikas
            if(inv.Invoice_Category__c=='Actual' && inv.Invoice_Due_Date__c != null && 
               inv.Invoice_Due_Date__c <= system.Today()) {
                inv.Is_due_date_reached__c = true;
            }
        }
        updateDPInvoiceToTrue();
        InvoiceTriggerHelper.checkValidGLDateForInvoice(recordNewList);
        InvoiceTriggerHelper.updateInvoiceFields(recordNewList, null);
        InvoiceTriggerHelper.transcationTypeNamePopulate(recordNewList);   // added by Vikas
    }
    
    public void BeforeUpdateEvent() {    
        InvoiceTriggerHelper.setGLDate(recordNewList,recordOldMap); //Added by Komal S    
       // convertAmountToWords();       
        for(Invoice__c inv : recordNewList){
            if(inv.Invoice_Category__c=='Actual' &&  this.recordOldMap.get(inv.id).Invoice_Category__c!='Actual'){
                inv.Sync_Invoice_to_Oracle__c=true; // added to sync Invoice to Oracle
                 if (inv.BalanceToPay__c > 0 && 
                    inv.Invoice_Due_Date__c < System.today()) {                    
                    inv.overdued__c = true;
                }
                else {
                    inv.overdued__c = false;
                }
            }
            
            if(inv.Invoice_Category__c == 'Actual' && (inv.Invoice_Category__c != this.recordOldMap.get(inv.id).Invoice_Category__c ||
              inv.Invoice_Due_Date__c != this.recordOldMap.get(inv.id).Invoice_Due_Date__c) &&
              inv.Invoice_Due_Date__c != null && inv.Invoice_Due_Date__c <= system.Today()) {
                inv.Is_due_date_reached__c = true;
            }
        }
        
        updateDPInvoiceToTrue();
        InvoiceTriggerHelper.updateInvoiceFields(recordNewList, recordOldMap);
        InvoiceTriggerHelper.transcationTypeNamePopulateUpdate(recordNewList,recordOldMap);   // added by Vikas
    }
    
    public void BeforeDeleteEvent() {
    }
    
    public void AfterInsertEvent() {
        if(!(System.isBatch() && Constants.batchName == 'CreditCardChargesBatch')) {
            InvoiceTriggerHelper.syncToOracle(recordNewMap,recordOldMap);
        }
        generateQrCodes();
        //new logic for relalized collection
        InvoiceTriggerHelper.updateUnitRealizedCollection(recordNewList);
    }
    
    public void AfterUpdateEvent() {
        if(!(System.isBatch() && Constants.batchName == 'CreditCardChargesBatch')) {
            InvoiceTriggerHelper.syncToOracle(recordNewMap,recordOldMap);
        }
        InvoiceTriggerHelper.createCreditMemoOnCancellation(recordNewMap, recordOldMap);
        //InvoiceTriggerHelper.updateInvoiceItemsFromInvoice(recordNewList,recordOldMap); //Added by Komal S
        //new logic for relalized collection
        InvoiceTriggerHelper.updateUnitRealizedCollection(recordNewList);
    }
    
    public void AfterDeleteEvent(){
    }
    
    public void AfterUndeleteEvent(){
    }
    /*
    public void convertAmountToWords(){
        set<Id> invoiceIds = new set<Id>();
        for(Invoice__c inv : recordNewList){
            if(inv.Due_Amount__c != null && (recordOldMap == null || recordOldMap.get(inv.Id).Due_Amount__c != inv.Due_Amount__c)){
                Decimal amount = inv.VAT_Amount__c != null ? inv.VAT_Amount__c +  inv.Due_Amount__c : inv.Due_Amount__c;
                inv.Total_amount_in_words__c = CommonUtility.convertAmountIntoWords(amount,inv.Currency__c);
            }
        }
    }
    */
    public void generateQrCodes(){
        system.debug('QR CODE ENTRY');
        
        list<Invoice__c> invList = new list<Invoice__c>();
        
        for(Invoice__c inv : [SELECT Id,name,Sales_Booking__c,Sales_Booking__r.Project__c,Sales_Booking__r.Project__r.Country__c,
                              Sales_Booking__r.Account__c,Sales_Booking__r.Account__r.recordtype.Name,CreatedDate,VAT_Amount__c,Sales_Booking__r.Project__r.Name,Customer_Unit__r.Name,
                              Amount_Paid__c,Sales_Booking__r.Account__r.Name,Due_Amount_Inclusive_VAT__c
                              FROM Invoice__c WHERE ID IN :recordNewMap.keySet()
                             ])
        {
            
            // String vatNumber = inv.TRN__c;  --> rr
            // String timestamp = inv.oracleTimeStamp__c; --> rr
            String sellerName = inv.Sales_Booking__r.Account__r.Name;
            String name = inv.Name;
            String Id = inv.Id;
            Date invDate = inv.CreatedDate.date();
            String projname = inv.Sales_Booking__r.Project__r.Name;
            String unitName = inv.Customer_Unit__r.Name;
            String invoiceTotal = String.valueOf(inv.Due_Amount_Inclusive_VAT__c);
            String vatTotal = String.valueOf(inv.VAT_Amount__c);
            //String vatNumber = ''; 
            // String timestamp = '';  //---> rr
            // String qrCodePayload = generateQRCodePayload(sellerName, vatNumber, timestamp, invoiceTotal, vatTotal);
            //String qrUrl = 'https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=' + EncodingUtil.urlEncode(qrCodePayload, 'UTF-8');
            String encodedId = EncodingUtil.urlEncode(inv.Id, 'UTF-8');
            String encodedSellerName = String.isNotBlank(sellerName)?EncodingUtil.urlEncode(sellerName, 'UTF-8'):'';
            String encodedName = String.isNotBlank(name)? EncodingUtil.urlEncode(name, 'UTF-8'):'';
            String encodedInvDate = EncodingUtil.urlEncode(String.valueOf(invDate), 'UTF-8');
            String encodedProjName =  String.isNotBlank(projname)?EncodingUtil.urlEncode(projname, 'UTF-8'):'';
            String encodedUnitName =  String.isNotBlank(unitName)?EncodingUtil.urlEncode(unitName, 'UTF-8'):'';
            String encodedInvoiceTotal = String.isNotBlank(invoiceTotal)?EncodingUtil.urlEncode(invoiceTotal, 'UTF-8'):'';
            String encodedVatTotal = String.isNotBlank(vatTotal)?EncodingUtil.urlEncode(vatTotal, 'UTF-8'):'';
            
            // inv.QR_Code_Image_URL__c = 'https://api.qrserver.com/v1/create-qr-code/?size=90x90&data=' + encodedSellerName + '|' + encodedName + '|' + encodedInvDate + '|' + encodedProjName + '|' + encodedUnitName + '|' + encodedInvoiceTotal + '|' + encodedVatTotal;
            String redirectUrl = Label.Redirect_Invoice_Url +id;//'https://online.samanadevelopers.com/developers?model=payment&rec_id=' + '&id=' + EncodingUtil.urlEncode(Id, 'UTF-8') + '&seller=' + EncodingUtil.urlEncode(sellerName, 'UTF-8') + '&amount=' + EncodingUtil.urlEncode(invoiceTotal, 'UTF-8');
            String encodedRedirectUrl = EncodingUtil.urlEncode(redirectUrl, 'UTF-8');
            inv.QR_Code_Image_URL__c = 'https://api.qrserver.com/v1/create-qr-code/?size=90x90&data=' + encodedRedirectUrl;
            
            invList.add(inv);
        }
        if(!invList.isEmpty()){
            try{
                update invList;
                
                
            }
            catch(exception ex) {
                system.debug('error QR CODE'); 
            }
        }
    }
    
    
    
    
    public static Map<String, Transaction_Type__c> getTransactionRecordsForInstallments(){
        return new Map<String, Transaction_Type__c>();
    }
    public static map<string,Transaction_Type__c> getTransactionRecordsForOtherCharges(){//Id projId, String memoName
        map<string,Transaction_Type__c> mapTransactionTypeToTransactions = new map<string,Transaction_Type__c>();
        for(Transaction_Type__c tr : [SELECT Id,Name,Project__c,Billing_Line__c, VAT_Code__c , Memo_Line_Name__c, 
                                      AR_Transaction_Type_Name__c,AR_CM_Transaction_Type_Name__c, 
                                      Project__r.Operating_Unit__r.Name, Project__r.Name, Usage_Type__c  
                                      FROM Transaction_Type__c where Memo_Line_Name__c != null /*Project__c =:projId and Memo_Line_Name__c=:memoName*/]){
                                          //mapTransactionTypeToTransactions.put(tr.Project__c,tr);
                                          mapTransactionTypeToTransactions.put(tr.Project__c+'_'+tr.Memo_Line_Name__c,tr);
                                      }
        if(mapTransactionTypeToTransactions != null)
            return mapTransactionTypeToTransactions;
        else
            return null;
    }
    
    public void updateDPInvoiceToTrue(){
        Set<Id> paymentTermIds = new Set<Id>();
        for(Invoice__c inv : recordNewList){
            if((inv.Payment_Term__c != null && RecordOldMap == null) || (RecordOldMap != null && inv.Payment_Term__c != null && inv.Payment_Term__c != RecordOldMap.get(inv.Id).Payment_Term__c) || (RecordOldMap != null && inv.Payment_Term__c == null && inv.Payment_Term__c != RecordOldMap.get(inv.Id).Payment_Term__c)){
                paymentTermIds.add(inv.Payment_Term__c);
            }
            else{
                if((inv.Payment_Term__c == null && RecordOldMap == null)){
                    inv.Payment_Term_List__c = '30 NET';
                }  
            }
        }
        if(paymentTermIds.size() > 0){
            Map<Id,Payment_Line_Item__c> plMap = new Map<Id,Payment_Line_Item__c>([Select Id, Name, Installment__c from Payment_Line_Item__c where Id in:paymentTermIds]);
            if(plMap != null && plMap.size() > 0){
                for(Invoice__c inv : recordNewList){
                    if(plMap.containsKey(inv.Payment_Term__c) && plMap.get(inv.Payment_Term__c).Installment__c == 'DP'){
                        if(inv.DP_Invoice__c == false){
                            inv.DP_Invoice__c = true;
                        }
                        inv.Payment_Term_List__c = 'Immediate'; 
                    }
                }
            }
        }
    }
    
    public static list<Invoice__c> getInvoices(set<Id> invoiceIds){
        return [SELECT Id,Name,Sync_Invoice_to_Oracle__c,Memo_Line_Name__c,Oracle_Invoice__c,Project_Name__c,Sync_Invoice_for_cancellation__c,Due_Amount__c,Invoice_Due_Date__c,Sales_Booking__r.Project__r.name, 
                Sales_Booking__r.Project__r.Project_Currency__c,Sales_Booking__r.Name,Sales_Booking__c,Sales_Booking__r.Project__r.Operating_Unit__r.Name,Billing_Date__c,
                Sales_Booking__r.Account__r.AccountNumber,Customer_Unit__r.Inventory__r.Usage_Type__c ,Sales_Booking__r.Project__c,Payment_Term_List__c,
                Payment_Term__c ,Payment_Term__r.Installment__c ,Payment_Term__r.Payment_Milestone_Name__c ,Customer_Unit__c, Customer_Unit__r.Inventory__r.Unit_Code__c, 
                Response_Message__c,Response_Status__c,Invoice_Description__c,Sales_Booking__r.Account__r.Oracle_Account_Number__c,Customer_Unit__r.Customer_Code__c,
                Customer_Unit__r.Sales_Booking__c,Customer_Unit__r.Sales_Booking__r.Project__c,Customer_Unit__r.Sales_Booking__r.Account__c,Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c,
                Customer_Unit__r.Sales_Booking__r.Account__r.AccountNumber,Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name, Customer_Unit__r.Sales_Booking__r.Name, Customer_Unit__r.Sales_Booking__r.Project__r.name,GL_Date__c,
                Cancellation_GL_Date__c,Oracle_Invoice_Id__c
                FROM Invoice__c WHERE Id IN : invoiceIds];
    }
    
    
}