/**
* @File Name : InvoiceCancellationController.cls
* @Description : Handles invoice cancellation and triggers integration for reversal.
**/

public class InvoiceCancellationController {
    @AuraEnabled
    public static Result cancelInvoice(String invoiceId){
        Result resultRec = new Result();
        try {
            Invoice__c invoiceRecord = [SELECT 
                                            Id, Payment_Term__c, Payment_Term__r.Invoice_Generated__c, 
                                            Payment_Term__r.isProformaInvoiceGenerated__c, 
                                            Cancellation_GL_Date__c, Sync_Invoice_to_Oracle__c, 
                                            Cancelled__c, Due_Amount__c, VAT_Amount__c, Transaction_Type__c,
                                            Currency__c, Customer_Unit__c, BalanceToPay__c
                                        FROM Invoice__c 
                                        WHERE Id =:invoiceId
                                    ];

            invoiceRecord.Cancelled__c = true;
            invoiceRecord.Cancellation_GL_Date__c = System.today();
            update invoiceRecord;
            system.debug('invoiceRecord ::::: '+ invoiceRecord);
            /*
            if (invoiceRecord.Cancelled__c == true) {
                List<Invoice_Item__c> invoiceItems = [SELECT Id, VAT__c, BalanceToPay__c, Due_Amount_Number__c, Immediate_Registration_fees__c FROM Invoice_Item__c WHERE Invoice__c = :invoiceId];
                Decimal vat = invoiceItems.size() > 0 ? invoiceItems[0].VAT__c : 0;

                Credit_Memo__c creditMemo = new Credit_Memo__c();
                creditMemo.RecordTypeId = Schema.SObjectType.Credit_Memo__c.getRecordTypeInfosByName().get('Adjustable').getRecordTypeId();
                creditMemo.Currency__c = invoiceRecord.Currency__c;
                creditMemo.Customer_Unit__c = invoiceRecord.Customer_Unit__c;
                creditMemo.Credit_Amount_Number__c = (100*invoiceRecord.BalanceToPay__c)/(vat + 100);
                creditMemo.Applied_Amount_Number__c = invoiceRecord.BalanceToPay__c;
                creditMemo.Invoice__c = invoiceRecord.Id;
                creditMemo.Vat__c = vat;
                creditMemo.Credit_Memo_Date__c = System.today();
                creditMemo.GL_Date__c = System.today();
                creditMemo.Synch_Credit_Memo_to_Oracle__c = true;
                //creditMemo.Transaction_Type1__c = invoiceLineItemWithTransactionTypeList[0].selectedTransactionType != null ? invoiceLineItemWithTransactionTypeList[0].selectedTransactionType : '';
                //creditMemo.Transaction_Type__c = invoiceLineItemWithTransactionTypeList[0].selectedTransactionTypeId != null ? invoiceLineItemWithTransactionTypeList[0].selectedTransactionTypeId : null;
                System.debug('Before insert creditMemo >> '+creditMemo);
                insert creditMemo;

                List<Credit_Memo_Item__c> cmiToInsert = new List<Credit_Memo_Item__c>();
                for (Invoice_Item__c item : invoiceItems) {
                    Credit_Memo_Item__c cmi = new Credit_Memo_Item__c();
                    cmi.VAT__c = vat;
                    cmi.Amount__c = (100 * item.BalanceToPay__c) / (vat + 100);
                    cmi.Credit_Memo__c = creditMemo.Id;
                    cmiToInsert.add(cmi);
                }

                if (!cmiToInsert.isEmpty()) {
                    insert cmiToInsert;
                    System.debug('Credit Memos Items created: ' + cmiToInsert.size());
                }
            }*/
            
            if(invoiceRecord.Payment_Term__c != null)
            {
                    Payment_Line_Item__c paymentRec = new Payment_Line_Item__c(
                    Id = invoiceRecord.Payment_Term__c,
                    Invoice_Generated__c = false,
                    isProformaInvoiceGenerated__c = false
                );
                update paymentRec;
            }            
            
            if(invoiceRecord.Cancelled__c == true){
                resultRec.responseMsg = 'success';
                resultRec.IdOrErrorMsg = 'Invoice cancelled and sent to sync.';
            } else {
                resultRec.responseMsg = 'success';
                resultRec.IdOrErrorMsg = 'Invoice not cancelled.';
            }
        } catch (Exception e) {
            resultRec.responseMsg = 'error';
            resultRec.IdOrErrorMsg = e.getMessage();
            return resultRec;
        }
        return resultRec;
    }

    public class Result {
        @AuraEnabled
        public String responseMsg { get;set; }
        @AuraEnabled
        public String IdOrErrorMsg { get;set; }
    }
}