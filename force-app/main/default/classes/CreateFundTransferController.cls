public with sharing class CreateFundTransferController {
    
    
    public class InitValue {
        @AuraEnabled
        public Boolean success { get; set; }
        @AuraEnabled
        public String errorMessage { get; set; }
        @AuraEnabled
        public Map<String, String> unitIdToName = new Map<String, String>();
        @AuraEnabled
        public Map<String, String> TargetunitIdToName = new Map<String, String>();
        @AuraEnabled
        public Map<String, Decimal> unitToUnappliedAmt = new Map<String, Decimal>();
    }

    @AuraEnabled
    public static InitValue getInitValues(Id accountId, String activestatus) {
        InitValue result = new InitValue();

        System.debug('accountId++'+accountId);
        System.debug('activestatus++'+activestatus);
       // List<Customer_Unit__c> units = [SELECT Id, Account__c, Name,Sales_Booking__c,(SELECT Id, Unapplied_Amount__c FROM Receipts__r WHERE Unapplied_Amount__c  > 0 ) FROM Customer_Unit__c WHERE Account__c = :accountId AND Unit_Active__c = :activestatus ];
        List<Customer_Unit__c> units = [SELECT Id, Account__c, Name,Sales_Booking__c,(SELECT Id, Unapplied_Amount__c FROM Receipts__r WHERE (Unapplied_Amount__c  > 0) AND (Receipt_Status__c  in 
        ('Partially Applied','Open')) ) FROM Customer_Unit__c WHERE Account__c = :accountId AND Unit_Active__c = :activestatus AND Id IN (select Customer_Unit__c from Receipt__c where (Unapplied_Amount__c  > 0)) ];//Chnages Added by Arundhati on 31-Dec-2024
        List<Customer_Unit__c> targetunits = [SELECT Id, Account__c, Name,Sales_Booking__c FROM Customer_Unit__c WHERE Account__c = :accountId AND Unit_Active__c = :activestatus ];//Chnages Added by Arundhati on 31-Dec-2024

        for (Customer_Unit__c itr : targetunits) {
            result.TargetunitIdToName.put(itr.Id, itr.Name);
        }
        System.debug('units++'+units);
        System.debug('targetunits++'+targetunits);
        if(units.size()>1){
            system.debug('units.size()====> '+units.size());
            for (Customer_Unit__c itr : units) {
                result.unitIdToName.put(itr.Id, itr.Name);
                if(itr.Receipts__r != null && !itr.Receipts__r.isEmpty()){
                    Decimal sumUnappliedAmt = 0;
                    for(Receipt__c rec : itr.Receipts__r){
                        sumUnappliedAmt += rec.Unapplied_Amount__c != null && rec.Unapplied_Amount__c >= 0 ? rec.Unapplied_Amount__c : 0;
                    }
                    if(sumUnappliedAmt > 0)
                        result.unitToUnappliedAmt.put(itr.Id, sumUnappliedAmt);
                }
            }
    
     
        }else{
            System.debug('Only single Units Present');
        }
      

        result.success = true;

        return result;
    }


    @AuraEnabled
    public static Map<String, Object> getOtherCharges(Id unitId) {
        Map<String, Object> result = new  Map<String, Object>();
        List<Customer_Unit_Other_Charges__c> otherCharges = [SELECT Id, Customer_Unit__c, Customer_Unit__r.Account__c, Customer_Unit__r.Account__r.Name, VAT_Amount__c, Name FROM Customer_Unit_Other_Charges__c WHERE  Customer_Unit__c = :unitId];
        for(Customer_Unit_Other_Charges__c itr : otherCharges){
            result.put(itr.Id, new Map<String, Object>{
                'id' => itr.Id,
                'label' => itr.Name,
                'amountIncVAT' => itr.VAT_Amount__c
            });
        }


        return result;
    }
    @AuraEnabled
    public static Boolean checkHeadOfSales(String unitId){
        Boolean result = false;
        if(!String.isBlank(unitId)){
            List<Customer_Unit__c> cuList = [SELECT Id, Sales_Booking__c, Sales_Booking__r.Head_of_Sales__c FROM Customer_Unit__c WHERE Id = :unitId];
            result = (!cuList.isEmpty() && cuList[0]?.Sales_Booking__c != null && cuList[0]?.Sales_Booking__r.Head_of_Sales__c != null) ? true : false;
        }
        return result;
    }

    @AuraEnabled
    public static Map<String, Object> submitFT(Id caseId, List<Fund_transfer_Unit__c> caseUnits, List<Case_Unit__c> srcCaseUnits) {
        Map<String, Object> result = new  Map<String, Object>();
        Case caseobj = [SELECT Id,Existing_Customer_Unit__r.Sales_Booking__c,Receipt__r.Receipt_Amount_Number__c, CaseNumber,Amount__c ,Subject FROM Case WHERE  Id = :caseId];
        caseobj.Subject = 'SR-Fund Transfer' + ' : ' + String.valueOf(caseobj.CaseNumber);
        caseobj.Sales_Booking__c = caseobj.Existing_Customer_Unit__r.Sales_Booking__c;
        caseobj.Amount__c =caseobj.Receipt__r.Receipt_Amount_Number__c;
        update caseobj;

        insert srcCaseUnits;
        insert caseUnits;
        return result;
    }
    
    @AuraEnabled
    public static receiptWrapper getReceiptDetails(String unitId){
        List<Receipt__c> recList = new List<Receipt__c>();
        recList = [SELECT Id, Name, Receipt_Amount_Number__c, Applied_Amount_Number__c, Bank_Name__c, Mode_of_Payment__c, Receipt_Amount_Project_Currency__c,
                    Cheque__c, Cheque_Date__c, Cheque_Type__c,
                    Unapplied_Amount__c, Customer_Unit__c FROM Receipt__c WHERE Customer_Unit__c != null AND Receipt_Status__c  in 
                    ('Partially Applied','Open') AND (Unapplied_Amount__c > 0) AND Customer_Unit__c =: unitId];
        receiptWrapper receipt = new receiptWrapper();
        if(recList.size() > 0){
            System.debug('recList++'+recList);
            for (Receipt__c itr : recList) {
                receipt.ReceiptIdToName.put(itr.Id, itr.Name);
              
                    Decimal sumUnappliedAmt = 0;
                    
                        sumUnappliedAmt += itr.Unapplied_Amount__c != null && itr.Unapplied_Amount__c >= 0 ? itr.Unapplied_Amount__c : 0;
                  system.debug('sumUnappliedAmt ===>'+sumUnappliedAmt); 
                    if(sumUnappliedAmt > 0){
                        receipt.ReceiptToUnappliedAmt.put(itr.Id, sumUnappliedAmt);
                    }
                    
                
            }
            receipt.receiptDetails = recList;
            receipt.isSuccess = true;
        }
        return receipt;
    }
    
    @AuraEnabled (cacheable=true)
    public static Customer_Unit__c getCustomerUnit(String customerUnitId){
        List<Customer_Unit__c> cuRec = [SELECT Id, Name, Account__r.Name,Account__r.AccountNumber, Inventory__r.Unit_Code__c, Account__c,
                                        Customer_Code__c, Sales_Booking__c, Sales_Booking__r.Name, Sales_Booking__r.Project__c,
                                        Sales_Booking__r.Account__c, Sales_Booking__r.Account__r.Name,Sent__c,Block_Financial_Transactions__c   
                                        FROM Customer_Unit__c WHERE Id= :customerUnitId ];
        
        if(cuRec != NULL && cuRec.size() > 0){
            return cuRec[0];
        }
        return new Customer_Unit__c();
    }


    public class receiptWrapper{
        @auraEnabled
        public List<Receipt__c> receiptDetails;
        @auraEnabled
        public Boolean isSuccess;
        @AuraEnabled
        public Map<String, String> ReceiptIdToName = new Map<String, String>();
        @AuraEnabled
        public Map<String, Decimal> ReceiptToUnappliedAmt = new Map<String, Decimal>();
    }
}