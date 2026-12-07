public with sharing class BankTransactionConvertController {
    private static final String CHK_TRX_TYPE = 'CHK';
    private static final String NCHK_TRX_TYPE = 'NCHK';
    private static final String MT940_CHEQUE_TRANSACTION = 'MT940 Cheque Transaction';
    private static final String MT940_TRANSACTION = 'MT940 Transactions';
    private static final String CREDIT_FLOW = 'CRDT';
    private static final String PDC_STATUS_CLEARED_POSTED = 'Cleared and Posted';
    private static final String PDC_MANUAL_SELECT_BLOCKED_STATUSES = 'PDC_Manual_Select_Blocked_Statuses';

    public class PdcCheckResult {
        @AuraEnabled public Boolean pdcExists { get; set; }
        @AuraEnabled public Id pdcId { get; set; }
        @AuraEnabled public String message { get; set; }
        @AuraEnabled public String chequeNumber { get; set; }
    }

    public class PdcCreateResult {
        @AuraEnabled public Id pdcId { get; set; }
        @AuraEnabled public Boolean created { get; set; }
        @AuraEnabled public String message { get; set; }
    }

    @AuraEnabled
    public static PdcCheckResult checkMatchingPdc(Id recordId) {
        try {
            Bank_Transaction__c bt = queryBankTransaction(recordId);
            bt.TRX_TYPE__c = CHK_TRX_TYPE;
            PDC__c pdc = findLinkedOrMatchingPdc(bt);

            PdcCheckResult result = new PdcCheckResult();
            result.pdcExists = pdc != null;
            result.pdcId = pdc != null ? pdc.Id : null;
            result.chequeNumber = bt.Chq_Number__c;
            result.message = result.pdcExists
                ? 'Matching PDC found.'
                : 'No matching PDC found. Select an existing PDC or create a new PDC.';
            return result;
        } catch (Exception e) {
            throw asHandledException(e);
        }
    }

    public static PdcCreateResult createPdcFromBankTransaction(Id recordId) {
        return createPdcFromBankTransaction(recordId, null);
    }

    @AuraEnabled
    public static PdcCreateResult createPdcFromBankTransaction(Id recordId, String chequeNumber) {
        try {
            Bank_Transaction__c bt = queryBankTransaction(recordId);
            bt.TRX_TYPE__c = CHK_TRX_TYPE;
            if (String.isNotBlank(chequeNumber)) {
                bt.Chq_Number__c = chequeNumber.trim();
            }

            if (!hasPdcSourceFields(bt)) {
                throw new AuraHandledException('Cheque number, amount, and bank account are required to create receipt.');
            }

            Receipt_Method__c receiptMethod = findChequeReceiptMethod(bt);
            if (receiptMethod == null) {
                throw new AuraHandledException('Matching cheque receipt method not found for bank account.');
            }

            update bt;

            // PDC creation.
            // User currentUser = [
            //     SELECT Id, Cashier__c, Finance_Team__c
            //     FROM User
            //     WHERE Id = :UserInfo.getUserId()
            //     LIMIT 1
            // ];
            // PDC__c pdc = mapUnlinkedPdcFromBankTransaction(bt, currentUser);
            // insert pdc;
            // createReceiptForPdc(bt, pdc);
            // linkSelectedPdc(recordId, pdc.Id);

            Receipt__c receipt = mapReceiptFromBankTransaction(bt);
            receipt.Receipt_Method__c = receiptMethod.Id;
            receipt.Receipt_Method_Name__c = receiptMethod.Name;
            receipt.Operating_Unit__c = receiptMethod.Business_Unit__c;
            receipt.Mode_Of_Payment__c = receiptMethod.Mode_Of_Payment__c;

            try {
                ReceiptTriggerHelper.skipPdcCreation = true;
                insert receipt;
            } finally {
                ReceiptTriggerHelper.skipPdcCreation = false;
            }

            return buildPdcCreateResult(
            //pdc.Id,
                null,
                true,
            // 'PDC and Receipt created, linked, and cleared successfully.'
                'Receipt created and linked to Bank Transaction successfully.'
            );
        } catch (Exception e) {
            throw asHandledException(e);
        }
    }

    public static void convertTransaction(Id recordId, String trxType, Boolean isDdsChecked) {
        convertTransaction(recordId, trxType, isDdsChecked, null);
    }

    @AuraEnabled
    public static void convertTransaction(Id recordId, String trxType, Boolean isDdsChecked, Id selectedPdcId) {
        try {
            Bank_Transaction__c bt = queryBankTransaction(recordId);

            bt.TRX_TYPE__c = trxType;
            if (isDdsChecked) {
                bt.Mode__c = 'DDS';
            }

            update bt;

            if (trxType == CHK_TRX_TYPE && selectedPdcId != null) {
                linkSelectedPdc(recordId, selectedPdcId);
            }

            Bank_Transaction__c updatedBt = queryBankTransaction(recordId);
            BankTransactionTriggerHelper.handleAfterInsert(new List<Bank_Transaction__c>{ updatedBt });
        } catch (Exception e) {
            throw asHandledException(e);
        }
    }

    private static Bank_Transaction__c queryBankTransaction(Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('Bank Transaction record Id is required.');
        }

        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Bank_Transaction__c.fields.getMap();
        String query = 'SELECT ' + String.join(new List<String>(fieldMap.keySet()), ',') + ' FROM Bank_Transaction__c WHERE Id = :recordId LIMIT 1';
        return Database.query(query);
    }

    private static PDC__c findLinkedOrMatchingPdc(Bank_Transaction__c bt) {
        List<PDC__c> linkedPdcs = [
            SELECT Id, Bank_Transaction__c, Receipt__c
            FROM PDC__c
            WHERE Bank_Transaction__c = :bt.Id
            LIMIT 1
        ];
        if (!linkedPdcs.isEmpty()) {
            return linkedPdcs[0];
        }

        if (!isChequeBankTransaction(bt)
            || !isCreditFlow(bt.Flow_Indicator__c)
            || bt.Amount__c == null
            || String.isBlank(bt.Bank_Account_Number__c)
            || String.isBlank(bt.Chq_Number__c)) {
            return null;
        }

        Decimal bankAccountNumber;
        try {
            bankAccountNumber = Decimal.valueOf(bt.Bank_Account_Number__c);
        } catch (Exception e) {
            return null;
        }

        String chequeNumber = bt.Chq_Number__c.leftPad(6, '0');
        Decimal chequeAmount = normalizeAmount(bt.Amount__c);
        List<PDC__c> matchingPdcs = [
            SELECT Id, Cheque__c, Cheque_Amount__c,
                   Receipt__r.Receipt_Method__r.Bank_Account_No_Zero_Prefix__c
            FROM PDC__c
            WHERE Receipt__r.Oracle_Receipt_Status__c = 'REMITTED'
            AND Deposit_Date__c != null
            AND Cheque__c = :chequeNumber
            AND Cheque_Amount__c = :chequeAmount
            AND Receipt__r.Receipt_Method__r.Bank_Account_No_Zero_Prefix__c = :bankAccountNumber
        ];

        String bankTransactionPdcKey = getPdcKey(bt.Chq_Number__c, bt.Amount__c, bt.Bank_Account_Number__c);
        for (PDC__c pdc : matchingPdcs) {
            if (pdc.Receipt__r == null
                || pdc.Receipt__r.Receipt_Method__r == null
                || pdc.Receipt__r.Receipt_Method__r.Bank_Account_No_Zero_Prefix__c == null) {
                continue;
            }

            String pdcAccountNumber = String.valueOf(pdc.Receipt__r.Receipt_Method__r.Bank_Account_No_Zero_Prefix__c);
            if (getPdcKey(pdc.Cheque__c, pdc.Cheque_Amount__c, pdcAccountNumber) == bankTransactionPdcKey) {
                return pdc;
            }
        }

        return null;
    }

    private static void linkSelectedPdc(Id bankTransactionId, Id selectedPdcId) {
        Bank_Transaction__c bt = queryBankTransaction(bankTransactionId);
        if (!hasPdcSourceFields(bt)) {
            throw new AuraHandledException('Only credit cheque transactions can be linked to PDC.');
        }

        PDC__c pdc = [
            SELECT Id, Receipt__c, Inventory_cheque_status__c, PDC_Receipt_status_mapping__c,
                   Receipt__r.Receipt_Method_Name__c
            FROM PDC__c
            WHERE Id = :selectedPdcId
            LIMIT 1
        ];

        validateSelectedPdcMatchesBankTransaction(pdc);

        pdc.Bank_Transaction__c = bt.Id;
        pdc.GL_Date__c = bt.Value_Date__c;
        update pdc;

        ConvertPDCToCDCController.UpdatedPDCWrapper pdcWrapper =
            new ConvertPDCToCDCController.UpdatedPDCWrapper();
        pdcWrapper.pdcId = pdc.Id;
        pdcWrapper.inventoryStatus = PDC_STATUS_CLEARED_POSTED;
        pdcWrapper.PDCReceiptStatusMapping = pdc.PDC_Receipt_status_mapping__c;
        pdcWrapper.remarks = bt.ADDENDA_TXT__c;
        pdcWrapper.bounceReason = '';
        pdcWrapper.OtherbounceReason = '';
        pdcWrapper.selectedGlDate = bt.Value_Date__c;

        ConvertPDCToCDCController.saveUpdatedPDCs(
            new List<ConvertPDCToCDCController.UpdatedPDCWrapper>{ pdcWrapper }
        );
    }

    // PDC creation helpers are parked because the Create PDC button now creates only a Receipt.
    // Keeping this block commented so the old PDC creation flow can be restored later if required.
    /*
    @TestVisible
    private static PDC__c mapUnlinkedPdcFromBankTransaction(Bank_Transaction__c bt, User currentUser) {
        PDC__c pdc = new PDC__c();
        pdc.Cheque__c = getChequeNumberForPdc(bt);
        pdc.Cheque_Amount__c = bt.Amount__c;
        pdc.Cheque_Date__c = bt.Value_Date__c;
        pdc.Deposit_Date__c = bt.Value_Date__c;
        pdc.Inventory_cheque_status__c = 'Collected';
        pdc.Bank_Name__c = bt.Bank_Name__c;
        pdc.Customer_Bank_Name__c = getValidPicklistValue(
            Schema.PDC__c.Customer_Bank_Name__c,
            bt.Customer_Bank_Name__c
        );
        pdc.Third_Party_Cheque__c = bt.Third_Party_Cheque__c;
        pdc.Third_Party_Customer_Name__c = bt.Third_Party_Customer_Name__c;
        pdc.Pay_Against__c = bt.Pay_Against__c;
        pdc.Remarks__c = bt.ADDENDA_TXT__c;
        pdc.Cheque_Type__c = 'PDC';

        if (currentUser.Cashier__c == true) {
            pdc.Inventory_cheque_status__c = 'Submitted to Cashier';
        } else if (currentUser.Finance_Team__c == true) {
            pdc.Inventory_cheque_status__c = 'Submitted to Finance';
        }

        return pdc;
    }

    @TestVisible
    private static void createReceiptForPdc(Bank_Transaction__c bt, PDC__c pdc) {
        Receipt__c receipt = mapReceiptFromBankTransactionForPdc(bt, pdc);
        Receipt_Method__c receiptMethod = findChequeReceiptMethod(bt);
        if (receiptMethod == null) {
            throw new AuraHandledException('Matching cheque receipt method not found for bank account.');
        }

        receipt.Receipt_Method__c = receiptMethod.Id;
        receipt.Receipt_Method_Name__c = receiptMethod.Name;
        receipt.Operating_Unit__c = receiptMethod.Business_Unit__c;

        try {
            ReceiptTriggerHelper.skipPdcCreation = true;
            insert receipt;
        } finally {
            ReceiptTriggerHelper.skipPdcCreation = false;
        }

        pdc.Receipt__c = receipt.Id;
        update pdc;
    }

    private static Receipt__c mapReceiptFromBankTransactionForPdc(Bank_Transaction__c bt, PDC__c pdc) {
        Receipt__c receipt = new Receipt__c();
        receipt.Receipt_Date__c = pdc.Cheque_Date__c;
        receipt.Mode_Of_Payment__c = 'Cheque';
        receipt.Cheque__c = pdc.Cheque__c;
        receipt.Cheque_Type__c = 'CDC';
        receipt.Currency__c = bt.CURRENCY_CODE__c;
        receipt.Receipt_Category__c = 'Installment';
        receipt.Exchange_Rate_Type__c = 'User';
        receipt.Exchange_Rate__c = bt.EXCHANGE_RATE__c;
        receipt.Receipt_Amount_Number__c = pdc.Cheque_Amount__c;
        receipt.Cheque_Date__c = pdc.Cheque_Date__c;
        receipt.Description__c = bt.ADDENDA_TXT__c;
        receipt.Remarks__c = bt.ADDENDA_TXT__c;
        receipt.Bank_Name__c = pdc.Bank_Name__c;
        receipt.Third_Party_Cheque__c = pdc.Third_Party_Cheque__c;
        receipt.Third_Party_Customer_Name__c = pdc.Third_Party_Customer_Name__c;
        receipt.Unidentified__c = true;
        receipt.Customer_Bank_Name__c = getValidPicklistValue(
            Schema.Receipt__c.Customer_Bank_Name__c,
            pdc.Customer_Bank_Name__c
        );
        receipt.Pay_Against__c = pdc.Pay_Against__c;
        receipt.Oracle_Receipt_Status__c = 'REMITTED';
        receipt.Approval_Status__c = 'Auto Approved';
        return receipt;
    }
    */

    private static Receipt__c mapReceiptFromBankTransaction(Bank_Transaction__c bt) {
        Receipt__c receipt = new Receipt__c();
        receipt.Bank_Transaction__c = bt.Id;
        receipt.Bank_Account_Name__c = bt.Bank_Account__c;
        receipt.Bank_Name__c = bt.Bank_Name__c;
        receipt.Payment_Reference__c = bt.Payment_Reference__c;
        receipt.Transaction_Number__c = bt.Fund_Transfer_Code__c;
        receipt.Cheque__c = getChequeNumberForPdc(bt);
        receipt.Cheque_Type__c = 'CDC';
        receipt.Currency__c = bt.CURRENCY_CODE__c;
        receipt.Receipt_Category__c = 'Installment';
        receipt.Exchange_Rate_Type__c = 'User';
        receipt.Exchange_Rate__c = bt.EXCHANGE_RATE__c;
        receipt.Cheque_Date__c = bt.Value_Date__c;
        receipt.Receipt_Date__c = bt.Value_Date__c;
        receipt.Receipt_Amount_Number__c = bt.Amount__c;
        receipt.Description__c = bt.ADDENDA_TXT__c;
        receipt.Remarks__c = bt.ADDENDA_TXT__c;
        receipt.Customer_Bank_Name__c = getValidPicklistValue(
            Schema.Receipt__c.Customer_Bank_Name__c,
            bt.Customer_Bank_Name__c
        );
        receipt.Unidentified__c = true;
        // Commented fields - These are not available in Prod for BT
        // receipt.Third_Party_Cheque__c = bt.Third_Party_Cheque__c;
        // receipt.Third_Party_Customer_Name__c = bt.Third_Party_Customer_Name__c;
        // receipt.Pay_Against__c = bt.Pay_Against__c;
        receipt.Payment_ReferenceId__c = bt.Payment_Reference__c != null
            ? bt.Payment_Reference__c
            : bt.Fund_Transfer_Code__c;
        receipt.BTs_Receipt__c = true;
        receipt.Sync_Unidentified_Receipt_to_Oracle__c = true;
        receipt.Exchange_Rate_Date__c = bt.Value_Date__c;
        receipt.Oracle_Receipt_Status__c = 'CLEARED';
        receipt.GL_Date__c = bt.Value_Date__c;
        receipt.Approval_Status__c = 'Auto Approved';
        return receipt;
    }

    private static Receipt_Method__c findChequeReceiptMethod(Bank_Transaction__c bt) {
        Decimal bankAccountNumber;
        try {
            bankAccountNumber = Decimal.valueOf(bt.Bank_Account_Number__c);
        } catch (Exception e) {
            return null;
        }

        List<Receipt_Method__c> receiptMethods = [
            SELECT Id, Name, Business_Unit__c, Mode_Of_Payment__c
            FROM Receipt_Method__c
            WHERE Bank_Account_No_Zero_Prefix__c = :bankAccountNumber
            AND Mode_Of_Payment__c IN ('Cheque', 'Check')
            LIMIT 1
        ];
        return receiptMethods.isEmpty() ? null : receiptMethods[0];
    }

    private static void validateSelectedPdcMatchesBankTransaction(PDC__c pdc) {
        if (getBlockedPdcStatuses().contains(pdc.Inventory_cheque_status__c)) {
            throw new AuraHandledException('Selected PDC is already cleared or bounced.');
        }

        if (pdc.Receipt__c == null
            || pdc.Receipt__r == null
            || String.isBlank(pdc.Receipt__r.Receipt_Method_Name__c)) {
            throw new AuraHandledException('Selected PDC does not have a Receipt Method Name.');
        }

        if (String.isBlank(pdc.PDC_Receipt_status_mapping__c)) {
            throw new AuraHandledException('Selected PDC does not have receipt status mapping.');
        }
    }

    private static Set<String> getBlockedPdcStatuses() {
        Set<String> statuses = new Set<String>();
        AppSetting__mdt setting = AppSetting__mdt.getInstance(PDC_MANUAL_SELECT_BLOCKED_STATUSES);
        if (setting != null && String.isNotBlank(setting.Long_Text_Area_Value__c)) {
            for (String statusValue : setting.Long_Text_Area_Value__c.split(',')) {
                if (String.isNotBlank(statusValue)) {
                    statuses.add(statusValue.trim());
                }
            }
        }

        return statuses;
    }

    private static AuraHandledException asHandledException(Exception e) {
        if (e instanceof AuraHandledException) {
            return (AuraHandledException)e;
        }
        return new AuraHandledException(e.getMessage());
    }

    private static PdcCreateResult buildPdcCreateResult(Id pdcId, Boolean created, String message) {
        PdcCreateResult result = new PdcCreateResult();
        result.pdcId = pdcId;
        result.created = created;
        result.message = message;
        return result;
    }

    private static Boolean isChequeBankTransaction(Bank_Transaction__c bt) {
        if (bt == null) return false;
        if (bt.Transaction_Type__c == MT940_CHEQUE_TRANSACTION
            && new Set<String>{ CHK_TRX_TYPE, NCHK_TRX_TYPE }.contains(normalizeTrxType(bt.TRX_TYPE__c))) {
            return true;
        }
        return bt.Transaction_Type__c == MT940_TRANSACTION && bt.TRX_TYPE__c == CHK_TRX_TYPE;
    }

    private static String getChequeNumberForPdc(Bank_Transaction__c bt) {
        if (bt == null || String.isBlank(bt.Chq_Number__c)) {
            return null;
        }
        return bt.Chq_Number__c.leftPad(6, '0');
    }

    private static String normalizeTrxType(String trxType) {
        return String.isBlank(trxType) ? '' : trxType.trim().toUpperCase();
    }

    private static Boolean isCreditFlow(String flowIndicator) {
        return normalizeFlowIndicator(flowIndicator) == CREDIT_FLOW;
    }

    private static String normalizeFlowIndicator(String flowIndicator) {
        return String.isBlank(flowIndicator) ? '' : flowIndicator.trim().toUpperCase();
    }

    private static String getPdcKey(String chequeNumber, Decimal chequeAmount, String bankAccountNumber) {
        String paddedChequeNumber = String.valueOf(chequeNumber).leftPad(6, '0');
        return paddedChequeNumber + '|' + normalizeAmount(chequeAmount) + '|' + String.valueOf(bankAccountNumber).trim();
    }

    private static Decimal normalizeAmount(Decimal amount) {
        return amount;
    }

    private static String getValidPicklistValue(Schema.SObjectField fieldToken, String value) {
        if (String.isBlank(value)) {
            return null;
        }

        for (Schema.PicklistEntry entry : fieldToken.getDescribe().getPicklistValues()) {
            if (entry.isActive() && entry.getValue() == value) {
                return value;
            }
        }

        return null;
    }

    private static Boolean hasPdcSourceFields(Bank_Transaction__c bt) {
        return isChequeBankTransaction(bt)
            && isCreditFlow(bt.Flow_Indicator__c)
            && bt.Amount__c != null
            && String.isNotBlank(bt.Bank_Account_Number__c)
            && String.isNotBlank(bt.Chq_Number__c);
    }
}