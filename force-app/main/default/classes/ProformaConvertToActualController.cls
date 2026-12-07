public with sharing class ProformaConvertToActualController {
    public ProformaConvertToActualController() {

    }



      @AuraEnabled
    public static Result convertDebitMemo(String debitMemoId){
        Result resultRec = new Result();
        try {
            Debit_Memo__c dmRecord = [
                SELECT Id, Debit_Memo_Category__c, GL_Date__c 
                FROM Debit_Memo__c 
                WHERE Id =:debitMemoId
                LIMIT 1
            ];

            String categoryBeforeUpdate = dmRecord.Debit_Memo_Category__c;

            if(categoryBeforeUpdate.equalsIgnoreCase('Proforma')){
                dmRecord.Debit_Memo_Category__c = 'Actual';
                dmRecord.GL_Date__c = System.today();
                dmRecord.Synch_Debit_Memo_to_Oracle__c = true;

                 update dmRecord;

            }


            if(categoryBeforeUpdate.equalsIgnoreCase('Proforma')){
                resultRec.responseMsg = 'success';
                resultRec.IdOrErrorMsg = 'Debit Memo converted.';
            } else {
                resultRec.responseMsg = 'success';
                resultRec.IdOrErrorMsg = 'Debit Memo is already converted.';
            }
        } catch (Exception e) {
            resultRec.responseMsg = 'error';
            resultRec.IdOrErrorMsg = e.getMessage();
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