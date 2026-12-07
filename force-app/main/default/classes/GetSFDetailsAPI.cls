@RestResource(urlMapping='/samanaSFDC/getDetails/*')
global without sharing class GetSFDetailsAPI {

    public static List<Exception__c> LogList = new List<Exception__c>();

    @HttpPost
    global static void handlePostRequest() {
        RestRequest req = RestContext.request;
        RestResponse resp = RestContext.response;
        resp.addHeader('Content-Type', 'application/json');

        String purpose = '';

        try {
            String requestBody = req.requestBody != null ? req.requestBody.toString() : '';

            if (String.isBlank(requestBody)) {
                resp.statusCode = 400;
                resp.responseBody = Blob.valueOf(JSON.serialize(
                    new GetDetailsService.DetailsResponseWrapper(400, 'Request body cannot be empty', null)
                ));
                return;
            }

            Map<String, Object> requestParams = (Map<String, Object>) JSON.deserializeUntyped(requestBody);

            String sbNumber = (String) requestParams.get('sbNumber');
            String projectName = (String) requestParams.get('projectName');
            String projectCode = (String) requestParams.get('projectCode');
            String emailAddress = (String) requestParams.get('emailAddress');
            String eoiNumber = (String) requestParams.get('eoiNumber');

            String requestURI = req.requestURI;
            String basePath = '/samanaSFDC/getDetails/';

            if (requestURI.startsWith(basePath)) {
                purpose = requestURI.substring(basePath.length()).toUpperCase();
                if (purpose.contains('/')) {
                    purpose = purpose.substring(0, purpose.indexOf('/'));
                }
            }

            system.debug('purpose:: ' + purpose);

            if (purpose == 'SALESBOOKING' && String.isBlank(sbNumber)) {
                resp.statusCode = 400;
                resp.responseBody = Blob.valueOf(JSON.serialize(
                    new GetDetailsService.DetailsResponseWrapper(400, 'sbNumber is a required parameter', null)
                ));
                return;
            }

            if (purpose == 'PROJECTDETAILS' && (String.isBlank(projectName) || String.isBlank(projectCode))) {
                resp.statusCode = 400;
                resp.responseBody = Blob.valueOf(JSON.serialize(
                    new GetDetailsService.DetailsResponseWrapper(400, 'projectName and projectCode are required parameters', null)
                ));
                return;
            }
            
            if(purpose == 'USERDETAILS' && String.isBlank(emailAddress)) {
                resp.statusCode = 400;
                resp.responseBody = Blob.valueOf(JSON.serialize(
                    new GetDetailsService.DetailsResponseWrapper(400, 'emailAddress is a required parameter', null)
                ));
                return;
            }
            
            if(purpose == 'EOIDETAILS' && String.isBlank(eoiNumber)) {
                resp.statusCode = 400;
                resp.responseBody = Blob.valueOf(JSON.serialize(
                    new GetDetailsService.DetailsResponseWrapper(400, 'eoiNumber is a required parameter', null)
                ));
                return;
            }

            if (String.isBlank(purpose) || (!purpose.equals('SALESBOOKING') && !purpose.equals('PROJECTDETAILS') 
                                            && !purpose.equals('USERDETAILS') && !purpose.equals('EOIDETAILS'))) {
                resp.statusCode = 400;
                resp.responseBody = Blob.valueOf(JSON.serialize(
                    new GetDetailsService.DetailsResponseWrapper(400, 'Invalid URL path. Use /samanaSFDC/getDetails/SBDetails or /samanaSFDC/getDetails/ProjectDetails or /samanaSFDC/getDetails/UserDetails or /samanaSFDC/getDetails/EOIDETAILS', null)
                ));
                return;
            }

            GetDetailsService.DetailsResponseWrapper responseWrapper;

            if (purpose == 'SALESBOOKING') {
                responseWrapper = GetDetailsService.getSBNumberDetails(sbNumber);
            } else if (purpose == 'PROJECTDETAILS') {
                responseWrapper = GetDetailsService.getProjectDetails(projectName, projectCode);
            } else if (purpose == 'USERDETAILS') {
                responseWrapper = GetDetailsService.getUserDetails(emailAddress);
            }
            else if (purpose == 'EOIDETAILS') {
                responseWrapper = GetDetailsService.getEOIDetails(eoiNumber);
            }

            resp.statusCode = responseWrapper.status_code;
            resp.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));

            LogList.add(Logger.createIntegrationLog('INTEGRATION',
                                                     'POST Request - sbNumber=' + sbNumber + '&projectName=' + projectName + '&projectCode=' + projectCode + '&purpose=' + purpose,
                                                     JSON.serialize(responseWrapper),
                                                     'Get Details Inbound',
                                                     null,
                                                     'GetDetailsAPI',
                                                     'handlePostRequest',
                                                     'Success',
                                                     false));

        } catch (Exception e) {
            resp.statusCode = 500;
            resp.responseBody = Blob.valueOf(JSON.serialize(
                new GetDetailsService.DetailsResponseWrapper(500, 'Internal Server Error: ' + e.getMessage(), null)
            ));
            LogList.add(Logger.createIntegrationExceptionLog('Exception', null, e.getMessage(), null, 'GetDetailsAPI', 'handlePostRequest'));

        } finally {
            if (!LogList.isEmpty()) {
                insert LogList;
            }
        }
    }
}