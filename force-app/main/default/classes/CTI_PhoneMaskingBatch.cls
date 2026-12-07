/**
* @Name : CTI_PhoneMaskingBatch
* @Description : Generic batch class for phone number masking functionality.
*                This batch processes records where phone numbers exist but masked fields are null,
*                calls external API to mask phone numbers, and updates corresponding masked fields.
*                Designed to handle missed records from real-time triggers due to failures or limits.
*                Supports automatic chaining of multiple objects in configurable sequence.
* @Author : Prajwal Tijare
* @Last Modified By : Prajwal Tijare
* @Last Modified On : May 5, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | May 5, 2026 | Prajwal Tijare  | Initial Version
**/
public class CTI_PhoneMaskingBatch implements Database.Batchable<SObject>, Database.AllowsCallouts {
    
    private String objectName;
    private String query;
    private List<Genesys_ClickToDial_Metadata__mdt> metadataList;
    private Integer batchSize;
    private static final List<String> OBJECT_SEQUENCE = new List<String>{'Account', 'Lead', 'Calling_List__c'};
        
        public CTI_PhoneMaskingBatch(String objectName, Integer batchSize) {
            this.objectName = objectName;
            this.batchSize = batchSize;
            this.metadataList = CTI_PhoneMaskingHelper.getMetadata(objectName);
            this.query = buildQuery();
        }
    
    private String buildQuery() {
        if (metadataList.isEmpty()) {
            return null;
        }
        
        Set<String> fieldsToQuery = new Set<String>();
        
        for (Genesys_ClickToDial_Metadata__mdt metadata : metadataList) {
            if (String.isNotBlank(metadata.Phone_Field__c)) {
                fieldsToQuery.add(metadata.Phone_Field__c);
            }
            if (String.isNotBlank(metadata.Country_Code__c)) {
                fieldsToQuery.add(metadata.Country_Code__c);
            }
            if (String.isNotBlank(metadata.Masked_Phone_Field__c)) {
                fieldsToQuery.add(metadata.Masked_Phone_Field__c);
            }
        }
        
        String whereClause = buildWhereClause();
        
        if (String.isBlank(whereClause)) {
            return null;
        }
        
        String queryString = 'SELECT ' + String.join(new List<String>(fieldsToQuery), ', ') + 
            ' FROM ' + objectName + 
            ' WHERE ' + whereClause;
        
        System.debug('Batch Query for ' + objectName + ': ' + queryString);
        return queryString;
    }
    
    private String buildWhereClause() {
        List<String> conditions = new List<String>();
        
        for (Genesys_ClickToDial_Metadata__mdt metadata : metadataList) {
            String phoneField = metadata.Phone_Field__c;
            String maskedField = metadata.Masked_Phone_Field__c;
            
            String condition = '(' + phoneField + ' != null AND ' + maskedField + ' = null)';
            conditions.add(condition);
        }
        return conditions.isEmpty() ? '' : String.join(conditions, ' OR ');
    }
    
    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext BC, List<SObject> records) {
        if (records != null && !records.isEmpty()) {
            system.debug('records '+records);
            CTI_PhoneMaskingHelper.processRecordsForBatch(records, objectName);
        }
    }
    
    public void finish(Database.BatchableContext BC) {
        
        Integer currentIndex = OBJECT_SEQUENCE.indexOf(objectName);
        Integer nextIndex = currentIndex + 1;
        
        if (nextIndex < OBJECT_SEQUENCE.size()) {
            String nextObjectName = OBJECT_SEQUENCE[nextIndex];
            
            List<Genesys_ClickToDial_Metadata__mdt> nextMetadata = CTI_PhoneMaskingHelper.getMetadata(nextObjectName);
            if (!nextMetadata.isEmpty()) {
                CTI_PhoneMaskingBatch nextBatch = new CTI_PhoneMaskingBatch(nextObjectName, this.batchSize);
                Database.executeBatch(nextBatch, this.batchSize);
            } else {
                System.debug('No active metadata found for next object: ' + nextObjectName);
            }
        } else {
            System.debug('All objects processed successfully. Batch chain completed.');
        }
    }
}