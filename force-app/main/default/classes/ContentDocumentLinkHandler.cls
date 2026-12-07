public class ContentDocumentLinkHandler {
    public static void handleAfterInsert(List<ContentDocumentLink> newList) {
        
        Set<Id> onboardingIds = new Set<Id>(); // 23020 - To automate the cancellation - update relevent Document count
        Map<Id, Id> docToOnboardingMap = new Map<Id, Id>();
        
        Set<Id> docIds = new Set<Id>();
        Map<Id, Id> docToCuIdMap = new Map<Id, Id>();
        
        // 23010 - To automate the cancellation - update relevent Document count
        for (ContentDocumentLink cdl : newList) {
            if (cdl.LinkedEntityId.getSObjectType() == Agency_Onboarding__c.SObjectType) {
                onboardingIds.add(cdl.LinkedEntityId);
                docToOnboardingMap.put(cdl.ContentDocumentId, cdl.LinkedEntityId);
            }
        }
        
        if (!onboardingIds.isEmpty()) {
            updateRelevantDocumentCount(onboardingIds);
        }
        
        
        // Added By Akshay - AML Case Document Validation
        Set<Id> amlCaseIds = new Set<Id>();
        for (ContentDocumentLink cdl : newList) {
            if (cdl.LinkedEntityId.getSObjectType() == Case.SObjectType) {
                amlCaseIds.add(cdl.LinkedEntityId);
            }
        }
        if (!amlCaseIds.isEmpty()) {
            //CaseTriggerHelper.evaluateAMLCaseDocuments(amlCaseIds);
        }
        
        // 1. Identify links pointing to Customer Units
        for (ContentDocumentLink cdl : newList) {
            // Ignore links to Users (uploader) or Libraries
            if (cdl.LinkedEntityId.getSObjectType() == Customer_Unit__c.SObjectType) {
                docIds.add(cdl.ContentDocumentId);
                docToCuIdMap.put(cdl.ContentDocumentId, cdl.LinkedEntityId);
            }
        }
        
        if (docIds.isEmpty()) return;
        
        // 2. Fetch Titles from ContentDocument to check for "Defaulter/Remedy"
        Map<Id, ContentDocument> docTitles = new Map<Id, ContentDocument>(
            [SELECT Id, Title FROM ContentDocument WHERE Id IN :docIds]
        );
        
        // 3. Filter only relevant documents and collect CU IDs
        Set<Id> relevantCuIds = new Set<Id>();
        Map<Id, Id> finalDocToCuMap = new Map<Id, Id>();
        
        for (Id docId : docToCuIdMap.keySet()) {
            String title = docTitles.get(docId).Title;
            if (title != null && (title.contains('Developer') || title.contains('Ntx_CU_DefaulterNotice')
                                  || title.contains('Remedy') || title.contains('Default'))) {
                                      system.debug('title ' + title);
                                      Id cuId = docToCuIdMap.get(docId);
                                      relevantCuIds.add(cuId);
                                      finalDocToCuMap.put(docId, cuId);
                                  }
        }
        
        if (relevantCuIds.isEmpty()) return;
        
        // 4. Perform your Termination Notice linking logic
        processTerminationLinking(finalDocToCuMap, relevantCuIds);
    }
    
    public static void handleAfterDelete(List<ContentDocumentLink> oldList) {
        
        Set<Id> onboardingIds = new Set<Id>(); // 23020 - To automate the cancellation - update relevent Document count
        Map<Id, Id> docToOnboardingMap = new Map<Id, Id>();
        
        // 23010 - To automate the cancellation - update relevent Document count
        for (ContentDocumentLink cdl : oldList) {
            if (cdl.LinkedEntityId.getSObjectType() == Agency_Onboarding__c.SObjectType) {
                onboardingIds.add(cdl.LinkedEntityId);
                docToOnboardingMap.put(cdl.ContentDocumentId, cdl.LinkedEntityId);
            }
        }
        
        if (!onboardingIds.isEmpty()) {
            updateRelevantDocumentCount(onboardingIds);
        }
    }
    
    private static void processTerminationLinking(Map<Id, Id> docToCuMap, Set<Id> cuIds) {
        
        String catAName = Schema.SObjectType.Termination_Schema__c.getRecordTypeInfosByDeveloperName().get('Category_A').getName(); // Gets the Label
        String catBName = Schema.SObjectType.Termination_Schema__c.getRecordTypeInfosByDeveloperName().get('Category_B').getName(); // Gets the Label
        String catCName = Schema.SObjectType.Termination_Schema__c.getRecordTypeInfosByDeveloperName().get('Category_C').getName(); // Gets the Label
        
        // Query Termination Notices based on the CU IDs found above
        Map<Id, Termination_Notices__c> cuIdToTNMap = new Map<Id, Termination_Notices__c>();
        for (Termination_Notices__c tn : [
            SELECT Id, Customer_Unit__c,Record_Type_Name__c,Dev_Notice_Generated__c,
            Remedy_Notice_Generated_Category_B__c,Remedy_Notice_Generated__c
            FROM Termination_Notices__c
            WHERE Termination_Status__c NOT IN ('Default Notice Closed', 'Remedy Notice Closed', 'Terminated', 'Closed - NCC' ) AND 
            Customer_Unit__c IN :cuIds
        ]) {
            cuIdToTNMap.put(tn.Customer_Unit__c, tn);
            
        }
        
        
        List<ContentDocumentLink> linksToCreate = new List<ContentDocumentLink>();
        List<Termination_Notices__c> tnsToUpdate = new List<Termination_Notices__c>();
        for (Id docId : docToCuMap.keySet()) {
            Id cuId = docToCuMap.get(docId);
            Termination_Notices__c tn = !cuIdToTNMap.isEmpty() && cuIdToTNMap.containsKey(cuId)?cuIdToTNMap.get(cuId):null;
            if (tn != null) {
                linksToCreate.add(new ContentDocumentLink(
                    ContentDocumentId = docId,
                    LinkedEntityId = tn.Id,
                    ShareType = 'V'
                ));
                
                if (tn.Record_Type_Name__c == catAName && tn.Dev_Notice_Generated__c == false) {
                    tn.Dev_Notice_Generated__c = true;
                    tn.Dev_Notice_Generation_Date__c = System.now();
                    tnsToUpdate.add(tn);
                }
                else if (tn.Record_Type_Name__c == catCName && tn.Remedy_Notice_Generated__c == false) {
                    tn.Remedy_Notice_Generated__c = true;
                    tn.Remedy_Notice_Generated_Date__c = System.now();
                    tnsToUpdate.add(tn);
                }
                else if(tn.Record_Type_Name__c == catBName && tn.Remedy_Notice_Generated_Category_B__c == false) {
                    tn.Remedy_Notice_Generated_Category_B__c = true;
                    tn.Remedy_Notice_Generated_Date_Category_B__c = System.now();
                    tnsToUpdate.add(tn);
                }
                
            }
        }
        if (!linksToCreate.isEmpty()) insert linksToCreate;
        if (!tnsToUpdate.isEmpty()) update tnsToUpdate;
    }
    
    // 23010 - To automate the cancellation - update relevent Document count
    private static void updateRelevantDocumentCount(Set<Id> onboardingIds) {
        
        // Get onboarding records
        Map<Id, Agency_Onboarding__c> onboardingMap = new Map<Id, Agency_Onboarding__c>([SELECT Id, Agency_Sub_Type__c FROM Agency_Onboarding__c WHERE Id IN :onboardingIds]);
        if (onboardingMap.isEmpty()) return;
        
        Set<String> subTypes = new Set<String>();
        for (Agency_Onboarding__c ao : onboardingMap.values()) {
            if (ao.Agency_Sub_Type__c != null) {
                subTypes.add(ao.Agency_Sub_Type__c);
            }
        }
        
        // Load required document types from metadata
        Map<String, Set<String>> requiredDocTypesBySubType = new Map<String, Set<String>>();
        
        if (!subTypes.isEmpty()) {
            for (Agency_Onboarding_Docs__mdt mdt : [SELECT Agency_SubType__c, Document_Type__c FROM Agency_Onboarding_Docs__mdt WHERE Agency_SubType__c IN :subTypes AND Active__c = true]) {
                if (!requiredDocTypesBySubType.containsKey(mdt.Agency_SubType__c)) {
                    requiredDocTypesBySubType.put(mdt.Agency_SubType__c, new Set<String>());
                }
                requiredDocTypesBySubType.get(mdt.Agency_SubType__c).add(normalizeDocumentType(mdt.Document_Type__c));
            }
        }
        
        // Get all documents linked to onboarding
        Map<Id, Id> contentDocToOnboarding = new Map<Id, Id>();
        
        for (ContentDocumentLink cdl : [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId IN :onboardingIds]) {
            contentDocToOnboarding.put(cdl.ContentDocumentId, cdl.LinkedEntityId);
        }

        // Keep only the most recent file for each document type per onboarding
        Map<Id, Map<String, Datetime>> latestDocTypeDatesByOnboarding = new Map<Id, Map<String, Datetime>>();
        
        if (!contentDocToOnboarding.isEmpty()) {
            for (ContentVersion cv : [
                SELECT ContentDocumentId, Document_Type__c, CreatedDate
                FROM ContentVersion
                WHERE IsLatest = true AND ContentDocumentId IN :contentDocToOnboarding.keySet()
            ]) {
                Id onboardingId = contentDocToOnboarding.get(cv.ContentDocumentId);
                Agency_Onboarding__c ao = onboardingMap.get(onboardingId);
                
                if (ao == null) continue;
                
                String normalizedDocType = normalizeDocumentType(cv.Document_Type__c);
                if (String.isBlank(normalizedDocType)) continue;
                
                Set<String> allowedTypes = requiredDocTypesBySubType.get(ao.Agency_Sub_Type__c);
                if (allowedTypes == null || !allowedTypes.contains(normalizedDocType)) continue;
                
                if (!latestDocTypeDatesByOnboarding.containsKey(onboardingId)) {
                    latestDocTypeDatesByOnboarding.put(onboardingId, new Map<String, Datetime>());
                }
                
                Datetime existingLatest = latestDocTypeDatesByOnboarding.get(onboardingId).get(normalizedDocType);
                if (existingLatest == null || cv.CreatedDate > existingLatest) {
                    latestDocTypeDatesByOnboarding.get(onboardingId).put(normalizedDocType, cv.CreatedDate);
                }
            }
        }
        
        // Update count field
        List<Agency_Onboarding__c> updates = new List<Agency_Onboarding__c>();
        
        for (Id aoId : onboardingIds) {
            Integer finalCount = latestDocTypeDatesByOnboarding.containsKey(aoId) ? latestDocTypeDatesByOnboarding.get(aoId).size() : 0;
            updates.add(new Agency_Onboarding__c(Id = aoId, Relevant_Document_Count__c = finalCount));
        }
        
        if (!updates.isEmpty()) {
            update updates;
        }
    }
    
    private static String normalizeDocumentType(String documentType) {
        return String.isBlank(documentType) ? null : documentType.trim().toLowerCase();
    }
    
}