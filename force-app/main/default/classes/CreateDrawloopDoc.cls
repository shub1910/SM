public class CreateDrawloopDoc {
    public static SFIntegration_User_Detail__mdt sfUserDetails = [Select Id, Label, Username__c, Password__c, DeveloperName from SFIntegration_User_Detail__mdt where DeveloperName = 'AdminLogin' LIMIT 1];
    @future (callout=true)
    public static void createDocument(Set<Id> recordIdSet, String projectCode, String documentType, String buildingCode, String unitType){
        try {
            String PackageId;
            String PackageDeployId;
            System.debug('recordIdSet '+recordIdSet);
            System.debug('sfDetails '+sfUserDetails);
            System.debug('Check bldng code '+buildingCode);
            System.debug('Check Unit type '+unitType);
            string username = sfUserDetails.Username__c;
            string password = sfUserDetails.Password__c;
            string sessionId;
            if(String.isNotBlank(username) && String.isNotBlank(password)){
                
                sessionId = getSessionId(username,password); //userInfo.getSessionId(); //getSessionId(username,password);
                System.debug('sessionId '+sessionId);
            }
             List<Document_Generation_Templates__mdt> drawLoopId = new List<Document_Generation_Templates__mdt> ();
             drawloopId = [SELECT PackageId__c, Deployment_Id__c, Project_Code__c, Type_of_Document__c, Doc_gen_package_name__c ,Default_Template__c,
                                                                 Building_Code__c, Unit_Type__c
                                                                 FROM Document_Generation_Templates__mdt WHERE  Type_of_Document__c =:documentType];
            
            /*for(Document_Generation_Templates__mdt drawloopId : [SELECT PackageId__c, Deployment_Id__c, Project_Code__c, Type_of_Document__c, Doc_gen_package_name__c ,
                                                                 Building_Code__c, Unit_Type__c
                                                                 FROM Document_Generation_Templates__mdt WHERE  Type_of_Document__c =:documentType 
                                                                ]){
                                                                    if(!String.isBlank(drawloopId.Building_Code__c) && drawloopId.Building_Code__c == buildingCode){
                                                                        System.debug('Inside if');
                                                                        PackageId = drawloopId.PackageId__c;
                                                                        PackageDeployId = drawloopId.Deployment_Id__c;
                                                                        break;
                                                                    }else if(!String.isBlank(drawloopId.Unit_Type__c) && drawloopId.Unit_Type__c == unitType){
                                                                        System.debug('Inside else if');
                                                                        PackageId = drawloopId.PackageId__c;
                                                                        PackageDeployId = drawloopId.Deployment_Id__c;
                                                                        break; 
                                                                    }else{
                                                                        System.debug('Inside else');
                                                                        PackageId = drawloopId.PackageId__c;
                                                                        PackageDeployId = drawloopId.Deployment_Id__c;
                                                                    }
                                                                    
                                                                }*/
            if(!drawLoopId.isEmpty()) {
                for(Document_Generation_Templates__mdt dlId :drawLoopId) {
                    if(dlId.Project_Code__c == projectCode && dlId.Type_of_Document__c == documentType) {
                        PackageId = dlId.PackageId__c;
                        PackageDeployId = dlId.Deployment_Id__c;
                        break;
                    } else if(dlId.Default_Template__c) {
                        PackageId = dlId.PackageId__c;
                        PackageDeployId = dlId.Deployment_Id__c;
                    }
                }

            } else {
                System.debug('No Metadata found to Generate the Doc');
            }       
            
            System.debug('PackageId TWO ::::: '+PackageId);
            System.debug('PackageDeployId TWO ::::: '+PackageDeployId);
            if(String.isNotBlank(PackageId) && String.isNotBlank(PackageDeployId) && String.isNotBlank(sessionId)){
                Loop.loopMessage lm = new Loop.loopMessage();
                lm.sessionId = sessionId;
                for(Id recordId : recordIdSet){
                    lm.requests.add(new Loop.loopMessage.loopMessageRequest( recordId, PackageId, new Map<string, string> { 'deploy' => PackageDeployId } ));
                }
                //Exception__c excSucc = Logger.createSObjectLog('DEBUG',null,json.serialize(lm),'LM Data', null,'','',true);
                // SEND ALL DDP RUN REQUESTS IN A SINGLE CALL OUT
                lm.sendAllRequests();
            }
        }
        catch(Exception e){
            system.debug('Exception :'+e.getMessage() + ' '+ e.getLineNumber()); 
        }
    }
    
    
    @future (callout=true)
    public static void createDoc(Set<Id> recordIdSet, String projectCode, String unitType, String buildingCode, String documentType){
        try {
            String PackageId;
            String PackageDeployId;
            
            System.debug('sfDetails ' + sfUserDetails);
            String username = sfUserDetails.Username__c;
            String password = sfUserDetails.Password__c;
            String sessionId;
            
            if(String.isNotBlank(username) && String.isNotBlank(password)){
                sessionId = getSessionId(username, password);
                System.debug('sessionId ' + sessionId);
            }
            
            System.debug('projectCode== ' + projectCode);
            System.debug('documentType== ' + documentType);
            
            Set<Id> bookingIds = new Set<Id>();
            String buyerTypes;
            
            for (Customer_Unit__c cu : [SELECT Id, Sales_Booking__c FROM Customer_Unit__c WHERE Id IN :recordIdSet]) {
                if (cu.Sales_Booking__c != null) {
                    bookingIds.add(cu.Sales_Booking__c);
                }
            }
            
            for (Buyer__c b : [SELECT Id, Name, Buyer_Type__c FROM Buyer__c WHERE Primary_Party__c = true AND Sales_Booking__c IN :bookingIds]) {
                if (String.isNotBlank(b.Buyer_Type__c)) {
                    buyerTypes = b.Buyer_Type__c.trim();
                }
            }
            
            System.debug('buyerType --> ' + buyerTypes);
            
            List<Document_Generation_Templates__mdt> drawLoopId = [
                SELECT PackageId__c, Deployment_Id__c, Project_Code__c, Type_of_Document__c, Doc_gen_package_name__c,
                Unit_Type__c, Building_Code__c, Default_Template__c, Buyer_Type__c
                FROM Document_Generation_Templates__mdt
                WHERE Type_of_Document__c = :documentType
            ];
            
            if (!drawLoopId.isEmpty()) {
                for (Document_Generation_Templates__mdt dlId : drawLoopId) {
                    System.debug('Checking metadata: ' + dlId);
                    
                    // for SPA
                    if (documentType == 'SPA') {
                        if (
                            //dlId.Project_Code__c == projectCode &&
                            dlId.Default_Template__c &&
                            dlId.Buyer_Type__c != null &&
                            dlId.Buyer_Type__c.trim().equalsIgnoreCase(buyerTypes)
                        ) {
                            System.debug('Matched SPA template with buyer type: ' + dlId.Buyer_Type__c);
                            PackageId = dlId.PackageId__c;
                            PackageDeployId = dlId.Deployment_Id__c;
                            break;
                        }
                    }
                    
                    // for URRF
                    else if (documentType == 'URRF') {
                        if (dlId.Default_Template__c) {
                            System.debug('Matched URRF with defaulttrue');
                            PackageId = dlId.PackageId__c;
                            PackageDeployId = dlId.Deployment_Id__c;
                            break;
                        }
                    }
                    
                    //for all other documents
                    else {
                        if (dlId.Project_Code__c == projectCode && dlId.Type_of_Document__c == documentType) {
                            PackageId = dlId.PackageId__c;
                            PackageDeployId = dlId.Deployment_Id__c;
                            break;
                        } else if (dlId.Default_Template__c) {
                            PackageId = dlId.PackageId__c;
                            PackageDeployId = dlId.Deployment_Id__c;
                        }
                    }
                }
            } else {
                System.debug('No Metadata found to Generate the Doc');
            }
            
            System.debug('PackageId: ' + PackageId);
            System.debug('PackageDeployId: ' + PackageDeployId);
            
            if (String.isNotBlank(PackageId) && String.isNotBlank(PackageDeployId) && String.isNotBlank(sessionId)) {
                Loop.loopMessage lm = new Loop.loopMessage();
                lm.sessionId = sessionId;
                for (Id recordId : recordIdSet) {
                    lm.requests.add(new Loop.loopMessage.loopMessageRequest(
                        recordId,
                        PackageId,
                        new Map<String, String>{ 'deploy' => PackageDeployId }
                    ));
                }
                System.debug('lm ::::: ' + lm);
                lm.sendAllRequests();
            } else {
                System.debug('No valid package found for generation');
            }
        } catch (Exception e) {
            System.debug('Exception :' + e.getMessage() + ' at line ' + e.getLineNumber());
        }
    }


    // Added by Sujata
    @future (callout=true)
    public static void createGenericDoc(Set<Id> IdSet,  String documentType){

        try {
            String PackageId;
            String PackageDeployId;
            System.debug('sfDetails '+sfUserDetails);
            System.debug('IdSet '+IdSet);
            System.debug('documentType '+documentType);
             string username = sfUserDetails.Username__c;
            string password = sfUserDetails.Password__c;
            string sessionId;
            if(String.isNotBlank(username) && String.isNotBlank(password)){
                sessionId = getSessionId(username,password);
                System.debug('sessionId '+sessionId);
            }

            List<Document_Generation_Templates__mdt> drawLoopId = [SELECT PackageId__c, Deployment_Id__c, Project_Code__c, Type_of_Document__c, Doc_gen_package_name__c ,Default_Template__c
            FROM Document_Generation_Templates__mdt 
            WHERE  Type_of_Document__c = :documentType LIMIT 1];


            if(!drawLoopId.isEmpty()) {
                for(Document_Generation_Templates__mdt dlId :drawLoopId) {
            
                    PackageId = dlId.PackageId__c;
                    PackageDeployId = dlId.Deployment_Id__c;
                
                }

            } else {
                System.debug('No Metadata found to Generate the Doc');
            }                                                          
                        


            if (String.isNotBlank(PackageId) && String.isNotBlank(PackageDeployId) && String.isNotBlank(sessionId)) {
                Loop.loopMessage lm = new Loop.loopMessage();
                lm.sessionId = sessionId;
                for(Id recordId : IdSet){
                    lm.requests.add(new Loop.loopMessage.loopMessageRequest( recordId, PackageId, new Map<string, string> { 'deploy' => PackageDeployId } ));
                }
                System.debug('recordIds in IdSet: ' + IdSet);
                // lm.requests.add(new Loop.loopMessage.loopMessageRequest(eOIId, PackageId, new Map<String, String> { 'deploy' => PackageDeployId }));
                lm.sendAllRequests();
            } else {
                System.debug('Error: Package or Deploy ID not found for the given projectCode and documentType');
            }

        } catch (Exception e) {
            System.debug('Exception: ' + e.getMessage() + ' ' + e.getLineNumber());
        }

    }
    
     // Added by Sujata
     @future (callout=true)
    public static void createEOIDoc(Set<Id> eOIIdSet, String projectCode, String documentType){
        try {
            String PackageId;
            String PackageDeployId;
            System.debug('sfDetails '+sfUserDetails);
            System.debug('eOIId '+eOIIdSet);
            System.debug('documentType '+documentType);
             string username = sfUserDetails.Username__c;
            string password = sfUserDetails.Password__c;
            string sessionId;
            if(String.isNotBlank(username) && String.isNotBlank(password)){
                sessionId = getSessionId(username,password);
                System.debug('sessionId '+sessionId);
            }

         EOI__c eOIRecord = [SELECT Id, Project__r.Project_Code__c FROM EOI__c WHERE Id = :eOIIdSet LIMIT 1];
        String projectCodeFromEOI = eOIRecord.Project__r.Project_Code__c;
        System.debug('Project Code from EOI: ' + projectCodeFromEOI);
            List<Document_Generation_Templates__mdt> drawLoopId = [SELECT PackageId__c, Deployment_Id__c, Project_Code__c, Type_of_Document__c, Doc_gen_package_name__c ,Default_Template__c
                                                               FROM Document_Generation_Templates__mdt 
                                                               WHERE  Type_of_Document__c = :documentType];

       
        if(!drawLoopId.isEmpty()) {
                for(Document_Generation_Templates__mdt dlId :drawLoopId) {
                    if(dlId.Project_Code__c == projectCode && dlId.Type_of_Document__c == documentType) {
                        PackageId = dlId.PackageId__c;
                        PackageDeployId = dlId.Deployment_Id__c;
                        break;
                    } else if(dlId.Default_Template__c) {
                        PackageId = dlId.PackageId__c;
                        PackageDeployId = dlId.Deployment_Id__c;
                    }
                }

            } else {
                System.debug('No Metadata found to Generate the Doc');
            }                                                          
                                                                  

        
        if (String.isNotBlank(PackageId) && String.isNotBlank(PackageDeployId) && String.isNotBlank(sessionId)) {
            Loop.loopMessage lm = new Loop.loopMessage();
            lm.sessionId = sessionId;
             for(Id recordId : eOIIdSet){
                    lm.requests.add(new Loop.loopMessage.loopMessageRequest( recordId, PackageId, new Map<string, string> { 'deploy' => PackageDeployId } ));
                }
           // lm.requests.add(new Loop.loopMessage.loopMessageRequest(eOIId, PackageId, new Map<String, String> { 'deploy' => PackageDeployId }));
            lm.sendAllRequests();
        } else {
            System.debug('Error: Package or Deploy ID not found for the given projectCode and documentType');
        }

    } catch (Exception e) {
        System.debug('Exception: ' + e.getMessage() + ' ' + e.getLineNumber());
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