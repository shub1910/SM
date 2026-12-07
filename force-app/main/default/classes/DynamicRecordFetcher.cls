/**
* @Name : DynamicRecordFetcher
* @Description : This utility class dynamically retrieves field values from any Salesforce record 
*                using SOQL. It supports both simple fields and relationship traversal.
* @Author : Prajwal Tijare
* @Last Modified By :
* @Last Modified On : Feb 23, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Feb 23, 2026 | Prajwal Tijare | Initial Version
**/
public without sharing class DynamicRecordFetcher {
    
    public class FieldData {
        @AuraEnabled public String fieldName;
        @AuraEnabled public String fieldValue;
        
        public FieldData(String fieldName, String fieldValue) {
            this.fieldName = fieldName;
            this.fieldValue = fieldValue;
        }
    }
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static List<FieldData> getFieldValues(String recordId, Set<String> fieldNames) {
        if (String.isBlank(recordId)) {
            throw new IllegalArgumentException('Record ID is required');
        }
        
        if (fieldNames == null || fieldNames.isEmpty()) {
            throw new IllegalArgumentException('At least one field name is required');
        }
        
        try {
            Id recordIdObj = Id.valueOf(recordId);
            String objectType = recordIdObj.getSObjectType().getDescribe().getName();
            
            try {
                validateFieldsExist(objectType, fieldNames);
            } catch (Exception e) {
                System.debug('Validation warning: ' + e.getMessage());
            }
            
            List<String> fieldList = new List<String>(fieldNames);
            
            String query = 'SELECT ' + String.join(fieldList, ', ') + 
                           ' FROM ' + objectType + ' WHERE Id = :recordId';
            
            System.debug('DynamicQuery: ' + query);
            SObject record = Database.query(query);
            
            List<FieldData> results = new List<FieldData>();
            
            for (String fieldName : fieldList) {
                String valueAsString = getFieldValueSafely(record, fieldName);
                results.add(new FieldData(fieldName, valueAsString));
            }
            
            return results;
            
        } catch (QueryException e) {
            throw new IllegalArgumentException('Invalid field name or query: ' + e.getMessage());
        } catch (Exception e) {
            throw new IllegalArgumentException('Error fetching record: ' + e.getMessage());
        }
    }
    
    private static void validateFieldsExist(String objectType, Set<String> fieldNames) {
        
        Map<String, Schema.SObjectField> fieldMap = Schema.getGlobalDescribe().get(objectType).getDescribe().fields.getMap();
        
        for (String fieldName : fieldNames) {
            String rootField = fieldName.contains('.') ? fieldName.split('\\.')[0] : fieldName;
            String fieldToCheck = rootField;
            if (rootField.endsWith('__r')) {
                fieldToCheck = rootField.substring(0, rootField.length() - 2) + '__c';
            }
            if (!fieldMap.containsKey(fieldToCheck.toLowerCase()) && 
                !fieldMap.containsKey(rootField.toLowerCase())) {
                System.debug('Warning: Field ' + rootField + ' not found on ' + objectType);
            }
        }
    }
    
    private static String getFieldValueSafely(SObject record, String fieldName) {
        try {
            if (fieldName.contains('.')) {
                List<String> parts = fieldName.split('\\.');
                SObject currentRecord = record;
                
                for (Integer i = 0; i < parts.size() - 1; i++) {
                    currentRecord = currentRecord.getSObject(parts[i]);
                    if (currentRecord == null) {
                        return '';
                    }
                }
                Object value = currentRecord.get(parts[parts.size() - 1]);
                return value != null ? String.valueOf(value) : '';
                
            } else {
                Object value = record.get(fieldName);
                return value != null ? String.valueOf(value) : '';
            }
        } catch (Exception e) {
            System.debug('Error getting field ' + fieldName + ': ' + e.getMessage());
            return '';
        }
    }
}