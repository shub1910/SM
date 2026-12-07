@RestResource(urlMapping='/api/getUnitPreferences/*')
global with sharing class ProjectUnitPreferencesAPI {

    global class UnitPreferenceResponse {
        public String Unit_Type;
        public Decimal Required_Amount_Per_Unit;

        public UnitPreferenceResponse(String unitType, Decimal amount) {
            this.Unit_Type = unitType;
            this.Required_Amount_Per_Unit = amount;
        }
    }

    @HttpGet
    global static void getUnitPreferencesFromProject() {
        RestResponse res = RestContext.response;
        RestRequest req = RestContext.request;
        String projectId = req.params.get('projectId');

        if (String.isBlank(projectId)) {
            res.statusCode = 400;
            res.responseBody = Blob.valueOf('{"error": "Missing search projectId"}');
            return;
        }

        List<Project__c> projects = [
            SELECT Token_Amount_for_Retail_Units__c,
            Token_Amount_for_Commercial_Units__c,
            Unit_Type_wise_Token_Amount__c
            FROM Project__c
            WHERE Id = :projectId
            LIMIT 1
        ];

        if (projects.isEmpty()) {
            res.statusCode = 404;
            res.responseBody = Blob.valueOf('{"error": "No Project Found with this Id"}');
            return;
        }
        project__c proj = projects[0];
        sObject unitPreference = (sObject) Schema.getGlobalDescribe().get('Unit_Preference__c').newSObject();

        List<EOIController.customValueWrapper> picklistValues =
            EOIController.pickListValueDynamically(unitPreference, 'Unit_Preference__c');

        List<UnitPreferenceResponse> responseList = new List<UnitPreferenceResponse>();

        for (EOIController.customValueWrapper pick : picklistValues) {
            String unit = pick.label;
            Decimal amount;

            if (unit == 'Retail') {
                amount = proj.Token_Amount_for_Retail_Units__c;
            } else if (unit == 'Commercial Office') {
                amount = proj.Token_Amount_for_Commercial_Units__c;
            } else {
                amount = proj.Unit_Type_wise_Token_Amount__c;
            }

            responseList.add(new UnitPreferenceResponse(unit, amount));
        }
        res.statusCode = 200;
        res.responseBody = Blob.valueOf(JSON.serialize(responseList));
    }
}