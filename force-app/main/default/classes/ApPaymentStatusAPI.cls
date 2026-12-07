@RestResource(urlMapping='/CommisionPaymentStatus/')
global without sharing class ApPaymentStatusAPI {

    @HttpPost
    global static void syncCommisionPaymentStatusAPI() {
        System.debug('1requestDataList >> ');
        List<Exception__c> LogList= new List<Exception__c>();
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
        List<Commission_Payment__c> toUpsertDataList = new List<Commission_Payment__c>();   
        System.debug('2requestDataList >> '+req.requestBody.toString());
       try {

            List<RequestBodyData> requestDataList = (List<RequestBodyData>) JSON.deserialize(req.requestBody.toString(), List<RequestBodyData>.class);
            System.debug('requestDataList >> '+ requestDataList);
            string recievedPaylaod = req.requestBody.toString();
            if(!requestDataList.isEmpty()) {
							
				List <String> SFCommisionDetailIdLst = new List<String>();							
                Map<String,ID> orBuNameBuIdMap = new Map<String,ID>();
				
                Boolean FusionUniqueIdMissingFlag = true;
                for(RequestBodyData bodyData :requestDataList){
                    
                    ResponseWrapper resp;


                    if (String.isBlank(bodyData.SFCommisionDetailId)){
                        if(FusionUniqueIdMissingFlag){
                            String errorMessage = 'Records with No SFCommisionDetailId will not be synced in saleforce';
                            resp = new ResponseWrapper('','Failure', 400, errorMessage,'','');
                            responseList.add(resp);
                            FusionUniqueIdMissingFlag = false;
                        }

                    } 	 
					else{  

                        if (bodyData.SFCommisionDetailId instanceof ID) {
                        Commission_Payment__c newobj = new Commission_Payment__c();                         						
						newobj.Commission_Payable__c = (ID)bodyData.SFCommisionDetailId;
						newobj.AmountPaid__c = bodyData.AmountPaid;
						newobj.ModeOfPayment__c = bodyData.ModeOfPayment;
						newobj.OraclePaymentID__c = bodyData.OraclePayableID;
						newobj.Oracle_Remark__c = bodyData.Remark; 
                        newobj.Payment_Status__c = bodyData.Status;
                        newobj.Oracle_Payment_Number__c = bodyData.PaymentNumber;

                        toUpsertDataList.add(newobj);
                        }
                        else{
                            String resMessage1 = 'SFCommisionDetailId is not a SF ID type';
                            responseList.add(new ResponseWrapper(bodyData.SFCommisionDetailId,'Failure',400,resMessage1, '',bodyData.SFCommisionDetailId));
                        }

                    }
                }
            }else{
                string errorMessage='Request with Blank Body';
                ResponseWrapper resp = new ResponseWrapper('','Failure',400,errorMessage,'','');
                responseList.add(resp);
            }
            
            if(toUpsertDataList!=null && toUpsertDataList.size()>0){
				
				List< Database.SaveResult> uResults = Database.insert(toUpsertDataList,false);
                for(Integer i = 0; i < uResults.size(); i++){
                    if(uResults[i].isSuccess() ){
						string resMessage='Commission Payment Payable Successfully Created.';
						responseList.add(new ResponseWrapper(toUpsertDataList[i].Commission_Payable__c,'Success',200,resMessage, toUpsertDataList[i].OraclePaymentID__c,uResults[i].getID()));
                    } else {                        
                       string resMessage=uResults[i].getErrors().toString();
						responseList.add(new ResponseWrapper(toUpsertDataList[i].Commission_Payable__c,'Failure2',400,resMessage, toUpsertDataList[i].OraclePaymentID__c,''));
                    }
                }
				
            }
            System.debug('responseList>>'+responseList);
            LogList.add(Logger.createIntegrationLog('INTEGRATION', recievedPaylaod, JSON.serialize(responseList),'Integration Inbound', null,  'ApPaymentStatusAPI', 'syncCommisionPaymentStatusAPI','Success', false));
		
        
        } catch(Exception ex) {
			 system.debug('ex>>'+ex.getmessage());
            string resMessage=ex.getmessage();
            responseList.add( new ResponseWrapper('','Failure',400,resMessage,'',''));
           LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
        } finally {
            system.debug('LogList>>'+LogList);
			system.debug('final responseList >>'+responseList);
            insert LogList;
            res.addHeader('Content-Type', 'application/json');
            res.responseBody = Blob.valueOf(JSON.serialize(responseList));
        }
	}
    

    global class RequestBodyData { //CommissionPayable__c
        global String PaymentNumber;
		global String SFCommisionDetailId; // CommisionDeatil id 
		global String SFCommisionPayableId; // CommisionPayable id 
		global decimal TotalCommissionAmount;	
		global decimal AmountPaid;	
		global String OraclePayableID;
		global String ModeOfPayment;
		global String Remark;
		global String Status;
    }
    
    global class ResponseWrapper {
        String SFCommisionDetailId;
        String status;
        integer statusCode;
        String message;
		String SFID;
        String OraclePayableID;

        global ResponseWrapper() {}
        
        global ResponseWrapper(String SFCommisionDetailId, String status,Integer statusCode,String message,String FusionID,String SFID) {
            this.SFCommisionDetailId=SFCommisionDetailId;
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.SFID = SFID;
            this.OraclePayableID=FusionID;
        }

    }

}