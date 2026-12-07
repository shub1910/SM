@RestResource(urlMapping='/syncCurrencyExchangeRate/')
global without sharing class CurrencyExchangeRateAPI {

    @HttpPost
    global static void SyncCurrencyExchangeRate() {
        List<Exception__c> LogList= new List<Exception__c>();
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
        List<Currency_Conversion_Rate__c> toUpsertDataList = new List<Currency_Conversion_Rate__c>();   
        
       try {

            List<RequestBodyData> requestDataList = (List<RequestBodyData>) JSON.deserialize(req.requestBody.toString(), List<RequestBodyData>.class);
            System.debug('requestDataList >> '+ requestDataList);
            string recievedPaylaod = req.requestBody.toString();
            if(!requestDataList.isEmpty()) {

                //Boolean FusionUniqueIdMissingFlag = true;
                for(RequestBodyData bodyData :requestDataList){
                    Currency_Conversion_Rate__c newobj = new Currency_Conversion_Rate__c();
                    ResponseWrapper resp;

                    if (String.isBlank(bodyData.FromCurrency) || String.isBlank(bodyData.ToCurrency) || String.isBlank(bodyData.Rate) || String.isBlank(bodyData.RateDate) || String.isBlank(bodyData.RateType)) {
               
                            String errorMessage = 'Records with No FromCurrency OR ToCurrency OR Rate OR RateDate OR RateType will not be synced in saleforce';
                            resp = new ResponseWrapper('Failure', 400, errorMessage, '', '','');
                            responseList.add(resp);
               
                    }else {                       //FromCurrency ToCurrency Rate RateDate RateType      
                        newobj.From_Currency__c = bodyData.FromCurrency;
                        newobj.To_Currency__c = bodyData.ToCurrency;
                        newobj.Rate__c = Decimal.valueOf(bodyData.Rate);
                        newobj.Rate_Date__c = String.isNotBlank(bodyData.RateDate) ? Date.valueOf(bodyData.RateDate) : null;
                        newobj.Rate_Type__c = bodyData.RateType;
                        newobj.Oracle_Reference_Id__c = bodyData.ReferenceId;
                        toUpsertDataList.add(newobj);
                    }
                }
            }else{
                string errorMessage = 'Request has blank body';
                ResponseWrapper resp = new ResponseWrapper('Failure', 400, errorMessage, '', '','');
                responseList.add(resp);
            }
            
            if(toUpsertDataList != null && toUpsertDataList.size() > 0){
                
                List<Database.upsertResult> uResults = Database.upsert(toUpsertDataList,false);
                for(Integer i = 0; i < uResults.size(); i++){
                    
                    if(uResults[i].isSuccess() && uResults[i].isCreated()){
                        string resMessage ='Currecy Exchange Rate Successfully Created.';
                        responseList.add(new ResponseWrapper('Success', 200, resMessage, toUpsertDataList[i].From_Currency__c+' - '+toUpsertDataList[i].Rate_Date__c, toUpsertDataList[i].id,toUpsertDataList[i].Oracle_Reference_Id__c));
                    } else if(uResults[i].isSuccess() && !uResults[i].isCreated()) {
                        string resMessage = 'Currecy Exchange Rate Successfully Updated.';
                        responseList.add(new ResponseWrapper('Success', 200, resMessage, toUpsertDataList[i].From_Currency__c+' - '+toUpsertDataList[i].Rate_Date__c, toUpsertDataList[i].id,toUpsertDataList[i].Oracle_Reference_Id__c));
                    } else {                        
                        string resMessage = uResults[i].getErrors().toString();
                        responseList.add(new ResponseWrapper('Failure', 400, resMessage, toUpsertDataList[i].From_Currency__c+' - '+toUpsertDataList[i].Rate_Date__c, uResults[i].getId(),toUpsertDataList[i].Oracle_Reference_Id__c));
                    }
                }
            }
            System.debug('responseList>>'+responseList);
            LogList.add(Logger.createIntegrationLog('INTEGRATION', recievedPaylaod, JSON.serialize(responseList),'Integration Inbound', null,  'CurrencyExchangeRateAPI', 'SyncCurrencyExchangeRate','Success', false));
        
        } catch(Exception ex) {
             system.debug('ex >> '+ex.getmessage());
            string resMessage = ex.getmessage();
            responseList.add( new ResponseWrapper('Failure', 400, resMessage, '', '',''));
            LogList.add(Logger.createExceptionLog('Exception', ex, 'Integration Exception', null));
        } finally {
            system.debug('LogList>>'+LogList);
            insert LogList;
            system.debug('final responseList >>'+responseList);
            res.addHeader('Content-Type', 'application/json');
            res.responseBody = Blob.valueOf(JSON.serialize(responseList));
        }
    }
    
    global class RequestBodyData {
        global String SFID;
        global String FromCurrency;
        global String ToCurrency;
        global String Rate;
        global String RateDate;
        global String RateType;
        global String ReferenceId;
    }
    
    global class ResponseWrapper {
        global String status;
        global integer statusCode;
        global String message;
        global String FromCurrencyAndDate;
        global String SFID;
        global String ReferenceId;

        global ResponseWrapper() {}
        
        global ResponseWrapper(String status, Integer statusCode, String message, String FromCurrencyAndDate, String SFID,String ReferenceId) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.FromCurrencyAndDate = FromCurrencyAndDate;
            this.SFID = SFID;
            this.ReferenceId = ReferenceId;
        }

    }

}