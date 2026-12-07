/*
 * Name:  GenerateEOILWCController.apxc
 * Author: Sujata.Moharana@dxfuturetech.com
 * Description: this is a controller class to call the drawloop method , which generated EOI documents.
 * Created Date: 13th Dec 2024
 * Last modified Date:
 * 
 * */

public with sharing class GenerateEOILWCController {

    public GenerateEOILWCController() {

    }

    @AuraEnabled(cacheable=true)
    public static String getEOIDataAndGenerateEOI(String eOIId) {
        System.debug('eOIId ::::: ' + eOIId);
        String result = 'error';
        //Map<Id, EOI__c> eOIMap = new Map<Id, EOI__c>(); 

        try {
            
            List<EOI__c> eOIList = [SELECT Id, Project__r.Project_Code__c FROM EOI__c WHERE Id = :eOIId];
            
            if (!eOIList.isEmpty()) {
                 // eOIMap = new Map<Id, EOI__c>(eOIList);
                  String projectCode = eOIList[0].Project__r.Project_Code__c;
                 system.debug('projectCode.....' +projectCode);
                System.debug('Calling CreateDrawloopDoc.createEOIDoc method');
                 CreateDrawloopDoc.createEOIDoc(new Set<Id>{eOIList[0].Id}, projectCode, 'EOI');
                 System.debug('CreateDrawloopDoc.createEOIDoc method called');
                
                result = 'success';
            } else {
                result = 'No EOI found for the given Id.';
            }
        } catch (Exception e) {
            result = 'Error: ' + e.getMessage();
            System.debug('Error in getEOIDataAndGenerateEOI: ' + e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }

        return result;
    }
}