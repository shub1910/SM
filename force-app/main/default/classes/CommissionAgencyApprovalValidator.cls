/**
 * InvocableMethod called from Commission_Detail_Task_Generation flow.
 * Validates that the agency linked to a commission has a "Fully Approved"
 * Agency_Onboarding__c record before the "Agency Admin - Decision" task
 * can be closed as Completed.
 *
 * Returns a detailed message listing every Stage 2 required document that
 * is still missing or unverified for the agency's type and sub-type.
 */
@SuppressWarnings('PMD.ApexCRUDViolation,PMD.CognitiveComplexity')
public with sharing class CommissionAgencyApprovalValidator {

    // ─── Input / Output wrappers ─────────────────────────────────────────────

    public class InputWrapper {
        @InvocableVariable(required=true label='Agency ID')
        public String agencyId;

        @InvocableVariable(label='Task Subject')
        public String taskSubject;

        @InvocableVariable(label='Task Status')
        public String taskStatus;
    }

    public class OutputWrapper {
        @InvocableVariable(label='Is Agency Fully Approved')
        public Boolean isApproved;

        @InvocableVariable(label='Validation Message')
        public String validationMessage;
    }

    // ─── Entry point ─────────────────────────────────────────────────────────

    @InvocableMethod(
        label='Validate Agency Onboarding Approval'
        description='Checks that the agency linked to a commission is Fully Approved before the Agency Admin - Decision task can be closed'
    )
    public static List<OutputWrapper> validate(List<InputWrapper> inputs) {
        // ── 1. Identify inputs that require the full check ─────────────────
        // Only "Agency Admin - Decision" completions are validated.
        // Rejection paths (e.g. Accounts Team Rejected routing back) are skipped.
        Set<String> agencyIdsToCheck = new Set<String>();
        for (InputWrapper req : inputs) {
            if (req.taskSubject == 'Agency Admin - Decision'
                    && req.taskStatus == 'Completed'
                    && !String.isBlank(req.agencyId)) {
                agencyIdsToCheck.add(req.agencyId);
            }
        }

        // ── 2. Bulk-query onboarding records (single SOQL, outside all loops) ──
        // Include Agency__c in SELECT so we can key the map by agency ID.
        // ORDER BY LastModifiedDate DESC ensures that for each agency the first
        // record we encounter is the most recently modified one.
        Map<String, Agency_Onboarding__c> onboardingByAgency = new Map<String, Agency_Onboarding__c>();
        if (!agencyIdsToCheck.isEmpty()) {
            for (Agency_Onboarding__c rec : [
                SELECT Id, Status__c, Agency_Type__c, Agency_Sub_Type__c,
                       Agency__c,
                       S2_IBAN_Uploaded__c,            S2_IBAN_Verified__c,
                       S2_CancelledCheque_Uploaded__c,  S2_CancelledCheque_Verified__c,
                       S2_MOA_POA_Uploaded__c,          S2_MOA_POA_Verified__c,
                       S2_SOA_Uploaded__c,              S2_SOA_Verified__c,
                       S2_VAT_TRN_Uploaded__c,          S2_VAT_TRN_Verified__c
                FROM   Agency_Onboarding__c
                WHERE  Agency__c IN :agencyIdsToCheck
                ORDER  BY LastModifiedDate DESC
            ]) {
                String key = String.valueOf(rec.Agency__c);
                if (!onboardingByAgency.containsKey(key)) {
                    onboardingByAgency.put(key, rec); // first encountered = most recent
                }
            }
        }

        // ── 3. Build results ───────────────────────────────────────────────
        List<OutputWrapper> results = new List<OutputWrapper>();
        for (InputWrapper req : inputs) {
            results.add(buildResult(req, onboardingByAgency));
        }
        return results;
    }

    private static OutputWrapper buildResult(
        InputWrapper req,
        Map<String, Agency_Onboarding__c> onboardingByAgency
    ) {
        OutputWrapper res = new OutputWrapper();

        // Skip check for non-Agency-Admin-Decision completions
        if (req.taskSubject != 'Agency Admin - Decision' || req.taskStatus != 'Completed') {
            res.isApproved        = true;
            res.validationMessage = '';
            return res;
        }

        // No linked agency → skip (unregistered broker, etc.)
        if (String.isBlank(req.agencyId)) {
            res.isApproved        = true;
            res.validationMessage = '';
            return res;
        }

        Agency_Onboarding__c onboarding = onboardingByAgency.get(req.agencyId);

        if (onboarding == null) {
            res.isApproved = false;
            res.validationMessage =
                'Cannot close this task: No Agency Onboarding record found for this agency. ' +
                'The agency must have a Fully Approved onboarding record before this task can be completed.';
            return res;
        }

        if ('Fully Approved'.equals(onboarding.Status__c)) {
            res.isApproved        = true;
            res.validationMessage = '';
            return res;
        }

        res.isApproved        = false;
        res.validationMessage = buildErrorMessage(onboarding);
        return res;
    }

    private static String buildErrorMessage(Agency_Onboarding__c onboarding) {
        String agencyType    = onboarding.Agency_Type__c    != null ? onboarding.Agency_Type__c    : 'Unknown';
        String agencySubType = onboarding.Agency_Sub_Type__c != null ? onboarding.Agency_Sub_Type__c : 'Unknown';
        String currentStatus = onboarding.Status__c          != null ? onboarding.Status__c          : 'Not Started';

        List<String> missingItems = getMissingItems(onboarding);

        String message =
            'Cannot close this task. The agency onboarding record is not Fully Approved.\n\n' +
            'Agency Type: '               + agencyType    + '\n' +
            'Agency Sub-Type: '           + agencySubType + '\n' +
            'Current Onboarding Status: ' + currentStatus + '\n\n';

        if (!missingItems.isEmpty()) {
            message +=
                'The following Stage 2 required documents must be uploaded and verified ' +
                'in the Agency Onboarding record:\n';
            for (String item : missingItems) {
                message += '\u2022 ' + item + '\n';
            }
            message +=
                '\nPlease ensure all Stage 2 documents are uploaded and verified through ' +
                'the Agency Onboarding review screen to reach Fully Approved status.';
        } else {
            message +=
                'All required documents appear to be uploaded. Please ensure all documents ' +
                'are verified by the Agency Operations Team in the Stage 2 review screen so ' +
                'the Agency Onboarding record reaches Fully Approved status.';
        }

        return message;
    }

    // ─── Stage 2 required-docs matrix (mirrors AgencyOnboardingService) ─────

    private static final Map<String, Set<String>> REQUIRED_S2_DOCS_BY_TYPE_SUBTYPE =
        new Map<String, Set<String>>{
            'Corporate|Real Estate Company - Dubai - (RERA Registered)' => new Set<String>{'IBAN','CHEQUE','MOA','VAT'},
            'Corporate|Real Estate Company - Other Emirate'             => new Set<String>{'IBAN','CHEQUE','MOA','VAT'},
            'Corporate|Non Real Estate Company UAE'                     => new Set<String>{'IBAN','CHEQUE','MOA','VAT'},
            'Corporate|International Company'                           => new Set<String>{'IBAN','SOA','MOA'},
            'Individual|INDIVIDUAL UAE (NATIONAL OR RESIDENT)'          => new Set<String>{'IBAN','CHEQUE'},
            'Individual|INDIVIDUAL INTERNATIONAL'                       => new Set<String>{'IBAN','CHEQUE'},
            'Individual agents|INDIVIDUAL UAE (NATIONAL OR RESIDENT)'   => new Set<String>{'IBAN','CHEQUE'},
            'Individual agents|INDIVIDUAL INTERNATIONAL'                => new Set<String>{'IBAN','CHEQUE'}
        };

    private static Set<String> getRequiredDocs(Agency_Onboarding__c rec) {
        String normalizedType = normalizeAgencyType(rec.Agency_Type__c);
        String key = normalizedType + '|' + rec.Agency_Sub_Type__c;
        if (REQUIRED_S2_DOCS_BY_TYPE_SUBTYPE.containsKey(key)) {
            return new Set<String>(REQUIRED_S2_DOCS_BY_TYPE_SUBTYPE.get(key));
        }
        if (rec.Agency_Type__c != null) {
            String rawKey = rec.Agency_Type__c + '|' + rec.Agency_Sub_Type__c;
            if (REQUIRED_S2_DOCS_BY_TYPE_SUBTYPE.containsKey(rawKey)) {
                return new Set<String>(REQUIRED_S2_DOCS_BY_TYPE_SUBTYPE.get(rawKey));
            }
        }
        return new Set<String>();
    }

    private static String normalizeAgencyType(String agencyType) {
        if (agencyType == 'Individual agents' || agencyType == 'Individual Agent') {
            return 'Individual';
        }
        return agencyType;
    }

    private static List<String> getMissingItems(Agency_Onboarding__c rec) {
        List<String> missing = new List<String>();
        Set<String> req = getRequiredDocs(rec);

        if (req.contains('IBAN') && !isUploadedAndVerified(rec.S2_IBAN_Uploaded__c, rec.S2_IBAN_Verified__c)) {
            missing.add('IBAN Letter / Bank Confirmation Letter / Bank Letter'
                + docStatus(rec.S2_IBAN_Uploaded__c, rec.S2_IBAN_Verified__c));
        }

        if (req.contains('CHEQUE')) {
            Boolean chequeOk = isUploadedAndVerified(rec.S2_CancelledCheque_Uploaded__c, rec.S2_CancelledCheque_Verified__c)
                            || isUploadedAndVerified(rec.S2_SOA_Uploaded__c, rec.S2_SOA_Verified__c);
            if (!chequeOk) {
                missing.add('Cancelled Cheque / SOA'
                    + docStatus(rec.S2_CancelledCheque_Uploaded__c, rec.S2_CancelledCheque_Verified__c));
            }
        }

        if (req.contains('SOA') && !isUploadedAndVerified(rec.S2_SOA_Uploaded__c, rec.S2_SOA_Verified__c)) {
            missing.add('SOA' + docStatus(rec.S2_SOA_Uploaded__c, rec.S2_SOA_Verified__c));
        }

        if (req.contains('MOA') && !isUploadedAndVerified(rec.S2_MOA_POA_Uploaded__c, rec.S2_MOA_POA_Verified__c)) {
            missing.add('MOA / POA' + docStatus(rec.S2_MOA_POA_Uploaded__c, rec.S2_MOA_POA_Verified__c));
        }

        if (req.contains('VAT') && !isUploadedAndVerified(rec.S2_VAT_TRN_Uploaded__c, rec.S2_VAT_TRN_Verified__c)) {
            missing.add('VAT Certificate / TRN Certificate'
                + docStatus(rec.S2_VAT_TRN_Uploaded__c, rec.S2_VAT_TRN_Verified__c));
        }

        return missing;
    }

    private static Boolean isUploadedAndVerified(Boolean uploaded, Boolean verified) {
        return uploaded == true && verified == true;
    }

    private static String docStatus(Boolean uploaded, Boolean verified) {
        if (uploaded != true) { return ' (Not Uploaded)'; }
        if (verified != true) { return ' (Uploaded, Not Verified)'; }
        return '';
    }
}