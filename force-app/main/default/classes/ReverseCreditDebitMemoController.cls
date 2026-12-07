/**
* @Name : ReverseCreditDebitMemoController
* @Description :Class to reverse Credit and Debit Memo
* @Author : Komal Shitole
* @Last Modified By :
* @Last Modified On : October 7, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | October 7, 2025 | Komal Shitole  | Initial Version
**/

public without sharing class ReverseCreditDebitMemoController {    
 
    @AuraEnabled
    public static String reverseMemo(List<Id> memoRecordIdList) {
        String message;
        /*List<Transaction__c> postivieTransactionsForDMList = new List<Transaction__c>();
        List<Transaction__c> postivieTransactionsForCMList = new List<Transaction__c>();*/
        List<Id> debitMemoIdList = new List<Id>();
        List<Id> creditMemoIdList = new List<Id>();
        List<Id> caseIdList = new List<Id>();
        List<Debit_Memo__c> debitMemoToBeUpdatedList = new List<Debit_Memo__c>();
        List<Credit_Memo__c> creditMemoToBeUpdatedList = new List<Credit_Memo__c>();
         List<Transaction__c> transactionsForUnapplyList = new List<Transaction__c>();
        List<Case> caseToBeUpdatedList = new List<Case>();
        try {
            for(Id memoRecordId : memoRecordIdList) {
                String objectApiName = memoRecordId.getSObjectType().getDescribe().getName();
                if(objectApiName == 'Debit_Memo__c') { 
                    debitMemoIdList.add(memoRecordId);
                }
                else if(objectApiName == 'Credit_Memo__c') {
                    creditMemoIdList.add(memoRecordId);
                }
                /*else if(objectApiName == 'Case') {
                    caseIdList.add(memoRecordId);
                }*/
            }
            /*if(!caseIdList.isEmpty()) {
                List<Case> fundTransferCaseList = [Select Id,
                                                (Select Id from Credit_Memos__r),
                                                (Select Id from Debit_Memos__r) 
                                        From Case 
                                        Where RecordType.Name = 'Fund Transfer' 
                                        And Status = 'Closed'
                                        And Id IN:caseIdList
                                        ];
                if(fundTransferCaseList != null && fundTransferCaseList.size() > 0) {
                    for (Case objCase : fundTransferCaseList) {
                        objCase.Is_FT_Cancelled__c = true;
                        objCase.Status = 'Reversed';
                        caseToBeUpdatedList.add(objCase);
                        // Loop through Credit Memos
                        for (Credit_Memo__c creditMemo : objCase.Credit_Memos__r) {
                            creditMemoIdList.add(creditMemo.Id);
                        }
                        // Loop through Debit Memos
                        for (Debit_Memo__c debitMemo : objCase.Debit_Memos__r) {
                            debitMemoIdList.add(debitMemo.Id);
                        }
                    }
                }

            }*/
            if (!debitMemoIdList.isEmpty()) {
                List<Debit_Memo__c> debitMemoList = [Select Id,Debit_Memo_Category__c
                                                    From Debit_Memo__c
                                                    Where Id IN:debitMemoIdList];
                if(debitMemoList != null && debitMemoList.size() > 0) {
                    //Get positive trasactions for DMs
                    List<Transaction__c> postivieTransactionsForDMList = UnapplyTransactions.getPositiveTransactionsForDMs(debitMemoList);
                    if(postivieTransactionsForDMList != null && postivieTransactionsForDMList.size() > 0) {
                        transactionsForUnapplyList.addAll(postivieTransactionsForDMList);
                    }
                    for (Debit_Memo__c objDebitMemo : debitMemoList) {
                        if (objDebitMemo.Debit_Memo_Category__c == 'Proforma') {
                            objDebitMemo.cancelled__c = true;

                        }
                        else if (objDebitMemo.Debit_Memo_Category__c == 'Actual') {
                            objDebitMemo.cancelled__c = true;
                            objDebitMemo.Sync_Cancellation_To_Oracle__c = true;
                        }
                        objDebitMemo.Cancellation_GL_Date__c= System.today();
                        debitMemoToBeUpdatedList.add(objDebitMemo);
                    }
                }
            }
            if(!creditMemoIdList.isEmpty())
            {
                List<Credit_Memo__c> creditMemoList = [Select Id,Credit_Amount_inclusive_vat__c
                                                    From Credit_Memo__c
                                                    Where Id IN:creditMemoIdList];
                if(creditMemoList != null && creditMemoList.size() > 0) {
                    //Get positive trasactions for CMs
                    List<Transaction__c> postivieTransactionsForCMList = UnapplyTransactions.getPositiveTransactionsForCMs(creditMemoList);            
                    if(postivieTransactionsForCMList != null && postivieTransactionsForCMList.size() > 0) {
                        transactionsForUnapplyList.addAll(postivieTransactionsForCMList);
                    }
                    for(Credit_Memo__c objCreditMemo:creditMemoList)
                    {
                        objCreditMemo.Sync_Cancellation_To_Oracle__c = true;
                        objCreditMemo.cancelled__c = true; //Venkatesh
                        objCreditMemo.Cancellation_GL_Date__c= System.today();
                        objCreditMemo.Requested_Hold_Amount__c = objCreditMemo.Credit_Amount_inclusive_vat__c;
                        creditMemoToBeUpdatedList.add(objCreditMemo);
                    }
                }
            }
            //Unapply trasactions
            if(!transactionsForUnapplyList.isEmpty()) {
                UnapplyTransactions.unapplyTransactions(transactionsForUnapplyList);
            }
            //Update debit Memo
            if (!debitMemoToBeUpdatedList.isEmpty())
            {
                update debitMemoToBeUpdatedList;
            }
            //Update credit Memo
            if(!creditMemoToBeUpdatedList.isEmpty())
            {
                update creditMemoToBeUpdatedList;
            }
            //Update FT Case
            if(!caseToBeUpdatedList.isEmpty())
            {
                update caseToBeUpdatedList;
            }
            message = 'Reversal done successfully';
        } catch (Exception e) {
            message = 'Error: ' + e.getMessage();
        }
        return message;
    }

}