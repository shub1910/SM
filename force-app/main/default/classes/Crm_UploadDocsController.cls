public class Crm_UploadDocsController {
    
    @AuraEnabled
    public static DocumentWrapper createDocument(Id cd, String docType, String docId, String updatedFileName){
      
        try{
            if(cd != null){
                ContentVersion cv = [SELECT Id, ContentDocumentId, Document_Type__c FROM ContentVersion WHERE ContentDocumentId = :cd LIMIT 1];
                if(String.isBlank(cv.Document_Type__c) && String.isNotBlank(docType)){
                    cv.Document_Type__c = docType;
                }
                update cv;
                // doc.File_URL__c = '/'+cv.Id;
            }
           
            DocumentWrapper obj = new DocumentWrapper();
            obj.success = 'success';
           
            obj.doc = new Map<String, Object>{
                'Id' => cd,
                'Document_Type__c' => docType,
                'File_URL__c' => '/'+cd
            };
            System.debug('DocumentWrapper ::::: '+ obj);
            return obj;
            
        }catch(Exception e){
            System.debug('Exception raised ::::: '+ e.getMessage());            DocumentWrapper obj = new DocumentWrapper();            obj.success = 'error';            obj.doc = null;            return obj;
        }
    }
    
    public class DocumentWrapper{
        @AuraEnabled
        public String success;
        @AuraEnabled
        public Map<String, Object> doc;
    }
    
    @AuraEnabled
    public static Document__c getDocDetails(String docId){
        return [Select Id, View_Document__c from Document__c where Id = : docId limit 1];
    }
    
    @AuraEnabled(cacheable=true)
    public static List<string> getAdditionalDocs(String requestSubType, String supportProcess){
        List<String> addDcoTypes;
        List<Additional_Documents_for_CRM__mdt> addDocs = [SELECT Id,DeveloperName, Document_List__c, Request_Sub_Type__c, Support_Process__c FROM Additional_Documents_for_CRM__mdt where Request_Sub_Type__c=:requestSubType AND Support_Process__c =: supportProcess LIMIT 1];
        if(!addDocs.isEmpty()) addDcoTypes = addDocs[0].Document_List__c.split(',');
        return addDcoTypes;
    }
}