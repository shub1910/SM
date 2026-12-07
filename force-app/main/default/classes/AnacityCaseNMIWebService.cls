@RestResource(urlMapping='/samanaSFDC/caseresponse')
global with sharing class AnacityCaseNMIWebService {

    @HttpPost
    global static ApiResponse handleCustomerResponse() {

        ApiResponse response = new ApiResponse();

        try {
            CaseResponseRequest req =
                (CaseResponseRequest) JSON.deserialize(
                    RestContext.request.requestBody.toString(),
                    CaseResponseRequest.class
                );

            if (String.isBlank(req.customerId) ||
                String.isBlank(req.caseNumber)) {

                return buildError(
                    response, 400,
                    'INVALID_REQUEST',
                    'customerId and caseNumber are required'
                );
            }
            
            Account acc = [
                SELECT Id, PersonEmail 
                FROM Account 
                WHERE (PersonEmail  = :req.email  OR Email_Address__c  = :req.email)
                AND Id IN (
                    SELECT Account__c 
                    FROM Customer_Unit__c 
                    WHERE Id = :req.customerId
                )
                LIMIT 1
            ];

            Id popRTId = Schema.SObjectType.Case
                .getRecordTypeInfosByName()
                .get('POP')
                .getRecordTypeId();

            Case c = [
                SELECT Id, Status, Remarks__c
                FROM Case
                WHERE CaseNumber = :req.caseNumber
                  AND AccountId = :acc.Id
                  AND RecordTypeId = :popRTId
                  AND Source__c = 'Anacity'
                LIMIT 1
            ];

            if (c.Status != 'Need More Information') {
                return buildError(
                    response, 409,
                    'INVALID_STATUS',
                    'Case is not in Need More Information status'
                );
            }

          //  c.Status = 'Pending for Finance Approval';

            String timestamp =
                Datetime.now().format('dd-MM-yyyy HH:mm');

            String newRemark =
                '[' + timestamp + '] ' + req.remarks;

            if (String.isBlank(c.Remarks__c)) {
                c.Remarks__c = newRemark;
            } else {
                c.Remarks__c = newRemark + '\r,\n' + c.Remarks__c;
            }

            update c;
// Complete related Tasks with Status = 'Need More Information'
List<Task> tasksToUpdate = [
    SELECT Id, Status
    FROM Task
    WHERE WhatId = :c.Id
      AND Status = 'Open'
];

for (Task t : tasksToUpdate) {
    t.Status = 'Completed';
}

if (!tasksToUpdate.isEmpty()) {
    update tasksToUpdate;
}

            if (req.documents != null && !req.documents.isEmpty()) {

                List<ContentVersion> versions = new List<ContentVersion>();

                for (DocumentWrapper doc : req.documents) {
                    ContentVersion cv = new ContentVersion();
                    cv.Title = doc.fileName;
                    cv.Document_Type__c = 'Customer NMI';
                    cv.PathOnClient = doc.fileName;
                    cv.VersionData = EncodingUtil.base64Decode(doc.base64Data);
                    versions.add(cv);
                }

                insert versions;
                List<ContentDocumentLink> links =
                    new List<ContentDocumentLink>();

                for (ContentVersion cv :
                     [SELECT Id, ContentDocumentId
                      FROM ContentVersion
                      WHERE Id IN :versions]) {

                    links.add(new ContentDocumentLink(
                        ContentDocumentId = cv.ContentDocumentId,
                        LinkedEntityId = c.Id,
                        ShareType = 'V',
                        Visibility = 'AllUsers'
                    ));
                }
                insert links;
            }

            response.success = true;
            response.message = 'Case updated and documents attached successfully';
            return response;

        } catch (QueryException qe) {
            return buildError(
                response, 404,
                'CASE_NOT_FOUND',
                'Case or Account not found'
            );
        } catch (Exception e) {
            return buildError(
                response, 500,
                'SERVER_ERROR',
                e.getMessage()
            );
        }
    }

    private static ApiResponse buildError(
        ApiResponse res,
        Integer statusCode,
        String errorCode,
        String message
    ) {
        RestContext.response.statusCode = statusCode;
        res.success = false;
        res.errorCode = errorCode;
        res.message = message;
        return res;
    }

    global class CaseResponseRequest {
        public String customerId;
        public String caseNumber;
        public String remarks;
        public String email;
        public List<DocumentWrapper> documents;
    }

    global class DocumentWrapper {
        public String fileName;
        public String base64Data;
    }

    global class ApiResponse {
        public Boolean success;
        public String errorCode;
        public String message;
    }
}