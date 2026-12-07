@RestResource(urlMapping='/SyncGLPeriod/')
global with sharing class GL_PeriodApi {
    
    @HttpPost
    global static void CreateGLPeriod() {
        Exception__c LogObj= new Exception__c();
        String ReqBody;
        String ResBody;
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        String recievedPaylaod;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
        //GL_Period_Master__c gpPeriodObj = new GL_Period_Master__c();
        List<Exception__c> LogList = new List<Exception__c>();

        System.debug('Request Body ==>' + req.requestBody.toString());
        List<GL_Period_Master__c> glPeriodsToUpsert = new List<GL_Period_Master__c>();
        Map<String, GL_Period_Master__c> idToGLPeriodPresent = new Map<String, GL_Period_Master__c>();

        try {
			List<RequestBodyData> requestDataList = (List<RequestBodyData>) JSON.deserialize(req.requestBody.toString(), List<RequestBodyData>.class);
            System.debug('requestDataList >> '+ requestDataList);
            recievedPaylaod = req.requestBody.toString();
            Set<String> sfIds = new Set<String>();

            if(!requestDataList.isEmpty()) {
				for(RequestBodyData bodyData : requestDataList){
                    if(!String.isEmpty(bodyData.SFID)) {
                        sfIds.add(bodyData.SFID);
                    }
                }
            }

            List<GL_Period_Master__c> glPeriods = [SELECT Id, Name, LedgerId__c, Oracle_Period_Id__c, Module__c FROM GL_Period_Master__c WHERE Id IN : sfIds];
            if(!glPeriods.isEmpty()){
                for( GL_Period_Master__c glPeriod: glPeriods){
                    idToGLPeriodPresent.put(glPeriod.Id, glPeriod);
                }
            }

			if(!requestDataList.isEmpty()) {
				for(RequestBodyData bodyData : requestDataList){
					ResponseWrapper resp;
                    GL_Period_Master__c gpPeriodObj = new GL_Period_Master__c();

                    String SFID = bodyData.SFID;
					String OraclePeriodId = bodyData.OraclePeriodId;
					String OraclePeriodName = bodyData.OraclePeriodName;
					String LedgerId = bodyData.LedgerId;
					String Module = bodyData.Module;
					String Status   = bodyData.Status;
					String startDateString = bodyData.StartDate;
					String endDateString   = bodyData.EndDate;

					DateTime startDate = String.isBlank(startDateString) ? null : date.valueOf(startDateString);
            		DateTime endDate = String.isBlank(endDateString) ? null : date.valueOf(endDateString);


                    // Validation checks
                    if (String.isBlank(OraclePeriodId) || String.isBlank(OraclePeriodId)) {
                        string errorMessage='OraclePeriodId is required.';
                        resp = new ResponseWrapper('Failure', 400, errorMessage, bodyData.OraclePeriodId,bodyData.SFID);
                        responseList.add(resp);
                        continue;
                    }
                    
                    if (String.isBlank(Module)) {
                        string errorMessage='Module is Required';
                        resp = new ResponseWrapper('Failure', 400, errorMessage, bodyData.OraclePeriodId, bodyData.SFID);
                        responseList.add(resp);
                        continue;
                    }
                    
                    if(String.isEmpty(Status)) {
                        string errorMessage='Status is Mandatory';
                        resp = new ResponseWrapper('Failure', 400, errorMessage, bodyData.OraclePeriodId, bodyData.SFID);
                        responseList.add(resp);
                        continue;
                    }

                    if(String.isEmpty(LedgerId)) {
                        string errorMessage='LedgerId is Mandatory';
                        resp = new ResponseWrapper('Failure', 400, errorMessage, bodyData.OraclePeriodId, bodyData.SFID);
                        responseList.add(resp);
                        continue;
                    }
                    
                    if(!String.isBlank(SFID) && !idToGLPeriodPresent.keySet().contains(SFID)) {
                        string errorMessage='Provided SFID do not exist in Salesforce.';
                        resp = new ResponseWrapper('Failure', 400, errorMessage, bodyData.OraclePeriodId, bodyData.SFID);
                        responseList.add(resp);
                        continue;
                    }

                    if(!String.isBlank(SFID) && idToGLPeriodPresent.keySet().contains(SFID)) {
                        GL_Period_Master__c gpPeriod = idToGLPeriodPresent.get(SFID);
                        if(gpPeriod.Oracle_Period_Id__c != OraclePeriodId){
                            string errorMessage='Provided SFID:'+SFID+' and OraclePeriodId:'+OraclePeriodId+' do not Match in Salesforce.';
                            resp = new ResponseWrapper('Failure', 400, errorMessage, bodyData.OraclePeriodId, bodyData.SFID);
                            responseList.add(resp);
                            continue;
                        }
                        gpPeriodObj.id = SFID;
                        
                    }



                    
                    gpPeriodObj.Name = OraclePeriodName;
                    gpPeriodObj.Oracle_Period_Id__c = OraclePeriodId;
                    gpPeriodObj.Module__c = Module;
                    gpPeriodObj.Status__c = Status;
                    gpPeriodObj.PeriodStartDate__c = startDate ; 
                    gpPeriodObj.PeriodEndDate__c = endDate; 
                    gpPeriodObj.LedgerId__c = LedgerId;

                    glPeriodsToUpsert.add(gpPeriodObj);
                }
			}else{
                string errorMessage='Request with Blank Body';
                ResponseWrapper resp = new ResponseWrapper('Failure', 400, errorMessage, '', '');
                responseList.add(resp);
            }
            
            system.debug('glPeriodsToUpsert>>'+glPeriodsToUpsert);
            if(glPeriodsToUpsert!=null && glPeriodsToUpsert.size()>0){
				
				List<Database.upsertResult> uResults = Database.upsert(glPeriodsToUpsert,false);
				
                for(Integer i = 0; i < uResults.size(); i++){
                    if(uResults[i].isSuccess() && uResults[i].isCreated()){
						string resMessage='GLPeriod Successfully Created.';
						responseList.add(new ResponseWrapper('Success', 200, resMessage, glPeriodsToUpsert[i].Oracle_Period_Id__c, glPeriodsToUpsert[i].id));
                    } else if(uResults[i].isSuccess() && !uResults[i].isCreated()) {
						string resMessage='GLPeriod Successfully Updated.';
                        responseList.add(new ResponseWrapper('Success', 200, resMessage, glPeriodsToUpsert[i].Oracle_Period_Id__c, glPeriodsToUpsert[i].id));
					} else {                        
                        string resMessage=uResults[i].getErrors().toString();
                        responseList.add(new ResponseWrapper('Failure', 400, resMessage, glPeriodsToUpsert[i].Oracle_Period_Id__c, uResults[i].getId()));
                    }
                }
            }
            System.debug('responseList>>'+responseList);
            LogList.add(Logger.createIntegrationLog('INTEGRATION', recievedPaylaod, JSON.serialize(responseList),'Integration Inbound', null,  'GL_PeriodApi', 'createGLPeriod','Success', false));
            
            
           /* List<Operating_Units__c> opUnit = [SELECT Id,Name,GLStatus__c,APStatus__c,Module__c,OraclePeriodId__c,OraclePeriodName__c,PeriodStartDate__c, PeriodEndDate__c FROM Operating_Units__c];
            if(opUnit!=null && opUnit.size()>0){
                for(Operating_Units__c buObj: opUnit){
                    if(Module=='AP'){
                        buObj.AP_Period_Master__c = gpPeriodObj.id;
                        buObj.APStatus__c = gpPeriodObj.Status__c;
                    }else{
                        buObj.GLPeriodMaster__c = gpPeriodObj.id;
                        buObj.GLStatus__c = gpPeriodObj.Status__c;
                    }
                    
                }
            }
            system.debug('opUnit>>'+opUnit);
            system.debug('opUnit count >>'+opUnit.size());
            update opUnit;
            //List<Database.upsertResult> buResults = Database.upsert(opUnit,false);
            
            system.debug('2 opUnit count >>'+opUnit.size());
            ResBody = JSON.serialize(responseList);
            
            LogObj = Logger.createIntegrationLog('INTEGRATION', ReqBody, JSON.serialize(responseList),'Integration Inbound', gpPeriodObj.Id,  'GL_PeriodApi', 'CreateGLPeriod','Success', false);*/
            
        }catch (Exception exp) {
            system.debug('exp>>'+exp.getmessage());
            string resMessage = 'An unexpected error occurred: ' + exp.getMessage();
            responseList.add( new ResponseWrapper('Failure',400,resMessage,'',''));
            LogList.add(Logger.createIntegrationExceptionLog('Exception', exp,'Integration Exception', null, recievedPaylaod, JSON.serialize(responseList)));
        } finally {
            system.debug('LogList>>'+LogList);
            insert LogList;
			system.debug('final responseList >>'+responseList);
            res.addHeader('Content-Type', 'application/json');
            res.responseBody = Blob.valueOf(JSON.serialize(responseList));
        }
    }
    
    // Custom Exception class
    global class MissingParameterException extends Exception {}
    
	global class RequestBodyData {
        global String SFID;
        global String OraclePeriodId;
        global String OraclePeriodName;
        global String LedgerId;
        global String Module;
        global String Status;
        global String StartDate;
        global String EndDate;
    }
    
    global class ResponseWrapper {
        global String status;
        global integer statusCode;
        global String message;
        //global String fusionBranchID;
        global String oraclePeriodId;
        global String SFID;
        
        global ResponseWrapper() {}
        
        global ResponseWrapper(String status, Integer statusCode, String message, String oraclePeriodId, String SFID) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.oraclePeriodId = oraclePeriodId;
            this.SFID = SFID;
        }
        
    }
}