public class BulkPDCsUploadController {

    public class FileUpsertResponse {
        @AuraEnabled public Boolean isSuccess { get; set; }
        @AuraEnabled public Integer noOfSuccessRecords { get; set; }
        @AuraEnabled public Integer noOfFailedRecords { get; set; }
        @AuraEnabled public String apexError { get; set; }
        @AuraEnabled public List<FailedRecordsWrapper> failedRecords { get; set; }
    }

    public class FailedRecordsWrapper {
        @AuraEnabled public String unitCode { get; set; }
        @AuraEnabled public List<String> errorFields { get; set; }
        @AuraEnabled public String errorMessage { get; set; }
    }

    @AuraEnabled
    public static FileUpsertResponse upsertPDCs(String jsonData, String recordIds, String operation) {
        String objectType = 'Receipt__c';
        FileUpsertResponse response = new FileUpsertResponse();
        response.failedRecords = new List<FailedRecordsWrapper>();
        Date todayDate = Date.today();

        try {
            // Metadata mapping
            Map<String, Bulk_Records_Upload_Metadata__mdt> labelToApiMap = new Map<String, Bulk_Records_Upload_Metadata__mdt>();
            for (Bulk_Records_Upload_Metadata__mdt metadata : [
                SELECT MasterLabel, Field_API_Name__c, Field_Label__c, Data_type__c, Object_Type__c, Header_Name__c, Header_Unique_Name__c
                FROM Bulk_Records_Upload_Metadata__mdt
                WHERE Object_Type__c = 'PDC'
            ]) {
                labelToApiMap.put(metadata.Header_Name__c, metadata);
            }

            // Deserialize JSON
            Map<String, Object> dataMap = (Map<String, Object>) JSON.deserializeUntyped(jsonData);
            List<Object> pdcObjects = (List<Object>) dataMap.get('PDCs');
            System.debug('pdcObjects==>'+JSON.serializePretty(pdcObjects));

            // Extract SB Numbers
            Set<String> sbNumbers = new Set<String>();
            for (Object obj : pdcObjects) {
                Map<String, Object> row = (Map<String, Object>) obj;
                String sb = (String) row.get('SB Number');
                if (String.isNotBlank(sb)) sbNumbers.add(sb);
            }

            // Query CU Map
            Map<String, Customer_Unit__c> cuMap = new Map<String, Customer_Unit__c>();
            if (!sbNumbers.isEmpty()) {
                for (Customer_Unit__c cu : [
                    SELECT Id, Sales_Booking__c, Sales_Booking__r.Name
                    FROM Customer_Unit__c
                    WHERE Sales_Booking__r.Name IN :sbNumbers
                ]) {
                    cuMap.put(cu.Sales_Booking__r.Name, cu);
                }
            }

            Map<String, Schema.SObjectField> fieldMap = Schema.getGlobalDescribe().get(objectType).getDescribe().fields.getMap();
            List<SObject> recordsToUpsert = new List<SObject>();
            Integer recRow = 1;

            for (Object obj : pdcObjects) {
                Map<String, Object> recordData = (Map<String, Object>) obj;
                recRow++;

                String sbNumber = (String) recordData.get('SB Number');
                String chequeDateStr = (String) recordData.get('Maturity Date');
                String chequeNumber = (String) recordData.get('Check Number');
                String chequeType = (String) recordData.get('Cheque Type');
                String chequeAmountStr = (String) recordData.get('Payment Amount');

                Date chequeDate;
                Decimal chequeAmount;
                List<String> errorFields = new List<String>();
                String errorMessage = '';

                try {
                    chequeDateStr = chequeDateStr != null ? chequeDateStr.trim() : null;
                    chequeDate = String.isNotBlank(chequeDateStr) ? Date.valueOf(chequeDateStr) : null;
                } catch (Exception e) {
                    chequeDate = null;
                }

                try {
                    chequeAmount = String.isNotBlank(chequeAmountStr) ? Decimal.valueOf(chequeAmountStr.trim()) : null;
                } catch (Exception e) {
                    chequeAmount = null;
                    errorFields.add('Payment Amount');
                    errorMessage += 'Invalid Payment Amount. ';
                }

                if (String.isBlank(sbNumber)) {
                    errorFields.add('SB Number');
                    errorMessage += 'SB Number is mandatory. ';
                }
                if (chequeDate == null || chequeDate <= todayDate) {
                    if (chequeDate == null) {
                        errorFields.add('Maturity Date');
                        errorMessage += 'Maturity Date:'+chequeAmountStr+' is invalid(valid formatt:yyyy-mm-dd) or missing. ';
                    } else if (chequeDate <= todayDate) {
                        errorFields.add('Maturity Date');
                        errorMessage += 'Maturity Date cannot be in the current date/past. ';
                    }
                }
                if (String.isBlank(chequeNumber)) {
                    errorFields.add('Check Number');
                    errorMessage += 'Check Number is mandatory. ';
                }
                if (String.isBlank(chequeType) || chequeType != 'PDC') {
                    errorFields.add('Cheque Type');
                    errorMessage += 'Cheque Type must be "PDC". ';
                }
                if (chequeAmount == null || chequeAmount <= 0) {
                    errorFields.add('Payment Amount');
                    errorMessage += 'Payment Amount is required and must be greater than 0. ';
                }
                if (!cuMap.containsKey(sbNumber) || cuMap.get(sbNumber).Sales_Booking__c == null) {
                    errorFields.add('SB Number');
                    errorMessage += 'Sales Booking not found for SB Number. ';
                }

                if (!errorFields.isEmpty()) {
                    FailedRecordsWrapper frw = new FailedRecordsWrapper();
                    frw.unitCode = sbNumber;
                    frw.errorFields = errorFields;
                    frw.errorMessage = 'Row ' + recRow + ': ' + errorMessage;
                    response.failedRecords.add(frw);
                    continue;
                }

                // Valid record
                SObject newRecord = Schema.getGlobalDescribe().get(objectType).newSObject();

                if (cuMap.containsKey(sbNumber)) {
                    Customer_Unit__c cu = cuMap.get(sbNumber);
                    newRecord.put('Sales_Booking__c', cu.Sales_Booking__c);
                    newRecord.put('Customer_Unit__c', cu.Id);
                }

                newRecord.put('GL_Date__c', todayDate);
                newRecord.put('Receipt_Date__c', todayDate);

                for (String label : labelToApiMap.keySet()) {
                    if (recordData.containsKey(label)) {
                        String apiName = labelToApiMap.get(label).Field_API_Name__c;
                        String dataType = labelToApiMap.get(label).Data_Type__c;
                        Object value = recordData.get(label);

                        if (fieldMap.containsKey(apiName)) {
                            try {
                                Object castedValue = castValue(value, dataType);
                                newRecord.put(apiName, castedValue);
                            } catch (Exception ex) {
                                // Log or silently skip invalid cast
                            }
                        }
                    }
                }

                recordsToUpsert.add(newRecord);
            }
            Savepoint sp = Database.setSavepoint();
            if (!recordsToUpsert.isEmpty() && response.failedRecords.isEmpty()) {
                Database.UpsertResult[] results = Database.upsert(recordsToUpsert, true);
                for (Integer i = 0; i < results.size(); i++) {
                    if (!results[i].isSuccess()) {
                        Database.rollback(sp);
                        Map<String, Object> originalRow = (Map<String, Object>) pdcObjects[i];
                        String sbNumber = (String) originalRow.get('SB Number');
                        Database.Error[] errs = results[i].getErrors();

                        for (Database.Error err : errs) {
                            FailedRecordsWrapper frw = new FailedRecordsWrapper();
                            frw.unitCode = sbNumber;
                            frw.errorFields = err.getFields();
                            frw.errorMessage = err.getMessage();
                            response.failedRecords.add(frw);
                        }
                    }
                }
            }

            response.noOfSuccessRecords = recordsToUpsert.size() - response.failedRecords.size();
            response.noOfFailedRecords = response.failedRecords.size();
            response.isSuccess = response.noOfFailedRecords == 0;

        } catch (Exception e) {
            response.isSuccess = false;
            response.apexError = e.getMessage();
        }

        return response;
    }

    public static Object castValue(Object value, String fieldType) {
        if (value == null) return null;
        String stringValue = value.toString();

        if (fieldType == 'Currency' || fieldType == 'Double' || fieldType == 'Percentage') {
            return Decimal.valueOf(stringValue);
        } else if (fieldType == 'Integer') {
            return Integer.valueOf(stringValue);
        } else if (fieldType == 'Date') {
            return Date.ValueOf(stringValue);
        } else if (fieldType == 'DateTime') {
            return Datetime.valueOfGmt(stringValue);
        } else if (fieldType == 'Boolean') {
            return Boolean.valueOf(stringValue);
        } else {
            return value;
        }
    }
}