@RestResource(urlMapping='/ApInvoicePaymentStatusUpdate/*')
global without sharing class ApInvoicePaymentStatusUpdate {

    @HttpPost
    global static void syncApInvoicePaymentStatusUpdate() {
        List<Exception__c> LogList = new List<Exception__c>();
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
        List<AP_Invoice__c> toUpdateAPInvoiceList = new List<AP_Invoice__c>();   
        List<CommissionPayable__c> toUpdateCommPayableList = new List<CommissionPayable__c>();
        
        try {
            List<RequestBodyData> requestDataList = (List<RequestBodyData>) JSON.deserialize(req.requestBody.toString(), List<RequestBodyData>.class);
            String recievedPaylaod = req.requestBody.toString();
            
            if(!requestDataList.isEmpty()) {
                Boolean missingIdFlag = true;
                for(RequestBodyData bodyData : requestDataList) {
                    ResponseWrapper resp;

                    if (String.isBlank(bodyData.APInvoiceId)) {
                        if(missingIdFlag) {
                            String errorMessage = 'Records with No APInvoiceId will not be synced in saleforce';
                            resp = new ResponseWrapper('', 'Failure', 400, errorMessage, '', '');
                            responseList.add(resp);
                            missingIdFlag = false;
                        }
                    } 
                    else {
                        if (bodyData.APInvoiceId instanceof ID) {
                            Id recordId = (ID)bodyData.APInvoiceId;
                            if (recordId.getSObjectType() == AP_Invoice__c.sObjectType) {
                                AP_Invoice__c updateObj = new AP_Invoice__c(Id = recordId);                         						
                                updateObj.Amount_Paid__c = bodyData.AmountPaid;
                                updateObj.Mode_of_Payment__c = bodyData.ModeOfPayment;
                                updateObj.OraclePaymentID__c = bodyData.OraclePayableID;
                                updateObj.Oracle_Remark__c = bodyData.Remark;
                                updateObj.Payment_Status__c = bodyData.Status;
                                updateObj.Oracle_Payment_Number__c = bodyData.PaymentNumber;
                                toUpdateAPInvoiceList.add(updateObj);
                            } 
                            else if (recordId.getSObjectType() == CommissionPayable__c.sObjectType) {
                                CommissionPayable__c updateObj = new CommissionPayable__c(Id = recordId);
                                updateObj.AmountPaid__c = bodyData.AmountPaid;
                                updateObj.ModeOfPayment__c = bodyData.ModeOfPayment;
                                updateObj.OraclePayableID__c = bodyData.OraclePayableID;
                                updateObj.Remark__c = bodyData.Remark;
                                updateObj.Status__c = bodyData.Status;
                                updateObj.Oracle_Payment_Number__c = bodyData.PaymentNumber;
                                toUpdateCommPayableList.add(updateObj);
                            }
                            else {
                                String resMessage1 = 'ID provided is neither AP Invoice nor Commission Payable';
                                responseList.add(new ResponseWrapper(bodyData.APInvoiceId, 'Failure', 400, resMessage1, '', bodyData.APInvoiceId));
                            }
                        } 
                        else {
                            String resMessage1 = 'APInvoiceId is not a SF ID type';
                            responseList.add(new ResponseWrapper(bodyData.APInvoiceId, 'Failure', 400, resMessage1, '', bodyData.APInvoiceId));
                        }
                    }
                }
            } 
            else {
                String errorMessage = 'Request with Blank Body';
                ResponseWrapper resp = new ResponseWrapper('', 'Failure', 400, errorMessage, '', '');
                responseList.add(resp);
            }
            
            if(toUpdateAPInvoiceList.size() > 0) {
				List<Database.SaveResult> uResults = Database.update(toUpdateAPInvoiceList, false);
                for(Integer i = 0; i < uResults.size(); i++) {
                    if(uResults[i].isSuccess()) {
						String resMessage = 'AP Invoice Successfully Updated.';
						responseList.add(new ResponseWrapper(toUpdateAPInvoiceList[i].Id, 'Success', 200, resMessage, toUpdateAPInvoiceList[i].OraclePaymentID__c, uResults[i].getId()));
                    } else {                        
                        String resMessage = uResults[i].getErrors().toString();
						responseList.add(new ResponseWrapper(toUpdateAPInvoiceList[i].Id, 'Failure', 400, resMessage, toUpdateAPInvoiceList[i].OraclePaymentID__c, ''));
                    }
                }
            }
            
            if(toUpdateCommPayableList.size() > 0) {
				List<Database.SaveResult> uResults = Database.update(toUpdateCommPayableList, false);
                for(Integer i = 0; i < uResults.size(); i++) {
                    if(uResults[i].isSuccess()) {
						String resMessage = 'Commission Payable Successfully Updated.';
						responseList.add(new ResponseWrapper(toUpdateCommPayableList[i].Id, 'Success', 200, resMessage, toUpdateCommPayableList[i].OraclePayableID__c, uResults[i].getId()));
                    } else {                        
                        String resMessage = uResults[i].getErrors().toString();
						responseList.add(new ResponseWrapper(toUpdateCommPayableList[i].Id, 'Failure', 400, resMessage, toUpdateCommPayableList[i].OraclePayableID__c, ''));
                    }
                }
            }
            
            LogList.add(Logger.createIntegrationLog('INTEGRATION', recievedPaylaod, JSON.serialize(responseList), 'Integration Inbound', null, 'ApInvoicePaymentStatusUpdate', 'syncApInvoicePaymentStatusUpdate', 'Success', false));
        
        } catch(Exception ex) {
            String resMessage = ex.getMessage();
            responseList.add(new ResponseWrapper('', 'Failure', 400, resMessage, '', ''));
            LogList.add(Logger.createExceptionLog('Exception', ex, 'Integration Exception', null));
        } finally {
            insert LogList;
            res.addHeader('Content-Type', 'application/json');
            res.responseBody = Blob.valueOf(JSON.serialize(responseList));
        }
	}
    
    global class RequestBodyData { 
        global String PaymentNumber;
		global String APInvoiceId;
		global Decimal AmountPaid;	
		global String OraclePayableID;
		global String ModeOfPayment;
		global String Remark;
		global String Status;
    }
    
    global class ResponseWrapper {
        String APInvoiceId;
        String status;
        Integer statusCode;
        String message;
		String SFID;
        String OraclePayableID;

        global ResponseWrapper() {}
        
        global ResponseWrapper(String APInvoiceId, String status, Integer statusCode, String message, String FusionID, String SFID) {
            this.APInvoiceId = APInvoiceId;
            this.status = status;
            this.statusCode = statusCode;
            this.message = message;
            this.SFID = SFID;
            this.OraclePayableID = FusionID;
        }
    }
}