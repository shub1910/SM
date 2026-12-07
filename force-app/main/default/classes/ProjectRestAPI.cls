@RestResource(urlMapping='/createProject/')
global with sharing class ProjectRestAPI {
    
    @HttpPost
    global static void createProject() {
        List<Exception__c> LogList= new List<Exception__c>();
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
        List<Project__c> toUpsertDataList = new List<Project__c>();   
        Map<String,String> BuErrorMap = new Map<String,String>();

      // try {

            List<RequestBodyData> requestDataList = (List<RequestBodyData>) JSON.deserialize(req.requestBody.toString(), List<RequestBodyData>.class);
            System.debug('requestDataList >> '+ requestDataList);
            string recievedPaylaod = req.requestBody.toString();

            if(!requestDataList.isEmpty()) {
                
                List <String> SFIDLst = new List<String>();
                List <String> sfbuidLst = new List<String>();
                List <String> buOraclIDLst = new List<String>();
                Map<String,Operating_Units__c> buOraclIDMap = new Map<String,Operating_Units__c>();
				Map<ID,Project__c> projectMap = new Map<ID,Project__c>();
				Map<String,Operating_Units__c> opMap = new  Map<String,Operating_Units__c>();
				Map<ID,Operating_Units__c> BuMap = new  Map<ID,Operating_Units__c>();
				Map<String,Operating_Units__c> BuMap2 = new  Map<String,Operating_Units__c>();
				List<Operating_Units__c> opLstToUpsert = new List<Operating_Units__c>();
				Map<id,Operating_Units__c> opMapToUpsert = new Map<id,Operating_Units__c>();
				
              /*  Map<String,String> SfidOridMap = new Map<String,String>();

                List <String> orProjectCodeLst = new List<String>();
				
				Map<String,ID> orBranchIdBranchIdMap = new Map<String,ID>();
				Map<String,ID> orBuNameBuIdMap = new Map<String,ID>();
                Map<String,ID> orProjectCodeSfCodeMap = new Map<String,ID>();
				*/
				
				
                for(RequestBodyData bodyData : requestDataList){

                    if(!String.isBlank(bodyData.SalesforceProjectId)) {
                        SFIDLst.add(bodyData.SalesforceProjectId);
                    }  
					Operating_Units__c op = new Operating_Units__c();
					/*if(!String.isBlank(bodyData.sfbuid)) {
                        sfbuidLst.add(bodyData.sfbuid);
						op.id = bodyData.sfbuid;
                    }*/
					if(String.isNotBlank(bodyData.businessUnit) && String.isNotBlank(bodyData.businessUnitId)) {
						op.Business_Unit_Id__c = bodyData.businessUnitId;
						op.Name = bodyData.businessUnit;
						op.Legal_Entity_Id__c = bodyData.legalEntityId;
						op.Legal_Entity_Name__c = bodyData.legalEntity;

                      /*  if(String.isBlank(bodyData.sfbuid)) {
						    opLstToUpsert.add(op);
                        }
                        else{
                            opMapToUpsert.put(op.id,op);
                        }*/

                        buOraclIDMap.put(op.Business_Unit_Id__c,op);

					}					 

                }
                if(opMapToUpsert!=null && opMapToUpsert.size()>0){
				//    opLstToUpsert.addAll(opMapToUpsert.values());
                }
                
                // query buOraclIDLst

                if(!buOraclIDMap.isEmpty()) {
                    for(Operating_Units__c opObj: [SELECT Id,Name,Business_Unit_Id__c,Legal_Entity_Id__c,Legal_Entity_Name__c FROM Operating_Units__c WHERE Business_Unit_Id__c =:buOraclIDMap.keySet() ]){
                        opMap.put(opObj.Business_Unit_Id__c, opObj);
                    }
                }

                for(String buUnitId : buOraclIDMap.keySet()){
                    if(opMap.containsKey(buUnitId)) {
                        if(opMap.get(buUnitId).Name != buOraclIDMap.get(buUnitId).Name){
                                //throw error
                                string resMessage='Bussiness Unit ID :'+buUnitId +' Accosiated with Bussiness unit :"'+ opMap.get(buUnitId).Name+'"';
                                //responseList.add(new ResponseWrapper('Failure 01',400,resMessage,buUnitId,'',''));
                                BuErrorMap.put(buUnitId,resMessage);

                        }else{
                            opLstToUpsert.add(opMap.get(buUnitId));
                            // all good: to update BU add op.id here 
                          //  opLstToUpsert.add(opMap.get(buUnitId));
                        }
                    
                    }else{
                        //Create the BU
                        opLstToUpsert.add(buOraclIDMap.get(buUnitId));
                    }
                    
                }

				System.debug('opLstToUpsert >> '+ opLstToUpsert);
				if(opLstToUpsert!=null && opLstToUpsert.size()>0){
					
                    if(opLstToUpsert!=null && opLstToUpsert.size()>0){
				
                        //List<Database.upsertResult> uResults = Database.upsert(toUpsertDataList,Bank_Master__c.FusionBankAccountID__c,false);
                        List<Database.upsertResult> uResults1 = Database.upsert(opLstToUpsert,false);
                        
                        for(Integer i = 0; i < uResults1.size(); i++){
                            if(uResults1[i].isSuccess() && uResults1[i].isCreated()){
                                string resMessage='Bussiness Unit Successfully Created.';
                                //responseList.add(new ResponseWrapper('Success',200,resMessage, opLstToUpsert[i].Business_Unit_Id__c,opLstToUpsert[i].id,''));
                            } else if(uResults1[i].isSuccess() && !uResults1[i].isCreated()) {
                                string resMessage='Bussiness Unit Successfully Updated.';
                              //  responseList.add(new ResponseWrapper('Success',200,resMessage, opLstToUpsert[i].Business_Unit_Id__c,opLstToUpsert[i].id,''));
                            } else {                        
                                string resMessage='Bussiness Unit Error: '+uResults1[i].getErrors().toString();
                                responseList.add(new ResponseWrapper('Failure 02',400,resMessage, opLstToUpsert[i].Business_Unit_Id__c,uResults1[i].getId(),''));
                            }
                        }
                    }

                    //================
				}
				System.debug('SFIDLst >> '+ SFIDLst);
                System.debug('sfbuidLst >> '+ sfbuidLst);
                
                if(!SFIDLst.isEmpty()) {
					projectMap = new Map<ID,Project__c>([SELECT Id, Name,Project_Code__c, OracleProjectId__c FROM Project__c WHERE Id = :SFIDLst]);
                }

				if(!sfbuidLst.isEmpty()) {
                 	 BuMap = new Map<ID,Operating_Units__c>([SELECT Id,Name,Business_Unit_Id__c,Legal_Entity_Id__c,Legal_Entity_Name__c FROM Operating_Units__c WHERE Business_Unit_Id__c =:buOraclIDMap.keySet() ]);
                }
				//System.debug('orBranchIdBranchIdMap >> '+ orBranchIdBranchIdMap);
				for(Operating_Units__c opi: opLstToUpsert){
					BuMap.put(opi.id,opi);
				}
				for(Operating_Units__c op2: BuMap.values()){
					BuMap2.put(op2.Business_Unit_Id__c,op2);
				}
				System.debug('BuMap2 >> '+ BuMap2);
				
                Boolean FusionUniqueIdMissingFlag = true;
                for(RequestBodyData bodyData :requestDataList){
                    Project__c  newProject = new Project__c();
                    ResponseWrapper resp;

                    if (String.isBlank(bodyData.OracleProjectId) || String.isBlank(bodyData.businessUnitId)) {
                        if(FusionUniqueIdMissingFlag){
                            String errorMessage = 'Records with No OracleProjectId OR businessUnitId will not be synced in saleforce';
                            resp = new ResponseWrapper('Failure1', 400, errorMessage, bodyData.OracleProjectId ,'','');
                            responseList.add(resp);
                            FusionUniqueIdMissingFlag = false;
                        }

                    } 	 
					else {
							//SFIF
                            if(!String.isBlank(bodyData.SalesforceProjectId)){
                                if (!projectMap.keySet().contains(bodyData.SalesforceProjectId)) {
                                    string errorMessage='Provided SalesforceProjectId do not exist in Salesforce.';
                                    resp = new ResponseWrapper('Failure2',400,errorMessage, bodyData.OracleProjectId,bodyData.SalesforceProjectId,'');
                                    responseList.add(resp);
                                    continue;
                                }/*
                                else if (projectMap.get(bodyData.SalesforceProjectId).OracleProjectId__c != bodyData.OracleProjectId) {
                                    string errorMessage='Provided SalesforceProjectId and OracleProjectId do not Match in Salesforce.';
                                    resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.OracleProjectId,bodyData.SalesforceProjectId);
                                    responseList.add(resp);
                                    continue;
                                }*/else{
                                    newProject.id = bodyData.SalesforceProjectId;
                                }
                            }
							
							//BussinessUnit: start
							 Operating_Units__c op = new Operating_Units__c();								
							 /*if(!String.isBlank(bodyData.sfbuid)){
                                if (!BuMap.keySet().contains(bodyData.sfbuid)) {
                                    string errorMessage='Provided sfbuid do not exist in Salesforce.';
                                    resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.OracleProjectId,bodyData.SalesforceProjectId,'');
                                    responseList.add(resp);
                                    continue;
                                }
                                else if (BuMap.get(bodyData.sfbuid).Business_Unit_Id__c != bodyData.businessUnitId) {
                                    string errorMessage='Provided sfbuid and businessUnitId do not Match in Salesforce.';
                                    resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.OracleProjectId,bodyData.SalesforceProjectId,'');
                                    responseList.add(resp);
                                    continue;
                                }else{
                                    op = BuMap.get(bodyData.sfbuid);
                                }
                            }
							else*/
                            {
								if(!String.isBlank(bodyData.businessUnitId)){
									if(BuMap2.keySet().contains(bodyData.businessUnitId)) {
										op = BuMap2.get(bodyData.businessUnitId);
									} else{
										string errorMessage=BuErrorMap.get(bodyData.businessUnitId);//'Attribute businessUnitId and businessUnitId is Missing.';
										resp = new ResponseWrapper('Failure3',400,errorMessage, bodyData.OracleProjectId,bodyData.SalesforceProjectId,'');
										responseList.add(resp);
										continue;
									}
								}else{
									string errorMessage='BusinessUnitId and  BusinessUnit is Required Attribute.';
									resp = new ResponseWrapper('Failure4',400,errorMessage, bodyData.OracleProjectId,bodyData.SalesforceProjectId,'');
									responseList.add(resp);
									continue;
								}								
							}
							//BussinessUnit: End
							


							String startDateString = (String) bodyData.projectStartDate;
							String endDateString = (String) bodyData.projectEndDate;
							Date startDate = String.isBlank(startDateString) ? null : Date.valueOf(startDateString);
							Date endDate = String.isBlank(endDateString) ? null : Date.valueOf(endDateString);
						
						
							newProject.Name = bodyData.projectName;
							newProject.Project_Code__c = bodyData.projectCode;
							newProject.OracleProjectId__c = bodyData.OracleProjectId;
							//newProject.RERA_Project_ID__c = bodyData.reraProjectID;
							newProject.Project_Name_Arabic__c = bodyData.projectNameArabic;
							newProject.Start_Date__c = startDate != null ? startDate : null;
							newProject.End_Date__c = endDate != null ? endDate : null;
							newProject.Operating_Unit__c = op.Id;
							newProject.Legal_Entity__c = bodyData.legalEntity;
							newProject.Property_Status__c = bodyData.propertyStatus;
							//  newProject.Country__c = country;
							// newProject.Project_City__c = city;
							//  newProject.Master_Community__c = masterCommunity;
							//  newProject.Sub_Community__c = subCommunity;
							//   
							//  newProject.Plot_Area_SqFt__c = String.isBlank(plotAreaSqFtString) ? 0.0 : Decimal.valueOf(plotAreaSqFtString);
							//  newProject.Ownership_Type__c = ownershipType;
							//  newProject.Description__c = projDescription;
							//   newProject.Completion__c = completionPercent != null ? Decimal.valueOf(completionPercent) : null;
							//  newProject.Anticipated_Completion_Date__c = String.isNotBlank(expectedCompletionDateString) ? Date.valueOf(expectedCompletionDateString) : null;
							//   newProject.Marketing_Name__c = marketingName;

							// newProject.Project_Currency__c = projectCurrency;
							//newProject.RERA_Project_Name__c = reraProjectName;
							// newProject.Developer_Number__c = developerNumber;
							//newProject.Plot_Number__c = plotNumber;
							// newProject.Master_Developer__c = masterDeveloper;
							//newProject.Plot_Owner_Name__c = plotOnwerName;
							//newProject.Master_Developer_Arabic__c = masterDeveloperArabic;
							//newProject.Seller_Name__c = sellerName;
							// newProject.Google_Location_Map__c = googleURL;
							//newProject.Service_Charges__c = serviceCharges;
							// newProject.Approved_Affection_Plan__c = approvedAffectionPlan;
							// newProject.Title_Deed__c = titleDeed;
							// newProject.Flag_For_JV_Units__c = flagForJVUnits;
							toUpsertDataList.add(newProject);
		
                    }
                }
            }else{
                string errorMessage='Request with Blank Body';
                ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage,'','','');
                responseList.add(resp);
            }
            
            if(toUpsertDataList!=null && toUpsertDataList.size()>0){
				
				//List<Database.upsertResult> uResults = Database.upsert(toUpsertDataList,Bank_Master__c.FusionBankAccountID__c,false);
				List<Database.upsertResult> uResults = Database.upsert(toUpsertDataList,false);
				
                for(Integer i = 0; i < uResults.size(); i++){
                    if(uResults[i].isSuccess() && uResults[i].isCreated()){
						string resMessage='Project Successfully Created.';
						responseList.add(new ResponseWrapper('Success',200,resMessage, toUpsertDataList[i].OracleProjectId__c,toUpsertDataList[i].id,toUpsertDataList[i].Operating_Unit__c));
                    } else if(uResults[i].isSuccess() && !uResults[i].isCreated()) {
						string resMessage='Project Successfully Updated.';
                        responseList.add(new ResponseWrapper('Success',200,resMessage, toUpsertDataList[i].OracleProjectId__c,toUpsertDataList[i].id,toUpsertDataList[i].Operating_Unit__c));
					} else {                        
                        string resMessage=uResults[i].getErrors().toString();
                        responseList.add(new ResponseWrapper('Failure5',400,resMessage, toUpsertDataList[i].OracleProjectId__c,uResults[i].getId(),''));
                    }
                }
            }
            System.debug('responseList>>'+responseList);
            LogList.add(Logger.createIntegrationLog('INTEGRATION', recievedPaylaod, JSON.serialize(responseList),'Integration Inbound', null,  'BankMastersAPI', 'createBankMaster','Success', false));
		
		//} catch(Exception ex) {
			// system.debug('ex>>'+ex.getmessage());
         //   string resMessage=ex.getmessage();
          //  responseList.add( new ResponseWrapper('Failure',400,resMessage,'','',''));
          //  LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
       // } finally {
            system.debug('LogList>>'+LogList);
            insert LogList;
			system.debug('final responseList >>'+responseList);
            res.addHeader('Content-Type', 'application/json');
            res.responseBody = Blob.valueOf(JSON.serialize(responseList));
        //}
	}
    
    // Custom Exception class
    global class MissingParameterException extends Exception {}

    public static Set<String> convertSetIdToListString(Set<Id> setID){
        return (Set<String>)JSON.deserialize(JSON.serialize(setID), Set<String>.class);
    }
	
    global class RequestBodyData {
		global String SalesforceProjectId;
		global String OracleProjectId;
		global String projectEndDate;
        global String projectStartDate;
        global String propertyStatus;
        global String projectCode;
        global String projectNameArabic;
        global String projectName;
        global String sfbuid;
        global String businessUnitId;
        global String businessUnit;
        global String legalEntityId;
        global String legalEntity;
    }
    
    global class ResponseWrapper {
        global String SalesforceProjectId;
        global String sfBuId;
        global String status;
        global integer statusCode;
        global String message;
        global String OracleProjectId;

        global ResponseWrapper() {}
        
        global ResponseWrapper(String status,Integer statusCode,String message,String OracleProjectId,String SFID,String sfBuId) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.OracleProjectId = OracleProjectId;
            this.SalesforceProjectId = SFID;
            this.sfBuId = sfBuId;
        }

    }

    }


/*


	{
	  "SalesforceProjectId": "",
	  "OracleProjectId": "test22",
	  "projectEndDate": "2027-12-07T00:00:00.000+00:00",
	  "projectStartDate": "2021-12-07T00:00:00.000+00:00",
	  
	  "flagForJVUnits": false,
	  "propertyStatus": "Ready",
	  "projectCode": "712241212",
	  "projectNameArabic": "",
	  "projectName": "ABCDEFGHIJK",
	  
	  "sfbuid": "a0dD700000EdZ9uIAF",
	  "businessUnitId": "300000004671244",
	  "businessUnit": "Samana International Real Estate Development LLC",
	  "legalEntityId": "300000004628426",
	  "legalEntity": "Samana International Real Estate Development LLC"
	  
	  
	}
	
	*/