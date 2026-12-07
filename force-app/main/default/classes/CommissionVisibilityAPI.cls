@RestResource(urlMapping='/api/CommissionVisibility/*')
global with sharing class CommissionVisibilityAPI {

    public class RequestWrapper {
        public String commissionId;
        public Boolean visibilityFlag;
    }

    public class ResponseWrapper {
        public Boolean success;
        public String message;
    }

    @HttpPatch
    global static void updateLimitVisibility() {
        RestResponse res = RestContext.response;
        ResponseWrapper output = new ResponseWrapper();
        res.addHeader('Content-Type', 'application/json');

        try {
            RestRequest req = RestContext.request;
            RequestWrapper input = (RequestWrapper) JSON.deserialize(req.requestBody.toString(), RequestWrapper.class);

            if (String.isBlank(input.commissionId) || input.visibilityFlag == null) {
                output.success = false;
                output.message = 'commissionId and visibility Flag are required.';
                res.statusCode = 400;
                res.responseBody = Blob.valueOf(JSON.serialize(output));
                return;
            }

            if (input.commissionId.length() >= 15) {
                Schema.SObjectType objType = ((Id) input.commissionId).getSObjectType();
                if (objType != null) {
                    String objectApiName = objType.getDescribe().getName();
                    if (objectApiName == 'Commission_Detail__c') {
                        Commission_Detail__c commissionRecord = new Commission_Detail__c(
                            Id = input.commissionId,
                            Limit_Visibility_By_Owner__c = input.visibilityFlag
                        );
                        update commissionRecord;

                        output.success = true;
                        output.message = 'Visibility By Owner updated successfully.';
                        res.statusCode = 200;
                        res.responseBody = Blob.valueOf(JSON.serialize(output));
                        return;
                    } else {
                        output.success = false;
                        output.message = 'Unsupported object type: ' + objectApiName;
                        res.statusCode = 400;
                        res.responseBody = Blob.valueOf(JSON.serialize(output));
                    }
                } else {
                    output.success = false;
                    output.message = 'Invalid recordId: Cannot determine object type.';
                    res.statusCode = 400;
                    res.responseBody = Blob.valueOf(JSON.serialize(output));
                }
            } else {
                output.success = false;
                output.message = 'Invalid recordId: recordId is null or too short.';
                res.statusCode = 400;
                res.responseBody = Blob.valueOf(JSON.serialize(output));
            }
        }
        catch (Exception e) {
            output.success = false;
            output.message = 'Error: ' + e.getMessage();
            res.statusCode = 500;
            res.responseBody = Blob.valueOf(JSON.serialize(output));
        }
    }
}