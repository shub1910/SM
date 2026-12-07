public with sharing class TASAllocationController {
    
    public class FileUpsertResponse {
        @AuraEnabled public Boolean isSuccess { get; set; }
        @AuraEnabled public Integer noOfSuccessRecords { get; set; }
        @AuraEnabled public Integer noOfFailedRecords { get; set; }
        @AuraEnabled public List<FailedRecordsWrapper> failedRecords { get; set; }
    }

    public class FailedRecordsWrapper {
        @AuraEnabled public String rowIdentifier { get; set; }
        @AuraEnabled public String errorMessage { get; set; }
    }

    @AuraEnabled
    public static FileUpsertResponse insertTASRecords(String jsonString, Boolean isValidateOnly) {
        System.debug(jsonString);
        FileUpsertResponse response = new FileUpsertResponse();
        response.failedRecords = new List<FailedRecordsWrapper>();
        List<TAS_Allocation__c> tasToInsert = new List<TAS_Allocation__c>();
        
       // try {
            List<Object> dataList = (List<Object>) JSON.deserializeUntyped(jsonString);
            
            Set<String> SBNumbers = new Set<String>();
            Set<String> unitNames = new Set<String>();
            Set<String> PaymentRefs = new Set<String>();

            for (Object obj : dataList) {
                Map<String, Object> row = (Map<String, Object>) obj;
                // Changed 'SB Number' to 'SBNumber' to be consistent with LWC mapping and line 62
                if(row.get('SBNumber') != null) SBNumbers.add(String.valueOf(row.get('SBNumber')).trim());
                if(row.get('UnitNumber') != null) unitNames.add(String.valueOf(row.get('UnitNumber')).trim());
                if(row.get('PaymentRef') != null) PaymentRefs.add(String.valueOf(row.get('PaymentRef')).trim());
            }

            System.debug('SBNumbers >>'+SBNumbers.size());
            System.debug('unitNames >>'+unitNames.size());
            System.debug('PaymentRefs >>'+PaymentRefs.size());

            Map<String, Id> sbMap = new Map<String, Id>();
            for(Sales_Booking__c sb : [SELECT Id, Name FROM Sales_Booking__c WHERE Name IN :SBNumbers]) sbMap.put(sb.Name, sb.Id);

            Map<String, Customer_Unit__c > unitMap = new Map<String, Customer_Unit__c >();
            Map<String, String > unitSBMap = new Map<String, string >();            
            Map<String, String > unitProjectMap = new Map<String, string >();       
            Map<String, String > unitInventoryMap = new Map<String, string >();            
            // OLD CODE - COMMENTED OUT
            // for(Customer_Unit__c u : [SELECT Id,Name,Sales_Booking__c,Sales_Booking__r.name ,Inventory__c,Project__c FROM Customer_Unit__c WHERE Name IN :unitNames And Unit_Active__c = 'Yes' order by createdDate desc limit 1]){
            // NEW CODE - Removed limit 1 and changed to order by createdDate ASC so the map keeps the latest duplicate unit
            for(Customer_Unit__c u : [SELECT Id,Name,Sales_Booking__c,Sales_Booking__r.name ,Inventory__c,Project__c FROM Customer_Unit__c WHERE Name IN :unitNames And Unit_Active__c = 'Yes' order by createdDate ASC]){
                unitMap.put(u.Name, u);
                unitSBMap.put(u.Name, u.Sales_Booking__r.name);
                unitProjectMap.put(u.Name, u.Project__c);
                unitInventoryMap.put(u.Name, u.Inventory__c);
            } 

            Map<String, Id> receiptMap = new Map<String, Id>();
            for(Receipt__c r : [SELECT Id, Name , Payment_ReferenceId__c, Customer_Unit__c FROM Receipt__c WHERE Payment_ReferenceId__c IN :PaymentRefs]) receiptMap.put(r.Payment_ReferenceId__c, r.Id);

            Integer rowNum = 2;
            for (Object obj : dataList) {
                Map<String, Object> row = (Map<String, Object>) obj;
                List<String> rowErrors = new List<String>();
                
                String SBNumber = row.get('SBNumber') != null ? String.valueOf(row.get('SBNumber')).trim() : '';
                String UnitNumber = row.get('UnitNumber') != null ? String.valueOf(row.get('UnitNumber')).trim() : '';
                String amtStr = row.get('Amount') != null ? String.valueOf(row.get('Amount')).trim() : '';
                String PaymentRef = row.get('PaymentRef') != null ? String.valueOf(row.get('PaymentRef')).trim() : '';
                
                if(String.isBlank(amtStr)) {
                    rowErrors.add('Amount is required');
                }
                if(String.isBlank(PaymentRef)) {
                    rowErrors.add('PaymentRef is required');
                }
                if(String.isBlank(UnitNumber) || !unitMap.containsKey(UnitNumber)) {
                    rowErrors.add('UnitNumber not found: ' + UnitNumber);
                }

                // Previously 'if(String.isBlank(UnitNumber))', which caused NullPointerException and bypassed validation for valid units.
                if(String.isNotBlank(UnitNumber) && unitMap.containsKey(UnitNumber) && (unitMap.get(UnitNumber).Sales_Booking__c != sbMap.get(SBNumber))) {
                    rowErrors.add('Unit SB Number not Match with Given Salesbooking: ' + SBNumber);
                }
                
                if (!rowErrors.isEmpty()) {
                    FailedRecordsWrapper fr = new FailedRecordsWrapper();
                    fr.rowIdentifier = 'Row ' + rowNum;
                    fr.errorMessage = String.join(rowErrors, ', ');
                    response.failedRecords.add(fr);
                }
                 else if (!isValidateOnly) {
                    TAS_Allocation__c tas = new TAS_Allocation__c();

                
                    tas.Customer_Unit__c = unitMap.containsKey(String.valueOf(row.get('UnitNumber')).trim()) ? unitMap.get(String.valueOf(row.get('UnitNumber')).trim()).Id : null;
                    tas.Inventory__c = unitMap.containsKey(String.valueOf(row.get('UnitNumber')).trim()) ? unitMap.get(String.valueOf(row.get('UnitNumber')).trim()).Inventory__c : null;
                    tas.Sales_Booking__c = unitMap.containsKey(String.valueOf(row.get('UnitNumber')).trim()) ? unitMap.get(String.valueOf(row.get('UnitNumber')).trim()).Sales_Booking__c : null;
                    tas.Project__c = unitMap.containsKey(String.valueOf(row.get('UnitNumber')).trim()) ? unitMap.get(String.valueOf(row.get('UnitNumber')).trim()).Project__c : null;
                    tas.Receipt__c = row.get('PaymentRef') != null ? receiptMap.get(String.valueOf(row.get('PaymentRef')).trim()) : null;
                   
                    // OLD CODE - COMMENTED OUT
                    // tas.Payment_Type__c = row.get('PropertyType') != null ? String.valueOf(row.get('PropertyType')) : null;
                    // NEW CODE - Map Payment_Type__c to the actual PaymentType ('INFLOW' etc) instead of PropertyType ('Unit' etc)
                    tas.Payment_Type__c = row.get('PaymentType') != null ? String.valueOf(row.get('PaymentType')) : null;
                    tas.PropertyType__c = row.get('PropertyType') != null ? String.valueOf(row.get('PropertyType')) : null;
                    tas.Building_Name__c = row.get('BuildingName') != null ? String.valueOf(row.get('BuildingName')) : null; 
                    tas.Payment_Reference__c = row.get('PaymentRef') != null ? String.valueOf(row.get('PaymentRef')).trim() : '';
                    tas.Payment_Request_Sub_Type__c = row.get('SubType') != null ? String.valueOf(row.get('SubType')) : null;
                    tas.Amount__c = Decimal.valueOf(amtStr);
                    tas.Currency__c = row.get('Currency') != null ? String.valueOf(row.get('Currency')) : 'AED';

                    tas.Payment_Date__c = row.get('Date') != null ? Date.valueOf(String.valueOf(row.get('Date'))) : null;
                    
                                       
                   
                    tasToInsert.add(tas);
                }
                rowNum++;
            }

            if (!isValidateOnly && !tasToInsert.isEmpty()) {
                Database.SaveResult[] results = Database.insert(tasToInsert, false);
                for (Integer i = 0; i < results.size(); i++) {
                    if (!results[i].isSuccess()) {
                        FailedRecordsWrapper fr = new FailedRecordsWrapper();
                        fr.rowIdentifier = 'Row ' + (i + 2);
                        fr.errorMessage = results[i].getErrors()[0].getMessage();
                        response.failedRecords.add(fr);
                    }
                }
            }
            response.noOfSuccessRecords = tasToInsert.size();
            response.noOfFailedRecords = response.failedRecords.size();
            response.isSuccess = (!isValidateOnly && response.noOfFailedRecords == 0);

        
        return response;
    }
}