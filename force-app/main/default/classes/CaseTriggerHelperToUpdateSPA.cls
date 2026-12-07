public class CaseTriggerHelperToUpdateSPA {
    
    public static void updateSPASignedOnCase(List<Case> caseList ,Map<Id,Case> oldMap){
        List<Case> filteredCase = new List<Case>();
        Map<Id,Id> caseIdVsUnitMap = new Map<Id,Id>();
        string documentTypeforlikeQuery = '%'+'SPA'+'%';
        Map<Id,RecordType> caseRecordTypes = new Map<Id,RecordType>([SELECT Id, Name FROM RecordType WHERE SObjectType = 'Case' 
                                             AND (DeveloperName = 'Addition_of_Joint_Buyer' 
                                             OR DeveloperName = 'Deletion_of_Joint_Buyer')]);
                                            
        for(Case caseObj :caseList){
            if(oldMap.get(caseObj.id).Is_SPA_Generated__c == false 
               && caseObj.Is_SPA_Generated__c && caseRecordTypes.containsKey(caseObj.RecordTypeId)){
                filteredCase.add(caseObj);
                
                caseIdVsUnitMap.put(caseObj.id,caseObj.Existing_Customer_Unit__c);
            }
        }
        if(filteredCase.size() > 0){
        List<ContentDocumentLink> sourceLinks = [SELECT ContentDocumentId, ContentDocument.Title,LinkedEntityId 
                                                  FROM ContentDocumentLink 
                                                 WHERE LinkedEntityId IN:caseIdVsUnitMap.keySet()  
                                                 AND ContentDocument.Title LIKE : documentTypeforlikeQuery];

        List<ContentDocumentLink> targetLinks = new List<ContentDocumentLink>();
        for (ContentDocumentLink link : sourceLinks) {
            Id sourceRecordId = link.LinkedEntityId;
            if (caseIdVsUnitMap.containsKey(sourceRecordId)) {
            targetLinks.add(new ContentDocumentLink(
                ContentDocumentId = link.ContentDocumentId,
                LinkedEntityId = caseIdVsUnitMap.get(sourceRecordId),
                ShareType = 'V', // Viewer access
                Visibility = 'AllUsers'
            ));
        }
        upsert targetLinks;
     /*   if(filteredCase.size() > 0){
            for(Case caseObj :filteredCase){
                Database.executeBatch(new Batch_SendSPA_Documents_Docusign(caseObj.Sales_Booking__c, 'SPA',Label.SPA_DocuSign_Temp_Id), 1);
            }
           
        }*/
            //Commented by Arundhati on 3-feb-2025 as it was sending SPA document for Buyer signature right after creation of document.we need to send SPA
            //document for buyer signature on button click.
    }
        
    }
}

}