public with sharing class DataImportExportControler {
    
    @AuraEnabled
    public static List<SObject> handleDMLOperation(List<SObject> records, String action, String objectApiName) {
        if (records == null || records.isEmpty()) throw new AuraHandledException('No records provided.');
        if (String.isBlank(action) || String.isBlank(objectApiName)) throw new AuraHandledException('Action and Object API name are required.');
        Schema.SObjectType targetType = Schema.getGlobalDescribe().get(objectApiName);
        if (targetType == null) throw new AuraHandledException('Invalid object type: ' + objectApiName);

        if (action == 'Update') update records;
        if (action == 'Upsert') upsert records;
        if (action == 'Insert') insert records;
        return records;
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, List<Map<String, String>>> getOptions() {
        Map<String, List<Map<String, String>>> optionsMap = new Map<String, List<Map<String, String>>>();
        Set<String> uniqueObjectsImport = new Set<String>();
        Set<String> uniqueObjectsExport = new Set<String>();
        Set<String> uniqueObjectsAll = new Set<String>();

        optionsMap.put('Import', new List<Map<String, String>>());
        optionsMap.put('Export', new List<Map<String, String>>());
        optionsMap.put('All', new List<Map<String, String>>());

        for (DataImportExportControler__mdt record : [SELECT MasterLabel, Type__c, Object__c, Active__c FROM DataImportExportControler__mdt WHERE Active__c = true]) {
            Map<String, String> option = new Map<String, String> {
                'label' => record.MasterLabel + ' (' + record.Object__c + ')',
                'value' => record.Object__c
            };

            if (record.Type__c == 'Import' && !uniqueObjectsImport.contains(record.Object__c)) {
                optionsMap.get('Import').add(option);
                uniqueObjectsImport.add(record.Object__c);
            }

            if (record.Type__c == 'Export' && !uniqueObjectsExport.contains(record.Object__c)) {
                optionsMap.get('Export').add(option);
                uniqueObjectsExport.add(record.Object__c);
            }

            // Add to All list if object not yet added
            if (!uniqueObjectsAll.contains(record.Object__c)) {
                optionsMap.get('All').add(option);
                uniqueObjectsAll.add(record.Object__c);
            }
        }

        return optionsMap;
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getFieldData(String queryString) {
        Map<String, Object> recordData = new Map<String, Object>();
        try {
            List<SObject> results = Database.query(queryString);
            if (!results.isEmpty()) {
                recordData.put('record', results);
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return recordData;
    }    
}