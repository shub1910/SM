/************************************************************************************************************************************************************************************************************************
 * Date             Version     Author              Description       
 * 20-Jun-2025      1.1         Deepak Patil        Added bankName Attribute
 * 24-jun-2025      1.2         Deepak Patil        Added bankAccountName 
 * 
**************************************************************************************************************************************************************************************************************************/

@RestResource(urlMapping='/syncBankAccount/')
global without sharing class BankMastersAPI {

    @HttpPost
    global static void createBankMaster() {
        List<Exception__c> LogList= new List<Exception__c>();
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
        List<Bank_Master__c> toUpsertDataList = new List<Bank_Master__c>();   
        
       try {
            List<RequestBodyData> requestDataList = (List<RequestBodyData>) JSON.deserialize(req.requestBody.toString(), List<RequestBodyData>.class);
            System.debug('requestDataList >> '+ req.requestBody.toString());
            String recievedPaylaod = req.requestBody.toString();

            if(!requestDataList.isEmpty()) {
                
                List <String> SFIDLst = new List<String>();
                Map<String,String> SfidOridMap = new Map<String,String>();

                List <String> orBranchIDLst = new List<String>();
                List <String> orProjectCodeLst = new List<String>();
				
				Map<String,ID> orBranchIdBranchIdMap = new Map<String,ID>();
				Map<String,ID> orBuNameBuIdMap = new Map<String,ID>();
                Map<String,ID> orProjectCodeSfCodeMap = new Map<String,ID>();
                
                for(RequestBodyData bodyData : requestDataList){
                    if(!String.isBlank(bodyData.SFID)) {
                        SFIDLst.add(bodyData.SFID);
                    }  
					if(!String.isBlank(bodyData.FusionBranchID)) {
                        orBranchIDLst.add(bodyData.FusionBranchID);
                    } 
					if(!String.isBlank(bodyData.OracleProjectId)) {
                        orProjectCodeLst.add(bodyData.OracleProjectId);
                    }
                }
				System.debug('orBranchIDLst >> '+ orBranchIDLst);
                System.debug('orProjectCodeLst >> '+ orProjectCodeLst);
                
                if(!SFIDLst.isEmpty()) {
                    for(Bank_Master__c p: [SELECT Id, Name,FusionBankAccountID__c FROM Bank_Master__c WHERE id =:SFIDLst]){
                        SfidOridMap.put(p.id,p.FusionBankAccountID__c);
                    }
                }

				if(!orBranchIDLst.isEmpty()) {
                    List<BankBranch__c> BankBranchLst = [SELECT Id, Name,FusionBranchID__c FROM BankBranch__c WHERE FusionBranchID__c =:orBranchIDLst];
					for(BankBranch__c bb:BankBranchLst){
						orBranchIdBranchIdMap.put(bb.FusionBranchID__c,bb.id);
					}
                }
				System.debug('orBranchIdBranchIdMap >> '+ orBranchIdBranchIdMap);
				
                if(!orProjectCodeLst.isEmpty()) {
					for(Project__c p: [SELECT Id, Name,OracleProjectId__c FROM Project__c WHERE OracleProjectId__c =:orProjectCodeLst]){
						orProjectCodeSfCodeMap.put(p.OracleProjectId__c,p.id);
					}
                }
				System.debug('orProjectCodeSfCodeMap >> '+ orProjectCodeSfCodeMap);
				
				
                Boolean FusionUniqueIdMissingFlag = true;
                for(RequestBodyData bodyData :requestDataList){
                    Bank_Master__c newBankMaster = new Bank_Master__c();
                    ResponseWrapper resp;
                    // COmmented as per discussion with Parita-Deepak for OracleProjectId
                    /*if (String.isBlank(bodyData.FusionBankAccountID) || String.isBlank(bodyData.OracleProjectId)) {
                        if(FusionUniqueIdMissingFlag){
                            String errorMessage = 'Records with No FusionBankAccountID OR OracleProjectId will not be synced in saleforce';
                            resp = new ResponseWrapper('Failure', 400, errorMessage, bodyData.FusionBankAccountID,'');
                            responseList.add(resp);
                            FusionUniqueIdMissingFlag = false;
                        }

                    }*/
                    if (String.isBlank(bodyData.FusionBankAccountID)) {
                        if(FusionUniqueIdMissingFlag){
                            String errorMessage = 'Records with No FusionBankAccountID will not be synced in saleforce';
                            resp = new ResponseWrapper('Failure', 400, errorMessage, bodyData.FusionBankAccountID,'');
                            responseList.add(resp);
                            FusionUniqueIdMissingFlag = false;
                        }
                    } 	 
					else {

                            if(!String.isBlank(bodyData.SFID)){
                                if (!SfidOridMap.keySet().contains(bodyData.SFID)) {
                                    String errorMessage='Provided SFID do not exist in Salesforce.';
                                    resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.FusionBankAccountID,bodyData.SFID);
                                    responseList.add(resp);
                                    continue;
                                }
                                else if (SfidOridMap.get(bodyData.SFID) != bodyData.FusionBankAccountID) {
                                    String errorMessage='Provided SFID and FusionBankAccountID do not Match in Salesforce.';
                                    resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.FusionBankAccountID,bodyData.SFID);
                                    responseList.add(resp);
                                    continue;
                                }else{
                                    newBankMaster.id = bodyData.SFID;
                                }
                            }

							if (!orBranchIdBranchIdMap.keySet().contains(bodyData.FusionBranchID)) {
                                String errorMessage='Provided FusionBranchID do not exist in Salesforce.';
								resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.FusionBankAccountID,'');
								responseList.add(resp);
                                continue;
							}else{
								newBankMaster.Bank_Branch__c = orBranchIdBranchIdMap.get(bodyData.FusionBranchID);
								newBankMaster.FusionBranchID__c = bodyData.FusionBranchID;
							}

							if(!String.isBlank(bodyData.OracleProjectId)){
								if (!orProjectCodeSfCodeMap.keySet().contains(bodyData.OracleProjectId)) {
                                    String errorMessage='Provided OracleProjectId do not exist in Salesforce.';
									resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.FusionBankAccountID,'');
									responseList.add(resp);
                                    continue;
								}else{
									newBankMaster.Project__c= orProjectCodeSfCodeMap.get(bodyData.OracleProjectId);
								}
							}

							newBankMaster.FusionBankAccountID__c = bodyData.FusionBankAccountID;
                        newBankMaster.Account_Name__c = bodyData.accountName;
                        if((bodyData.bankName).length()>80)
                            newBankMaster.name = (bodyData.bankName).subString(0,79); //v1.1 Changes
                            else
                            newBankMaster.Name = bodyData.bankName;  //v1.1 Changes  
                            newBankMAster.Bank_Account_Name__c = bodyData.bankAccountName;   //v1.2 Changes        
							newBankMaster.Account__c = bodyData.AccountNumber;
							newBankMaster.Account_Type__c =bodyData.accountType;
							newBankMaster.Currency__c = bodyData.CurrencyType;
							newBankMaster.IBAN__c = bodyData.iban;
							newBankMaster.Active__c =  ((String)bodyData.active)=='Yes'? true: false;
							newBankMaster.Multicurrency__c = ((String)bodyData.multicurrencyAccount)=='Yes'? true: false;
							newBankMaster.LegalEntity__c = bodyData.LegalEntity;
                            toUpsertDataList.add(newBankMaster);
                    }
                }
            } else {
                String errorMessage='Request with Blank Body';
                ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage,'','');
                responseList.add(resp);
            }
            
            if(toUpsertDataList!=null && toUpsertDataList.size()>0) {  
				List<Database.upsertResult> uResults = Database.upsert(toUpsertDataList,false);
                for(Integer i = 0; i < uResults.size(); i++){
                    if(uResults[i].isSuccess() && uResults[i].isCreated()){
                        String resMessage='Bank Account Successfully Created.';
						responseList.add(new ResponseWrapper('Success',200,resMessage, toUpsertDataList[i].FusionBankAccountID__c,toUpsertDataList[i].id));
                    } else if(uResults[i].isSuccess() && !uResults[i].isCreated()) {
                        String resMessage='Bank Account Successfully Updated.';
                        responseList.add(new ResponseWrapper('Success',200,resMessage, toUpsertDataList[i].FusionBankAccountID__c,toUpsertDataList[i].id));
					} else {                        
                        String resMessage=uResults[i].getErrors().toString();
                        responseList.add(new ResponseWrapper('Failure',400,resMessage, toUpsertDataList[i].FusionBankAccountID__c,uResults[i].getId()));
                    }
                }
            }
            System.debug('responseList>>'+responseList);
            LogList.add(Logger.createIntegrationLog('INTEGRATION', recievedPaylaod, JSON.serialize(responseList),'Integration Inbound', null,  'BankMastersAPI', 'createBankMaster','Success', false));
		
		} catch(Exception ex) {
            String resMessage = ex.getmessage();
            responseList.add( new ResponseWrapper('Failure',400,resMessage,'',''));
            LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
        } finally {
            
            INSERT LogList;
            System.debug('final responseList >>'+responseList);
            res.addHeader('Content-Type', 'application/json');
            res.responseBody = Blob.valueOf(JSON.serialize(responseList));
        }
	}
    
    // Custom Exception class
    global class MissingParameterException extends Exception {}

    public static Set<String> convertSetIdToListString(Set<Id> setID){
        return (Set<String>)JSON.deserialize(JSON.serialize(setID), Set<String>.class);
    }

    global class RequestBodyData {
		global String SFID;
		global String FusionBranchID;
		global String FusionBankAccountID;
        global String accountName;
        global String bankName;
        global String AccountNumber;
        global String CurrencyType;
        global String accountType;
        global String iban;
        global String active;
        global String multicurrencyAccount;
        global String LegalEntity;
        global String OracleProjectId;
        global String bankAccountName;
    }
    
    global class ResponseWrapper {
        global String status;
        global integer statusCode;
        global String message;
        global String FusionBankAccountID;
        global String SFID;

        global ResponseWrapper() {}
        
        global ResponseWrapper(String status,Integer statusCode,String message,String FusionBankAccountID,String SFID) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.FusionBankAccountID = FusionBankAccountID;
            this.SFID = SFID;
        }

    }

}