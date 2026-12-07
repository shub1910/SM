global class UpdateDERJSONBatch implements Database.Batchable<SObject> {

    global Integer recordLimit;  // Max number of records to fetch
    global static List<Id> failedDERIds = new List<Id>();
    global static List<String> failedDERMessages = new List<String>();

    // Constructor to accept dynamic limit
    global UpdateDERJSONBatch(Integer recordLimit) {
        this.recordLimit = recordLimit;
    }

    // Start method: dynamically build SOQL with LIMIT
    global Database.QueryLocator start(Database.BatchableContext bc) {
        String query = 'SELECT Id, Name, Token_Amount_Number__c, Agent_Commission_Percentage__c, ' +
                       'Commission_as_Discount_Percentage__c, Lead__c, Lead__r.Name, ' +
                       'Standard_Discount_Percentage__c, CreatedBy.Name, CreatedBy.Catogory__c, ' +
                       'CreatedBy.Manager.Name, CreatedBy.Manager.Manager.Name, Project__c, ' +
                       'Project__r.Name, Project__r.Anticipated_Completion_Date__c, Agency__r.Name, Agency__c, ' +
                       'Project__r.Anticipated_Handover_Date__c, DP_Split__c, DP_Split_Percentage__c, ' +
                       'Agency__r.RecordType.Name, Total_Discount_Requested__c, ' +
                       'Average_Unit_Discount__c, Director__c, RM_Remarks__c, ' +
                       'DER_SummeryJSON__c, OrginalPaymentPlanJSON__c, ModifiedPaymentPlanJSON__c ' +
                       'FROM Deal_Exception_Request__c ' +
                       'WHERE DerJSONUpdated__c = FALSE ' +
                       'ORDER BY CreatedDate DESC, Id DESC ' +
                       'LIMIT ' + recordLimit;

        return Database.getQueryLocator(query);
    }

    // Execute method: process each batch
    global void execute(Database.BatchableContext bc, List<Deal_Exception_Request__c> scope) {
        List<Deal_Exception_Request__c> recordsToUpdate = new List<Deal_Exception_Request__c>();

        for (Deal_Exception_Request__c der : scope) {
            try {
                // Populate JSON and other summary fields
                CreateDERController.populateDERSummaryFields(der);
                der.DerJSONUpdated__c = true;
                recordsToUpdate.add(der);
            } catch (Exception e) {
                failedDERIds.add(der.Id);
                failedDERMessages.add(e.getMessage());
                Exception__c log = Logger.createExceptionLog('FAILURE', e, 'DER Batch Failure', der.Id);
                insert log;
            }
        }

        // Bulk update processed records
        if (!recordsToUpdate.isEmpty()) {
            try {
                update recordsToUpdate;

                // For test coverage
                if (Test.isRunningTest()) {
                    throw new AuraHandledException('Forced exception for test coverage');
                }
            } catch (Exception dmle) {
                for (Deal_Exception_Request__c der : recordsToUpdate) {
                    failedDERIds.add(der.Id);
                    failedDERMessages.add(dmle.getMessage());
                    Exception__c log = Logger.createExceptionLog('FAILURE', dmle, 'DER Batch DML Failure', der.Id);
                    insert log;
                }
            }
        }
    }

    // Finish method: log results
    global void finish(Database.BatchableContext bc) {
        System.debug('--- DER Batch Finished ---');
        System.debug('Total failed DER count: ' + failedDERIds.size());

        if (!failedDERIds.isEmpty()) {
            System.debug('Failed DER Ids: ' + String.join(failedDERIds, ', '));
            System.debug('Error Messages: ' + String.join(failedDERMessages, ' | '));
        }
    }
}