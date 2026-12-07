@RestResource(urlMapping='/syncReceiptMethod/')
global without sharing class ReceiptMethodAPI {
    
    @HttpPost
    global static void syncReceiptMethod() {
        List<Exception__c> LogList= new List<Exception__c>();
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
        List<Receipt_Method__c> toUpsertDataList = new List<Receipt_Method__c>();   
        
        try {
            
            List<RequestBodyData> requestDataList = (List<RequestBodyData>) JSON.deserialize(req.requestBody.toString(), List<RequestBodyData>.class);
            System.debug('requestDataList >> '+ requestDataList);
            string recievedPaylaod = req.requestBody.toString();
            if(!requestDataList.isEmpty()) {
                
                List <String> SFIDLst = new List<String>();
                Map<String,String> SfidOridMap = new Map<String,String>();

                List <String> orBankAccountIDLst = new List<String>();
                List <String> orProjectCodeIDLst = new List<String>();
                List <String> orBusinessUnitNameLst = new List<String>();
                
                Map<String,ID> orBankAccountSfBkAcctMap = new Map<String,ID>();
                Map<String,ID> orProjectCodeSfCodeMap = new Map<String,ID>();
                Map<String,ID> orBusinessUnitSfCodeMap = new Map<String,ID>();
                
                for(RequestBodyData bodyData : requestDataList){
                    
                    if(!String.isBlank(bodyData.SFID)) {
                        SFIDLst.add(bodyData.SFID);
                    }  
                    if(!String.isBlank(bodyData.BankAccountNumber)) {
                        orBankAccountIDLst.add(bodyData.BankAccountNumber);
                    }                     
                    if(!String.isBlank(bodyData.OracleProjectId)) {
                        orProjectCodeIDLst.add(bodyData.OracleProjectId);
                    }                     
                    if(!String.isBlank(bodyData.BusinessUnit)) {
                        orBusinessUnitNameLst.add(bodyData.BusinessUnit);
                    }                   
                }
                
                if(!SFIDLst.isEmpty()) {
                    for(Receipt_Method__c p: [SELECT Id, Name,Receipt_Method_ID__c FROM Receipt_Method__c WHERE id =:SFIDLst]){
                        SfidOridMap.put(p.id,p.Receipt_Method_ID__c);
                    }
                }
                if(!orProjectCodeIDLst.isEmpty()) {
                    for(Project__c p: [SELECT Id, Name,OracleProjectId__c FROM Project__c WHERE OracleProjectId__c =:orProjectCodeIDLst]){
                        orProjectCodeSfCodeMap.put(p.OracleProjectId__c,p.id);
                    }
                }
                System.debug('orProjectCodeSfCodeMap >> '+ orProjectCodeSfCodeMap);
                
                if(!orBankAccountIDLst.isEmpty()) {
                    for(Bank_Master__c bm: [SELECT Id, Name,Account__c,FusionBankAccountID__c FROM Bank_Master__c WHERE Account__c =:orBankAccountIDLst]){
                        orBankAccountSfBkAcctMap.put(bm.Account__c,bm.id);
                    }
                }
                System.debug('orBankAccountSfBkAcctMap >> '+ orBankAccountSfBkAcctMap);
                
                if(!orBusinessUnitNameLst.isEmpty()) {
                    for(Operating_Units__c ou: [SELECT Id, Name FROM Operating_Units__c WHERE name =:orBusinessUnitNameLst]){
                        orBusinessUnitSfCodeMap.put(ou.name,ou.id);
                    }
                }
                System.debug('orBusinessUnitSfCodeMap >> '+ orBusinessUnitSfCodeMap);
                
                
                Boolean FusionUniqueIdMissingFlag = true;
                for(RequestBodyData bodyData :requestDataList){
                    Receipt_Method__c newobj = new Receipt_Method__c();
                    ResponseWrapper resp;
                    /*
                    if (String.isBlank(bodyData.ReceiptMethodID)  || String.isBlank(bodyData.OracleProjectId)) {
                        if(FusionUniqueIdMissingFlag){
                            String errorMessage = 'Records with No ReceiptMethodID OR OracleProjectId will not be synced in saleforce';
                            resp = new ResponseWrapper('Failure', 400, errorMessage,'','');
                            responseList.add(resp);
                            FusionUniqueIdMissingFlag = false;
                        }
                        
                    }    
                    else   
                        */
                        { 
                        if(String.isBlank(bodyData.ReceiptMethodID)){
                            String errorMessage = 'Records with No ReceiptMethodID will not be synced in saleforce';
                            resp = new ResponseWrapper('Failure', 400, errorMessage,'','');
                            responseList.add(resp);
                            continue;
                        }
                          
                        if(!String.isBlank(bodyData.SFID)){
                            if (!SfidOridMap.keySet().contains(bodyData.SFID)) {
                                string errorMessage='Provided SFID do not exist in Salesforce.';
                                resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.ReceiptMethodID,bodyData.SFID);
                                responseList.add(resp);
                                continue;
                            }
                            else if (SfidOridMap.get(bodyData.SFID) != bodyData.ReceiptMethodID) {
                                string errorMessage='Provided SFID and ReceiptMethodID do not Match in Salesforce.';
                                resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.ReceiptMethodID,bodyData.SFID);
                                responseList.add(resp);
                                continue;
                            }else{
                                newobj.id = bodyData.SFID;
                            }
                        }
                        if(!String.isBlank(bodyData.OracleProjectId)){
                            if (!orProjectCodeSfCodeMap.keySet().contains(bodyData.OracleProjectId)) {
                                string errorMessage='Provided OracleProjectId do not exist in Salesforce.';
                                resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.ReceiptMethodID,'');
                                responseList.add(resp);
                                continue;
                            }else{
                                newobj.Project__c= orProjectCodeSfCodeMap.get(bodyData.OracleProjectId);
                                newobj.ProjectCodeOracleID__c= bodyData.OracleProjectId;
                            }
                        }
                        if(!String.isBlank(bodyData.BankAccountNumber) && orBankAccountSfBkAcctMap.keySet().contains(bodyData.BankAccountNumber)){
                            /*if (!orBankAccountSfBkAcctMap.keySet().contains(bodyData.BankAccountNumber)) {
                                string errorMessage='Provided BankAccountNumber do not exist in Salesforce.';
                                resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.ReceiptMethodID,'');
                                responseList.add(resp);
                                continue;
                            }else
                            */
                            {
                                newobj.BankAccount__c= orBankAccountSfBkAcctMap.get(bodyData.BankAccountNumber);
                                newobj.BankAccountNumber__c  = bodyData.BankAccountNumber;
                            }
                        }
                        else{
                            newobj.BankAccount__c= null;
                            newobj.BankAccountNumber__c  = bodyData.BankAccountNumber;
                        }
                        
                        if(!String.isBlank(bodyData.BusinessUnit)){
                            if (!orBusinessUnitSfCodeMap.keySet().contains(bodyData.BusinessUnit)) {
                                string errorMessage='Provided BusinessUnit do not exist in Salesforce.';
                                resp = new ResponseWrapper('Failure',400,errorMessage, bodyData.ReceiptMethodID,'');
                                responseList.add(resp);
                                continue;
                            }else{
                                newobj.Business_Unit__c= orBusinessUnitSfCodeMap.get(bodyData.BusinessUnit);
                            }
                        }else{
                            newobj.Business_Unit__c=null;
                        }
                        
                        
                        newobj.Receipt_Method_ID__c = bodyData.ReceiptMethodID;
                        newobj.Name = bodyData.ReceiptMethodName;
                        newobj.Mode_Of_Payment__c = bodyData.PaymentMode;
                                                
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
                
               // List<Database.upsertResult> uResults = Database.upsert(toUpsertDataList,Receipt_Method__c.Receipt_Method_ID__c,false);
                List<Database.upsertResult> uResults = Database.upsert(toUpsertDataList,false);
                
                for(Integer i = 0; i < uResults.size(); i++){
                    if(uResults[i].isSuccess() && uResults[i].isCreated()){
                        string resMessage='Receipt Method Successfully Created.';
                        responseList.add(new ResponseWrapper('Success',200,resMessage, toUpsertDataList[i].Receipt_Method_ID__c,toUpsertDataList[i].id));
                    } else if(uResults[i].isSuccess() && !uResults[i].isCreated()) {
                        string resMessage='Receipt Method Successfully Updated.';
                        responseList.add(new ResponseWrapper('Success',200,resMessage, toUpsertDataList[i].Receipt_Method_ID__c,toUpsertDataList[i].id));
                    } else {                        
                        string resMessage=uResults[i].getErrors().toString();
                        responseList.add(new ResponseWrapper('Failure',400,resMessage, toUpsertDataList[i].Receipt_Method_ID__c,uResults[i].getId()));
                    }
                }
            }
            System.debug('responseList>>'+responseList);
            LogList.add(Logger.createIntegrationLog('INTEGRATION', recievedPaylaod, JSON.serialize(responseList),'Integration Inbound', null,  'ReceiptMethodAPI', 'syncReceiptMethod','Success', false));
            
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
        global String ReceiptMethodID;
        global String ReceiptMethodName;
        global String BankAccountNumber;
        global String PaymentMode;
        global String OracleProjectId;
        global String BusinessUnit;
        global String EffectiveStartdate;
        global String EffectiveEndDate;

    }
    
    global class ResponseWrapper {
        global String status;
        global integer statusCode;
        global String message;
        global String ReceiptMethodID;
        global String SFID;
        
        global ResponseWrapper() {}
        
        global ResponseWrapper(String status,Integer statusCode,String message,String ReceiptMethodID,String SFID) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.ReceiptMethodID = ReceiptMethodID;
            this.SFID = SFID;
        }
        
    }
    
}