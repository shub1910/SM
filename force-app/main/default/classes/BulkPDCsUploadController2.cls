public class BulkPDCsUploadController2 {

    public class FileUpsertResponse {
        @AuraEnabled public Boolean isSuccess { get; set; }
        @AuraEnabled public Integer noOfSuccessRecords { get; set; }
        @AuraEnabled public Integer noOfFailedRecords { get; set; }
        @AuraEnabled public String apexError { get; set; }
        @AuraEnabled public List<FailedRecordsWrapper> failedRecords { get; set; }
    }

    public class FailedRecordsWrapper {
        @AuraEnabled public String unitCode { get; set; }
        @AuraEnabled public List<String> errorFields { get; set; }
        @AuraEnabled public String errorMessage { get; set; }
    }

    @AuraEnabled
    public static FileUpsertResponse upsertPDCs(String jsonData, String operation) {
        FileUpsertResponse response = new FileUpsertResponse();
        response.failedRecords = new List<FailedRecordsWrapper>();
        List<PDCWrapper> pdcWrappers;
        try {
            // Deserialize to wrapper (ensure your JS maps fields to Apex property names, e.g., SBNumber—not "SB Number")
            Map<String, Object> dataMap = (Map<String, Object>) JSON.deserializeUntyped(jsonData);
            List<Object> pdcObjects = (List<Object>) dataMap.get('PDCs');
            String pdcJsonString = JSON.serialize(pdcObjects);
            pdcWrappers = (List<PDCWrapper>) JSON.deserialize(pdcJsonString, List<PDCWrapper>.class);   

            // Prepare SB Number set for lookup
            Set<String> sbNumbers = new Set<String>();
            for (PDCWrapper pdc : pdcWrappers) {
                if (!String.isBlank(pdc.SBNumber)) sbNumbers.add(pdc.SBNumber);
            }
            // Query associated Customer_Unit__c
            Map<String, Customer_Unit__c> cuMap = new Map<String, Customer_Unit__c>();
            if (!sbNumbers.isEmpty()) {
                for (Customer_Unit__c cu : [
                    SELECT Id, Sales_Booking__c, Sales_Booking__r.Name
                    FROM Customer_Unit__c
                    WHERE Sales_Booking__r.Name IN :sbNumbers
                ]) {
                    cuMap.put(cu.Sales_Booking__r.Name, cu);
                }
            }

            Date todayDate = Date.today();
            List<Receipt__c> receiptList = new List<Receipt__c>();
            Integer rowNum = 1;

            for (PDCWrapper pdc : pdcWrappers) {
                List<String> errorFields = new List<String>();
                String errorMsg = '';

                // Validation
                if (String.isBlank(pdc.SBNumber)) {
                    errorFields.add('SBNumber'); errorMsg += 'SB Number is mandatory. ';
                }
                // MaturityDate required and > today 
                Date Date6MonthsAgeDate = todayDate.addMonths(-6);
                if (pdc.MaturityDate == null || Date.ValueOf(pdc.MaturityDate) <= Date6MonthsAgeDate) {
                    errorFields.add('MaturityDate');
                    errorMsg += (pdc.MaturityDate == null)
                            ? 'Maturity Date is required; '
                            : 'Maturity Date cannot be 6 months ago or before';
                }
                if (String.isBlank(pdc.CheckNumber)) {
                    errorFields.add('CheckNumber'); errorMsg += 'Check Number is mandatory. ';
                }
                if (String.isBlank(pdc.ChequeType) || pdc.ChequeType != 'PDC') {
                    errorFields.add('ChequeType'); errorMsg += 'Cheque Type must be "PDC". ';
                }
                if (pdc.PaymentAmount == null || Decimal.valueOf(pdc.PaymentAmount) <= 0) {
                    errorFields.add('PaymentAmount'); errorMsg += 'Payment Amount is required and must be > 0. ';
                }
                if (!cuMap.containsKey(pdc.SBNumber) || cuMap.get(pdc.SBNumber).Sales_Booking__c == null) {
                    errorFields.add('SBNumber'); errorMsg += 'Sales Booking not found for SB Number. ';
                }

                if (!errorFields.isEmpty()) {
                    FailedRecordsWrapper fr = new FailedRecordsWrapper();
                    fr.unitCode = pdc.SBNumber;
                    fr.errorFields = errorFields;
                    fr.errorMessage = 'Row ' + rowNum + ': ' + errorMsg;
                    response.failedRecords.add(fr);
                    rowNum++;
                    continue;
                }

                // If valid, create SObject
                Receipt__c receipt = new Receipt__c();
                Customer_Unit__c cu = cuMap.get(pdc.SBNumber);

                receipt.Sales_Booking__c     = cu.Sales_Booking__c;
                receipt.Customer_Unit__c     = cu.Id;
                //receipt.GL_Date__c           = todayDate;//Commented by Komal S
                receipt.Receipt_Date__c      = String.isNotBlank(pdc.MaturityDate) ? Date.valueOf(pdc.MaturityDate) : null;
                receipt.Mode_Of_Payment__c   = String.isNotBlank(pdc.ModeOfPayment)     ? pdc.ModeOfPayment     : null;
                receipt.Cheque__c            = String.isNotBlank(pdc.CheckNumber)     ? pdc.CheckNumber     : null;
                receipt.Cheque_Type__c       = String.isNotBlank(pdc.ChequeType)      ? pdc.ChequeType      : null;
                receipt.Currency__c          = String.isNotBlank(pdc.CurrencyType)   ? pdc.CurrencyType   : null;
                receipt.Receipt_Category__c  = String.isNotBlank(pdc.CollectionType)   ? pdc.CollectionType   : null;
                receipt.Exchange_Rate_Type__c= String.isNotBlank(pdc.ExchangeRateType)   ? pdc.ExchangeRateType   : null;
                receipt.Exchange_Rate__c     = String.isNotBlank(pdc.ExchangeRate) ? Decimal.valueOf(pdc.ExchangeRate) : null;

                receipt.Receipt_Amount_Number__c = String.isNotBlank(pdc.PaymentAmount)
                    ? Decimal.valueOf(pdc.PaymentAmount)
                    : null;

                receipt.Remarks__c           = String.isNotBlank(pdc.Customer)        ? pdc.Customer        : null;

                receipt.Cheque_Date__c = String.isNotBlank(pdc.MaturityDate)
                    ? Date.valueOf(pdc.MaturityDate)
                    : null;

                receipt.Description__c       = String.isNotBlank(pdc.Description)     ? pdc.Description     : null;

                receipt.Third_Party_Cheque__c = String.isNotBlank(pdc.ThirdPartyCheque) ? pdc.ThirdPartyCheque : null;
                receipt.Third_Party_Customer_Name__c = String.isNotBlank(pdc.ThirdPartyCustomerName) ? pdc.ThirdPartyCustomerName : null;
                receipt.Customer_Bank_Name__c = String.isNotBlank(pdc.CustomerBankName) ? pdc.CustomerBankName : null;
                receipt.Pay_Against__c = String.isNotBlank(pdc.PayAgainst) ? pdc.PayAgainst : null;
                receipt.Routing_Number__c = String.isNotBlank(pdc.RoutingNumber) ? pdc.RoutingNumber : null;
                

                // Add more fields if needed

                receiptList.add(receipt);
                rowNum++;
            }

            // Try upsert
            if (!receiptList.isEmpty()) {
                Database.SaveResult[] results = Database.insert(receiptList, true);
                Integer successCount = 0;
                for (Integer i = 0; i < results.size(); i++) {
                    if (!results[i].isSuccess()) {
                        for (Database.Error err : results[i].getErrors()) {
                            FailedRecordsWrapper fr = new FailedRecordsWrapper();
                            fr.unitCode = receiptList[i].Sales_Booking__c; // fallback, adjust as needed
                            fr.errorFields = err.getFields();
                            fr.errorMessage = err.getMessage();
                            response.failedRecords.add(fr);
                        }
                    } else {
                        successCount++;
                    }
                }
                response.noOfSuccessRecords = successCount;
            }

            response.noOfFailedRecords = response.failedRecords.size();
            response.isSuccess = (response.noOfFailedRecords == 0);
        } catch (Exception e) {
            response.isSuccess = false;
            response.apexError = e.getMessage();
        }
        return response;
    }

    public class PDCWrapper {
        public String ExportId;
        public String SBNumber;
        public String ExchangeRate;
        public String ModeOfPayment;
        public String ChequeType;
        public String CurrencyType;
        public String ExchangeRateType;
        public String Customer;
        public String PaymentAmount;
        public String MaturityDate;
        public String CheckNumber;
        public String Description;
        public String CollectionType;
        public String ThirdPartyCheque;
        public String ThirdPartyCustomerName;
        public String CustomerBankName;
        public String PayAgainst;
        public String RoutingNumber;
    }
}