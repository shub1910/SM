public class ReceiptTriggerHandler {
    List<Receipt__c> recordNewList = new List<Receipt__c>();
    List<Receipt__c> recordOldList = new List<Receipt__c>();
    Map<Id, Receipt__c> recordNewMap = new Map<Id, Receipt__c>();
    Map<Id, Receipt__c> recordOldMap = new Map<Id,Receipt__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;
    
    public ReceiptTriggerHandler(List<Receipt__c> newList, List<Receipt__c> oldList, Map<Id, Receipt__c> newMap, Map<Id, Receipt__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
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
        //convertAmountToWords();
        List<Id> custIdLst = new List<Id>();
        
        for(Receipt__c rec : recordNewList){
            
            if (String.isEmpty(rec.Approval_Status__c)) {
                rec.Approval_Status__c = 'New';
            }
            
            custIdLst.add(rec.Customer_Unit__c);
            if(rec.Cheque_Type__c != 'PDC'){
                //commented as per discussion with Jay 20-Jan will synch after approved and cleared
                if(rec.Unidentified__c==true){
                    //rec.Sync_Unidentified_Receipt_to_Oracle__c=true; // added to sync unidentified to Oracle 
                }
                if(rec.Unidentified__c==false){
                    //rec.Sync_Receipt_to_Oracle__c=true; // added to sync identified to Oracle
                }
            }
            
        }

        System.debug('custIdLst>>'+ custIdLst);
        Map<id,Customer_Unit__c> selectedCustomerMap = new map<id,Customer_Unit__c>([select id,name,Account__c from Customer_Unit__c where id=:custIdLst]);
        System.debug('selectedCustomerMap>>'+selectedCustomerMap);

         for(Receipt__c rec : recordNewList){
            if(rec.Customer_Unit__c!=null && selectedCustomerMap.get(rec.Customer_Unit__c).Account__c ==null){
                rec.Customer_KYC_Due__c=true;
            }
            
            if(rec.Mode_of_Payment__c == 'Bank Transfer' &&  rec.Bank_Transfer_Date__c != null)
            {
                rec.Receipt_Date__c = rec.Bank_Transfer_Date__c;
            }
        }

        ReceiptTriggerHelper.checkValidGLDateForReceipt(recordNewList);
        ReceiptTriggerHelper.updateExchangeRateAndDate(recordNewList);
        ReceiptTriggerHelper.setGLDates(recordNewList, null, true);// Added by vikas
        //ReceiptTriggerHelper.validate(recordNewList);
    }
    
    public void BeforeUpdateEvent() {
        ReceiptValidationHelper.enforceThresholdtBlock(recordNewList, recordOldMap);
        for(Receipt__c rec : recordNewList) {
            if(recordOldMap.get(rec.Id).Sync_Receipt_Reversal_to_Oracle__c == false && rec.Is_Receipt_Reversed__c == true && recordOldMap.get(rec.Id).Is_Receipt_Reversed__c == false){
                rec.Sync_Receipt_Reversal_to_Oracle__c = true;
            }

            if( rec.Cheque_Type__c != 'PDC' && ( (rec.Oracle_Receipt_Status__c == 'CLEARED' && recordOldMap.get(rec.Id).Oracle_Receipt_Status__c != 'CLEARED') || ( recordOldMap.get(rec.Id).Customer_KYC_Due__c != rec.Customer_KYC_Due__c ) ) ){ //REMITTED
                String tpVal = String.valueOf(rec.get('Third_Party__c'));
                
                if(rec.Unidentified__c==true || rec.Customer_KYC_Due__c){
                    rec.Sync_Unidentified_Receipt_to_Oracle__c = true; // added to sync unidentified to Oracle
                }
                else if(rec.Unidentified__c==false){
                    if (!(tpVal == 'Yes' || rec.Third_Party_Validation_Requested__c == true)) {
                        rec.Sync_Receipt_to_Oracle__c = true; // added to sync identified to Oracle
                    }
                }
            }
            if(recordOldMap != null && rec.Oracle_Receipt_Status__c != null  &&   recordOldMap.get(rec.Id).Oracle_Receipt_Status__c != rec.Oracle_Receipt_Status__c &&
                recordOldMap.get(rec.Id).Oracle_Receipt_Status__c != 'CLEARED' && rec.Oracle_Receipt_Status__c == 'CLEARED' &&  rec.Receipt_Date__c == null) {
                    rec.Receipt_Date__c = system.today();
            }
            
            // when AML is finally completed
            if(recordOldMap != null && rec.AML_Case_Status__c == 'Completed' && recordOldMap.get(rec.Id).AML_Case_Status__c != 'Completed') {
                if(rec.Unidentified__c == false && rec.Customer_KYC_Due__c == false) {
                    rec.Sync_Receipt_to_Oracle__c = true;
                }
            }             
        }
        ReceiptTriggerHelper.setGLDates(recordNewList, recordOldMap, false);// Added by vikas
        //ReceiptTriggerHelper.validate(recordNewList);
    }
    
    public void BeforeDeleteEvent() {
    }
    
    public void AfterInsertEvent() {
        //===================
        Map<Id, Receipt__c> recordOldBtMap = new Map<Id,Receipt__c>();
        List<Id> qualifiedReceiptIds = new List<Id>();
        //List<String> UnitIdList = new List<String>();
        for(Receipt__c rec : recordNewList){

            if(rec.Oracle_Receipt_Status__c.equalsIgnoreCase('CLEARED')) {
                recordOldBtMap.put(rec.id,rec);
            }

            /*if(rec.Customer_Unit__c != null ){
                UnitIdList.add(rec.Customer_Unit__c);
            }*/
            
            if (Constants.RECEIPT_ORACLE_STATUS.contains(rec.Oracle_Receipt_Status__c) && Constants.RECEIPT_APPROVAL_STATUS.contains(rec.Approval_Status__c) && rec.Customer_Unit__c != null) {
                 qualifiedReceiptIds.add(rec.Id);
            }
        }
        ReceiptTriggerHelper.submitForApproval(recordNewMap,null);
        if(!recordOldBtMap.isEmpty()) {
            if(!(System.isBatch() && Constants.batchName == 'CreditCardChargesBatch')) {
        ReceiptTriggerHelper.syncToOracle(recordOldBtMap,null);
        }
        }
        //ReceiptTriggerHelper.syncToOracle(recordNewMap,null);
        ReceiptTriggerHelper.createPDC(recordNewMap,null);
        //generateQrCodes();
        //new logic for relalized collection
        ReceiptTriggerHelper.updateUnitRealizedCollection(recordNewList);
        //=====================
        if (!qualifiedReceiptIds.isEmpty()) {
            Database.executeBatch(new ReceiptEmailBatch(qualifiedReceiptIds), 10); 
            } 
         ReceiptTriggerHelper.UpdateReceiptMethodName(recordNewList);
         ReceiptTriggerHelper.serviceChargePercentInvCreation(recordNewList,null);


    }
    
    public void AfterUpdateEvent() {
        List<Receipt__c> cancelledReceipts = new List<Receipt__c>();
        List<Receipt__c> reversalTypeChangedReceipts = new List<Receipt__c>();
        ReceiptTriggerHelper.handleBounceCheck(recordNewList, recordOldMap);
        if(!(System.isBatch() && Constants.batchName == 'CreditCardChargesBatch')) {
        ReceiptTriggerHelper.syncToOracle(recordNewMap,recordOldMap);
        }
        ReceiptTriggerHelper.SendPaymentConfirmation(recordNewMap, recordOldMap);  //K1
        ReceiptTriggerHelper.handleAMLCaseCreation(recordNewList, recordOldMap);
        List<Id> qualifiedReceiptIds = new List<Id>();

        //List<String> UnitIdList = new List<String>();
        for(Receipt__c rec : recordNewList){
            /*if(rec.Customer_Unit__c != null ){
                UnitIdList.add(rec.Customer_Unit__c);
            }*/
            //Auto Send Receipt
            Receipt__c old = recordOldMap.get(rec.Id);
            if (old != null && rec.Reversal_Type__c != old.Reversal_Type__c &&
                (rec.Reversal_Type__c == 'Partial - Receipt' ||
                 rec.Reversal_Type__c == 'Full - Receipt & Merchant Settlement')) {
                reversalTypeChangedReceipts.add(rec);
            }
            if (old != null &&
               (old.Oracle_Receipt_Status__c != rec.Oracle_Receipt_Status__c || old.Approval_Status__c != rec.Approval_Status__c || 
                old.Customer_Unit__c != rec.Customer_Unit__c || old.Is_Receipt_Not_Realized__c != rec.Is_Receipt_Not_Realized__c)
                && rec.Customer_Unit__c != null
                && rec.Is_Receipt_Not_Realized__c == false
                && Constants.RECEIPT_ORACLE_STATUS.contains(rec.Oracle_Receipt_Status__c) && Constants.RECEIPT_APPROVAL_STATUS.contains(rec.Approval_Status__c)) {
                   qualifiedReceiptIds.add(rec.Id);
            }
            if(recordOldMap != null && rec.Is_Receipt_Reversed__c==true && recordOldMap.get(rec.Id).Is_Receipt_Reversed__c==false){
                cancelledReceipts.add(rec);
            }
        }

        //new logic for relalized collection
        ReceiptTriggerHelper.updateUnitRealizedCollection(recordNewList);
         //Added for not triggering email if Only UAE based Bank Transfer Cheque is true | Adarsh | 31-10-2025
        if (!qualifiedReceiptIds.isEmpty()) {
            List<Id> qualifiedReceiptIdsFinal = new List<Id>();
            for(Receipt__c rec : [SELECT Id FROM Receipt__c WHERE Id IN :qualifiedReceiptIds AND Sales_Booking__r.Only_UAE_based_Bank_Transfer_Cheque__c = false])  {
                qualifiedReceiptIdsFinal.add(rec.id);
            }
            if(!qualifiedReceiptIdsFinal.isEmpty()){
                Database.executeBatch(new ReceiptEmailBatch(qualifiedReceiptIdsFinal), 10);
            }
        }
        if(cancelledReceipts.size() > 0) {
            UnapplyTransactions.unapplyTransactions(UnapplyTransactions.getPositiveTransactionsForReceipts(cancelledReceipts));
        }
        if (!reversalTypeChangedReceipts.isEmpty()) {
            ReceiptTriggerHelper.handleReversalTypeActions(reversalTypeChangedReceipts);
        }
        ReceiptTriggerHelper.UpdateReceiptMethodName(recordNewList);
        ReceiptTriggerHelper.serviceChargePercentInvCreation(recordNewList,recordOldMap);      
    }
    
    public void AfterDeleteEvent(){
    }
    
    public void AfterUndeleteEvent(){
    }
    
  /* Added by Sujata for QR Code on receipt 
    public void generateQrCodes(){
        
        list<Receipt__c> rcpList = new list<Receipt__c>();
        for(Receipt__c rcp : [SELECT Id,name,Sales_Booking__c,Sales_Booking__r.Project__c,Sales_Booking__r.Project__r.Country__c,
                              
                              Sales_Booking__r.Account__c,Sales_Booking__r.Account__r.recordtype.Name,CreatedDate,Sales_Booking__r.Project__r.Name,Customer_Unit__r.Name,
                              
                              Sales_Booking__r.Account__r.Name,Receipt_Date__c,Project_Name__c,Receipt_Amount_Number__c,Mode_of_Payment__c,Customer_Name__c
                              
                              FROM Receipt__c WHERE ID IN :recordNewMap.keySet()
                              
                             ])
            
        {
            
            
            //Commented by Komal S
            //String name = rcp.Name;
            //Date rcpDate = rcp.Receipt_Date__c;
            //String customerName = rcp.Customer_Name__c;
            //String projname = rcp.Project_Name__c;
            //String unitName = rcp.Customer_Unit__r.Name;
            //Decimal rcpAmount = rcp.Receipt_Amount_Number__c;
            //String paymentType = rcp.Mode_of_Payment__c;
            //Commented by Komal S End
            String id = rcp.Id;
            
            
             //Commented by Komal S
            //String encodedName = String.isNotBlank(name)? EncodingUtil.urlEncode(name, 'UTF-8'):'';
            //String encodedrcpDate = String.isNotBlank(rcpDate == null ? '' : rcpDate.format()) ? '' : EncodingUtil.urlEncode(rcpDate.format(), 'UTF-8');
            //String encodedcustomerName = String.isNotBlank(customerName)?EncodingUtil.urlEncode(customerName, 'UTF-8'):'';
            //String encodedProjName =  String.isNotBlank(projname)?EncodingUtil.urlEncode(projname, 'UTF-8'):'';
            //String encodedUnitName =  String.isNotBlank(unitName)?EncodingUtil.urlEncode(unitName, 'UTF-8'):'';
            //String encodedRcpAmount =  String.isNotBlank(String.valueOf(rcpAmount)) ?EncodingUtil.urlEncode(String.valueOf(rcpAmount), 'UTF-8'):'';//EncodingUtil.urlEncode(String.valueOf(rcpAmount), 'UTF-8');
            //String encodedPaymentType =  String.isNotBlank(paymentType)?EncodingUtil.urlEncode(paymentType, 'UTF-8'):'';
             //Commented by Komal S End
            
            // rcp.QR_Code_Image_URL__c = 'https://api.qrserver.com/v1/create-qr-code/?size=90x90&data=' + encodedName + '|' + encodedrcpDate + '|' + encodedcustomerName + '|' + encodedProjName + '|' + encodedUnitName + '|' + encodedRcpAmount + '|' + encodedPaymentType;
            //String redirectUrl = 'https://samanadevelopers--partial.sandbox.my.salesforce-sites.com/receipt';// + rcp.Id + '&customerName=' + EncodingUtil.urlEncode(rcp.Customer_Name__c, 'UTF-8') + '&amount=' + EncodingUtil.urlEncode(String.valueOf(rcp.Receipt_Amount_Number__c), 'UTF-8');
            String redirectUrl = Label.Redirect_Receipt_Url +id;
            String encodedRedirectUrl = EncodingUtil.urlEncode(redirectUrl, 'UTF-8');
            rcp.QR_Code_Image_URL__c = 'https://api.qrserver.com/v1/create-qr-code/?size=90x90&data=' + encodedRedirectUrl;
            system.debug( rcp.QR_Code_Image_URL__c);
            rcpList.add(rcp);
            
        }
        
        if(!rcpList.isEmpty()) {
            update rcpList;
        }
    }
    */
    
    public static string convertDateToString(Date todayDate){
        Integer month = Integer.ValueOF(todayDate.month());
        Integer day = Integer.ValueOF(todayDate.day());
        String monthString = (month <= 9) ? '0'+String.ValueOf(month) : String.ValueOf(month);
        String dayString = (day <= 9) ? '0'+String.ValueOf(day) : String.ValueOf(day);
        return todayDate.year()+'-'+monthString+'-'+dayString;
    }
}
