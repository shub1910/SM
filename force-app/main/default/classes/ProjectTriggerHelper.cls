/********************************************************************************
 * Class Name   : ProjectTriggerHelper.cls
 * Created date : 23-10-2025
 * Created by   : Adarsh Puthalath
 * Description  : Trigger helper for Project__c object
 * 
 * Version  | Modified Date | Modified By      |  Description
 * ------------------------------------------------------------------------------
 * 1.0      | 23-10-2025    | Adarsh Puthalath | Initial version
 *************************************************************************************/
public with sharing class ProjectTriggerHelper {

    public static void reraRegistrationFlagUpdateValidation(Map<Id, Project__c> newMap, Map<Id, Project__c> oldMap) {
        Set<Id> projectIdsToValidateBankDetails = new Set<Id>();
        for(Project__c newProj : newMap.values()) {
            if(newProj.Registered_with_RERA__c == 'Yes' && newProj.Registered_with_RERA__c != oldMap.get(newProj.Id).Registered_with_RERA__c) {
                if(String.isBlank(newProj.RERA_Registration_Number__c)) {
                    newProj.addError('For projects registered with RERA, RERA Registration Number is mandatory.');
                }else{
                    projectIdsToValidateBankDetails.add(newProj.Id);
                }
            } 
        }

        for(Project__c proj : [select id,Registered_with_RERA__c,RERA_Registration_Number__c,
                               (select id from Bank_Masters__r where (Account_Type__c = 'Escrow Account' OR 
                               (Account_Type__c = 'Corporate Account' AND Project__r.Property_Status__c = 'Ready')) AND Active__c = true) 
                               from Project__c where id IN :projectIdsToValidateBankDetails]) 
        {
            if(proj.Bank_Masters__r == null || proj.Bank_Masters__r.isEmpty()) {
                newMap.get(proj.Id).addError('For projects registered with RERA, Escrow Account details are required.');
            }
        }
    }

    public static void constructionUpdateEmailTriggerToCust(List<Project__c> newValues, Map<Id, Project__c> oldMap){
        Set<Id> validProjIds = new Set<Id>();
        for(Project__c proj : newValues) {
            if(proj.Construction_Update_to_Customers__c && 
                proj.Construction_Update_to_Customers__c != oldMap.get(proj.Id).Construction_Update_to_Customers__c)
            {
                validProjIds.add(proj.Id);
            }
        }

        if(!validProjIds.isEmpty()){
            Id jobId = Database.executeBatch(new ConstructionUpdateToCustomersBatch(validProjIds), 50);
        }
    }
}