public without sharing class ContentVersionTriggerHandler  implements TriggerDispatcherInterface.DispatcherHandler {

    public void executeBeforeInsertTrigger(List<SObject> newList) {
        beforeInsert((List<ContentVersion>) newList);
    }
    public void executeAfterInsertTrigger(List<SObject> newList, Map<Id,SObject> newMap) {
        afterInsert((List<ContentVersion>) newList, (Map<Id, ContentVersion>) newMap);

    }
    public void executeBeforeUpdateTrigger(List<SObject> newList, Map<Id,SObject> newMap, Map<Id,SObject> oldMap) {}
    public void executeAfterUpdateTrigger(List<SObject> newList, Map<Id,SObject> newMap, Map<Id,SObject> oldMap) {
        afterUpdate((List<ContentVersion>) newList, (Map<Id, ContentVersion>) oldMap);
    }
    public void executeBeforeDeleteTrigger(Map<Id,SObject> oldMap) {}
    public void executeAfterDeleteTrigger(Map<Id,SObject> oldMap) {}

    
    public static void beforeInsert(List<ContentVersion> newList){  
        for (ContentVersion cv : newList) {
            if (cv.Is_Migrated__c == true) {return;}
        }
        updateContentVersionDocumentType(newList);
        preventVersionUpload(newList);
    }

    public static void afterInsert(List<ContentVersion> newList, Map<Id, ContentVersion> newMap){   
            for (ContentVersion cv : newList) {
                if (cv.Is_Migrated__c == true) {return;}
            }
            
            System.debug('inside AFTER Insert ContentVersion Trigger');
            Set<String> contentDocIdsSet = new Set<String> ();
            List<ContentVersion> nocDocsList = new List<ContentVersion>();
            for(Contentversion cv: newList) {
                if(cv.Title.contains('Ntx_SPA') || cv.Title.contains('Ntx_URRF') || cv.Title.contains('SalesOffer') || cv.Title.contains('Ntx_Agency_NOC') || cv.Title.contains('Ntx_Case_LOA') || cv.Title.contains('AgencyAgreement')
                || cv.Title.contains('Ntx_CU_Termination') || cv.Title.contains('Ntx_EOI') || cv.Title.contains('Ntx_CU_DefaulterNotice') || cv.Title.contains('Ntx_CU_DeveloperNotice') || cv.Title.contains('Ntx_Case_LOU') || cv.Title.contains('Ntx_Handover') || cv.Title.contains('Ntx_Handover Undertaking')
                || cv.Title.contains('Ntx_Handover Letter') || cv.Title.contains('Ntx_FGR')) {
                    contentDocIdsSet.add(cv.ContentDocumentId);
                }
                if(cv.Document_Type__c == 'Signed NOC') {
                    nocDocsList.add(cv);
                }
            }
    
            if(!contentDocIdsSet.isEmpty()) {
                updateFileNameFromGeneratedDocs(contentDocIdsSet);
            }
            if(!nocDocsList.isEmpty()) {
                updateSignedNOC(nocDocsList);
            }
    }


    public static void afterUpdate(List<ContentVersion> newList, Map<Id, ContentVersion> oldMap){   

            for (ContentVersion cv : newList) {
                ContentVersion oldCv = oldMap.get(cv.Id);
                if (oldCv.Is_Migrated__c != cv.Is_Migrated__c) {return;}
            }
            
            System.debug('INSIDE AFTER UPDATE');
            processContentVersions(newList);
            
            List<ContentVersion> nocDocsList = new List<ContentVersion>();
            for(Contentversion cv: newList) {
                if(cv.Document_Type__c == 'Signed NOC') {
                    nocDocsList.add(cv);
                }
            }
            if(!nocDocsList.isEmpty()) {
                updateSignedNOC(nocDocsList);
            }

    }    
    // Constants for file name filtering
    private static final Set<String> FILE_NAME_FILTERS = new Set<String>{'SPA', 'URRF'};
        private static final Set<String> FILE_NAME_DEFAULTER = new Set<String>{'DefaulterNotice'};
            private static final Set<String> FILE_NAME_TERMINATION = new Set<String>{'Termination Notice'};
                
                
                // Before Insert
                public static void updateContentVersionDocumentType(List<ContentVersion> contentVersions) {
                    List<ContentVersion> contentVersionsToUpdate = new List<ContentVersion>();
                    for (ContentVersion cv : contentVersions) {
                        System.debug('Processing ContentVersion: ' + cv.Id + ', Title: ' + cv.Title + ', Document_Type__c: ' + cv.Document_Type__c);
                        if (String.isNotBlank(cv.Title)) {
                            if (cv.Title.contains('Ntx_SPA')) {
                                cv.Document_Type__c = 'Generated SPA';
                                cv.isGeneratedByNintex__c = true;
                            } else if (cv.Title.contains('Ntx_URRF')) {
                                cv.Document_Type__c = 'Generated URRF';
                                cv.isGeneratedByNintex__c = true;
                            } else if (cv.Title.contains('SalesOffer')) {
                                cv.Document_Type__c = 'Generated SO';
                                cv.isGeneratedByNintex__c = true;
                            } else if (cv.Title.contains('Ntx_Agency_NOC')) {
                                cv.Document_Type__c = 'NOC';
                                cv.isGeneratedByNintex__c = true;
                            }  else if (cv.Title.contains('Ntx_Asgnmt_NOC')) {
                                cv.Document_Type__c = 'NOC';
                                cv.isGeneratedByNintex__c = true;
                            } else if (cv.Title.contains('Ntx_Asgnmt_LOA')) {
                                cv.Document_Type__c = 'LOA';
                                cv.isGeneratedByNintex__c = true;
                            } else if (cv.Title.contains('Ntx_CU_DeveloperNotice')) {
                                cv.Document_Type__c = 'Developer Notice';
                                cv.isGeneratedByNintex__c = true;
                            } else if (cv.Title.contains('Ntx_EOI')) {
                                cv.Document_Type__c = 'EOI';
                                cv.isGeneratedByNintex__c = true;
                            } else if(cv.Title.contains('Ntx_CU_DefaulterNotice')){
                                cv.Document_Type__c = 'Defaulter notice';
                                cv.isGeneratedByNintex__c = true;
                            } else if (cv.Title.contains('Ntx_Case_LOU')) {
                                cv.Document_Type__c = 'Letter of Undertaking';
                                cv.isGeneratedByNintex__c = true;
                            } else if (cv.Title.contains('Ntx_Handover Notice')) {
                                cv.Document_Type__c = 'Handover Notice';
                                cv.isGeneratedByNintex__c = true;
                            } else if (cv.Title.contains('Handover Undertaking.pdf')) {
                                cv.Document_Type__c = 'Signed Handover Undertaking';
                            } else if (cv.Title.contains('Ntx_Handover Undertaking')) {
                                cv.Document_Type__c = 'Handover Undertaking';
                                cv.isGeneratedByNintex__c = true;
                            } else if (cv.Title != null && cv.Title.contains('Handover Letter.pdf')) {
                                cv.Document_Type__c = 'Signed Handover Letter';//Pruthvi-Bitrix-29904
                            } else if (cv.Title.contains('Ntx_FGR_NOC')) {
                                cv.Document_Type__c = 'Generated FGR NOC';
                                cv.isGeneratedByNintex__c = true;
                            }else if (cv.Title.contains('Ntx_FGR_Agreement')) {
                                cv.Document_Type__c = 'Generated FGR Agreement';
                                cv.isGeneratedByNintex__c = true;
                            }else if (String.isBlank(cv.Document_Type__c) && cv.Title != null && cv.Title.contains('FGR_AGREEMENT_FGR')) {//pruthvi
                                cv.Document_Type__c = 'Signed FGR Agreement';
                            }else if (String.isBlank(cv.Document_Type__c) && cv.Title != null && cv.Title.contains('FGR_ROI_FGR')) {//pruthvi
                                cv.Document_Type__c = 'Signed FGR Agreement';
                            }else if (!cv.Title.contains('Ntx') && cv.Title.contains('FGR_NOC')) {
                                cv.Document_Type__c = 'Signed FGR NOC';
                            } else if (!cv.Title.contains('Ntx') && cv.Title.contains('SPA_')) {
                                cv.Document_Type__c = 'Signed SPA';
                                
                            }else if (!cv.Title.contains('Ntx') && cv.Title.contains('URRF_')) {
                                cv.Document_Type__c = 'Signed URRF';
                                
                            } else if(cv.Title.contains('NTX_AgencyAgreement')) {
                                cv.Document_Type__c = 'Agency Agreement';
                                cv.isGeneratedByNintex__c = true;//pruthvi
                            } else if (String.isBlank(cv.Document_Type__c) && cv.isGeneratedByNintex__c == false && cv.Title != null && cv.Title.contains('AgencyAgreement_')) {    
                                cv.Document_Type__c = 'Signed Agency Agreement';//pruthvi
                            } else if (!cv.Title.contains('Ntx') && cv.Title.contains('Agency_NOC')) {
                                cv.Document_Type__c = 'Signed NOC';
                            }else if( cv.Title.contains('Handover Letter') ) {
                                cv.Document_Type__c = 'Handover Letter';
                            }
                             else if (cv.Title.contains('CertificateOfCompletion')) {
                                cv.Document_Type__c = 'Certificate Of Completion';
                            }
                               else if (cv.Title.contains('Remedy')) { //Added by ATHIRA
                                cv.Document_Type__c = 'Remedy Notice';
                                cv.isGeneratedByNintex__c = true;
                            }  
                            else if (cv.Title.contains('Default')) { //Added by ATHIRA
                                cv.Document_Type__c = 'Default Notice';
                               
                            }

                            //END: ATHIRA 

                        }
                    }
                }
    
    // Before Insert
        public static void preventVersionUpload(List<ContentVersion> contentVersions) {
            // Get user's profile
            String profileName = [
                SELECT Profile.Name 
                FROM User 
                WHERE Id = :UserInfo.getUserId()
                LIMIT 1
            ].Profile.Name;
            
          
            
            // Collect ContentDocumentIds from the new records
            Set<Id> contentDocIds = new Set<Id>();
            for(ContentVersion cv : contentVersions) {
                if(cv.ContentDocumentId != null) { // only existing files (new versions)
                    contentDocIds.add(cv.ContentDocumentId);
                }
            }
            
            if(!contentDocIds.isEmpty() && profileName != 'System Administrator') {
                // Query existing ContentVersions for these ContentDocuments
                Map<Id, List<ContentVersion>> existingVersionsMap = new Map<Id, List<ContentVersion>>();
                
                for(ContentVersion cvOld : [
                    SELECT Id, ContentDocumentId, VersionNumber
                    FROM ContentVersion
                    WHERE ContentDocumentId IN :contentDocIds
                ]) {
                    if(!existingVersionsMap.containsKey(cvOld.ContentDocumentId)) {
                        existingVersionsMap.put(cvOld.ContentDocumentId, new List<ContentVersion>());
                    }
                    existingVersionsMap.get(cvOld.ContentDocumentId).add(cvOld);
                }
                
                if(!existingVersionsMap.isEmpty()) {
                // Loop through trigger.new and check VersionNumber
                for(ContentVersion cvNew : contentVersions) {
                    if(cvNew.ContentDocumentId != null && existingVersionsMap.containsKey(cvNew.ContentDocumentId)) {
                        // If this is a new version (not the first), VersionNumber should NOT be 1
                        // In before insert, VersionNumber may be null, so we check if existing versions exist
                        List<ContentVersion> existingVersions = existingVersionsMap.get(cvNew.ContentDocumentId);
                        if(existingVersions.size() >= 1) {
                            // This means it's an upload of a new version
                            // You can throw error here
                            cvNew.addError(Label.File_New_Version_Upload_Message);
                        }
                    }
                }
            }
            }
        }

    
    // After Insert
    public static void updateFileNameFromGeneratedDocs(Set<String> contentDocumentIdsSet) {
        List<ContentDocument> contentDocList = [SELECT Id, Title FROM ContentDocument WHERE Id IN:contentDocumentIdsSet];
        for(ContentDocument cd :contentDocList) {
            if (cd.Title.contains('Ntx_SPA')) {
                cd.Title = cd.Title.replace('Ntx_SPA_', 'SPA_').trim();
            } else if (cd.Title.contains('Ntx_URRF')) {
                cd.Title = cd.Title.replace('Ntx_URRF_', 'URRF_').trim();
            } else if (cd.Title.contains('Ntx_INV_SO')) {
                cd.Title = cd.Title.replace('Ntx_INV_SO_', '').trim();
            } else if (cd.Title.contains('Ntx_Agency_NOC')) {
                cd.Title = cd.Title.replace('Ntx_', '').trim();
            } else if (cd.Title.contains('Ntx_Asgnmt_NOC')) {
                cd.Title = cd.Title.replace('Ntx_Asgnmt_NOC_', '').trim();
            } else if (cd.Title.contains('Ntx_Case_LOA')) {
                cd.Title = cd.Title.replace('Ntx_Case_LOA_', '').trim();
            } else if (cd.Title.contains('Ntx_CU_Termination Notice')) {
                cd.Title = cd.Title.replace('Ntx_CU_Termination', '').trim();
            } else if (cd.Title.contains('Ntx_CU_DeveloperNotice')) {
                cd.Title = cd.Title.replace('Ntx_CU_', '').trim();
            } else if (cd.Title.contains('Ntx_EOI')) {
                cd.Title = cd.Title.replace('Ntx_EOI_', '').trim();
            } else if(cd.Title.contains('Ntx_CU_DefaulterNotice')){
                cd.Title = cd.Title.replace('Ntx_CU_DefaulterNotice', '').trim();
            } else if (cd.Title.contains('Ntx_Case_LOU')) {
                cd.Title = cd.Title.replace('Ntx_Case_LOU_', '').trim();
            } else if (cd.Title.contains('Ntx_Handover Notice')) {
                cd.Title = cd.Title.replace('Ntx_Handover', '').trim();
            } else if (cd.Title.contains('Ntx_Handover Undertaking')) {
                cd.Title = cd.Title.replace('Ntx_', '').trim();
            }else if (cd.Title.contains('Ntx_Handover Letter')) {
               cd.Title = cd.Title.replace('Ntx_', '').trim();
            }else if(cd.Title.contains('NTX_AgencyAgreement')) {
                cd.Title = cd.Title.replace('NTX_', '').trim();
            } else if(cd.Title.contains('NTX_AgencyAgreement')) {
                cd.Title = cd.Title.replace('NTX_', '').trim();
            }else if(cd.Title.contains('Ntx_FGR_NOC')) {
                cd.Title = cd.Title.replace('NTX_', '').trim();
            }else if(cd.Title.contains('Ntx_FGR_Agreement')) {
                cd.Title = cd.Title.replace('Ntx_', '').trim();
            }
        }
        UPDATE contentDocList;
    }
    
    //Link to Termination Notice - commented as this is taken care in ContentVersionLinkHandler
    /*public static void linkNoticesToTermination(List<ContentVersion> newContentVersions) {
        String catAName = Schema.SObjectType.Termination_Schema__c.getRecordTypeInfosByDeveloperName().get('Category_A').getName(); // Gets the Label
        String catBName = Schema.SObjectType.Termination_Schema__c.getRecordTypeInfosByDeveloperName().get('Category_B').getName(); // Gets the Label
        String catCName = Schema.SObjectType.Termination_Schema__c.getRecordTypeInfosByDeveloperName().get('Category_C').getName(); // Gets the Label
        
        Set<Id> contentDocumentIds = new Set<Id>();
        
        // 1. Filter relevant files by title
        for (ContentVersion cv : newContentVersions) {
             if(cv.Title.contains('DeveloperNotice') || cv.Title.contains('Remedy') || cv.Title.contains('Default')) {
                contentDocumentIds.add(cv.ContentDocumentId);
                 system.debug('publishid ' + cv.FirstPublishLocationId);
             }
        }

        if (contentDocumentIds.isEmpty()) {
            return;
        }

        // 2. Query for the initial links created by Salesforce automatically.
        List<ContentDocumentLink> initialLinks = [
            SELECT Id, ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE ContentDocumentId IN :contentDocumentIds
        ];
         system.debug('initialLinks ' + initialLinks);
     system.debug('contentDocumentIds ' + contentDocumentIds);
        Map<Id, Id> contentDocIdToCuIdMap = new Map<Id, Id>();
        Set<Id> customerUnitIds = new Set<Id>();

        // 3. Process the initial links to find the Customer Unit IDs using getSObjectType()
        for(ContentDocumentLink cdl : initialLinks) {
            
            if (cdl.LinkedEntityId.getSObjectType() == User.SObjectType) {
        continue; 
    }
            system.debug('cdl.LinkedEntityId.getSObjectType() ' + cdl.LinkedEntityId.getSObjectType());
           system.debug('Customer_Unit__c.SObjectType ' + Customer_Unit__c.SObjectType);

            // Check if the linked entity ID belongs to the Customer_Unit__c object
            if (cdl.LinkedEntityId.getSObjectType() == Customer_Unit__c.SObjectType) {
                contentDocIdToCuIdMap.put(cdl.ContentDocumentId, cdl.LinkedEntityId);
                customerUnitIds.add(cdl.LinkedEntityId);
              
            }
        }
        
        if (customerUnitIds.isEmpty()) {
            return;
        }
  system.debug('customerUnitIds ' + customerUnitIds);
        // 4. Query for related Termination Notices using the Customer Unit IDs we just found
        Map<Id, Termination_Notices__c> cuIdToTNIdMap = new Map<Id, Termination_Notices__c>();

        for (Termination_Notices__c tn : [
            SELECT Id, Customer_Unit__c,Record_Type_Name__c,Dev_Notice_Generated__c,
            Remedy_Notice_Generated_Category_B__c,Remedy_Notice_Generated__c
            FROM Termination_Notices__c
            WHERE Customer_Unit__c IN :customerUnitIds
        ]) {
            cuIdToTNIdMap.put(tn.Customer_Unit__c, tn);
        }
        
         if (cuIdToTNIdMap.isEmpty()) {
            return;
        }

        // 5. Create the new ContentDocumentLink records
        List<ContentDocumentLink> newLinks = new List<ContentDocumentLink>();
        List<Termination_Notices__c> tnsToUpdate = new List<Termination_Notices__c>();


        for (Id docId : contentDocumentIds) {
            Id cuId = contentDocIdToCuIdMap.get(docId);
            Termination_Notices__c tn = (!cuIdToTNIdMap.isEmpty() && cuIdToTNIdMap.containsKey(cuId))?cuIdToTNIdMap.get(cuId):null;

            system.debug('--linkNoticesToTermination ~ tn : ' + tn);

            if (tn != null) {
                newLinks.add(new ContentDocumentLink(
                    ContentDocumentId = docId,
                    LinkedEntityId = tn.Id, // Link to the Termination Notice record
                    ShareType = 'V' 
                ));
                
                 
                // B. Check Record Type and prepare TN update list
                //  if (tn.Record_Type_Name__c == catAName && tn.Dev_Notice_Generated__c == false) {
                //  tn.Dev_Notice_Generated__c = true;
                //  tn.Dev_Notice_Generation_Date__c = System.now();
                //  tnsToUpdate.add(tn);
					}
                if (tn.Record_Type_Name__c == catBName && tn.Remedy_Notice_Generated_Category_B__c == false) {
                    tn.Remedy_Notice_Generated_Category_B__c = true;
                    tn.Remedy_Notice_Generated_Date_Category_B__c = System.now();
                    tnsToUpdate.add(tn);
                }
                // else if (tn.Record_Type_Name__c == catCName && tn.Remedy_Notice_Generated__c == false) {
                // tn.Remedy_Notice_Generated__c = true;
                // tn.Remedy_Notice_Generated_Date__c = System.now();
                // tnsToUpdate.add(tn);
				}
            }
            
            
        }

        if (!newLinks.isEmpty()) {
            insert newLinks;
        }
        
          if (!tnsToUpdate.isEmpty()) {
            // Use update tnsToUpdate; instead of calling update inside the loop
            update tnsToUpdate;
        }
    }
	*/
    

    //after update
    public static void updateSignedNOC(List<ContentVersion> contentVersions) {
        List<Case> caseRecordsToUpdate = new List<Case>();
        Map<Id, ContentVersion> contentVersionMap = new Map<Id, ContentVersion>();
        Map<Id, List<ContentDocumentLink>> linkedEntityToCdlMap = new Map<Id, List<ContentDocumentLink>>();
        List<Id> contentDocumentIds = new List<Id>();

        for (ContentVersion cv : contentVersions) {
            if (cv.ContentDocumentId != null) {
                contentVersionMap.put(cv.ContentDocumentId, cv);
                contentDocumentIds.add(cv.ContentDocumentId);
            }
        }
        
        // Fetch related ContentDocumentLinks and categorize LinkedEntityIds
        if (!contentDocumentIds.isEmpty()) {
            for (ContentDocumentLink cdl : [SELECT LinkedEntityId, ContentDocumentId FROM ContentDocumentLink WHERE ContentDocumentId IN :contentDocumentIds]) {
                if (!linkedEntityToCdlMap.containsKey(cdl.LinkedEntityId)) {
                    linkedEntityToCdlMap.put(cdl.LinkedEntityId, new List<ContentDocumentLink>());
                }
                linkedEntityToCdlMap.get(cdl.LinkedEntityId).add(cdl);
                Id linkedEntityId = Id.valueOf(cdl.LinkedEntityId);
                ContentVersion cv = contentVersionMap.get(cdl.ContentDocumentId);
                if (cv != null) {
                    String objectAPIName = linkedEntityId.getSObjectType().getDescribe().getName();
                    if (objectAPIName == 'Case' && cv.Document_Type__c == 'Signed NOC') {
                        Case caseRecord = new Case();
                        caseRecord.Id = linkedEntityId;
                        caseRecord.Uploaded_Signed_NOC__c = true;
                        caseRecord.NOC_Signed_Date__c = System.Now();
                        caseRecordsToUpdate.add(caseRecord);
                    }
                }
            }
        }
        if(!caseRecordsToUpdate.isEmpty()) {
            try {
                update caseRecordsToUpdate;
            } catch (Exception e) {
                System.debug('Error updating cases with signed NOC: ' + e.getMessage());
            }
        }
    }
    
    // After Update
    public static void processContentVersions(List<ContentVersion> contentVersions) {
        System.debug('Starting preprocessing of ContentVersions...');
        Map<Id, ContentVersion> contentVersionMap = new Map<Id, ContentVersion>();
        Map<Id, List<ContentDocumentLink>> linkedEntityToCdlMap = new Map<Id, List<ContentDocumentLink>>();
        List<Id> contentDocumentIds = new List<Id>();
        Map<Id, ContentVersion> salesBookingContentVersionMap = new Map<Id, ContentVersion>();
        Map<Id, ContentVersion> caseContentVersionMap = new Map<Id, ContentVersion>();
        Map<Id, ContentVersion> customerUnitContentVersionMap = new Map<Id, ContentVersion>();
        Map<Id, ContentVersion> agencyContentVersionMap = new Map<Id, ContentVersion>();
        Map<Id, ContentVersion> fgrContentVersionMap = new Map<Id, ContentVersion>();
        
        // Populate ContentVersion Map and collect ContentDocumentIds
        for (ContentVersion cv : contentVersions) {
            if (cv.ContentDocumentId != null) {
                contentVersionMap.put(cv.ContentDocumentId, cv);
                contentDocumentIds.add(cv.ContentDocumentId);
            }
        }
        
        // Fetch related ContentDocumentLinks and categorize LinkedEntityIds
        if (!contentDocumentIds.isEmpty()) {
            for (ContentDocumentLink cdl : [SELECT LinkedEntityId, ContentDocumentId FROM ContentDocumentLink WHERE ContentDocumentId IN :contentDocumentIds]) {
                if (!linkedEntityToCdlMap.containsKey(cdl.LinkedEntityId)) {
                    linkedEntityToCdlMap.put(cdl.LinkedEntityId, new List<ContentDocumentLink>());
                }
                linkedEntityToCdlMap.get(cdl.LinkedEntityId).add(cdl);
                Id linkedEntityId = Id.valueOf(cdl.LinkedEntityId);
                ContentVersion cv = contentVersionMap.get(cdl.ContentDocumentId);
                if (cv != null) {
                    String objectAPIName = linkedEntityId.getSObjectType().getDescribe().getName();
                    if (objectAPIName == 'Sales_Booking__c') {
                        salesBookingContentVersionMap.put(cv.ContentDocumentId, cv);
                    } else if (objectAPIName == 'Case') {
                        caseContentVersionMap.put(cv.ContentDocumentId, cv);
                    } else if (objectAPIName == 'Customer_Unit__c') {
                        customerUnitContentVersionMap.put(cv.ContentDocumentId, cv);
                    } else if (objectAPIName == 'Agency__c') {
                        agencyContentVersionMap.put(cv.ContentDocumentId, cv);
                    } else if (objectAPIName == 'Fixed_Guaranteed_Returns__c') {
                        fgrContentVersionMap.put(cv.ContentDocumentId, cv);
                    }
                    System.debug('objectAPIName --> ' + objectAPIName);
                }
            }
        }
        
        
        if (!salesBookingContentVersionMap.isEmpty()) {
            System.debug('updateSalesBookingStatus ');
            try {
                updateSalesBookingStatus(salesBookingContentVersionMap, linkedEntityToCdlMap);
            } catch (Exception e) {
                System.debug('Error in updateSalesBookingStatus: ' + e.getMessage());
            }
        }
        
        if (!contentVersionMap.isEmpty()) {
            System.debug('deleteSpaDocuments ');
            try {
                // deleteSpaDocuments(contentVersionMap, linkedEntityToCdlMap);
            } catch (Exception e) {
                System.debug('Error in deleteSpaDocuments: ' + e.getMessage());
            }
        }
        
        if (!caseContentVersionMap.isEmpty()) {
            System.debug('updateCaseStatusFromContentVersion ');
            try {
                updateCaseStatusFromContentVersion(caseContentVersionMap, linkedEntityToCdlMap);
            } catch (Exception e) {
                System.debug('Error in updateCaseStatusFromContentVersion: ' + e.getMessage());
            }
            
            // Added By Akshay - AML Case Document Validation
            try {
                Set<Id> amlCaseIds = new Set<Id>();
                for (Id linkedEntityId : linkedEntityToCdlMap.keySet()) {
                    if (linkedEntityId.getSObjectType() == Case.SObjectType) {
                        amlCaseIds.add(linkedEntityId);
                    }
                }
                if (!amlCaseIds.isEmpty()) {
                    //CaseTriggerHelper.evaluateAMLCaseDocuments(amlCaseIds);
                }
            } catch (Exception e) {
                System.debug('Error in evaluateAMLCaseDocuments: ' + e.getMessage());
            }
        }
        
        if (!customerUnitContentVersionMap.isEmpty()) {
            System.debug('updateCustomerUnitStatusFromContentVersion ');
            try {
                updateCustomerUnitStatusFromContentVersion(customerUnitContentVersionMap, linkedEntityToCdlMap);
            } catch (Exception e) {
                System.debug('Error in updateCustomerUnitStatusFromContentVersion: ' + e.getMessage());
            }
        }
        if(!agencyContentVersionMap.isEmpty()){
            try {
                updateAgencyGenerateBrokerAgreement(agencyContentVersionMap, linkedEntityToCdlMap);
            } catch (Exception e) {
                System.debug('Error in updateupdateAgencyGenerateBrokerAgreement: ' + e.getMessage());
            }
        }
        if(!fgrContentVersionMap.isEmpty()){
            try {
                updateFGRFields(fgrContentVersionMap, linkedEntityToCdlMap);
            } catch (Exception e) {
                System.debug('Error in updateFGRFields: ' + e.getMessage());
            }
        }
    }
    
    public static void updateSalesBookingStatus(Map<Id, ContentVersion> contentVersionMap, Map<Id, List<ContentDocumentLink>> linkedEntityToCdlMap){
        System.debug('Uodate Salesbooking');
        List<Sales_Booking__c> salesBookingsToUpdate = new List<Sales_Booking__c>();
        Set<Id> linkedEntityIds = new Set<Id>();
        linkedEntityIds.addAll(linkedEntityToCdlMap.keySet());
          System.debug('Uodate linkedEntityIds ' + linkedEntityIds);
        Map<Id, Customer_Unit__c> customerUnitMap = new Map<Id, Customer_Unit__c> ([SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE Id IN :linkedEntityIds AND Sales_Booking__c != null]);
        
        for (Id linkedEntityId : linkedEntityToCdlMap.keySet()){
            List<ContentDocumentLink> cdlList = linkedEntityToCdlMap.get(linkedEntityId);
            if(!cdlList.isEmpty()){
                System.debug('Found ' + cdlList.size());
                for (ContentDocumentLink cdl : cdlList) {
                    ContentVersion cv = contentVersionMap.get(cdl.ContentDocumentId);
                    
                    if(cv != null && cv.isGeneratedByNintex__c && (cv.Document_Type__c == 'Generated URRF' || cv.Document_Type__c == 'Generated SPA')){
                        Boolean isURRF = cv.isGeneratedByNintex__c && cv.Document_Type__c == 'Generated URRF';
                        System.debug('isURRF ' + isURRF);
                        Customer_Unit__c customerUnit = customerUnitMap.get(linkedEntityId);
                        if (customerUnit != null) {
                            System.debug('Inside Customer UNit If');
                            Sales_Booking__c salesBooking = new Sales_Booking__c();
                            salesBooking.Id = customerUnit.Sales_Booking__c;
                            if (isURRF) {
                                System.debug('Inside URRF');
                                salesBooking.URRF_Generated__c = true;
                                salesBooking.URRF_Generation_Date__c = System.now();
                            } else if (cv.Document_Type__c == 'FGR NOC Generate') {
                                System.debug('Inside FGR NOC');
                                salesBooking.FGR_NOC_Generated__c = true;
                            } else if (cv.Document_Type__c == 'Generated FGR Agreement') {
                                System.debug('Inside FGR Agreement');
                                salesBooking.FGR_Agreement_Generated__c = true;
                            } else {
                                System.debug('Inside SPA');
                                salesBooking.Deal_Status__c = 'SPA Generated';
                                salesBooking.SPA_Generated__c = true;
                                
                                salesBooking.SPA_Generated_Date__c = System.now();
                            }
                            salesBookingsToUpdate.add(salesBooking);
                        }
                    }
                }
            } else {
                System.debug('No ContentDocumentLink found for ContentVersion ID: ');
            }
        }
        
        if(!salesBookingsToUpdate.isEmpty()){
            try {
                update salesBookingsToUpdate;
                System.debug('Updated Sales_Booking__c records: ' + salesBookingsToUpdate);
            } catch(DMLException e) {
                System.debug('Error updating Sales_Booking__c records: ' + e.getMessage());
            }
        }
    }
    
    public static void deleteSpaDocuments(Map<Id, ContentVersion> contentVersionMap, Map<Id, List<ContentDocumentLink>> linkedEntityToCdlMap) {
        System.debug('Delete Spa Method');
        List<ContentDocument> contentDocumentsToDelete = new List<ContentDocument>();
        Set<Id> linkedEntityIds = new Set<Id>();
        Set<Id> contentDocumentIdsToExclude = new Set<Id>();
        
        // Collect LinkedEntityIds and ContentDocumentIds for exclusion
        for (Id linkedEntityId : linkedEntityToCdlMap.keySet()) {
            linkedEntityIds.add(linkedEntityId);
            for (ContentDocumentLink cdl : linkedEntityToCdlMap.get(linkedEntityId)) {
                ContentVersion cv = contentVersionMap.get(cdl.ContentDocumentId);
                if (cv != null && !cv.isGeneratedByNintex__c && cv.Document_Type__c != 'Generated SPA') {
                    contentDocumentIdsToExclude.add(cv.ContentDocumentId);
                }
            }
        }
        
        // Query all relevant Customer_Unit__c records in bulk
        Map<Id, Customer_Unit__c> customerUnitMap = new Map<Id, Customer_Unit__c> ([SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE Id IN :linkedEntityIds]);
        
        // Query old SPA ContentDocumentLinks in bulk
        List<ContentDocumentLink> oldSpaDocuments = [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId IN :linkedEntityIds AND ContentDocumentId NOT IN :contentDocumentIdsToExclude
                                                     AND ContentDocumentId IN (SELECT ContentDocumentId FROM ContentVersion WHERE isGeneratedByNintex__c = true AND Document_Type__c = 'Generated SPA')];
        
        // Filter results and prepare ContentDocuments for deletion
        for (ContentDocumentLink oldCdl : oldSpaDocuments) {
            if (customerUnitMap.containsKey(oldCdl.LinkedEntityId)) {
                Customer_Unit__c customerUnit = customerUnitMap.get(oldCdl.LinkedEntityId);
                if (customerUnit != null && customerUnit.Sales_Booking__c != null) {
                    contentDocumentsToDelete.add(new ContentDocument(Id = oldCdl.ContentDocumentId));
                }
            }
        }
        
        if (!contentDocumentsToDelete.isEmpty()) {
            try{
                delete contentDocumentsToDelete;
                System.debug('Deleted ContentDocuments: ' + contentDocumentsToDelete);
            }catch (DMLException e) {
                System.debug('Error deleting old SPA ContentDocuments: ' + e.getMessage());
            }
        }
    }
    
    //Added by Koteswar
    public static void updateCaseStatusFromContentVersion(Map<Id, ContentVersion> contentVersionMap, Map<Id, List<ContentDocumentLink>> linkedEntityToCdlMap){
        System.debug('Update Case status Method');
        System.debug('linkedEntityToCdlMap==>'+linkedEntityToCdlMap);
        List<Case> casesToUpdate = new List<Case>();
        Map<Id, Set<Id>> linkedWithDocId = new Map<Id, Set<Id>> ();
        Map<Id, Set<Id>> linkedWithSalesBookingId = new Map<Id, Set<Id>> ();
        Map<Id, Set<Id>> linkedWithOldCustomerUnitId = new Map<Id, Set<Id>> ();
        Map<Id, Case> caseRecords = new Map<Id, Case>([SELECT Id, RecordType.Name, RecordType.DeveloperName, Is_SPA_Generated__c, SPA_Generated_Date__c, Is_NOC_Generated__c, NOC_Generated_Date__c, New_Sales_Booking__c, Sales_Booking__c, Existing_Customer_Unit__c,
                                                       New_Customer_Unit__c, Is_LOA_Generated__c, LOA_Generated_Date__c, Letter_of_Undertaking__c,Letter_of_Undertaking_Generated_Date__c,Handover_Letter_Signed__c,Handover_Undertaking_Signed__c  FROM Case
                                                       WHERE Id IN :linkedEntityToCdlMap.keySet()
                                                       AND (RecordType.DeveloperName = 'Assignment' OR RecordType.Name ='Lost SPA' OR RecordType.Name ='Addition of Joint Buyer' OR RecordType.Name ='Deletion of Joint Buyer'  OR RecordType.Name ='Upgrade/Downgrade' OR RecordType.DeveloperName = 'Handover')]);// included "Handover" Pruthvi-Bitrix-29904
        
        for(Id caseId : caseRecords.keySet()){
            Case caseRecord = caseRecords.get(caseId);
            List<ContentDocumentLink> cdlList = linkedEntityToCdlMap.get(caseId);
            if(!cdlList.isEmpty()){
                for(ContentDocumentLink cdl : cdlList){
                    ContentVersion cv = contentVersionMap.get(cdl.ContentDocumentId);
                    if(cv != null && cv.Document_Type__c == 'Generated SPA' && cv.isGeneratedByNintex__c){
                        caseRecord.Is_SPA_Generated__c = true;
                        caseRecord.SPA_Generated_Date__c = System.now();
                        
                        if(caseRecord.recordType.Name == 'Upgrade/Downgrade' || caseRecord.recordType.DeveloperName == 'Assignment') {
                            if(String.isNotEmpty(caseRecord.New_Customer_Unit__c)) {
                                if(linkedWithDocId.containsKey(caseRecord.New_Customer_Unit__c)) {
                                    linkedWithDocId.get(caseRecord.New_Customer_Unit__c).add(cdl.ContentDocumentId);
                                } else {
                                    linkedWithDocId.put(caseRecord.New_Customer_Unit__c, new Set<Id> {cdl.ContentDocumentId});
                                }
                            }
                            if(String.isNotEmpty(caseRecord.New_Sales_Booking__c)) {
                                if(linkedWithSalesBookingId.containsKey(caseRecord.New_Sales_Booking__c)) {
                                    linkedWithSalesBookingId.get(caseRecord.New_Sales_Booking__c).add(cdl.ContentDocumentId);
                                } else {
                                    linkedWithSalesBookingId.put(caseRecord.New_Sales_Booking__c, new Set<Id> {cdl.ContentDocumentId});
                                }
                            }
                        }
                        
                    } else if (cv.Document_Type__c == 'NOC' && cv.isGeneratedByNintex__c){
                        caseRecord.Is_NOC_Generated__c = true;
                        caseRecord.NOC_Generated_Date__c = System.now();
                        if(String.isNotEmpty(caseRecord.Existing_Customer_Unit__c)) {
                            if(linkedWithOldCustomerUnitId.containsKey(caseRecord.Existing_Customer_Unit__c)) {
                                linkedWithOldCustomerUnitId.get(caseRecord.Existing_Customer_Unit__c).add(cdl.ContentDocumentId);
                            } else {
                                linkedWithOldCustomerUnitId.put(caseRecord.Existing_Customer_Unit__c, new Set<Id> {cdl.ContentDocumentId});
                            }
                        }
                        
                    } else if (cv.Document_Type__c == 'LOA' && cv.isGeneratedByNintex__c){
                        caseRecord.Is_LOA_Generated__c = true;
                        caseRecord.LOA_Generated_Date__c = System.now();
                        
                    } else if (cv.Document_Type__c == 'Letter of Undertaking' && cv.isGeneratedByNintex__c){
                        caseRecord.Letter_of_Undertaking__c = true;
                        caseRecord.Letter_of_Undertaking_Generated_Date__c = System.now();
                        if(String.isNotEmpty(caseRecord.Existing_Customer_Unit__c)) {
                            if(linkedWithOldCustomerUnitId.containsKey(caseRecord.Existing_Customer_Unit__c)) {
                                linkedWithOldCustomerUnitId.get(caseRecord.Existing_Customer_Unit__c).add(cdl.ContentDocumentId);
                            } else {
                                linkedWithOldCustomerUnitId.put(caseRecord.Existing_Customer_Unit__c, new Set<Id> {cdl.ContentDocumentId});
                            }
                        }
                    } else if (cv.Document_Type__c == 'Signed Handover Letter') {      // start Pruthvi-Bitrix-29904
                            caseRecord.Handover_Letter_Signed__c = true;
                            if (String.isNotEmpty(caseRecord.Existing_Customer_Unit__c)) {
                                if (linkedWithOldCustomerUnitId.containsKey(caseRecord.Existing_Customer_Unit__c)) {
                                    linkedWithOldCustomerUnitId.get(caseRecord.Existing_Customer_Unit__c).add(cdl.ContentDocumentId);
                                } else {
                                    linkedWithOldCustomerUnitId.put(caseRecord.Existing_Customer_Unit__c, new Set<Id>{ cdl.ContentDocumentId });
                                }
                            }
                            if (String.isNotEmpty(caseRecord.Sales_Booking__c)) {
                                if (linkedWithSalesBookingId.containsKey(caseRecord.Sales_Booking__c)) {
                                    linkedWithSalesBookingId.get(caseRecord.Sales_Booking__c).add(cdl.ContentDocumentId);
                                } else {
                                    linkedWithSalesBookingId.put(caseRecord.Sales_Booking__c, new Set<Id>{ cdl.ContentDocumentId });
                                }
                    }
                        } else if (cv.Document_Type__c == 'Signed Handover Undertaking') {
                            caseRecord.Handover_Undertaking_Signed__c = true;
                            if (String.isNotEmpty(caseRecord.Existing_Customer_Unit__c)) {
                                if (linkedWithOldCustomerUnitId.containsKey(caseRecord.Existing_Customer_Unit__c)) {
                                    linkedWithOldCustomerUnitId.get(caseRecord.Existing_Customer_Unit__c).add(cdl.ContentDocumentId);
                                } else {
                                    linkedWithOldCustomerUnitId.put(caseRecord.Existing_Customer_Unit__c, new Set<Id>{ cdl.ContentDocumentId });
                                }
                            }
                            if (String.isNotEmpty(caseRecord.Sales_Booking__c)) {
                                if (linkedWithSalesBookingId.containsKey(caseRecord.Sales_Booking__c)) {
                                    linkedWithSalesBookingId.get(caseRecord.Sales_Booking__c).add(cdl.ContentDocumentId);
                                } else {
                                    linkedWithSalesBookingId.put(caseRecord.Sales_Booking__c, new Set<Id>{ cdl.ContentDocumentId });
                                }
                            }
                        }  //end Pruthvi-Bitrix-29904
                }
            }
            casesToUpdate.add(caseRecord);
        }
        System.debug('linkedWithDocId ==>'+ JSON.serialize(linkedWithDocId));
        
        if(!casesToUpdate.isEmpty()){
            try {
                update casesToUpdate;
                System.debug('Updated Case records: ' + casesToUpdate);
                if(!linkedWithDocId.keySet().isEmpty()) {
                    copyDocToCustomerUnit(linkedWithDocId);
                }
                if(!linkedWithSalesBookingId.keySet().isEmpty()) {
                    copyDocToCustomerUnit(linkedWithSalesBookingId);
                }
                if(!linkedWithOldCustomerUnitId.keySet().isEmpty()) {
                    copyDocToCustomerUnit(linkedWithOldCustomerUnitId);
                }
            } catch (DMLException e) {
                System.debug('Error updating Case records: ' + e.getMessage());
            }
        }
    }
    
    
    
    public static void copyDocToCustomerUnit( Map<Id, Set<Id>> linkedEntityIdToCU) {
        List<ContentDocumentLink> cdlListToInsert = new List<ContentDocumentLink> ();
        for(Id customerUnit :linkedEntityIdToCU.keySet()) {
            for(Id contentDocId :linkedEntityIdToCU.get(customerUnit)) {
                ContentDocumentLink cdl = new ContentDocumentLink();
                cdl.ContentDocumentId = contentDocId;
                cdl.LinkedEntityId = customerUnit;
                cdl.ShareType = 'V';
                cdl.Visibility = 'AllUsers';
                cdlListToInsert.add(cdl);
            }
        }
        if(!cdlListToInsert.isEmpty()) {
            INSERT cdlListToInsert;
        }
    }
    
    public static void updateCustomerUnitStatusFromContentVersion(Map<Id, ContentVersion> contentVersionMap, Map<Id, List<ContentDocumentLink>> linkedEntityToCdlMap){
        System.debug('Update Customer Unit Method');
        Map<Id, Customer_Unit__c> customerUnits = new Map<Id, Customer_Unit__c> ([SELECT Id, Cancellation_Notice_Generated__c, Cancellation_Notice_Generated_Date__c, Sales_Booking__c, 
                                                                                Account__c, Project__c, Building__c, Paid_Percentage__c, Paid_Amount_Installment__c, Project__r.Handover_Eligibility_Amount__c,
                                                                                (SELECT Id, Subject, Calling_List__c FROM Cases__r WHERE Subject like 'SR - Handover : %')
                                                                                FROM Customer_Unit__c WHERE Id IN :linkedEntityToCdlMap.keySet()]);
        List<Customer_Unit__c> customerUnitsToUpdate = new List<Customer_Unit__c>();
        Set<Id> sbIdsSet = new Set<Id> ();
        Set<Id> sbIds2Set = new Set<Id> ();
        List<ContentDocumentLink> cdlToINsert = new List<ContentDocumentLink> ();
        List<Calling_List__c> lastCL = new List<Calling_List__c>();
        
        // New collections for handover notice processing
        List<Calling_List__c> callingListsToInsert = new List<Calling_List__c>();
        List<Case> casesToInsert = new List<Case>();
        Map<Id, Set<Id>> cuIdToCdIds = new Map<Id, Set<Id>>();
        
        // Get required IDs for handover processing
        Id handoverQueueId = getHandoverQueueId('Handover Queue');
        Id callingListHandoverRecordType = getCallingListRecordType();
        Id caseHandoverRecordType = getCaseRecordType();
        
        for(Id customerId : customerUnits.keySet()){
            Customer_Unit__c customerUnit = customerUnits.get(customerId);
            List<ContentDocumentLink> cdlList = linkedEntityToCdlMap.get(customerId);
            for(ContentDocumentLink cdl : cdlList){
                ContentVersion cv = contentVersionMap.get(cdl.ContentDocumentId);
                System.debug('cv.Document_Type__c ==>'+ cv.Document_Type__c );
                if(cv != null && cv.Document_Type__c == 'Termination Notice' && cv.isGeneratedByNintex__c == true){
                    customerUnit.Cancellation_Notice_Generated__c = true;
                    customerUnit.Cancellation_Notice_Generated_Date__c = System.now();
                    List<Case> lstCase = [Select Id from Case Where Existing_Customer_Unit__c =:customerId AND RecordType.Name = 'Termination'];
                    if(!lstCase.isEmpty()){
                        cdlToINsert.add(new ContentDocumentLink(
                            ContentDocumentId = cdl.ContentDocumentId,
                            LinkedEntityId = lstCase[0].Id,
                            ShareType = 'V',
                            Visibility = 'AllUsers'
                        ));}
                    
                } else if((cv.Document_Type__c == 'Generated SPA' || cv.Document_Type__c == 'Generated URRF') && cv.isGeneratedByNintex__c == true) {
                    cdlToINsert.add(new ContentDocumentLink(
                        ContentDocumentId = cdl.ContentDocumentId,
                        LinkedEntityId = customerUnit.Sales_Booking__c,
                        ShareType = 'V',
                        Visibility = 'AllUsers'
                    ));
                    if(cv.Document_Type__c == 'Generated URRF' ){
                        Set<Id> cuIds = new Set<Id>();
                        cuIds.add(customerId);
                        if (!cuIds.isEmpty()) {// Label.Docusign_URRF 'f9009580-c919-4d09-b751-d2c742f4ba5f' commented as need to trigger urrf
                            SendSPADocumentsFuture.sendDocumentForSignature(cuIds, 'URRF',Label.Docusign_URRF);
                        }
                        sbIdsSet.add(customerUnits.get(customerId).Sales_Booking__c);
                        /*
if(cv.Title.contains('NotDraft')){
Set<Id> cuIds = new Set<Id>();
cuIds.add(customerId);
if (!cuIds.isEmpty()) {// Label.Docusign_URRF 'f9009580-c919-4d09-b751-d2c742f4ba5f' commented as need to trigger urrf
SendSPADocumentsFuture.sendDocumentForSignature(cuIds, 'URRF_NotDraft',Label.Docusign_URRF);
}
}else {
sbIdsSet.add(customerUnits.get(customerId).Sales_Booking__c);
}*/
                    }
                    
                    if(cv.Document_Type__c == 'Generated SPA') {
                        sbIds2Set.add(customerUnits.get(customerId).Sales_Booking__c);
                        /*
if(cv.Title.contains('NotDraft')){
Set<Id> cuIds = new Set<Id>();
cuIds.add(customerId);
if (!cuIds.isEmpty()) {// Label.Docusign_URRF 'f9009580-c919-4d09-b751-d2c742f4ba5f' commented as need to trigger urrf
SendSPADocumentsFuture.sendDocumentForSignature(cuIds, 'SPA_NotDraft',System.Label.SPA_DocuSign_Temp_Id);
}
}else {
sbIds2Set.add(customerUnits.get(customerId).Sales_Booking__c);
}*/
                    }
                    
                }//Added by Sujata
                else if(cv != null && cv.Document_Type__c == 'Handover Notice'){
                    customerUnit.Handover_Notice_Generated__c = true;
                    customerUnit.Notice_Generated_Date__c = System.now();
                    
                    // Create calling list record for handover
                    Boolean caseExist = false;
                    Boolean callinglistExist = false;
                    for(Case existingcaseitr: customerUnit.Cases__r){
                        caseExist = true;
                        if(existingcaseitr.Calling_List__c != null) callinglistExist = true;
                    }
                    if (handoverQueueId != null && callingListHandoverRecordType != null) {
                        if(!callinglistExist){
                            Calling_List__c newCallingList = new Calling_List__c(
                                Customer_Unit__c = customerUnit.Id,
                                Sales_Booking__c = customerUnit.Sales_Booking__c,
                                Account__c = customerUnit.Account__c,
                                RecordTypeId = callingListHandoverRecordType,
                                OwnerId = handoverQueueId,
                                Collection_Bucket__c = customerUnit.Paid_Percentage__c == null || customerUnit.Paid_Percentage__c < 75 ? 
                                    'Generic' : (customerUnit.Paid_Percentage__c == 100 ? '100%' : '75%')
                            );
                            callingListsToInsert.add(newCallingList);
                        }
                        // Prepare content document IDs for later case linking
                        List<ContentDocumentLink> cdls = [
                            SELECT ContentDocumentId 
                            FROM ContentDocumentLink 
                            WHERE LinkedEntityId = :customerUnit.Id
                        ];
                        Set<Id> cdIds = new Set<Id>();
                        for (ContentDocumentLink cdLink : cdls) {
                            cdIds.add(cdLink.ContentDocumentId);
                        }
                        cuIdToCdIds.put(customerUnit.Id, cdIds);
                    }
                }
                else if(cv != null && cv.Document_Type__c == 'Defaulter notice'){
                    lastCL = [SELECT Id FROM Calling_List__c WHERE Customer_Unit__c = :customerId AND RecordType.Name = 'Collection_List' LIMIT 1];
                    System.debug('lastCL ==>'+ lastCL );
                    
                    if(!lastCL.isEmpty()){
                        cdlToINsert.add(new ContentDocumentLink(
                            ContentDocumentId = cdl.ContentDocumentId,
                            LinkedEntityId =lastCL[0].Id,
                            ShareType = 'V',
                            Visibility = 'AllUsers'
                        ));
                        lastCL[0].Defaulter_Notice_Generated__c = true;
                        
                    }
                }
                  else if(cv != null && cv.Document_Type__c == 'Remedy Notice'){ //Added by ATHIRA
                    customerUnit.Remedy_Notice_Generated__c = true;
                   
                 }
                   else if(cv != null && cv.Document_Type__c == 'Default Notice'){ //Added by ATHIRA
                    customerUnit.Remedy_Notice_Generated_Category_B__c = true;
                   
                 }
                //END:BY ATHIRA

            }
            customerUnitsToUpdate.add(customerUnit);
        }
        
        // Process handover notice related DML operations
        if (!callingListsToInsert.isEmpty() && caseHandoverRecordType != null && handoverQueueId != null) {
            try {
                // Step 1: Insert Calling List records
                Database.SaveResult[] callingListResults = Database.insert(callingListsToInsert, false);
                
                List<Calling_List__c> insertedCallingLists = new List<Calling_List__c>();
                for (Integer i = 0; i < callingListResults.size(); i++) {
                    if (callingListResults[i].isSuccess()) {
                        callingListsToInsert[i].Id = callingListResults[i].getId();
                        insertedCallingLists.add(callingListsToInsert[i]);
                    } else {
                        System.debug('Calling List creation failed: ' + getErrorMessage(callingListResults[i].getErrors()));
                    }
                }
                
                // Step 2: Create Cases
                Map<Id, Decimal> cuIdVsLeftAmountMap = new Map<Id, Decimal>();
                if (!insertedCallingLists.isEmpty()) {
                    for (Calling_List__c callingList : insertedCallingLists) {
                        Customer_Unit__c customerUnit = customerUnits.get(callingList.Customer_Unit__c);
                        Boolean caseExist = false;
                        Boolean callinglistExist = false;
                        for(Case existingcaseitr: customerUnit.Cases__r){
                            caseExist = true;
                            if(existingcaseitr.Calling_List__c != null) callinglistExist = true;
                        }
                        if(!caseExist){
                            Case caseRec = new Case(
                                OwnerId = handoverQueueId,
                                RecordTypeId = caseHandoverRecordType,
                                Status = 'Pending with Finance',
                                Subject = 'SR - Handover',
                                Origin = 'Handover',
                                Calling_List__c = callingList.Id,
                                Existing_Customer_Unit__c = callingList.Customer_Unit__c,
                                Sales_Booking__c = callingList.Sales_Booking__c,
                                AccountId = callingList.Account__c
                            );
                            casesToInsert.add(caseRec);
                        }
                    }
                    
                    // Insert Cases
                    Database.SaveResult[] caseResults = Database.insert(casesToInsert, false);
                    
                    List<Case> insertedCases = new List<Case>();
                    Map<Id, Id> callingListIdToCaseId = new Map<Id, Id>();
                    
                    for (Integer i = 0; i < caseResults.size(); i++) {
                        if (caseResults[i].isSuccess()) {
                            casesToInsert[i].Id = caseResults[i].getId();
                            insertedCases.add(casesToInsert[i]);
                            callingListIdToCaseId.put(casesToInsert[i].Calling_List__c, casesToInsert[i].Id);

                            Customer_Unit__c customerUnit = customerUnits.get(casesToInsert[i].Existing_Customer_Unit__c);
                            Decimal paidAmount = customerUnit.Paid_Amount_Installment__c;
                            Decimal thresholdAmountForHandover = customerUnit.Project__r.Handover_Eligibility_Amount__c;

                            if (paidAmount < thresholdAmountForHandover) {
                                cuIdVsLeftAmountMap.put(customerUnit.Id, thresholdAmountForHandover - paidAmount);
                            }
                        } else {
                            System.debug('Case creation failed: ' + getErrorMessage(caseResults[i].getErrors()));
                        }
                    }

                    generateFutureInstallmentInvoices(cuIdVsLeftAmountMap);
                    createOtherChargesOnCustomerUnit(insertedCases);
                    
                    // Step 3: Create ContentDocumentLinks for Cases
                    if (!insertedCases.isEmpty()) {
                        List<ContentDocumentLink> toInsertCDLs = new List<ContentDocumentLink>();
                        
                        for (Case caseRec : insertedCases) {
                            Set<Id> cdids = cuIdToCdIds.get(caseRec.Existing_Customer_Unit__c);
                            if (cdids != null) {
                                for (Id cdId : cdids) {
                                    toInsertCDLs.add(new ContentDocumentLink(
                                        LinkedEntityId = caseRec.Id,
                                        ShareType = 'I',
                                        ContentDocumentId = cdId
                                    ));
                                }
                            }
                        }
                        
                        // Insert ContentDocumentLinks
                        if (!toInsertCDLs.isEmpty()) {
                            Database.SaveResult[] cdlResults = Database.insert(toInsertCDLs, false);
                            for (Database.SaveResult cdlResult : cdlResults) {
                                if (!cdlResult.isSuccess()) {
                                    System.debug('ContentDocumentLink creation failed: ' + 
                                        getErrorMessage(cdlResult.getErrors()));
                                }
                            }
                        }
                        
                        // Step 4: Update Case subjects with CaseNumber
                        List<Case> casesWithNumbers = [
                            SELECT Id, Subject, CaseNumber 
                            FROM Case 
                            WHERE Id IN :new List<Id>(callingListIdToCaseId.values())
                        ];
                        
                        for (Case caseRec : casesWithNumbers) {
                            caseRec.Subject = 'SR - Handover : ' + caseRec.CaseNumber;
                        }
                        
                        if (!casesWithNumbers.isEmpty()) {
                            Database.SaveResult[] caseUpdateResults = Database.update(casesWithNumbers, false);
                            for (Database.SaveResult caseUpdateResult : caseUpdateResults) {
                                if (!caseUpdateResult.isSuccess()) {
                                    System.debug('Case subject update failed: ' + 
                                        getErrorMessage(caseUpdateResult.getErrors()));
                                }
                            }
                        }
                        
                        // Step 5: Update Calling Lists with Case references
                        List<Calling_List__c> callingListsToUpdate = new List<Calling_List__c>();
                        for (Calling_List__c callingList : insertedCallingLists) {
                            if (callingListIdToCaseId.containsKey(callingList.Id)) {
                                callingListsToUpdate.add(new Calling_List__c(
                                    Id = callingList.Id, 
                                    Case__c = callingListIdToCaseId.get(callingList.Id)
                                ));
                            }
                        }
                        
                        if (!callingListsToUpdate.isEmpty()) {
                            Database.SaveResult[] callingListUpdateResults = Database.update(callingListsToUpdate, false);
                            for (Database.SaveResult callingListUpdateResult : callingListUpdateResults) {
                                if (!callingListUpdateResult.isSuccess()) {
                                    System.debug('Calling List update failed: ' + 
                                        getErrorMessage(callingListUpdateResult.getErrors()));
                                }
                            }
                        }
                    }
                }
            } catch (Exception e) {
                System.debug('Error in handover notice processing: ' + e.getMessage());
            }
        }
        
        // Continue with existing logic...
        if(!customerUnitsToUpdate.isEmpty()){
            try{
                update customerUnitsToUpdate;
                System.debug('Updated Customer Unit records: ' + customerUnitsToUpdate);
                if(!sbIdsSet.isEmpty()) {
                    try {
                        updateURRFGenerateStatusOnSB(sbIdsSet);
                    } catch (Exception ex) {
                        System.debug('Error Updating URRF checkboxes =>'+ ex.getMessage());
                    }
                }
                
                if(!sbIds2Set.isEmpty()) {
                    try {
                        updateSPAGeneratedStatusOnSB(sbIds2Set);
                    } catch (Exception ex) {
                        System.debug('Error Updating URRF checkboxes =>'+ ex.getMessage());
                    }
                }
                
            }catch (DMLException e) {
                System.debug('Error updating Customer Unit records: ' + e.getMessage());
            }
        }
        
        if(!cdlToINsert.isEmpty()) {
            try {
                INSERT cdlToINsert;
            } catch (Exception ex) {
                System.debug('Error Inserting CDL ' + ex.getMessage());
            }
        }
        
        if(!lastCL.isEmpty()) {
            try {
                UPDATE lastCL;
            } catch (Exception ex) {
                System.debug('Error Inserting CDL ' + ex.getMessage());
            }
        }
    }

    // Helper methods to add to ContentVersionTriggerHandler
    private static Id getHandoverQueueId(String handoverQueueName) {
        try {
            List<Group> handoverQueues = [
                SELECT Id, Name, DeveloperName, Type 
                FROM Group 
                WHERE Type = 'Queue' AND Name = :handoverQueueName 
                LIMIT 1
            ];
            return handoverQueues.isEmpty() ? null : handoverQueues[0].Id;
        } catch (QueryException e) {
            System.debug('Handover queue not found: ' + handoverQueueName);
            return null;
        }
    }

    private static Id getCallingListRecordType() {
        try {
            return Schema.SObjectType.Calling_List__c.getRecordTypeInfosByName().get('Handover List')?.getRecordTypeId();
        } catch (Exception e) {
            System.debug('Calling List record type not found: ' + e.getMessage());
            return null;
        }
    }

    private static Id getCaseRecordType() {
        try {
            return Schema.SObjectType.Case.getRecordTypeInfosByName().get('Handover')?.getRecordTypeId();
        } catch (Exception e) {
            System.debug('Case record type not found: ' + e.getMessage());
            return null;
        }
    }

    @testvisible
    private static String getErrorMessage(List<Database.Error> errors) {
        List<String> errorMessages = new List<String>();
        for (Database.Error error : errors) {
            errorMessages.add(error.getMessage());
        }
        return String.join(errorMessages, '; ');
    }
    
    public static void updateURRFGenerateStatusOnSB(Set<Id> sbIdsSet) {
        List<Sales_Booking__c> sbList = [SELECT Id, URRF_Generated__c, URRF_Generation_Date__c FROM Sales_Booking__c WHERE Id IN:sbIdsSet];
        for(Sales_Booking__c sb :sbList) {
            sb.URRF_Generated__c = TRUE;
            sb.URRF_Generation_Date__c = System.now();
        }
        UPDATE sbList;
    }
    
    public static void updateSPAGeneratedStatusOnSB(Set<Id> sbIdsSet) {
        List<Sales_Booking__c> sbList = [SELECT Id, URRF_Generated__c,New_Buyer_Added__c,Buyer_Deleted__c,New_Buyer_SPA_Generated__c,New_Buyer_KYC_Done__c, URRF_Generation_Date__c FROM Sales_Booking__c WHERE Id IN:sbIdsSet];
        for(Sales_Booking__c sb :sbList) {
            
            if(sb.New_Buyer_Added__c == true && sb.New_Buyer_KYC_Done__c == true){
                sb.New_Buyer_SPA_Generated__c = true;
                sb.New_Buyer_Added__c = false;
            }
            if(sb.Buyer_Deleted__c == true){
                sb.New_Buyer_SPA_Generated__c = true;
                sb.Buyer_Deleted__c = false;
            }
            sb.SPA_Generated__c = TRUE;
            sb.SPA_Generated_Date__c = System.now();
            // sb.Deal_Status__c = 'SPA generated';
            // sb.SPA_Status__c = 'SPA generated';
        }
        UPDATE sbList;
    }
    //update Generate Agency agreement field true
    public static void updateAgencyGenerateBrokerAgreement(Map<Id, ContentVersion> contentVersionMap, Map<Id, List<ContentDocumentLink>> linkedEntityToCdlMap) {
        System.debug('Update Agency Broker Agreement Status');
        List<Agency__c> agenciesToUpdate = new List<Agency__c>();
        Set<Id> linkedEntityIds = new Set<Id>();
        linkedEntityIds.addAll(linkedEntityToCdlMap.keySet());
        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([SELECT Id,Company_Email__c, Name,Signed_NOC__c,Signed_Agreement__c, Generate_Broker_Agreement__c FROM Agency__c WHERE Id IN :linkedEntityIds]);
        for (Id linkedEntityId : linkedEntityToCdlMap.keySet()) {
            List<ContentDocumentLink> cdlList = linkedEntityToCdlMap.get(linkedEntityId);
            if (!cdlList.isEmpty()) {
                for (ContentDocumentLink cdl : cdlList) {
                    ContentVersion cv = contentVersionMap.get(cdl.ContentDocumentId);
                    Agency__c agency = agencyMap.get(linkedEntityId);
                    if (agency != null) {
                        if (cv != null && cv.isGeneratedByNintex__c && cv.Document_Type__c == 'Agency Agreement') {
                            agency.Generate_Broker_Agreement__c = true;
                            agenciesToUpdate.add(agency);
                        }
                        else if(cv != null && cv.Document_Type__c == 'Signed Agency Agreement'){
                            agency.Signed_Agreement__c = true;
                            agency.Agreement_Status__c = 'AGREEMENT COMPLETELY SIGNED';
                            agency.Status__c = 'Active';
                            agenciesToUpdate.add(agency);
                        } else if (cv != null && cv.Document_Type__c == 'Signed NOC'){
                            agency.Signed_NOC__c = true;
                            agenciesToUpdate.add(agency);
                            //sendNOCToAgency(cv.Id, agency.Company_Email__c, agency); //no longer need to send signed NOC document
                        }
                    }
                }
            } else {
                System.debug('No ContentDocumentLink found for linkedEntityId: ' + linkedEntityId);
            }
        }
        if (!agenciesToUpdate.isEmpty()) {
            try {
                update agenciesToUpdate;
                System.debug('Updated Agency records: ' + agenciesToUpdate);
            } catch (DMLException e) {
                System.debug('Error updating Agency records: ' + e.getMessage());
            }
        }
    }
    
    public static void sendNOCToAgency(Id contentVersionId, String recipientEmail, Agency__c agency) {
        OrgWideEmailAddress orgmailids = [SELECT Id FROM OrgWideEmailAddress WHERE DisplayName = 'Samana No Reply' LIMIT 1];
        ContentVersion cv = [SELECT Title, VersionData, FileExtension FROM ContentVersion WHERE Id = :contentVersionId LIMIT 1];
        EmailTemplate emailTemplateRec = [SELECT Id, HtmlValue, Body, Subject FROM EmailTemplate WHERE DeveloperName = 'Signed_Agency_NOC' LIMIT 1];
        
        String htmlBody = emailTemplateRec.HtmlValue.replace('{!Agency__c.Name}', agency.Name != null ? agency.Name : '');
        String subject = emailTemplateRec.Subject.replace('{!Agency__c.Name}', agency.Name != null ? agency.Name : '');
        
        Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
        attachment.setFileName(cv.Title + '.' + cv.FileExtension);
        attachment.setBody(cv.VersionData);
        
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(new String[] { recipientEmail });
        email.setSubject(subject);
        email.setHtmlBody(htmlBody);
        email.setFileAttachments(new Messaging.EmailFileAttachment[] { attachment });
        email.setOrgWideEmailAddressId(orgmailids.Id);
        email.setSaveAsActivity(false);
        if(!Test.isRunningTest()){
            Messaging.sendEmail(new Messaging.SingleEmailMessage[] { email });
        }
    }
    public static void updateFGRFields(Map<Id, ContentVersion> contentVersionMap, Map<Id, List<ContentDocumentLink>> linkedEntityToCdlMap) {
        System.debug('Update Agency Broker Agreement Status');
        List<Agency__c> agenciesToUpdate = new List<Agency__c>();
        Set<Id> linkedEntityIds = new Set<Id>();
        linkedEntityIds.addAll(linkedEntityToCdlMap.keySet());
        List<Sales_Booking__c> sbList = new List<Sales_Booking__c>();
        List<Fixed_Guaranteed_Returns__c> fgrList = new List<Fixed_Guaranteed_Returns__c>();
        Map<Id, Fixed_Guaranteed_Returns__c> fgrMap = new Map<Id, Fixed_Guaranteed_Returns__c>([SELECT Id,Sales_Booking__c FROM Fixed_Guaranteed_Returns__c WHERE Id IN :linkedEntityIds]);
        for (Id linkedEntityId : linkedEntityToCdlMap.keySet()) {
            List<ContentDocumentLink> cdlList = linkedEntityToCdlMap.get(linkedEntityId);
            if (!cdlList.isEmpty()) {
                for (ContentDocumentLink cdl : cdlList) {
                    ContentVersion cv = contentVersionMap.get(cdl.ContentDocumentId);
                    Fixed_Guaranteed_Returns__c fgr = fgrMap.get(linkedEntityId);
                    if (fgr != null) {
                        Sales_Booking__c sb = new Sales_Booking__c();
                        sb.Id = fgr.Sales_Booking__c;
                        Fixed_Guaranteed_Returns__c fgrToUpdate = new Fixed_Guaranteed_Returns__c();
                        fgrToUpdate.Id = fgr.Id;
                        if (cv != null && cv.isGeneratedByNintex__c && cv.Document_Type__c == 'Generated FGR Agreement') {
                            sb.FGR_Agreement_Generated__c = true;
                            //fgrToUpdate.FGR_Agreement_Generated__c = true;
                            //fgrList.add(fgrToUpdate);
                            sbList.add(sb);
                        }
                        else if(cv != null && cv.isGeneratedByNintex__c && cv.Document_Type__c == 'Geneareted FGR NOC'){
                            sb.FGR_NOC_Generated__c = true;
                            //fgrToUpdate.FGR_NOC_Generated__c = true;
                            //fgrList.add(fgrToUpdate);
                            sbList.add(sb);
                        } else if(cv != null && cv.isGeneratedByNintex__c && cv.Document_Type__c == 'Signed FGR NOC'){
                            sb.FGR_NOC_Signed__c = true;
                            //fgrToUpdate.FGR_NOC_Signed__c = true;
                            fgrToUpdate.Status__c = 'FGR NOC Signed';
                            fgrList.add(fgrToUpdate);
                            //sbList.add(sb);
                        } else if (cv != null && cv.isGeneratedByNintex__c && cv.Document_Type__c == 'Signed FGR Agreement'){
                            sb.FGR_Agreement_Signed__c = true;
                            sb.FGR_Status__c ='Approved';
                            fgrToUpdate.Status__c = 'Confirmed';//pruthvi
                            fgrList.add(fgrToUpdate);//pruthvi
                            //sbList.add(sb);
                        }
                    }
                }
            } else {
                System.debug('No ContentDocumentLink found for linkedEntityId: ' + linkedEntityId);
            }
        }
        if (!sbList.isEmpty() ) {
            try {
                update sbList;
                //update fgrList;
                System.debug('Updated FGR records: ' + sbList);
            } catch (DMLException e) {
                System.debug('Error updating FGR records: ' + e.getMessage());
            }
        }
    }

    // After Insert / After Update
    // When a ContentVersion linked to Agency_Onboarding__c is created or updated,
    // set the matching document checkbox fields to true based on Document_Type__c.
    public static void updateAgencyOnboardingDocumentFlags(List<ContentVersion> contentVersions) {
        List<Id> contentDocumentIds = new List<Id>();
        Map<Id, ContentVersion> contentVersionMap = new Map<Id, ContentVersion>();

        for (ContentVersion cv : contentVersions) {
            if (cv.ContentDocumentId != null && String.isNotBlank(cv.Document_Type__c)) {
                contentVersionMap.put(cv.ContentDocumentId, cv);
                contentDocumentIds.add(cv.ContentDocumentId);
            }
        }

        if (contentDocumentIds.isEmpty()) {
            return;
        }

        // Find ContentDocumentLinks that point to Agency_Onboarding__c records
        Map<Id, List<Id>> agencyOnboardingToDocIds = new Map<Id, List<Id>>();
        for (ContentDocumentLink cdl : [
            SELECT ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE ContentDocumentId IN :contentDocumentIds
        ]) {
            Id linkedEntityId = cdl.LinkedEntityId;
            if (linkedEntityId.getSObjectType() == Agency_Onboarding__c.SObjectType) {
                if (!agencyOnboardingToDocIds.containsKey(linkedEntityId)) {
                    agencyOnboardingToDocIds.put(linkedEntityId, new List<Id>());
                }
                agencyOnboardingToDocIds.get(linkedEntityId).add(cdl.ContentDocumentId);
            }
        }

        if (agencyOnboardingToDocIds.isEmpty()) {
            return;
        }

        Map<Id, Agency_Onboarding__c> agencyOnboardingMap = new Map<Id, Agency_Onboarding__c>([
               SELECT Id, Status__c, Registration_Status__c, Valid_trade_license__c, Rera_certificate__c, Passport_of_signatories__c,
                 Emirates_ID_of_Signatories__c, National_ID_Uploaded__c, National_ID_Verified_by_AOT__c,
                 Visa__c, MOA_POA__c, Cancelled_Cheque_SOA__c,
                 IBAN_Letter_Bank_confirmation_letter__c, VAT_Certificate_TRN_Certificate__c,
                 S2_IBAN_Uploaded__c, S2_CancelledCheque_Uploaded__c, S2_MOA_POA_Uploaded__c,
                 S2_SOA_Uploaded__c, S2_VAT_TRN_Uploaded__c
            FROM Agency_Onboarding__c
            WHERE Id IN :agencyOnboardingToDocIds.keySet()
        ]);

        List<Agency_Onboarding__c> agencyOnboardingsToUpdate = new List<Agency_Onboarding__c>();

        for (Id agencyOnboardingId : agencyOnboardingToDocIds.keySet()) {
            Agency_Onboarding__c ao = agencyOnboardingMap.get(agencyOnboardingId);
            if (ao == null) continue;

            Boolean needsUpdate = false;

            for (Id docId : agencyOnboardingToDocIds.get(agencyOnboardingId)) {
                ContentVersion cv = contentVersionMap.get(docId);
                if (cv == null || String.isBlank(cv.Document_Type__c)) continue;

                String docType = cv.Document_Type__c;
                String docTypeLower = docType.toLowerCase();
                String normalizedDocType = docTypeLower.replace(' ', '');
                String statusLower = ao.Status__c == null ? '' : ao.Status__c.toLowerCase();
                Boolean isStage2Record = statusLower.contains('stage 2')
                    || ao.Status__c == 'Approved – Stage 1 Completed'
                    || ao.Status__c == 'Fully Approved';
                Boolean isOtherDocument = docTypeLower == 'others' || docTypeLower == 'other documents';

                if (isStage2Record) {
                    if (isOtherDocument) {
                        // "Other Documents" has no dedicated S2 upload flag; keep status flow consistent on re-upload.
                        needsUpdate = true;
                    }
                    if (!ao.S2_IBAN_Uploaded__c && (docTypeLower.contains('iban') || docTypeLower.contains('bank letter'))) {
                        ao.S2_IBAN_Uploaded__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.IBAN_Letter_Bank_confirmation_letter__c && (docTypeLower.contains('iban') || docTypeLower.contains('bank confirmation') || docTypeLower.contains('bank letter'))) {
                        ao.IBAN_Letter_Bank_confirmation_letter__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.S2_CancelledCheque_Uploaded__c && docTypeLower.contains('cancelled cheque')) {
                        ao.S2_CancelledCheque_Uploaded__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.S2_SOA_Uploaded__c && (docTypeLower == 'soa' || docTypeLower.contains(' soa') || docTypeLower.contains('soa ') || docTypeLower.contains('/soa') || docTypeLower.contains('statement of account'))) {
                        ao.S2_SOA_Uploaded__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.Cancelled_Cheque_SOA__c && (docTypeLower.contains('cancelled cheque') || docTypeLower == 'soa' || docTypeLower.contains('/soa') || docTypeLower.contains('statement of account'))) {
                        ao.Cancelled_Cheque_SOA__c = true;
                        needsUpdate = true;
                    }
                    if (normalizedDocType.contains('cancelledcheque/soa')) {
                        if (!ao.S2_CancelledCheque_Uploaded__c) {
                            ao.S2_CancelledCheque_Uploaded__c = true;
                            needsUpdate = true;
                        }
                        if (!ao.S2_SOA_Uploaded__c) {
                            ao.S2_SOA_Uploaded__c = true;
                            needsUpdate = true;
                        }
                        if (!ao.Cancelled_Cheque_SOA__c) {
                            ao.Cancelled_Cheque_SOA__c = true;
                            needsUpdate = true;
                        }
                    }
                    if (!ao.S2_MOA_POA_Uploaded__c && (docTypeLower.contains('moa') || docTypeLower.contains('poa'))) {
                        ao.S2_MOA_POA_Uploaded__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.MOA_POA__c && (docTypeLower.contains('moa') || docTypeLower.contains('poa'))) {
                        ao.MOA_POA__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.S2_VAT_TRN_Uploaded__c && (docTypeLower.contains('vat') || docTypeLower.contains('trn'))) {
                        ao.S2_VAT_TRN_Uploaded__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.VAT_Certificate_TRN_Certificate__c && (docTypeLower.contains('vat') || docTypeLower.contains('trn'))) {
                        ao.VAT_Certificate_TRN_Certificate__c = true;
                        needsUpdate = true;
                    }
                } else {
                    if (isOtherDocument) {
                        // "Other Documents" has no dedicated Stage 1 upload flag; still count as valid re-upload activity.
                        needsUpdate = true;
                    }
                    if (!ao.Valid_trade_license__c && docTypeLower.contains('trade license')) {
                        ao.Valid_trade_license__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.Rera_certificate__c && docTypeLower.contains('rera')) {
                        ao.Rera_certificate__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.Passport_of_signatories__c && docTypeLower.contains('passport')) {
                        ao.Passport_of_signatories__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.Emirates_ID_of_Signatories__c && (
                            docTypeLower.contains('emirates id') ||
                            docTypeLower == 'eid' ||
                            docTypeLower.startsWith('eid ') ||
                            docTypeLower.contains('(eid)'))) {
                        ao.Emirates_ID_of_Signatories__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.National_ID_Uploaded__c && docTypeLower.contains('national id')
                            && !docTypeLower.contains('national id verified')) {
                        ao.National_ID_Uploaded__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.National_ID_Verified_by_AOT__c && docTypeLower.contains('national id verified')) {
                        ao.National_ID_Verified_by_AOT__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.Visa__c && docTypeLower.contains('visa')) {
                        ao.Visa__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.MOA_POA__c && (docTypeLower.contains('moa') || docTypeLower.contains('poa'))) {
                        ao.MOA_POA__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.Cancelled_Cheque_SOA__c && (docTypeLower.contains('cancelled cheque') || docTypeLower == 'soa' || docTypeLower.contains('/soa') || docTypeLower.contains('statement of account'))) {
                        ao.Cancelled_Cheque_SOA__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.IBAN_Letter_Bank_confirmation_letter__c && (docTypeLower.contains('iban') || docTypeLower.contains('bank letter'))) {
                        ao.IBAN_Letter_Bank_confirmation_letter__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.VAT_Certificate_TRN_Certificate__c && (docTypeLower.contains('vat') || docTypeLower.contains('trn'))) {
                        ao.VAT_Certificate_TRN_Certificate__c = true;
                        needsUpdate = true;
                    }

                    // Keep Stage 2 upload flags aligned for shared docs even when record is in Stage 1 states.
                    if (!ao.S2_IBAN_Uploaded__c && (docTypeLower.contains('iban') || docTypeLower.contains('bank confirmation') || docTypeLower.contains('bank letter'))) {
                        ao.S2_IBAN_Uploaded__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.S2_CancelledCheque_Uploaded__c && (docTypeLower.contains('cancelled cheque') || normalizedDocType.contains('cancelledcheque/soa'))) {
                        ao.S2_CancelledCheque_Uploaded__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.S2_SOA_Uploaded__c && (docTypeLower == 'soa' || docTypeLower.contains(' soa') || docTypeLower.contains('soa ') || docTypeLower.contains('/soa') || docTypeLower.contains('statement of account') || normalizedDocType.contains('cancelledcheque/soa'))) {
                        ao.S2_SOA_Uploaded__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.S2_MOA_POA_Uploaded__c && (docTypeLower.contains('moa') || docTypeLower.contains('poa'))) {
                        ao.S2_MOA_POA_Uploaded__c = true;
                        needsUpdate = true;
                    }
                    if (!ao.S2_VAT_TRN_Uploaded__c && (docTypeLower.contains('vat') || docTypeLower.contains('trn'))) {
                        ao.S2_VAT_TRN_Uploaded__c = true;
                        needsUpdate = true;
                    }
                }
            }

            // When a doc is re-uploaded after RFI, auto-reset status back to review queue
            if (needsUpdate && ao.Status__c == 'Send For RFI') {
                ao.Status__c = 'Under Approval \u2013 Stage 1 Documents';
            }
            if (needsUpdate && ao.Status__c == 'Stage 2 \u2013 Send For RFI') {
                ao.Status__c = 'Stage 2 \u2013 Pending Documents';
            }

            if (needsUpdate) {
                ao.Registration_Status__c = mapRegistrationStatus(ao.Status__c);
                agencyOnboardingsToUpdate.add(ao);
            }
        }

        if (!agencyOnboardingsToUpdate.isEmpty()) {
            try {
                update agencyOnboardingsToUpdate;
                AgencyOnboardingService.evaluateAndUpdateStage2Status(new Map<Id, Agency_Onboarding__c>(agencyOnboardingsToUpdate).keySet());
                System.debug('Updated Agency_Onboarding__c document flags: ' + agencyOnboardingsToUpdate);
            } catch (DMLException e) {
                System.debug('Error updating Agency_Onboarding__c document flags: ' + e.getMessage());
            }
        }
    }
    @testvisible
    private static String mapRegistrationStatus(String status) {
        if (status == 'Stage 2 \u2013 Pending Documents') {
            return 'Stage 2 Pending';
        }
        if (status == 'Stage 2 Under Review') {
            return 'Stage 2 Under Review';
        }
        if (status == 'Stage 2 \u2013 Send For RFI') {
            return 'Send For RFI';
        }
        return status;
    }

    public static void generateFutureInstallmentInvoices(Map<Id, Decimal> cuIdVsLeftAmountMap) {
        if(cuIdVsLeftAmountMap.isEmpty()) {
            return ;
        }
        List<String> paymentLineItemIds = new List<String>();

        for(Payment_Line_Item__c pli : [
            SELECT Id, Balance_to_Pay__c, Selected_Payment_Plan__r.Customer_Unit__c
            FROM Payment_Line_Item__c
            WHERE Selected_Payment_Plan__r.Customer_Unit__c IN :cuIdVsLeftAmountMap.keySet()
            AND Invoice_Generated__c = false
            AND Selected_Payment_Plan__r.FGR_Payment_Plan__c = false
            AND Selected_Payment_Plan__r.Is_Furniture_Package__c = false
            AND Selected_Payment_Plan__r.Payment_Plan__r.Name != 'DLD Payment Plan'
        ]) {
            Id cuId = pli.Selected_Payment_Plan__r.Customer_Unit__c;
            Decimal leftAmount = cuIdVsLeftAmountMap.get(cuId);

            if (leftAmount == null || leftAmount <= 0 || pli.Balance_to_Pay__c == null) {
                cuIdVsLeftAmountMap.remove(cuId);
                continue;
            }

            paymentLineItemIds.add(pli.Id);

            Decimal remainingAmount = leftAmount - pli.Balance_to_Pay__c;

            if (remainingAmount > 0) {
                cuIdVsLeftAmountMap.put(cuId, remainingAmount);
            } else {
                cuIdVsLeftAmountMap.remove(cuId);
            }
        }
    
        if(!paymentLineItemIds.isEmpty()) { 
            CreateInvoiceController.byPassQuery = true;
            CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(paymentLineItemIds, true);

        }
    }

    public static void createOtherChargesOnCustomerUnit(List<Case> insertedCases) {
        Set<Id> customerUnitIds = new Set<Id>();

        for (Case cs : insertedCases) {
            if (cs.Existing_Customer_Unit__c != null) {
                customerUnitIds.add(cs.Existing_Customer_Unit__c);
            }
        }

        if (customerUnitIds.isEmpty()) {
            return;
        }

        Map<Id, Customer_Unit__c> customerUnitMap = new Map<Id, Customer_Unit__c>([
            SELECT Id, Sales_Booking__c, Plot_Area_Sq_Ft__c,
                Project__c, Project__r.Handover_Charges__c, Project__r.Service_Cost_Per_Square_Ft__c
            FROM Customer_Unit__c
            WHERE Id IN :customerUnitIds
            AND Project__c != null
        ]);

        List<Customer_Unit_Other_Charges__c> otherChargeList = new List<Customer_Unit_Other_Charges__c>();

        for (Case cs : insertedCases) {
            Customer_Unit__c cu = customerUnitMap.get(cs.Existing_Customer_Unit__c);
            Decimal handOverCharges = cu.Project__r.Handover_Charges__c != null ? cu.Project__r.Handover_Charges__c : 0;
            Decimal serviceCostPerSqFt = cu.Project__r.Service_Cost_Per_Square_Ft__c != null ? cu.Project__r.Service_Cost_Per_Square_Ft__c : 0;
            Decimal plotSqFt = cu.Plot_Area_Sq_Ft__c != null ? cu.Plot_Area_Sq_Ft__c : 0;

            if (cu == null) {
                continue;
            }

            otherChargeList.add(new Customer_Unit_Other_Charges__c(
                Customer_Unit__c = cu.Id,
                Sales_Booking__c = cu.Sales_Booking__c,
                Type__c = 'Amount',
                VAT_Rate__c = 5,
                Charges_Name__c = 'Service Charges',
                Amount__c = (serviceCostPerSqFt * plotSqFt)/1.05
            ));

            otherChargeList.add(new Customer_Unit_Other_Charges__c(
                Customer_Unit__c = cu.Id,
                Sales_Booking__c = cu.Sales_Booking__c,
                Type__c = 'Amount',
                VAT_Rate__c = 5,
                Charges_Name__c = 'Hand Over Invoice',
                Amount__c = handOverCharges/1.05
            ));
        }

        if (!otherChargeList.isEmpty()) {
            insert otherChargeList;
        }

        List<CreateInvoiceController.OtherChargeWrapper> owList = new List<CreateInvoiceController.OtherChargeWrapper>();
        for(Customer_Unit_Other_Charges__c cu: otherChargeList) {
            CreateInvoiceController.OtherChargeWrapper ow = new CreateInvoiceController.OtherChargeWrapper();
            ow.customerUnitId = cu.Customer_Unit__c;
            ow.chargeType = cu.Charges_Name__c;
            ow.category = 'Actual';
            ow.description = '';
            owList.add(ow);
        }

        CreateInvoiceController.invoiceCreationForOtherCharges(owList);
    }
}