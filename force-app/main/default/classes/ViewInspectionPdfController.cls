/*******************************************************************************************
 * Class Name: ViewInspectionPdfController
 * Description: This class is used to get the Snags records related to the customer unit.
 * Created By: DX Future Tech team
 * Created On: 18-07-2025
 ******************************************************************************************/
public with sharing class ViewInspectionPdfController {
    @AuraEnabled(cacheable=true)
    public static Decimal getFpId(Id caseId){
        List<SNAGs__c> snag = [SELECT Id, FPId__c 
                         FROM SNAGs__c 
                         WHERE Case__c =:caseId 
                         LIMIT 1];
        if(!snag.isEmpty()){
            return snag[0].FPId__c;
        }else{
            return null;
        }
    }
}