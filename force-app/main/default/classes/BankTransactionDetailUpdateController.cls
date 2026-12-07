public with sharing class BankTransactionDetailUpdateController {

    public class CustomException extends Exception {}
    private static final String MT940_CHEQUE_TRANSACTION = 'MT940ChequeTransaction';
    private static final String CHEQUE_TRX_TYPE = 'CHK';

    // ── Wrapper: outer container deserialized from JSON ──
    public class bankTransactionsWrapper {
        public List<bankTransactionWrapper> bankTransactions { get; set; }
    }

    // ── Wrapper: one row from the CSV file ──
    public class bankTransactionWrapper {
        public String addendatxt;              // PDC: Description
        public String amount;                  // PDC: PaymentAmount
        public String bankaccount;
        public String bankName;
        public String bankaccountnumber;
        public String banktransactiondate;
        public String brsuploadedby;
        public String creationdate;
        public String currencyvalue;
        public String customerbankname;        // PDC: CustomerBankName
        public String customername;
        public String customerreference;
        public String flowindicator;
        public String fundtransfercode;        // PDC: CheckNumber
        public String linenumber;
        public String oraclinumber;
        public String paymentreference;
        public String reconstatus;
        public String reconciliationdate;
        public String statementheaderid;
        public String statementlineid;
        public String statementnumber;
        public String transactiontype;
        public String valuedate;               // PDC: MaturityDate
        public String reconciliationReference;
        public String TRXTYPE;
        public String CURRENCYCODE;            // PDC: CurrencyType
        public String EXCHANGERATE;            // PDC: ExchangeRate

        // ── NEW FIELDS from PDC Upload ──
        // public String sbNumber;             // PDC: SBNumber → requires SOQL lookup, kept commented
        public String thirdPartyCheque;        // PDC: TRX TYPE → CSV column: 'Third Party Cheque'
        public String thirdPartyCustomerName;  // PDC: ThirdPartyCustomerName → CSV column: 'Third Party Customer Name'
        public String payAgainst;              // PDC: PayAgainst → CSV column: 'Pay Against'
        // public String collectionType;       // PDC: CollectionType → Receipt_Category__c (currently hardcoded to 'Installment')
        // public String exchangeRateType;     // PDC: ExchangeRateType → Exchange_Rate_Type__c (currently hardcoded to 'User')
        // public String chequeType;           // PDC: ChequeType → Cheque_Type__c (currently hardcoded to 'CDC')
    }

    // ── Maps CSV wrapper fields to Bank_Transaction__c SObject fields ──
    public static Bank_Transaction__c mapFieldsForUpdate(bankTransactionWrapper wrapper) {
        Bank_Transaction__c bankTransaction = new Bank_Transaction__c();

        if (wrapper.addendatxt != '' && wrapper.addendatxt != null) {
            bankTransaction.ADDENDA_TXT__c = wrapper.addendatxt;             // PDC: Description
        }
        if (wrapper.amount != '' && wrapper.amount != null) {
            bankTransaction.Amount__c = Decimal.valueOf(wrapper.amount);     // PDC: PaymentAmount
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
            String modifiedDate = wrapper.banktransactiondate.contains('/') ? wrapper.banktransactiondate.replace('/', '-') : wrapper.banktransactiondate;
            if (modifiedDate.contains('-') && modifiedDate.indexOf('-') == 2) {
                List<String> endDateValues = modifiedDate.split('-');
                String formattedEndDate = endDateValues[2] + '-' + endDateValues[1] + '-' + endDateValues[0];
                bankTransaction.Bank_Transaction_Date__c = Date.valueOf(formattedEndDate);
            } else if (modifiedDate.contains('-')) {
                bankTransaction.Bank_Transaction_Date__c = Date.valueOf(modifiedDate);
            }
        }
        if (wrapper.brsuploadedby != '' && wrapper.brsuploadedby != null) {
            bankTransaction.BRS_Uploaded_By__c = wrapper.brsuploadedby;
        }
        if (wrapper.creationdate != '' && wrapper.creationdate != null) {
            String modifiedDate = wrapper.creationdate.contains('/') ? wrapper.creationdate.replace('/', '-') : wrapper.creationdate;
            bankTransaction.Creation_Date__c = Date.valueOf(modifiedDate);
        }
        if (wrapper.currencyvalue != '' && wrapper.currencyvalue != null) {
            bankTransaction.Currency__c = wrapper.currencyvalue;
        }
        if (wrapper.customerbankname != '' && wrapper.customerbankname != null) {
            bankTransaction.Customer_Bank_Name__c = wrapper.customerbankname; // PDC: CustomerBankName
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
            bankTransaction.Fund_Transfer_Code__c = wrapper.fundtransfercode; // PDC: CheckNumber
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
            String modifiedDate = wrapper.reconciliationdate.contains('/') ? wrapper.reconciliationdate.replace('/', '-') : wrapper.reconciliationdate;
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
            String modifiedDate = wrapper.valuedate.contains('/') ? wrapper.valuedate.replace('/', '-') : wrapper.valuedate;
            bankTransaction.Value_Date__c = Date.valueOf(modifiedDate);       // PDC: MaturityDate
        }
        if (wrapper.TRXTYPE != '' && wrapper.TRXTYPE != null) {
            bankTransaction.TRX_TYPE__c = wrapper.TRXTYPE;
        }
        if (wrapper.CURRENCYCODE != '' && wrapper.CURRENCYCODE != null) {
            bankTransaction.CURRENCY_CODE__c = wrapper.CURRENCYCODE;          // PDC: CurrencyType
        }
        if (wrapper.EXCHANGERATE != '' && wrapper.EXCHANGERATE != null) {
            bankTransaction.EXCHANGE_RATE__c = Decimal.valueOf(wrapper.EXCHANGERATE); // PDC: ExchangeRate
        }

        // ── NEW FIELDS from PDC Upload ──
        // sbNumber requires a SOQL lookup to resolve Sales_Booking__c / Customer_Unit__c – kept commented
        // if (wrapper.sbNumber != '' && wrapper.sbNumber != null) {
        //     bankTransaction.SB_Number__c = wrapper.sbNumber;                 // PDC: SBNumber
        // }
        if (wrapper.thirdPartyCheque != '' && wrapper.thirdPartyCheque != null) {
            bankTransaction.Third_Party_Cheque__c = wrapper.thirdPartyCheque;  // PDC: ThirdPartyCheque | CSV column: 'Third Party Cheque'
        }
        if (wrapper.thirdPartyCustomerName != '' && wrapper.thirdPartyCustomerName != null) {
            bankTransaction.Third_Party_Customer_Name__c = wrapper.thirdPartyCustomerName; // PDC: ThirdPartyCustomerName | CSV column: 'Third Party Customer Name'
        }
        if (wrapper.payAgainst != '' && wrapper.payAgainst != null) {
            bankTransaction.Pay_Against__c = wrapper.payAgainst;               // PDC: PayAgainst | CSV column: 'Pay Against'
        }

        return bankTransaction;
    }

    private static Boolean shouldCreatePDC(String transactionType, Bank_Transaction__c bankTransaction) {
        return String.isNotBlank(transactionType)
            && bankTransaction != null
            && String.isNotBlank(bankTransaction.TRX_TYPE__c)
            && normalizeForComparison(transactionType).equalsIgnoreCase(MT940_CHEQUE_TRANSACTION)
            && bankTransaction.TRX_TYPE__c.trim().equalsIgnoreCase(CHEQUE_TRX_TYPE);
    }

    private static String normalizeForComparison(String value) {
        return String.isBlank(value) ? '' : value.replaceAll('[^a-zA-Z0-9]', '');
    }

    private static String getPDCMatchKey(String chequeNumber, Date chequeDate) {
        return chequeNumber + '|' + String.valueOf(chequeDate);
    }

    private static PDC__c findExistingPDC(Bank_Transaction__c bankTransaction, Map<String, List<PDC__c>> existingPDCsByChequeAndDate) {
        String matchKey = getPDCMatchKey(bankTransaction.Fund_Transfer_Code__c, bankTransaction.Value_Date__c);
        if (!existingPDCsByChequeAndDate.containsKey(matchKey)) {
            return null;
        }

        for (PDC__c pdc : existingPDCsByChequeAndDate.get(matchKey)) {
            if (pdc.Cheque_Amount__c == bankTransaction.Amount__c) {
                return pdc;
            }
        }
        return null;
    }

    private static PDC__c mapPDCFromBankTransaction(Bank_Transaction__c bankTransaction, User currentUser) {
        PDC__c pdc = new PDC__c();
        pdc.Bank_Transaction__c = bankTransaction.Id;
        pdc.Cheque__c = bankTransaction.Fund_Transfer_Code__c;
        pdc.Cheque_Amount__c = bankTransaction.Amount__c;
        pdc.Cheque_Date__c = bankTransaction.Value_Date__c;
        pdc.Inventory_cheque_status__c = 'Collected';
        pdc.Bank_Name__c = bankTransaction.Bank_Name__c;
        pdc.Customer_Bank_Name__c = bankTransaction.Customer_Bank_Name__c;
        pdc.Third_Party_Cheque__c = bankTransaction.Third_Party_Cheque__c;
        pdc.Third_Party_Customer_Name__c = bankTransaction.Third_Party_Customer_Name__c;
        pdc.Pay_Against__c = bankTransaction.Pay_Against__c;
        pdc.Cheque_Type__c = 'PDC';

        if (currentUser.Cashier__c == true) {
            pdc.Inventory_cheque_status__c = 'Submitted to Cashier';
        } else if (currentUser.Finance_Team__c == true) {
            pdc.Inventory_cheque_status__c = 'Submitted to Finance';
        }

        return pdc;
    }

    // ── Response wrapper returned to LWC ──
    public class bankTransactionUpsertResponse {
        @AuraEnabled public Boolean isSuccess          { get; set; }
        @AuraEnabled public Integer noOfSuccessRecords  { get; set; }
        @AuraEnabled public Integer noOfFailedRecords   { get; set; }
        @AuraEnabled public Integer noOfSuccessfulRecords { get; set; }
        @AuraEnabled public String  apexError           { get; set; }
        @AuraEnabled public List<FailedRecordsWrapper> failedRecords { get; set; }
    }

    public class FailedRecordsWrapper {
        @AuraEnabled public String PaymentReference  { get; set; }
        @AuraEnabled public String unitCode          { get; set; }
        @AuraEnabled public String STATEMENT_LINE_ID { get; set; }
        @AuraEnabled public String amount            { get; set; }
        @AuraEnabled public String bankName          { get; set; }
        @AuraEnabled public String bankAccNumber     { get; set; }
        @AuraEnabled public List<String> errorFields { get; set; }
        @AuraEnabled public String errorMessage      { get; set; }
    }

    // ── Main AuraEnabled method: validates CSV rows and upserts Bank_Transaction__c records ──
    // NOTE: No Receipt creation in this class. Receipt logic lives in FinanceExcelFileUploadController.
    @AuraEnabled
    public static bankTransactionUpsertResponse upsertBankTransactions(String jsonData, String recordIds, String operation, String transactionType) {
        System.debug('jsonData...' + jsonData);
        List<String> errorMessages = new List<String>();
        Set<String> trxValues = new Set<String>{ 'CHK', 'EFT' };

        try {
            if (String.isBlank(transactionType)) {
                throw new CustomException('The transaction type is NULL. Please do a HARD REFRESH (Ctrl+Shift+R or Cmd+Shift+R) and try again!');
            }

            bankTransactionsWrapper wrapper = (bankTransactionsWrapper) JSON.deserialize(jsonData, bankTransactionsWrapper.class);
            List<Bank_Transaction__c> bankTransactionList = new List<Bank_Transaction__c>();
            List<Boolean> createPDCFlags = new List<Boolean>();
            Set<String> bankAccountNumbers = new Set<String>();

            // Validate bank account numbers against existing Receipt_Method__c records
            List<String> BankNoLst = new List<String>();
            for (Receipt_Method__c rm : [SELECT BankAccountNumber__c FROM Receipt_Method__c]) {
                BankNoLst.add(rm.BankAccountNumber__c);
            }

            Integer errCount = 0;
            Boolean skipFlg;
            Map<String, String> accountErrorMap = new Map<String, String>();

            for (Integer i = 0; i < wrapper.bankTransactions.size(); i++) {
                skipFlg = false;
                bankTransactionWrapper iw = wrapper.bankTransactions[i];
                Bank_Transaction__c bt = mapFieldsForUpdate(iw);

                // Stamp the transaction type from the dropdown onto every record
                if (String.isNotBlank(transactionType)) {
                    bt.Transaction_Type__c = transactionType;
                }
                if (bt.Bank_Account_Number__c != null) {
                    bankAccountNumbers.add(bt.Bank_Account_Number__c);
                }

                List<String> rowErrors = new List<String>();

                if (bt.Amount__c == null) {
                    rowErrors.add('Row ' + (i + 1) + ': Amount is required.');
                }
                if (bt.Bank_Account_Number__c == null) {
                    rowErrors.add('Row ' + (i + 1) + ': Bank Account Number is required.');
                }
                if (!BankNoLst.contains(bt.Bank_Account_Number__c)) {
                    accountErrorMap.put(bt.Bank_Account_Number__c, 'Provided bank account number does not exist.');
                    errCount += 1;
                    skipFlg = true;
                }
                if (bt.Bank_Name__c == null) {
                    rowErrors.add('Row ' + (i + 1) + ': Bank Name is required.');
                }
                if (bt.TRX_TYPE__c == null) {
                    rowErrors.add('Row ' + (i + 1) + ': TRX Type is required.');
                }
                if (String.isNotBlank(bt.TRX_TYPE__c) && !trxValues.contains(bt.TRX_TYPE__c)) {
                    rowErrors.add('Row ' + (i + 1) + ': TRX Type should be CHK or EFT.');
                }
                if (bt.CURRENCY_CODE__c == null) {
                    rowErrors.add('Row ' + (i + 1) + ': CURRENCY_CODE is required.');
                }
                if (bt.EXCHANGE_RATE__c == null) {
                    rowErrors.add('Row ' + (i + 1) + ': EXCHANGE_RATE is required.');
                }
                if (bt.Fund_Transfer_Code__c == null) {
                    rowErrors.add('Row ' + (i + 1) + ': FT Code cannot be null.');
                }
                // if (shouldCreatePDC(transactionType, bt) && bt.Value_Date__c == null) {
                //     rowErrors.add('Row ' + (i + 1) + ': Value Date is required to create PDC.');
                // }

                if (!rowErrors.isEmpty()) {
                    errorMessages.addAll(rowErrors);
                } else if (!skipFlg) {
                    bankTransactionList.add(bt);
                    createPDCFlags.add(shouldCreatePDC(transactionType, bt));
                }
            }

            System.debug('errCount>>' + errCount);

            if (!errorMessages.isEmpty()) {
                throw new CustomException(String.join(errorMessages, '\n'));
            }

            System.debug(bankTransactionList);
            Database.UpsertResult[] result = Database.Upsert(bankTransactionList, false);
            System.debug('result....' + result);

            bankTransactionUpsertResponse response = new bankTransactionUpsertResponse();
            response.isSuccess = false;
            response.noOfFailedRecords = errCount;
            response.noOfSuccessfulRecords = 0;
            response.failedRecords = new List<FailedRecordsWrapper>();
            List<PDC__c> pdcsToInsert = new List<PDC__c>();
            List<Integer> pdcSourceIndexes = new List<Integer>();
            Map<Id, PDC__c> pdcsToUpdateById = new Map<Id, PDC__c>();
            Map<Id, Integer> pdcUpdateSourceIndexesById = new Map<Id, Integer>();
            List<Integer> successfulPDCSourceIndexes = new List<Integer>();
            Set<String> pdcChequeNumbers = new Set<String>();
            Set<Decimal> pdcAmounts = new Set<Decimal>();
            Set<Date> pdcChequeDates = new Set<Date>();
            User currentUser = null;

            if (createPDCFlags.contains(true)) {
                currentUser = [
                    SELECT Id, Cashier__c, Finance_Team__c
                    FROM User
                    WHERE Id = :UserInfo.getUserId()
                    LIMIT 1
                ];
            }

            for (Integer i = 0; i < result.size(); i++) {
                if (result[i].getErrors().size() != 0) {
                    System.debug(result[i].getErrors());
                    response.isSuccess = (response.isSuccess == true) ? true : false;
                    FailedRecordsWrapper frw = new FailedRecordsWrapper();
                    frw.errorFields      = result[i].getErrors()[0].getFields();
                    frw.PaymentReference = bankTransactionList[i].Payment_Reference__c;
                    frw.errorMessage     = result[i].getErrors()[0].getMessage();
                    frw.STATEMENT_LINE_ID = bankTransactionList[i].Statement_Line_Id__c;
                    response.noOfFailedRecords += 1;
                    response.failedRecords.add(frw);
                } else {
                    response.noOfSuccessfulRecords += 1;
                    response.isSuccess = true;
                    bankTransactionList[i].Id = result[i].getId();

                    if (createPDCFlags[i] == true) {
                        successfulPDCSourceIndexes.add(i);
                        pdcChequeNumbers.add(bankTransactionList[i].Fund_Transfer_Code__c);
                        pdcAmounts.add(bankTransactionList[i].Amount__c);
                        pdcChequeDates.add(bankTransactionList[i].Value_Date__c);
                    }
                }
            }

            Map<String, List<PDC__c>> existingPDCsByChequeAndDate = new Map<String, List<PDC__c>>();
            if (!successfulPDCSourceIndexes.isEmpty()) {
                for (PDC__c existingPDC : [
                    SELECT Id, Cheque__c, Cheque_Amount__c, Cheque_Date__c, Bank_Transaction__c
                    FROM PDC__c
                    WHERE Cheque__c IN :pdcChequeNumbers
                    AND Cheque_Amount__c IN :pdcAmounts
                    AND Cheque_Date__c IN :pdcChequeDates
                ]) {
                    String matchKey = getPDCMatchKey(existingPDC.Cheque__c, existingPDC.Cheque_Date__c);
                    if (!existingPDCsByChequeAndDate.containsKey(matchKey)) {
                        existingPDCsByChequeAndDate.put(matchKey, new List<PDC__c>());
                    }
                    existingPDCsByChequeAndDate.get(matchKey).add(existingPDC);
                }

                for (Integer sourceIndex : successfulPDCSourceIndexes) {
                    Bank_Transaction__c bankTransaction = bankTransactionList[sourceIndex];
                    PDC__c existingPDC = findExistingPDC(bankTransaction, existingPDCsByChequeAndDate);

                    if (existingPDC != null) {
                        existingPDC.Bank_Transaction__c = bankTransaction.Id;
                        pdcsToUpdateById.put(existingPDC.Id, existingPDC);
                        pdcUpdateSourceIndexesById.put(existingPDC.Id, sourceIndex);
                    } else {
                        pdcsToInsert.add(mapPDCFromBankTransaction(bankTransaction, currentUser));
                        pdcSourceIndexes.add(sourceIndex);
                    }
                }
            }

            if (!pdcsToUpdateById.isEmpty()) {
                List<PDC__c> pdcsToUpdate = pdcsToUpdateById.values();
                Database.SaveResult[] pdcUpdateResults = Database.update(pdcsToUpdate, false);
                for (Integer i = 0; i < pdcUpdateResults.size(); i++) {
                    if (!pdcUpdateResults[i].isSuccess()) {
                        Database.Error pdcError = pdcUpdateResults[i].getErrors()[0];
                        Integer sourceIndex = pdcUpdateSourceIndexesById.get(pdcsToUpdate[i].Id);
                        FailedRecordsWrapper frw = new FailedRecordsWrapper();
                        frw.errorFields = pdcError.getFields();
                        frw.PaymentReference = bankTransactionList[sourceIndex].Payment_Reference__c;
                        frw.errorMessage = 'Bank Transaction created, but existing PDC link failed: ' + pdcError.getMessage();
                        frw.STATEMENT_LINE_ID = bankTransactionList[sourceIndex].Fund_Transfer_Code__c;
                        response.noOfFailedRecords += 1;
                        response.failedRecords.add(frw);
                        response.isSuccess = false;
                    }
                }
            }

            if (!pdcsToInsert.isEmpty()) {
                Database.SaveResult[] pdcResults = Database.insert(pdcsToInsert, false);
                for (Integer i = 0; i < pdcResults.size(); i++) {
                    if (!pdcResults[i].isSuccess()) {
                        Database.Error pdcError = pdcResults[i].getErrors()[0];
                        Integer sourceIndex = pdcSourceIndexes[i];
                        FailedRecordsWrapper frw = new FailedRecordsWrapper();
                        frw.errorFields = pdcError.getFields();
                        frw.PaymentReference = bankTransactionList[sourceIndex].Payment_Reference__c;
                        frw.errorMessage = 'Bank Transaction created, but PDC creation failed: ' + pdcError.getMessage();
                        frw.STATEMENT_LINE_ID = bankTransactionList[sourceIndex].Fund_Transfer_Code__c;
                        response.noOfFailedRecords += 1;
                        response.failedRecords.add(frw);
                        response.isSuccess = false;
                    }
                }
            }

            System.debug('response.noOfFailedRecords>>' + response.noOfFailedRecords);
            System.debug('response>>' + response);
            return response;

        } catch (Exception e) {
            System.debug('INSIDE CATCH PART');
            System.debug('Exception Type: ' + e.getTypeName());
            System.debug('Exception: ' + e.getMessage());
            System.debug('Line Number: ' + e.getLineNumber());
            bankTransactionUpsertResponse response = new bankTransactionUpsertResponse();
            response.isSuccess = false;
            response.apexError = e.getMessage();
            return response;
        }
    }

    // ── Helper: returns column → apex variable name map from metadata (used by LWC) ──
    @AuraEnabled
    public static Map<String, String> getFieldName(String columns) {
        System.debug('k' + columns);
        Map<String, String> response = new Map<String, String>();
        List<String> columnNames = columns.replace('[', '').replace(']', '').replace('"', '\'').split(',');
        System.debug(columnNames);

        List<Inventory_Upload_Metadata__mdt> metadata = [
            SELECT MasterLabel, QualifiedApiName, Apex_Variable_Name__c, Field_Label__c
            FROM Inventory_Upload_Metadata__mdt
            WHERE Object_Api_Name__c = 'Inventory__c'
        ];

        if (metadata.size() > 0) {
            for (Inventory_Upload_Metadata__mdt mdt : metadata) {
                response.put(mdt.Field_Label__c, mdt.Apex_Variable_Name__c);
            }
            return response;
        } else {
            return new Map<String, String>{ 'Error' => 'Error in response' };
        }
    }
}