public without sharing class CreditPostingController {
    public CreditPostingController() {

    }

    @AuraEnabled
    public static Map<String, Object> createCreditPosting(Id recordId){
        Map<String, Object> result = new Map<String, Object>();
        try {
            Case caseObj = [SELECT Id, Existing_Customer_Unit__c FROM Case WHERE Id = :recordId LIMIT 1];
            List<Penaty_Waiver_Request__c> pwrs = [SELECT Id, Invoice__c FROM Penaty_Waiver_Request__c WHERE Case__c = :recordId];
            Set<Id> invoiceIds = new Set<Id>();
            for(Penaty_Waiver_Request__c itr : pwrs){
                if(itr.Invoice__c != null){
                    invoiceIds.add(itr.Invoice__c);
                }
            }

            List<Debit_Memo__c> debitMemos = [
                SELECT Id, Debit_Amount_Number__c
                FROM Debit_Memo__c
                WHERE Invoice__c IN :invoiceIds AND Transaction_Type__c = 'Penalty'
            ];

            List<Transaction_Type__c> tts = [SELECT Id,nAME ,AR_Transaction_Type_Name__c, Transaction_Category__c , Transaction_Type_ID__c,Project__c,
            Transaction_Type_Description__c,SF_Transaction_Type_Name__c
             FROM Transaction_Type__c where Transaction_Type_Description__c != NULl
             AND SF_Transaction_Type_Name__c = 'Penalty Invoice' AND  Transaction_Category__c = 'Credit Note'];

            List<Credit_Memo__c> creditMemosToInsert = new List<Credit_Memo__c>();
            for (Debit_Memo__c itr : debitMemos) {
                creditMemosToInsert.add(
                    new Credit_Memo__c(
                        Debit_Memo__c = itr.Id,
                        Credit_Amount_Number__c = itr.Debit_Amount_Number__c,
                        Exchange_Rate__c = 1,
                        Transaction_Type__c = !tts.isempty()? tts[0].Id:null,
                        Transaction_Type_Id__c =  !tts.isempty()? tts[0].Transaction_Type_ID__c : '',
                        Credit_Memo_Type__c = 'Penalty invoice'

                    )
                );
            }

            insert creditMemosToInsert;
            update new Case(Id = recordId, Credit_Posted__c = true);
            result.put('success', true);

        } catch (Exception exObject) {
            result.put('success', false);
            result.put('message', exObject.getMessage());
        }

        return result;
    }
}