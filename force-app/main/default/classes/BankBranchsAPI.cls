@RestResource(urlMapping='/syncBankBranch/')
global class BankBranchsAPI {
    @HttpPost
    global static void createBankBranch() {
        List<Exception__c> LogList= new List<Exception__c>();
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        string recievedPaylaod;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
        List<BankBranch__c> toUpsertDataList = new List<BankBranch__c>();
        Map<String,BankBranch__c> branchCodesMap = new Map<String,BankBranch__c>();

        try {
            List<RequestBodyData> requestDataList = (List<RequestBodyData>) JSON.deserialize(req.requestBody.toString(), List<RequestBodyData>.class);
            System.debug('requestDataList >> '+ requestDataList);
            recievedPaylaod = req.requestBody.toString();
            if(!requestDataList.isEmpty()) {

                List <String> SFIDLst = new List<String>();
                Map<String,String> SfidOridMap = new Map<String,String>();
                Set<String> branchCodes = new Set<String>();
                for(RequestBodyData bodyData : requestDataList){
                    if(!String.isBlank(bodyData.SFBranchID)) {
                        SFIDLst.add(bodyData.SFBranchID);
                    }
                }
                if(!SFIDLst.isEmpty()) {
                    for(BankBranch__c p: [SELECT Id, Name,FusionBranchID__c FROM BankBranch__c WHERE id =:SFIDLst]){
                        SfidOridMap.put(p.id,p.FusionBranchID__c);
                    }
                }
               //-----------------------
                Boolean FusionUniqueIdMissingFlag = true;
                for(RequestBodyData bodyData :requestDataList){
                    BankBranch__c newBankBranch = new BankBranch__c();
                    ResponseWrapper resp;

                    if (String.isBlank(bodyData.FusionBranchID)) {
                        if(FusionUniqueIdMissingFlag){
                            //String errorMessage = 'Fusion id is missing for the Branch';
                            String errorMessage = 'Records with No FusionBankAccountID will not be synced in saleforce';
                            resp = new ResponseWrapper('Failure', 400, errorMessage, bodyData.FusionBranchID,'');
                            responseList.add(resp);
                            FusionUniqueIdMissingFlag = false;
                        }
                    } else {
                        if(!String.isBlank(bodyData.SFBranchID)){
                            if (!SfidOridMap.keySet().contains(bodyData.SFBranchID)) {
                                string errorMessage='Provided SFBranchID do not exist in Salesforce.';
                                resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.FusionBranchID,bodyData.SFBranchID);
                                responseList.add(resp);
                                continue;
                            }
                            else if (SfidOridMap.get(bodyData.SFBranchID) != bodyData.FusionBranchID) {
                                string errorMessage='Provided SFBranchID and FusionBranchID do not Match in Salesforce.';
                                resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.FusionBranchID,bodyData.SFBranchID);
                                responseList.add(resp);
                                continue;
                            }else{
                                newBankBranch.id = bodyData.SFBranchID;
                            }
                        }

                        if (String.isBlank(bodyData.bankName) || String.isBlank(bodyData.branchName)|| String.isBlank(bodyData.branchCode)) {
                            string errorMessage='Bank Name and branch Name and branch Code are required.';
                            resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.FusionBranchID,'');
                            responseList.add(resp);
                            continue;
                        }
                        newBankBranch.BankName__c = bodyData.bankName;
                        newBankBranch.FusionBanknameID__c = bodyData.FusionBanknameID;
                        newBankBranch.Country__c = bodyData.Country;
                        newBankBranch.BranchName__c = bodyData.branchName;
                        if((bodyData.branchName).length()>80)
                            newBankBranch.name= (bodyData.branchName).subString(0,79);
                        else
                            newBankBranch.name= bodyData.branchName;
                        newBankBranch.FusionBranchID__c = bodyData.FusionBranchID;
                        newBankBranch.BranchCode__c = bodyData.branchCode;
                        newBankBranch.Swift_Code__c = bodyData.swiftCode;
                        toUpsertDataList.add(newBankBranch);
                    }
                }
            } else {
                string errorMessage='Request with Blank Body';
                ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage,'','');
                responseList.add(resp);
            }

            if(toUpsertDataList!=null && toUpsertDataList.size()>0){

				//List<Database.upsertResult> uResults = Database.upsert(toUpsertDataList,BankBranch__c.FusionBranchID__c,false);
				List<Database.upsertResult> uResults = Database.upsert(toUpsertDataList,false);

                for(Integer i = 0; i < uResults.size(); i++){
                    if(uResults[i].isSuccess() && uResults[i].isCreated()){
						string resMessage='Bank Branch Successfully Created.';
						responseList.add(new ResponseWrapper('Success',200,resMessage, toUpsertDataList[i].FusionBranchID__c,toUpsertDataList[i].id));
                    } else if(uResults[i].isSuccess() && !uResults[i].isCreated()) {
						string resMessage='Bank Branch Successfully Updated.';
                        responseList.add(new ResponseWrapper('Success',200,resMessage, toUpsertDataList[i].FusionBranchID__c,toUpsertDataList[i].id));
					} else {
                        string resMessage=uResults[i].getErrors().toString();
                        responseList.add(new ResponseWrapper('Failure',400,resMessage, toUpsertDataList[i].FusionBranchID__c,uResults[i].getId()));
                    }
                }
            }
            System.debug('responseList>>'+responseList);
            LogList.add(Logger.createIntegrationLog('INTEGRATION', recievedPaylaod, JSON.serialize(responseList),'Integration Inbound', null,  'BankBranchsAPI', 'createBankBranch','Success', false));


		} catch(Exception ex) {
            String resMessage = ex.getmessage();
            responseList.add( new ResponseWrapper('Failure',400,resMessage,'',''));
            LogList.add(Logger.createIntegrationExceptionLog('Exception', ex,'Integration Exception',null,recievedPaylaod,JSON.serialize(responseList)));
        } finally {
            system.debug('LogList>>'+LogList);
            INSERT LogList;
            res.addHeader('Content-Type', 'application/json');
            res.responseBody = Blob.valueOf(JSON.serialize(responseList));
        }
	}

    // Custom Exception class
    global class MissingParameterException extends Exception {}


    global class RequestBodyData {
        global String SFBranchID;
        global String statusCode;
        global String bankName;
        global String FusionBanknameID;
        global String Country;
        global String branchName;
        global String FusionBranchID;
        global String branchCode;
        global String swiftCode;
    }

    global class ResponseWrapper {
        global String status;
        global integer statusCode;
        global String message;
        global String fusionBranchID;
        global String SFID;

        global ResponseWrapper() {

        }

        global ResponseWrapper(String status,Integer statusCode,String message,String FusionBranchID,String SFID) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.FusionBranchID = FusionBranchID;
            this.SFID = SFID;
        }
    }
}