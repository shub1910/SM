public with sharing class LWCUtilController {
    
    @AuraEnabled
    public static Map<String, Object> associateCaseNContentVersions(Id caseId, List<Id> documents){
        Map<String, Object> result = new Map<String, Object>();
        try {
            if(documents != null && !documents.isEmpty()){
                List<ContentDocumentLink> linksToInsert = new List<ContentDocumentLink>();
                List<ContentVersion> cvs = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id IN :documents];
                for(ContentVersion cv : cvs){
                    if(cv.ContentDocumentId != null){
                        /* ContentVersion doc = new ContentVersion(id = docId);
                        doc.Case__c = caseId;
                        documentsToUpdate.add(doc); */
                        linksToInsert.add(
                            new ContentDocumentLink(
                                ContentDocumentId = cv.ContentDocumentId,
                                LinkedEntityId = caseId,
                                ShareType = 'V',
                                Visibility = 'AllUsers'
                            )
                        );
                    }
                }
                /* if(documentsToUpdate.size() > 0)
                    update documentsToUpdate; */
                if(linksToInsert.size() > 0)
                    insert linksToInsert;
                if(String.isNotBlank(caseId)){
                    Case caseObj = [SELECT Id, Subject, CaseNumber, RecordTypeId, RecordType.Name FROM Case WHERE Id = :caseId ];
                    update new Case(Id = caseId, Subject = 'SR - '+(caseObj.RecordTypeId != null ? caseObj.RecordType.Name : '') + ' : ' + caseObj.CaseNumber);
                }
                result.put('status', 'success');
                result.put('payload-extra', 'documents added as well.');
            }
            result.put('status', 'success');
        } catch (Exception e) {
            result.put('status', 'error');
            result.put('payload-extra', e.getMessage());
        }

        return result;
    }
    
    @AuraEnabled
    public static Map<String, Object> saveCaseNDocument(List<String> documents, Id caseId){
        Map<String, Object> result = new Map<String, Object>();
        try {
            if(documents != null && !documents.isEmpty()){
                List<Document__c> documentsToUpdate = new List<Document__c>();
                for(String docId : documents){
                    if(docId != NULL){
                        Document__c doc = new Document__c(id = docId);
                        doc.Case__c = caseId;
                        documentsToUpdate.add(doc);
                    }
                }
                if(documentsToUpdate.size() > 0)
                    update documentsToUpdate;
                result.put('status', 'success');
                result.put('payload-extra', 'documents added as well.');
            }

            Case caseObj = [SELECT Id, Subject, CaseNumber, RecordTypeId, RecordType.Name FROM Case WHERE Id = :caseId ];

            update new Case(Id = caseId, Subject = 'SR - '+(caseObj.RecordTypeId != null ? caseObj.RecordType.Name : '') + ' : ' + caseObj.CaseNumber);
            result.put('status', 'success');
        } catch (Exception e) {
            result.put('status', 'error');
            result.put('payload-extra', e.getMessage());
        }

        return result;
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getInitialValues(Id recId){
        Map<String, Object> result = new Map<String, Object>();
        List<Customer_Unit__c> customerUnits = [Select Id, Name from  Customer_Unit__c where Account__c = :recId AND Unit_Active__c ='Yes'];
        result.put('units', customerUnits);
        return result;


    }

    @AuraEnabled(cacheable=false)
    public static Customer_Unit__c getCustomerUnitInfo(Id recId){
        List<Customer_Unit__c> customerUnits = [SELECT Id, Sales_Booking__c from  Customer_Unit__c WHERE Id = :recId LIMIT 1];
        return customerUnits.isEmpty() ? null : customerUnits[0];
    }
}