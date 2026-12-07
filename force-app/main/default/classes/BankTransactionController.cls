public with sharing class BankTransactionController {
    
    public class CustomException extends Exception {}
    public class bankTransactionsWrapper {
        public List<bankTransactionWrapper> bankTransactions { get; set; }
    }
    public class bankTransactionWrapper {
        public String addendatxt;
        public String amount;
        public String bankaccount;
        public String bankName;
        public String bankaccountnumber;
        public String banktransactiondate;
        public String brsuploadedby;
        public String creationdate;
        public String currencyvalue;
        public String customerbankname;
        public String customername;
        public String customerreference;
        public String flowindicator;
        public String fundtransfercode;
        public String linenumber;
        public String oraclinumber;
        public String paymentreference;
        public String reconstatus;
        public String reconciliationdate;
        public String statementheaderid;
        public String statementlineid;
        public String statementnumber;
        public String transactiontype;
        public String valuedate;
        public String reconciliationReference;
        public String TRXTYPE;
        public String CURRENCYCODE;
        public String EXCHANGERATE;

        
        
    
    }
    // public static Bank_Transaction__c mapFieldsForUpdate(bankTransactionWrapper wrapper, Bank_Transaction__c bt, String operation){
        public static Bank_Transaction__c mapFieldsForUpdate(bankTransactionWrapper wrapper){
            
            Bank_Transaction__c bankTransaction = new Bank_Transaction__c();
            if (wrapper.addendatxt != '' && wrapper.addendatxt != null) {
                bankTransaction.ADDENDA_TXT__c = wrapper.addendatxt;
            }
            if (wrapper.amount != '' && wrapper.amount != null) {
                bankTransaction.Amount__c = Decimal.valueOf(wrapper.amount);
            }
            if (wrapper.bankaccount != '' && wrapper.bankaccount != null) {
                bankTransaction.Bank_Account__c = wrapper.bankaccount;
            }
            if (wrapper.bankName != '' && wrapper.bankName != null) {
                bankTransaction.Bank_Name__c = wrapper.bankName;
            }
            if (wrapper.bankaccountnumber != '' && wrapper.bankaccountnumber != null) {
                bankTransaction.Bank_Account_Number__c = wrapper.bankaccountnumber;
            }
            if (wrapper.banktransactiondate != '' && wrapper.banktransactiondate != null) {
                String modifiedDate =  wrapper.banktransactiondate.contains('/') ? wrapper.banktransactiondate.replace('/', '-') : wrapper.banktransactiondate;
                if (modifiedDate.contains('-') && modifiedDate.indexOf('-') == 2) {
                    List<String> endDateValues = modifiedDate.split('-');
                    String formattedEndDate = endDateValues[2] + '-' + endDateValues[1] + '-' + endDateValues[0];
                    bankTransaction.Bank_Transaction_Date__c = Date.valueOf(formattedEndDate);
                } else if (modifiedDate.contains('-')){
                    bankTransaction.Bank_Transaction_Date__c = Date.valueOf(modifiedDate);
                }
            }
            if (wrapper.brsuploadedby != '' && wrapper.brsuploadedby != null) {
                bankTransaction.BRS_Uploaded_By__c = wrapper.brsuploadedby;
            }
            if (wrapper.creationdate != '' && wrapper.creationdate != null) {
                String modifiedDate =  wrapper.creationdate.contains('/') ? wrapper.creationdate.replace('/', '-') : wrapper.creationdate;
                bankTransaction.Creation_Date__c = Date.valueOf(modifiedDate);
            }
            if (wrapper.currencyvalue != '' && wrapper.currencyvalue != null) {
                bankTransaction.Currency__c = wrapper.currencyvalue;
            }
            if (wrapper.customerbankname != '' && wrapper.customerbankname != null) {
                bankTransaction.Customer_Bank_Name__c = wrapper.customerbankname;
            }
            if (wrapper.customername != '' && wrapper.customername != null) {
                bankTransaction.Customer_Name__c = wrapper.customername;
            }
            if (wrapper.customerreference != '' && wrapper.customerreference != null) {
                bankTransaction.Customer_Reference__c = wrapper.customerreference;
                bankTransaction.Payment_Reference__c = wrapper.customerreference;
            }
            if (wrapper.reconciliationReference != '' && wrapper.reconciliationReference != null) {
                bankTransaction.Payment_Reference__c = wrapper.reconciliationReference;
            }
            if (wrapper.flowindicator != '' && wrapper.flowindicator != null) {
                bankTransaction.Flow_Indicator__c = wrapper.flowindicator;
            }
            if (wrapper.statementlineid != '' && wrapper.statementlineid != null) {
                bankTransaction.Statement_Line_Id__c = wrapper.statementlineid;
                bankTransaction.Fund_Transfer_Code__c = wrapper.statementlineid;
            }
            if (wrapper.fundtransfercode != '' && wrapper.fundtransfercode != null) {
                bankTransaction.Fund_Transfer_Code__c = wrapper.fundtransfercode;
            }
            if (wrapper.linenumber != '' && wrapper.linenumber != null) {
                bankTransaction.Line_Number__c = wrapper.linenumber;
            }
            if (wrapper.oraclinumber != '' && wrapper.oraclinumber != null) {
                bankTransaction.Oracle_Line_Number__c = wrapper.oraclinumber;
            }
            if (wrapper.reconstatus != '' && wrapper.reconstatus != null) {
                bankTransaction.Recon_Status__c = wrapper.reconstatus;
            }
            if (wrapper.reconciliationdate != '' && wrapper.reconciliationdate != null) {
                String modifiedDate =  wrapper.reconciliationdate.contains('/') ? wrapper.reconciliationdate.replace('/', '-') : wrapper.reconciliationdate;
                bankTransaction.Reconciliation_Date__c = Date.valueOf(modifiedDate);
            }
            if (wrapper.statementheaderid != '' && wrapper.statementheaderid != null) {
                bankTransaction.Statement_Header_Id__c = wrapper.statementheaderid;
            }
            if (wrapper.statementnumber != '' && wrapper.statementnumber != null) {
                bankTransaction.Statement_Number__c = wrapper.statementnumber;
            }
            if (wrapper.transactiontype != '' && wrapper.transactiontype != null) {
                bankTransaction.Transaction_Type__c = wrapper.transactiontype;
            }
            if (wrapper.valuedate != '' && wrapper.valuedate != null) {
                String modifiedDate =  wrapper.valuedate.contains('/') ? wrapper.valuedate.replace('/', '-') : wrapper.valuedate;
                bankTransaction.Value_Date__c = Date.valueOf(modifiedDate);
            }
            
            if (wrapper.TRXTYPE != '' && wrapper.TRXTYPE != null) {
                bankTransaction.TRX_TYPE__c = wrapper.TRXTYPE;
            }
            if (wrapper.CURRENCYCODE != '' && wrapper.CURRENCYCODE != null) {
                bankTransaction.CURRENCY_CODE__c = wrapper.CURRENCYCODE;
            }
            if (wrapper.EXCHANGERATE != '' && wrapper.EXCHANGERATE != null) {
                bankTransaction.EXCHANGE_RATE__c = Decimal.valueOf(wrapper.EXCHANGERATE);
            }
            
            return bankTransaction;
        }
        public class bankTransactionUpsertResponse{
            @AuraEnabled   public Boolean isSuccess {get; set;}
            @AuraEnabled   public Integer noOfSuccessRecords {get; set;}
            @AuraEnabled   public Integer noOfFailedRecords {get; set;}
            @AuraEnabled   public Integer noOfSuccessfulRecords {get; set;}
            @AuraEnabled   public String apexError {get; set;}
            @AuraEnabled   public Map<String,String> ReceiptMethodErrorMap {get; set;}
            @AuraEnabled   public List<FailedRecordsWrapper> failedRecords {get; set;}
        }
        public class FailedRecordsWrapper{
            @AuraEnabled   public String PaymentReference {get; set;}
            @AuraEnabled   public String unitCode {get; set;}
            @AuraEnabled   public String STATEMENT_LINE_ID {get; set;}
            @AuraEnabled   public String amount {get; set;}
            @AuraEnabled   public String bankName {get; set;}
            @AuraEnabled   public String bankAccNumber {get; set;}
            @AuraEnabled   public List<String> errorFields {get; set;}
            @AuraEnabled   public String errorMessage {get; set;}
        }
        @AuraEnabled
        public static bankTransactionUpsertResponse  upsertbankTransaction(String jsonData ,String recordIds, String operation){
            system.debug('jsonData...'+jsonData);
            List<String> errorMessages = new List<String>();
            Map<String,String> ReceiptMethodErrorMap = new Map<String,String>();
            Set<String> trxValues = new Set<String>{'CHK','EFT'};
            try{
                bankTransactionsWrapper wrapper = (bankTransactionsWrapper) JSON.deserialize(jsonData, bankTransactionsWrapper.class);
                List<Bank_Transaction__c> bankTransactionList= new List<Bank_Transaction__c>();
                Set<String> bankAccountNumbers = new Set<String>();
                 List<String> BankNoLst = new List<String>();
                for(Receipt_Method__c rm: [SELECT Id,Name, BankAccountNumber__c,Mode_Of_Payment__c,TRX_TYPE__c,Business_Unit__c  FROM Receipt_Method__c ]){
                    BankNoLst.add(rm.BankAccountNumber__c);
                }
               

                integer errCount = 0;
                Boolean skipFlg ;
                for (Integer i = 0; i < wrapper.bankTransactions.size(); i++){
                    skipFlg = false;
                    bankTransactionWrapper iw = wrapper.bankTransactions[i];
                    // Bank_Transaction__c bt = mapFieldsForUpdate(iw, bt, operation);
                    Bank_Transaction__c bt = mapFieldsForUpdate(iw);
                    if (bt.Bank_Account_Number__c != null) bankAccountNumbers.add(bt.Bank_Account_Number__c);
                    
                    List<String> rowErrors = new List<String>();
                    
                    if(bt.Amount__c == null){
                        rowErrors.add('Row ' + (i+1) + ': Amount is required.');
                    }
                    if(bt.Bank_Account_Number__c == null){
                        rowErrors.add('Row ' + (i+1) + ': Bank Account Number is required.');
                    }
                    if(!BankNoLst.contains(bt.Bank_Account_Number__c)){
                       // rowErrors.add('Row ' + (i+1) + ': Bank Account Number Do not exist.');
                         ReceiptMethodErrorMap.put(bt.Bank_Account_Number__c ,'Provided bank account number do not exist.');
                         errCount += 1;
                         skipFlg = true;
                    }
                    if(bt.Bank_Name__c == null){
                        rowErrors.add('Row ' + (i+1) + ': Bank Name is required.');
                    }
                    if(bt.TRX_TYPE__c == null){
                        rowErrors.add('Row ' + (i+1) + ': TRX Type is required.');
                    }
                    if(String.isNotBlank(bt.TRX_TYPE__c) && !trxValues.contains(bt.TRX_TYPE__c)){
                        rowErrors.add('Row ' + (i+1) + ': TRX Type should be CHK Or EFT.');
                    }
                    if(bt.CURRENCY_CODE__c == null){
                        rowErrors.add('Row ' + (i+1) + ': CURRENCY_CODE is required.');
                    }
                    if(bt.EXCHANGE_RATE__c == null){
                        rowErrors.add('Row ' + (i+1) + ': EXCHANGE_RATE is required.');
                    }
                    
                    //  if(bt.Bank_Account__c == null){
                        //      rowErrors.add('Row ' + (i+1) + ': Bank Account cannot be null');
                    //  }
                    
                    if(bt.Fund_Transfer_Code__c == null){
                        rowErrors.add('Row ' + (i+1) + ': FT Code cannot be null');
                    }
                    
                    if(!rowErrors.isEmpty()){
                        errorMessages.addAll(rowErrors);
                    }else if(!skipFlg){
                        bankTransactionList.add(bt);
                    }
                }
                
                system.debug('errCount>>'+errCount);

                if (!errorMessages.isEmpty()) {
                    throw new CustomException(String.join(errorMessages, '\n'));
                }
                
                //Query Receipt_Method__c Records Based on Bank Account Numbers
                Map<String, Receipt_Method__c> receiptMethodMap = new Map<String, Receipt_Method__c>();
                Map<String, String> trntypeMethodMap = new Map<String, String>();
                if (!bankAccountNumbers.isEmpty()){
                    for (Receipt_Method__c rm : [SELECT Id,Name, BankAccountNumber__c,Mode_Of_Payment__c,TRX_TYPE__c,Business_Unit__c  FROM Receipt_Method__c WHERE BankAccountNumber__c IN :bankAccountNumbers AND Mode_Of_Payment__c !=null]) {
                        receiptMethodMap.put(rm.BankAccountNumber__c+rm.TRX_TYPE__c , rm);
                        trntypeMethodMap.put(rm.TRX_TYPE__c,rm.Mode_Of_Payment__c);
                    }
                }
                system.debug(bankTransactionList);
                Database.UpsertResult[] result= Database.Upsert(bankTransactionList,false);
                system.debug('result....'+result);
                system.debug(wrapper);
                bankTransactionUpsertResponse response =new bankTransactionUpsertResponse();
                response.isSuccess=false;
                response.noOfFailedRecords=errCount;
                response.noOfSuccessfulRecords = 0;
                system.debug('response.noOfFailedRecords>>'+response.noOfFailedRecords);

                List<FailedRecordsWrapper> errorsList= new List<FailedRecordsWrapper>();
                List<Bank_Transaction__c> createdRecords = new List<Bank_Transaction__c>();
                for(Integer i=0;i<result.size();i++){
                    if (result[i].isSuccess()) {
                        Bank_Transaction__c transactionRec = bankTransactionList[i];
                        if (result[i].getId() != null) {
                            transactionRec.Id = result[i].getId();
                        }
                        createdRecords.add(transactionRec);
                    }
                    if (result[i].getErrors().size() != 0) {
                        system.debug(result[i].getErrors());
                        system.debug('IN ERROR PART');
                        // response.isSuccess = false;
                        response.isSuccess=(response.isSuccess==true)?true:false;
                        FailedRecordsWrapper frw = new FailedRecordsWrapper();
                        //frw.id= result[i].getId();
                        //frw.errorMessage='';
                        system.debug('ERROR HERE:: ' + bankTransactionList[i]);
                        // Assuming getFields() returns a List<String>
                        frw.errorFields = result[i].getErrors()[0].getFields(); // Assuming there's only one error
                        frw.PaymentReference = bankTransactionList[i].Payment_Reference__c;
                        frw.errorMessage = result[i].getErrors()[0].getMessage(); // Assuming there's only one error
                        frw.STATEMENT_LINE_ID = bankTransactionList[i].Fund_Transfer_Code__c;
                        response.noOfFailedRecords += 1;
                        errorsList.add(frw);
                    }else{
                        response.noOfSuccessfulRecords += 1;
                        response.isSuccess = true;
                        //successfulRecordsIds.add(result[i].getId());
                    }
                }
                
                System.debug('response.noOfFailedRecords>>' + response.noOfFailedRecords);
                List<Receipt__c> receiptsToInsert = new List<Receipt__c>();
                for(Bank_Transaction__c transactionRec : createdRecords){
                    System.debug('Bank Transaction inserted successfully: ' + transactionRec);
                    Receipt__c newReceipt = new Receipt__c();
                    newReceipt.Bank_Transaction__c = transactionRec.Id;
                    newReceipt.Approval_Status__c = 'Auto Approved';
                    newReceipt.Bank_Account_Name__c = transactionRec.Bank_Account__c;
                    newReceipt.Bank_Name__c = transactionRec.Customer_Bank_Name__c;
                    newReceipt.Payment_Reference__c = transactionRec.Payment_Reference__c;
                    newReceipt.Mode_of_Payment__c = trntypeMethodMap.get(transactionRec.TRX_TYPE__c);// 'Bank Transfer';
                    if(newReceipt.Mode_of_Payment__c =='Bank Transfer'){
                        newReceipt.Transaction_Number__c = transactionRec.Fund_Transfer_Code__c;
                        newReceipt.Bank_Trxn__c = transactionRec.Fund_Transfer_Code__c;
                        newReceipt.Bank_Transfer_Date__c = transactionRec.Value_Date__c;
                    }else if(newReceipt.Mode_of_Payment__c =='Check' ||newReceipt.Mode_of_Payment__c =='Cheque'){
                        newReceipt.Mode_of_Payment__c ='Cheque';
                        newReceipt.Transaction_Number__c = transactionRec.Fund_Transfer_Code__c;
                        newReceipt.Cheque__c = transactionRec.Fund_Transfer_Code__c;
                        newReceipt.Cheque_Type__c='CDC';
                        newReceipt.Cheque_Date__c = transactionRec.Value_Date__c;
                    }else{
                        newReceipt.Transaction_Number__c = transactionRec.Fund_Transfer_Code__c;
                        newReceipt.Bank_Trxn__c = transactionRec.Fund_Transfer_Code__c;
                        newReceipt.Bank_Transfer_Date__c = transactionRec.Value_Date__c;
                    }
                    newReceipt.Unidentified__c = true;
                    newReceipt.Receipt_Amount_Number__c = transactionRec.Amount__c;
                    newReceipt.Customer_Bank_Name__c = transactionRec.Customer_Bank_Name__c;

                    if( newReceipt.Bank_Transfer_Date__c !=null)
                        newReceipt.GL_Date_Unidentified__c = newReceipt.Bank_Transfer_Date__c;
                    else
                        newReceipt.GL_Date_Unidentified__c = system.today();

                    newReceipt.Payment_ReferenceId__c = transactionRec.Payment_Reference__c!=null?transactionRec.Payment_Reference__c:transactionRec.Customer_Reference__c;
                    newReceipt.BTs_Receipt__c = true;
                    newReceipt.Sync_Unidentified_Receipt_to_Oracle__c=true;
                    
                    newReceipt.Receipt_Category__c='Installment';
                    newReceipt.Currency__c = transactionRec.CURRENCY_CODE__c;
                    newReceipt.Exchange_Rate__c = transactionRec.EXCHANGE_RATE__c;
                   
                    if( newReceipt.Bank_Transfer_Date__c !=null)
                        newReceipt.Exchange_Rate_Date__c = newReceipt.Bank_Transfer_Date__c;
                    else
                        newReceipt.Exchange_Rate_Date__c = System.today();
                        
                    newReceipt.Exchange_Rate_Type__c = 'User';
                    newReceipt.Oracle_Receipt_Status__c ='CLEARED';
                    
                    newReceipt.Description__c = transactionRec.ADDENDA_TXT__c;
                                        
                    system.debug('receiptMethodMap--> '+receiptMethodMap);
                    system.debug('TRX_TYPE__c--> '+transactionRec.TRX_TYPE__c);

                    if (transactionRec.Bank_Account_Number__c != null && receiptMethodMap.containsKey(transactionRec.Bank_Account_Number__c+transactionRec.TRX_TYPE__c)) {
                        newReceipt.Receipt_Method__c = receiptMethodMap.get(transactionRec.Bank_Account_Number__c+transactionRec.TRX_TYPE__c).Id;  //Added By vikas 12 Feb 
                        newReceipt.Receipt_Method_Name__c = receiptMethodMap.get(transactionRec.Bank_Account_Number__c+transactionRec.TRX_TYPE__c).Name;
                        newReceipt.Operating_Unit__c = receiptMethodMap.get(transactionRec.Bank_Account_Number__c+transactionRec.TRX_TYPE__c).Business_Unit__c;
                        receiptsToInsert.add(newReceipt);
                    }else{
                        ReceiptMethodErrorMap.put(transactionRec.Fund_Transfer_Code__c ,'ReceiptMethod not found. Record not created.');
                    }
                   
                }
                if(!receiptsToInsert.isEmpty()){
                    insert receiptsToInsert;
                    System.debug('receiptsToInsert: ' + receiptsToInsert);
                }
                response.failedRecords= errorsList;
                response.ReceiptMethodErrorMap = ReceiptMethodErrorMap;
                response.noOfFailedRecords= response.noOfFailedRecords ;
                system.debug('resonce'+response);
                return response;
            }
            catch(Exception e){
                system.debug('INSIDE CATCH PART');
                system.debug('Exception Type: ' + e.getTypeName());
                system.debug('Exception ' + e.getMessage());
                system.debug('Line Number ' + e.getLineNumber());
                system.debug(e.getMessage());
                bankTransactionUpsertResponse response= new bankTransactionUpsertResponse();
                response.isSuccess=false;
                response.apexError= e.getMessage();
                return response;
            }
        }
        
        @AuraEnabled
        public static Map<String,String> getFieldName(String columns){
            system.debug('k'+columns);
            Map<String,String> response= new Map<String,String>();
            List<String> columnNames= columns.replace('[','').replace(']','').replace('"','\'').split(',');
            
            system.debug(columnNames);
            
            List<Inventory_Upload_Metadata__mdt> metadata= [SELECT MasterLabel, QualifiedApiName,Apex_Variable_Name__c, Field_Label__c FROM Inventory_Upload_Metadata__mdt where Object_Api_Name__c='Inventory__c' ];
            if(metadata.size()>0){
                for(Inventory_Upload_Metadata__mdt mdt: metadata){
                    response.put(mdt.Field_Label__c, mdt.Apex_Variable_Name__c);
                }
                return response;
            } else {
                return new Map<String,String>{'Error'=>'Error in response'};
            }
        }
    
    public static void createReceiptsForCCBT(List<Bank_Transaction__c> newList) {
        Map<Id, Bank_Transaction__c> eligibleTransactionMap = new Map<Id, Bank_Transaction__c>();
        Set<String> receiptMethodNames = new Set<String>();

        for(Bank_Transaction__c bt: newList) {
            if(bt.Transaction_Type__c == 'Credit Card Merchant Statement') {
                eligibleTransactionMap.put(bt.Id, bt);
            }
            
            if (String.isNotBlank(bt.Receipt_Method_Name__c)) {
                receiptMethodNames.add(bt.Receipt_Method_Name__c.trim());
            }
        }
        
        Map<String, Receipt_Method__c> receiptMethodMap = new Map<String, Receipt_Method__c>();
        if(!receiptMethodNames.isEmpty()) {
            for(Receipt_Method__c rm : [SELECT Id, Name FROM Receipt_Method__c WHERE Name IN :receiptMethodNames]) {
                receiptMethodMap.put(rm.Name, rm);
            }
        }

        List<Receipt__c> receiptsToInsert = new List<Receipt__c>();
        for(Bank_Transaction__c bankTransaction: eligibleTransactionMap.values()) {
            Receipt__c receipt = new Receipt__c();
            receipt.Currency__c = bankTransaction.Currency__c;
            receipt.Exchange_Rate__c = bankTransaction.EXCHANGE_RATE__c;
            receipt.Receipt_Amount_Number__c = bankTransaction.Amount__c;
            receipt.Exchange_Rate_Type__c = 'Corporate';
            receipt.Payment_ReferenceId__c = bankTransaction.Terminal_ID__c;
            receipt.Credit_Card__c = bankTransaction.Card_Number__c;
            receipt.Card_Type__c = bankTransaction.Card_Type__c;
            receipt.International_Flag__c = bankTransaction.International_Flag__c;
            receipt.Authorization_Code__c = bankTransaction.Approval_Code__c;
            receipt.Receipt_Date__c = bankTransaction.Bank_Transaction_Date__c;
            receipt.Exchange_Rate_Date__c = bankTransaction.Bank_Transaction_Date__c;
            receipt.GL_Date_Unidentified__c = bankTransaction.Bank_Transaction_Date__c;
            receipt.Unidentified__c= true;
            receipt.BTs_Receipt__c = true;
            receipt.Oracle_Receipt_Status__c = 'CLEARED';
            receipt.Sync_Unidentified_Receipt_to_Oracle__c = true;
            receipt.Approval_Status__c = 'Auto Approved';
            receipt.Mode_of_Payment__c = bankTransaction.Mode__c;
            receipt.External_Reference_Id__c = bankTransaction.Reference_Id__c;
            receipt.Payout_ID__c = bankTransaction.Payout_ID__c;
            receipt.Settlement_Bank_Receipt_Method_Name__c = bankTransaction.Settlement_Bank_Receipt_Method_Name__c;
            receipt.Bank_Transaction__c = bankTransaction.Id;
            
            if(String.isNotBlank(bankTransaction.Receipt_Method_Name__c)) {
                receipt.Receipt_Method__c = receiptMethodMap.get(bankTransaction.Receipt_Method_Name__c.trim())?.Id;
                receipt.Receipt_Method_Name__c = receiptMethodMap.get(bankTransaction.Receipt_Method_Name__c.trim())?.Name;
            }
            receiptsToInsert.add(receipt);
        }

        if(!receiptsToInsert.isEmpty()) {
            insert receiptsToInsert;
        }
    }  
    
}
