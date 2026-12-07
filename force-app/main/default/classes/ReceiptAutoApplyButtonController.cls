public class ReceiptAutoApplyButtonController {

	@AuraEnabled
    public static Result autoApplyReceiptsOverCustomerUnit(String customerUnitId){
        Result resultRec = new Result();
        System.debug('customerUnitId ::::: '+customerUnitId);

        try {
			List<Id> unitIds = new List<Id>();
			unitIds.add(customerUnitId);
			Id batchJobId = Database.executeBatch(new ApplyPaymentsBatchViaActiveCustomerUnits(unitIds));
			System.debug('ApplyPaymentsBatchViaActiveCustomerUnits Id : '+batchJobId);
			resultRec.responseMsg = 'success';
			resultRec.IdOrErrorMsg = 'Batch started for auto receipt application';
        } catch (Exception e) {
            //throw new AuraHandledException(e.getMessage());
            resultRec.responseMsg = 'error';
            resultRec.IdOrErrorMsg = e.getMessage();
            //return resultRec;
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