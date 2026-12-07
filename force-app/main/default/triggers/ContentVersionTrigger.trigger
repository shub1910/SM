trigger ContentVersionTrigger on ContentVersion (before insert, after update, after insert) {
   
    if (Trigger.isInsert && Trigger.isBefore) {
        System.debug('inside Before Insert ContentVersion Trigger');
        ContentVersionTriggerHandler.updateContentVersionDocumentType(trigger.new);
        ContentVersionTriggerHandler.preventVersionUpload(trigger.new);
        
    } 

    if(Trigger.isInsert && Trigger.isAfter) {
        System.debug('inside AFTER Insert ContentVersion Trigger');
        Set<String> contentDocIdsSet = new Set<String> ();
        List<ContentVersion> nocDocsList = new List<ContentVersion>();
        for(Contentversion cv: Trigger.new) {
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
            ContentVersionTriggerHandler.updateFileNameFromGeneratedDocs(contentDocIdsSet);
        }
        if(!nocDocsList.isEmpty()) {
            ContentVersionTriggerHandler.updateSignedNOC(nocDocsList);
        }
    }
    
    if (Trigger.isUpdate && Trigger.isAfter) {
        System.debug('INSIDE AFTER UPDATE');
        ContentVersionTriggerHandler.processContentVersions(trigger.new);
        
        List<ContentVersion> nocDocsList = new List<ContentVersion>();
        for(Contentversion cv: Trigger.new) {
            if(cv.Document_Type__c == 'Signed NOC') {
                nocDocsList.add(cv);
            }
        }
        if(!nocDocsList.isEmpty()) {
            ContentVersionTriggerHandler.updateSignedNOC(nocDocsList);
        }
    }
}