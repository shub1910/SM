public class TransactionTriggerHandler {
    
    List<Transaction__c> recordNewList = new List<Transaction__c>();
    List<Transaction__c> recordOldList = new List<Transaction__c>();
    Map<Id, Transaction__c> recordNewMap = new Map<Id, Transaction__c>();
    Map<Id, Transaction__c> recordOldMap = new Map<Id,Transaction__c>();
    Boolean isInsert, isUpdate, isDelete, isUndelete = false;
    public static boolean recursionController = false;
    
    public TransactionTriggerHandler(List<Transaction__c> newList, List<Transaction__c> oldList, Map<Id, Transaction__c> newMap, Map<Id, Transaction__c> oldMap, boolean isInsert, boolean isUpdate, Boolean isDelete, Boolean isUndelete) {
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
        updateBalanceToPay();
        for(Transaction__c txn :this.recordNewList){
            txn.Sync_Transaction_to_Oracle__c = true;
            txn.GL_Date__c = System.today();
            txn.Trnasaction_Date__c = System.today();
        }
        //TransactionTriggerHelper.checkValidGLDateForTransaction(recordNewList);
    }
    
    public void BeforeUpdateEvent() {
        
    }
    
    public void BeforeDeleteEvent() {
    }
    
    public void AfterInsertEvent() {
        if(!(System.isBatch() && Constants.batchName == 'CreditCardChargesBatch')) {
            TransactionTriggerHelper.syncToOracle(recordNewMap,recordOldMap);
        }
        //updateSyncToOracleTrue();
       // syncUnApplyReceiptAppToOracle();
        //updateAppliedAmountToInvoices();
    }
    
    public void AfterUpdateEvent() {
        if(!(System.isBatch() && Constants.batchName == 'CreditCardChargesBatch')) {
            TransactionTriggerHelper.syncToOracle(recordNewMap,recordOldMap);
        }
       // syncToOracle();
      //  syncUnApplyReceiptAppToOracle();
    }
    
    public void AfterDeleteEvent(){
    }
    
    public void AfterUndeleteEvent(){
    }
    
    public void syncToOracleIds(){
        
    }

    public void updateAppliedAmountToInvoices(){
        Set<Id> invoiceItemIds = new Set<Id>();
        for(Transaction__c transactionRecord:recordNewList){
            if(transactionRecord.Invoice_Item__c !=null && transactionRecord.Credit_Memo__c !=null){
                invoiceItemIds.add(transactionRecord.Invoice_Item__c);
            }
        }
        if(!invoiceItemIds.isEmpty()) {
            updateAppliedAmountToInvoice(invoiceItemIds);
        }
   }
    
     public void updateSyncToOracleTrue(){
        list<Transaction__c> updateTransactions = new list<Transaction__c>();
         //set<Id> updateTransactionsForApplyCmInvoices = new set<Id>();
        for(Transaction__c tr : [SELECT Id,Sync_Transaction_to_Oracle__c,Amount_Number__c,Credit_Memo__c FROM Transaction__c WHERE Id IN :  recordNewList]){
            if(Recursion_Controller.transactionUpdateFromLwc == false && tr.Amount_Number__c > 0){
                tr.Sync_Transaction_to_Oracle__c = true;
                updateTransactions.add(tr);
            }/*else if(Recursion_Controller.transactionUpdateFromLwc == false && tr.Amount_Number__c > 0 && tr.Credit_Memo__c != null){
                tr.Sync_Transaction_to_Oracle__c = true;
                //updateTransactionsForApplyCmInvoices.add(tr.Id);
            }*/              
        }
         /*if(!updateTransactionsForApplyCmInvoices.isEmpty()){
             applyCmInvoiceCallout(updateTransactionsForApplyCmInvoices);
         }*/
        if(!updateTransactions.isEmpty()) update updateTransactions;
    }
    
    public class applyCmInvoice{
        //public string cm_number;
        public string cm_id;
        public string trX_id;
        public string ouName;
        public decimal amount_applied;
        //public string TRX_Number;
    }
    
    @future(callout=true)
    public static void applyCmInvoiceCallout(set<Id> trs){
        list<Credit_Memo__c> updatedCreditMemos = new list<Credit_Memo__c>();
        list<Transaction__c> updateTransactions = new list<Transaction__c>();
        list<Exception__c> excList = new list<Exception__c>();
        Map<String, Transaction__c> transMap = new Map<String, Transaction__c>();
        Id cId;
        list<applyCmInvoice> cms = new list<applyCmInvoice>();

        try{
            for(Transaction__c tr : [SELECT Id,Invoice_Item__r.Invoice__r.Oracle_Invoice__c,Amount_Number__c,Invoice_Item__r.Invoice__r.Oracle_Invoice_Id__c,Credit_Memo__c,Credit_Memo__r.invoice__r.Oracle_Invoice_Id__c,Credit_Memo__r.Oracle_Credit_Memo_Id__c,Credit_Memo__r.Credit_Memo_ID__c,Credit_Memo__r.Transaction_Type1__c,Credit_Memo__r.Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name,
                                 Credit_Memo__r.Applied_Amount_Number__c,Credit_Memo__r.Id FROM Transaction__c WHERE ID IN : trs])
            {
                cId = tr.Credit_Memo__r.Id;
                transMap.put(tr.Credit_Memo__r.Oracle_Credit_Memo_Id__c, tr);
                applyCmInvoice cm = new applyCmInvoice();
                cm.cm_id = tr.Credit_Memo__r.Credit_Memo_ID__c;
                cm.ouName = tr.Credit_Memo__r.Customer_Unit__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name;
                cm.amount_applied = tr.Amount_Number__c;
                cm.trX_id = tr.Invoice_Item__r.Invoice__r.Oracle_Invoice_Id__c;
                cms.add(cm);
            }
            system.debug('wrList > '+JSON.serialize(cms));
            if(!cms.isEmpty()){
                httpResponse response = OracleCallouts.CreateCreditMemoApplyInvoiceApi(cms);
                system.debug('response '+response.getBody());
                if(response.getStatusCode()==200){
                    list<object> pResponse = (list<object>)JSON.deserializeUntyped(response.getBody());
                    for(Transaction__c tr : getTransactions(trs)){
                                tr.Response_Status__c = 'Success';
                                tr.Response_Message__c = 'Credit Memo application Success';
                                updateTransactions.add(tr);                            
                    }
                    Exception__c exc = Logger.createSObjectLog('EXCEPTION',json.serialize(cms),response.getBody(),'StatusCode: 200', updateTransactions[0].Id,'TransactionTriggerHandler','applyCmInvoiceCallout',true);
                }
                else{
                    for(Transaction__c tr : getTransactions(trs)){
                                tr.Response_Status__c = 'Failure';
                                tr.Response_Message__c = 'Credit Memo application Failed';
                                tr.Sync_Transaction_to_Oracle__c = false;
                                updateTransactions.add(tr);   
                    }
                    Exception__c exc = Logger.createSObjectLog('EXCEPTION',json.serialize(cms),response.getBody(),'Error', updateTransactions[0].Id,'TransactionTriggerHandler','applyCmInvoiceCallout',true);
                }
            }
            if(!updateTransactions.isEmpty()){
                update updateTransactions;
            }

        }catch(exception ex){
            List<Id> recList = new List<Id>(trs);
                Transaction__c rec = new Transaction__c(Id =recList[0], Unapply_Transaction_Response_Status__c = 'Failure', unApply_Transaction_Response_Message__c = ex.getMessage());
                update rec;
                if(recList.size() == 1){
                    String excNo = Logger.createLog('EXCEPTION',null,ex,null,null,null,recList[0]);
                }
        }
        
    }
    
    public void syncToOracle(){
        set<Id> transactionIds = new set<Id>();
        set<Id> CMtransactionIds = new set<Id>();
        for(Transaction__c acc : recordNewList){
            if((acc.Sync_Transaction_to_Oracle__c == true && recordOldMap == null && acc.Amount_Number__c > 0 && acc.Credit_Memo__c == null)
              || (recordOldMap != null && recordOldMap.get(acc.Id).Sync_Transaction_to_Oracle__c != acc.Sync_Transaction_to_Oracle__c &&  acc.Sync_Transaction_to_Oracle__c == true && acc.Amount_Number__c > 0 && acc.Credit_Memo__c == null)){
                transactionIds.add(acc.Id);
            }
            if((acc.Sync_Transaction_to_Oracle__c == true && recordOldMap == null && acc.Amount_Number__c > 0 && acc.Credit_Memo__c != null)
              || (recordOldMap != null && recordOldMap.get(acc.Id).Sync_Transaction_to_Oracle__c != acc.Sync_Transaction_to_Oracle__c &&  acc.Sync_Transaction_to_Oracle__c == true && acc.Amount_Number__c > 0 && acc.Credit_Memo__c != null)){
                CMtransactionIds.add(acc.Id);
            }
        }
        if(!transactionIds.isEmpty()) {
            CreateReceiptApplications(transactionIds);
        }
        if(!CMtransactionIds.isEmpty())
        {
            applyCmInvoiceCallout(CMtransactionIds);
        }
        if(!CMtransactionIds.isEmpty())
        {
            CreateReceiptApplicationsforCreditMemo(CMtransactionIds);
        }
    }
    
    // public void syncUnApplyReceiptAppToOracle(){
    //     set<Id> transactionIds = new set<Id>();
    //     for(Transaction__c acc : recordNewList){
    //         if((acc.Synch_UnApply_Transaction_to_Oracle__c == true && recordOldMap == null)
    //           || (recordOldMap != null && recordOldMap.get(acc.Id).Synch_UnApply_Transaction_to_Oracle__c != acc.Synch_UnApply_Transaction_to_Oracle__c &&  acc.Synch_UnApply_Transaction_to_Oracle__c == true)){
    //             transactionIds.add(acc.Id);
    //         }
    //     }
    //     if(!transactionIds.isEmpty())
    //     {
    //         UnApplyReceiptApplications(transactionIds);
    //     }
    // }
    
    @future(callout=true)
    public static void CreateReceiptApplications(set<Id> transactionIds){
        list<OracleCalloutsWrapper.ReceiptApplication> wrappers = createReceiptApplicationWrapper(transactionIds);
        if(wrappers.size() > 0){
            HTTPResponse response = OracleCallouts.CreateReceiptApplication(wrappers);
            handleReceiptApplicationResponse(response,transactionIds,wrappers);
        }
        syncReceiptApplication(transactionIds);
    }
    @future(callout=true)
    public static void CreateReceiptApplicationsforCreditMemo(set<Id> CMtransactionIds){
        
        syncCreditMemoApplication(CMtransactionIds);
    }
    public static List<OracleCalloutsWrapper.ReceiptApplication> createReceiptApplicationWrapper(set<Id> transactionIds){
        list<OracleCalloutsWrapper.ReceiptApplication> wrappers = new list<OracleCalloutsWrapper.ReceiptApplication>();
        for(Transaction__c tr : getTransactions(transactionIds)){
            try
            {
                OracleCalloutsWrapper.ReceiptApplication wrapper = new OracleCalloutsWrapper.ReceiptApplication();
                if(tr.Receipt__c != null){
                    wrapper.oracleReceiptId =  tr.Receipt__c != null && tr.Receipt__r.Oracle_Number__c != null?  integer.valueOf(tr.Receipt__r.Oracle_Number__c) : 0;
                }else if(tr.Advance__c != null){
                    wrapper.oracleReceiptId =  tr.Advance__c != null && tr.Advance__r.Oracle_Number__c != null?  integer.valueOf(tr.Advance__r.Oracle_Number__c) : 0;
                }else if(tr.Credit_Memo__c != null){
                    wrapper.oracleReceiptId =  tr.Credit_Memo__c != null && tr.Credit_Memo__r.Credit_Memo_Number__c != null?  integer.valueOf(tr.Credit_Memo__r.Credit_Memo_Number__c) : 0;
                }
                
                wrapper.amountApplied = tr.Amount_Number__c != null ? tr.Amount_Number__c : 0;
                //wrapper.oracleTrxNumber = tr.Invoice_Item__c != null && tr.Invoice_Item__r.Invoice__r.Oracle_Invoice__c != null ? integer.valueOf(tr.Invoice_Item__r.Invoice__r.Oracle_Invoice__c) : 0;
                wrapper.oracleTrxId = tr.Invoice_Item__c != null && tr.Invoice_Item__r.Invoice__r.Oracle_Invoice_Id__c != null ? integer.valueOf(tr.Invoice_Item__r.Invoice__r.Oracle_Invoice_Id__c) : 0;
                wrapper.registrationId = tr.Invoice_Item__c != null && tr.Invoice_Item__r.Invoice__r.Customer_Unit__r.Customer_Code__c != null ? tr.Invoice_Item__r.Invoice__r.Customer_Unit__r.Customer_Code__c : '';
                wrapper.currencyValue = tr.Invoice_Item__r.Invoice__r.Sales_Booking__r.Project__r.Project_Currency__c != null ? string.valueOf(tr.Invoice_Item__r.Invoice__r.Sales_Booking__r.Project__r.Project_Currency__c) : '';
                wrapper.ouName = tr.Invoice_Item__c != null ? tr.Invoice_Item__r.Invoice__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name : '';
                if(tr.GL_Date__c != null){
                    Datetime glDateTime = DateTime.newInstance(tr.GL_Date__c.year(), tr.GL_Date__c.month(), tr.GL_Date__c.day());
                    String glformattedDate = glDateTime.format('dd')+'-'+glDateTime.format('MMMM').left(3).toUpperCase()+'-'+glDateTime.format('yyyy');
                    wrapper.glDate = tr.GL_Date__c != null ? glformattedDate : '';   
                }
                if(tr.Trnasaction_Date__c != null){
                    Datetime appDateTime = DateTime.newInstance(tr.Trnasaction_Date__c.year(), tr.Trnasaction_Date__c.month(), tr.Trnasaction_Date__c.day());
                    String appformattedDate = appDateTime.format('dd')+'-'+appDateTime.format('MMMM').left(3).toUpperCase()+'-'+appDateTime.format('yyyy');
                    wrapper.applydate = tr.Trnasaction_Date__c != null ? appformattedDate  : '';
                }
                wrappers.add(wrapper);
                system.debug('wrappers '+json.serialize(wrappers));
            }
            catch(exception e){
                tr.Response_Status__c = 'Failure';
                tr.Response_Message__c  = 'Error Creating Receipt Application - '+e.getMessage();
                system.debug('Error'+e.getmessage());
                system.debug('Error'+e.getLineNumber());
                update tr;
                String excNo = Logger.createLog('EXCEPTION',null,e,null,null,null,tr.Id);
            }
        }
        return wrappers;
    }
    
    public static void handleReceiptApplicationResponse(HTTPResponse response, Set<Id> transactionIds, List<OracleCalloutsWrapper.ReceiptApplication> wrappers){
        list<Transaction__c> updateTransactions = new list<Transaction__c>();
        try{
                //response = OracleCallouts.CreateReceiptApplication(wrappers);
                if(response.getStatusCode() == 200){
                    list<object> parsedResponse = (list<object>)JSON.deserializeUntyped(response.getBody());
                    system.debug('parsedResponse '+parsedResponse);
                    for(Transaction__c tr : getTransactions(transactionIds)){
                        tr.Response_Status__c = 'Success';
                        tr.Response_Message__c = 'Receipt applied successfully';
                        if(tr.Sync_Transaction_to_Oracle__c == false){
                            tr.Sync_Transaction_to_Oracle__c = true;
                        }
                        updateTransactions.add(tr);
                    }
                    Exception__c exc = Logger.createSObjectLog('EXCEPTION',json.serialize(wrappers),response.getBody(),'StatusCode: 200', updateTransactions[0].Id,'TransactionTriggerHandler','syncToOracle',true);
                }
                else{
                    for(Transaction__c tr : getTransactions(transactionIds)){
                        tr.Response_Status__c = 'Failure';
                        tr.Response_Message__c = 'Error while synching transactions';
                        tr.Sync_Transaction_to_Oracle__c = false;
                        updateTransactions.add(tr);
                    }
                    if(updateTransactions.size() == 1){
                        
                        String message = 'Error while Syching Transactions.';
                        Exception__c exc = Logger.createSObjectLog('ERROR',json.serialize(wrappers),response.getBody(),message, updateTransactions[0].Id,'TransactionTriggerHandler','CreateReceiptApplications',true);
                    }
                }
                if(!updateTransactions.isEmpty())
                    update updateTransactions;
            }
            catch(exception e){
                List<Id> recList = new List<Id>(transactionIds);
                Transaction__c rec = new Transaction__c(Id =recList[0]);
                rec.Response_Status__c = 'Failure';
                rec.Response_Message__c  = e.getMessage();
                update rec;
                if(recList.size() == 1){
                    String excNo = Logger.createLog('EXCEPTION',null,e,null,null,null,recList[0]);
                }
            }
    }
    
    @future(callout=true)
    public static void UnApplyReceiptApplications(set<Id> transactionIds){
        try{
            list<OracleCalloutsWrapper.UnapplyReceipt> wrappers = new list<OracleCalloutsWrapper.UnapplyReceipt>();
            list<Transaction__c> updateTransactions = new list<Transaction__c>();
            HTTPResponse response;
            for(Transaction__c tr : getTransactions(transactionIds)){
                OracleCalloutsWrapper.UnapplyReceipt wrapper = new OracleCalloutsWrapper.UnapplyReceipt();
                if(tr.Receipt__c != null){
                    wrapper.oracleReceiptId =  tr.Receipt__c != null && tr.Receipt__r.Oracle_Number__c != null?  integer.valueOf(tr.Receipt__r.Oracle_Number__c) : 0;
                }else if(tr.Advance__c != null){
                    wrapper.oracleReceiptId =  tr.Advance__c != null && tr.Advance__r.Oracle_Number__c != null?  integer.valueOf(tr.Advance__r.Oracle_Number__c) : 0;
                }else if(tr.Credit_Memo__c != null){
                    wrapper.oracleReceiptId =  tr.Credit_Memo__c != null && tr.Credit_Memo__r.Credit_Memo_Number__c != null?  integer.valueOf(tr.Credit_Memo__r.Credit_Memo_Number__c) : 0;
                }
                wrapper.oracleTrxNumber = tr.Invoice_Item__c != null && tr.Invoice_Item__r.Invoice__r.Oracle_Invoice__c != null ? integer.valueOf(tr.Invoice_Item__r.Invoice__r.Oracle_Invoice__c) : 0;
                wrapper.ouName = tr.Invoice_Item__c != null && tr.Invoice_Item__r.Invoice__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name != null ? tr.Invoice_Item__r.Invoice__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name : '';
                if(tr.Trnasaction_Date__c != null){
                    Datetime appDateTime = DateTime.newInstance(tr.Trnasaction_Date__c.year(), tr.Trnasaction_Date__c.month(), tr.Trnasaction_Date__c.day());
                    String appformattedDate = appDateTime.format('dd')+'-'+appDateTime.format('MMMM').left(3).toUpperCase()+'-'+appDateTime.format('yyyy');
                    wrapper.reversalGlDate = appformattedDate;
                }else{
                    Datetime todayDateTime = DateTime.newInstance(System.Today().year(), System.Today().month(), System.Today().day());
                    String formattedDate = todayDateTime.format('dd')+'-'+todayDateTime.format('MMMM').left(3).toUpperCase()+'-'+todayDateTime.format('yyyy');
                    wrapper.reversalGlDate = formattedDate;
                }
                wrappers.add(wrapper);
            }
            if(wrappers.size() > 0){
                response = OracleCallouts.UnapplyReceiptApplication(wrappers);
                if(response.getStatusCode() == 200){
                    list<object> parsedResponse = (list<object>)JSON.deserializeUntyped(response.getBody());
                    system.debug('parsedResponse '+parsedResponse);
                    for(Transaction__c tr : getTransactions(transactionIds)){
                        tr.Unapply_Transaction_Response_Status__c = 'Success';
                        tr.unApply_Transaction_Response_Message__c = 'Receipt unapplied successfully';
                        updateTransactions.add(tr);
                    }
                    Exception__c exc = Logger.createSObjectLog('ERROR',json.serialize(wrappers),response.getBody(),'StatusCode: 200', updateTransactions[0].Id,'TransactionTriggerHandler','UnApplyReceiptApplications',true);
                }else{
                    for(Transaction__c tr : getTransactions(transactionIds)){
                        tr.Unapply_Transaction_Response_Status__c = 'Failure';
                        tr.unApply_Transaction_Response_Message__c = 'Error while Receipt unapplying transactions';
                        tr.Synch_UnApply_Transaction_to_Oracle__c = false;
                        updateTransactions.add(tr);
                    }
                    if(updateTransactions.size() == 1){
                        String message = 'Error while unapply Transactions.';
                        Exception__c exc = Logger.createSObjectLog('ERROR',json.serialize(wrappers),response.getBody(),message, updateTransactions[0].Id,'TransactionTriggerHandler','UnApplyReceiptApplications',true);
                    }
                }
            }
            if(!updateTransactions.isEmpty()){
                update updateTransactions;
            } 
        }catch(exception ex){
            List<Id> recList = new List<Id>(transactionIds);
                Transaction__c rec = new Transaction__c(Id =recList[0], Unapply_Transaction_Response_Status__c = 'Failure', unApply_Transaction_Response_Message__c = ex.getMessage());
                update rec;
                if(recList.size() == 1){
                    String excNo = Logger.createLog('EXCEPTION',null,ex,null,null,null,recList[0]);
                }
        }
        
    }
    
    /*@future(callout=true)
    public static void CreateReceiptApplicationsCommented(set<Id> transactionIds){
        list<OracleCalloutsWrapper.ReceiptApplication> wrappers = new list<OracleCalloutsWrapper.ReceiptApplication>();
        list<Transaction__c> updateTransactions = new list<Transaction__c>();
        HTTPResponse response;
        for(Transaction__c tr : getTransactions(transactionIds)){
            try
            {
                OracleCalloutsWrapper.ReceiptApplication wrapper = new OracleCalloutsWrapper.ReceiptApplication();
                if(tr.Receipt__c != null){
                    wrapper.oracleReceiptId =  tr.Receipt__c != null && tr.Receipt__r.Oracle_Number__c != null?  integer.valueOf(tr.Receipt__r.Oracle_Number__c) : 0;
                }else{
                    wrapper.oracleReceiptId =  tr.Advance__c != null && tr.Advance__r.Oracle_Number__c != null?  integer.valueOf(tr.Advance__r.Oracle_Number__c) : 0;
                }
                
                wrapper.amountApplied = tr.Amount_Number__c != null ? tr.Amount_Number__c : 0;
                wrapper.oracleTrxNumber = tr.Invoice_Item__c != null && tr.Invoice_Item__r.Invoice__r.Oracle_Invoice__c != null ? integer.valueOf(tr.Invoice_Item__r.Invoice__r.Oracle_Invoice__c) : 0;
                wrapper.registrationId = tr.Invoice_Item__c != null && tr.Invoice_Item__r.Invoice__r.Customer_Unit__r.Customer_Code__c != null ? tr.Invoice_Item__r.Invoice__r.Customer_Unit__r.Customer_Code__c : '';
                wrapper.currencyValue = tr.Currency__c != null ? string.valueOf(tr.Currency__c) : '';
                wrapper.ouName = tr.Invoice_Item__c != null ? tr.Invoice_Item__r.Invoice__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name : '';
                if(tr.GL_Date__c != null){
                    Datetime glDateTime = DateTime.newInstance(tr.GL_Date__c.year(), tr.GL_Date__c.month(), tr.GL_Date__c.day());
                    String glformattedDate = glDateTime.format('dd')+'-'+glDateTime.format('MMMM').left(3).toUpperCase()+'-'+glDateTime.format('yyyy');
                    wrapper.glDate = tr.GL_Date__c != null ? glformattedDate : '';   
                }
                if(tr.Trnasaction_Date__c != null){
                    Datetime appDateTime = DateTime.newInstance(tr.Trnasaction_Date__c.year(), tr.Trnasaction_Date__c.month(), tr.Trnasaction_Date__c.day());
                    String appformattedDate = appDateTime.format('dd')+'-'+appDateTime.format('MMMM').left(3).toUpperCase()+'-'+appDateTime.format('yyyy');
                    wrapper.applydate = tr.Trnasaction_Date__c != null ? appformattedDate  : '';
                }
                wrappers.add(wrapper);
                system.debug('wrappers '+json.serialize(wrappers));
            }
            catch(exception e){
                tr.Response_Status__c = 'Failure';
                tr.Response_Message__c  = 'Error Creating Receipt Application - '+e.getMessage();
                system.debug('Error'+e.getmessage());
                system.debug('Error'+e.getLineNumber());
                update tr;
                String excNo = Logger.createLog('EXCEPTION',null,e,null,null,null,tr.Id);
            }
        }
        
        if(!wrappers.isEmpty()){
            try{
                response = OracleCallouts.CreateReceiptApplication(wrappers);
                if(response.getStatusCode() == 200){
                    list<object> parsedResponse = (list<object>)JSON.deserializeUntyped(response.getBody());
                    system.debug('parsedResponse '+parsedResponse);
                    for(Transaction__c tr : getTransactions(transactionIds)){
                        tr.Response_Status__c = 'Success';
                        tr.Response_Message__c = 'Receipt applied successfully';
                        updateTransactions.add(tr);
                    }
                    Exception__c exc = Logger.createSObjectLog('Success',json.serialize(wrappers),response.getBody(),'StatusCode: 200', updateTransactions[0].Id,'TransactionTriggerHandler','syncToOracle',true);
                }
                else{
                    for(Transaction__c tr : getTransactions(transactionIds)){
                        tr.Response_Status__c = 'Failure';
                        tr.Response_Message__c = 'Error while synching transactions';
                        tr.Sync_Transaction_to_Oracle__c = false;
                        updateTransactions.add(tr);
                    }
                    if(updateTransactions.size() == 1){
                        
                        String message = 'Error while Syching Transactions.';
                        Exception__c exc = Logger.createSObjectLog('ERROR',json.serialize(wrappers),response.getBody(),message, updateTransactions[0].Id,'TransactionTriggerHandler','CreateReceiptApplications',true);
                    }
                }
            }
            catch(exception e){
                List<Id> recList = new List<Id>(transactionIds);
                Transaction__c rec = new Transaction__c(Id =recList[0]);
                rec.Response_Status__c = 'Failure';
                rec.Response_Message__c  = e.getMessage();
                update rec;
                if(recList.size() == 1){
                    String excNo = Logger.createLog('EXCEPTION',null,e,null,null,null,recList[0]);
                }
            }
        }
        if(!updateTransactions.isEmpty())
            update updateTransactions;
    }*/
    
    public static list<Transaction__c> getTransactions(set<Id> transactionIds){
        return [SELECT Id,Amount_Number__c ,Currency__c ,Invoice_Item__c,Invoice_Item__r.Invoice__r.Oracle_Invoice__c, 
                Invoice_Item__r.Invoice__r.Sales_Booking__r.Project__r.Operating_Unit__r.Name,
                Invoice_Item__r.Invoice__r.Sales_Booking__r.Project__r.Project_Currency__c,
                Receipt__c,Receipt__r.Name,Receipt__r.Oracle_Number__c, Invoice_Item__r.Invoice__r.Customer_Unit__r.Customer_Code__c,
                Name ,Trxn_Status__c ,Sync_Transaction_to_Oracle__c, GL_Date__c, Trnasaction_Date__c, Advance__c, Invoie__c,
                Response_Status__c, Response_Message__c,Advance__r.Oracle_Number__c, Synch_UnApply_Transaction_to_Oracle__c,Invoice_Item__r.Invoice__r.Oracle_Invoice_Id__c,
                unApply_Transaction_Response_Message__c,Unapply_Transaction_Response_Status__c,  Credit_Memo__c, Credit_Memo__r.Credit_Memo_Number__c 
                FROM Transaction__c 
                WHERE Id IN : transactionIds];
    }

    public void updateBalanceToPay(){
        
        set<Id> invoiceItemIds = new set<Id>();
        Map<Id,Decimal> invoiceMap = new Map<Id,Decimal>();
        Map<Id,Decimal> invoiceTransactionsMap = new Map<Id,Decimal>();

        for(Transaction__c transactionRecord:recordNewList){
            if(transactionRecord.Invoice_Item__c != null){
                invoiceItemIds.add(transactionRecord.Invoice_Item__c);
            }
        }
        for(Invoice_Item__c item:[Select Id,Invoice__c,Invoice__r.Due_Amount_Inclusive_VAT__c,(Select Id,Amount_Number__c from Transactions__r) from Invoice_Item__c where Id IN:invoiceItemIds]){
             invoiceMap.put(item.id,item.Invoice__r.Due_Amount_Inclusive_VAT__c);

             List<Transaction__c> transactions = item.Transactions__r;
             Decimal sumamount = 0;
             for(Transaction__c transac: transactions){
                if(transac.Amount_Number__c != null){
                    sumamount = sumamount + transac.Amount_Number__c; 
                }
             }
             invoiceTransactionsMap.put(item.id,sumamount);    
        }
        for(Transaction__c transactionRecord:recordNewList){
            if(invoiceMap.containsKey(transactionRecord.Invoice_Item__c) && invoiceTransactionsMap.containsKey(transactionRecord.Invoice_Item__c)) {
                Decimal transactionAmount = transactionRecord.Amount_Number__c != null ? transactionRecord.Amount_Number__c : 0;
                //transactionRecord.Balance_to_Pay_Amount__c = invoiceMap.get(transactionRecord.Invoice_Item__c) - (transactionRecord.Amount_Number__c + invoiceTransactionsMap.get(transactionRecord.Invoice_Item__c));
                transactionRecord.Balance_to_Pay_Amount__c = invoiceMap.get(transactionRecord.Invoice_Item__c) - (transactionAmount + invoiceTransactionsMap.get(transactionRecord.Invoice_Item__c));
            }
        }
    }
    public static void updateAppliedAmountToInvoice(Set<Id> invoiceItemIds){
        
        Map<Id, Decimal> invoiceIdToAppliedCreditAmountMap = new Map<Id, Decimal>();
        
        for(AggregateResult agger :[SELECT Invoice_Item__r.Invoice__c invoiceId,Sum(Amount_Number__c) amt FROM Transaction__c WHERE Invoice_Item__c IN :invoiceItemIds AND Credit_Memo__c!=null GROUP BY Invoice_Item__r.Invoice__c]){
            invoiceIdToAppliedCreditAmountMap.put((Id)agger.get('invoiceId'),(Decimal) agger.get('amt'));
        }
        
        List<Invoice__c> invoicesToUpdate = new List<Invoice__c>();
        for (Id invoiceId : invoiceIdToAppliedCreditAmountMap.keySet()) {
            Invoice__c invoice = new Invoice__c(
                Id = invoiceId,
                Applied_Credit_Memo_Amount__c = invoiceIdToAppliedCreditAmountMap.get(invoiceId)
            );
            invoicesToUpdate.add(invoice);
        }
        
        if (!invoicesToUpdate.isEmpty()) {
            update invoicesToUpdate;
        }
    }
    public static void syncCreditMemoApplication(set<Id> CMtransactionIds){
        list<Transaction__c> updateTransactions = new list<Transaction__c>();
        List<Exception__c> exceptionLogList = new List<Exception__c>();
        
        for(Transaction__c tr : getTransactions(CMtransactionIds)){
            try
            {
                OracleCalloutsWrapper.CreditMemoApplicationWrapper wrapper = new OracleCalloutsWrapper.CreditMemoApplicationWrapper();
                if(tr.Credit_Memo__c != null){
                    wrapper.CreditMemoTrxNumber =  tr.Credit_Memo__c != null ?  tr.Credit_Memo__r.Name : '';
                    wrapper.InvoiceTrxNumber = tr.Credit_Memo__r.Invoice__c != null ? tr.Credit_Memo__r.Invoice__r.Name : '';
                    wrapper.BusinessUnit = tr.Credit_Memo__r.Invoice__r.Customer_Unit__r.Project__r.Operating_Unit__r.Business_Unit_Name_Oracle__c;
                }
                
                if(tr.Trnasaction_Date__c != null){
                    wrapper.ApplyDate = ReceiptTriggerHandler.convertDateToString(tr.Trnasaction_Date__c);
                    wrapper.AccountingDate = wrapper.ApplyDate;
                }
                
                HTTPResponse response = OracleCallouts.CreateCreditMemoApplication(wrapper);
                Map<String, object> parsedResponse = (Map<String,object>)JSON.deserializeUntyped(response.getBody());
                if(response.getStatusCode() == 200 && parsedResponse.containskey('Status') && String.valueOF(parsedResponse.get('Status')) == 'Credit Memo Applied Successfully' ){
                    Transaction__c tr1 = new Transaction__c();
                    tr1.id = tr.id;
                    tr1.Response_Status__c = 'Success';
                    tr1.Response_Message__c = String.valueOF(parsedResponse.get('Status'));
                    tr1.Sync_Transaction_to_Oracle__c = true;
                    exceptionLogList.add(Logger.createLogWithoutInsert('',null,null,Json.serialize(wrapper),response.getBody(),null,tr.Id));
                    updateTransactions.add(tr1);
                }else{
                    Transaction__c tr1 = new Transaction__c();
                    tr1.id = tr.id;
                    tr1.Response_Status__c = 'Failure';
                    tr1.Response_Message__c  = response.getBody(); 
                    exceptionLogList.add(Logger.createLogWithoutInsert('',null,null,Json.serialize(wrapper),response.getBody(),null,tr.Id));
                    updateTransactions.add(tr1);
                }
            }
            catch(exception e){
                Transaction__c tr1 = new Transaction__c();
                tr1.id = tr.id;
                tr1.Response_Status__c = 'Failure';
                tr1.Response_Message__c  = 'Error Creating Application for Credit Memo- '+e.getMessage();
                updateTransactions.add(tr1);
                exceptionLogList.add(Logger.createLogWithoutInsert('EXCEPTION',null,e,null,null,null,tr.Id));
            }
        }
        
        if(updateTransactions.size()> 0){
            update updateTransactions;
        }
        if(exceptionLogList.size() > 0)
            insert exceptionLogList;
        
    }
    public static void syncReceiptApplication(set<Id> transactionIds){
        list<Transaction__c> updateTransactions = new list<Transaction__c>();
        List<Exception__c> exceptionLogList = new List<Exception__c>();
        
        for(Transaction__c tr : getTransactions(transactionIds)){
            try
            {
                OracleCalloutsWrapper.AR_ReceiptApplication wrapper = new OracleCalloutsWrapper.AR_ReceiptApplication();
                if(tr.Receipt__c != null){
                    wrapper.ReceiptNumber =  tr.Receipt__c != null ?  tr.Receipt__r.Name : '';
                }
                
                wrapper.AmountApplied = tr.Amount_Number__c != null ? tr.Amount_Number__c : 0;
                if(tr.Invoice_Item__c != null){
                    wrapper.TransactionNumber = tr.Invoice_Item__c != null && tr.Invoice_Item__r.Invoice__r != null ? tr.Invoice_Item__r.Invoice__r.Name : '';
                }
                else{
                    wrapper.TransactionNumber = tr.Debit_Memo__c != null ? tr.Debit_Memo__r.Name   : '';
                }
                
                wrapper.ApplicationDate = ReceiptTriggerHandler.convertDateToString(System.today());
                HTTPResponse response = OracleCallouts.CreateReceiptApplication(wrapper);
                Map<String, object> parsedResponse = (Map<String,object>)JSON.deserializeUntyped(response.getBody());
                if(response.getStatusCode() == 200 && parsedResponse.containskey('Status') && String.valueOF(parsedResponse.get('Status')) == 'Successfully Applied Receipt Amount' ){
                    Transaction__c tr1 = new Transaction__c();
                    tr1.id = tr.id;
                    tr1.Response_Status__c = 'Success';
                    tr1.Response_Message__c = String.valueOF(parsedResponse.get('Status'));
                    tr1.Sync_Transaction_to_Oracle__c = true;
                    exceptionLogList.add(Logger.createLogWithoutInsert('',null,null,Json.serialize(wrapper),response.getBody(),null,tr.Id));
                    updateTransactions.add(tr1);
                }else{
                    Transaction__c tr1 = new Transaction__c();
                    tr1.id = tr.id;
                    tr1.Response_Status__c = 'Failure';
                    tr1.Response_Message__c  = response.getBody(); 
                    exceptionLogList.add(Logger.createLogWithoutInsert('',null,null,Json.serialize(wrapper),response.getBody(),null,tr.Id));
                    updateTransactions.add(tr1);
                }
            }
            catch(exception e){
                Transaction__c tr1 = new Transaction__c();
                tr1.id = tr.id;
                tr1.Response_Status__c = 'Failure';
                tr1.Response_Message__c  = 'Error Creating Receipt Application - '+e.getMessage();
                updateTransactions.add(tr1);
                exceptionLogList.add(Logger.createLogWithoutInsert('EXCEPTION',null,e,null,null,null,tr.Id));
            }
        }
        
        if(updateTransactions.size()> 0){
            update updateTransactions;
        }
        if(exceptionLogList.size() > 0)
            insert exceptionLogList;
        
    }
    
}