@restResource(urlMapping='/createsnag/*')//***AKISHOR- 18/02/2024 for accepting snag details**********//
global without sharing class createsnag{

    @HttpPost
    global static void createsnag() {
        ResponseWrapper responseObj = new ResponseWrapper();
        String requestBody = RestContext.request.requestBody.toString();
        Map<String,Object> requestMap = (Map<String,Object>) JSON.deserializeUntyped(requestBody);
        Set<String> unitNameSet = new Set<String>();
        Map<String, String> unitNameByIdMap = new Map<String,String>();
        List<SnagWrapper> snagWrapperList = (List<SnagWrapper>) JSON.deserialize(JSON.serialize(requestMap.get('snagList')), List<SnagWrapper>.class);
        List<SNAGs__c> snagListToInsert = new List<SNAGs__c>();
        Boolean recordsFound = false;
        for (SnagWrapper unit : snagWrapperList) {
            if (unit.unitName != null) {
                unitNameByIdMap.put(unit.unitName, '');
            }
        }
        if (!unitNameByIdMap.isEmpty()) {
            for (Customer_Unit__c unit : [
                SELECT Id, Name
                FROM Customer_Unit__c WHERE Name IN :unitNameByIdMap.keySet()
            ]) {
                recordsFound = true;
                unitNameByIdMap.put(unit.Name, unit.Id);
            }
            if (recordsFound) {
                for (SnagWrapper snagObj : snagWrapperList) {
                    if (String.isNotBlank(unitNameByIdMap.get(snagObj.unitName))) {
                        SNAGs__c snag = new SNAGs__c();
                        snag.Customer_Unit__c = unitNameByIdMap.get(snagObj.unitName);
                        snag.Status__c = snagObj.defectStatus;
                        snag.Defect_Id__c = snagObj.defectId;
                        snag.Due_By__c = snagObj.dueBy;
                        snag.Severity__c = snagObj.severity;
                        snag.Snag_Category__c = snagObj.category;
                        snag.Snag_Description__c = snagObj.description;
                        snag.URL__c = snagObj.imageURL;
                        snag.User_Description__c = snagObj.userDescription;
                        snag.Handover_Executive_Name__c = snagObj.raisedBy;
                        //snag.Snag_Created_Date__c = snagObj.raisedDate;
                        snagListToInsert.add(snag);
                    }
                }
                if (!snagListToInsert.isEmpty()) {
                    insert snagListToInsert;
                    responseObj.statusCode = '200';
                    responseObj.status = 'Success';
                    responseObj.errorMessage= snagListToInsert[0].Id;
                }
            }
        }
        if (responseObj.status != 'Success') {
            responseObj.statusCode = '400';
            responseObj.status = 'Error';
            responseObj.errorMessage = 'No unit found to update';
        }
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(responseObj));
        Restcontext.response.statusCode = 200;
    }

    global with sharing class ResponseWrapper {
        global String status;
        global String statusCode;
        global String errorMessage;
    }

    global with sharing class SnagWrapper {
        global String unitName;
        global String defectStatus;
        global String defectId;
        global String severity;
        global String category;
        global String description;
        global Date dueBy;
        global String imageURL;
        global String userDescription;
        global String raisedBy;
        global Date raisedDate;
    }

}