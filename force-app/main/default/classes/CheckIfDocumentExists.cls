public class CheckIfDocumentExists {
    /**
     * Invocable method to check if a document of a specified type exists for a single record.
     * 
     * @param requests List of Request objects containing Object ID and Document Type.
     * @return List of Response objects indicating if a matching document exists.
     */
    @InvocableMethod(label='Check If Document Exists' description='Checks if a document of a specific type exists for a given record.')
    public static List<Response> doesDocumentExist(List<Request> requests) {
        List<Response> responses = new List<Response>();

        // Validate input
        if (requests == null || requests.isEmpty()) {
            return responses;
        }

        // Process each request
        for (Request req : requests) {
            Boolean documentExists = false;

            if (req.objectId != null && !String.isEmpty(req.documentType)) {
                // Step 1: Get ContentDocumentIds for the record
                List<ContentDocumentLink> documentLinks = [
                    SELECT ContentDocumentId
                    FROM ContentDocumentLink
                    WHERE LinkedEntityId = :req.objectId
                ];

                if (!documentLinks.isEmpty()) {
                    // Step 2: Get ContentVersions for the ContentDocumentIds
                    Set<Id> contentDocumentIds = new Set<Id>();
                    for (ContentDocumentLink link : documentLinks) {
                        contentDocumentIds.add(link.ContentDocumentId);
                    }

                    List<ContentVersion> contentVersions = [
                        SELECT Document_Type__c
                        FROM ContentVersion
                        WHERE ContentDocumentId IN :contentDocumentIds
                    ];

                    // Step 3: Check if any ContentVersion matches the provided document type
                    for (ContentVersion version : contentVersions) {
                        if (version.Document_Type__c == req.documentType) {
                            documentExists = true;
                            break;
                        }
                    }
                }
            }

            // Add response for this request
            responses.add(new Response(req.objectId, documentExists));
        }

        return responses;
    }

    /**
     * Input class for the invocable method.
     */
    public class Request {
        @InvocableVariable(label='Object Id' description='Id of the record to check.' required=true)
        public Id objectId;

        @InvocableVariable(label='Document Type' description='Type of the document to check for.' required=true)
        public String documentType;
    }

    /**
     * Output class for the invocable method.
     */
    public class Response {
        @InvocableVariable(label='Object Id' description='Id of the record that was checked.')
        public Id objectId;

        @InvocableVariable(label='Document Exists' description='True if a document of the specified type exists, otherwise false.')
        public Boolean documentExists;

        public Response(Id objectId, Boolean documentExists) {
            this.objectId = objectId;
            this.documentExists = documentExists;
        }
    }
}