/*
Blob size should not increase 4mb size 
String shoud be Base64
*/

@RestResource(urlMapping='/GLPaymentStatusUpdate/')
global without sharing class JLStatusUpdateAPI {

    @HttpPost
    global static void JLStatusUpdateAPIMethod(){
		List<Exception__c> LogList= new List<Exception__c>();
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
		List<string> InvoiceIdList = new List<String>();
		List<string> RecieptIdList = new List<String>();
		List<string> CreditIdList = new List<String>();
		List<string> debitMemoIdList = new List<String>();
		List<string> transactionIdList = new List<String>();
		
        Map<String, RequestBodyData> reqDataMap = new Map<String, RequestBodyData>();
		Map<id,sObject> MapToUpdateStatus = new Map<Id,sObject>(); 
		List<sObject> lstToUpdateStatus = new List<sObject>(); 
		system.debug('1req.requestBody.toString()>>'+req.requestBody.toString());
		try{

			system.debug('2req.requestBody.toString()>>'+req.requestBody.toString());
			
			List<RequestBodyData> reqDataLst = (List<RequestBodyData>) JSON.deserialize(req.requestBody.toString(), List<RequestBodyData>.class);
			string recievedPaylaod = req.requestBody.toString();
			for(RequestBodyData reqData: reqDataLst){
			
				if(String.isBlank(reqData.EntityType) || String.isBlank(reqData.EntityRefId) || String.isBlank(reqData.OracleStatus)){
					string errorMessage='EntityType, EntityRefId, OracleStatus, fileExtension are required parameter';
					ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage,reqData.EntityRefId,reqData.EntityType,'','');
					responseList.add(resp);
				}
				else{

					id myId = reqData.EntityRefId;
					Schema.SObjectType sobjectType = myId.getSObjectType();
					String sobjectName = sobjectType.getDescribe().getName();
					system.debug('sobjectType>>'+sobjectType);
					system.debug('sobjectName>>'+sobjectName);

					if(sobjectName =='Transaction__c'){
						transactionIdList.add( reqData.EntityRefId);
					}
					else if(reqData.EntityType=='SF-Invoice'){
						InvoiceIdList.add( reqData.EntityRefId);
					} else if(reqData.EntityType=='SF-Credit Note'){
						CreditIdList.add( reqData.EntityRefId);
					}else if(reqData.EntityType=='SF-Debit Note'){
						debitMemoIdList.add( reqData.EntityRefId);
					} else if(reqData.EntityType=='SF-Receipt'){
						RecieptIdList.add( reqData.EntityRefId);
					}
                    
                    /*else if(reqData.EntityType=='SF-Receipt-Application'){
						transactionIdList.add( reqData.EntityRefId);
					}else if(reqData.EntityType=='SF-Receipt-Unapplication'){
						transactionIdList.add( reqData.EntityRefId);
					}else if(reqData.EntityType=='SF-Credit Note-Application'){
						transactionIdList.add( reqData.EntityRefId);
					}else if(reqData.EntityType=='SF-Credit Note-UnApplication'){
						transactionIdList.add( reqData.EntityRefId);
					}
                    */
                    else{
						string errorMessage1='EntityType not found ';
						ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage1,reqData.EntityRefId,reqData.EntityType,'','');
						responseList.add(resp);
					}
	
				/*
					if(reqData.EntityType=='INVOICE')
						InvoiceIdList.add( reqData.EntityRefId);
					else if(reqData.EntityType=='RECEIPT')
						RecieptIdList.add( reqData.EntityRefId);
					else if(reqData.EntityType=='CreditMemo')
					CreditIdList.add( reqData.EntityRefId);
					else if(reqData.EntityType=='DebitMemo')
					debitMemoIdList.add( reqData.EntityRefId);
					else if(reqData.EntityType=='UnApplication'|| reqData.EntityType=='Application')
						transactionIdList.add( reqData.EntityRefId);
					else{
						string errorMessage1='EntityType not found ';
						ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage1,reqData.EntityRefId,reqData.EntityType,'','');
						responseList.add(resp);
					}*/
					reqDataMap.put( reqData.EntityRefId,reqData);
				}
			}
			system.debug('InvoiceIdList>>'+InvoiceIdList);
			system.debug('RecieptIdList>>'+InvoiceIdList);
			system.debug('CreditIdList>>'+CreditIdList);

			system.debug('transactionIdList>>'+transactionIdList);

			if(!InvoiceIdList.isEmpty()){
				Map<id,Invoice__c> invoiceMap = new map<id,Invoice__c>([select id, name,Oracle_Invoice_Id__c,OraclePaymentStatus__c,OraclePaymentComment__c from Invoice__c where id =:InvoiceIdList]);
             
				for(ID ivnId: InvoiceIdList){
					if(invoiceMap.containsKey(ivnId)){
						Invoice__c obj = invoiceMap.get(ivnId);
						obj.Oracle_Invoice_Id__c = reqDataMap.get(obj.id).OracleUniquekey;
						obj.Oracle_Invoice__c = reqDataMap.get(obj.id).OracleUniquekey;
						obj.OraclePaymentStatus__c = reqDataMap.get(obj.id).OracleStatus;
						obj.OraclePaymentComment__c = reqDataMap.get(obj.id).OracleComment;
						lstToUpdateStatus.add(obj);
						MapToUpdateStatus.put(obj.id,obj);
					}else{
						string errorMessage1='Invoive not found';
						ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage1,ivnId,'Invoive','','');
						responseList.add(resp);
					}
				}
			}
		
			if(!RecieptIdList.isEmpty()){
				Map<id,Receipt__c> objMap = new map<id,Receipt__c>([select id, name,Oracle_Number__c,OraclePaymentStatus__c,OraclePaymentComment__c from Receipt__c where id =:RecieptIdList]);
				for(ID objId: RecieptIdList){
					if(objMap.containsKey(objId)){
						Receipt__c obj = objMap.get(objId);
						obj.Oracle_Number__c = reqDataMap.get(obj.id).OracleUniquekey;
						obj.OraclePaymentStatus__c = reqDataMap.get(obj.id).OracleStatus;
						obj.OraclePaymentComment__c = reqDataMap.get(obj.id).OracleComment;
						lstToUpdateStatus.add(obj);
						MapToUpdateStatus.put(obj.id,obj);
					}else{
						string errorMessage1='Recepit not found';
						ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage1,objId,'Receipt','','');
						responseList.add(resp);
					}
				}
			}
		
			if(!CreditIdList.isEmpty()){
				Map<id,Credit_Memo__c> objMap = new map<id,Credit_Memo__c>([select id, name,Oracle_Credit_Memo_Number__c,OraclePaymentStatus__c,OraclePaymentComment__c from Credit_Memo__c where id =:CreditIdList]);          
				for(ID objId: CreditIdList){
					if(objMap.containsKey(objId)){
						Credit_Memo__c obj = objMap.get(objId);
					obj.Oracle_Credit_Memo_Number__c = reqDataMap.get(obj.id).OracleUniquekey;
					obj.OraclePaymentStatus__c = reqDataMap.get(obj.id).OracleStatus;
					obj.OraclePaymentComment__c = reqDataMap.get(obj.id).OracleComment;
					lstToUpdateStatus.add(obj);
					MapToUpdateStatus.put(obj.id,obj);
					}
					else{
						string errorMessage1='CreditMemo not found';
						ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage1,objId,'CreditMemo','','');
						responseList.add(resp);
					}
				}
			}
			
			if(!debitMemoIdList.isEmpty()){
				Map<id,Debit_Memo__c> objMap = new map<id,Debit_Memo__c>([select id, name,Oracle_Debit_Memo_Number__c,OraclePaymentStatus__c,OraclePaymentComment__c from Debit_Memo__c where id =:debitMemoIdList]);          
				for(ID objId: debitMemoIdList){
					if(objMap.containsKey(objId)){
						Debit_Memo__c obj = objMap.get(objId);
					obj.Oracle_Debit_Memo_Number__c = reqDataMap.get(obj.id).OracleUniquekey;
					obj.OraclePaymentStatus__c = reqDataMap.get(obj.id).OracleStatus;
					obj.OraclePaymentComment__c = reqDataMap.get(obj.id).OracleComment;
					lstToUpdateStatus.add(obj);
					MapToUpdateStatus.put(obj.id,obj);
					}
					else{
						string errorMessage1='Debit Memo not found';
						ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage1,objId,'CreditMemo','','');
						responseList.add(resp);
					}
				}
			}

			
			if(!transactionIdList.isEmpty()){
				Map<id,Transaction__c> objMap = new map<id,Transaction__c>([select id, name, Oracle_Transaction_ID__c,Oracle_Payment_Status__c,Oracle_Comment__c from Transaction__c where id =:transactionIdList]);          
				system.debug('objMap>>'+ objMap);
				for(ID objId: transactionIdList){
					if(objMap.containsKey(objId)){
						Transaction__c obj = objMap.get(objId);
						obj.Oracle_Transaction_ID__c = reqDataMap.get(obj.id).OracleUniquekey;
						obj.Oracle_Payment_Status__c = reqDataMap.get(obj.id).OracleStatus;
						obj.Oracle_Comment__c = reqDataMap.get(obj.id).OracleComment;
						obj.Version__c = String.isNotBlank(reqDataMap.get(obj.id).version) ? Decimal.valueOf(reqDataMap.get(obj.id).version) : null;
						lstToUpdateStatus.add(obj);
						MapToUpdateStatus.put(obj.id,obj);
					}
					else{
						string errorMessage1='Transaction not found';
						ResponseWrapper resp = new ResponseWrapper('Failure',400,errorMessage1,objId,'Transaction','','');
						responseList.add(resp);
					}
				}
			}
		
			lstToUpdateStatus = MapToUpdateStatus.values();
			if(!lstToUpdateStatus.isEmpty()){
			
				Database.SaveResult[] uResults = Database.update(lstToUpdateStatus,false);
				for(Integer i = 0; i < uResults.size(); i++){
					if(uResults[i].isSuccess()) {
						string resMessage='JL Payment Status Successfully Updated.';
						responseList.add(new ResponseWrapper('Success',200,resMessage, lstToUpdateStatus[i].id,'',reqDataMap.get(lstToUpdateStatus[i].id).version, reqDataMap.get(lstToUpdateStatus[i].id).OracleUniquekey));
					} else {                        
						string resMessage=uResults[i].getErrors().toString();
						responseList.add(new ResponseWrapper('Failure',400,resMessage, uResults[i].getId(),'','',''));
					}
				}
			
			}
			LogList.add(Logger.createIntegrationLog('INTEGRATION', recievedPaylaod, JSON.serialize(responseList),'Integration Inbound', null,  'JLStatusUpdateAPI', 'GLPaymentStatusUpdate','Success', false));
		}catch(Exception ex) {
            system.debug('ex>>'+ex.getmessage());
            string resMessage=ex.getmessage();
            responseList.add( new ResponseWrapper('Failure',400,resMessage,'','','',''));
			LogList.add(Logger.createExceptionLog('Exception', ex,'Integration Exception',null));
        } finally {
			system.debug('LogList>>'+LogList);
            insert LogList;
            system.debug('final responseList >>'+responseList);
            res.addHeader('Content-Type', 'application/json');
            res.responseBody = Blob.valueOf(JSON.serialize(responseList));
        }
}	
		
	global class RequestBodyData {
		global String EntityType;	
		global String version;	
        global String EntityRefId;
        global String OracleStatus;
        global String OracleComment;
        global String OracleUniquekey;
    }

    global class ResponseWrapper {
        global String status;
        global integer statusCode;
        global String message;
        global String EntityRefId;
        global String EntityType;
        global String version;
        global String OracleUniquekey;

        global ResponseWrapper() {}
        
        global ResponseWrapper(String status,Integer statusCode,String message,String EntityRefId,String EntityType,string version,string OracleUniquekey) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.EntityRefId = EntityRefId;
            this.EntityType = EntityType;
            this.version = version;
            this.OracleUniquekey = OracleUniquekey;
        }

    }
}