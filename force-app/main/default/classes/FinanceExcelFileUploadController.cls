public with sharing class FinanceExcelFileUploadController {
    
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
        public String reversed;
        public String reversalof;
        public String btlookup;
        public String mode;
        public String dds;
        public String ChqNumber;       
    
    }

    // public static Bank_Transaction__c mapFieldsForUpdate(bankTransactionWrapper wrapper, Bank_Transaction__c bt, String operation){
    
    private static Date parseDateSafely(String dateString) {
        if (String.isBlank(dateString)) return null;
        String modifiedDate = dateString.contains('/') ? dateString.replace('/', '-') : dateString;
        
        if (modifiedDate.contains('-') && modifiedDate.indexOf('-') == 2) {
            List<String> parts = modifiedDate.split('-');
            if (parts.size() >= 3) {
                String yearStr = parts[2];
                if (yearStr.length() == 2) {
                    yearStr = '20' + yearStr;
                }
                String formattedDate = yearStr + '-' + parts[1] + '-' + parts[0];
                return Date.valueOf(formattedDate);
            }
        } else if (modifiedDate.contains('-')) {
            return Date.valueOf(modifiedDate);
        }
        return null;
    }

    public static Bank_Transaction__c mapFieldsForUpdate(bankTransactionWrapper wrapper){
            
        Bank_Transaction__c bankTransaction = new Bank_Transaction__c();
        if (wrapper.addendatxt != '' && wrapper.addendatxt != null) {
            bankTransaction.ADDENDA_TXT__c = wrapper.addendatxt;
        }
        if (wrapper.amount != '' && wrapper.amount != null) {
            String cleanAmount = wrapper.amount.replaceAll(',', '').trim();
            bankTransaction.Amount__c = Decimal.valueOf(cleanAmount);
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
            bankTransaction.Bank_Transaction_Date__c = parseDateSafely(wrapper.banktransactiondate);
        }
        if (wrapper.brsuploadedby != '' && wrapper.brsuploadedby != null) {
            bankTransaction.BRS_Uploaded_By__c = wrapper.brsuploadedby;
        }
        if (wrapper.creationdate != '' && wrapper.creationdate != null) {
            bankTransaction.Creation_Date__c = parseDateSafely(wrapper.creationdate);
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
        }
        if (wrapper.paymentreference != '' && wrapper.paymentreference != null) {
            bankTransaction.Payment_Reference__c = wrapper.paymentreference;
        }
        if (wrapper.reconciliationReference != '' && wrapper.reconciliationReference != null) {
            bankTransaction.Reconciliation_Reference__c = wrapper.reconciliationReference;
        }
        if (wrapper.flowindicator != '' && wrapper.flowindicator != null) {
            bankTransaction.Flow_Indicator__c = wrapper.flowindicator;
        }
        if (wrapper.statementlineid != '' && wrapper.statementlineid != null) {
            bankTransaction.Statement_Line_Id__c = wrapper.statementlineid;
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
            bankTransaction.Reconciliation_Date__c = parseDateSafely(wrapper.reconciliationdate);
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
            bankTransaction.Value_Date__c = parseDateSafely(wrapper.valuedate);
        }
        
        if (wrapper.TRXTYPE != '' && wrapper.TRXTYPE != null) {
            bankTransaction.TRX_TYPE__c = wrapper.TRXTYPE;
        }
        if (wrapper.CURRENCYCODE != '' && wrapper.CURRENCYCODE != null) {
            bankTransaction.CURRENCY_CODE__c = wrapper.CURRENCYCODE;
        }
        if (wrapper.EXCHANGERATE != '' && wrapper.EXCHANGERATE != null) {
            String cleanRate = wrapper.EXCHANGERATE.replaceAll(',', '').trim();
            bankTransaction.EXCHANGE_RATE__c = Decimal.valueOf(cleanRate);
        }
        if (String.isNotBlank(wrapper.reversed)) {
            putIfFieldExists(bankTransaction, 'Reversed__c', Boolean.valueOf(wrapper.reversed));
        }
        if (String.isNotBlank(wrapper.reversalof)) {
            putIfFieldExists(bankTransaction, 'Reversal_Of__c', wrapper.reversalof);
        }
        if (String.isNotBlank(wrapper.btlookup)) {
            putIfFieldExists(bankTransaction, 'BT_Lookup__c', wrapper.btlookup);
        }
        if (String.isNotBlank(wrapper.mode)) {
            bankTransaction.Mode__c = wrapper.mode;
        }
        if (String.isNotBlank(wrapper.dds)) {
            bankTransaction.DDS__c = Boolean.valueOf(wrapper.dds);
        }
        if (String.isNotBlank(wrapper.ChqNumber)) {
           bankTransaction.Chq_Number__c = String.valueOf(wrapper.ChqNumber);
            Decimal dec = Decimal.Valueof(bankTransaction.Chq_Number__c);
            bankTransaction.Chq_Number__c = String.valueOf(dec.intValue()).leftPad(6,'0');
        }
        
        return bankTransaction;
    }

    private static void putIfFieldExists(SObject record, String fieldApiName, Object value) {
        if (record != null && record.getSObjectType().getDescribe().fields.getMap().containsKey(fieldApiName)) {
            record.put(fieldApiName, value);
        }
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
    public static bankTransactionUpsertResponse  upsertbankTransaction(String jsonData , String transactionType){
        system.debug('jsonData...'+jsonData);
        if(transactionType == 'Credit Card Merchant Statement') {
            return insertBankTransactions(jsonData, transactionType);
        }
        // Added by Akshay - 04 Jun 2026: Bypass BT creation for DDS Merchant Statement
        if(transactionType == 'DDS Merchant Statement') {
            return uploadDDSStatement(jsonData);
        }
        List<String> errorMessages = new List<String>();
        Map<String,String> ReceiptMethodErrorMap = new Map<String,String>();
        Set<String> trxValues = new Set<String>{'CHK','NCHK','EFT','Blank'};
        try{
            if (String.isBlank(transactionType)) {
                throw new CustomException('Wait! The transaction type reached the server as NULL. This means your browser is heavily caching the old LWC Javascript and hasn\'t loaded the new code. Please do a HARD REFRESH (Ctrl+Shift+R or Cmd+Shift+R) and try again!');
            }
            
            bankTransactionsWrapper wrapper = (bankTransactionsWrapper) JSON.deserialize(jsonData, bankTransactionsWrapper.class);
            List<Bank_Transaction__c> bankTransactionList= new List<Bank_Transaction__c>();
            Set<String> bankAccountNumbers = new Set<String>();
            List<String> BankNoLst = new List<String>();
            for(Receipt_Method__c rm: [SELECT Id,Name, BankAccount__r.Bank_Account_Number_Frm__c,Mode_Of_Payment__c,TRX_TYPE__c,Business_Unit__c  FROM Receipt_Method__c ]){
                if(rm.BankAccount__r != null && rm.BankAccount__r.Bank_Account_Number_Frm__c != null) {
                    BankNoLst.add(String.valueOf(rm.BankAccount__r.Bank_Account_Number_Frm__c.longValue()));
                }
            }
            

            integer errCount = 0;
            Boolean skipFlg ;
            for (Integer i = 0; i < wrapper.bankTransactions.size(); i++){
                skipFlg = false;
                bankTransactionWrapper iw = wrapper.bankTransactions[i];
                // Bank_Transaction__c bt = mapFieldsForUpdate(iw, bt, operation);
                Bank_Transaction__c bt = mapFieldsForUpdate(iw);
                if (String.isNotBlank(transactionType)) {
                    bt.Transaction_Type__c = transactionType;
                    if (transactionType.contains('MT940')) {
                        bt.Payment_Reference__c = iw.reconciliationReference;
                    }
                }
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
                        // ReceiptMethodErrorMap.put(bt.Bank_Account_Number__c ,'Provided bank account number do not exist.');
                        // errCount += 1;
                        // skipFlg = true;
                }
                if(bt.Bank_Name__c == null){
                    rowErrors.add('Row ' + (i+1) + ': Bank Name is required.');
                }
                if(String.isNotBlank(bt.TRX_TYPE__c) && !trxValues.contains(bt.TRX_TYPE__c)){
                    rowErrors.add('Row ' + (i+1) + ': TRX Type should be CHK, NCHK, EFT or left blank.');
                }
                if(bt.CURRENCY_CODE__c == null){
                    rowErrors.add('Row ' + (i+1) + ': CURRENCY_CODE is required.');
                }
                if(bt.EXCHANGE_RATE__c == null){
                    rowErrors.add('Row ' + (i+1) + ': EXCHANGE_RATE is required.');
                }
                if(bt.Value_Date__c == null){
                    rowErrors.add('Row ' + (i+1) + ': VALUE Date is required.');
                }
                
                if (String.isBlank(bt.ADDENDA_TXT__c)) {
                    rowErrors.add('Row ' + (i+1) + ': ADDENDA_TXT is required.');
                }
                // if (String.isBlank(bt.Payment_Reference__c)) {
                //     String refName = (String.isNotBlank(transactionType) && transactionType.contains('MT940')) ? 'Reconcile Reference' : 'Payment Reference';
                //     rowErrors.add('Row ' + (i+1) + ': ' + refName + ' is required.');
                // }
                if (String.isBlank(bt.Flow_Indicator__c)) {
                    rowErrors.add('Row ' + (i+1) + ': Flow Indicator is required.');
                }
                
                //  if(bt.Bank_Account__c == null){
                    //      rowErrors.add('Row ' + (i+1) + ': Bank Account cannot be null');
                //  }
                
                // if(bt.Fund_Transfer_Code__c == null){
                //     rowErrors.add('Row ' + (i+1) + ': FT Code cannot be null');
                // }
                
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
            for(Integer i=0;i<result.size();i++){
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
                    frw.STATEMENT_LINE_ID = bankTransactionList[i].Statement_Line_Id__c;
                    response.noOfFailedRecords += 1;
                    errorsList.add(frw);
                }else{
                    response.noOfSuccessfulRecords += 1;
                    response.isSuccess = true;
                    //successfulRecordsIds.add(result[i].getId());
                }
            }
            
            System.debug('response.noOfFailedRecords>>' + response.noOfFailedRecords);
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

    // Added by Akshay - 04 Jun 2026: Bypass BT creation for DDS Merchant Statement
    @AuraEnabled
    public static bankTransactionUpsertResponse uploadDDSStatement(String jsonData) {
        bankTransactionUpsertResponse response = new bankTransactionUpsertResponse();
        List<FailedRecordsWrapper> failedRows = new List<FailedRecordsWrapper>();
        Integer successCount = 0;
        Integer failCount = 0;
        try {
            ddsStatementWrapper wrapper = (ddsStatementWrapper) JSON.deserialize(jsonData, ddsStatementWrapper.class);
            List<ddsRowWrapper> rows = wrapper.bankTransactions;
            if (rows == null || rows.isEmpty()) {
                response.isSuccess = false;
                response.apexError = 'No data rows found.';
                return response;
            }
            Set<String> ddaRefNos = new Set<String>();
            Set<String> possibleNames = new Set<String>();
            for (ddsRowWrapper row : rows) {
                if (String.isNotBlank(row.ddarefno)) {
                    String dda = row.ddarefno.trim();
                    ddaRefNos.add(dda);
                    possibleNames.add(dda);
                    if (dda.startsWithIgnoreCase('SB') && !dda.contains('-')) {
                        possibleNames.add('SB-' + dda.substring(2));
                    }
                }
            }

            Map<String, Id> sbIdByName = new Map<String, Id>();
            if (!possibleNames.isEmpty()) {
                for (Sales_Booking__c sb : [SELECT Id, Name FROM Sales_Booking__c WHERE Name IN :possibleNames]) {
                    sbIdByName.put(sb.Name.toUpperCase(), sb.Id);
                    sbIdByName.put(sb.Name.replace('-', '').toUpperCase(), sb.Id);
                }
            }    
            
            // Added by Akshay - Query Customer Unit since Sales Booking is the parent
            Map<Id, Id> cuIdBySbId = new Map<Id, Id>();
            for (Customer_Unit__c cu : [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE Sales_Booking__c IN :sbIdByName.values()]) {
                cuIdBySbId.put(cu.Sales_Booking__c, cu.Id);
            }
            
            Set<Id> customerUnitIds = new Set<Id>(cuIdBySbId.values());
            Map<String, Payment_Line_Item__c> pliKeyToPli = new Map<String, Payment_Line_Item__c>();
            for (Payment_Line_Item__c pli : [
                SELECT Id, Payment_Date__c, Selected_Payment_Plan__r.Customer_Unit__c, Total_Amount_Incl_VAT__c
                FROM Payment_Line_Item__c
                WHERE Selected_Payment_Plan__r.Customer_Unit__c IN :customerUnitIds
                  AND Selected_Payment_Plan__r.Is_Active__c = true
                ORDER BY Payment_Date__c ASC
            ]) {
                if (pli.Payment_Date__c != null && pli.Selected_Payment_Plan__r.Customer_Unit__c != null) {
                    String key = String.valueOf(pli.Selected_Payment_Plan__r.Customer_Unit__c) + '_' + String.valueOf(pli.Payment_Date__c);
                    if (!pliKeyToPli.containsKey(key)) pliKeyToPli.put(key, pli);
                }
            }
            // Added by Akshay - Fetch existing DDS to check for upsert
            List<DDS__c> existingDDSList = [
                SELECT Id, DDA_Reference_No__c, Claimed_Amount__c, Due_Date__c, SBDDSPaymentRef__c
                FROM DDS__c
                WHERE DDA_Reference_No__c IN :ddaRefNos
            ];
            Map<String, DDS__c> existingDDSByKey = new Map<String, DDS__c>();
            Map<String, DDS__c> existingDDSByPaymentRef = new Map<String, DDS__c>();
            for(DDS__c edds : existingDDSList) {
                if (String.isNotBlank(edds.SBDDSPaymentRef__c)) {
                    existingDDSByPaymentRef.put(edds.SBDDSPaymentRef__c.trim().toUpperCase(), edds);
                }
                if (edds.DDA_Reference_No__c != null && edds.Claimed_Amount__c != null && edds.Due_Date__c != null) {
                    String key = edds.DDA_Reference_No__c.trim().toUpperCase() + '_' + String.valueOf(edds.Claimed_Amount__c.setScale(2)) + '_' + String.valueOf(edds.Due_Date__c);
                    existingDDSByKey.put(key, edds);
                }
            }

            List<DDS__c> ddsToUpsert = new List<DDS__c>();
            List<ddsRowWrapper> validRows = new List<ddsRowWrapper>();
            for (ddsRowWrapper row : rows) {
                List<String> rowErrors = new List<String>();
                if (String.isBlank(row.ddarefno))      rowErrors.add('DDA Ref No. is required.');
                if (String.isBlank(row.amount))        rowErrors.add('amount is required.');
                if (String.isBlank(row.duedate))       rowErrors.add('due_date is required.');
                if (!rowErrors.isEmpty()) {
                    failCount++;
                    FailedRecordsWrapper fw = new FailedRecordsWrapper();
                    fw.STATEMENT_LINE_ID = row.paymentrefno;
                    fw.errorMessage = String.join(rowErrors, ' | ');
                    failedRows.add(fw);
                    continue;
                }
                Id matchedSbId = sbIdByName.get(row.ddarefno.trim().toUpperCase());
                if (matchedSbId == null) {
                    failCount++;
                    FailedRecordsWrapper fw = new FailedRecordsWrapper();
                    fw.STATEMENT_LINE_ID = row.paymentrefno;
                    fw.errorMessage = 'No Sales Booking found with Name: ' + row.ddarefno;
                    failedRows.add(fw);
                    continue;
                }
                
                Id matchedCuId = cuIdBySbId.get(matchedSbId);
                
                Decimal parsedAmount;
                try { parsedAmount = Decimal.valueOf(row.amount.replaceAll(',', '')); }
                catch (Exception e) {
                    failCount++;
                    FailedRecordsWrapper fw = new FailedRecordsWrapper();
                    fw.STATEMENT_LINE_ID = row.paymentrefno;
                    fw.errorMessage = 'Invalid amount: ' + row.amount;
                    failedRows.add(fw);
                    continue;
                }
                Date parsedDueDate;
                try {
                    List<String> dp = row.duedate.trim().split('/');
                    Integer year = Integer.valueOf(dp[2]);
                    if (year < 100) year += 2000;
                    parsedDueDate = Date.newInstance(year, Integer.valueOf(dp[1]), Integer.valueOf(dp[0]));
                } catch (Exception e) {
                    failCount++;
                    FailedRecordsWrapper fw = new FailedRecordsWrapper();
                    fw.STATEMENT_LINE_ID = row.paymentrefno;
                    fw.errorMessage = 'Invalid due_date (dd/MM/yy): ' + row.duedate;
                    failedRows.add(fw);
                    continue;
                }
                String uniqueKey = row.ddarefno.trim().toUpperCase() + '_' + String.valueOf(parsedAmount.setScale(2)) + '_' + String.valueOf(parsedDueDate);
                String pRefToCheck = String.isNotBlank(row.paymentrefno) ? row.paymentrefno.trim().toUpperCase() : null;
                
                DDS__c dds = existingDDSByKey.get(uniqueKey);
                
                // Fallback: If not found by Amount/Date, but PaymentRef perfectly matches an existing record, check for mismatch
                if (dds == null && pRefToCheck != null && existingDDSByPaymentRef.containsKey(pRefToCheck)) {
                    DDS__c matchedDDS = existingDDSByPaymentRef.get(pRefToCheck);
                    if (matchedDDS.Claimed_Amount__c != parsedAmount || matchedDDS.Due_Date__c != parsedDueDate) {
                        failCount++;
                        FailedRecordsWrapper fw = new FailedRecordsWrapper();
                        fw.STATEMENT_LINE_ID = row.paymentrefno;
                        fw.errorMessage = 'Due Date or Amount does not match the existing DDS record.';
                        failedRows.add(fw);
                        continue;
                    } else {
                        dds = matchedDDS;
                    }
                }
                
                if (dds == null) {
                    dds = new DDS__c();
                    dds.DDA_Reference_No__c     = row.ddarefno.trim();
                    dds.Claimed_Amount__c       = parsedAmount;
                    dds.Due_Date__c             = parsedDueDate;
                    dds.DDS_Status__c           = 'DDS Uploaded';
                    dds.Sales_Booking__c        = matchedSbId;
                    if (matchedCuId != null) dds.Customer_Unit__c = matchedCuId;
                    
                    Payment_Line_Item__c matchedPli = null;
                    if (matchedCuId != null) {
                        matchedPli = pliKeyToPli.get(String.valueOf(matchedCuId) + '_' + String.valueOf(parsedDueDate));
                    }
                    if (matchedPli != null) {
                        dds.Payment_Line_Item__c = matchedPli.Id;
                        if (matchedPli.Total_Amount_Incl_VAT__c != parsedAmount) {
                            dds.Validation_Errors__c = 'Due Date Amount does not match PLI amount.';
                        }
                    } else if (matchedCuId != null) {
                        dds.Validation_Errors__c = 'No matching PLI found for this Due Date.';
                    }
                }
                
                // Update properties whether it's new or existing
                if (String.isNotBlank(row.paymentrefno)) {
                    String pRef = row.paymentrefno.trim();
                    
                    if (pRef.startsWithIgnoreCase('SB')) {
                        // The user uploaded the full stitched value (e.g. SB-36889-1 or SB36889-1)
                        dds.SBDDSPaymentRef__c = pRef;
                        if (pRef.contains('-')) {
                            dds.Payment_Reference_No__c = pRef.substringAfterLast('-');
                        } else {
                            dds.Payment_Reference_No__c = pRef;
                        }
                    } else {
                        // The user uploaded just the number (e.g. 1)
                        dds.Payment_Reference_No__c = pRef;
                        if (String.isNotBlank(dds.DDA_Reference_No__c)) {
                            dds.SBDDSPaymentRef__c = dds.DDA_Reference_No__c + '-' + pRef;
                        }
                    }
                }
                if (String.isNotBlank(row.remarks)) dds.Remarks__c = row.remarks;
                if (String.isNotBlank(row.status) && dds.Id != null) dds.DDS_Status__c = row.status;
                
                // New mapping fields
                if (String.isNotBlank(row.customername)) dds.Customer_Name__c = row.customername;
                if (String.isNotBlank(row.customerunitname)) dds.Customer_Unit_Name__c = row.customerunitname;
                if (String.isNotBlank(row.ddanumber)) dds.DDA_Number__c = row.ddanumber;
                if (String.isNotBlank(row.cbddarefno)) dds.CB_DDA_Ref_No__c = row.cbddarefno;
                if (String.isNotBlank(row.bankname)) dds.Bank_Name__c = row.bankname;
                if (String.isNotBlank(row.reason)) dds.Reason__c = row.reason;
                if (String.isNotBlank(row.validationerrors)) dds.Validation_Errors__c = row.validationerrors;
                if (String.isNotBlank(row.ftref)) dds.FT_Ref__c = row.ftref;
                if (String.isNotBlank(row.bankaccounttitle)) dds.Bank_Account_Title__c = row.bankaccounttitle;
                if (String.isNotBlank(row.creditcardholder)) dds.Credit_Card_Holder__c = row.creditcardholder;
                if (String.isNotBlank(row.ddaexpireson)) {
                    try {
                        List<String> dp = row.ddaexpireson.trim().split('/');
                        Integer year = Integer.valueOf(dp[2]);
                        if (year < 100) year += 2000;
                        dds.DDA_Expires_On__c = Date.newInstance(year, Integer.valueOf(dp[1]), Integer.valueOf(dp[0]));
                    } catch (Exception e) { /* ignore parse error for optional field */ }
                }

                ddsToUpsert.add(dds);
                validRows.add(row);
            }
            if (!ddsToUpsert.isEmpty()) {
                Database.UpsertResult[] results = Database.upsert(ddsToUpsert, false);
                for (Integer i = 0; i < results.size(); i++) {
                    if (results[i].isSuccess()) { successCount++; }
                    else {
                        failCount++;
                        FailedRecordsWrapper fw = new FailedRecordsWrapper();
                        fw.STATEMENT_LINE_ID = validRows[i].paymentrefno;
                        fw.errorMessage = results[i].getErrors()[0].getMessage();
                        failedRows.add(fw);
                    }
                }
            }
            response.isSuccess = true;
            response.noOfSuccessfulRecords = successCount;
            response.noOfFailedRecords = failCount;
            response.failedRecords = failedRows;
        } catch (Exception e) {
            response.isSuccess = false;
            response.apexError = 'Unexpected error: ' + e.getMessage();
        }
        return response;
    }

    public class ddsStatementWrapper {
        public List<ddsRowWrapper> bankTransactions { get; set; }
    }
    public class ddsRowWrapper {
        public String ddarefno;
        public String paymentrefno;
        public String amount;
        public String duedate;
        public String remarks;
        public String status;
        public String customername;
        public String customerunitname;
        public String ddanumber;
        public String cbddarefno;
        public String bankname;
        public String reason;
        public String validationerrors;
        public String ftref;
        public String bankaccounttitle;
        public String creditcardholder;
        public String ddaexpireson;
    }

    @AuraEnabled
    public static bankTransactionUpsertResponse insertBankTransactions(String jsonData, String transactionType) {
        system.debug('jsonData...'+jsonData);
        System.debug('Type: '+transactionType);
        List<String> errorMessages = new List<String>();
        Map<String,String> ReceiptMethodErrorMap = new Map<String,String>();
        try{
            if (String.isBlank(transactionType)) {
                throw new CustomException('Wait! The transaction type reached the server as NULL. This means your browser is heavily caching the old LWC Javascript and hasn\'t loaded the new code. Please do a HARD REFRESH (Ctrl+Shift+R or Cmd+Shift+R) and try again!');
            }
            CCBankTransactionsWrapper wrapper = (CCBankTransactionsWrapper) JSON.deserialize(jsonData, CCBankTransactionsWrapper.class);
            List<Bank_Transaction__c> bankTransactionList= new List<Bank_Transaction__c>();
            List<Merchant_Settlement__c> merchantSettlementList= new List<Merchant_Settlement__c>();

            Boolean skipFlg ;
            Integer errCount = 0;
            for (Integer i = 0; i < wrapper.bankTransactions.size(); i++) {
                skipFlg = false;
                CCBankTransactionWrapper iw = wrapper.bankTransactions[i];

                Bank_Transaction__c bt = mapFieldsForCreditCard(iw);
                Merchant_Settlement__c ms = mapFieldsForCreditCardMS(iw);
                
                if (String.isNotBlank(transactionType)) {
                    bt.Transaction_Type__c = transactionType;
                }
                
                List<String> rowErrors = new List<String>();

                if(bt.Card_Number__c == null){
                    rowErrors.add('Row ' + (i+1) + ': Card Number is required.');
                }
                if(String.isBlank(bt.Approval_Code__c)){
                    rowErrors.add('Row ' + (i+1) + ': Approval Code is required.');
                }
                if(String.isBlank(bt.Receipt_Method_Name__c)){
                    rowErrors.add('Row ' + (i+1) + ': Receipt Method Name is required.');
                }
                if(String.isBlank(bt.Settlement_Bank_Receipt_Method_Name__c)){
                    rowErrors.add('Row ' + (i+1) + ': Settlement Bank Receipt Method Name is required.');
                }
                if(bt.Amount__c != null && bt.Amount__c < 0){
                    rowErrors.add('Row ' + (i+1) + ': Negative amount is not allowed.');
                }
                if(bt.Net_Amount__c != null && bt.Net_Amount__c < 0){
                    rowErrors.add('Row ' + (i+1) + ': Negative net amount is not allowed.');
                }
                if(bt.Original_Amount__c != null && bt.Original_Amount__c < 0){
                    rowErrors.add('Row ' + (i+1) + ': Negative original amount is not allowed.');
                }
                
                if(!rowErrors.isEmpty()){
                    errorMessages.addAll(rowErrors);
                }else if(!skipFlg){
                    bankTransactionList.add(bt);
                    merchantSettlementList.add(ms);
                }
            }
            
            BankTransactionUpsertResponse duplicateResponse = checkForDuplicates(bankTransactionList);
            if(duplicateResponse != null) {
                return duplicateResponse;
            }
            
            BankTransactionUpsertResponse invalidRMNamesResponse = checkForInvalidReciptMethodNames(bankTransactionList);
            if(invalidRMNamesResponse != null) {
                return invalidRMNamesResponse;
            }

            if (!errorMessages.isEmpty()) {
                throw new CustomException(String.join(errorMessages, '\n'));
            }
            
            System.debug(bankTransactionList);
            Database.UpsertResult[] result= Database.Upsert(bankTransactionList,false);
            Set<Id> successfulBankTransactionIds = new Set<Id>();
            for (Integer i = 0; i < result.size(); i++) {
                if (result[i].isSuccess()) {
                    Id bankTransactionId = result[i].getId();
                    bankTransactionList[i].Id = bankTransactionId;
                    merchantSettlementList[i].Bank_Transaction__c = bankTransactionId;
                    successfulBankTransactionIds.add(bankTransactionId);
                }
            }
            
            Map<Id, Id> bankTransactionToReceiptMap = new Map<Id, Id>();
            if (!successfulBankTransactionIds.isEmpty()) {
                for (Receipt__c receipt : [
                    SELECT Id, Bank_Transaction__c
                    FROM Receipt__c
                    WHERE Bank_Transaction__c IN :successfulBankTransactionIds
                ]) {
                    bankTransactionToReceiptMap.put(receipt.Bank_Transaction__c, receipt.Id);
                }
            }
            
            for (Merchant_Settlement__c ms : merchantSettlementList) {
                if (ms.Bank_Transaction__c != null) {
                    ms.Receipt__c = bankTransactionToReceiptMap.get(ms.Bank_Transaction__c);
                }
            }
            Database.UpsertResult[] result2= Database.Upsert(merchantSettlementList,false);
            List<Receipt__c> receiptsToUpdateWithMerchantSettlement = new List<Receipt__c>();
            for (Integer i = 0; i < result2.size(); i++) {
                if (result2[i].isSuccess()) {
                    Id merchantSettlementId = result2[i].getId();
                    Id receiptId = bankTransactionToReceiptMap.get(merchantSettlementList[i].Bank_Transaction__c);
                    if (receiptId != null && merchantSettlementId != null) {
                        receiptsToUpdateWithMerchantSettlement.add(new Receipt__c(
                            Id = receiptId,
                            Merchant_Settlement__c = merchantSettlementId
                        ));
                    }
                }
            }

            if (!receiptsToUpdateWithMerchantSettlement.isEmpty()) {
                Database.update(receiptsToUpdateWithMerchantSettlement, false);
            }
            System.debug('result....'+result);
            System.debug(wrapper);
            BankTransactionUpsertResponse response =new BankTransactionUpsertResponse();
            response.isSuccess = false;
            response.noOfFailedRecords = errCount;
            response.noOfSuccessfulRecords = 0;
            System.debug('response.noOfFailedRecords>>'+response.noOfFailedRecords);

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
                    system.debug('ERROR HERE:: ' + bankTransactionList[i]);
                    // Assuming getFields() returns a List<String>
                    frw.errorFields = result[i].getErrors()[0].getFields(); // Assuming there's only one error
                    frw.PaymentReference = bankTransactionList[i].Payment_Reference__c;
                    frw.errorMessage = result[i].getErrors()[0].getMessage(); // Assuming there's only one error
                    frw.STATEMENT_LINE_ID = bankTransactionList[i].Statement_Line_Id__c;
                    response.noOfFailedRecords += 1;
                    errorsList.add(frw);
                }else{
                    response.noOfSuccessfulRecords += 1;
                    response.isSuccess = true;
                    //successfulRecordsIds.add(result[i].getId());
                }
            }
            
            System.debug('response.noOfFailedRecords>>' + response.noOfFailedRecords);
            
            response.failedRecords= errorsList;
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
            BankTransactionUpsertResponse response= new BankTransactionUpsertResponse();
            response.isSuccess=false;
            response.apexError= e.getMessage();
            return response;
        }
    }
    
    public static BankTransactionUpsertResponse checkForDuplicates(List<Bank_Transaction__c> bankTransactionList) {
        Map<String, Bank_Transaction__c> transactionMap = new Map<String, Bank_Transaction__c>();
        Set<String> referenceIds = new Set<String>();
        Set<String> uniqueKeys = new Set<String>();

        for (Bank_Transaction__c bt : bankTransactionList) {
            String key = String.valueOf(bt.Bank_Transaction_Date__c) + '_'
                + String.valueOf(bt.Amount__c) + '_'
                + String.valueOf(bt.Approval_Code__c);
            
            System.debug('Key '+key);
            uniqueKeys.add(key);
            if (transactionMap.containsKey(key)) {
                Bank_Transaction__c existingBt = transactionMap.get(key);
                if (String.isNotBlank(existingBt.Reference_Id__c)) {
                    referenceIds.add(existingBt.Reference_Id__c);
                }
                
                if (String.isNotBlank(bt.Reference_Id__c)) {
                    referenceIds.add(bt.Reference_Id__c);
                }
                break;
                
            } else {
                transactionMap.put(key, bt);
            }
        }

        Map<String, List<Bank_Transaction__c>> existingTransactionsByKey = new Map<String, List<Bank_Transaction__c>>();
        Set<Id> existingTransactionIds = new Set<Id>();
        for (Bank_Transaction__c existingBt : [SELECT Id, Reference_Id__c, Unique_CC_Transaction_Key__c FROM Bank_Transaction__c WHERE Unique_CC_Transaction_Key__c IN :uniqueKeys]) {
            if (!existingTransactionsByKey.containsKey(existingBt.Unique_CC_Transaction_Key__c)) {
                existingTransactionsByKey.put(existingBt.Unique_CC_Transaction_Key__c, new List<Bank_Transaction__c>());
            }
            existingTransactionsByKey.get(existingBt.Unique_CC_Transaction_Key__c).add(existingBt);
            existingTransactionIds.add(existingBt.Id);
        }

        Map<Id, List<Receipt__c>> receiptsByBankTransactionId = new Map<Id, List<Receipt__c>>();
        if (!existingTransactionIds.isEmpty()) {
            for (Receipt__c receipt : [
                SELECT Id, Bank_Transaction__c, Receipt_Status__c
                FROM Receipt__c
                WHERE Bank_Transaction__c IN :existingTransactionIds
            ]) {
                if (!receiptsByBankTransactionId.containsKey(receipt.Bank_Transaction__c)) {
                    receiptsByBankTransactionId.put(receipt.Bank_Transaction__c, new List<Receipt__c>());
                }
                receiptsByBankTransactionId.get(receipt.Bank_Transaction__c).add(receipt);
            }
        }

        for (Bank_Transaction__c bt : bankTransactionList) {
            String key = String.valueOf(bt.Bank_Transaction_Date__c) + '_'
                + String.valueOf(bt.Amount__c) + '_'
                + String.valueOf(bt.Approval_Code__c);

            if (existingTransactionsByKey.containsKey(key)) {
                for (Bank_Transaction__c existingBt : existingTransactionsByKey.get(key)) {
                    if (shouldBlockDuplicate(existingBt, receiptsByBankTransactionId)) {
                        if (String.isNotBlank(bt.Reference_Id__c)) {
                            referenceIds.add(bt.Reference_Id__c);
                        }

                        if (String.isNotBlank(existingBt.Reference_Id__c)) {
                            referenceIds.add(existingBt.Reference_Id__c);
                        }
                    }
                }
            }
        }
        
        if (!referenceIds.isEmpty()) {
            FailedRecordsWrapper frw = new FailedRecordsWrapper();
            frw.errorFields = new List<String>{ 'Approval Code', 'Amount', 'Transaction Date' };
                frw.errorMessage = 'Duplicate transactions found with same Approval Code, Amount and Transaction Date for Reference Ids: ' + String.join(new List<String>(referenceIds), ', ');
            
            BankTransactionUpsertResponse response =new BankTransactionUpsertResponse();
            response.isSuccess = false;
            response.noOfSuccessfulRecords = 0;
            response.failedRecords= new List<FailedRecordsWrapper>{ frw };
            return response;
            
        } else {
            return null;
        }
    }

    private static Boolean shouldBlockDuplicate(Bank_Transaction__c existingBt, Map<Id, List<Receipt__c>> receiptsByBankTransactionId) {
        List<Receipt__c> receipts = receiptsByBankTransactionId.get(existingBt.Id);
        if (receipts == null || receipts.isEmpty()) {
            return true;
        }

        for (Receipt__c receipt : receipts) {
            if (!isCancelledOrRejectedReceipt(receipt)) {
                return true;
            }
        }

        return false;
    }

    private static Boolean isCancelledOrRejectedReceipt(Receipt__c receipt) {
        return receipt.Receipt_Status__c == 'Cancelled'
            || receipt.Receipt_Status__c == 'Rejected';
    }
    
    public static BankTransactionUpsertResponse checkForInvalidReciptMethodNames(List<Bank_Transaction__c> bankTransactionList) {
        Set<String> receiptMethodNames = new Set<String>();
		String receiptMethodError = '';
        
        for (Bank_Transaction__c bt : bankTransactionList) {
            if (String.isNotBlank(bt.Receipt_Method_Name__c)) {
                receiptMethodNames.add(bt.Receipt_Method_Name__c.trim());
            }
        }
        
        Set<String> existingReceiptMethodNames = new Set<String>();
        for (Receipt_Method__c rm : [SELECT Name FROM Receipt_Method__c WHERE Name IN :receiptMethodNames]) {
            existingReceiptMethodNames.add(rm.Name);
        }
                
        for (Integer i = 0; i < bankTransactionList.size(); i++) {
            Bank_Transaction__c bt = bankTransactionList[i];
            if (String.isNotBlank(bt.Receipt_Method_Name__c) && !existingReceiptMethodNames.contains(bt.Receipt_Method_Name__c.trim())) {
                receiptMethodError += (receiptMethodError == '' ? '' : '\n') +
                    'Row ' + (i + 1) + ': Receipt Method "' + bt.Receipt_Method_Name__c + '" does not exist.';
            }
        }
        
        if (String.isNotBlank(receiptMethodError)) {
            FailedRecordsWrapper frw = new FailedRecordsWrapper();
            frw.errorFields = new List<String>{ 'Receipt Method Name' };
            frw.errorMessage = receiptMethodError;
            
            BankTransactionUpsertResponse response =new BankTransactionUpsertResponse();
            response.isSuccess = false;
            response.noOfSuccessfulRecords = 0;
            response.failedRecords= new List<FailedRecordsWrapper>{ frw };
            return response;
            
        } else {
            return null;
        }
    }

    public static Bank_Transaction__c mapFieldsForCreditCard(CCBankTransactionWrapper wrapper) {
        Bank_Transaction__c bankTransaction = new Bank_Transaction__c(Bank_Transaction_Date__c = null, Amount__c = null);

        if (String.isNotBlank(wrapper.transactiondateandtime)) {
            bankTransaction.Bank_Transaction_Date__c = getBankTransactionDate(wrapper.transactiondateandtime);
            bankTransaction.Transaction_Time__c = getTransactionTime(wrapper.transactiondateandtime);
            bankTransaction.Value_Date__c = bankTransaction.Bank_Transaction_Date__c;
        }

        bankTransaction.Reference_Id__c = wrapper.referenceorderid;
        bankTransaction.Terminal_ID__c = wrapper.terminalid;
        bankTransaction.Mode__c = wrapper.modeofpayment;
        bankTransaction.Card_Type__c = wrapper.scheme;
        bankTransaction.TRX_TYPE__c = wrapper.transactiontype;
        bankTransaction.Status__c = wrapper.status;
        bankTransaction.Currency__c = wrapper.netcurrency;
        bankTransaction.Batch_Number__c = wrapper.batchnumber;
        bankTransaction.Payout_ID__c = wrapper.payoutid;
        bankTransaction.Receipt_Method_Name__c = wrapper.receiptmethodname;
        bankTransaction.Merchant_Name__c = wrapper.store;
        bankTransaction.Approval_Code__c = wrapper.approvalcode;
        bankTransaction.Card_Number__c = wrapper.maskedcardnumber;
        bankTransaction.Card_Class__c = wrapper.cardclass;
        bankTransaction.Card_Segment__c = wrapper.cardsegment;
        bankTransaction.International_Flag__c = wrapper.cardorigin;
        bankTransaction.Tags__c = wrapper.tags;
        bankTransaction.Settlement_Bank_Receipt_Method_Name__c = wrapper.settlementbankreceiptmethodname;

        if (String.isNotBlank(wrapper.amount)) {
            bankTransaction.Amount__c = Decimal.valueOf(wrapper.amount.replace(',', ''));
        }

        if (String.isNotBlank(wrapper.netamount)) {
            bankTransaction.Net_Amount__c = Decimal.valueOf(wrapper.netamount.replace(',', ''));
        }

        if (String.isNotBlank(wrapper.originalamount)) {
            bankTransaction.Original_Amount__c = Decimal.valueOf(wrapper.originalamount.replace(',', ''));
        }

        if (String.isNotBlank(wrapper.commission)) {
            bankTransaction.Commission_Amount__c = Decimal.valueOf(wrapper.commission.replace(',', ''));
        }

        if (String.isNotBlank(wrapper.vat)) {
            bankTransaction.VAT_Amount__c = Decimal.valueOf(wrapper.vat.replace(',', ''));
        }

        if (String.isNotBlank(wrapper.exchangerate)) {
            bankTransaction.EXCHANGE_RATE__c = Decimal.valueOf(wrapper.exchangerate.replace(',', ''));
        }

        if (String.isNotBlank(wrapper.refundamount) && wrapper.refundamount != 'N/A') {
            bankTransaction.Refund_Amount__c = Decimal.valueOf(wrapper.refundamount.replace(',', ''));
        }

        return bankTransaction;
    }
    
    public static Merchant_Settlement__c mapFieldsForCreditCardMS(CCBankTransactionWrapper wrapper) {
        Merchant_Settlement__c ms = new Merchant_Settlement__c(Sync_to_Oracle__c = true);
        
        if (String.isNotBlank(wrapper.transactiondateandtime)) {
            ms.Transaction_Date__c = getBankTransactionDate(wrapper.transactiondateandtime);
            ms.GL_Date__c = ms.Transaction_Date__c;
        }
        
        if (String.isNotBlank(wrapper.originalamountcurrency)) {
            ms.Original_Amount_Currency__c = wrapper.originalamountcurrency;
        }
        
        if (String.isNotBlank(wrapper.amountcurrency)) {
            ms.Amount_Currency__c = wrapper.amountcurrency;
        }
        
        if (String.isNotBlank(wrapper.refundcurrency)) {
            ms.Refund_Currency__c = wrapper.refundcurrency;
        }
        
        if (String.isNotBlank(wrapper.netcurrency)) {
            ms.Currency__c = wrapper.netcurrency;
        }
        
        if (String.isNotBlank(wrapper.originalamount)) {
            ms.Gross_Amount__c = Decimal.valueOf(wrapper.originalamount.replace(',', ''));
        }

        if (String.isNotBlank(wrapper.commission)) {
            ms.Commission_Amount__c = Decimal.valueOf(wrapper.commission.replace(',', ''));
        }

        if (String.isNotBlank(wrapper.vat)) {
            ms.VAT_Amount__c = Decimal.valueOf(wrapper.vat.replace(',', ''));
        }

        if (String.isNotBlank(wrapper.netamount)) {
            ms.Net_Amount__c = Decimal.valueOf(wrapper.netamount.replace(',', ''));
        }

        if (String.isNotBlank(wrapper.amount)) {
            ms.Amount__c = Decimal.valueOf(wrapper.amount.replace(',', ''));
        }

        if (String.isNotBlank(wrapper.refundamount) && wrapper.refundamount != 'N/A') {
            ms.Refund_Amount__c = Decimal.valueOf(wrapper.refundamount.replace(',', ''));
        }
        
        if (String.isNotBlank(wrapper.scheme)) {
            ms.Card_Type__c = wrapper.scheme;
        }
        
        ms.Mode_of_Payment__c = wrapper.modeofpayment;
        
        return ms;
    }

    public static Date getBankTransactionDate(String transactionDate) {
        Map<String, Integer> MONTHS = new Map<String, Integer>{
            'Jan' => 1, 'Feb' => 2, 'Mar' => 3, 'Apr' => 4,
            'May' => 5, 'Jun' => 6, 'Jul' => 7, 'Aug' => 8,
            'Sep' => 9, 'Oct' => 10, 'Nov' => 11, 'Dec' => 12
        };

        if (String.isBlank(transactionDate)) {
            return null;
        }

        String datePart = transactionDate.split(' - ')[0];
        List<String> parts = datePart.split(' ');

        return Date.newInstance(
            Integer.valueOf(parts[2]),
            MONTHS.get(parts[1]),
            Integer.valueOf(parts[0])
        );
    }

    public static Time getTransactionTime(String transactionDate) {
        if (String.isBlank(transactionDate)) {
            return null;
        }

        String timePart = transactionDate.split(' - ')[1].trim();

        List<String> timeParts = timePart.split(' ');
        List<String> hm = timeParts[0].split(':');

        Integer hour = Integer.valueOf(hm[0]);
        Integer minute = Integer.valueOf(hm[1]);

        String amPm = timeParts[1].toUpperCase();

        if (amPm == 'PM' && hour != 12) {
            hour += 12;
        } else if (amPm == 'AM' && hour == 12) {
            hour = 0;
        }

        return Time.newInstance(hour, minute, 0, 0);
    }

    public class CCBankTransactionsWrapper {
        public List<CCBankTransactionWrapper> bankTransactions { get; set; }
    }

    public class CCBankTransactionWrapper {
        public String referenceorderid;
        public String transactiondateandtime;
        public String terminalid;
        public String modeofpayment;
        public String scheme;
        public String amountcurrency;
        public String amount;
        public String tags;
        public String transactiontype;
        public String status;
        public String refundcurrency;
        public String refundamount;
        public String netcurrency;
        public String netamount;
        public String batchnumber;
        public String payoutid;
        public String receiptmethodname;
        public String store;
        public String exchangerate;
        public String originalamountcurrency;
        public String originalamount;
        public String commission;
        public String vat;
        public String approvalcode;
        public String maskedcardnumber;
        public String cardclass;
        public String cardsegment;
        public String cardorigin;
        public String settlementbankreceiptmethodname;
    }
}