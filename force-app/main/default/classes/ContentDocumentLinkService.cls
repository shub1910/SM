/***************************************************************************************************************************************************
 * Author               : Koteswar Rao
 * Test Classes         : 
 * Created Date         : 25th OCT 2024
 *************************************************************************************************************************************************
 * Ver      Date            Author                          Description 
 * ===========================================================================================================================================
 * 1.0      25-Oct-24      Koteswar Rao                    Class Creation
 * 
 ****************************************************************************************************************************************************/
public with sharing class ContentDocumentLinkService {
    @InvocableMethod(label='Clone ContentDocumentLinks' description='Clones ContentDocumentLinks to new LinkedEntityIds')
    public static void cloneDocumentLinks(List<CloneContentDocumentLinkRequest> requests) {
        List<ContentDocumentLink> newLinks = new List<ContentDocumentLink>();
        Set<Id> agencyOnboardingIds = new Set<Id>();
        Map<Id, CloneContentDocumentLinkRequest> requestMap = new Map<Id, CloneContentDocumentLinkRequest>();

        // Collect all agencyOnboardingIds and map requests
        for (CloneContentDocumentLinkRequest request : requests) {
            if (request.agencyOnboardingId != null) {
                agencyOnboardingIds.add(request.agencyOnboardingId);
                requestMap.put(request.agencyOnboardingId, request);
            }
        }

        // Query ContentDocumentLinks outside of the loop
        List<ContentDocumentLink> documentLinks = new List<ContentDocumentLink>();
        if (!agencyOnboardingIds.isEmpty()) {
            documentLinks = [
                SELECT Id, ContentDocumentId, LinkedEntityId 
                FROM ContentDocumentLink 
                WHERE LinkedEntityId IN :agencyOnboardingIds
            ];
        }

        // Process document links
        for (ContentDocumentLink dcLink : documentLinks) {
            CloneContentDocumentLinkRequest request = requestMap.get(dcLink.LinkedEntityId);
            if (request != null) {
                if (request.agencyId != null) {
                    newLinks.add(new ContentDocumentLink(
                        ContentDocumentId = dcLink.ContentDocumentId,
                        LinkedEntityId = request.agencyId,
                        ShareType = 'V',
                        Visibility = 'AllUsers'
                    ));
                }
                if (request.agencyEmployeeId != null) {
                    newLinks.add(new ContentDocumentLink(
                        ContentDocumentId = dcLink.ContentDocumentId,
                        LinkedEntityId = request.agencyEmployeeId,
                        ShareType = 'V',
                        Visibility = 'AllUsers'
                    ));
                }
            }
        }

        // Insert all new links if there are any
        if (!newLinks.isEmpty()) {
            insert newLinks;
        }
    }

    public class CloneContentDocumentLinkRequest {
        @InvocableVariable(required=true label='Agency Onboarding Id')
        public Id agencyOnboardingId;
        
        @InvocableVariable(required=true label='Agency Id')
        public Id agencyId;
        
        @InvocableVariable(label='Agency Employee Id')
        public Id agencyEmployeeId;
    }
}