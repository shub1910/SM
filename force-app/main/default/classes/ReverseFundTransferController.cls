/**
* @Name : ReverseFundTransferController
* @Description :Class to reverse fund transfer
* @Author : Komal Shitole
* @Last Modified By :
* @Last Modified On : October 7, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | October 7, 2025 | Komal Shitole  | Initial Version
**/

public without sharing class ReverseFundTransferController {    
 
    @AuraEnabled
    public static String reverseFundTransfer(Id fundTransferCaseId,string ftReversalReason) {
        String message;
        /*List<Transaction__c> postivieTransactionsForDMList = new List<Transaction__c>();
        List<Transaction__c> postivieTransactionsForCMList = new List<Transaction__c>();*/
        List<Id> memoIdList = new List<Id>();
        List<Case> caseToBeUpdatedList = new List<Case>();
        try {
                List<Case> fundTransferCaseList = [Select Id,
                                                (Select Id from Credit_Memos__r),
                                                (Select Id from Debit_Memos__r) 
                                        From Case 
                                        Where RecordType.Name IN ('Fund Transfer', 'Receipt Multi Allocation')
                                        And Status = 'Closed'
                                        And Id =:fundTransferCaseId
                                        ];
                if(fundTransferCaseList != null && fundTransferCaseList.size() > 0) {
                    for (Case objCase : fundTransferCaseList) {
                        objCase.Is_FT_Cancelled__c = true;
                        objCase.Status = 'Reversed';
                        objCase.FT_Reversal_Reason__c = ftReversalReason;
                        caseToBeUpdatedList.add(objCase);
                        // Loop through Credit Memos
                        for (Credit_Memo__c creditMemo : objCase.Credit_Memos__r) {
                            memoIdList.add(creditMemo.Id);
                        }
                        // Loop through Debit Memos
                        for (Debit_Memo__c debitMemo : objCase.Debit_Memos__r) {
                            memoIdList.add(debitMemo.Id);
                        }
                    }
                }

            if(!memoIdList.isEmpty())
            {
                ReverseCreditDebitMemoController.reverseMemo(memoIdList); 
            }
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