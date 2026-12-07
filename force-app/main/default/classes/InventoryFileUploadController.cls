public class InventoryFileUploadController {

    public class InventoryUpsertResponse{
        @AuraEnabled   public Boolean isSuccess {get; set;}
        @AuraEnabled   public Integer noOfSuccessRecords {get; set;}
        @AuraEnabled   public Integer noOfFailedRecords {get; set;}
        @AuraEnabled   public Integer noOfSuccessfulRecords {get; set;}
        @AuraEnabled   public String apexError {get; set;}
        @AuraEnabled   public List<FailedRecordsWrapper> failedRecords {get; set;}
    }

    public class FailedRecordsWrapper{
        @AuraEnabled   public String unitCode {get; set;}
        @AuraEnabled   public List<String> errorFields {get; set;}
        @AuraEnabled   public String errorMessage {get; set;}
    }

    @AuraEnabled
    public static InventoryUpsertResponse upsertInventories(String jsonData ,String recordIds, String operation){
        String buildingId = recordIds;
        String objectType = 'Inventory__c';
        try {
            Map<String, String> floorsMap = new Map<String, String>();
            for (Floor__c floor : [SELECT Id, Name FROM Floor__c WHERE Building__c = :buildingId]) {
                floorsMap.put(floor.Name, floor.Id);
            }
            Id projectId;
            if (buildingId != null) {
                Building__c build = [SELECT Project__c FROM Building__c WHERE Id = :buildingId];
                projectId = build.Project__c;
            }
            List<Inventory_Upload_Metadata__mdt> metadataList = [SELECT MasterLabel, Field_API_Name__c FROM Inventory_Upload_Metadata__mdt];
            Map<String, String> labelToApiMap = new Map<String, String>();
            for (Inventory_Upload_Metadata__mdt metadata : metadataList) {
                labelToApiMap.put(metadata.MasterLabel, metadata.Field_API_Name__c);
            }
            Map<String, Object> dataMap = (Map<String, Object>) JSON.deserializeUntyped(jsonData);
            List<Object> inventoryObjects = (List<Object>) dataMap.get('inventories');
            List<Map<String, Object>> dataList = new List<Map<String, Object>>();
            for (Object invObj : inventoryObjects) {
                dataList.add((Map<String, Object>) invObj);
            }
            System.debug('DataList Size: ' + dataList.size());
            Set<String> unitCodes = new Set<String>();
            for (Map<String, Object> recordData : dataList) {
                if (recordData.containsKey('Unit Code')) {
                    unitCodes.add(recordData.get('Unit Code').toString());
                }
            }

            Map<String, Inventory__c> unitCodeMap = new Map<String, Inventory__c>();
            if (!unitCodes.isEmpty()) {
                for (Inventory__c inv : [SELECT Id, Unit_Code__c FROM Inventory__c WHERE Unit_Code__c IN :unitCodes]) {
                    unitCodeMap.put(inv.Unit_Code__c, inv);
                }
            }
            Integer noOfSuccessfulRecords = 0;
            Integer noOfFailedRecords = 0;
            List<SObject> recordsToUpsert = new List<SObject>();
            Map<String, Schema.SObjectField> fieldMap = Schema.getGlobalDescribe().get(objectType).getDescribe().fields.getMap();
            for (Map<String, Object> recordData : dataList) {
                SObject newRecord = Schema.getGlobalDescribe().get(objectType).newSObject();

                for (String label : labelToApiMap.keySet()) {
                    if (!recordData.containsKey(label)) continue;
                    String apiName = labelToApiMap.get(label);
                    Object value = recordData.get(label);
                    Schema.SObjectField fieldToken = fieldMap.get(apiName);
                    Schema.DisplayType fieldType = fieldToken.getDescribe().getType();

                    if (apiName == 'Unit_Code__c'){
                        if(unitCodeMap.containsKey(value.toString())) {
                            newRecord.put('Id', unitCodeMap.get(value.toString()).Id);
                        } else {
                            newRecord.put(apiName, value);
                        }
                    } else if (apiName == 'Floor__c') {
                        if(floorsMap.containsKey(value.toString())){
                            newRecord.put(apiName, floorsMap.get(value.toString()));
                        }
                        newRecord.put('Building__c', buildingId);
                        newRecord.put('Project__c', projectId);
                    } else {
                        newRecord.put(apiName, castValue(value, fieldType));
                    }
                }
                recordsToUpsert.add(newRecord);
            }
            if (!recordsToUpsert.isEmpty()) {
                Database.UpsertResult[] results = Database.upsert(recordsToUpsert, false);
                system.debug('results==>' + results);
                List<Exception__c> exceptionRecords = new List<Exception__c>();
                for (Integer i = 0; i < results.size(); i++) {
                    if(results[i].isSuccess()) {
                        noOfSuccessfulRecords++;
                    }
                    else if(!results[i].isSuccess()) {
                        noOfFailedRecords++;
                        Database.Error error = results[i].getErrors()[0];
                        Exception__c exc = new Exception__c();
                        exc.Log_Type__c = 'EXCEPTION';
                        exc.Class_Name__c = 'InventoryUploadController2';
                        exc.Method_Name__c = 'execute';
                        exc.Message__c = 'Unit Code failed: ' + recordsToUpsert[i].get('Unit_Code__c') + ' - Error: ' + error.getMessage();
                        exc.Sobject_Id__c = buildingId;
                        exc.Building__c = buildingId;
                        exceptionRecords.add(exc);
                    }
                }
                if (!exceptionRecords.isEmpty()) {
                    insert exceptionRecords;
                }
            }
            InventoryUpsertResponse response =new InventoryUpsertResponse();
            response.isSuccess=true;
            response.noOfFailedRecords=noOfFailedRecords;
            response.noOfSuccessfulRecords = noOfSuccessfulRecords;
            return response;
        } catch(Exception e){
            system.debug('INSIDE CATCH PART');
            system.debug('Exception Type: ' + e.getTypeName());
            system.debug('Exception ' + e.getMessage());
            system.debug('Line Number ' + e.getLineNumber());
            system.debug(e.getMessage());
            InventoryUpsertResponse response= new InventoryUpsertResponse();
            response.isSuccess=false;
            response.apexError= e.getMessage();
            return response;
        }
    }

    public static Object castValue(Object value, Schema.DisplayType fieldType) {
        if (value == null) return null;
        String stringValue = value.toString();
        if (fieldType == Schema.DisplayType.CURRENCY ||
            fieldType == Schema.DisplayType.DOUBLE ||
        fieldType == Schema.DisplayType.PERCENT) {
            return Decimal.valueOf(stringValue);
        } else if (fieldType == Schema.DisplayType.INTEGER) {
            return Integer.valueOf(stringValue);
        } else if (fieldType == Schema.DisplayType.DATE) {
            return Date.parse(stringValue);
        } else if (fieldType == Schema.DisplayType.DATETIME) {
            return Datetime.valueOfGmt(stringValue);
        } else if (fieldType == Schema.DisplayType.BOOLEAN) {
            return Boolean.valueOf(stringValue);
        } else {
            return value;
        }
    }
}