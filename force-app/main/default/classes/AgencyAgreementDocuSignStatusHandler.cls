public class AgencyAgreementDocuSignStatusHandler {

    public static void handleRecipientStatus(List<dfsle__RecipientStatus__c> recipients) {
        Set<Id> envelopeIds = new Set<Id>();
        for (dfsle__RecipientStatus__c rs : recipients) {
            if (rs.dfsle__EnvelopeStatus__c != null) {
                envelopeIds.add(rs.dfsle__EnvelopeStatus__c);
            }
        }
        if (envelopeIds.isEmpty()) return;
        Map<Id, dfsle__EnvelopeStatus__c> envelopeMap =
            new Map<Id, dfsle__EnvelopeStatus__c>([
                SELECT Id, Agency__c, dfsle__DocuSignId__c
                FROM dfsle__EnvelopeStatus__c
                WHERE Id IN :envelopeIds
                AND Agency__c != null
            ]);
        if (envelopeMap.isEmpty()) return;
        Set<String> docuSignIds = new Set<String>();
        for (dfsle__EnvelopeStatus__c env : envelopeMap.values()) {
            if (env.dfsle__DocuSignId__c != null) {
                docuSignIds.add(env.dfsle__DocuSignId__c);
            }
        }
        if (docuSignIds.isEmpty()) return;
        Map<String, Map<String, String>> envelopeRolesMap =
            new Map<String, Map<String, String>>();
        for (dfsle__Recipient__c r : [
            SELECT dfsle__Role__c,
                   dfsle__Email__c,
                   dfsle__Envelope__r.dfsle__DocuSignId__c
            FROM dfsle__Recipient__c
            WHERE dfsle__Envelope__r.dfsle__DocuSignId__c IN :docuSignIds
        ]) {
            if (r.dfsle__Email__c == null) continue;
            String dsId = r.dfsle__Envelope__r.dfsle__DocuSignId__c;
            if (!envelopeRolesMap.containsKey(dsId)) {
                envelopeRolesMap.put(dsId, new Map<String, String>());
            }
            envelopeRolesMap.get(dsId).put(r.dfsle__Email__c, r.dfsle__Role__c);
        }
        List<dfsle__RecipientStatus__c> allStatuses = [
            SELECT dfsle__Status__c,
                   dfsle__Email__c,
                   dfsle__EnvelopeStatus__c
            FROM dfsle__RecipientStatus__c
            WHERE dfsle__EnvelopeStatus__c IN :envelopeMap.keySet()
        ];
        Map<Id, List<dfsle__RecipientStatus__c>> envToStatuses =
            new Map<Id, List<dfsle__RecipientStatus__c>>();

        for (dfsle__RecipientStatus__c rs : allStatuses) {
            if (!envToStatuses.containsKey(rs.dfsle__EnvelopeStatus__c)) {
                envToStatuses.put(rs.dfsle__EnvelopeStatus__c, new List<dfsle__RecipientStatus__c>());
            }
            envToStatuses.get(rs.dfsle__EnvelopeStatus__c).add(rs);
        }
        Map<Id, Agency__c> agenciesToUpdate = new Map<Id, Agency__c>();

        for (Id envId : envelopeMap.keySet()) {
            dfsle__EnvelopeStatus__c env = envelopeMap.get(envId);
            Map<String, String> roleMap = envelopeRolesMap.get(env.dfsle__DocuSignId__c);
            List<dfsle__RecipientStatus__c> statusList = envToStatuses.get(envId);

            if (roleMap == null || statusList == null) continue;
            Boolean signer1Completed = false;
            Boolean signer2Completed = false;
            Boolean stamperCompleted = false;

            for (dfsle__RecipientStatus__c rs : statusList) {
                if (rs.dfsle__Status__c == 'Completed' && rs.dfsle__Email__c != null) {
                    String role = roleMap.get(rs.dfsle__Email__c);

                    if (role == 'Agency Signer 1') {
                        signer1Completed = true;
                    }
                    else if (role == 'Agency Signer 2') {
                        signer2Completed = true;
                    }
                    else if (role == 'Agency Stamper 3') {
                        stamperCompleted = true;
                    }
                }
            }
            Agency__c agency = new Agency__c(Id = env.Agency__c);

            if (signer1Completed && !signer2Completed) {
                agency.Agreement_Status__c = 'PENDING FOR MANAGEMENT SIGNATURE';
            }
            else if (signer2Completed && !stamperCompleted) {
                agency.Agreement_Status__c = 'PENDING FOR STAMP';
            }
            else {
                continue; 
            }
            agenciesToUpdate.put(agency.Id, agency);
        }
        if (!agenciesToUpdate.isEmpty()) {
            update agenciesToUpdate.values();
        }
    }
}