public with sharing class EInvoiceValidationBatch implements Database.Batchable<SObject>, Database.Stateful {
    private String objectName;
    private Set<Id> selectedIds;
    @TestVisible private Integer successCount = 0;
    @TestVisible private Integer failureCount = 0;
    @TestVisible private List<String> errors = new List<String>();

    public EInvoiceValidationBatch(String documentType, Set<Id> recordIds) {
        objectName = EInvoiceValidationController.objectApiName(documentType);
        selectedIds = new Set<Id>(recordIds);
    }

    public Database.QueryLocator start(Database.BatchableContext context) {
        return Database.getQueryLocator('SELECT Id FROM ' + objectName +
            ' WHERE Id IN :selectedIds AND ' + EInvoiceValidationController.pendingCriteria());
    }

    public void execute(Database.BatchableContext context, List<SObject> scope) {
        Set<Id> scopeIds = new Set<Id>();
        for (SObject record : scope) {
            scopeIds.add((Id) record.get('Id'));
        }
        // Recheck eligibility when this chunk runs, since the user selection may be older.
        List<SObject> records = Database.query('SELECT Id FROM ' + objectName +
            ' WHERE Id IN :scopeIds AND ' + EInvoiceValidationController.pendingCriteria());
        for (SObject record : records) {
            record.put('Validated_For_E_Invoicing__c', true);
        }
        List<Database.SaveResult> results = Database.update(records, false);
        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                successCount++;
            } else {
                failureCount++;
                if (errors.size() < 20) {
                    errors.add(records[i].Id + ': ' + results[i].getErrors()[0].getMessage());
                }
            }
        }
    }

    public void finish(Database.BatchableContext context) {
        System.debug(LoggingLevel.INFO, 'E-Invoice validation: ' + successCount + ' successful, ' + failureCount + ' failed.');
        for (String error : errors) {
            System.debug(LoggingLevel.ERROR, error);
        }
    }
}
