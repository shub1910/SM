/**
* @Name : CTI_PhoneMaskingHelper
* @Description : Generic helper class for phone number masking functionality.
*                This class processes SObject records when phone fields are inserted or updated, calls an external
*                API to mask phone numbers, and updates the corresponding masked phone fields.
* @Author : Prajwal Tijare
* @Last Modified By :
* @Last Modified On : Feb 12, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Feb 3, 2026 | Prajwal Tijare  | Initial Version
**/
public Without sharing class CTI_PhoneMaskingHelper {
    
    private class PhoneReference {
        public Id recordId;
        public String phoneField;
        public PhoneData phoneData;
    }
    
    @TestVisible
    private class PhoneData {
        public String phoneField;
        public String countryCodeField;
        public String maskedField;
        public String originalPhone;
        public String originalCountryCode;
        public String formattedPhone;
        public String maskedPhone;
    }
    
    private class FutureDataWrapper {
        public String serializedPhoneDataMap;
        public String objectName;
        
        public FutureDataWrapper(Map<Id, Map<String, PhoneData>> phoneDataMap, String objectName) {
            this.serializedPhoneDataMap = JSON.serialize(phoneDataMap);
            this.objectName = objectName;
        }
    }
    
    public static final String LOG_TYPE_INTEGRATION = 'Integration';
    public static final String LOG_TYPE_EXCEPTION = 'Exception';
    
    public static void processRecords(List<SObject> records, Map<Id, SObject> oldRecordMap, String objectName) {
        
        try {
            List<Genesys_ClickToDial_Metadata__mdt> metadataList = getMetadata(objectName);
            
            if (metadataList.isEmpty()) {
                System.debug('No active metadata found for object: ' + objectName);
                return;
            }
            
            Map<Id, Map<String, PhoneData>> phoneDataMap = new Map<Id, Map<String, PhoneData>>();
            
            for (SObject record : records) {
                Id recordId = (Id)record.get('Id');
                Map<String, PhoneData> recordPhoneData = new Map<String, PhoneData>();
                
                for (Genesys_ClickToDial_Metadata__mdt metadata : metadataList) {
                    String phoneField = metadata.Phone_Field__c;
                    String countryCodeField = metadata.Country_Code__c;
                    String maskedField = metadata.Masked_Phone_Field__c;
                    
                    String currentPhone = (String)record.get(phoneField);
                    String currentCountryCode = (String)record.get(countryCodeField);
                    
                    if (shouldProcessField(record, oldRecordMap, phoneField, countryCodeField, currentPhone, currentCountryCode)) {
                        system.debug('inside process masking');
                        String formattedPhone = formatPhoneNumber(currentCountryCode, currentPhone);
                        
                        if (String.isNotBlank(formattedPhone)) {
                            PhoneData data = new PhoneData();
                            data.phoneField = phoneField;
                            data.countryCodeField = countryCodeField;
                            data.maskedField = maskedField;
                            data.originalPhone = currentPhone;
                            data.originalCountryCode = currentCountryCode;
                            data.formattedPhone = formattedPhone;
                            
                            recordPhoneData.put(phoneField, data);
                        }
                    }
                }
                
                if (!recordPhoneData.isEmpty()) {
                    phoneDataMap.put(recordId, recordPhoneData);
                }
            }
            
            if (!phoneDataMap.isEmpty()) {
                FutureDataWrapper wrapper = new FutureDataWrapper(phoneDataMap, objectName);
                processPhoneDataFuture(wrapper.serializedPhoneDataMap, wrapper.objectName);
            }
            
        } catch (Exception e) {
            System.debug('Error in processRecords for ==> ' + objectName + ': ' + e.getMessage() + ' at line ' + e.getLineNumber());
            Logger.createIntegrationExceptionLog(
                LOG_TYPE_EXCEPTION,
                e,
                'Error in processRecords for object: ' + objectName,
                null,
                JSON.serialize(new Map<String, Object>{'records' => records, 'objectName' => objectName}),
                null
            );
        }
    }
    
    public static void processRecordsForBatch(List<SObject> records, String objectName) {
        
        try {
            List<Genesys_ClickToDial_Metadata__mdt> metadataList = getMetadata(objectName);
            
            if (metadataList.isEmpty()) {
                System.debug('No active metadata found for object: ' + objectName);
                return;
            }
            
            Map<Id, Map<String, PhoneData>> phoneDataMap = new Map<Id, Map<String, PhoneData>>();
            
            for (SObject record : records) {
                Id recordId = (Id)record.get('Id');
                Map<String, PhoneData> recordPhoneData = new Map<String, PhoneData>();
                
                for (Genesys_ClickToDial_Metadata__mdt metadata : metadataList) {
                    String phoneField = metadata.Phone_Field__c;
                    String countryCodeField = metadata.Country_Code__c;
                    String maskedField = metadata.Masked_Phone_Field__c;
                    
                    String currentPhone = (String)record.get(phoneField);
                    String currentCountryCode = (String)record.get(countryCodeField);
                    String currentMaskedPhone = (String)record.get(maskedField);
                    
                    if (String.isNotBlank(currentPhone) && String.isBlank(currentMaskedPhone)) {
                        
                        String formattedPhone = formatPhoneNumber(currentCountryCode, currentPhone);
                        
                        if (String.isNotBlank(formattedPhone)) {
                            PhoneData data = new PhoneData();
                            data.phoneField = phoneField;
                            data.countryCodeField = countryCodeField;
                            data.maskedField = maskedField;
                            data.originalPhone = currentPhone;
                            data.originalCountryCode = currentCountryCode;
                            data.formattedPhone = formattedPhone;
                            
                            recordPhoneData.put(phoneField, data);
                        }
                    }
                }
                
                if (!recordPhoneData.isEmpty()) {
                    phoneDataMap.put(recordId, recordPhoneData);
                }
            }
            
            if (!phoneDataMap.isEmpty()) {
                processPhoneDataSync(phoneDataMap, objectName);
            }
            
        } catch (Exception e) {
            System.debug('Error in processRecordsForBatchSync: ' + e.getMessage());
            Logger.createIntegrationExceptionLog(
                LOG_TYPE_EXCEPTION,
                e,
                'Error in processRecordsForBatchSync for object: ' + objectName,
                null,
                JSON.serialize(new Map<String, Object>{'records' => records, 'objectName' => objectName}),
                null
            );
        }
    }
    
    @TestVisible
    private static Boolean shouldProcessField(SObject record, Map<Id, SObject> oldRecordMap, String phoneField, String countryCodeField, String currentPhone, String currentCountryCode) {
        if (oldRecordMap == null) {
            return String.isNotBlank(currentPhone);
        }
        
        Id recordId = (Id)record.get('Id');
        SObject oldRecord = oldRecordMap.get(recordId);
        if (oldRecord == null) {
            return String.isNotBlank(currentPhone);
        }
        
        String oldPhone = (String)oldRecord.get(phoneField);
        String oldCountryCode = (String)oldRecord.get(countryCodeField);
        
        boolean phoneChanged = currentPhone != oldPhone;
        boolean countryCodeChanged = currentCountryCode != oldCountryCode;
        
        return String.isNotBlank(currentPhone) && (phoneChanged || countryCodeChanged);
    }
    
    @TestVisible
    public static String formatPhoneNumber(String countryCode, String phoneNumber) {
        if (String.isBlank(phoneNumber)) {
            return null;
        }
        String cleanPhone = phoneNumber.replaceAll('\\D', '');
        String cleanCountryCode = String.isNotBlank(countryCode) ? countryCode.replaceAll('\\D', '') : '';
        
        if (String.isBlank(cleanPhone)) {
            return null;
        }
        
        if (String.isNotBlank(cleanCountryCode)) {
            return '+' + cleanCountryCode + cleanPhone;
        }
        return '+' + cleanPhone;
    }
    
    @future(callout=true)
    private static void processPhoneDataFuture(String serializedPhoneDataMap, String objectName) {
        String apiRequestBody = '';
        String apiResponseBody = '';
        Map<Id, Map<String, PhoneData>> phoneDataMap = null;
        Integer phoneCount = 0;
        
        try {
            phoneDataMap = (Map<Id, Map<String, PhoneData>>) JSON.deserialize(serializedPhoneDataMap, Map<Id, Map<String, PhoneData>>.class);
            
            for (Id recordId : phoneDataMap.keySet()) {
                phoneCount += phoneDataMap.get(recordId).size();
            }
            
            Map<String, Object> apiResult = getMaskedPhoneNumbers(phoneDataMap);
            Map<Id, Map<String, PhoneData>> updatedPhoneDataMap = (Map<Id, Map<String, PhoneData>>)apiResult.get('resultMap');
            apiRequestBody = (String)apiResult.get('requestBody');
            apiResponseBody = (String)apiResult.get('responseBody');
            
            if (!updatedPhoneDataMap.isEmpty()) {
                updateRecords(updatedPhoneDataMap, objectName);
            }
            
            Logger.createIntegrationLog(
                LOG_TYPE_INTEGRATION,
                apiRequestBody,
                apiResponseBody,
                'Successfully processed phone masking for ' + phoneCount + ' phone numbers',
                null,
                'CTI_PhoneMaskingHelper',
                'processPhoneDataFuture',
                'Success',
                true
            );
            
        } catch (Exception e) {
            System.debug('Error in processPhoneDataFuture: ' + e.getMessage() + ' at line ' + e.getLineNumber());
            Logger.createIntegrationExceptionLog(LOG_TYPE_EXCEPTION,e,'Error in processPhoneDataFuture for object: ' + objectName,null,apiRequestBody,apiResponseBody);
        }
    }
    
    private static void processPhoneDataSync(Map<Id, Map<String, PhoneData>> phoneDataMap, String objectName) {
        String apiRequestBody = '';
        String apiResponseBody = '';
        Integer phoneCount = 0;
        
        try {
            for (Id recordId : phoneDataMap.keySet()) {
                phoneCount += phoneDataMap.get(recordId).size();
            }
            
            Map<String, Object> apiResult = getMaskedPhoneNumbers(phoneDataMap);
            Map<Id, Map<String, PhoneData>> updatedPhoneDataMap = (Map<Id, Map<String, PhoneData>>)apiResult.get('resultMap');
            apiRequestBody = (String)apiResult.get('requestBody');
            apiResponseBody = (String)apiResult.get('responseBody');
            
            if (!updatedPhoneDataMap.isEmpty()) {
                updateRecords(updatedPhoneDataMap, objectName);
            }
            
            Logger.createIntegrationLog(
                LOG_TYPE_INTEGRATION,
                apiRequestBody,
                apiResponseBody,
                'Successfully processed phone masking for ' + phoneCount + ' phone numbers',
                null,
                'CTI_PhoneMaskingHelper',
                'processPhoneDataSync',
                'Success',
                true
            );
            
        } catch (Exception e) {
            System.debug('Error in processPhoneDataSync: ' + e.getMessage());
            Logger.createIntegrationExceptionLog(LOG_TYPE_EXCEPTION, e, 'Error in processPhoneDataSync for object: ' + objectName, null, apiRequestBody, apiResponseBody);
        }
    }
    
    private static Map<String, Object> getMaskedPhoneNumbers(Map<Id, Map<String, PhoneData>> phoneDataMap) {
        Map<Id, Map<String, PhoneData>> resultMap = new Map<Id, Map<String, PhoneData>>();
        List<String> allPhoneNumbers = new List<String>();
        Map<String, List<PhoneReference>> phoneToReferencesMap = new Map<String, List<PhoneReference>>();
        String requestBody = '';
        String responseBody = '';
        
        for (Id recordId : phoneDataMap.keySet()) {
            
            
            Map<String, PhoneData> recordData = phoneDataMap.get(recordId);
            
            for (String phoneField : recordData.keySet()) {
                PhoneData data = recordData.get(phoneField);
                
                if (String.isNotBlank(data.formattedPhone)) {
                    allPhoneNumbers.add(data.formattedPhone);
                    
                    PhoneReference ref = new PhoneReference();
                    ref.recordId = recordId;
                    ref.phoneField = phoneField;
                    ref.phoneData = data;
                    
                    if (!phoneToReferencesMap.containsKey(data.formattedPhone)) {
                        phoneToReferencesMap.put(data.formattedPhone, new List<PhoneReference>());
                    }
                    phoneToReferencesMap.get(data.formattedPhone).add(ref);
                }
            }
        }
        
        System.debug('All phone numbers to process: ' + allPhoneNumbers);
        
        List<Map<String, String>> requestList = new List<Map<String, String>>();
        for (String phone : allPhoneNumbers) {
            requestList.add(new Map<String, String>{'PhoneNumber' => phone});
        }
        
        requestBody = JSON.serialize(requestList);
        
        Map<String, String> phoneToTokenMap = CTI_PhoneMaskingBulkAPI.getMaskedNumbers(allPhoneNumbers);
        
        responseBody = JSON.serialize(phoneToTokenMap);
        
        for (String phoneNumber : phoneToReferencesMap.keySet()) {
            String token = phoneToTokenMap.get(phoneNumber.startsWith('+') ? phoneNumber.substring(1): phoneNumber);
            
            if (String.isNotBlank(token)) {
                for (PhoneReference ref : phoneToReferencesMap.get(phoneNumber)) {
                    ref.phoneData.maskedPhone = token;
                    
                    if (!resultMap.containsKey(ref.recordId)) {
                        resultMap.put(ref.recordId, new Map<String, PhoneData>());
                    }
                    resultMap.get(ref.recordId).put(ref.phoneField, ref.phoneData);
                }
            }
        }
        
        return new Map<String, Object>{
            'resultMap' => resultMap,
                'requestBody' => requestBody,
                'responseBody' => responseBody};
                    }
    
    private static void updateRecords(Map<Id, Map<String, PhoneData>> phoneDataMap, String objectName) {
        
        try {
            Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(objectName);
            List<SObject> recordsToUpdate = new List<SObject>();
            
            if (sObjectType == null) {
                System.debug('Invalid object name: ' + objectName);
                return;
            }
            
            for (Id recordId : phoneDataMap.keySet()) {
                Map<String, PhoneData> recordData = phoneDataMap.get(recordId);
                SObject recordToUpdate = sObjectType.newSObject(recordId);
                boolean hasUpdates = false;
                
                for (String phoneField : recordData.keySet()) {
                    PhoneData data = recordData.get(phoneField);
                    
                    if (String.isNotBlank(data.maskedField) && String.isNotBlank(data.maskedPhone)) {
                        recordToUpdate.put(data.maskedField, data.maskedPhone);
                        hasUpdates = true;
                    }
                }
                
                if (hasUpdates) {
                    recordsToUpdate.add(recordToUpdate);
                }
                system.debug('recordsToUpdate '+recordsToUpdate);
            }
            
            if (!recordsToUpdate.isEmpty()) {
                try {
                    Database.SaveResult[] saveResults = Database.update(recordsToUpdate, false);
                    
                    for (Database.SaveResult sr : saveResults) {
                        if (!sr.isSuccess()) {
                            for (Database.Error err : sr.getErrors()) {
                                Logger.createIntegrationLog(
                                    LOG_TYPE_EXCEPTION,
                                    JSON.serialize(recordsToUpdate),
                                    JSON.serialize(err),
                                    'Failed to update record: ' + err.getMessage(),
                                    sr.getId(),
                                    'CTI_PhoneMaskingHelper',
                                    'CTI_PhoneMaskingHelper',
                                    'Failed - DML Error',
                                    true
                                );
                            }
                        }
                    }
                    
                } catch (Exception e) {
                    System.debug('Update Error: ' + e.getMessage() + ' at line ' + e.getLineNumber());
                    Logger.createIntegrationExceptionLog(
                        LOG_TYPE_EXCEPTION,
                        e,
                        'Error updating records for object: ' + objectName,
                        null,
                        JSON.serialize(new Map<String, Object>{'records' => recordsToUpdate}),
                        JSON.serialize(new Map<String, Object>{'error' => e.getMessage()})
                    );
                }
            }
        } catch (Exception e) {
            System.debug('Error in updateRecords: ' + e.getMessage() + ' at line ' + e.getLineNumber());
        }
    }
    
    
    public static List<Genesys_ClickToDial_Metadata__mdt> getMetadata(String objectName) {
        return [SELECT Id, DeveloperName, Label, Object_Name__c, Country_Code__c, Phone_Field__c, Masked_Phone_Field__c
                FROM Genesys_ClickToDial_Metadata__mdt
                WHERE Object_Name__c = :objectName
                AND Active__c = true
                ORDER BY Phone_Field__c];
    }
}