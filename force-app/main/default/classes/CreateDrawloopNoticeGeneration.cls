public with sharing class CreateDrawloopNoticeGeneration {
    
    public static SFIntegration_User_Detail__mdt sfUserDetails = [
        SELECT Id, Label, Username__c, Password__c, DeveloperName 
        FROM SFIntegration_User_Detail__mdt 
        WHERE DeveloperName = 'AdminLogin' 
        LIMIT 1
    ];

    // New synchronous version
    public static void createDocSync(Set<Id> recordIdSet, String documentType) {
        system.debug('recordIdSet---' + recordIdSet);
        try {
            String PackageId;
            String PackageDeployId;
            String username = sfUserDetails.Username__c;
            String password = sfUserDetails.Password__c;
            String sessionId;

            if (String.isNotBlank(username) && String.isNotBlank(password)) {
                sessionId = getSessionId(username, password);
            }

            List<Document_Generation_Templates__mdt> drawLoopId = [
                SELECT PackageId__c, Deployment_Id__c
                FROM Document_Generation_Templates__mdt
                WHERE Type_of_Document__c = :documentType
            ];

            if (!drawLoopId.isEmpty()) {
                PackageId = drawLoopId[0].PackageId__c;
                PackageDeployId = drawLoopId[0].Deployment_Id__c;
            }

            if (String.isNotBlank(PackageId) && String.isNotBlank(PackageDeployId) && String.isNotBlank(sessionId)) {
                Loop.loopMessage lm = new Loop.loopMessage();
                lm.sessionId = sessionId;
                for (Id recordId : recordIdSet) {
                    lm.requests.add(
                        new Loop.loopMessage.loopMessageRequest(
                            recordId,
                            PackageId,
                            new Map<String, String>{ 'deploy' => PackageDeployId }
                        )
                    );
                }
                lm.sendAllRequests();
            }
        } catch (Exception e) {
            System.debug('Exception :' + e.getMessage() + ' at line ' + e.getLineNumber());
        }
    }
    
       /* Purpose: Getting session Id of System admin by username and password
*/
    @testvisible
    public static string getSessionId(string username, string password) {
        HttpResponse response = authenticateByUsernamePassword(username, password);
        System.debug('response '+response.getbody());
        if (response.getStatusCode() == 200 && !Test.isRunningTest()) {
            //Exception__c excSucc = Logger.createSObjectLog('DEBUG',null,response.getBody(),'StatusCode: 200', null,'','',true);
            Dom.XmlNode resultElmt = response.getBodyDocument()
                .getRootElement()
                .getChildElement('Body', 'http://schemas.xmlsoap.org/soap/envelope/')
                .getChildElement('loginResponse', 'urn:partner.soap.sforce.com')
                .getChildElement('result', 'urn:partner.soap.sforce.com');
            System.debug('res '+resultElmt.getChildElement('sessionId', 'urn:partner.soap.sforce.com').getText());
            return resultElmt.getChildElement('sessionId', 'urn:partner.soap.sforce.com').getText();
        }else if(Test.isRunningTest()){
            return userInfo.getSessionId();
        }
        return null;
        //string sessionId = userInfo.getSessionId();
        //return sessionId;
    }
    
     @testvisible
    private static HttpResponse authenticateByUsernamePassword(String useName, String password) {
        String uri = Url.getOrgDomainUrl().toExternalForm() + '/services/Soap/u/44.0';
        //String uri = 'https://test.salesforce.com/services/Soap/u/44.0';
        String body =
            '<Envelope xmlns="http://schemas.xmlsoap.org/soap/envelope/"><Header/><Body><login xmlns="urn:partner.soap.sforce.com"><username>' +
            useName +
            '</username><password>' +
            password +
            '</password></login></Body></Envelope>';
        Http h = new Http();
        HttpRequest hRqst = new HttpRequest();
        hRqst.setEndpoint(uri);
        hRqst.setMethod('POST');
        hRqst.setHeader('SOAPAction', 'VALUE');
        hRqst.setHeader('Accept', 'text/xml');
        hRqst.setHeader('Content-type', 'text/xml');
        hRqst.setHeader('charset', 'UTF-8');
        hRqst.setBody(body);
        return h.send(hRqst);
    }
    
}