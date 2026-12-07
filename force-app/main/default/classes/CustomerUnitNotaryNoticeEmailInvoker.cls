public with sharing class CustomerUnitNotaryNoticeEmailInvoker {
 
    @AuraEnabled

    public static String invokeNotaryNoticeBatch(Id recordId) {

        if (recordId == null) {

            return 'Error: Record Id is missing.';

        }
 
        try {

             // Check if Notary Notice already sent

            Customer_Unit__c cu = [

                SELECT Id, Notary_Notice_Sent__c 

                FROM Customer_Unit__c 

                WHERE Id = :recordId

                LIMIT 1

            ];
 
            if (cu.Notary_Notice_Sent__c) {

                return 'Error:Notary Notice has already been sent for this customer!!!!';

            }

            Set<Id> recordIds = new Set<Id>{ recordId };

            Set<Id> recordsWithNotice = CustomerUnitNotaryNoticeEmailBatch.getCustomerUnitsWithNotaryNotice(recordIds);
 
            if (recordsWithNotice.isEmpty()) {

                return 'Error: No Notary Termination Notice PDF found for this record.';

            }

            Database.executeBatch(new CustomerUnitNotaryNoticeEmailBatch(recordIds), 1);
 
            return 'Notary Notice Email Success.';

        } catch (Exception e) {

            System.debug('Error while invoking Notary Notice batch: ' + e.getMessage());

            return 'Error: ' + e.getMessage();

        }

    }

}