global class OracleResyncBatch implements Database.Batchable<SObject>, Database.AllowsCallouts, Schedulable {

    global static final String TYPE_TRANSACTION = 'Transaction';
    global static final String TYPE_RECEIPT = 'Receipt';
    global static final String TYPE_CREDIT_MEMO = 'CreditMemo';
    global static final String TYPE_DEBIT_MEMO = 'DebitMemo';
    global static final String TYPE_INVOICE = 'Invoice';
    global static List<GL_Period_Master__c> openMasterPeriodDateList = [Select id,PeriodStartDate__c,PeriodEndDate__c,Module__c 
                                                          From GL_Period_Master__c 
                                                          Where Status__c = 'Open' AND Module__c = 'GL' 
                                                          Order by PeriodStartDate__c asc];
                                                          
    global static final Date openPeriodDate = Date.valueOf(openMasterPeriodDateList[0].PeriodStartDate__c);
    private String batchType;
    private Boolean finishChainingEnabled;
    private List<Id> recordIds;

     // Constructor without specific record IDs — processes all eligible records
    global OracleResyncBatch(String batchType, Boolean finishChainingEnabled) {
        this.batchType = batchType;
        this.finishChainingEnabled = finishChainingEnabled;
        this.recordIds = null;
    }

    // Constructor with specific record IDs — processes only those records
    global OracleResyncBatch(String batchType, Boolean finishChainingEnabled, List<Id> recordIds) {
        this.batchType = batchType;
        this.finishChainingEnabled = finishChainingEnabled;
        this.recordIds = (recordIds != null && !recordIds.isEmpty()) ? recordIds : null;
    }

    global Database.QueryLocator start(Database.BatchableContext bc) {
        String idFilter = (recordIds != null && !recordIds.isEmpty()) ? ' AND Id IN :recordIds ' : '';

        if (batchType == TYPE_TRANSACTION) {
            return Database.getQueryLocator(
                'SELECT Id, Receipt__c, Credit_Memo__c, IsMigrated__c, ' +
                '       Invoice_Item__c, Debit_Memo__c, ' +
                '       Amount_Number__c, Sync_Transaction_to_Oracle__c, ' +
                '       OIC_Paas_Id__c,Oracle_Payment_Status__c  ' +
                'FROM Transaction__c ' +
                'WHERE Sync_Transaction_to_Oracle__c = true ' +
                'AND IsMigrated__c = false ' +
                'AND (OIC_Paas_Id__c = NULL OR (Oracle_Payment_Status__c = \'Failed\' AND OIC_Paas_Id__c != NULL)) ' +
                'AND GL_Date__c >= :openPeriodDate ' +
                idFilter
            );
        }

        if (batchType == TYPE_RECEIPT) {
           return Database.getQueryLocator(
                'SELECT Id, Cheque_Type__c, Is_Migrated__c, ' +
                '       Sync_Receipt_to_Oracle__c, Sync_Unidentified_Receipt_to_Oracle__c, ' +
                '       Unidentified__c, Customer_KYC_Due__c, ' +
                '       OIC_Paas_Id__c, UnIdentifed_OIC_Paas_Id__c, ' +
                '       Is_Receipt_Reversed__c, Sync_Receipt_Reversal_to_Oracle__c, ' +
                '       Receipt_Reversal_OIC_Paas_Id__c ' +
                'FROM Receipt__c ' +
                'WHERE (Cheque_Type__c = NULL OR Cheque_Type__c != \'PDC\') ' +
                '    AND Is_Migrated__c = false ' +
                '    AND Receipt_Amount_Project_Currency__c > 0 ' +
                '    AND ( ' +
                '        ( ' +
                '            Sync_Receipt_to_Oracle__c = true ' +
                '            AND OIC_Paas_Id__c = NULL ' +
                '            AND GL_Date__c >= :openPeriodDate ' +
                '        ) ' +
                '        OR ' +
                '        ( ' +
                '            Sync_Unidentified_Receipt_to_Oracle__c = true ' +
                '            AND UnIdentifed_OIC_Paas_Id__c = NULL ' +
                '            AND GL_Date_Unidentified__c >= :openPeriodDate ' +
                '        ) ' +
                '        OR ' +
                '        ( ' +
                '            Sync_Receipt_Reversal_to_Oracle__c = true ' +
                '            AND Receipt_Reversal_OIC_Paas_Id__c = NULL ' +
                '            AND Reversal_GL_Date__c >= :openPeriodDate ' +
                '        ) ' +
                '    ) ' +
                idFilter);
        }

        if (batchType == TYPE_CREDIT_MEMO) {
            return Database.getQueryLocator(
                'SELECT Id, Synch_Credit_Memo_to_Oracle__c, ' +
                '       Sync_Cancellation_To_Oracle__c, ' +
                '       OIC_Paas_Id__c, OIC_Reversal_Paas_Id__c ' +
                'FROM Credit_Memo__c ' +
                'WHERE ( ' +
                '    ( ' +
                '        Synch_Credit_Memo_to_Oracle__c = true ' +
                '        AND OIC_Paas_Id__c = NULL ' +
                '    ) ' +
                '    OR ( ' +
                '        Sync_Cancellation_To_Oracle__c = true ' +
                '        AND OIC_Reversal_Paas_Id__c = NULL ' +
                '    ) ' +
                ') ' +
                'AND GL_Date__c >= :openPeriodDate ' +
                'AND Credit_Amount_Number__c > 0 ' +
                'AND Is_Migrated__c = false ' +
                idFilter
            );
        }

        if (batchType == TYPE_DEBIT_MEMO) {
            return Database.getQueryLocator(
                'SELECT Id, Synch_Debit_Memo_to_Oracle__c, ' +
                '       Sync_Cancellation_To_Oracle__c, ' +
                '       Debit_Memo_Category__c, Is_Migrated__c, ' +
                '       OIC_Paas_Id__c, OIC_Reversal_Paas_Id__c ' +
                'FROM Debit_Memo__c ' +
                'WHERE Debit_Memo_Category__c = \'Actual\' ' +
                'AND ( ' +
                '    ( ' +
                '        Synch_Debit_Memo_to_Oracle__c = true ' +
                '        AND OIC_Paas_Id__c = NULL ' +
                '    ) ' +
                '    OR ' +
                '    ( ' +
                '        Sync_Cancellation_To_Oracle__c = true ' +
                '        AND OIC_Reversal_Paas_Id__c = NULL ' +
                '    ) ' +
                ') ' +
                'AND GL_Date__c >= :openPeriodDate ' +
                'AND Debit_Amount_Number__c > 0 ' +
                'AND Is_Migrated__c = false ' +
                idFilter
                
            );
        }

        if (batchType == TYPE_INVOICE) {
            return Database.getQueryLocator(
                'SELECT Id, Invoice_Category__c, Due_Amount__c, ' +
                '       Oracle_Invoice__c, Sync_Invoice_to_Oracle__c, ' +
                '       OIC_Paas_Id__c, Is_Migrated__c, ' +
                '       Transaction_Type__c, Customer_Unit__r.Account__r.Account_Number__c ' +
                'FROM Invoice__c ' +
                'WHERE OIC_Paas_Id__c = NULL ' +
                'AND Invoice_Status__c NOT IN (\'Canceled\',\'Reversed\') ' +
                'AND Invoice_Category__c = \'Actual\' ' +
                'AND Due_Amount__c > 0 ' +
                'AND Sync_Invoice_to_Oracle__c = true ' +
                'AND Is_Migrated__c = false ' +
                'AND GL_Date__c >= :openPeriodDate ' +
                idFilter
            );
        }

        throw new OracleResyncBatchException(
            'Unsupported batch type. Use OracleResyncBatch.TYPE_TRANSACTION, OracleResyncBatch.TYPE_RECEIPT, OracleResyncBatch.TYPE_CREDIT_MEMO, OracleResyncBatch.TYPE_DEBIT_MEMO, or OracleResyncBatch.TYPE_INVOICE.'
        );
    }

    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        if (batchType == TYPE_TRANSACTION) {
            List<Transaction__c> transactions = new List<Transaction__c>();
            for (SObject record : scope) {
                transactions.add((Transaction__c)record);
            }
            handleTransactionScope(transactions);
        } else if (batchType == TYPE_RECEIPT) {
            List<Receipt__c> receipts = new List<Receipt__c>();
            for (SObject record : scope) {
                receipts.add((Receipt__c)record);
            }
            handleReceiptScope(receipts);
        } else if (batchType == TYPE_CREDIT_MEMO) {
            List<Credit_Memo__c> creditMemos = new List<Credit_Memo__c>();
            for (SObject record : scope) {
                creditMemos.add((Credit_Memo__c)record);
            }
            handleCreditMemoScope(creditMemos);
        } else if (batchType == TYPE_DEBIT_MEMO) {
            List<Debit_Memo__c> debitMemos = new List<Debit_Memo__c>();
            for (SObject record : scope) {
                debitMemos.add((Debit_Memo__c)record);
            }
            handleDebitMemoScope(debitMemos);
        } else if (batchType == TYPE_INVOICE) {
            List<Invoice__c> invoices = new List<Invoice__c>();
            for (SObject record : scope) {
                invoices.add((Invoice__c)record);
            }
            handleInvoiceScope(invoices);
        }
    }

    // Schedulable entry point — always starts the chain from Transaction
    global void execute(SchedulableContext sc) {

        Database.executeBatch(new OracleResyncBatch(this.batchType, this.finishChainingEnabled), 5 );

    }

    global void finish(Database.BatchableContext bc) {
        System.debug('Oracle Resync Batch Completed for type: ' + batchType);

        // Chain the next batch type in sequence:
        // Transaction → Receipt → CreditMemo → DebitMemo → Invoice
        if(finishChainingEnabled == true) {
            if (batchType == TYPE_TRANSACTION) {
                Database.executeBatch(new OracleResyncBatch(TYPE_RECEIPT,true), 5);
            } else if (batchType == TYPE_RECEIPT) {
                Database.executeBatch(new OracleResyncBatch(TYPE_CREDIT_MEMO,true), 5);
            } else if (batchType == TYPE_CREDIT_MEMO) {
                Database.executeBatch(new OracleResyncBatch(TYPE_DEBIT_MEMO,true), 5);
            } else if (batchType == TYPE_DEBIT_MEMO) {
                Database.executeBatch(new OracleResyncBatch(TYPE_INVOICE,true), 5);
            }
         }
        // TYPE_INVOICE is the last in the chain
    }

    private static void handleTransactionScope(List<Transaction__c> scope) {
        List<Transaction__c> recApplyLst = new List<Transaction__c>();
        List<Transaction__c> recUnapplyLst = new List<Transaction__c>();
        List<Transaction__c> cmApplyLst = new List<Transaction__c>();
        List<Transaction__c> cmUnapplyLst = new List<Transaction__c>();

        for (Transaction__c obj : scope) {
            if (obj.Receipt__c != null && !obj.IsMigrated__c &&
                (obj.Invoice_Item__c != null || obj.Debit_Memo__c != null) &&
                (obj.OIC_Paas_Id__c == NULL || (obj.Oracle_Payment_Status__c == 'Failed' && obj.OIC_Paas_Id__c != NULL))) {

                if (obj.Amount_Number__c >= 0) {
                    recApplyLst.add(obj);
                } else if (obj.Amount_Number__c < 0) {
                    recUnapplyLst.add(obj);
                }
            }

            if (obj.Credit_Memo__c != null && !obj.IsMigrated__c &&
                (obj.Invoice_Item__c != null || obj.Debit_Memo__c != null) &&
                (obj.OIC_Paas_Id__c == NULL || (obj.Oracle_Payment_Status__c == 'Failed' && obj.OIC_Paas_Id__c != NULL))) {

                if (obj.Amount_Number__c >= 0) {
                    cmApplyLst.add(obj);
                } else if (obj.Amount_Number__c < 0) {
                    cmUnapplyLst.add(obj);
                }
            }
        }

        Map<String, List<SObject>> integrationTypeToRecords = new Map<String, List<SObject>>();

        if (!recApplyLst.isEmpty()) {
            OracleCalloutController.run('ReceiptApplySync_2Oracle', recApplyLst);
        }
        if (!recUnapplyLst.isEmpty()) {
            OracleCalloutController.run('ReceiptUnapplySync_2Oracle', recUnapplyLst);
        }
        if (!cmApplyLst.isEmpty()) {
            OracleCalloutController.run('CreditApplySync_2Oracle', cmApplyLst);
        }
        if (!cmUnapplyLst.isEmpty()) {
            OracleCalloutController.run('CreditUnapplySync_2Oracle', cmUnapplyLst);
        }
    }

    private static void handleReceiptScope(List<Receipt__c> scope) {
        List<Receipt__c> identifiedReceipts = new List<Receipt__c>();
        List<Receipt__c> reversalIdentifiedReceipts = new List<Receipt__c>();
        List<Receipt__c> unIdentifiedReceipts = new List<Receipt__c>();
        List<Receipt__c> reversalUnIdentifiedReceipts = new List<Receipt__c>();

        for (Receipt__c rec : scope) {
            if (rec.Is_Migrated__c == false) {
                //else {
                    if (rec.Sync_Unidentified_Receipt_to_Oracle__c == true && rec.UnIdentifed_OIC_Paas_Id__c == NULL) {
                        unIdentifiedReceipts.add(rec);
                    } 
                    if (rec.Sync_Receipt_to_Oracle__c == true && rec.OIC_Paas_Id__c == NULL) {
                        identifiedReceipts.add(rec);
                    }
                    if(rec.Sync_Receipt_Reversal_to_Oracle__c == true && rec.Receipt_Reversal_OIC_Paas_Id__c == NULL) {
                         if(rec.Unidentified__c== true){// UnIdentified
                               reversalUnIdentifiedReceipts.add(rec);
                          }
                          else if(rec.Unidentified__c==false ){// //Identified
                              reversalIdentifiedReceipts.add(rec);
                          }
                    }
                //}
            }
        }

        if (!unIdentifiedReceipts.isEmpty()) {
            OracleCalloutController.run('RecieptUnidentifiedGLSync_2Oracle', unIdentifiedReceipts);
        }
        if (!identifiedReceipts.isEmpty()) {
            OracleCalloutController.run('RecieptIdentifiedGLSync_2Oracle', identifiedReceipts);
        }
        if (!reversalIdentifiedReceipts.isEmpty()) {
            OracleCalloutController.run('RecieptReversalIdentifiedGLSync_2Oracle', reversalIdentifiedReceipts);
        }
        if (!reversalUnIdentifiedReceipts.isEmpty()) {
            OracleCalloutController.run('RecieptReversalUnidentifiedGLSync_2Oracle', reversalUnIdentifiedReceipts);
        }
    }

    private static void handleCreditMemoScope(List<Credit_Memo__c> scope) {
        List<Credit_Memo__c> actualCreditMemoList = new List<Credit_Memo__c>();
        List<Credit_Memo__c> reversalCreditMemoList = new List<Credit_Memo__c>();
        for (Credit_Memo__c cm : scope) {
            if (cm.Sync_Cancellation_To_Oracle__c == true && cm.OIC_Reversal_Paas_Id__c == null) {
                reversalCreditMemoList.add(cm);
            }
            if (cm.Synch_Credit_Memo_to_Oracle__c == true && cm.OIC_Paas_Id__c == null) {
                actualCreditMemoList.add(cm);
            }
            
        }

        if (!actualCreditMemoList.isEmpty()) {
            OracleCalloutController.run('CreditMemoSync_2Oracle', actualCreditMemoList);
        }
        if (!reversalCreditMemoList.isEmpty()) {
               OracleCalloutController.run('CreditMemoReversalSync_2Oracle', reversalCreditMemoList);
        }
    }

    private static void handleDebitMemoScope(List<Debit_Memo__c> scope) {
        List<Debit_Memo__c> actualDebitMemoList = new List<Debit_Memo__c>();
        List<Debit_Memo__c> reversalDebitMemoList = new List<Debit_Memo__c>();
        for (Debit_Memo__c dm : scope) {
            if (dm.Debit_Memo_Category__c == 'Actual') {
                if (dm.Sync_Cancellation_To_Oracle__c == true &&
                    dm.OIC_Reversal_Paas_Id__c == null) {    
                         reversalDebitMemoList.add(dm);
                }
                if (dm.Synch_Debit_Memo_to_Oracle__c == true &&
                    dm.OIC_Paas_Id__c == null) {

                        actualDebitMemoList.add(dm);
                }
            }
            
        }

        if (!actualDebitMemoList.isEmpty()) {
            OracleCalloutController.run('DebitMemoSync_2Oracle', actualDebitMemoList);
        }
        if (!reversalDebitMemoList.isEmpty()) {
            OracleCalloutController.run('DebitMemoReversalSync_2Oracle', reversalDebitMemoList);
        }
    }

    private static void handleInvoiceScope(List<Invoice__c> scope) {
        List<Invoice__c> invoices = new List<Invoice__c>();

        for (Invoice__c inv : scope) {
            if (inv.Invoice_Category__c == 'Actual' &&
                inv.Sync_Invoice_to_Oracle__c == true &&
                inv.OIC_Paas_Id__c == null) {

                invoices.add(inv);
            }
        }

        if (!Test.isRunningTest() && !invoices.isEmpty()) {
            OracleCalloutController.run('InvoiceSync_2Oracle', invoices);
        }
    }

    global class OracleResyncBatchException extends Exception {}
}