@RestResource(urlMapping='/syncTransactionType/')
global without sharing class TransactionTypeAPI {

    @HttpPost
    global static void syncTransactionType() {
        List<Exception__c> LogList= new List<Exception__c>();
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
        List<Transaction_Type__c> toUpsertDataList = new List<Transaction_Type__c>();   
        
       try {

            List<RequestBodyData> requestDataList = (List<RequestBodyData>) JSON.deserialize(req.requestBody.toString(), List<RequestBodyData>.class);
            System.debug('requestDataList >> '+ requestDataList);
            string recievedPaylaod = req.requestBody.toString();
            if(!requestDataList.isEmpty()) {
                
                List <String> SFIDLst = new List<String>();
                Map<String,String> SfidOridMap = new Map<String,String>();

                List <String> orProjectCodeIDLst = new List<String>();
                Map<String,ID> orProjectCodeSfCodeMap = new Map<String,ID>();
                
                for(RequestBodyData bodyData : requestDataList){
                    
                    if(!String.isBlank(bodyData.SFID)) {
                        SFIDLst.add(bodyData.SFID);
                    }  

                    if(!String.isBlank(bodyData.OracleProjectId)) {
                        orProjectCodeIDLst.add(bodyData.OracleProjectId);
                    }
                }

                if(!SFIDLst.isEmpty()) {
                    for(Transaction_Type__c p: [SELECT Id, Name,Transaction_Type_ID__c FROM Transaction_Type__c WHERE id =:SFIDLst]){
                        SfidOridMap.put(p.id,p.Transaction_Type_ID__c);
                    }
                }
                
                if(!orProjectCodeIDLst.isEmpty()) {
                    List<Project__c> SFProjectLst = [SELECT Id, Name,OracleProjectId__c FROM Project__c WHERE OracleProjectId__c =:orProjectCodeIDLst];
                    for(Project__c p: SFProjectLst){
                        orProjectCodeSfCodeMap.put(p.OracleProjectId__c,p.id);
                    }
                }
                System.debug('orProjectCodeSfCodeMap >> '+ orProjectCodeSfCodeMap);
                

                Boolean FusionUniqueIdMissingFlag = true;
                for(RequestBodyData bodyData :requestDataList){
                    Transaction_Type__c newobj = new Transaction_Type__c();
                    ResponseWrapper resp;

                    if (String.isBlank(bodyData.TransactionTypeID) || String.isBlank(bodyData.OracleProjectId) || String.isBlank(bodyData.OracleTransactionTypeName)) {
                        if(FusionUniqueIdMissingFlag){
                            String errorMessage = 'Records with No TransactionTypeID OR OracleProjectId or OracleTransactionTypeName will not be synced in saleforce';
                            resp = new ResponseWrapper('Failure', 400, errorMessage,'','');
                            responseList.add(resp);
                            FusionUniqueIdMissingFlag = false;
                        }

                    }    
                    else {  

                        if(!String.isBlank(bodyData.SFID)){
                            if (!SfidOridMap.keySet().contains(bodyData.SFID)) {
                                string errorMessage='Provided SFID do not exist in Salesforce.';
                                resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.TransactionTypeID,bodyData.SFID);
                                responseList.add(resp);
                                continue;
                            }
                            else if (SfidOridMap.get(bodyData.SFID) != bodyData.TransactionTypeID) {
                                string errorMessage='Provided SFID and TransactionTypeID do not Match in Salesforce.';
                                resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.TransactionTypeID,bodyData.SFID);
                                responseList.add(resp);
                                continue;
                            }else{
                                newobj.id = bodyData.SFID;
                            }
                        }
                         
                        if(!String.isBlank(bodyData.OracleProjectId)){
                                if (!orProjectCodeSfCodeMap.keySet().contains(bodyData.OracleProjectId)) {
                                    string errorMessage='Provided OracleProjectId do not exist in Salesforce.';
                                    resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.TransactionTypeID,'');
                                    responseList.add(resp);
                                    continue;
                                }else{
                                    newobj.Project__c= orProjectCodeSfCodeMap.get(bodyData.OracleProjectId);
                                }
                        }
                        newobj.AR_Transaction_Type_Name__c =bodyData.TransactionTypeName;
                        newobj.Transaction_Type_ID__c = bodyData.TransactionTypeID;
                        newobj.TaxClassification__c = bodyData.TaxClassification;
                        newobj.Transaction_Type_Description__c = bodyData.TransactionTypeDescription;
                        newobj.Transaction_Category__c = bodyData.TransactionCategory;
                        newobj.Oracle_Transaction_Type_Name__c = bodyData.OracleTransactionTypeName; 
                        //newobj.SF_Transaction_Type_Name__c = bodyData.OracleTransactionTypeName;
                        //Changes for trimming value for description value 
                        if(String.isNotBlank(bodyData.TransactionTypeDescription)){
                            List<String> parts = bodyData.TransactionTypeDescription.split('-', 3);
                            
                            if(parts.size() == 3){
                                newobj.SF_Transaction_Type_Name__c = parts[2].trim();
                            } else {
                                newobj.SF_Transaction_Type_Name__c = bodyData.TransactionTypeDescription;
                            }
                        }                       
                        
                        
                        newobj.EffectiveStartdate__c = String.isNotBlank(bodyData.EffectiveStartdate) ? Date.valueOf(bodyData.EffectiveStartdate) : null;//date.parse(bodyData.EffectiveStartdate); //dd/mm/yyyy
                        newobj.EffectiveEndDate__c = String.isNotBlank(bodyData.EffectiveEndDate) ? Date.valueOf(bodyData.EffectiveEndDate) : null;//date.parse(bodyData.EffectiveEndDate); //dd/mm/yyyy
                        
                        toUpsertDataList.add(newobj);
                    }
                }
            }else{
                string errorMessage='Request with Blank Body';
                ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage,'','');
                responseList.add(resp);
            }
            
            if(toUpsertDataList!=null && toUpsertDataList.size()>0){
                
              //  List<Database.upsertResult> uResults = Database.upsert(toUpsertDataList,Transaction_Type__c.Transaction_Type_ID__c,false);
                List<Database.upsertResult> uResults = Database.upsert(toUpsertDataList,false);
                
                for(Integer i = 0; i < uResults.size(); i++){
                    if(uResults[i].isSuccess() && uResults[i].isCreated()){
                        string resMessage='Transaction Successfully Created.';
                        responseList.add(new ResponseWrapper('Success',200,resMessage, toUpsertDataList[i].Transaction_Type_ID__c,toUpsertDataList[i].id));
                    } else if(uResults[i].isSuccess() && !uResults[i].isCreated()) {
                        string resMessage='Transaction Successfully Updated.';
                        responseList.add(new ResponseWrapper('Success',200,resMessage, toUpsertDataList[i].Transaction_Type_ID__c,toUpsertDataList[i].id));
                    } else {                        
                        string resMessage=uResults[i].getErrors().toString();
                        responseList.add(new ResponseWrapper('Failure',400,resMessage, toUpsertDataList[i].Transaction_Type_ID__c,uResults[i].getId()));
                    }
                }
            }
            System.debug('responseList>>'+responseList);
            LogList.add(Logger.createIntegrationLog('INTEGRATION', recievedPaylaod, JSON.serialize(responseList),'Integration Inbound', null,  'TransactionTypeAPI', 'syncTransactionType','Success', false));
        
        } catch(Exception ex) {
             system.debug('ex>>'+ex.getmessage());
            string resMessage=ex.getmessage();
            responseList.add( new ResponseWrapper('Failure',400,resMessage,'',''));
            LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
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

    public static Set<String> convertSetIdToListString(Set<Id> setID){
        return (Set<String>)JSON.deserialize(JSON.serialize(setID), Set<String>.class);
    }

    global class RequestBodyData {
        global String SFID;
        global String OracleProjectId;
        global String TransactionTypeName;
        global String TransactionTypeID;
        global String EffectiveStartdate;
        global String EffectiveEndDate;
        global String TaxClassification;
        global String TransactionTypeDescription;
        global String TransactionCategory;
        global String OracleTransactionTypeName;
    }
    
    global class ResponseWrapper {
        global String status; 
        global integer statusCode;
        global String message;
        global String TransactionTypeID;
        global String SFID;

        global ResponseWrapper() {}
        
        global ResponseWrapper(String status,Integer statusCode,String message,String TransactionTypeID,String SFID) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.TransactionTypeID = TransactionTypeID;
            this.SFID = SFID;
        }

    }

}