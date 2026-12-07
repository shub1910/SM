public with sharing class DependentPicklistController {

    @AuraEnabled(cacheable=true)
    public static List<Operating_Units__c> getOperatingUnits() {
        return [SELECT Id, Name FROM Operating_Units__c ORDER BY Name];
    }

    @AuraEnabled(cacheable=true)
    public static List<Project__c> getProjectsByOperatingUnit(Id operatingUnitId) {
        return [
            SELECT Id, Name, Project_Code__c 
            FROM Project__c 
            WHERE Operating_Unit__c = :operatingUnitId 
            ORDER BY Name
        ];
    }

    @AuraEnabled
    public static String updateAgencyRecord(List<Project__c> selectedProjects, String selectedOperatingUnit,String agencyId) {
        String response;
        try {
            System.debug('selectedProjects: '+selectedProjects);
            System.debug('selectedOperatingUnit: '+selectedOperatingUnit);
            System.debug('agencyId: '+agencyId);

            Agency__c agency = [SELECT Id, Interested_Project__c, Operating_Unit__c FROM Agency__c WHERE Id=:agencyId LIMIT 1];
            
            agency.Operating_Unit__c = selectedOperatingUnit;
            
            String finalProejctList='';
            for(Project__c p: selectedProjects){
                finalProejctList=finalProejctList == '' ? p.Name :  (finalProejctList+', '+p.Name);
            }
            agency.Interested_Project__c = finalProejctList;
            agency.NOC_Generated__c = true;// Added by Kirti
            update agency;

            // CreateDrawloopDoc.createGenericDoc(new Set<Id>{agencyId}, 'NOC');
            GenerateNOCLWCController.getAgencyAndGenerateNOC(agencyId);
            response = 'Successful';
        } catch (Exception e) {
            response = e.getMessage();
            throw new AuraHandledException('Error updating Agency record: ' + e.getMessage());
        }
        return response;
    }
}