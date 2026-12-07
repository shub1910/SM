public class PaymentPlanTermsDeactivateCtrl {
    @AuraEnabled
    public static Result deactivateAndCancelInvoices(String recordId) {
                Result resultRec = new Result();
        try {

            // Fetch related invoices
            List<Invoice__c> invoices = [SELECT Id, Cancelled__c FROM Invoice__c WHERE Payment_Term__c = :recordId];

            // Scenario 1: Check if the Invoices exist
            if (!invoices.isEmpty()) {
                
                // Check if any invoice is cancelled
                for (Invoice__c inv : invoices) {
                    if (!inv.Cancelled__c) {
                        resultRec.responseMsg = 'error';
                        resultRec.IdOrErrorMsg = 'Invoices need to be cancelled before deactivating the payment terms.';
                        return resultRec;
                    }
                }
            }

            // Scenario 2: No invoices OR all invoices are cancelled then deactivation of payment term can be done
            Payment_Line_Item__c paymentTerm = new Payment_Line_Item__c(
                Id = recordId,
                Deactivate__c = true
            );
            update paymentTerm;

            resultRec.responseMsg = 'success';
            resultRec.IdOrErrorMsg = 'Payment Term deactivated successfully.';

        } catch (Exception e) {
            resultRec.responseMsg = 'error';
            resultRec.IdOrErrorMsg = e.getMessage();
        }
        return resultRec;
    }

    public class Result {
        @AuraEnabled
        public String responseMsg { get; set; }
        @AuraEnabled
        public String IdOrErrorMsg { get; set; }
    }
}