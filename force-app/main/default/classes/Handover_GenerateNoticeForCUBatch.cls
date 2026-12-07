public class Handover_GenerateNoticeForCUBatch  implements Database.Batchable<sObject>, Database.Stateful, Database.AllowsCallouts {
    
    public List<Id> setCUIds = new List<Id>();
    
    public Handover_GenerateNoticeForCUBatch(List<Id> cuIds){
        System.debug('check id set in controller '+cuIds.size());
        setCUIds = cuIds;
    }
	
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([Select Id, Notice_Generated_Date__c, Notice_Type__c from Customer_Unit__c where Id in : setCUIds]);
    }
    
    public void execute(Database.BatchableContext bc, List<Customer_Unit__c> scope){
    	System.debug('check scope '+scope);    
        
        List<Handover_Notice__mdt> lstHandoverNotice = [Select Id, Notice_Type__c, Package_Id__c, Deployment_Id__c from Handover_Notice__mdt];
        
        Map<String, Handover_Notice__mdt> mapHN = new Map<String, Handover_Notice__mdt>();
        
        for(Handover_Notice__mdt obj : lstHandoverNotice){
            mapHN.put(obj.Notice_Type__c, obj);
        }
        
        SFIntegration_User_Detail__mdt sfUserDetails = [Select Id, Label, Username__c, Password__c, DeveloperName from SFIntegration_User_Detail__mdt where DeveloperName = 'AdminLogin' LIMIT 1];
        string username = sfUserDetails.Username__c;
        string password = sfUserDetails.Password__c;
        string sessionId;
        if(String.isNotBlank(username) && String.isNotBlank(password)){
            sessionId = Handover_GenerateNoticeForCUBatch.getSessionId(username,password);
            System.debug('sessionId '+sessionId);
        }
        
        Loop.loopMessage lm = new Loop.loopMessage();
        lm.sessionId = sessionId;//userInfo.getSessionId();
       // lm.sessionId = userInfo.getSessionId();
    	System.debug('mapHN: '+mapHN);    
        
        for(Customer_Unit__c cu : scope){
            System.debug('cu.Notice_Type__c: '+cu.Notice_Type__c);    
            if(mapHN.containsKey(cu.Notice_Type__c)){
                Handover_Notice__mdt temp = mapHN.get(cu.Notice_Type__c);
                lm.requests.add(new Loop.loopMessage.loopMessageRequest( cu.Id, temp.Package_Id__c, new Map<string, string> { 'deploy' => temp.Deployment_Id__c } ));
            }
        }
		
        // SEND ALL DDP RUN REQUESTS IN A SINGLE CALL OUT
        if(!Test.isRunningTest()){
            lm.sendAllRequests();
            
        }
        
    }
    
    public void finish(Database.BatchableContext bc){
        
    }
    
      /* Purpose: Getting session Id of System admin by username and password
    */
    @testvisible
    public static string getSessionId(string username, string password) {
        HttpResponse response = Handover_GenerateNoticeForCUBatch.authenticateByUsernamePassword(username, password);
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