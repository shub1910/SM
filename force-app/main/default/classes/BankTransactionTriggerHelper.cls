/**
* @Name : BankTransactionTriggerHelper
* @Description : Helper class for bank transaction functionality.
*                This class processes SObject records when bank transactions are inserted or updated,
*                and creates receipts for EFT transactions and links PDCs for cheque transactions.
* @Author : Akshay Khairnar
* @Last Modified By : Akshay Khairnar
* @Last Modified On : 28 May, 2026.
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | 11 May, 2026 | Akshay Khairnar | Initial Version
* 2.0 | 28 May, 2026 | Akshay Khairnar | Added DDS Merchant Statement support — DDS creation on BT insert
**/
public without sharing class BankTransactionTriggerHelper {
    private static final String MT940_BANK_TRANSACTION = 'MT940-Bank Transaction';
    private static final String MT940_CHEQUE_TRANSACTION = 'MT940 Cheque Transaction';
    private static final String MT940_TRANSACTION = 'MT940 Transactions';
    // Added by Akshay — DDS Merchant Statement transaction type constant
    private static final String DDS_MERCHANT_STATEMENT = 'DDS Merchant Statement';
    private static final String EFT_TRX_TYPE = 'EFT';
    private static final String CHK_TRX_TYPE = 'CHK';
    private static final String NCHK_TRX_TYPE = 'NCHK';
    private static final String CREDIT_FLOW = 'CRDT';
    private static final String DEBIT_FLOW = 'DBIT';
    private static final String MODE_BANK_TRANSFER = 'Bank Transfer';
    private static final String MODE_CHEQUE_DEPOSIT = 'Cheque Deposit';
    private static final String MODE_DDS = 'DDS';
    private static final String PDC_STATUS_CLEARED_POSTED = 'Cleared and Posted';
    private static final String PDC_STATUS_CLEARED_BOUNCED = 'Cleared and Bounced';
    private static final Set<String> CHEQUE_TRX_TYPES = new Set<String>{CHK_TRX_TYPE, NCHK_TRX_TYPE};
        
        // Entry point for Bank Transaction after-insert automation.
        public static void handleAfterInsert(List<Bank_Transaction__c> newList) {
            if (newList == null || newList.isEmpty()) {
                return;
            }
            
            createReceiptsForEftTransactions(newList);
            linkPdcsForChequeTransactions(newList);
            handleBounceReversals(newList);
            processDdsTransactions(newList);
            BankTransactionController.createReceiptsForCCBT(newList);
        }
    
    // Creates unidentified Receipts for MT940 bank transactions with EFT TRX type.
    private static void createReceiptsForEftTransactions(List<Bank_Transaction__c> newList) {
        List<Bank_Transaction__c> receiptSourceTransactions = new List<Bank_Transaction__c>();
        Set<String> bankAccountNumbers = new Set<String>();
        Set<Id> bankTransactionIds = new Set<Id>();
        
        for (Bank_Transaction__c transactionRec : newList) {
            if (isBankTransferMT940Transaction(transactionRec)) {
                receiptSourceTransactions.add(transactionRec);
                bankTransactionIds.add(transactionRec.Id);
                if (String.isNotBlank(transactionRec.Bank_Account_Number__c)) {
                    bankAccountNumbers.add(transactionRec.Bank_Account_Number__c);
                }
            }
        }
        
        if (receiptSourceTransactions.isEmpty() || bankAccountNumbers.isEmpty()) {
            return;
        }
        
        Set<Id> bankTransactionsWithReceipts = new Set<Id>();
        for (Receipt__c receipt : [
            SELECT Id, Bank_Transaction__c
            FROM Receipt__c
            WHERE Bank_Transaction__c IN :bankTransactionIds and Bank_Transaction__r.TRX_TYPE__c=:EFT_TRX_TYPE 
        ]) {
            bankTransactionsWithReceipts.add(receipt.Bank_Transaction__c);
        }
        
        Set<Decimal> bankAccountDecimals = new Set<Decimal>();
        for (String acc : bankAccountNumbers) {
            if (String.isNotBlank(acc)) {
                try {
                    bankAccountDecimals.add(Decimal.valueOf(acc));
                } catch (Exception e) {}
            }
        }
        
        Map<String, Receipt_Method__c> receiptMethodMap = new Map<String, Receipt_Method__c>();
        for (Receipt_Method__c receiptMethod : [
            SELECT Id, Name, BankAccount__r.Bank_Account_Number_Frm__c,Bank_Account_No_Zero_Prefix__c, Mode_Of_Payment__c, TRX_TYPE__c, Business_Unit__c
            FROM Receipt_Method__c
            WHERE Bank_Account_No_Zero_Prefix__c IN :bankAccountDecimals
            AND Mode_Of_Payment__c ='Bank Transfer' 
        ]) {
            
            
            if (receiptMethod.Bank_Account_No_Zero_Prefix__c != null ) {
                String accStr = String.valueOf(receiptMethod.Bank_Account_No_Zero_Prefix__c);
                receiptMethodMap.put(getReceiptMethodKey(accStr, receiptMethod.TRX_TYPE__c), receiptMethod);
            }
            
        }
        
        List<Receipt__c> receiptsToInsert = new List<Receipt__c>();
        for (Bank_Transaction__c transactionRec : receiptSourceTransactions) {
            if (bankTransactionsWithReceipts.contains(transactionRec.Id)) {
                continue;
            }
            
            String receiptMethodKey = getReceiptMethodKey(transactionRec.Bank_Account_Number__c, transactionRec.TRX_TYPE__c);
            /*   if (!receiptMethodMap.containsKey(receiptMethodKey)) {
System.debug('ReceiptMethod not found. Receipt not created for Bank Transaction: ' + transactionRec.Id);
continue;
}*/
            
            if(transactionRec.Transaction_Type__c == 'MT940 Transactions'){
                if (transactionRec.TRX_TYPE__c != null){
                    receiptsToInsert.add(mapReceiptFromBankTransaction(transactionRec, receiptMethodMap.get(receiptMethodKey)));
                }
            }
            else {
                receiptsToInsert.add(mapReceiptFromBankTransaction(transactionRec, receiptMethodMap.get(receiptMethodKey)));
            }
        }
        
        if (!receiptsToInsert.isEmpty()) {
            try {
                Database.SaveResult[] receiptResults = Database.insert(receiptsToInsert, false);
                logSaveResultErrors(receiptResults, 'Receipt creation failed');
            } catch (Exception e) {
                System.debug('Receipt creation failed: ' + e.getMessage());
            }
        }
    }
    
    // Links matching PDC records to cheque Bank Transactions and updates PDC collection/bounce status.
    private static void linkPdcsForChequeTransactions(List<Bank_Transaction__c> newList) {
        List<Bank_Transaction__c> pdcSourceTransactions = new List<Bank_Transaction__c>();
        Set<String> chequeNumbers = new Set<String>();
        Set<Decimal> chequeAmounts = new Set<Decimal>();
        Set<String> bankAccountNumbers = new Set<String>();
        
        for (Bank_Transaction__c transactionRec : newList) {
            if (isChequeBankTransaction(transactionRec)
                && transactionRec.Amount__c != null
                && String.isNotBlank(transactionRec.Bank_Account_Number__c)) {              
                    
                    if (String.isNotBlank(transactionRec.Chq_Number__c)) {					
						String chkStr= (transactionRec.Chq_Number__c).leftPad(6,'0');
                        chequeNumbers.add(chkStr);
                        pdcSourceTransactions.add(transactionRec);
                        chequeAmounts.add(normalizeAmount(transactionRec.Amount__c));
                        bankAccountNumbers.add(transactionRec.Bank_Account_Number__c);
                    }
                }
        }
        
        if (pdcSourceTransactions.isEmpty()) {
            return;
        }
        
        Set<Decimal> bankAccountDecimals = new Set<Decimal>();
        for (String acc : bankAccountNumbers) {
            if (String.isNotBlank(acc)) {
                try {
                    bankAccountDecimals.add(Decimal.valueOf(acc));
                } catch (Exception e) {}
            }
        }
        
        Map<String, PDC__c> pdcsByChequeAmountAndAccount = new Map<String, PDC__c>();
        for (PDC__c pdc : [
            SELECT Id, Cheque__c, Cheque_Amount__c, Bank_Transaction__c, Receipt__c,
            Inventory_cheque_status__c, Receipt__r.Receipt_Method__r.Bank_Account_No_Zero_Prefix__c
            FROM PDC__c
            WHERE Receipt__r.Oracle_Receipt_Status__c ='REMITTED'  and Deposit_Date__c != null 
            ANd Cheque__c IN :chequeNumbers
            AND Cheque_Amount__c IN :chequeAmounts
            AND Receipt__r.Receipt_Method__r.Bank_Account_No_Zero_Prefix__c IN :bankAccountDecimals
        ]) {
            if (pdc.Receipt__r != null && pdc.Receipt__r.Receipt_Method__r != null && pdc.Receipt__r.Receipt_Method__r.Bank_Account_No_Zero_Prefix__c != null) {
                String accStr = String.valueOf(pdc.Receipt__r.Receipt_Method__r.Bank_Account_No_Zero_Prefix__c);
                String key = getPdcKey(
                    pdc.Cheque__c,
                    pdc.Cheque_Amount__c,
                    accStr
                );
                if (!pdcsByChequeAmountAndAccount.containsKey(key)) {
                    pdcsByChequeAmountAndAccount.put(key, pdc);
                }
            }
        }
        
        Map<String, Bank_Transaction__c> creditTransactionByPdcKey = new Map<String, Bank_Transaction__c>();
        for (Bank_Transaction__c transactionRec : pdcSourceTransactions) {
            if (isCreditFlow(transactionRec.Flow_Indicator__c)) {
                if (String.isNotBlank(transactionRec.Chq_Number__c)) {
                    String key1 = getPdcKey(
                        transactionRec.Chq_Number__c,
                        transactionRec.Amount__c,
                        transactionRec.Bank_Account_Number__c
                    );
                    creditTransactionByPdcKey.put(key1, transactionRec);
                }
                
            } 
        }
        
        Map<Id, PDC__c> pdcsToUpdateById = new Map<Id, PDC__c>();
        Map<Id, Receipt__c> receiptsToUpdate = new Map<Id, Receipt__c>();
        
        for (String key : pdcsByChequeAmountAndAccount.keySet()) {
            PDC__c pdc = pdcsByChequeAmountAndAccount.get(key);
            Boolean shouldUpdate = false;
            
            if (creditTransactionByPdcKey.containsKey(key)) {
                pdc.Bank_Transaction__c = creditTransactionByPdcKey.get(key).Id;
                pdc.Inventory_cheque_status__c = PDC_STATUS_CLEARED_POSTED;
                pdc.GL_Date__c = creditTransactionByPdcKey.get(key).Value_Date__c;
              
                pdcsToUpdateById.put(pdc.Id, pdc);
                if (pdc.Receipt__c != null) {
                    receiptsToUpdate.put(pdc.Receipt__c, new Receipt__c(Id = pdc.Receipt__c,GL_Date__c=creditTransactionByPdcKey.get(key).Value_Date__c, Oracle_Receipt_Status__c = 'CLEARED'));
                }
            }
        }
        
        if (!pdcsToUpdateById.isEmpty()) {
            try {
                Database.SaveResult[] pdcResults = Database.update(pdcsToUpdateById.values(), false);
                logSaveResultErrors(pdcResults, 'PDC link failed');
            } catch (Exception e) {
                System.debug('PDC link failed: ' + e.getMessage());
            }
        }
        
        if (!receiptsToUpdate.isEmpty()) {
            try {
                update receiptsToUpdate.values();
            } catch (Exception e) {
                System.debug('Receipt update failed: ' + e.getMessage());
            }
        }
    }
    
    // Maps the Bank Transaction fields into the unidentified Receipt created for EFT uploads.
    private static Receipt__c mapReceiptFromBankTransaction(Bank_Transaction__c transactionRec, Receipt_Method__c receiptMethod) {
        Receipt__c newReceipt = new Receipt__c();
		if (transactionRec == null) return newReceipt;
		
        newReceipt.Bank_Transaction__c = transactionRec.Id;
        newReceipt.Approval_Status__c = 'Auto Approved';
        newReceipt.Bank_Account_Name__c = transactionRec.Bank_Account__c;
        newReceipt.Bank_Name__c = transactionRec.Customer_Bank_Name__c;
        newReceipt.Payment_Reference__c = transactionRec.Payment_Reference__c;
        newReceipt.Transaction_Number__c = transactionRec.Fund_Transfer_Code__c;
        
		
			
		if (isBankTransferMT940Transaction(transactionRec)){
			newReceipt.Mode_of_Payment__c = 'Bank Transfer';            
            newReceipt.Bank_Trxn__c = transactionRec.Fund_Transfer_Code__c;
            newReceipt.Bank_Transfer_Date__c = transactionRec.Value_Date__c;
			newReceipt.Unidentified__c = true;
			newReceipt.GL_Date_Unidentified__c = transactionRec.Value_Date__c;
		 
			
		}
		
		if (isChequeBankTransaction(transactionRec)){
			newReceipt.Mode_of_Payment__c = 'Cheque';
            newReceipt.Cheque__c = transactionRec.Chq_Number__c;
            newReceipt.Cheque_Type__c = 'CDC';
            newReceipt.Cheque_Date__c = transactionRec.Value_Date__c;
		}
			
        
        
		 
        newReceipt.Receipt_Amount_Number__c = transactionRec.Amount__c;
        newReceipt.Customer_Bank_Name__c = transactionRec.Customer_Bank_Name__c;
       
        newReceipt.Payment_ReferenceId__c = transactionRec.Payment_Reference__c != null ? transactionRec.Payment_Reference__c : transactionRec.Fund_Transfer_Code__c;
        newReceipt.BTs_Receipt__c = true;
        newReceipt.Sync_Unidentified_Receipt_to_Oracle__c = true;
        newReceipt.Receipt_Category__c = 'Installment';
        newReceipt.Currency__c = transactionRec.CURRENCY_CODE__c;
        newReceipt.Exchange_Rate__c = transactionRec.EXCHANGE_RATE__c;
        newReceipt.Exchange_Rate_Date__c = transactionRec.Value_Date__c;
        newReceipt.Exchange_Rate_Type__c = 'User';
        newReceipt.Oracle_Receipt_Status__c = 'CLEARED';
        newReceipt.Description__c = transactionRec.ADDENDA_TXT__c;
        if(receiptMethod!=null){
            newReceipt.Receipt_Method__c = receiptMethod.Id;
            newReceipt.Receipt_Method_Name__c = receiptMethod.Name;
            newReceipt.Operating_Unit__c = receiptMethod.Business_Unit__c;
            newReceipt.Mode_of_Payment__c = receiptMethod.Mode_Of_Payment__c;
        }
        
        return newReceipt;
    }
    
   
    // Identifies cheque transactions that should participate in PDC and bounce processing.
    // Covers: MT940 Cheque Transaction and MT940 Transactions with Cheque Deposit mode.
    private static Boolean isChequeBankTransaction(Bank_Transaction__c transactionRec) {
        if (transactionRec == null) return false;
         //return CHEQUE_TRX_TYPES.contains(normalizeTrxType(transactionRec.TRX_TYPE__c));
         
        if (transactionRec.Transaction_Type__c == MT940_CHEQUE_TRANSACTION
            && CHEQUE_TRX_TYPES.contains(normalizeTrxType(transactionRec.TRX_TYPE__c))) {
            return true;
        }
        if (transactionRec.Transaction_Type__c == MT940_TRANSACTION
            && transactionRec.TRX_TYPE__c == CHK_TRX_TYPE ) {
            return true;
        }
        return false;
    }
    
    // Identifies MT940 Transactions with Bank Transfer mode that need reversal matching.
    private static Boolean isBankTransferMT940Transaction(Bank_Transaction__c transactionRec) {
        if (transactionRec == null) return false;
        return transactionRec.TRX_TYPE__c == EFT_TRX_TYPE;
        
    }
    
    // Identifies MT940 Transactions with DDS mode.
    private static Boolean isDdsBankTransaction(Bank_Transaction__c transactionRec) {
        if (transactionRec == null) return false;            
        return transactionRec.Mode__c == MODE_DDS;
    }
    
    // Processes MT940 DDS transactions to link to DDS records and handle clears and bounces.
    private static void processDdsTransactions(List<Bank_Transaction__c> newList) {
        List<Bank_Transaction__c> ddsCreditTransactions = new List<Bank_Transaction__c>();
        List<Bank_Transaction__c> ddsDebitTransactions = new List<Bank_Transaction__c>();
        Set<String> paymentRefs = new Set<String>();
        Set<Decimal> amounts = new Set<Decimal>();
        Set<String> bankAccountNumbers = new Set<String>();
        
        for (Bank_Transaction__c transactionRec : newList) {
            if (isDdsBankTransaction(transactionRec) && hasReversalMatchingFields(transactionRec)) {
                if (isCreditFlow(transactionRec.Flow_Indicator__c)) {
                    ddsCreditTransactions.add(transactionRec);
                } else if (isDebitFlow(transactionRec.Flow_Indicator__c)) {
                    ddsDebitTransactions.add(transactionRec);
                }
                paymentRefs.add(transactionRec.Payment_Reference__c);
                amounts.add(normalizeAmount(transactionRec.Amount__c));
                bankAccountNumbers.add(transactionRec.Bank_Account_Number__c);
            }
        }
        
        if (ddsCreditTransactions.isEmpty() && ddsDebitTransactions.isEmpty()) return;
        
        // Fetch Unidentified Receipts generated by createReceiptsForEftTransactions
        Map<Id, Receipt__c> receiptByBtId = new Map<Id, Receipt__c>();
        if (!ddsCreditTransactions.isEmpty()) {
            for (Receipt__c receipt : [
                SELECT Id, Bank_Transaction__c 
                FROM Receipt__c 
                WHERE Bank_Transaction__c IN :ddsCreditTransactions
            ]) {
                receiptByBtId.put(receipt.Bank_Transaction__c, receipt);
            }
        }
        
        Map<String, DDS__c> ddsByRefAndAmount = new Map<String, DDS__c>();
        for (DDS__c dds : [
            SELECT Id, Payment_Reference_No__c, SBDDSPaymentRef__c, Claimed_Amount__c, Customer_Unit__c, Sales_Booking__c,
            Customer_Unit__r.Account__c,
            DDS_Status__c, Bank_Transaction__c
            FROM DDS__c
            WHERE SBDDSPaymentRef__c IN :paymentRefs
            AND Claimed_Amount__c IN :amounts
        ]) {
            String key = getDdsKey(dds.SBDDSPaymentRef__c, dds.Claimed_Amount__c);
            if (!ddsByRefAndAmount.containsKey(key)) {
                ddsByRefAndAmount.put(key, dds);
            }
        }
        
        Map<String, Bank_Transaction__c> creditTransactionByDdsKey = new Map<String, Bank_Transaction__c>();
        for (Bank_Transaction__c transactionRec : ddsCreditTransactions) {
            String key = getDdsKey(transactionRec.Payment_Reference__c, transactionRec.Amount__c);
            if (!creditTransactionByDdsKey.containsKey(key)) {
                creditTransactionByDdsKey.put(key, transactionRec);
            }
        }
        
        // We also need credit transactions for DBIT matching. Query existing if necessary.
        Map<String, Bank_Transaction__c> creditTransactionByReversalKey = new Map<String, Bank_Transaction__c>();
        if (!ddsDebitTransactions.isEmpty()) {
            // First load from the newly inserted ones
            for (Bank_Transaction__c bt : ddsCreditTransactions) {
                creditTransactionByReversalKey.put(getReversalKey(bt.Bank_Account_Number__c, bt.Amount__c, bt.Payment_Reference__c), bt);
            }
            // Then from DB
            for (Bank_Transaction__c creditTransaction : [
                SELECT Id, Statement_Line_Id__c, Bank_Account_Number__c, Amount__c, Payment_Reference__c,
                Flow_Indicator__c, Transaction_Type__c, TRX_TYPE__c, Mode__c
                FROM Bank_Transaction__c
                WHERE Bank_Account_Number__c IN :bankAccountNumbers
                AND Amount__c IN :amounts
                AND Payment_Reference__c IN :paymentRefs
                AND Flow_Indicator__c = :CREDIT_FLOW
                AND Transaction_Type__c = :MT940_TRANSACTION
                AND Mode__c = :MODE_DDS
            ]) {
                String reversalKey = getReversalKey(creditTransaction.Bank_Account_Number__c, creditTransaction.Amount__c, creditTransaction.Payment_Reference__c);
                if (!creditTransactionByReversalKey.containsKey(reversalKey)) {
                    creditTransactionByReversalKey.put(reversalKey, creditTransaction);
                }
            }
        }
        
        Map<Id, DDS__c> ddsToUpdateById = new Map<Id, DDS__c>();
        Map<Id, Receipt__c> receiptsToUpdate = new Map<Id, Receipt__c>();
        Map<Id, Bank_Transaction__c> bankTransactionsToUpdate = new Map<Id, Bank_Transaction__c>();
        
        // --- DDS Credits (Clearance) ---
        for (String key : ddsByRefAndAmount.keySet()) {
            DDS__c dds = ddsByRefAndAmount.get(key);
            if (creditTransactionByDdsKey.containsKey(key)) {
                Bank_Transaction__c bt = creditTransactionByDdsKey.get(key);
                dds.Bank_Transaction__c = bt.Id;
                dds.DDS_Status__c = 'Cleared';
                
                Receipt__c btReceipt = receiptByBtId.get(bt.Id);
                if (btReceipt != null) {
                    Receipt__c updateReceipt = new Receipt__c(Id = btReceipt.Id);
                    updateReceipt.Unidentified__c = false;
                    updateReceipt.Is_Converted_To_Identified__c = true;
                    
                    if (dds.Customer_Unit__c != null && dds.Customer_Unit__r.Account__c != null) {
                        updateReceipt.Sync_Receipt_to_Oracle__c = true;
                    } else {
                        updateReceipt.Customer_KYC_Due__c = true;
                    }
                    
                    updateReceipt.Oracle_Receipt_Status__c = 'CLEARED';
                    updateReceipt.Sales_Booking__c = dds.Sales_Booking__c;
                    updateReceipt.Customer_Unit__c = dds.Customer_Unit__c;
                    updateReceipt.DDS__c = dds.Id;
                    receiptsToUpdate.put(updateReceipt.Id, updateReceipt);
                }
                ddsToUpdateById.put(dds.Id, dds);
            }
        }
        
        // --- DDS Debits (Bounces) ---
        for (Bank_Transaction__c debitTransaction : ddsDebitTransactions) {
            String reversalKey = getReversalKey(debitTransaction.Bank_Account_Number__c, debitTransaction.Amount__c, debitTransaction.Payment_Reference__c);
            Bank_Transaction__c creditTransaction = creditTransactionByReversalKey.get(reversalKey);
            
            if (creditTransaction == null || creditTransaction.Id == debitTransaction.Id) continue;
            
            Bank_Transaction__c debitUpdate = new Bank_Transaction__c(
                Id = debitTransaction.Id,
                Reversal_Of__c = creditTransaction.Statement_Line_Id__c,
                BT_Lookup__c = creditTransaction.Id
            );
            bankTransactionsToUpdate.put(debitUpdate.Id, debitUpdate);
            
            Bank_Transaction__c creditUpdate = bankTransactionsToUpdate.containsKey(creditTransaction.Id)
                ? bankTransactionsToUpdate.get(creditTransaction.Id)
                : new Bank_Transaction__c(Id = creditTransaction.Id);
            creditUpdate.Reversed__c = true;
            bankTransactionsToUpdate.put(creditUpdate.Id, creditUpdate);
            
            // Fetch linked DDS and update to Bounced
            for (DDS__c dds : [SELECT Id, DDS_Status__c FROM DDS__c WHERE Bank_Transaction__c = :creditTransaction.Id]) {
                dds.DDS_Status__c = 'Bounced';
                ddsToUpdateById.put(dds.Id, dds);
            }
            
            // Also update the associated Receipt to Bounced
            for (Receipt__c receipt : [SELECT Id FROM Receipt__c WHERE Bank_Transaction__c = :creditTransaction.Id]) {
                receiptsToUpdate.put(receipt.Id, new Receipt__c(
                    Id = receipt.Id, 
                    Oracle_Receipt_Status__c = 'BOUNCED',
                    Is_Receipt_Reversed__c = true,
                    Sync_Receipt_Reversal_to_Oracle__c = true
                ));
            }
        }
        
        if (!bankTransactionsToUpdate.isEmpty()) {
            try {
                Database.SaveResult[] reversalResults = Database.update(bankTransactionsToUpdate.values(), false);
                logSaveResultErrors(reversalResults, 'Reversal BT update failed (DDS)');
            } catch (Exception e) {
                System.debug('Reversal BT update failed (DDS): ' + e.getMessage());
            }
        }
        if (!ddsToUpdateById.isEmpty()) {
            try {
                update ddsToUpdateById.values();
            } catch (Exception e) {
                System.debug('DDS update failed: ' + e.getMessage());
            }
        }
        if (!receiptsToUpdate.isEmpty()) {
            try {
                update receiptsToUpdate.values();
            } catch (Exception e) {
                System.debug('Receipt update failed (DDS): ' + e.getMessage());
            }
        }
    }
    
    // Unified reversal handler: matches DBIT bounce to CRDT for both Cheque and Bank Transfer modes.
    // For Cheque: updates PDC + PDC's Receipt Oracle status.
    // For Bank Transfer: updates Receipt Oracle status directly via BT -> Receipt relationship.
    private static void handleBounceReversals(List<Bank_Transaction__c> newList) {
        List<Bank_Transaction__c> chequeDebitTransactions = new List<Bank_Transaction__c>();
        List<Bank_Transaction__c> bankTransferDebitTransactions = new List<Bank_Transaction__c>();
        Set<String> bankAccountNumbers = new Set<String>();
        Set<Decimal> amounts = new Set<Decimal>();
        Set<String> reconciliationReferences = new Set<String>();
        Map<String, Bank_Transaction__c> chequeCreditByKey = new Map<String, Bank_Transaction__c>();
        Map<String, Bank_Transaction__c> bankTransferCreditByKey = new Map<String, Bank_Transaction__c>();
        
        for (Bank_Transaction__c transactionRec : newList) {
            Boolean isCheque = isChequeBankTransaction(transactionRec);
            Boolean isBankTransfer = isBankTransferMT940Transaction(transactionRec);
            
            if ((!isCheque && !isBankTransfer) ) {
                continue;
            }
            if (!hasReversalMatchingFields(transactionRec))
                continue;
            
            String reversalKey = getReversalKey(transactionRec.Bank_Account_Number__c, transactionRec.Amount__c, transactionRec.Payment_Reference__c);
            if (isCreditFlow(transactionRec.Flow_Indicator__c)) {
                if (isCheque && !chequeCreditByKey.containsKey(reversalKey)) {
                    chequeCreditByKey.put(reversalKey, transactionRec);
                } else if (isBankTransfer && !bankTransferCreditByKey.containsKey(reversalKey)) {
                    bankTransferCreditByKey.put(reversalKey, transactionRec);
                }
            } else if (isDebitFlow(transactionRec.Flow_Indicator__c)) {
                if (isCheque) chequeDebitTransactions.add(transactionRec);
                if (isBankTransfer) bankTransferDebitTransactions.add(transactionRec);
                bankAccountNumbers.add(transactionRec.Bank_Account_Number__c);
                amounts.add(normalizeAmount(transactionRec.Amount__c));
                reconciliationReferences.add(transactionRec.Payment_Reference__c);
            }
        }
        
        Boolean hasWork = !chequeDebitTransactions.isEmpty() || !bankTransferDebitTransactions.isEmpty();
        if (!hasWork) return;
        
        // Query existing CRDT BTs from DB (covers cases where CRDT was uploaded in a prior batch)
        for (Bank_Transaction__c creditTransaction : [
            SELECT Id, Statement_Line_Id__c, Bank_Account_Number__c, Amount__c, Payment_Reference__c,
            Flow_Indicator__c, Transaction_Type__c, TRX_TYPE__c, Mode__c,Chq_Number__c 
            FROM Bank_Transaction__c
            WHERE Bank_Account_Number__c IN :bankAccountNumbers
            AND Amount__c IN :amounts
            AND Payment_Reference__c IN :reconciliationReferences
            AND Flow_Indicator__c = :CREDIT_FLOW
            AND Reversed__c=false 
        ]) {
            String reversalKey = getReversalKey(creditTransaction.Bank_Account_Number__c, creditTransaction.Amount__c, creditTransaction.Payment_Reference__c);
            if (isChequeBankTransaction(creditTransaction) && !chequeCreditByKey.containsKey(reversalKey)) {
                chequeCreditByKey.put(reversalKey, creditTransaction);
            } else if (isBankTransferMT940Transaction(creditTransaction) && !bankTransferCreditByKey.containsKey(reversalKey)) {
                bankTransferCreditByKey.put(reversalKey, creditTransaction);
            }
        }
        
        List<PDC__c> pdcsToUpdate = new List<PDC__c>();
        Map<Id, Bank_Transaction__c> bankTransactionsToUpdate = new Map<Id, Bank_Transaction__c>();
        Map<Id, Receipt__c> receiptsToUpdate = new Map<Id, Receipt__c>();
        
        // --- Cheque Reversal ---
        
        /*------*/
        List<String> creditTransactionIdLst = new List<String>();
        Map<String,PDC__c> pdcMap = new Map<String,PDC__c>();
        Map<String,Receipt__c> recMap = new Map<String,Receipt__c>();
        
        for (Bank_Transaction__c debitTransaction : chequeDebitTransactions) {
            String reversalKey = getReversalKey(debitTransaction.Bank_Account_Number__c, debitTransaction.Amount__c, debitTransaction.Payment_Reference__c);
            Bank_Transaction__c creditTransaction = chequeCreditByKey.get(reversalKey);
            if(creditTransaction!=null)
                creditTransactionIdLst.add(creditTransaction.id);
        }
        
        for (PDC__c pdc : [SELECT Id, Inventory_cheque_status__c, Receipt__c, Bank_Transaction__r.id FROM PDC__c WHERE Bank_Transaction__c = :creditTransactionIdLst and Inventory_cheque_status__c != :PDC_STATUS_CLEARED_BOUNCED]) {
            pdcMap.put(pdc.Bank_Transaction__r.id,pdc);               
        }
        
        creditTransactionIdLst = new List<String>();
        
        for (Bank_Transaction__c debitTransaction : bankTransferDebitTransactions) {
            String reversalKey = getReversalKey(debitTransaction.Bank_Account_Number__c, debitTransaction.Amount__c, debitTransaction.Payment_Reference__c);
            Bank_Transaction__c creditTransaction = bankTransferCreditByKey.get(reversalKey);
            if(creditTransaction!=null)
                creditTransactionIdLst.add(creditTransaction.id);
        }
        
        for (Receipt__c rec : [SELECT Id,Bank_Transaction__r.id,Oracle_Receipt_Status__c FROM Receipt__c WHERE Bank_Transaction__c = :creditTransactionIdLst and Oracle_Receipt_Status__c!='REVERSED']) {
            recMap.put(rec.Bank_Transaction__r.id,rec);               
        }
        
        /*------*/
        
        
        
        
        for (Bank_Transaction__c debitTransaction : chequeDebitTransactions) {
            String reversalKey = getReversalKey(debitTransaction.Bank_Account_Number__c, debitTransaction.Amount__c, debitTransaction.Payment_Reference__c);
            Bank_Transaction__c creditTransaction = chequeCreditByKey.get(reversalKey);
            if (creditTransaction == null || creditTransaction.Id == debitTransaction.Id) continue;
            
            if(bankTransactionsToUpdate.containsKey(creditTransaction.Id)) continue;
            
            Bank_Transaction__c debitUpdate = new Bank_Transaction__c(
                Id = debitTransaction.Id,
                Reversal_Of__c = creditTransaction.Statement_Line_Id__c,
                BT_Lookup__c = creditTransaction.Id
            );
            bankTransactionsToUpdate.put(debitUpdate.Id, debitUpdate);
            
            creditTransaction.Reversed__c = true;
            creditTransaction.CHK_Bounce_Indicator__c = true;
            bankTransactionsToUpdate.put(creditTransaction.Id, creditTransaction);
            
            // Update PDC and PDC's Receipt
            if(pdcMap.size()>0 && pdcMap.containsKey(creditTransaction.Id)){
                PDC__c pdc =pdcMap.get(creditTransaction.Id);
                
                pdc.Inventory_cheque_status__c = PDC_STATUS_CLEARED_BOUNCED;
                pdcsToUpdate.add(pdc);
                if (pdc.Receipt__c != null) {
                    receiptsToUpdate.put(pdc.Receipt__c, new Receipt__c(
                        Id = pdc.Receipt__c, 
                        Oracle_Receipt_Status__c = 'BOUNCED',
                        Is_Receipt_Reversed__c = true,
                        Sync_Receipt_Reversal_to_Oracle__c = true
                    ));
                }
                
            }
            
            
        }
        
        // --- Bank Transfer Reversal ---
        for (Bank_Transaction__c debitTransaction : bankTransferDebitTransactions) {
            String reversalKey = getReversalKey(debitTransaction.Bank_Account_Number__c, debitTransaction.Amount__c, debitTransaction.Payment_Reference__c);
            Bank_Transaction__c creditTransaction = bankTransferCreditByKey.get(reversalKey);
            if (creditTransaction == null || creditTransaction.Id == debitTransaction.Id) continue;
            
            if(bankTransactionsToUpdate.containsKey(creditTransaction.Id)) continue;
            
            Bank_Transaction__c debitUpdate = new Bank_Transaction__c(
                Id = debitTransaction.Id,
                Reversal_Of__c = creditTransaction.Statement_Line_Id__c,
                BT_Lookup__c = creditTransaction.Id
            );
            bankTransactionsToUpdate.put(debitUpdate.Id, debitUpdate);
            
            creditTransaction.Reversed__c = true;
            bankTransactionsToUpdate.put(creditTransaction.Id, creditTransaction);
            
            // Update Receipt directly via BT -> Receipt (no PDC for Bank Transfer)
            if(recMap.size()>0 && recMap.containsKey(creditTransaction.Id)){
                Receipt__c receipt = recMap.get(creditTransaction.Id);
                receipt.Oracle_Receipt_Status__c='REVERSED';
                receiptsToUpdate.put(receipt.Id,receipt);
            }
        }
        
        if (!bankTransactionsToUpdate.isEmpty()) {
            try {
                Database.SaveResult[] reversalResults = Database.update(bankTransactionsToUpdate.values(), false);
                logSaveResultErrors(reversalResults, 'Reversal BT update failed');
            } catch (Exception e) {
                System.debug('Reversal BT update failed: ' + e.getMessage());
            }
        }
        if (!pdcsToUpdate.isEmpty()) {
            try {
                update pdcsToUpdate;
            } catch (Exception e) {
                System.debug('PDC reversal update failed: ' + e.getMessage());
            }
        }
        if (!receiptsToUpdate.isEmpty()) {
            try {
                update receiptsToUpdate.values();
            } catch (Exception e) {
                System.debug('Receipt reversal update failed: ' + e.getMessage());
            }
        }
    }
    
    
    
    // Ensures the transaction has all values needed to build the reversal matching key.
    private static Boolean hasReversalMatchingFields(Bank_Transaction__c transactionRec) {
        return String.isNotBlank(transactionRec.Bank_Account_Number__c)
            && transactionRec.Amount__c != null
            && String.isNotBlank(transactionRec.Payment_Reference__c)
            && String.isNotBlank(transactionRec.Flow_Indicator__c);
    }
    
    // Builds the DBIT-to-CRDT matching key from bank account, amount, and reconciliation reference.
    private static String getReversalKey(String bankAccountNumber, Decimal amount, String reconciliationReference) {
        return String.valueOf(bankAccountNumber).trim() + '|' + normalizeAmount(amount) + '|' + String.valueOf(reconciliationReference).trim();
    }
    
    // Checks whether the bank transaction flow indicator represents a credit transaction.
    private static Boolean isCreditFlow(String flowIndicator) {
        return normalizeFlowIndicator(flowIndicator) == CREDIT_FLOW;
    }
    
    // Checks whether the bank transaction flow indicator represents a debit/bounce transaction.
    private static Boolean isDebitFlow(String flowIndicator) {
        return normalizeFlowIndicator(flowIndicator) == DEBIT_FLOW;
    }
    
    // Normalizes flow values from the CSV before comparison.
    private static String normalizeFlowIndicator(String flowIndicator) {
        return String.isBlank(flowIndicator) ? '' : flowIndicator.trim().toUpperCase();
    }
    
    // Builds the Receipt Method lookup key using bank account number and TRX type.
    private static String getReceiptMethodKey(String bankAccountNumber, String trxType) {
        return String.valueOf(bankAccountNumber) + '|' + normalizeTrxType(trxType);
    }
    
    // Builds the PDC lookup key using cheque number, normalized amount, and receipt method bank account.
    private static String getPdcKey(String chequeNumber, Decimal chequeAmount, String bankAccountNumber) {
        String k1;
        chequeNumber=chequeNumber.leftPad(6,'0');
        k1= chequeNumber + '|' + normalizeAmount(chequeAmount) + '|' + String.valueOf(bankAccountNumber).trim();
        system.debug('chequeNumber>>'+chequeNumber);
        return  k1;
    }
    
    // Builds the DDS lookup key using reference and amount.
    private static String getDdsKey(String referenceNumber, Decimal amount) {
        return String.valueOf(referenceNumber).trim() + '|' + normalizeAmount(amount);
        
    }
    
    // Normalizes TRX type values from upload data and queried records.
    private static String normalizeTrxType(String trxType) {
        return String.isBlank(trxType) ? '' : trxType.trim().toUpperCase();
    }
    
    // Normalizes amount values.
    private static Decimal normalizeAmount(Decimal amount) {
        return amount;
    }
    
    // Logs partial DML failures without rolling back the Bank Transaction insert.
    private static void logSaveResultErrors(Database.SaveResult[] saveResults, String prefix) {
        for (Database.SaveResult saveResult : saveResults) {
            if (!saveResult.isSuccess() && !saveResult.getErrors().isEmpty()) {
                System.debug(prefix + ': ' + saveResult.getErrors()[0].getMessage());
            }
        }
    }
}