public with sharing class AgencyOnboardingService {
    
    private static final String STATUS_STAGE1_APPROVED = 'Approved – Stage 1 Completed';
    private static final String STATUS_STAGE2_PENDING = 'Stage 2 – Pending Documents';
    private static final String STATUS_STAGE2_UNDER_REVIEW = 'Stage 2 Under Review';
    private static final String STATUS_STAGE2_RFI = 'Stage 2 – Send For RFI';
    private static final String STATUS_FULLY_APPROVED = 'Fully Approved';
    
    private static final Map<String, Set<String>> REQUIRED_S2_DOCS_BY_TYPE_SUBTYPE =
        new Map<String, Set<String>>{
            'Corporate|Real Estate Company - Dubai - (RERA Registered)' => new Set<String>{'IBAN', 'CHEQUE', 'MOA', 'VAT'},
                'Corporate|Real Estate Company - Other Emirate' => new Set<String>{'IBAN', 'CHEQUE', 'MOA', 'VAT'},
                    'Corporate|Non Real Estate Company UAE' => new Set<String>{'IBAN', 'CHEQUE', 'MOA', 'VAT'},
                        'Corporate|International Company' => new Set<String>{'IBAN', 'CHEQUE', 'MOA'},
                            'Individual|INDIVIDUAL UAE (NATIONAL OR RESIDENT)' => new Set<String>{'IBAN', 'CHEQUE'},
                                'Individual|INDIVIDUAL INTERNATIONAL' => new Set<String>{'IBAN', 'CHEQUE'},
                                    // Backward-compatible aliases
                                    'Individual agents|INDIVIDUAL UAE (NATIONAL OR RESIDENT)' => new Set<String>{'IBAN', 'CHEQUE'},
                                        'Individual agents|INDIVIDUAL INTERNATIONAL' => new Set<String>{'IBAN', 'CHEQUE'}
        };
            
            public class MissingDocsResponse {
                @AuraEnabled public Id recordId;
                @AuraEnabled public List<String> missingDocs = new List<String>();
                @AuraEnabled public String agencyType;
                @AuraEnabled public String agencySubType;
                @AuraEnabled public String TRN;
                @AuraEnabled public String OnboardingStatus;
                @AuraEnabled public String RFIComments;
            }
    
    @AuraEnabled(cacheable=true)
    public static List<MissingDocsResponse> getMissingStage2Docs(List<Id> recordIds) {
        if (recordIds == null || recordIds.isEmpty()) {
            return new List<MissingDocsResponse>();
        }
        
        List<Agency_Onboarding__c> records = [
            SELECT Id, Agency_Type__c, Agency_Sub_Type__c,Status__c,RFI_Comments__c,
            S2_IBAN_Uploaded__c, S2_IBAN_Verified__c,
            S2_CancelledCheque_Uploaded__c, S2_CancelledCheque_Verified__c,
            S2_MOA_POA_Uploaded__c, S2_MOA_POA_Verified__c,
            S2_SOA_Uploaded__c, S2_SOA_Verified__c,
            S2_VAT_TRN_Uploaded__c, S2_VAT_TRN_Verified__c,TRN__c
            FROM Agency_Onboarding__c
            WHERE Id IN :recordIds
        ];
        
        List<MissingDocsResponse> responseList = new List<MissingDocsResponse>();
        
        for (Agency_Onboarding__c rec : records) {
            MissingDocsResponse res = new MissingDocsResponse();
            res.recordId = rec.Id;
            res.agencyType = rec.Agency_Type__c;
            res.agencySubType = rec.Agency_Sub_Type__c;
            res.TRN = rec.TRN__c;
            res.OnboardingStatus = rec.Status__c;
            res.RFIComments = rec.RFI_Comments__c;
            res.missingDocs.addAll(getMissingDocsForRecord(rec));
            responseList.add(res);
        }
        
        return responseList;
    }
    
    public static void evaluateAndUpdateStage2Status(List<Id> recordIds) {
        if (recordIds == null || recordIds.isEmpty()) {
            return;
        }
        
        List<Agency_Onboarding__c> records = [
            SELECT Id, Status__c, Agency_Type__c, Agency_Sub_Type__c,
            S2_IBAN_Uploaded__c, S2_IBAN_Verified__c,
            S2_CancelledCheque_Uploaded__c, S2_CancelledCheque_Verified__c,
            S2_MOA_POA_Uploaded__c, S2_MOA_POA_Verified__c,
            S2_SOA_Uploaded__c, S2_SOA_Verified__c,
            S2_VAT_TRN_Uploaded__c, S2_VAT_TRN_Verified__c
            FROM Agency_Onboarding__c
            WHERE Id IN :recordIds
        ];
        
        List<Agency_Onboarding__c> toUpdate = new List<Agency_Onboarding__c>();
        for (Agency_Onboarding__c rec : records) {
            String newStatus = rec.Status__c;
            Boolean allRequiredUploaded = hasAllRequiredDocsUploaded(rec);
            Boolean allRequiredUploadedAndVerified = hasAllRequiredDocsUploadedAndVerified(rec);
            
            if (allRequiredUploadedAndVerified) {

    if (rec.Status__c == STATUS_STAGE1_APPROVED
        || rec.Status__c == STATUS_STAGE2_PENDING) {

        newStatus = STATUS_STAGE2_UNDER_REVIEW;
    }
} else if (allRequiredUploaded) {
                if (rec.Status__c == STATUS_STAGE1_APPROVED
                    || rec.Status__c == STATUS_STAGE2_PENDING
                    || rec.Status__c == STATUS_STAGE2_UNDER_REVIEW) {
                        newStatus = STATUS_STAGE2_UNDER_REVIEW;
                    }
            } else {
                if (rec.Status__c == STATUS_STAGE1_APPROVED
                    || rec.Status__c == STATUS_STAGE2_PENDING
                    || rec.Status__c == STATUS_STAGE2_UNDER_REVIEW) {
                        newStatus = STATUS_STAGE2_PENDING;
                    }
                // If current status is Stage 2 RFI, preserve it until re-upload flow resets it.
            }
            
            if (newStatus != rec.Status__c) {
                rec.Status__c = newStatus;
                rec.Registration_Status__c = mapRegistrationStatus(newStatus);
                toUpdate.add(rec);
            }
        }
        
        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }
    
    public static void evaluateAndUpdateStage2Status(Set<Id> recordIds) {
        if (recordIds == null || recordIds.isEmpty()) {
            return;
        }
        evaluateAndUpdateStage2Status(new List<Id>(recordIds));
    }
    
    public static void evaluateAndUpdateStage2Status(Id recordId) {
        if (recordId == null) {
            return;
        }
        evaluateAndUpdateStage2Status(new List<Id>{recordId});
    }
    
    
    private static Boolean isComplete(Boolean uploaded, Boolean verified) {
        return uploaded == true && verified == true;
    }
    
    private static Boolean isUploaded(Boolean uploaded) {
        return uploaded == true;
    }
    
    
    private static Set<String> getRequiredDocs(Agency_Onboarding__c rec) {
        String normalizedType = normalizeAgencyType(rec.Agency_Type__c);
        String key = normalizedType + '|' + rec.Agency_Sub_Type__c;
        
        if (REQUIRED_S2_DOCS_BY_TYPE_SUBTYPE.containsKey(key)) {
            return new Set<String>(REQUIRED_S2_DOCS_BY_TYPE_SUBTYPE.get(key));
        }
        
        // Fallback to raw type key for backward compatibility if data has not been normalized.
        String rawKey = rec.Agency_Type__c + '|' + rec.Agency_Sub_Type__c;
        if (REQUIRED_S2_DOCS_BY_TYPE_SUBTYPE.containsKey(rawKey)) {
            return new Set<String>(REQUIRED_S2_DOCS_BY_TYPE_SUBTYPE.get(rawKey));
        }
        
        return new Set<String>();
    }
    
    private static String normalizeAgencyType(String agencyType) {
        if (agencyType == 'Individual agents' || agencyType == 'Individual Agent') {
            return 'Individual';
        }
        return agencyType;
    }
    
private static List<String> getMissingDocsForRecord(Agency_Onboarding__c rec) {
List<String> missing = new List<String>();
Set<String> requiredDocs = getRequiredDocs(rec);

// IBAN
if (requiredDocs.contains('IBAN')
    && !isUploaded(rec.S2_IBAN_Uploaded__c)) {

    missing.add('IBAN Letter / Bank Confirmation Letter / Bank Letter');
}

// CHEQUE / SOA
if ((requiredDocs.contains('CHEQUE')
        || requiredDocs.contains('SOA'))
        && !isUploaded(rec.S2_CancelledCheque_Uploaded__c)
        && !isUploaded(rec.S2_SOA_Uploaded__c)) {

        missing.add('Cancelled Cheque / SOA');
}

// MOA / POA
if (requiredDocs.contains('MOA')
    && !isUploaded(rec.S2_MOA_POA_Uploaded__c)) {

    missing.add('MOA / POA');
}

// VAT / TRN
if (requiredDocs.contains('VAT')
    && !isUploaded(rec.S2_VAT_TRN_Uploaded__c)) {

    missing.add('VAT Certificate / TRN Certificate');
}

return missing;

}

       private static Boolean hasAllRequiredDocsUploaded(Agency_Onboarding__c rec) {
        Set<String> requiredDocs = getRequiredDocs(rec);
        
        if (requiredDocs.contains('IBAN') && !isUploaded(rec.S2_IBAN_Uploaded__c)) {
            return false;
        }
        
        if (requiredDocs.contains('CHEQUE')
                && !isUploaded(rec.S2_CancelledCheque_Uploaded__c)
                && !isUploaded(rec.S2_SOA_Uploaded__c)) {
            return false;
        }
        
       if (requiredDocs.contains('SOA')
&& !isUploaded(rec.S2_SOA_Uploaded__c)
&& !isUploaded(rec.S2_CancelledCheque_Uploaded__c)) {


return false;

}

        
        if (requiredDocs.contains('MOA') && !isUploaded(rec.S2_MOA_POA_Uploaded__c)) {
            return false;
        }
        
        if (requiredDocs.contains('VAT') && !isUploaded(rec.S2_VAT_TRN_Uploaded__c)) {
            return false;
        }
        
        return !requiredDocs.isEmpty();
    }

    private static Boolean hasAllRequiredDocsUploadedAndVerified(Agency_Onboarding__c rec) {
        Set<String> requiredDocs = getRequiredDocs(rec);
        if (requiredDocs.isEmpty()) {
            return false;
        }
        if (requiredDocs.contains('IBAN') && !isComplete(rec.S2_IBAN_Uploaded__c, rec.S2_IBAN_Verified__c)) {
            return false;
        }
        if (requiredDocs.contains('CHEQUE')) {
            Boolean chequeOk = isComplete(rec.S2_CancelledCheque_Uploaded__c, rec.S2_CancelledCheque_Verified__c)
                            || isComplete(rec.S2_SOA_Uploaded__c, rec.S2_SOA_Verified__c);
            if (!chequeOk) {
                return false;
            }
        }
        if (requiredDocs.contains('SOA') && !isComplete(rec.S2_SOA_Uploaded__c, rec.S2_SOA_Verified__c)) {
            return false;
        }
        if (requiredDocs.contains('MOA') && !isComplete(rec.S2_MOA_POA_Uploaded__c, rec.S2_MOA_POA_Verified__c)) {
            return false;
        }
        if (requiredDocs.contains('VAT') && !isComplete(rec.S2_VAT_TRN_Uploaded__c, rec.S2_VAT_TRN_Verified__c)) {
            return false;
        }
        return true;
    }

    @TestVisible
    private static String mapRegistrationStatus(String status) {
        if (status == STATUS_STAGE2_PENDING) {
            return 'Stage 2 Pending';
        }
        if (status == STATUS_STAGE2_UNDER_REVIEW) {
            return 'Stage 2 Under Review';
        }
        if (status == STATUS_STAGE2_RFI) {
            return 'Send For RFI';
        }
        return status;
    }
}