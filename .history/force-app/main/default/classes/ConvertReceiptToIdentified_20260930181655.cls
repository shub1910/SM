public with sharing class ConvertReceiptToIdentified {
    private static final List<String> CC_PAYMENT_MODE_LIST  = (AppSetting__mdt.getInstance('CCModeOfPayment').Long_Text_Area_Value__c).split(',');
    
    @AuraEnabled (cacheable=true)
    public static Customer_Unit__c getCustomerUnit(String customerUnitId){
        List<Customer_Unit__c> cuRec = [SELECT Id, Name, Account__r.Name,Account__r.AccountNumber, Inventory__r.Unit_Code__c, Account__c,
                                        Customer_Code__c, Sales_Booking__c, Sales_Booking__r.Name, Sales_Booking__r.Project__c,
                                        Sales_Booking__r.Account__c, Sales_Booking__r.Account__r.Name,Sales_booking__r.Only_UAE_based_Bank_Transfer_Cheque__c,Sent__c,Block_Financial_Transactions__c,
                                        Sales_Booking__r.Deal_Submission_Date__c   
                                        FROM Customer_Unit__c WHERE Id= :customerUnitId ];
        
        if(cuRec != NULL && cuRec.size() > 0){
            return cuRec[0];
        }
        return new Customer_Unit__c();
    }
    
    @AuraEnabled
    public static Result updateReceiptToIdentified(String receiptId, Customer_Unit__c customerUnitRec, Decimal serviceChargePercent, String isChargesBornByCustomer, String thirdPartyStatus, String thirdPartyCustomerName){
        Result resultRec = new Result();
        resultRec.responseMsg = 'error';
        Receipt__c receiptRec = new Receipt__c();
        receiptRec.Id = receiptId;
        List<Receipt__c> receiptList = [Select Id,Crossed_Unidentified_Limit__c,
                                        Unidentified__c,Mode_of_Payment__c,Third_Party_Validation_Requested__c
                                        From Receipt__c
                                        Where Id =: receiptId];
        if(receiptList != null && receiptList.size() > 0 ) {


            if(receiptList[0].Crossed_Unidentified_Limit__c == true) {
                try {                    
                    String amlResult = ReceiptTriggerHelper.createAMLCaseForReceipt(
                        receiptId,
                        String.valueOf(customerUnitRec.Id),
                        true,
                        null,
                        receiptList[0].Crossed_Unidentified_Limit__c
                    );
                    if (amlResult != 'success') {
                        resultRec.responseMsg = 'error';
                        resultRec.successOrErrorMsg = amlResult;
                        return resultRec;
                    }
                    if( CC_PAYMENT_MODE_LIST.contains(receiptList[0].Mode_of_Payment__c)) {
                        if(serviceChargePercent != null) {
                            receiptRec.Service_Charge_Percent__c = serviceChargePercent;
                        }
                        receiptRec.Charges_Born_By_Customer__c = isChargesBornByCustomer;
                    }
                    update receiptRec;
                    resultRec.responseMsg = 'success';
                    resultRec.successOrErrorMsg = 'Receipt Under Approval For Due Diligence.';
                } catch (Exception e) {
                    resultRec.responseMsg = 'error';
                    resultRec.successOrErrorMsg = e.getMessage();
                    return resultRec;
                }

            }
            else {
                receiptRec.Third_Party__c = thirdPartyStatus;
                receiptRec.Third_Party_Customer_Name__c = thirdPartyStatus == 'Yes' ? thirdPartyCustomerName : null;
                if(customerUnitRec != null){
                    if (thirdPartyStatus != 'Yes') {
                        receiptRec.Unidentified__c = false;
                        receiptRec.Is_Converted_To_Identified__c = true;
                    }
                    if(customerUnitRec.Account__c != null) {            
                        if (thirdPartyStatus != 'Yes') {
                            receiptRec.Sync_Receipt_to_Oracle__c = true; 
                        }                                     
                    }else {
                        receiptRec.Customer_KYC_Due__c = TRUE;
                    }
                    receiptRec.Customer_Unit__c = customerUnitRec?.Id;
                    //receiptRec.Reversal_GL_Date__c = System.today();
                    receiptRec.Sales_Booking__c = customerUnitRec?.Sales_Booking__c;
                    if(CC_PAYMENT_MODE_LIST.contains(receiptList[0].Mode_of_Payment__c)) {
                        if(serviceChargePercent != null) {
                            receiptRec.Service_Charge_Percent__c = serviceChargePercent;
                        }
                        receiptRec.Charges_Born_By_Customer__c = isChargesBornByCustomer;
                    }
                }
                System.debug('receiptRec ::::: '+ receiptRec);
                Set<Id> receiptIds = new Set<Id>();
                receiptIds.add(receiptId);
                try {
                    update receiptRec;
                    resultRec.responseMsg = 'success';
                    resultRec.successOrErrorMsg = 'Receipt updated successfully.';
                    System.debug('::::: After receiptRec Update :::::');
                    checkUpdatedReceiptAmount(receiptIds);
                    //syncIdentifiedReceiptWithOracle(receiptIds);
                } catch (Exception e) {
                    resultRec.responseMsg = 'error';
                    resultRec.successOrErrorMsg = e.getMessage();
                    return resultRec;
                }
                
                // Added By Akshay - START
                if (thirdPartyStatus == 'Yes') {
                    if (receiptList[0].Third_Party_Validation_Requested__c == false) {
                        String amlResult = ReceiptTriggerHelper.createAMLCaseForReceipt(receiptId, String.valueOf(customerUnitRec.Id), true, thirdPartyCustomerName, receiptList[0].Crossed_Unidentified_Limit__c);
                    }
                }
                // Added By Akshay - END
            }

        }       
        return resultRec; 
    }
    
    @AuraEnabled
    public static Result createReceiptToIdentified(String receiptId, List<Customer_Unit__c> customerUnitsRec, String customerUnitMapJson) {
       
        List<Object> customerUnitMap = (List<Object>) JSON.deserializeUntyped(customerUnitMapJson);
        Result resultRec = new Result();
        resultRec.responseMsg = 'error';
        
        if (receiptId == null || customerUnitsRec == null || customerUnitsRec.isEmpty() || String.isEmpty(customerUnitMapJson)) {
            resultRec.successOrErrorMsg = 'Invalid input parameters.';
            return resultRec;
        }
        
        Map<Id, Decimal> customerUnitAmountMap = new Map<Id, Decimal>();
        Map<Id, Date> customerUnitGlDateMap = new Map<Id, Date>();
        
        for (Object obj : customerUnitMap) {
            Map<String, Object> customerUnitData = (Map<String, Object>) obj;
            
            Id customerId = customerUnitData.containsKey('id') ? (Id) customerUnitData.get('id') : null;
            Decimal amount = customerUnitData.containsKey('receiptAmount') ? Decimal.valueOf(customerUnitData.get('receiptAmount').toString()) : null;
            String glDateString = customerUnitData.containsKey('glDate') ? (String) customerUnitData.get('glDate') : null;
            Date glDate = glDateString != null ? Date.valueOf(glDateString) : null;
            
            
            if (customerId != null && amount != null) {
                customerUnitAmountMap.put(customerId, amount);
            }
            if (customerId != null && glDate != null) {
                customerUnitGlDateMap.put(customerId, glDate);
            }
        }
   
        List<Receipt__c> existingReceipt = [SELECT Id, Receipt_Mode__c, Receipt_Date__c, GL_Date__c, Unidentified__c, Depositor_Name__c,
                                            Payment_Reference__c, Mode_of_Payment__c, Receipt_Method_ID__c, Receipt_Amount_Number__c,
                                            Currency__c, Purpose_of_Payment__c, Description__c, Operating_Unit__c, Receipt_Type__c,
                                            Bank_Transfer_Date__c, Bank_Trxn__c, Cheque__c, Cheque_Date__c,Cheque_Type__c, Void__c
                                            FROM Receipt__c WHERE Id = :receiptId];
        Receipt__c updateReceipt = new Receipt__c();
        updateReceipt.Id = receiptId;
        updateReceipt.Unidentified__c = false;
        updateReceipt.Void__c = true;
        updateReceipt.Sync_Receipt_Reversal_to_Oracle__c = true;
        if (existingReceipt.isEmpty()) {
            resultRec.successOrErrorMsg = 'Receipt not found.';
            return resultRec;
        }
        
        List<Receipt__c> newReceipts = new List<Receipt__c>();
        
        for (Customer_Unit__c cuRec : customerUnitsRec) {
            Receipt__c newReceipt = new Receipt__c();
            newReceipt.Receipt_Mode__c = existingReceipt[0].Receipt_Mode__c != null ? existingReceipt[0].Receipt_Mode__c : '';            
            newReceipt.Depositor_Name__c = existingReceipt[0].Depositor_Name__c != null ? existingReceipt[0].Depositor_Name__c : '';
            newReceipt.Payment_Reference__c = existingReceipt[0].Payment_Reference__c != null ? existingReceipt[0].Payment_Reference__c : '';
            newReceipt.Receipt_Method_ID__c = existingReceipt[0].Receipt_Method_ID__c != null ? existingReceipt[0].Receipt_Method_ID__c : '';      
            newReceipt.Currency__c = existingReceipt[0].Currency__c != null ? existingReceipt[0].Currency__c : '';
            newReceipt.Purpose_of_Payment__c = existingReceipt[0].Purpose_of_Payment__c != null ? existingReceipt[0].Purpose_of_Payment__c : '';
            newReceipt.Description__c = existingReceipt[0].Description__c != null ? existingReceipt[0].Description__c : '';
            newReceipt.Mode_of_Payment__c = existingReceipt[0].Mode_of_Payment__c != null ? existingReceipt[0].Mode_of_Payment__c : '';
            if(newReceipt.Mode_of_Payment__c == 'Bank Transfer'){
                newReceipt.Bank_Transfer_Date__c = existingReceipt[0].Bank_Transfer_Date__c != null ? existingReceipt[0].Bank_Transfer_Date__c:date.today();
                newReceipt.Bank_Trxn__c = existingReceipt[0].Bank_Trxn__c != null ? existingReceipt[0].Bank_Trxn__c : '';
            }else if(newReceipt.Mode_of_Payment__c == 'Cheque'){
                newReceipt.Cheque__c = existingReceipt[0].Cheque__c != null ? existingReceipt[0].Cheque__c : '';
                newReceipt.Cheque_Date__c = existingReceipt[0].Cheque_Date__c != null ? existingReceipt[0].Cheque_Date__c : date.today();
                newReceipt.Cheque_Type__c = existingReceipt[0].Cheque_Type__c != null ? existingReceipt[0].Cheque_Type__c : '';
            }
            newReceipt.Receipt_Date__c = date.today();
            newReceipt.GL_Date__c = customerUnitGlDateMap.get(cuRec.Id) != null ? customerUnitGlDateMap.get(cuRec.Id) : date.today();
            newReceipt.Unidentified__c = false;
            newReceipt.Receipt_Amount_Number__c = customerUnitAmountMap.get(cuRec.Id) != null ? customerUnitAmountMap.get(cuRec.Id) : 0;
            newReceipt.Sales_Booking__c = cuRec.Sales_Booking__c;
            newReceipt.Sync_Receipt_to_Oracle__c = true;
            newReceipt.Customer_Unit__c = cuRec.Id;
            newreceipt.Unidentified_Receipt__c = receiptId;
                
            newReceipts.add(newReceipt);
        }
        
       if (!newReceipts.isEmpty()) {      
            try {
                insert newReceipts;
                update updateReceipt;
                /*Set<Id> receiptIds = new Set<Id>();
                for (Receipt__c receipt : newReceipts) {
                    receiptIds.add(receipt.Id);
                }*/
                resultRec.responseMsg = 'success';
                resultRec.successOrErrorMsg = 'Receipt Created successfully.';
                /*System.debug('::::: After receiptRec Update :::::');
                checkUpdatedReceiptAmount(receiptIds);
                syncIdentifiedReceiptWithOracle(receiptIds);*/
            } catch (Exception e) {
                resultRec.responseMsg = 'error';
                resultRec.successOrErrorMsg = e.getMessage();
                return resultRec;
            }
       }
            return resultRec;
    }

    
    
    
   /* @future(callout=true)
    public static void getUpdatedCurrencyConversion(string receiptId){
        list<Receipt__c> ReceiptsToUpdate = new list<Receipt__c>();
        System.debug('::::: Inside getUpdatedCurrencyConversion ::::: ');
        for(Receipt__c rec : [SELECT Id, Name,Sales_Booking__c ,Exchange_Rate__c, Exchange_Rate_Date__c,GL_Date__c ,Currency__c,Sales_Booking__r.Project__r.Project_Currency__c  
                              FROM Receipt__c 
                              WHERE Id =:receiptId]){
                                  System.debug('Inside getUpdatedCurrencyConversion FOR ::::: ');      
                                  httpResponse response = OracleCallouts.getConversion(rec.Currency__c,rec.GL_Date__c );
                                  if(response.getStatusCode() == 200){
                                      list<object> parsedResponse = (list<object>)JSON.deserializeUntyped(response.getBody());  
                                      System.debug('parsedResponse ::::: '+ parsedResponse);                    
                                      if(parsedResponse != null){
                                          for(object obj : parsedResponse){
                                              map<string,object> obj1 = (map<string,object>)obj;
                                              if(obj1.get('TO_CURRENCY') == rec.Sales_Booking__r.Project__r.Project_Currency__c){
                                                  rec.Exchange_Rate_Date__c = date.today();
                                                  rec.Exchange_Rate__c  = decimal.valueOf(string.valueOf(obj1.get('CONVERSION_RATE'))).setScale(6); 
                                                  ReceiptsToUpdate.add(rec);
                                              }
                                          }
                                      }
                                  }
                              }
        if(!ReceiptsToUpdate.isEmpty()){
            update ReceiptsToUpdate;
        }
    }*/
    
    /*@future(callout=true)
    public static void syncIdentifiedReceiptWithOracle(Set<Id> receiptIds){
        System.debug('::::: Inside syncIdentifiedReceiptWithOracle ::::: ');
        List<Receipt__c> rcptRecord = [SELECT Id, Oracle_Number__c, Reversal_GL_Date__c, Operating_Unit__r.Name, Customer_Unit__c, 
                                 Customer_Unit__r.Account__r.AccountNumber, Customer_Unit__r.Customer_Code__c,
                                 Customer_Unit__r.Inventory__r.Unit_Code__c, Sales_Booking__r.Name
                                 FROM Receipt__c 
                                 WHERE Id IN:receiptIds];
                                 List<OracleCalloutsWrapper.IdentifiedReceipt> listwrapper = new List<OracleCalloutsWrapper.IdentifiedReceipt>();
        HttpResponse response = new HttpResponse();
        for(Receipt__c receipt:rcptRecord){
         OracleCalloutsWrapper.IdentifiedReceipt wrapper = new OracleCalloutsWrapper.IdentifiedReceipt();
        wrapper.sfCustomerNumber = receipt.Customer_Unit__r.Account__r.AccountNumber;
        wrapper.oracleReceiptId = receipt.Oracle_Number__c;
        wrapper.ouName = receipt.Operating_Unit__r.Name;
        wrapper.registrationId = receipt.Customer_Unit__r.Customer_Code__c;
        wrapper.registrationNumber = receipt.Sales_Booking__r.Name;
        wrapper.unitNumber = receipt.Customer_Unit__r.Inventory__r.Unit_Code__c;
        /*if(rcptRecord.Reversal_GL_Date__c != NULL){
DateTime glDateTime = DateTime.newInstance(rcptRecord.Reversal_GL_Date__c.year(), rcptRecord.Reversal_GL_Date__c.month(), rcptRecord.Reversal_GL_Date__c.day());
String glformattedDate = glDateTime.format('dd')+'-'+glDateTime.format('MMMM').left(3).toUpperCase()+'-'+glDateTime.format('yyyy');
wrapper.ReversalGlDate = glformattedDate;
}//
        
        
        listwrapper.add(wrapper);
        }
       
        response = OracleCallouts.identifiedReceipt(listWrapper);
        if(response.getStatusCode() == 200){
            list<object> parsedResponse = (list<object>)JSON.deserializeUntyped(response.getBody());
            system.debug('parsedResponse '+parsedResponse);
            for(Id receiptId : receiptIds){
             Exception__c excSucc = Logger.createSObjectLog('DEBUG',json.serialize(listWrapper),response.getBody(),'StatusCode: 200', receiptId,'ConvertReceiptToIdentified','syncIdentifiedReceiptWithOracle',true);
            }
           
        } else {
            String message = 'Error while Syncing Identified Receipts.';
            for(Id receiptId : receiptIds){
            Exception__c exc = Logger.createSObjectLog('ERROR',json.serialize(listWrapper),response.getBody(),message, receiptId,'ConvertReceiptToIdentified','syncIdentifiedReceiptWithOracle',true);
            }
        }
    }*/
    
    public static void checkUpdatedReceiptAmount(Set<Id> receiptIds){
        list<Receipt__c> ReceiptsToUpdates = new list<Receipt__c>();
        List<Receipt__c> rec = [SELECT Id, Name,Sales_Booking__c, Exchange_Rate__c  , Currency__c,Sales_Booking__r.Project__r.Project_Currency__c,
                          EOI__c, EOI__r.Project__r.Project_Currency__c
                          FROM Receipt__c WHERE ID IN: receiptIds];
        for(Receipt__c receipt : rec){
         if(receipt.Sales_Booking__r != null && receipt.Currency__c != receipt.Sales_Booking__r.Project__r.Project_Currency__c){
            //getUpdatedCurrencyConversion(receipt.Id);
        }
        else if(receipt.Sales_Booking__r != null && receipt.Currency__c == receipt.Sales_Booking__r.Project__r.Project_Currency__c){
            receipt.Exchange_Rate__c = 1;
            receipt.Exchange_Rate_Date__c = date.today();
            
        }
       ReceiptsToUpdates.add(receipt);
        }
        if(!ReceiptsToUpdates.isEmpty()){
            update ReceiptsToUpdates;
        }
    }

    @AuraEnabled(cacheable=true)
    Public static list<case> validateSR_Exists(Id receiptId)
    {
        String[] SR_IgnoreStatuses = new String[]{'Rejected', 'Closed'};
        return [SELECT ID, Sales_booking__c, Status FROM Case WHERE Receipt__c = :receiptId AND RecordType.developerName = 'Receipt_under_Due_Diligence' AND Status NOT IN :SR_IgnoreStatuses]; //Status IN : SR_ActiveStatuses AND
    }
    
    public class Result {
        @AuraEnabled
        public String responseMsg { get;set; }
        @AuraEnabled
        public String successOrErrorMsg { get;set; }
        @AuraEnabled
        public List<Account> accountList { get;set; }
        @AuraEnabled
        public List<Inventory__c> inventoryList { get;set; }
    }
    

}