@RestResource(urlMapping='/SyncReceiptMethod/*')
global with sharing class SyncReceiptMethod {

    @HttpPost
    global static List<ResponseWrapper> createReceiptMethod() {
        List<Receipt_Method__c> receiptMethodListToInsert=new List<Receipt_Method__c>();
        List<ResponseWrapper> returnResponse = new List<ResponseWrapper>();
        try{
            RestRequest req = RestContext.request;
            List<ReceiptMethodData> requestData = (List<ReceiptMethodData>) JSON.deserialize(req.requestBody.toString(),List<ReceiptMethodData>.class);
            System.debug('requestData ::::: '+ requestData);
            for(ReceiptMethodData methodRec : requestData){
                ResponseWrapper objResponseWrapper = new ResponseWrapper();
                if(methodRec.receiptMethodId == NULL || methodRec.receiptMethodId == ''){
                    objResponseWrapper.status = 'Failure';
                    objResponseWrapper.statusCode = '400';
                    objResponseWrapper.errorMessage = 'Receipt Method Id cannot be blank, please try again with correct details.';
                    objResponseWrapper.receiptMethodId = '';
                    objResponseWrapper.salesforceReceiptMethodId = '';
                    returnResponse.add(objResponseWrapper);
                }else if(methodRec.operatingUnit == NULL || methodRec.operatingUnit == ''){
                    objResponseWrapper.status = 'Failure';
                    objResponseWrapper.statusCode = '400';
                    objResponseWrapper.errorMessage = 'Operating unit cannot be blank, please try again with correct details.';
                    objResponseWrapper.receiptMethodId = methodRec.receiptMethodId ;
                    objResponseWrapper.salesforceReceiptMethodId = '';
                    returnResponse.add(objResponseWrapper);
                }
                else {
                    List<Operating_Units__c> operatingList = [Select Id, Name from Operating_Units__c where Name =:methodRec.operatingUnit];
                    if(operatingList.size() == 0){
                        objResponseWrapper.status = 'Failure';
                        objResponseWrapper.statusCode = '400';
                        objResponseWrapper.errorMessage = 'Operating unit cannot be found in SF, please try again with correct details.';
                        objResponseWrapper.receiptMethodId = methodRec.receiptMethodId;
                    	objResponseWrapper.salesforceReceiptMethodId = '';
                        returnResponse.add(objResponseWrapper);
                    }
                    else{
                        Receipt_Method__c receiptMethodRecord = new Receipt_Method__c();
                        receiptMethodRecord.Name__c = methodRec.name;
                        receiptMethodRecord.Receipt_Method_ID__c = methodRec.receiptMethodId;
                       // receiptMethodRecord.Operating_Unit__c =  operatingList[0].Id;
                        receiptMethodListToInsert.add(receiptMethodRecord);
                    }
                }
            }

            if(receiptMethodListToInsert.size() > 0) {                    
                //upsert receiptMethodListToInsert Receipt_Method_ID__c;
                //Map<Id, List<Database.Error>> errors = new Map<Id, List<Database.Error>>();
                List<Database.UpsertResult> srs  = Database.upsert(receiptMethodListToInsert, Receipt_Method__c.Receipt_Method_ID__c,false);
                for(Integer i = 0; i < srs.size(); i++){
                    if(!srs[i].isSuccess()){
                        //errors.put(receiptMethodListToInsert[i].Receipt_Method_ID__c , srs[i].getErrors());
                        ResponseWrapper objResponseWrapper = new ResponseWrapper();                           
                        objResponseWrapper.status = 'Failure';
                        objResponseWrapper.statusCode = '400';
                        objResponseWrapper.errorMessage= srs[i].getErrors().toString();
                        objResponseWrapper.receiptMethodId = receiptMethodListToInsert[i].Receipt_Method_ID__c;
                    	objResponseWrapper.salesforceReceiptMethodId = '';
                        returnResponse.add(objResponseWrapper);
                    }else{
                        ResponseWrapper objResponseWrapper = new ResponseWrapper();                           
                        objResponseWrapper.status = 'Success';
                        objResponseWrapper.statusCode = '200';
                        objResponseWrapper.errorMessage= 'Receipt Method Created/Modified Successfully';
                        objResponseWrapper.receiptMethodId = receiptMethodListToInsert[i].Receipt_Method_ID__c;
                    	objResponseWrapper.salesforceReceiptMethodId = receiptMethodListToInsert[i].Id;
                        returnResponse.add(objResponseWrapper);
                    }  
                }
                
            }
        } catch(Exception ex) {
            system.debug('line no '+ex.getlinenumber());
            ResponseWrapper objResponseWrapper = new ResponseWrapper();
            objResponseWrapper.status = 'Failure';
            objResponseWrapper.statusCode = '400';
            objResponseWrapper.errorMessage = ex.getmessage();
            returnResponse.add(objResponseWrapper);
            return returnResponse;
        }
        return returnResponse;
    }

    global class ReceiptMethodData {
        global String name;
        global String receiptMethodId;
        global String operatingUnit;

        global ReceiptMethodData() {
            this.name = '';
            this.receiptMethodId = '';
            this.operatingUnit = '';
        }
    }

    global class ResponseWrapper {
        global String status;
        global String statusCode;
        global String errorMessage;
        global String receiptMethodId;
        global String salesforceReceiptMethodId;

        global ResponseWrapper() {
            this.status = '';
            this.statusCode = '';
            this.errorMessage = '';
            this.receiptMethodId = '';
            this.salesforceReceiptMethodId = '';
        }
    }
}