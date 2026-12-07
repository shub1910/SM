// public class BankMasterTriggerHandler {
//     public static void handleBankMasterInsert(List<Bank_Master__c> newBankMasters) {
//         Set<Id> projectIds = new Set<Id>();     
//         for (Bank_Master__c bankMaster :newBankMasters) {
//             if (bankMaster.Project__c != null && bankMaster.Account_Type__c == 'Escrow Account') {
//                 projectIds.add(bankMaster.Project__c);  
//             }
//         }
//           if (projectIds.isEmpty()) {
//             return;
//         }
//         List<Project__c> projectsToUpdate = [
//             SELECT Id, 	Bank_Name__c, Account_IBAN__c ,Bank_Account_Number__c,Bank_Account_Name__c,	Swift_Code__c FROM Project__c WHERE Id IN :projectIds];
//         Map<Id, Bank_Master__c> bankMasterMap = new Map<Id, Bank_Master__c>();
//            for (Bank_Master__c bankMaster : newBankMasters) {
//             if (bankMaster.Project__c != null) {
//                 bankMasterMap.put(bankMaster.Project__c, bankMaster);
//             }
//         }
//         for (Project__c project : projectsToUpdate) {
//             Bank_Master__c relatedBankMaster = bankMasterMap.get(project.Id);
//             if (relatedBankMaster != null) {
//                 project.Bank_Name__c = relatedBankMaster.Name;
//                 project.Account_IBAN__c = relatedBankMaster.IBAN__c;
//                 project.Bank_Account_Number__c = relatedBankMaster.Account__c;
//                 project.Bank_Account_Name__c = relatedBankMaster.Account_Name__c;
//                 project.Swift_Code__c = relatedBankMaster.Swift_Code__c;
//             }
//         }
//         if (!projectsToUpdate.isEmpty()) {
//             update projectsToUpdate;
//         }
//     }
// }

/********************************************************************************************************************************************************************************************************************************
* DATE              AUTHOR              VERSION             DESCRIPTION
* 10-JUN-2025       Deepak Patil        1.1                 UPDATED THE CODE LOGIC WITH OPTIMIZED CODE ADN COMMENTED THE EXISTING LOGIC
* 24-JUN-2025       Deepak Patil        1.2                 UPDATED MAPPING FOR BANK ACCOUNT NAME ON PROJECT FROM BANK MASTER
*********************************************************************************************************************************************************************************************************************************/
public without sharing class BankMasterTriggerHandler {

    public static void handleBankMasterInsert(List<Bank_Master__c> newBankMasters, Map<Id, Bank_Master__c> newBmMap, Boolean isInsert, Map<Id, Bank_Master__c> oldBmMap) {
        Set<Id> projectIds = new Set<Id>();
        Set<Id> updatedBankMasterIds = new Set<Id> ();
        // Step 1: Collect relevant project IDs from the trigger context
        for (Bank_Master__c bankMaster :newBankMasters) {
            Boolean checkFieldConditions = false;
            if(isInsert && bankMaster.Account_Type__c == 'Escrow Account') {
                checkFieldConditions = bankMaster.Print_on_SPA__c == true;
                updatedBankMasterIds.add(bankMaster.Id);
            } else if(bankMaster.Print_on_SPA__c == true && oldBmMap.get(bankMaster.Id).Print_on_SPA__c == false && bankMaster.Account_Type__c == 'Escrow Account') {
                checkFieldConditions = bankMaster.Print_on_SPA__c == true;
                updatedBankMasterIds.add(bankMaster.Id);
            }
            if (bankMaster.Project__c != null && bankMaster.Account_Type__c == 'Escrow Account' && checkFieldConditions) {
                projectIds.add(bankMaster.Project__c);
            }
        }
        if (projectIds.isEmpty()) {
            return;
        }

        List<Project__c> projectList = [SELECT Id, Name, Bank_Name__c, Account_IBAN__c, Bank_Account_Number__c, Bank_Account_Name__c, Swift_Code__c, (SELECT Id, Name, IBAN__c, Account__c, Bank_Account_Name__c, Swift_Code__c, Project__c, LastModifiedDate, Bank_Branch__r.Swift_Code__c, Account_Name__c FROM Bank_Masters__r WHERE Account_Type__c = 'Escrow Account' AND Active__c = TRUE ORDER BY LastModifiedDate DESC LIMIT 1) 
                                        FROM Project__c WHERE Id IN:projectIds LIMIT 50000];

        for(Project__c project :projectList) {
            if(!project.Bank_Masters__r.isEmpty()) {
                for(Bank_Master__c latestBM :project.Bank_Masters__r) {
                    project.Bank_Name__c = latestBM.Name;
                    project.Account_IBAN__c = latestBM.IBAN__c;
                    project.Bank_Account_Number__c = latestBM.Account__c;
                    project.Bank_Account_Name__c = latestBM.Bank_Account_Name__c;
                    project.Swift_Code__c = latestBM.Bank_Branch__r.Swift_Code__c; 
                }
            }
        }


        if (!projectList.isEmpty()) {
            UPDATE projectList;

            List<Bank_Master__c> relatedBankMasters = [SELECT Id, Print_on_SPA__c FROM Bank_Master__c WHERE Id NOT IN :updatedBankMasterIds AND Project__c IN :projectIds AND Account_Type__c = 'Escrow Account'];
            if(!relatedBankMasters.isEmpty()) { 
                for(Bank_Master__c bankMaster :relatedBankMasters) {
                    bankMaster.Print_on_SPA__c = FALSE;
                }
                UPDATE relatedBankMasters;
            }
        }
    }
}