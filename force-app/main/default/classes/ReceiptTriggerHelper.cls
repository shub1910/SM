public class ReceiptTriggerHelper {
    private static final List<String> ThirdPary_PAYMENT_MODE_LIST  = (AppSetting__mdt.getInstance('Third_Party_MOP').Long_Text_Area_Value__c).split(',');
    public static Boolean skipPdcCreation = false;
    public ReceiptTriggerHelper() {
    }
    
    // Wrapper class to bulkify parameters and avoid DML inside loops
    public class AMLCaseWrapper {
        public String receiptId;
        public String customerUnitId;
        public Boolean isFromConvertButton;
        public String customerRepresentativeName;
        public Boolean crossedUnidentifiedLimit;
        
        public AMLCaseWrapper(String receiptId, String customerUnitId, Boolean isFromConvertButton) {
            this(receiptId, customerUnitId, isFromConvertButton, null);
        }

        public AMLCaseWrapper(String receiptId, String customerUnitId, Boolean isFromConvertButton, String customerRepresentativeName) {
            this(receiptId, customerUnitId, isFromConvertButton, customerRepresentativeName, false);
        }

        public AMLCaseWrapper(String receiptId, String customerUnitId, Boolean isFromConvertButton, String customerRepresentativeName, Boolean crossedUnidentifiedLimit) {
            this.receiptId = receiptId;
            this.customerUnitId = customerUnitId;
            this.isFromConvertButton = isFromConvertButton;
            this.customerRepresentativeName = customerRepresentativeName;
            this.crossedUnidentifiedLimit = crossedUnidentifiedLimit;
        }
    }
    
    public static String createAMLCaseForReceipt(String receiptId, String customerUnitId, Boolean isFromConvertButton) {
        return createAMLCaseForReceipt(receiptId, customerUnitId, isFromConvertButton, null);
    }

    public static String createAMLCaseForReceipt(String receiptId, String customerUnitId, Boolean isFromConvertButton, String customerRepresentativeName) {
        return createAMLCaseForReceipt(receiptId, customerUnitId, isFromConvertButton, customerRepresentativeName, false);
    }

    public static String createAMLCaseForReceipt(String receiptId, String customerUnitId, Boolean isFromConvertButton, String customerRepresentativeName, Boolean crossedUnidentifiedLimit) {
        AMLCaseWrapper wrapper = new AMLCaseWrapper(receiptId, customerUnitId, isFromConvertButton, customerRepresentativeName, crossedUnidentifiedLimit);
        Map<String, String> results = createAMLCaseForReceipts(new List<AMLCaseWrapper>{wrapper});
        return results.get(receiptId);
    }
    
    // Bulkified method to create AML Cases and update Receipts efficiently
    public static Map<String, String> createAMLCaseForReceipts(List<AMLCaseWrapper> wrappers) {
        Map<String, String> results = new Map<String, String>();
        
        // Extract all unique Customer Unit IDs to perform a single bulk query
        Set<String> cuIds = new Set<String>();
        for (AMLCaseWrapper w : wrappers) {
            if (w.customerUnitId != null) {
                cuIds.add(w.customerUnitId);
            }
        }
        
        // Query all related Customer Units and their parent data at once
        Map<Id, Customer_Unit__c> cuMap = new Map<Id, Customer_Unit__c>([
            SELECT Id, Name, Account__c, Account__r.Name, Account__r.AccountNumber,
                   Inventory__r.Unit_Code__c, Customer_Code__c, Sales_Booking__c,
                   Sales_Booking__r.Name, Sales_Booking__r.Project__c,
                   Sales_Booking__r.Account__c, Sales_Booking__r.Account__r.Name,
                   Sales_booking__r.Only_UAE_based_Bank_Transfer_Cheque__c, Sent__c,
                   Block_Financial_Transactions__c, Sales_Booking__r.Deal_Submission_Date__c
            FROM Customer_Unit__c WHERE Id IN :cuIds
        ]);
        
        Id rtId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Receipt Allocation')?.getRecordTypeId();
        
        List<Case> casesToInsert = new List<Case>();
        List<Receipt__c> receiptsToUpdate = new List<Receipt__c>();
        
        // Build the Case and Receipt memory objects for DML
        for (AMLCaseWrapper w : wrappers) {
            Customer_Unit__c cu = cuMap.get(w.customerUnitId);
            if (cu == null) {
                results.put(w.receiptId, 'Customer Unit not found');
                continue;
            }
            
            Case amlCase = new Case();
            if (rtId != null) amlCase.RecordTypeId = rtId;
            amlCase.AccountId = cu.Account__c;
            
            Boolean crossedUnidentifiedLimit = w.crossedUnidentifiedLimit == true;

            // Set dynamic status based on whether it was invoked via UI Button or Trigger
            if (w.isFromConvertButton) {
                if (crossedUnidentifiedLimit) {
                    amlCase.Status = 'Pending with Finance Manager';
                } else {
                    amlCase.Status = 'Pending with Collection';
                }
            } else {
                if (crossedUnidentifiedLimit) {
                    amlCase.Status = 'Pending with Finance Manager';
            } else {
                amlCase.Status = 'Pending with Finance';
            }
            }
            
            amlCase.Existing_Customer_Unit__c = cu.Id;
            amlCase.Sales_booking__c = cu.Sales_Booking__c;
            amlCase.Receipt__c = w.receiptId;
            amlCase.Subject = 'SR - Receipt Allocation';
            if (String.isNotBlank(w.customerRepresentativeName)) {
                amlCase.Customer_Representative_Name__c = w.customerRepresentativeName;
            }
            casesToInsert.add(amlCase);
            
            Receipt__c rec = new Receipt__c(Id = w.receiptId);
            rec.put('AML_Case_Status__c', 'In-Progress');
            receiptsToUpdate.add(rec);
            
            results.put(w.receiptId, 'success');
        }
        
        // Execute DML outside the loop for bulkification safety
        if (!casesToInsert.isEmpty()) {
            insert casesToInsert;
        }
        if (!receiptsToUpdate.isEmpty()) {
            update receiptsToUpdate;
        }
        
        return results;
    }

    public static void handleAMLCaseCreation(List<Receipt__c> newReceipts, Map<Id, Receipt__c> oldMap) {
        List<Receipt__c> receiptsWithoutCU = new List<Receipt__c>();
        Set<String> suggestedSBs = new Set<String>();
        List<AMLCaseWrapper> wrappersToProcess = new List<AMLCaseWrapper>();
        
        // Identify valid receipts for AML case creation
        for (Receipt__c receipt : newReceipts) {
            Receipt__c oldReceipt = oldMap.get(receipt.Id);
            if (receipt.Third_Party_Validation_Requested__c == true && 
                oldReceipt.Third_Party_Validation_Requested__c == false &&
                ThirdPary_PAYMENT_MODE_LIST.contains(receipt.Mode_of_Payment__c)) {
                
                if (receipt.Customer_Unit__c != null) {
                    // Instantly wrap receipts that already have a Customer Unit
                    wrappersToProcess.add(new AMLCaseWrapper(receipt.Id, receipt.Customer_Unit__c, false, receipt.Third_Party_Customer_Name__c, receipt.Crossed_Unidentified_Limit__c));
                } else if (String.isNotBlank(receipt.Suggested_SB__c)) {
                    // Collect receipts that are missing a CU but contain a Suggested SB string
                    receiptsWithoutCU.add(receipt);
                    suggestedSBs.add(receipt.Suggested_SB__c);
                }
            }
        }
        
        if (!receiptsWithoutCU.isEmpty()) {
            // Map the Suggested SB string directly to their corresponding Active Customer Unit Ids
            Map<String, Id> sbNumToCuMap = new Map<String, Id>();
            for (Customer_Unit__c cu : [SELECT Id, Sales_Booking__r.SB_Number__c FROM Customer_Unit__c WHERE Sales_Booking__r.SB_Number__c IN :suggestedSBs AND Unit_Active__c = 'Yes']) {
                if (!sbNumToCuMap.containsKey(cu.Sales_Booking__r.SB_Number__c)) {
                    sbNumToCuMap.put(cu.Sales_Booking__r.SB_Number__c, cu.Id);
                }
            }

            for (Receipt__c receipt : receiptsWithoutCU) {
                Id cuId = sbNumToCuMap.get(receipt.Suggested_SB__c);
                
                if (cuId != null) {
                    // Wrap the dynamically found Customer Units for bulk processing
                    wrappersToProcess.add(new AMLCaseWrapper(receipt.Id, cuId, false, receipt.Third_Party_Customer_Name__c, receipt.Crossed_Unidentified_Limit__c));
                }
            }
        }
        
        // Fire off the bulk Case Creation payload
        if (!wrappersToProcess.isEmpty()) {
            createAMLCaseForReceipts(wrappersToProcess);
        }
    }
    
    public static void handleBounceCheck(List<Receipt__c> newReceipts, Map<Id, Receipt__c> oldMap){
        System.debug('RN inside handleBounceCheck');
        List<Case> casesToInsert = new List<Case>();
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        List<EmailMessage> emailMessagesToSave = new List<EmailMessage>();
        List<Group> lstCollectionQue = [SELECT Id FROM Group WHERE DeveloperName = 'Collection_Queue' LIMIT 1];
        
        
        Set<Id> validRecieptsIds = new Set<Id>();
        for(Receipt__c receipt : newReceipts) {
            Receipt__c oldreceipt = oldMap.get(receipt.Id);
            if(String.isNotBlank(receipt.Oracle_Receipt_Status__c) && receipt.Oracle_Receipt_Status__c == 'BOUNCED' &&  oldreceipt.Oracle_Receipt_Status__c != receipt.Oracle_Receipt_Status__c ){
                validRecieptsIds.add(receipt.Id);
            }
        }
        Map<Id,Id> mapRecieptPdcMap = new Map<Id,Id>();
        for(PDC__c objPDC : [Select Id,Receipt__c from PDC__c where Receipt__c IN : validRecieptsIds]){
            mapRecieptPdcMap.put(objPDC.Receipt__c,objPDC.Id);
        }
        
        for(Receipt__c receipt : newReceipts) {
            Receipt__c oldreceipt = oldMap.get(receipt.Id);
            if(String.isNotBlank(receipt.Oracle_Receipt_Status__c) && receipt.Oracle_Receipt_Status__c == 'BOUNCED' &&  oldreceipt.Oracle_Receipt_Status__c != receipt.Oracle_Receipt_Status__c ){
                Customer_Unit__c objCU = [Select Id,Sales_Booking__r.Account__c,Sales_Booking__r.Account__r.Email_Address__c 
                                          from Customer_Unit__c Where Id =: receipt.Customer_Unit__c LIMIT 1];
                
                
                
                
                Case bounceCase = new Case(
                    RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
                    .get('Bounce_Cheque').getRecordTypeId(),
                    Receipt__c = receipt.Id,
                    PDC__c = mapRecieptPdcMap.containsKey(receipt.Id)? mapRecieptPdcMap.get(receipt.Id):null,
                    OwnerId = lstCollectionQue[0].Id,
                    Status = 'Pending with Collection',
                    Priority = 'High',
                    AccountId = objCU.Sales_Booking__r.Account__c,
                    Existing_Customer_Unit__c = receipt.Customer_Unit__c
                );
                casesToInsert.add(bounceCase);
                
                
                /*
if(objCU.Sales_Booking__r.Account__r.Email_Address__c != null) {
String emailBody = createEmailBody(receipt, objCU);
Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
email.setToAddresses(new String[] { objCU.Sales_Booking__r.Account__r.Email_Address__c });
email.setSubject('Important Notice: Bounce Cheque Notification');
email.setPlainTextBody(emailBody);
email.setSaveAsActivity(false);
emailsToSend.add(email);

// Prepare EmailMessage record to be saved after Case creation
EmailMessage emailMsg = new EmailMessage();
emailMsg.FromAddress = UserInfo.getUserEmail();
emailMsg.ToAddress = objCU.Sales_Booking__r.Account__r.Email_Address__c;
emailMsg.Subject = 'Important Notice: Bounce Cheque Notification';
emailMsg.HtmlBody = emailBody;
emailMsg.Status = '3'; // Sent status
emailMsg.RelatedToId = objCU.Sales_Booking__r.Account__c; // Associate with Account
emailMessagesToSave.add(emailMsg);
}
*/
            }
        }
        
        system.debug('casesToInsert>>'+casesToInsert);
        
        if(!casesToInsert.isEmpty()) {
            try {
                insert casesToInsert;
                List<Case> casesToUpdate = [Select Id,OwnerId,CaseNumber,Receipt__c,Receipt__r.id,Receipt__r.Customer_Unit__c, Receipt__r.Customer_Unit__r.Project__c, Receipt__r.Customer_Unit__r.Sales_Booking__c from Case Where Id IN :casesToInsert];
                
                List<Id> projectIdLst = new list<ID>();
                
                // Update case subjects
                for(Case objCase : casesToUpdate){
                    objCase.Subject = 'Bounce Cheque Case - ' + objCase.CaseNumber;
                    projectIdLst.add(objCase.Receipt__r.Customer_Unit__r.Project__c); 
                }
                update casesToUpdate;
                system.debug('casesToUpdate>>'+casesToUpdate);
                
                Map<id,Transaction_Type__c> ProjetDMTRansMAp =  new Map<id,Transaction_Type__c>();
                List<Transaction_Type__c> transLst= [select SF_Transaction_Type_Name__c,Project__c from Transaction_Type__c where  Transaction_Category__c='Debit Note' and Project__c=:projectIdLst]; 
                for(Transaction_Type__c tran: transLst){
                    ProjetDMTRansMAp.put(tran.Project__c,tran);
                }
                
                // Create tasks
                List<Task> lsttasktoUpdate = new List<Task>();
                List<Debit_Memo__c> lstDMtoUpdate = new List<Debit_Memo__c>();
                Id TaskRecordtypeId = Schema.SObjectType.Task.getRecordTypeInfosByName()
                    .get('Bounce Cheque')?.getRecordTypeId();
                
                system.debug('Create Task >>>>');
                
                for(Case objCase : casesToUpdate){
                    Task newTask = new Task(
                        recordtypeId = TaskRecordtypeId,
                        Assigned_Department__c = 'Collection',
                        OwnerId = objCase.OwnerId,
                        Status = 'Open',
                        Task_Type__c = 'Bounce Cheque',
                        Subject = 'Contact the customer for bounced cheque' + ' - ' + objCase.CaseNumber,
                        ActivityDate = System.today().addDays(1),
                        WhatId = objCase.Id
                    );
                    lsttasktoUpdate.add(newTask);
                    // Create DM on bounce
                    Debit_Memo__c  dm = new Debit_Memo__c(
                        Receipt__c = objCase.Receipt__r.Id,
                        Debit_Amount_Number__c=500,
                        Debit_Memo_Category__c= 'Proforma',
                        Synch_Debit_Memo_to_Oracle__c = false,
                        Debit_Memo_Type__c = 'Penalty on Bounced Cheque',
                        Currency__c='AED',
                        Customer_Unit__c=objCase.Receipt__r.Customer_Unit__c,
                        Case__c=objCase.Id,
                        Transaction_Type1__c=ProjetDMTRansMAp.get(objCase.Receipt__r.Customer_Unit__r.Project__c).id,
                        Debit_Memo_Date__c=System.today(),
                        GL_Date__c=System.today(),
                        Sales_Booking__c=objCase.Receipt__r.Customer_Unit__r.Sales_Booking__c
                    );
                    lstDMtoUpdate.add(dm);
                }
                
                system.debug('lsttasktoUpdate>>'+lsttasktoUpdate);
                insert lsttasktoUpdate;
                insert lstDMtoUpdate;
                
                
                
                
                // Send emails and save email messages
                if(!emailsToSend.isEmpty()) {
                    //Messaging.sendEmail(emailsToSend); //Disabled_Email_Activity - 01/08/2025
                    insert emailMessagesToSave;
                }
                
            } catch(Exception e) {
                System.debug('Error processing bounce Cheque cases: ' + e.getMessage());
                // Consider implementing proper error handling/logging here
            }
        }
    }
    
    /*
private static String createEmailBody(Receipt__c receipt, Customer_Unit__c customerUnit) {
String emailBody = '<html><body>';
emailBody += '<p>Dear Valued Customer,</p>';
emailBody += '<p>This is to inform you that your cheque has been returned by the bank:</p>';
emailBody += '<ul>';
emailBody += '<li>Cheque Number: ' + receipt.Cheque__c + '</li>';
emailBody += '<li>Cheque Amount: ' + receipt.Receipt_Amount_Number__c + '</li>';
emailBody += '<li>Cheque Date: ' + receipt.Cheque_Date__c?.format() + '</li>';
emailBody += '</ul>';
emailBody += '<p>Please contact our collection department immediately to resolve this matter.</p>';
emailBody += '<p>Best Regards,<br/>Collection Department</p>';
emailBody += '</body></html>';
return emailBody;
}*/
    
    public static void syncToOracle(Map<Id, Receipt__c> newMap, Map<Id, Receipt__c> oldMap){
        List<Id> IdentifiedreceiptIds = new List<Id>();
        List<Id> UnIdentifiedreceiptIds = new List<Id>();
        
        List<Receipt__c> Identifiedreceipts = new List<Receipt__c>();
        List<Receipt__c> UnIdentifiedreceipts = new List<Receipt__c>();
        List<Receipt__c> ReversalIdentifiedreceipts = new List<Receipt__c>();
        List<Receipt__c> ReversalUnIdentifiedreceipts = new List<Receipt__c>();
        List<Receipt__c> Reversedreceipts = new List<Receipt__c>();
        
        for(Receipt__c rec : newMap.values()){
            if(rec.Cheque_Type__c != 'PDC' && rec.Is_Migrated__c ==false ){
                

                
                if(
                    (oldMap == null && (rec.Sync_Receipt_to_Oracle__c == true || rec.Sync_Unidentified_Receipt_to_Oracle__c == true )) || 
                    (oldMap != null && rec.Sync_Unidentified_Receipt_to_Oracle__c == true && oldMap.get(rec.Id).Sync_Unidentified_Receipt_to_Oracle__c==false ) ||
                    (oldMap != null && rec.Sync_Receipt_to_Oracle__c == true && oldMap.get(rec.Id).Sync_Receipt_to_Oracle__c==false ) ||
                    (oldMap != null && (rec.Sync_Unidentified_Receipt_to_Oracle__c == true || rec.Sync_Receipt_to_Oracle__c == true) && rec.Cheque_Type__c == 'CDC' && oldMap.get(rec.Id).Cheque_Type__c=='PDC' )||
                    (oldMap != null && (rec.Sync_Unidentified_Receipt_to_Oracle__c == true || rec.Sync_Receipt_to_Oracle__c == true) && rec.Customer_KYC_Due__c == false && oldMap.get(rec.Id).Customer_KYC_Due__c== true )||
                    (oldMap != null && rec.AML_Case_Status__c == 'Completed' && oldMap.get(rec.Id).AML_Case_Status__c != 'Completed' && (rec.Sync_Unidentified_Receipt_to_Oracle__c == true || rec.Sync_Receipt_to_Oracle__c == true))
                ){
                    System.Debug('Inside Sync_Receipt_to_Oracle__c');
                    //UnIdentified
                    if(rec.Unidentified__c==true || rec.Customer_KYC_Due__c==true ){// UnIdentified
                        UnIdentifiedreceiptIds.add(rec.Id);
                        UnIdentifiedreceipts.add(rec);
                        
                    }
                    else if(rec.Unidentified__c==false ){// //Identified
                        IdentifiedreceiptIds.add(rec.Id);
                        Identifiedreceipts.add(rec);
                    }
                    //Reciept Appy and Upaply id from Transaction record.   
                }
                //Below 
                if( ((String.isNotBlank(rec.OIC_Paas_Id__c) && rec.OIC_Paas_Id__c != '-1') || (String.isNotBlank(rec.UnIdentifed_OIC_Paas_Id__c) && rec.UnIdentifed_OIC_Paas_Id__c != '-1')) && (
                    (rec.Is_Receipt_Reversed__c == true && rec.Sync_Receipt_Reversal_to_Oracle__c == true && oldMap != null &&  oldMap.get(rec.Id).Sync_Receipt_Reversal_to_Oracle__c == false) ||
                    ((rec.Sync_Receipt_to_Oracle__c == true || rec.Sync_Unidentified_Receipt_to_Oracle__c == true) && rec.Oracle_Receipt_Status__c == 'BOUNCED' && oldMap != null &&  oldMap.get(rec.Id).Oracle_Receipt_Status__c == 'CLEARED'))                     
                  ){
                      System.Debug('Inside Sync_Receipt_Reversal_to_Oracle__c');
                      if(rec.Is_Receipt_Reversed__c == true && rec.Sync_Receipt_Reversal_to_Oracle__c == true) {
                          if(rec.Unidentified__c==true  || rec.Customer_KYC_Due__c==true) {// UnIdentified
                              ReversalUnIdentifiedreceipts.add(rec);
                          }
                          else if(rec.Unidentified__c==false ){// //Identified
                              ReversalIdentifiedreceipts.add(rec);
                          }
                      }
                      else {
                      if(rec.Unidentified__c==true  || rec.Customer_KYC_Due__c==true){// UnIdentified
                          UnIdentifiedreceiptIds.add(rec.Id);
                          UnIdentifiedreceipts.add(rec);
                      }
                      else if(rec.Unidentified__c==false ){// //Identified
                          IdentifiedreceiptIds.add(rec.Id);
                          Identifiedreceipts.add(rec);
                      }
                      }
                      //Reciept Appy and Upaply id from Transaction record.   
                  }
            }
            
            
        }
        /*
if(!UnIdentifiedreceiptIds.isEmpty()){
System.debug('UnIdentifiedreceiptIds ==>'+ JSON.serialize(UnIdentifiedreceiptIds));
OracleCalloutController.GLRecieptUnidentifiedCalloutAsync(UnIdentifiedreceiptIds);
}
if(!IdentifiedreceiptIds.isEmpty()){
System.debug('IdentifiedreceiptIds ==>'+ JSON.serialize(IdentifiedreceiptIds));

OracleCalloutController.GLRecieptIdentifiedCalloutAsync(IdentifiedreceiptIds);
}
*/
        system.debug('UnIdentifiedreceipts>>'+UnIdentifiedreceipts.size());
        if(!UnIdentifiedreceipts.isEmpty() ){
            IntegrationService.handleIntegrations('RecieptUnidentifiedGLSync_2Oracle', UnIdentifiedreceipts);
        } 
        
        system.debug('Identifiedreceipts>>'+Identifiedreceipts.size());
        if(!Identifiedreceipts.isEmpty() ){
            IntegrationService.handleIntegrations('RecieptIdentifiedGLSync_2Oracle', Identifiedreceipts);
        }
        
        if(!ReversalUnIdentifiedreceipts.isEmpty() ){
            IntegrationService.handleIntegrations('RecieptReversalUnidentifiedGLSync_2Oracle', ReversalUnIdentifiedreceipts);
        }
        
        if(!ReversalIdentifiedreceipts.isEmpty() ){
            IntegrationService.handleIntegrations('RecieptReversalIdentifiedGLSync_2Oracle', ReversalIdentifiedreceipts);
        }
    }
    
    public static void updateExchangeRateAndDate(List<Receipt__c> recordNewList){
        System.Debug('Inside updateExchangeRateAndDate ==>');
        Set<String>  currenciesOtherThanAED= new Set<String>();
        Map<Id,Date> mapOfReceiptToValueDate = new  Map<Id,Date>();
        Set<Id> creditCardBankTransactionIds = getCreditCardBankTransactionIds(recordNewList);
        for(Receipt__c rec : recordNewList) { //&& rec.Exchange_Rate_Type__c !='User'
            if(rec.Currency__c != null && rec.Currency__c != '' && rec.Currency__c != 'AED') {
                Date receiptValueDate = rec.GL_Date_Unidentified__c != null ? rec.GL_Date_Unidentified__c : rec.GL_Date__c != null ? rec.GL_Date__c : rec.Receipt_Date__c;
                mapOfReceiptToValueDate.put(rec.Id,receiptValueDate);  
                System.Debug('Inside Currency checks');
                if(rec.Currency__c != 'AED' && rec.Exchange_Rate_Type__c == 'Corporate') {
                    currenciesOtherThanAED.add(rec.Currency__c);
                    rec.Exchange_Rate_Date__c = receiptValueDate;
                }
            } else {
                rec.Currency__c = 'AED';
                rec.Exchange_Rate__c = 1;
                if (!(creditCardBankTransactionIds.contains(rec.Bank_Transaction__c) && rec.Exchange_Rate_Date__c != null)) {
                rec.Exchange_Rate_Date__c = System.today();
                }
                rec.Exchange_Rate_Type__c ='Corporate';
            }
        }
        
        if(!currenciesOtherThanAED.isEmpty()) {
            System.Debug('Inside currenciesOtherThanAED ==>'+currenciesOtherThanAED);
            List<Currency_Conversion_Rate__c> currencyConversionDetails = new List<Currency_Conversion_Rate__c>();
            currencyConversionDetails = [SELECT Id, Name, From_Currency__c, Rate_Type__c, Rate__c,Rate_Date__c  FROM Currency_Conversion_Rate__c WHERE Rate_Type__c = 'Corporate' AND From_Currency__c IN: currenciesOtherThanAED AND Rate_Date__c =: mapOfReceiptToValueDate.values()];
            Map<String, Currency_Conversion_Rate__c> currencyToConversionDetail = new Map<String, Currency_Conversion_Rate__c>();
            if(!currencyConversionDetails.isEmpty()){
                for(Currency_Conversion_Rate__c currencyConversionDetail : currencyConversionDetails){
                    currencyToConversionDetail.put(currencyConversionDetail.From_Currency__c+'-'+currencyConversionDetail.Rate_Date__c, currencyConversionDetail);
                }
                for(Receipt__c rec : recordNewList){
                    if(rec.Currency__c != null && rec.Currency__c != ''){
                        System.Debug('Inside Currency checks 2');
                        Date receiptDate = mapOfReceiptToValueDate.get(rec.Id);
                        if(rec.Currency__c != 'AED' && rec.Exchange_Rate_Type__c == 'Corporate'){
                            rec.Exchange_Rate__c = currencyToConversionDetail.containsKey(rec.Currency__c+'-'+receiptDate) ? currencyToConversionDetail.get(rec.Currency__c+'-'+receiptDate).Rate__c : null;
                            rec.Exchange_Rate_Date__c = receiptDate;
                        }else if(rec.Currency__c == 'AED'){
                            rec.Exchange_Rate__c = 1;
                            rec.Exchange_Rate_Date__c = System.today();
                        }
                    }
                    
                }
            }
        }
        
    }
    
    private static Set<Id> getCreditCardBankTransactionIds(List<Receipt__c> receipts) {
        Set<Id> bankTransactionIds = new Set<Id>();
        for (Receipt__c rec : receipts) {
            if (rec.Bank_Transaction__c != null) {
                bankTransactionIds.add(rec.Bank_Transaction__c);
            }
        }

        Set<Id> creditCardBankTransactionIds = new Set<Id>();
        if (!bankTransactionIds.isEmpty()) {
            for (Bank_Transaction__c bt : [
                SELECT Id
                FROM Bank_Transaction__c
                WHERE Id IN :bankTransactionIds
                AND Transaction_Type__c = 'Credit Card Merchant Statement'
            ]) {
                creditCardBankTransactionIds.add(bt.Id);
            }
        }
        return creditCardBankTransactionIds;
    }
    
    public static void createPDC(Map<Id, Receipt__c> newMap, Map<Id, Receipt__c> oldMap){
        if (skipPdcCreation) {
             return;
        }
        List<PDC__c> PDCs = new List<PDC__c>();
        User us = [SELECT Id, Cashier__c, Finance_Team__c FROM User WHERE Id = :UserInfo.getUserId()];
        for(Receipt__c rec : newMap.values()){
            if((oldMap == null && rec.Cheque_Type__c == 'PDC' ) || 
               (oldMap != null && rec.Cheque_Type__c == 'PDC' && oldMap.get(rec.Id).Cheque_Type__c!='PDC' )){              
                   if(rec.Cheque__c!= null && rec.Cheque_Date__c!=null && rec.Receipt_Amount_Number__c !=null )
                   {
                       
                    PDC__c tPdc = new PDC__c();
                    tPdc.Cheque__c = rec.Cheque__c;
                    tPdc.Cheque_Amount__c = rec.Receipt_Amount_Number__c;
                    tPdc.Cheque_Date__c = rec.Cheque_Date__c;
                    tPdc.Inventory_cheque_status__c = 'Collected';
                    tPdc.Receipt__c = rec.id;
                    tPdc.Bank_Name__c = rec.Bank_Name__c;
                    tPdc.Customer_Unit__c = rec.Customer_Unit__c;
                    tPdc.Third_Party_Cheque__c  = rec.Third_Party_Cheque__c ;
                    tPdc.Pay_Against__c  = rec.Pay_Against__c ;
                    tPdc.Customer_Bank_Name__c = rec.Customer_Bank_Name__c;
                    tPdc.Routing_Number__c = rec.Routing_Number__c;
                    //tPdc.Inventory_cheque_status__c = 'Submitted to Finance';
                    tPdc.Third_Party_Customer_Name__c  = rec.Third_Party_Customer_Name__c;
                    tPdc.Cheque_Type__c = rec.Cheque_Type__c;
                    
                    if(us.Cashier__c == true){
                        tPdc.Inventory_cheque_status__c = 'Submitted to Cashier';
                    }
                        
                    else if(us.Finance_Team__c == true){
                        tPdc.Inventory_cheque_status__c = 'Submitted to Finance';
                    }
                    
                    PDCs.add(tPdc);
                       
                   }
               }        
        }
        if(!PDCs.isEmpty()){
            insert PDCs;
        }
        
    }
    
    
    // public static void submitForApproval(Map<Id, Receipt__c> newMap, Map<Id, Receipt__c> oldMap){
    //     System.debug('Inside the Submitfor approval 1');
    //     List<Approval.ProcessSubmitRequest> processSubmitRequests = new List<Approval.ProcessSubmitRequest>();
    //     Id userId = UserInfo.getUserId();
    //     for(Receipt__c rec : newMap.values()){
    //         if(oldMap == null && rec.Oracle_Receipt_Status__c == 'REMITTED' && rec.Cheque_Type__c != 'PDC' && rec.BTs_Receipt__c == false){
    //             System.debug('Inside the Submitfor approval 2');
    //             Approval.ProcessSubmitRequest req1 = new Approval.ProcessSubmitRequest();
    //             req1.setComments('Submitting request for approval.');
    //             req1.setObjectId(rec.id);
    
    //             // Submit on behalf of a specific submitter
    //             req1.setSubmitterId(userId); 
    
    //             // Submit the record to specific process and skip the criteria evaluation
    //             req1.setProcessDefinitionNameOrId('Receipt_Approval_Process');
    //             req1.setSkipEntryCriteria(true);
    
    //             processSubmitRequests.add(req1);
    //             // Submit the approval request for the account
    //             Approval.ProcessResult result = Approval.process(req1);
    //             System.Debug('Record '+rec);
    //             System.Debug('result '+result);
    //         }
    //     }       
    // }
    
    public static void submitForApproval(Map<Id, Receipt__c> newMap, Map<Id, Receipt__c> oldMap){
        
        List<Approval.ProcessSubmitRequest> processSubmitRequests = new List<Approval.ProcessSubmitRequest>();
        
        Id currentUserId = UserInfo.getUserId();
        Id submitterId;
        
        String currentUserName = [SELECT Name FROM User WHERE Id = :currentUserId LIMIT 1].Name;    
        Boolean isGuestUser = (currentUserName == 'Payment Redirect Site Guest User');
        
        if (isGuestUser) {
            
            String approvalUserId = System.Label.Receipt_Approval_User;
            
            
            User approver = [SELECT Id FROM User WHERE Id = :approvalUserId AND isActive = true LIMIT 1];
            system.debug('Approver ' + approver);
            // User approver = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND isActive = true LIMIT 1];
            submitterId = approver.Id;
        } else {
            submitterId = currentUserId;
        }
        
        
        for(Receipt__c rec : newMap.values()){
            
            if(oldMap == null && rec.Oracle_Receipt_Status__c == 'REMITTED' && rec.Cheque_Type__c != 'PDC' && rec.BTs_Receipt__c == false){
                
                Approval.ProcessSubmitRequest req1 = new Approval.ProcessSubmitRequest();
                req1.setComments('Submitting request for approval.');
                req1.setObjectId(rec.id);                
                req1.setSubmitterId(submitterId);                 
                req1.setProcessDefinitionNameOrId('Receipt_Approval_Process');
                req1.setSkipEntryCriteria(true);                
                processSubmitRequests.add(req1);
                
                Approval.ProcessResult result = Approval.process(req1);
                
                if (result.isSuccess()) {
                    System.debug('Record submitted for approval successfully!');
                } else {
                    System.debug('Approval submission failed.');
                }
                
            }
        }       
    }
    
    
    public static void checkValidGLDateForReceipt(List<Receipt__c> newList){
        System.Debug('Inside checkValidGLDateForReceipt');
        Utility.checkValidGLDateForSObjects('Receipt__c', newList);
    }
    
    
    /*
     * Instead id using this method use: CustomerUnitUtility.UpdateUnitRealizedCollection(UnitIdList,true);
     */
    public static void UpdateUnitRealizedCollection(List<String> unitIdList){
        List<Customer_unit__c> cuListToUpdate = new List<Customer_unit__c>();
        String labelValue = Label.Credit_Memo_Types_for_SOA;
        // Convert label string to list
        List<String> memoTypes = new List<String>();
        for (String ind : labelValue.split(',')) {
            memoTypes.add(ind.trim());
        }
        
        try{
            
            if(unitIdList != null && unitIdList.size() > 0){
                for(Customer_unit__c unit : [select id,
                                             (select id,Receipt_Amount_Project_Currency__c from Receipts__r where Oracle_Receipt_Status__c='CLEARED'),
                                             (select id,Credit_Amount_Number__c,Credit_Memo_Type__c  from Credit_Memos__r Where Credit_Memo_Type__c!=null),
                                             (select id,Debit_Amount_Number__c from Debit_Memos__r where Debit_Memo_Type__c in ('Fund Transfer','Customer Refund')) from 
                                             Customer_unit__c where id in:unitIdList and Unit_Active__c = 'Yes']){
                                                 Decimal realizedCollection = 0;
                                                 for(Receipt__c rec : unit.Receipts__r){
                                                     realizedCollection += rec.Receipt_Amount_Project_Currency__c != null ? rec.Receipt_Amount_Project_Currency__c : 0;
                                                 }
                                                 for(Credit_Memo__c cm : unit.Credit_Memos__r){
                                                     if(memoTypes.contains(cm.Credit_Memo_Type__c))
                                                         realizedCollection += cm.Credit_Amount_Number__c != null ? cm.Credit_Amount_Number__c : 0;
                                                 }
                                                 for(Debit_Memo__c db : unit.Debit_Memos__r){
                                                     realizedCollection -= db.Debit_Amount_Number__c != null ? db.Debit_Amount_Number__c : 0;
                                                 }
                                                 
                                                 unit.Realise_Collection__c = realizedCollection;
                                                 
                                                 
                                                 cuListToUpdate.add(unit);
                                                 
                                             }
                
            }
        }
        
        catch(Exception e) {
            System.debug('Error while calculating relalized amount: ' + e.getMessage());
            // Consider implementing proper error handling/logging here
        }
        
        if(cuListToUpdate.size() > 0) update cuListToUpdate;
    }
    
    
        
        public static void UpdateReceiptMethodName(List<Receipt__c> lstReceipt) {
            if (lstReceipt.isEmpty()) return;
        
            List<String> modeOfPaymentBUList = System.Label.Mode_Of_Payment_List_BU.split(',');       
            Set<Id> projectIds = new Set<Id>();
            Set<Id> businessUnitIds = new Set<Id>();
            Set<Id> receiptIdSet = new Set<Id>();
            Map<Id,Receipt__c> receiptMap = new Map<Id,Receipt__c>();
            List<Receipt__c> receiptToBeUpdatedList = new List<Receipt__c>();
        
            for (Receipt__c rec : lstReceipt) {
                if (rec.Receipt_Method_ID__c != null || rec.Bank_Transaction__c != null || rec.Cheque_Type__c == 'PDC')  {
                    continue;
                }
                receiptIdSet.add(rec.Id);
            }
            
            if(!receiptIdSet.isEmpty()) {
                    List<Receipt__c> receiptList = [Select Id,
                                                           Project__c,
                                                           Operating_Unit__c,
                                                           Project__r.Operating_Unit__c,
                                                           Sales_Booking__r.Project__r.Operating_Unit__c,
                                                           Customer_Unit__r.Project__r.Operating_Unit__c,
                                                           Sales_Booking__r.Project__c,
                                                           Customer_Unit__r.Project__c,
                                                           Receipt_Method_ID__c,
                                                           Mode_Of_Payment__c  
                                                    From Receipt__c
                                                Where Id IN: receiptIdSet];
                   if(receiptList != null && receiptList.size() > 0) {
                       for(Receipt__c rec : receiptList) {                                
                            Id buId = getEffectiveBusinessUnit(rec);
                            Id projId = getEffectiveProject(rec);                   
                            if (modeOfPaymentBUList.contains(rec.Mode_Of_Payment__c)) {
                                if (buId != null) businessUnitIds.add(buId);
                            } else if (projId != null) {
                                projectIds.add(projId);
                            }
                            receiptMap.put(rec.Id,rec);
                       }
                   }
                   if (projectIds.isEmpty() && businessUnitIds.isEmpty()) return;
                          
                    List<Receipt_Method__c> receiptMethodList = [
                        SELECT Id, Name, Receipt_Method_ID__c, Mode_Of_Payment__c, Project__c, Business_Unit__c
                        FROM Receipt_Method__c
                        WHERE (
                            (Project__c IN :projectIds) OR 
                            (Business_Unit__c IN :businessUnitIds)
                        )
                        AND Mode_of_Payment__c != NULL
                    ];
                
                    Map<String, Receipt_Method__c> receiptMethodMap = new Map<String, Receipt_Method__c>();
                    for (Receipt_Method__c rm : receiptMethodList) {
                        String mode = normalizeMode(rm.Mode_Of_Payment__c);
                
                        if (rm.Project__c != null)
                            receiptMethodMap.put(rm.Project__c + '-' + mode, rm);
                
                        if (rm.Business_Unit__c != null)
                            receiptMethodMap.put(rm.Business_Unit__c + '-' + mode, rm);
                    }
                
                    for (Receipt__c rec : lstReceipt) {
                        if (rec.Receipt_Method__c != null || String.isBlank(rec.Mode_Of_Payment__c) || rec.Bank_Transaction__c != null || rec.Cheque_Type__c == 'PDC')
                        continue;
                        Receipt__c objReceipt = receiptMap.get(rec.Id);
                        String mode = normalizeMode(objReceipt.Mode_Of_Payment__c);
                        Id buId = getEffectiveBusinessUnit(objReceipt);
                        Id projId = getEffectiveProject(objReceipt);
                
                        String key;
                        if (modeOfPaymentBUList.contains(objReceipt.Mode_Of_Payment__c)) {
                            if(buId != null) {
                                key = buId + '-' + mode;
                            }
                        }
                        else if (projId != null) {
                            key = projId + '-' + mode;
                        }
                        else {
                            continue;
                        }
                
                        if (String.isNotBlank(key) && receiptMethodMap.containsKey(key)) {
                            Receipt_Method__c matched = receiptMethodMap.get(key);
                                receiptToBeUpdatedList.add(new Receipt__c(
                                    Id = rec.Id,
                                    Receipt_Method__c = matched.Id,
                                    Receipt_Method_Name__c = matched.Name,
                                    Receipt_Method_ID__c = matched.Receipt_Method_ID__c
                                ));
                        }
                    }
                    
                    if(!receiptToBeUpdatedList.isEmpty()) {
                        update receiptToBeUpdatedList;
                    }                   
             }
        
        }
        
        
        public static String normalizeMode(String mode) {
            if (mode == null) return '';
            return (mode.equalsIgnoreCase('Check')) ? 'Cheque' : mode.trim();
        }
        
        
        public static Id getEffectiveBusinessUnit(Receipt__c receipt) {
            if (receipt.Operating_Unit__c != null) return receipt.Operating_Unit__c;
            else if (receipt.Project__c != null && receipt.Project__r.Operating_Unit__c != null)
                return receipt.Project__r.Operating_Unit__c;
            else if (receipt.Sales_Booking__r?.Project__r?.Operating_Unit__c != null)
                return receipt.Sales_Booking__r.Project__r.Operating_Unit__c;
            else if (receipt.Customer_Unit__r?.Project__r?.Operating_Unit__c != null)
                return receipt.Customer_Unit__r.Project__r.Operating_Unit__c;
            return null;
        }
        
        
        public static Id getEffectiveProject(Receipt__c receipt) {
            if (receipt.Project__c != null) return receipt.Project__c;
            else if (receipt.Sales_Booking__r?.Project__c != null)
                return receipt.Sales_Booking__r.Project__c;
            else if (receipt.Customer_Unit__r?.Project__c != null)
                return receipt.Customer_Unit__r.Project__c;
            return null;
        }
    
    
    // Added by Vikas
    public static void setGLDates(List<Receipt__c> LstReceipt , Map<Id, Receipt__c> oldMap, Boolean isCreated) {
        if(LstReceipt.isEmpty()) {
            return;
        }
        
        for(Receipt__c rec: LstReceipt) {
            Receipt__c oldrec = new Receipt__c();
            if(!isCreated) oldrec = oldMap.get(rec.Id);
            
            if(rec.Oracle_Receipt_Status__c=='REMITTED'){
                rec.GL_Date__c = null;
                /*if(rec.Bank_Transaction__c == null && rec.Cheque_Type__c != 'PDC') {
                    rec.Receipt_Date__c = null;
                }*///Commented by Komal S
                continue;
            }
            
            // for GL Date 
            if(rec.GL_Date__c == null && !rec.Unidentified__c && rec.Customer_Unit__c != null && 
               rec.Oracle_Receipt_Status__c == 'CLEARED' && (isCreated || 
                                                             (rec.Oracle_Receipt_Status__c != oldrec.Oracle_Receipt_Status__c || rec.Unidentified__c != oldrec.Unidentified__c))) {
                                                                 rec.GL_Date__c = system.today();
                                                             }
            
            // for Unidentified GL Date
            if(rec.GL_Date_Unidentified__c == null && rec.Unidentified__c && 
               rec.Oracle_Receipt_Status__c == 'CLEARED' && (isCreated || 
                                                             (rec.Oracle_Receipt_Status__c != oldrec.Oracle_Receipt_Status__c || rec.Unidentified__c != oldrec.Unidentified__c))) {
                                                                 rec.GL_Date_Unidentified__c = system.today();
                                                             }
            
            // for Reversal GL Date
            if(rec.Reversal_GL_Date__c == null && 
               (rec.Is_Receipt_Reversed__c || (rec.Oracle_Receipt_Status__c == 'REVERSED' || rec.Oracle_Receipt_Status__c == 'BOUNCED')) && 
               (isCreated || (rec.Oracle_Receipt_Status__c != oldrec.Oracle_Receipt_Status__c || rec.Is_Receipt_Reversed__c != oldrec.Is_Receipt_Reversed__c))) 
            {
                rec.Reversal_GL_Date__c = system.today();
            } 
        }
    }
    
    public static void updateUnitRealizedCollection(List<Receipt__c> receiptList) {
       List<Id> UnitIdList = new List<Id>();
        for(Receipt__c rec : receiptList){
                if(rec.Customer_Unit__c != null)
                    UnitIdList.add(rec.Customer_Unit__c);
        }

        if(UnitIdList.size() > 0) {
                if(System.isFuture() || System.isBatch()) {
                    CustomerUnitUtility.UpdateUnitRealizedCollection(UnitIdList,true);  
                }
                else {
                    CustomerUnitUtility.UpdateUnitFinanaceData(UnitIdList,true);
                }
        }
    }
    
    //K1
    public static void SendPaymentConfirmation( Map<Id, Receipt__c> newReceipts, Map<Id, Receipt__c> oldMap){
        Map<id,string> receiptIdVsToAddressMap = new Map<id,string>();
        List<EmailDispatcherService.EmailMessageWrapper> emailWrapperList = new List<EmailDispatcherService.EmailMessageWrapper>();
        
        set<id>receiptIdSet = new set<id>();
        for(Receipt__c eachNewReceipt : newReceipts.Values()) {
            if(eachNewReceipt.Oracle_Receipt_Status__c == Constants.REVERSED && oldMap.get(eachNewReceipt.id).Oracle_Receipt_Status__c != Constants.REVERSED) {
                receiptIdSet.add(eachNewReceipt.id);
            }
        }
        
        for(Receipt__c eachNewReceipt :[SELECT id, EOI__c, EOI__r.Account__r.Email_Address__c, Unidentified__c, Customer_Unit__c, Customer_Unit__r.Account__r.Email_Address__c FROM Receipt__c WHERE id IN:receiptIdSet]) {
            if(eachNewReceipt.EOI__c !=null && eachNewReceipt.Customer_Unit__c !=null && eachNewReceipt.Customer_Unit__r.Account__r.Email_Address__c !=null) {
                receiptIdVsToAddressMap.put(eachNewReceipt.id,eachNewReceipt.Customer_Unit__r.Account__r.Email_Address__c);
            } else if(eachNewReceipt.Unidentified__c ==false && eachNewReceipt.Customer_Unit__c !=null && eachNewReceipt.Customer_Unit__r.Account__r.Email_Address__c !=null){
                receiptIdVsToAddressMap.put(eachNewReceipt.id,eachNewReceipt.Customer_Unit__r.Account__r.Email_Address__c);
            }
        }
        EmailTemplate template = [ SELECT Id FROM EmailTemplate WHERE DeveloperName = :Constants.RECEIPT_REVERSAL_EMAIL_TEMPLATE LIMIT 1 ];
        EmailDispatcherService.EmailMessageWrapper emailWrapper = new EmailDispatcherService.EmailMessageWrapper();
        
        for(id eachReceiptId :receiptIdVsToAddressMap.Keyset()) {
            EmailDispatcherService.EmailMessageWrapper wrapper = new EmailDispatcherService.EmailMessageWrapper();
            wrapper.toAddress = new List<String>{receiptIdVsToAddressMap.get(eachReceiptId)};
            wrapper.whatId = eachReceiptId;
            wrapper.templateId = template.Id;
            wrapper.senderDisplayName = Constants.EMAIL_SENDER_NAME;
            wrapper.isMassEmail = false;
            wrapper.SaveAsActivity = true;
            wrapper.emailFlagMasterName = Constants.RECEIPT_REVERSAL_EMAILFLAGMASTER;
            emailWrapperList.add(wrapper);
        } 
        System.debug('emailWrapperList=='+emailWrapperList);
        if(!emailWrapperList.isEmpty()){
            Database.ExecuteBatch(new EmailDispatcherBatch(emailWrapperList));
        }
    }

     //K1
    public static void serviceChargePercentInvCreation(List<Receipt__c> newRecs,Map<Id, Receipt__c> oldMap) {
        List<Id> validReceiptForInvCreationList = new List<Id>();
        List<CreateInvoiceController.ReceiptChargesWrapper> receiptWrapperList = new List<CreateInvoiceController.ReceiptChargesWrapper>();
        for(Receipt__c receiptObj :newRecs) {
            if((oldMap == null || (oldMap != null && 
                ((receiptObj.Oracle_Receipt_Status__c != oldMap.get(receiptObj.Id).Oracle_Receipt_Status__c ) ||
                (oldMap.get(receiptObj.Id).Unidentified__c != receiptObj.Unidentified__c) || 
                (oldMap.get(receiptObj.Id).Charges_Born_By_Customer__c != receiptObj.Charges_Born_By_Customer__c)))) && 
                receiptObj.Service_Charge_Percent__c != null &&
                receiptObj.Service_Charge_Percent__c > 0 &&
                receiptObj.Oracle_Receipt_Status__c == 'CLEARED' &&
                receiptObj.Charges_Born_By_Customer__c == 'Yes' &&
                receiptObj.Sales_Booking__c != null &&
                !receiptObj.Unidentified__c) {
                CreateInvoiceController.ReceiptChargesWrapper objWrapper = new CreateInvoiceController.ReceiptChargesWrapper(
                                                                           receiptObj.Id,receiptObj.Receipt_Amount_Project_Currency__c);              
                receiptWrapperList.add(objWrapper);
            }
        }
        if(!receiptWrapperList.isEmpty()) {
            CreateInvoiceController.createInvoiceForServiceCharge(receiptWrapperList); 
        }
    }  

    public static void handleReversalTypeActions(List<Receipt__c> newRecs) {
        if (newRecs == null || newRecs.isEmpty()) {
            return;
        }

        Set<Id> partialReceiptIds = new Set<Id>();
        Set<Id> fullReceiptIds = new Set<Id>();
        Set<Id> bankTransactionIds = new Set<Id>();

        for (Receipt__c rec : newRecs) {
            if (rec.Reversal_Type__c == 'Partial - Receipt') {
                partialReceiptIds.add(rec.Id);
            } else if (rec.Reversal_Type__c == 'Full - Receipt & Merchant Settlement') {
                fullReceiptIds.add(rec.Id);
                if (rec.Bank_Transaction__c != null) {
                    bankTransactionIds.add(rec.Bank_Transaction__c);
                }
            }
        }

        if (!partialReceiptIds.isEmpty()) {
            insertPartialReversalClones(partialReceiptIds);
        }
        if (!fullReceiptIds.isEmpty()) {
            reverseMerchantSettlements(fullReceiptIds, bankTransactionIds);
        }
    }

    private static void insertPartialReversalClones(Set<Id> receiptIds) {
        String receiptQuery = 'SELECT '
            + String.join(new List<String>(Schema.SObjectType.Receipt__c.fields.getMap().keySet()), ',')
            + ' FROM Receipt__c WHERE Id IN :receiptIds';
        List<Receipt__c> clones = new List<Receipt__c>();
        Date today = System.today();

        for (Receipt__c originalReceipt : (List<Receipt__c>) Database.query(receiptQuery)) {
            clones.add(ReopenPopCaseController.buildUnidentifiedReceiptClone(originalReceipt, today));
        }

        if (!clones.isEmpty()) {
            insert clones;
        }
    }

    private static void reverseMerchantSettlements(Set<Id> receiptIds, Set<Id> bankTransactionIds) {
        if (receiptIds.isEmpty() && bankTransactionIds.isEmpty()) {
            return;
        }

        List<Merchant_Settlement__c> merchantSettlementsToReverse = new List<Merchant_Settlement__c>();
        for (Merchant_Settlement__c ms : [
            SELECT Id, Is_Reversed__c, Sync_Settlement_Reversal_To_Oracle__c
            FROM Merchant_Settlement__c
            WHERE Is_Reversed__c = false
            AND (
                Receipt__c IN :receiptIds
            )
        ]) {
            merchantSettlementsToReverse.add(new Merchant_Settlement__c(
                Id = ms.Id,
                Is_Reversed__c = true,
                Sync_Settlement_Reversal_To_Oracle__c = true
            ));
        }

        if (!merchantSettlementsToReverse.isEmpty()) {
            update merchantSettlementsToReverse;
        }
    }
}
