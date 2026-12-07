public with sharing class CrmCreatePopSrController {

    
    public class DocList{
        @auraEnabled
        public String docName;
        @auraEnabled
        public Boolean required;
        @auraEnabled
        public String modeOfPayment;
    }
    
    public class InitValue {
        @AuraEnabled
        public Map<String, String> modeOfPayment = new Map<String, String>();
        @AuraEnabled
        public Map<String, String> paymentTypes = new Map<String, String>();
        @AuraEnabled
        public Map<String, String> chequeTypes = new Map<String, String>();
        @AuraEnabled
        public Map<String, String> currencies = new Map<String, String>();
        @AuraEnabled
        public List<Customer_Unit__c> units;
        @AuraEnabled
        public List<Bank_Master__c> bankMasters;
        @AuraEnabled
        public Map<String, String> unitsMap = new Map<String, String>();
         @AuraEnabled
        public Map<String, String> salesBookingMap = new Map<String, String>();
        @AuraEnabled
        public List<DocList> docList;
        @AuraEnabled
        public List<Sales_Booking__c> salesBooking;
        
        // Added by Vikas for Crypto
        @AuraEnabled
        public Map<String, String> walletNetwork = new Map<String, String>();
        @AuraEnabled
        public Map<String, String> cryptoCurrency = new Map<String, String>();
        @AuraEnabled
        public Map<String, String> WalletOwner = new Map<String, String>();
        @AuraEnabled
        public List<Wallet_Address__c> walletList;  //Added by vikas for Samana wallet Picklist
    }
    
    @AuraEnabled(cacheable=true)
    public static List<Compliance_MOP_Warning__mdt> getComplianceWarnings() {
        try {
            // Fetch all active metadata records
            List<Compliance_MOP_Warning__mdt> warnings = [SELECT Mode_of_Payment__c, Warnings__c ,Error__c FROM Compliance_MOP_Warning__mdt];
            return warnings;
        } catch (Exception e) {
            // Handle errors gracefully
            throw new AuraHandledException('Error fetching compliance warnings: ' + e.getMessage());
        }
    }
    
    @AuraEnabled(cacheable=false)
    public static InitValue getInitValues(Id accId) {
        InitValue result = new InitValue();
        Map<String,String> modeOfPayment = new Map<String,String>();
        for(Schema.PicklistEntry itr : Case.Mode_of_payment__c.getDescribe().getPicklistValues()){
            modeOfPayment.put(itr.getLabel(),itr.getValue());
        }
        result.modeOfPayment = modeOfPayment;
        result.walletList = [SELECT Id, Address__c, is_Active__c, Start_Date__c, End_Date__c 
                         FROM Wallet_Address__c 
                         WHERE is_Active__c = true];

        Map<String,String> paymentTypes = new Map<String,String>();
        for(Schema.PicklistEntry itr : Case.Payment_Type__c.getDescribe().getPicklistValues()){
            paymentTypes.put(itr.getLabel(),itr.getValue());
        }
        result.paymentTypes = paymentTypes;

        Map<String,String> chequeTypes = new Map<String,String>();
        for(Schema.PicklistEntry itr : Case.Cheque_Type__c.getDescribe().getPicklistValues()){
            chequeTypes.put(itr.getLabel(),itr.getValue());
        }
        result.chequeTypes = chequeTypes;

        Map<String,String> currencies = new Map<String,String>();
        for(Schema.PicklistEntry itr : Case.Currency__c.getDescribe().getPicklistValues()){
            currencies.put(itr.getLabel(),itr.getValue());
        }
        result.currencies = currencies;
        
        // Added by Vikas for Crypto Start
        Map<String,String> walletNetwork = new Map<String,String>();
        for(Schema.PicklistEntry itr : Case.Wallet_Network__c.getDescribe().getPicklistValues()){
            walletNetwork.put(itr.getLabel(),itr.getValue());
        }
        result.walletNetwork = walletNetwork;
        
        Map<String,String> cryptoCurrency = new Map<String,String>();
        for(Schema.PicklistEntry itr : Case.Currency_Crypto__c.getDescribe().getPicklistValues()){
            cryptoCurrency.put(itr.getLabel(),itr.getValue());
        }
        result.cryptoCurrency = cryptoCurrency;
        
        Map<String,String> WalletOwner = new Map<String,String>();
        for(Schema.PicklistEntry itr : Case.Wallet_Owner__c.getDescribe().getPicklistValues()){
            WalletOwner.put(itr.getLabel(),itr.getValue());
        }
        result.WalletOwner = WalletOwner;
        // Added by Vikas for Crypto End

       List<Sales_Booking__c> sbList = [SELECT Id,Account__c,Name FROM Sales_Booking__c WHERE Account__c = :accId];
        System.debug('Account Id used in query: ' + accId);
        System.debug('Number of Sales_Booking__c records found: ' + sbList.size());
        result.salesBooking = sbList;
         for (Sales_Booking__c sb : sbList) {
            result.salesBookingMap.put(sb.Name, sb.Id);
        }

        List<Customer_Unit__c> units = [SELECT Id,Account__c,Project__c,Name,Sales_Booking__r.Only_UAE_based_Bank_Transfer_Cheque__c FROM Customer_Unit__c WHERE Account__c = :accId AND Unit_Active__c = 'Yes'];
        result.units = units;
        for (Customer_Unit__c itr : units) {
            result.unitsMap.put(itr.Name, itr.Id);
        }

        List<CRM_Mandatory_Document__mdt> myMetadataRecords = [SELECT Id, Document_Type__c, Is_Required__c, Buyer_Type__c, Support_Process__c, Mode_of_payment__c FROM CRM_Mandatory_Document__mdt where Support_Process__c='POP'];
        result.docList = new List<DocList>();
    
        List<Bank_Master__c> bankMasters = [SELECT Id,Account_Name__c,Name, Project__c, Bank_Branch__r.BankName__c, Active__c from Bank_Master__c WHERE Active__c  = true];
        /* for(Bank_Master__c bmitr: bankMasters){
        } */
        result.bankMasters = bankMasters;

        for(CRM_Mandatory_Document__mdt record : myMetadataRecords) {
            DocList tempDoc = new DocList();
            tempDoc.docName = record.Document_Type__c;
            tempDoc.modeOfPayment = record.Mode_of_payment__c;
            tempDoc.required = record.Is_Required__c;
            result.docList.add(tempDoc);
        }

        System.debug('res: '+JSON.serialize(result));

        return result;
    }

    
   
    

    @AuraEnabled
    public static Map<String, Object> fetchReceipts(String chequeNumber, String refNumber, String key){
        Map<String, Object> result = new Map<String, Object>();
        try {
            List<Receipt__c> receipts;
            if(String.isNotBlank(key)){
                receipts = [
                    SELECT Id, Name, Bank_Transaction__r.Payment_Reference__c, Customer_Unit__c, Cheque__c, Receipt_Amount_Number__c
                    FROM Receipt__c 
                    WHERE 
                        (Bank_Transaction__r.Payment_Reference__c != null AND Bank_Transaction__r.Payment_Reference__c = :key) OR
                        (Bank_Transaction__r.Name != null AND Bank_Transaction__r.Name = :key) OR
                        (Name != null AND Name = :key) OR
                        (Bank_Trxn__c != null AND Bank_Trxn__c = :key) 
                ];
            }else if(String.isNotBlank(refNumber)){
                receipts = [SELECT Id, Name, Bank_Transaction__r.Payment_Reference__c, Customer_Unit__c, Cheque__c, Receipt_Amount_Number__c  FROM Receipt__c WHERE Bank_Transaction__r.Payment_Reference__c != null AND Bank_Transaction__r.Payment_Reference__c = :refNumber];
            }else if(String.isNotBlank(chequeNumber)){
                receipts = [SELECT Id, Name, Bank_Transaction__r.Payment_Reference__c, Customer_Unit__c, Cheque__c, Receipt_Amount_Number__c  FROM Receipt__c WHERE Cheque__c != null AND Cheque__c = :chequeNumber];
            }

            if(receipts != null && !receipts.isEmpty()){
                List<Receipt__c> unusedreceipts = new List<Receipt__c>();
                for (Receipt__c itr : receipts) {
                    if(itr.Customer_Unit__c == null){
                        unusedreceipts.add(itr);
                    }
                }
                if(!unusedreceipts.isEmpty()){
                    result = new Map<String, Object>{'status' => 'success', 'receipt' => unusedreceipts[0]};
                }else{
                    result = new Map<String, Object>{'status' => 'error', 'payload' => 'No Unused Receipts found.'};
                }
            }else{
                result = new Map<String, Object>{'status' => 'error', 'payload' => 'No Receipts found.'};
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }

        return result;
    }

    @AuraEnabled
    public static Map<String, Object> caseInsertion(Id accountId, String modeofpayment, String chequeType, Integer chequeNumber, 
                                                    String cashPaymentType, String selectedCurrency, String status, 
                                                    List<String> documents, Decimal amount, Decimal USDT_RateValue, Map<String, Boolean> checkboxmap, 
                                                    Boolean isCustomerPOA, Id customerUnit, String remarks, Id receiptId, 
                                                    /*Added by Vikas for Crypto Start*/
                                                    String WalletNetworkvalue, String CryptoCurrencyValue, 
                                                    String transactionHash, String walletAddress,String samanaWalletAddress, String WalletOwnerValue, Boolean SplitAmount,
                                                     DateTime TransferDateTimeValue, Boolean showCryptoFields, Decimal USDTAmount, Boolean otherChecked,
                                                     Boolean brokerAgentChecked, String salesBooking, String internalRemarks, String specifyWalletOwner,Boolean isMultiAllocation,string jsonData /*till here.*/) 
    {
        //AccountId    Mode_of_payment__c  Cheque_Type__c     Cheque_Number__c        Payment_Type__c         Currency__c             Status          finaldocuments
        List<Customer_Unit__c> getCustomerUnit = [SELECT Id, Name, Sales_Booking__c,Sales_Booking__r.Name,Sales_Booking__r.Token_Amount__c,Sales_Booking__r.Mode_of_Payment__c, Project__r.Project_Currency__c,Token_Amount_Number__c From Customer_Unit__c WHERE Sales_Booking__c =: salesBooking];
        System.debug('getCustomerUnitsize: '+getCustomerUnit.size());   
        System.debug('getCustomerUnit: '+getCustomerUnit);                                     

        Map<String, Object> result = new Map<String, Object>();
        if(accountId == null){
            result = new Map<String, Object>{'status' => 'error', 'payload' => 'Account Id cannot be blank'};
            return result;
        }
        Id popRecordType = Schema.SObjectType.Case.getRecordTypeInfosByName().get('POP').getRecordTypeId();
        System.debug('popRecordType: '+popRecordType);
        isCustomerPOA = isCustomerPOA != null ? isCustomerPOA : false;
        Case caseObj = new Case(AccountId = accountId, 
                                RecordTypeId = popRecordType, Status = status,
                                Date_of_Transfer__c = TransferDateTimeValue,
                                Mode_of_payment__c = modeofpayment, Currency__c = selectedCurrency, Amount__c = amount,
                                Is_Customer_POA__c = isCustomerPOA, Sales_Booking__c = salesBooking, Existing_Customer_Unit__c = getCustomerUnit[0].id);
        caseObj.POP_for_Multi_Allocation__c = isMultiAllocation;
        if (isMultiAllocation) {
           caseObj.JSON_Data__c=jsonData;
        }
        if(SplitAmount == true && String.isNotBlank(internalRemarks)){
        caseObj.Internal_Remarks__c = internalRemarks;
        }
        //caseObj.Existing_Customer_Unit__c = customerUnit;
    
    // Added by Vikas for Crypto Start
    if(modeofpayment == 'Crypto' && showCryptoFields) {
            caseObj.Wallet_Network__c = WalletNetworkvalue;
      caseObj.Currency_Crypto__c = CryptoCurrencyValue;
      caseObj.Transaction_Hash__c = transactionHash;
            caseObj.Wallet_Address__c = walletAddress;
            caseObj.Samana_Wallet_Address__c = samanaWalletAddress;
            caseObj.Wallet_Owner__c = WalletOwnerValue;
            caseObj.Split_Amount__c = SplitAmount;
            caseObj.Date_of_Transfer__c = TransferDateTimeValue;
            caseObj.USDT_Amount__c = USDTAmount;
            caseObj.USDT_Rate__c = USDT_RateValue;
            caseObj.Other__c = otherChecked;
            caseObj.Brooker_Agent__c = brokerAgentChecked;
            caseObj.Specify_Wallet_Owner__c = specifyWalletOwner; 
    // Added by Vikas for Crypto End

    }else if(modeofpayment == 'Cheque'){
            caseObj.Cheque_Type__c = chequeType;
            caseObj.Cheque_Number__c = chequeNumber != null ? String.valueOf(chequeNumber) : '';
        }/* else if(modeofpayment == 'Cash') */
        caseObj.Payment_Type__c = cashPaymentType;
        caseObj.Remarks__c = remarks;
        if(receiptId != null)   caseObj.Receipt__c = receiptId;
        for(String key: checkboxmap.keySet()){
            caseObj.put(key, checkboxmap.get(key));
        }
        try {
            insert caseObj;
            result = new Map<String, Object>{'status' => 'success', 'payload' => caseObj.Id};
            //updating document records here
            // if(!documents.isEmpty()){
            //     List<Document__c> documentsToUpdate = new List<Document__c>();
            //     for(String docId : documents){
            //         if(docId != NULL){
            //             Document__c doc = new Document__c(id = docId);
            //             doc.Case__c = caseObj.Id;
            //             documentsToUpdate.add(doc);
            //         }
            //     }
            //     if(documentsToUpdate.size() > 0)
            //         update documentsToUpdate;
            //     result.put('payload-extra', 'documents added as well.');
            // }
            Case caserectoupdate = [SELECT Id, CaseNumber, RecordType.Name FROM Case Where Id = :caseObj.Id LIMIT 1];
            caserectoupdate.Subject = 'SR - '+caserectoupdate.RecordType.Name + ' : ' + caserectoupdate.CaseNumber;
            update caserectoupdate;
        } catch (Exception e) {
            result = new Map<String, Object>{'status' => 'error', 'payload' => e.getMessage()};
            // throw new AuraHandledException(e.getMessage());
        }

        return result;
    }

    public class POPBankDetailWrapper{
        public String reference;
        public Decimal amount;
        public Date dateofpayment;
        public String bankname;
        public String receiptName;
        public Id receiptId;
    }

    @AuraEnabled
    public static Map<String, Object> popBankDetailsInsertion(String bankdetailsstr, Id caseId){
        Map<String, Object> result = new Map<String, Object>();
        List<POPBankDetailWrapper> bankdetails;
        try {
            bankdetails = (List<POPBankDetailWrapper>)JSON.deserialize(bankdetailsstr, List<POPBankDetailWrapper>.class);
        } catch (Exception e) {
            result = new Map<String, Object>{'status' => 'error', 'payload' => e.getMessage()};
            return result;
        }

        List<POP_Bank_Details__c> bankDetailsToInsert = new List<POP_Bank_Details__c>();

        for(POPBankDetailWrapper itr : bankdetails){
            bankDetailsToInsert.add(new POP_Bank_Details__c(
                Case__c = caseId,
                REF__c = itr.reference,
                Amount__c = itr.amount,
                Date_of_payment__c = itr.dateofpayment,
                Bank_Name__c = itr.bankname,
                Receipt__c = itr.receiptId
            ));
        }
        try {
            insert bankDetailsToInsert;
            result.put('status', 'success');
            result.put('payload', bankDetailsToInsert);
        } catch (Exception e) {
            result = new Map<String, Object>{'status' => 'error', 'payload' => e.getMessage()};
        }

        return result;
    }


    public class CUnitDetailWrapper{
        public Decimal amount;
        public Id unit;
    }

    @AuraEnabled
    public static Map<String, Object> customerUnitsInsertions(String unitdetailsstr, Id caseId){
        Map<String, Object> result = new Map<String, Object>();
        List<CUnitDetailWrapper> customerUnits;
        try {
            customerUnits = (List<CUnitDetailWrapper>)JSON.deserialize(unitdetailsstr, List<CUnitDetailWrapper>.class);
        } catch (Exception e) {
            result = new Map<String, Object>{'status' => 'error', 'payload' => e.getMessage()};
            return result;
        }
        List<Case_Unit__c> caseUnits = new List<Case_Unit__c>();

        for(CUnitDetailWrapper itr : customerUnits){
            caseUnits.add(new Case_Unit__c(
                Case__c = caseId,
                Amount__c = itr.amount,
                Customer_Unit__c = itr.unit
            ));
        }
        
        try {
            insert caseUnits;
            result.put('status', 'success');
            result.put('payload', caseUnits);
        } catch (Exception e) {
            result = new Map<String, Object>{'status' => 'error', 'payload' => e.getMessage()};
        }
        return result;
    }
    @AuraEnabled(cacheable=false)
    public static Customer_Unit__c getCustomerUnit(Id salesBookingId) {
        System.debug('salesBookingId @@@ >>> '+salesBookingId);
        return [
            SELECT Id, Block_Financial_Transactions__c
            FROM Customer_Unit__c
            WHERE Sales_Booking__c = :salesBookingId
        ];
    }
}