@RestResource(urlMapping='/sfapi/receipts/*')
global without sharing class ReceiptAPI {
    public static List<Exception__c> LogList = new List<Exception__c>();
    private static Date ccPolicyDate = Date.valueOf(AppSetting__mdt.getInstance('CCAutoChargesPolicyDate').TextValue__c);
    private static final List<String> CC_PAYMENT_MODE_LIST  = (AppSetting__mdt.getInstance('CCModeOfPayment').Long_Text_Area_Value__c).split(',');
    
    @HttpPost
    global static void handleGenerateReceipts() {
        RestRequest req = RestContext.request;
        RestResponse resp = RestContext.response;
        resp.addHeader('Content-Type', 'application/json');
        
        try {
            String requestBodyString = req.requestBody != null ? req.requestBody.toString() : '';
            ResponseWrapper createReceiptWrapper = generateReceipts(requestBodyString);
            resp.statusCode = 200;
            resp.responseBody = Blob.valueOf(JSON.serialize(createReceiptWrapper));
            LogList.add(Logger.createIntegrationLog('INTEGRATION', requestBodyString, JSON.serialize(createReceiptWrapper),'Integration Inbound', null,  'ReceiptAPI', 'handleGenerateReceipts','Success', false));
        
        } catch (Exception e) {
            resp.statusCode = 400;
            resp.responseBody = Blob.valueOf(JSON.serialize(new ResponseWrapper(400, e.getMessage(),null)));
            LogList.add(Logger.createIntegrationExceptionLog('Exception',null, e.getMessage(),null,'',''));
        }
        finally {           
            insert LogList;
        }
    }
    
    @HttpGet
    global static void handleGetReceipts() {
        List<Id> receiptIds = new List<Id>();
        RestRequest req = RestContext.request;
        RestResponse resp = RestContext.response;
        resp.addHeader('Content-Type', 'application/json');
        try {
            String requestBodyString = req.requestBody != null ? req.requestBody.toString() : '';
            Map<String, Object> bodyMap = (Map<String, Object>) JSON.deserializeUntyped(requestBodyString );
            List<Object> idObjects = (List<Object>) bodyMap.get('ids');
            String propertyId = (String) bodyMap.get('propertyId');
            String bookingId = (String) bodyMap.get('bookingId');
            String statusFilter = (String) bodyMap.get('status_filter');
            for (Object o : idObjects) {
                receiptIds.add((Id) o);
            }
            ResponseGetWrapper receiptList = getReceiptList(receiptIds,propertyId,bookingId,statusFilter);
            resp.statusCode = 200;
            resp.responseBody = Blob.valueOf(JSON.serialize(receiptList));
            LogList.add(Logger.createIntegrationLog('INTEGRATION', requestBodyString, JSON.serialize(receiptList),'Integration Inbound', null,  'ReceiptAPI', 'handleGetReceipts','Success', false));
        } catch (Exception e) {
            resp.statusCode = 400;
            resp.responseBody = Blob.valueOf(JSON.serialize(new ResponseWrapper(400, e.getMessage(),null)));
            LogList.add(Logger.createIntegrationExceptionLog('Exception',null, e.getMessage(),null,'',''));
        }
        finally {           
            insert LogList;
        }
    }

    
    public static ResponseWrapper generateReceipts(String reqInput) {
        ResponseWrapper responseWrap = new ResponseWrapper();
        List<response_data> responseDataList = new  List<response_data>();
        List<Receipt__c> receiptList = new List<Receipt__c>();
        List<TransactionWrapper> validTransactionList = new List<TransactionWrapper>();
        List<Receipt__c> validReceiptForInvCreationList = new List<Receipt__c>();
        Set<Id> receiptInsertedIdList = new Set<Id>();
        String resMessage='Receipt Successfully Created.';
        try {
            if(String.isNotBlank(reqInput)) {
                List<TransactionWrapper> bankStatmentDTOList = (List<TransactionWrapper>) JSON.deserialize(reqInput, List<TransactionWrapper>.class);
                System.debug('Hi ' + bankStatmentDTOList + ' '+reqInput);
                if(!bankStatmentDTOList.isEmpty()) {
                    for(TransactionWrapper recTranscation : bankStatmentDTOList) {
                        if((recTranscation.modeOfPayment == 'Bank Transfer' && String.isBlank(recTranscation.bankAccountNumber)) || String.isBlank(recTranscation.exchangeRate) ||
                         String.isBlank(recTranscation.currencyCode) || (recTranscation.modeOfPayment == 'Bank Transfer' && String.isBlank(recTranscation.trxType)) || String.isBlank(recTranscation.modeOfPayment) ||
                         String.isBlank(recTranscation.amount) || (recTranscation.modeOfPayment == 'Bank Transfer' && String.isBlank(recTranscation.valueDate)) || 
                         String.isBlank(recTranscation.receiptSource) || (recTranscation.serviceChargePercent != null && recTranscation.serviceChargePercent > 0 && 
                         (String.isBlank(recTranscation.salesBookingNumber) && String.isBlank(recTranscation.customerUnitNumber)))) {
                            String errorMessage = 'Bad Request: Missing required field';
                            response_data resp = new response_data(recTranscation.referenceId,'',errorMessage,'','','');
                            responseDataList.add(resp);            
                        }
                        else {
                            validTransactionList.add(recTranscation);
                        }        
                    }
        
                    if(!validTransactionList.isEmpty()) {
                         receiptList = prepareReceiptList(validTransactionList);
                         if(receiptList!=null && receiptList.size()>0) {  
                            List<Database.SaveResult> uResults = Database.insert(receiptList,false);
                            for(Integer i = 0; i < uResults.size(); i++){
                                if(uResults[i].isSuccess()){
                                    //responseList.add(new ResponseWrapper('Success',200,resMessage, receiptList[i].External_Reference_Id__c,receiptList[i].id));                                   
                                    receiptInsertedIdList.add(receiptList[i].id);

                                }
                                else {                        
                                    String resErrorMessage=uResults[i].getErrors().toString();
                                    //responseList.add(new ResponseWrapper('Failure',400,resMessage, receiptList[i].External_Reference_Id__c,uResults[i].getId()));
                                    response_data resp = new response_data(receiptList[i].External_Reference_Id__c,uResults[i].getId(),resErrorMessage,'','','');
                                    responseDataList.add(resp);
                                }
                            }
                        }
                    }                  
                }
                if(!receiptInsertedIdList.isEmpty()) {
                    List<Receipt__c> receiptInsertedList = [Select Id,External_Reference_Id__c,Name,Receipt_Amount_Number__c,Transaction_Type__c 
                                                    From Receipt__c
                                                    Where Id IN:receiptInsertedIdList];
                    if(receiptInsertedList != null && receiptInsertedList.size() > 0) {
                        for(Receipt__c receiptObj : receiptInsertedList) {
                            response_data resp = new response_data(receiptObj.External_Reference_Id__c,receiptObj.id,resMessage,String.valueOf(receiptObj.Receipt_Amount_Number__c),receiptObj.Name,receiptObj.Transaction_Type__c);
                            responseDataList.add(resp);
                        }
                        responseWrap = new ResponseWrapper(200,'Success',responseDataList);                     
                    }
                }
                else {
                    responseWrap = new ResponseWrapper(400,'Failure',responseDataList); 
                }
                for(Receipt__c receiptObj :receiptList) {
                    if(receiptObj.Service_Charge_Percent__c != null &&
                        receiptObj.Service_Charge_Percent__c > 0 &&
                        receiptObj.Unidentified__c == false) {
                        validReceiptForInvCreationList.add(receiptObj);
                    }
                }
                /*if(!validReceiptForInvCreationList.isEmpty()) {
                    //invoiceCreationForServiceCharges(JSON.serialize(validReceiptForInvCreationList));
                    System.enqueueJob(new InvoiceCreationQueue(validReceiptForInvCreationList));
                }*/
                
            }
        }catch(Exception ex) {
             responseWrap = new ResponseWrapper(400,ex.getmessage(),responseDataList);
        }
       
        return responseWrap;
    }

    public static List<Receipt__c> prepareReceiptList(List<TransactionWrapper> bankStatmentDTOList) {
        List<String> sbNumberList = new List<String>();
        List<String> customerUnitNumberList = new List<String>();
        List<String> eoiNumberList = new List<String>();
        Map<String,Sales_Booking__c> salesBookingMap = new Map<String,Sales_Booking__c>();
        Map<String,Customer_Unit__c> sbToCustomerUnitMap = new Map<String,Customer_Unit__c>();
        Map<Id, Customer_Unit__c> sbIdVsCustomerUnitMap = new Map<Id, Customer_Unit__c>();
        Map<String,EOI__c> eoiMap = new Map<String,EOI__c>();
        List<Receipt__c> lstReceipts = new List<Receipt__c>();
        for(TransactionWrapper recTranscation : bankStatmentDTOList) {
            if(String.isNotBlank(recTranscation.addendaTxt)) {
                String sbNumberExtracted = getSBNumberFromString(recTranscation.addendaTxt);
                if(String.isNotBlank(sbNumberExtracted)) {
                    sbNumberList.add(sbNumberExtracted);
                }
            }
            if(String.isNotBlank(recTranscation.salesBookingNumber)) {
                sbNumberList.add(recTranscation.salesBookingNumber);
            }
            if(String.isNotBlank(recTranscation.customerUnitNumber)) {
                customerUnitNumberList.add(recTranscation.customerUnitNumber);
            }
             if(String.isNotBlank(recTranscation.eoiNumber)) {
                eoiNumberList.add(recTranscation.eoiNumber);
            }
        }

        if(!sbNumberList.isEmpty()) {
            /*List<Sales_Booking__c> salesBookingList = [Select Id, Name From Sales_Booking__c 
                                                       Where Name IN:sbNumberList];*/
            List<Customer_Unit__c> customerUnitList = new List<Customer_Unit__c>();
            if(bankStatmentDTOList[0].receiptSource == 'Anacity') {
                customerUnitList = [SELECT 
                                        Id, Name, Sales_Booking__c, Project__c, Sales_Booking__r.Name, Project__r.Operating_Unit__c ,
                                        Sales_Booking__r.Deal_Submission_Date__c
                                    FROM Customer_Unit__c 
                                    WHERE Sales_Booking__c IN:sbNumberList
                                    AND Sales_Booking__c != null
                                ];
            } else {
                customerUnitList = [Select Id,Name,Sales_Booking__c,Project__c,Sales_Booking__r.Name,
                                                        Project__r.Operating_Unit__c ,
                                                        Sales_Booking__r.Deal_Submission_Date__c
                                                       From Customer_Unit__c 
                                                       Where Sales_Booking__r.Name IN:sbNumberList
                                                       And Sales_Booking__c != null];
            }
            
            for(Customer_Unit__c cu :customerUnitList) {
                sbToCustomerUnitMap.put(cu.Sales_Booking__r.Name,cu);
                sbIdVsCustomerUnitMap.put(cu.Sales_Booking__c, cu);
            }
        }
        /*if(!customerUnitNumberList.isEmpty()) {
            List<Customer_Unit__c> customerUnitList = [Select Id, Name From Customer_Unit__c 
                                                       Where Name IN:customerUnitNumberList
                                                       And Sales_Booking__r.Name IN:sbNumberList];
            for(Customer_Unit__c cu :customerUnitList) {
                customerUnitMap.put(cu.Name,cu);
            }
        }*/
        if(!eoiNumberList.isEmpty()) {
            List<EOI__c> eoiList= [Select Id, Name From EOI__c Where Name IN:eoiNumberList];
            for(EOI__c eoiObj :eoiList) {
                eoiMap.put(eoiObj.Name,eoiObj);
            }
        }

        for(TransactionWrapper recTranscation : bankStatmentDTOList) {
            String sbNumberExtracted;
            Receipt__c recReceipt = new Receipt__c();
            if(String.isNotBlank(recTranscation.addendaTxt)) {
                sbNumberExtracted = getSBNumberFromString(recTranscation.addendaTxt);
            }
            recReceipt.Bank_Account_Name__c = recTranscation.bankAccount;
            recReceipt.Payment_Reference__c = recTranscation.reconciliationReference;
            recReceipt.Mode_of_Payment__c = recTranscation.modeOfPayment;
            recReceipt.Authorization_Code__c = recTranscation.authorizationCode;
            recReceipt.Bank_Transfer_Date__c = recTranscation.valueDate != null && recTranscation.valueDate != ''? Date.valueOf(recTranscation.valueDate): null;
            recReceipt.Receipt_Amount_Number__c = Decimal.valueOf(recTranscation.amount);
            String sbNumber = String.isNotBlank(sbNumberExtracted) ? sbNumberExtracted :  
                              String.isNotBlank(recTranscation.salesBookingNumber) ? recTranscation.salesBookingNumber : '';
            if(String.isNotBlank(sbNumber) && (sbToCustomerUnitMap.containsKey(sbNumber) || sbIdVsCustomerUnitMap.containsKey(sbNumber))) {
                system.debug('Identified Receipt');
                if(sbToCustomerUnitMap.containsKey(sbNumber)) {
                    recReceipt.Sales_Booking__c = sbToCustomerUnitMap.get(sbNumber).Sales_Booking__c;
                    recReceipt.Customer_Unit__c = sbToCustomerUnitMap.get(sbNumber).Id;
                    recReceipt.Project__c = sbToCustomerUnitMap.get(sbNumber).Project__c;
                    recReceipt.Operating_Unit__c = sbToCustomerUnitMap.get(sbNumber).Project__r.Operating_Unit__c;
                }
                
                if(sbIdVsCustomerUnitMap.containsKey(sbNumber)) {
                    recReceipt.Sales_Booking__c = sbIdVsCustomerUnitMap.get(sbNumber).Sales_Booking__c;
                    recReceipt.Customer_Unit__c = sbIdVsCustomerUnitMap.get(sbNumber).Id;
                    recReceipt.Project__c = sbIdVsCustomerUnitMap.get(sbNumber).Project__c;
                    recReceipt.Operating_Unit__c = sbIdVsCustomerUnitMap.get(sbNumber).Project__r.Operating_Unit__c;
                }
                
                /*if(customerUnitMap.containsKey(recTranscation.customerUnitNumber)) {
                    recReceipt.Customer_Unit__c = customerUnitMap.get(recTranscation.customerUnitNumber).Id;
                }*/
                
                if( recReceipt.Bank_Transfer_Date__c !=null && recReceipt.Mode_of_Payment__c != null && recReceipt.Mode_of_Payment__c == 'Bank Transfer') {
                    recReceipt.GL_Date__c = recReceipt.Bank_Transfer_Date__c;
                }
                else {
                    recReceipt.GL_Date__c = system.today();
                }
            }
            else {
                recReceipt.Unidentified__c = true;
                if( recReceipt.Bank_Transfer_Date__c != null && recReceipt.Mode_of_Payment__c != null && recReceipt.Mode_of_Payment__c == 'Bank Transfer') {
                    recReceipt.GL_Date_Unidentified__c = recReceipt.Bank_Transfer_Date__c;
                }
                else {
                    recReceipt.GL_Date_Unidentified__c = system.today();
                }
                
            }
            if(recTranscation.receiptSource == 'Oracle') {
                if(recReceipt.Sales_Booking__c != null) {
                    recReceipt.Approval_Status__c = 'New';
                }
                else {
                    if(recTranscation.trxType == 'EFT') {
                        recReceipt.Approval_Status__c = 'Auto Approved';
                    }
                    else {
                        recReceipt.Approval_Status__c = 'New';
                    }
               }
            }
            else if(recTranscation.receiptSource == 'CDM') {
                recReceipt.Approval_Status__c = 'Auto Approved';
            }
            else {
                recReceipt.Approval_Status__c = 'New';
            }
            recReceipt.Payment_ReferenceId__c = String.isNotBlank(recTranscation.reconciliationReference) ?recTranscation.reconciliationReference:recTranscation.customerReference;
            //recReceipt.BTs_Receipt__c = true;//TBD
            recReceipt.Currency__c =  recTranscation.currencyCode;
            recReceipt.Exchange_Rate__c =  Decimal.valueOf(recTranscation.exchangeRate);
            
            if(recReceipt.Bank_Transfer_Date__c != null  && recReceipt.Mode_of_Payment__c != null && recReceipt.Mode_of_Payment__c == 'Bank Transfer') {
                recReceipt.Exchange_Rate_Date__c = recReceipt.Bank_Transfer_Date__c;
            }
            else {
                recReceipt.Exchange_Rate_Date__c = System.today();
            }               
            recReceipt.Exchange_Rate_Type__c = 'User';
            if(recReceipt.Approval_Status__c == 'Auto Approved') {
                recReceipt.Oracle_Receipt_Status__c = 'CLEARED';    
                if(recReceipt.Unidentified__c == true) {
                    recReceipt.Sync_Unidentified_Receipt_to_Oracle__c=true;
                }
                else {
                    recReceipt.Sync_Receipt_to_Oracle__c = true;
                }
            }
            else {
                 recReceipt.Oracle_Receipt_Status__c = 'REMITTED';
            }
            recReceipt.Description__c = recTranscation.addendaTxt;
            recReceipt.Receipt_Source__c = recTranscation.receiptSource;
            recReceipt.Cheque_Type__c = recTranscation.chequeType;
            recReceipt.Bank_Name__c = recTranscation.receiptSource != 'Anacity' ? recTranscation.bankName : null;
            recReceipt.Receipt_Category__c = recTranscation.receiptCategory;
            recReceipt.External_Reference_Id__c = recTranscation.referenceId;
            recReceipt.Bank_Account_Number__c = recTranscation.receiptSource != 'Anacity' ? recTranscation.bankAccountNumber : null;
            recReceipt.Transaction_Type__c = recTranscation.trxType;
            recReceipt.Payment_Against__c = recTranscation.paymentAgainst != null ? String.join(recTranscation.paymentAgainst, ',') : '';
            recReceipt.Service_Charge_Percent__c = recTranscation.serviceChargePercent;
            Customer_Unit__c customerUnit = sbToCustomerUnitMap.containsKey(sbNumber) ? sbToCustomerUnitMap.get(sbNumber) :
                               sbIdVsCustomerUnitMap.containsKey(sbNumber) ? sbIdVsCustomerUnitMap.get(sbNumber) : null;
            if(customerUnit != null &&
                recTranscation.receiptSource == 'Anacity' &&  
                recTranscation.serviceChargePercent != null && recTranscation.serviceChargePercent == 2.5 && 
                CC_PAYMENT_MODE_LIST.contains(recTranscation.modeOfPayment) &&
                customerUnit.Sales_Booking__r.Deal_Submission_Date__c < ccPolicyDate) {
                recReceipt.Charges_Born_By_Customer__c = 'Yes';               
            }
            recReceipt.Waive_Off_Bank_Charge__c = recTranscation.waivedOffBankCharge;
            recReceipt.Third_Party_Cheque__c = recTranscation.thirdPartyCheque;
            recReceipt.Depositor_Name__c= recTranscation.depositorName;
            if(String.isNotBlank(recTranscation.eoiNumber) && !eoiMap.isEmpty() && eoiMap.containsKey(recTranscation.eoiNumber) && eoiMap.get(recTranscation.eoiNumber) != null) {
                recReceipt.EOI__c = eoiMap.get(recTranscation.eoiNumber).Id;
            }
            lstReceipts.add(recReceipt);
            
        }
        return lstReceipts;
    }
    
    public static ResponseGetWrapper getReceiptList(List<Id> receiptIdList, String propertyId, String bookingId, String statusFilter) {
        ResponseGetWrapper getReceiptResponseWrapper = new ResponseGetWrapper();
        List<ReceiptWrapper> receiptWrapperList = new List<ReceiptWrapper>();

        // Build the base query
        String baseQuery = 'SELECT Id, Name, Applied_Amount_Number__c, Fund_Transfer_Amount__c, ' +
                        'Receipt_Amount_Number__c, Refund_Amount__c, Requested_Refund_Amount__c, ' +
                        'Unapplied_Amount__c, Authorization_Code__c, Payment_Reference__c, Receipt_Date__c, ' +
                        'Mode_of_Payment__c, Oracle_Receipt_Status__c FROM Receipt__c WHERE ';

        List<String> conditions = new List<String>();

        // Add conditions dynamically
        if(receiptIdList != null && !receiptIdList.isEmpty()) {
            conditions.add('Id IN :receiptIdList');
        }
        else if(String.isNotBlank(propertyId)) {
            conditions.add('Customer_Unit__c = :propertyId');
        }
        if(String.isNotBlank(bookingId)) {
            conditions.add('Sales_Booking__c = :bookingId');
        }
        if(String.isNotBlank(statusFilter) && statusFilter != 'All') {
            conditions.add('Oracle_Receipt_Status__c = :statusFilter');
        }

        // Only query if there is at least one condition
        List<Receipt__c> receiptList = new List<Receipt__c>();
        if(!conditions.isEmpty()) {
            String finalQuery = baseQuery 
            + String.join(conditions, ' AND ')
            + ' ORDER BY Receipt_Date__c DESC';

            receiptList = Database.query(finalQuery);

        }

        // Convert to wrapper
        for(Receipt__c objReceipt : receiptList) {
            receiptWrapperList.add(new ReceiptWrapper(
                objReceipt.Id,
                objReceipt.Name,
                objReceipt.Applied_Amount_Number__c != null ? objReceipt.Applied_Amount_Number__c.setScale(2, RoundingMode.HALF_UP) : 0,
                objReceipt.Fund_Transfer_Amount__c != null ? objReceipt.Fund_Transfer_Amount__c.setScale(2, RoundingMode.HALF_UP) : 0,
                objReceipt.Receipt_Amount_Number__c != null ? objReceipt.Receipt_Amount_Number__c.setScale(2, RoundingMode.HALF_UP) : 0,
                objReceipt.Refund_Amount__c != null ? objReceipt.Refund_Amount__c.setScale(2, RoundingMode.HALF_UP) : 0,
                objReceipt.Requested_Refund_Amount__c != null ? objReceipt.Requested_Refund_Amount__c.setScale(2, RoundingMode.HALF_UP) : 0,
                objReceipt.Unapplied_Amount__c != null ? objReceipt.Unapplied_Amount__c.setScale(2, RoundingMode.HALF_UP) : 0,
                objReceipt.Payment_Reference__c,
                objReceipt.Oracle_Receipt_Status__c,
                objReceipt.Mode_of_Payment__c,
                objReceipt.Authorization_Code__c,
                objReceipt.Receipt_Date__c
            ));
        }

        getReceiptResponseWrapper = new ResponseGetWrapper(200, 'Success', receiptWrapperList);
        return getReceiptResponseWrapper;
    }

    
    public class ResponseWrapper {
        public integer status_code;
        public String status_message;
        public List<response_data> response_data;
        public ResponseWrapper() {}       
        public ResponseWrapper(Integer status_code,String status_message,List<response_data> response_data) {
            this.status_code= status_code;
            this.status_message= status_message;
            this.response_data = response_data;
        }
    }
    
     public class response_data {
        public String referenceId;
        public String sfId;
        public String receiptNumber;
        public String receiptTransactionType;
        public String receiptAmount;    
        public String message;
        public response_data(String referenceId,String sfId,String message,String receiptAmount,String receiptNumber,String receiptTransactionType) {
            this.referenceId= referenceId;
            this.sfId= sfId;
            this.receiptAmount = receiptAmount;
            this.message= message;
            this.receiptNumber = receiptNumber;
            this.receiptTransactionType = receiptTransactionType;
        }           
    }
    

    public class TransactionWrapper {
        public String statementHeaderId; //Not used currently
        public String statementLineId; //Not used currently
        public String statementNumber; //Not used currently
        public String bankName;
        public String bankAccountNumber;
        public String currencyCode;
        public String trxType;
        public String amount;
        public String valueDate;
        public String exchangeRate;
        public String addendaTxt;
        public String reconciliationReference;
        public String bankAccount;
        public String customerReference;
        public String modeOfPayment;
        public String salesBookingNumber;
        public String customerUnitNumber;
        public String chequeType;
        public String receiptSource;
        public String approvalStatus;
        public String receiptCategory;
        public String referenceId;
        public Decimal serviceChargePercent;
        public List<String> paymentAgainst;
        public Boolean waivedOffBankCharge;
        public String thirdPartyCheque;
        public String eoiNumber;
        public String depositorName;
        public String authorizationCode;
    }
    
    public class ResponseGetWrapper {
        public integer status_code;
        public String status_message;
        public List<ReceiptWrapper> response_data;
        public ResponseGetWrapper () {}       
        public ResponseGetWrapper (Integer status_code,String status_message,List<ReceiptWrapper> response_data) {
            this.status_code= status_code;
            this.status_message= status_message;
            this.response_data = response_data;
        }
    }
    
    public class ReceiptWrapper {
        public String receiptId;
        public String name;
        public Decimal appliedAmountNumber;
        public Decimal fundTransferAmount;
        public Decimal paidAmount;
        public Decimal refundAmount;
        public Decimal requestedRefundAmount;
        public Decimal unappliedAmount;
        public String payment_reference;
        public String status;
        public String modeOfPayment;
        public Date receiptDate;
        public String authorizationCode;

        public ReceiptWrapper(String receiptId,String name,Decimal appliedAmountNumber,Decimal fundTransferAmount,Decimal paidAmount,
                            Decimal refundAmount,Decimal requestedRefundAmount, Decimal unappliedAmount,String payment_reference,String status,
                            String method, String authorizationCode, Date receiptDate) {
              this.receiptId= receiptId;
              this.name= name;
              this.appliedAmountNumber= appliedAmountNumber;
              this.fundTransferAmount= fundTransferAmount;
              this.paidAmount= paidAmount;
              this.refundAmount = refundAmount;
              this.requestedRefundAmount= requestedRefundAmount;
              this.unappliedAmount= unappliedAmount;
              this.payment_reference = payment_reference;
              this.status = status;
              this.modeOfPayment = method;
              this.authorizationCode = authorizationCode;
              this.receiptDate = receiptDate;


        }
   }
   
   
   public static string getSBNumberFromString(String inputText) {
        Pattern p = Pattern.compile('SB(\\d{5})');
        Matcher m = p.matcher(inputText);
        String extracted;
        if (m.find()) {
            String fullMatch = m.group(0);   // SB12345
            String digits = m.group(1);      // 12345
            extracted = 'SB-' + digits;      // SB-12345
        }
        system.debug('extracted>>'+extracted);
        return extracted;
   }

}