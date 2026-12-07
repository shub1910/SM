public without sharing class FurniturePackageHandler {

    public static Boolean byPassFPtrigger = false;
    public static Id readOnlyR2RecordTypeId = Schema.SObjectType.Furniture_Package__c.getRecordTypeInfosByDeveloperName().get('Read_Only').getRecordTypeId();//K1

    //Modified by Adarsh for FP | 08-01-2026
    public static void handleDefaultDP(List<Furniture_Package__c> newRecords,Map<Id, Furniture_Package__c> oldMap){
        Map<Id, Map<String, Furniture_Package__c>> projectUnitTypeMap = new Map<Id, Map<String, Furniture_Package__c>>();
        Set<Id> projectIds = new Set<Id>();
        Set<Id> excludeIds = new Set<Id>();

        for (Furniture_Package__c fp : newRecords) {
            fp.RecordTypeId =readOnlyR2RecordTypeId;//K1
            if (fp.Default__c != 'Yes') continue;
            
            projectIds.add(fp.Project__c);
            excludeIds.add(fp.Id);

            if (!projectUnitTypeMap.containsKey(fp.Project__c)) {
                projectUnitTypeMap.put(fp.Project__c, new Map<String, Furniture_Package__c>());
            }

            Map<String, Furniture_Package__c> unitTypeMap = projectUnitTypeMap.get(fp.Project__c);

            if (unitTypeMap.containsKey(fp.Unit_Type__c)) {
                fp.addError('Only one Default Furniture Package is allowed per Unit Type in a Project.');
                continue;
            }

            unitTypeMap.put(fp.Unit_Type__c, fp);
        }

        if (projectIds.isEmpty()) return;

        for (Project__c proj : [SELECT Id,(SELECT Id, Unit_Type__c FROM Furniture_Packages__r WHERE Default__c = 'Yes' AND Id NOT IN :excludeIds AND Active__c = true) FROM Project__c WHERE Id IN :projectIds])
        {
            if (!projectUnitTypeMap.containsKey(proj.Id)) continue;

            Map<String, Furniture_Package__c> unitTypeMap = projectUnitTypeMap.get(proj.Id);
            for (Furniture_Package__c existingFP : proj.Furniture_Packages__r) {
                if (unitTypeMap.containsKey(existingFP.Unit_Type__c)) {
                    unitTypeMap.get(existingFP.Unit_Type__c).addError('This Furniture Package cannot be set as Default as another Default Furniture Package already exists for the same Unit Type in this Project.');
                }
            }
        }
    }
}