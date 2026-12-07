/*
* Name: GenerateAgencyTerminationController.apxc
* Author: Sujata.Moharana@dxfuturetech.com
* Description: This is a controller class to call the drawloop method, which generates Termination documents for Agency.
* Created Date: 13th Jan 2025
* Last modified Date:
*/

public class GenerateAgencyTerminationController {

        public GenerateAgencyTerminationController() {}

   
    @AuraEnabled(cacheable=true)
    public static String generateTerminationNotice(String agencyId) {
        System.debug('agencyId ::::: ' + agencyId);
        String result = 'error';

        try {
            
            List<Agency__c> agencyList = [SELECT Id, Name FROM Agency__c WHERE Id = :agencyId];

            if (!agencyList.isEmpty()) {
                String name = agencyList[0].Name;
                System.debug('Calling CreateDrawloopDoc.createTerminationDoc method');
                
                
                CreateDrawloopDoc.createDoc(new Set<Id>{agencyList[0].Id}, name, null, null, 'Agency Termination');
                System.debug('CreateDrawloopDoc.createTerminationDoc method called');
                
               
                result = 'success';
            } else {
                result = 'No Agency found for the given Id.';
            }
        } catch (Exception e) {
            
            result = 'Error: ' + e.getMessage();
            System.debug('Error in generateTerminationNotice: ' + e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }

        
        return result;
    }
}