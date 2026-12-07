public with sharing class CreditMemoController {
    @AuraEnabled(cacheable=true)
    public static List<Credit_Memo__c> getCreditMemos() {
        return [SELECT Id, Name, VAT__c, VAT_Code__c, Customer_Unit__c, 
                Customer_Unit__r.Project__r.Name, Customer_Unit__r.Project__c 
                FROM Credit_Memo__c];
    }
    
    @AuraEnabled(cacheable=true)
    public static List<Transaction_Type__c> getTransactionTypes(String customerUnitId) {
        Customer_Unit__c customerUnitRec = [SELECT Id, Project__c  
                                            FROM Customer_Unit__c 
                                            WHERE Id =: customerUnitId];
        return [SELECT Id, Name, Project__c, Project__r.Name, VAT_Code__c, VAT_Rate__c, 
                AR_CM_Transaction_Type_Name__c,SF_Transaction_Type_Name__c, Project__r.Project_Currency__c, AR_Transaction_Type_Name__c, Usage_Type__c  
                FROM Transaction_Type__c
                WHERE Project__c =: customerUnitRec.Project__c
                AND Transaction_Category__c = 'Credit Note' and Credit_Memo_type__c='Applicable'
                ORDER By SF_Transaction_Type_Name__c
                ASC];
    }
    
    @AuraEnabled
    public static Transaction_Type__c getTransactionTypeDetails(Id transactionTypeId) {
        return [SELECT Id, Name, Project__c, Project__r.Name, VAT_Code__c, VAT_Rate__c, SF_Transaction_Type_Name__c,
                AR_CM_Transaction_Type_Name__c, Project__r.Project_Currency__c, AR_Transaction_Type_Name__c
                FROM Transaction_Type__c 
                WHERE Id = :transactionTypeId 
                LIMIT 1];
    }
    // @AuraEnabled(cacheable=true)
    // public static List<Customer_Unit__c> getCustomerUnits() {
    // 	return [SELECT Id, Name, Sales_Booking__r.Name, Sales_Booking__c FROM Customer_Unit__c];
    // }
    
    // @AuraEnabled(cacheable=true)
    // public static List<Map<String, String>> getCustomerUnits() {
    //     List<Map<String, String>> customerUnits = new List<Map<String, String>>();
    //     for (Customer_Unit__c unit : [SELECT Id, Name, Sales_Booking__r.Name, Sales_Booking__c,Project__r.Operating_Unit__c FROM Customer_Unit__c]) {
    //         Map<String, String> unitMap = new Map<String, String>();
    //         unitMap.put('Id', unit.Id);
    //         unitMap.put('Name', unit.Name);
    //         unitMap.put('SalesBookingId', unit.Sales_Booking__c);
    //         unitMap.put('SalesBookingName', unit.Sales_Booking__r.Name);
    //         unitMap.put('ouId', unit.Project__r.Operating_Unit__c);
    //         customerUnits.add(unitMap);
    //     }
    //     return customerUnits;
    // }
    @AuraEnabled(cacheable=true)
    public static Customer_Unit__c getCustomerUnitsData(String unitId) {
        Customer_Unit__c unit = unitId != '' && unitId != null ? 
                                [SELECT Id, Name, Sales_Booking__r.Name, Sales_Booking__c,Project__r.Operating_Unit__c FROM Customer_Unit__c WHERE Id =: unitId] : null;
        return unit;
    }
    
    @AuraEnabled
    public static String createCreditMemo(String creditMemoStr) {
        try {
            System.debug('creditMemoStr'+creditMemoStr);
            Credit_Memo__c creditMemo = (Credit_Memo__c) JSON.deserialize(creditMemoStr, Credit_Memo__c.class);
            //Recursion_Controller.creditMemoUpdateFromLwc = true;
            Id ApplicablerecordTypeId = fetchRecordTypeId('Credit_Memo__c', 'Applicable');
            creditMemo.recordTypeId = ApplicablerecordTypeId;
            creditMemo.GL_Date__c = Date.today();
            System.debug('**ApplicablerecordTypeId : ' +ApplicablerecordTypeId);
            insert creditMemo;
            return creditMemo.Id;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating Credit Memo: ' + e.getMessage());
        }
    }

    public static Id fetchRecordTypeId(String sObjectApiName, String devName) {
        return [SELECT Id FROM RecordType WHERE SObjectType = :sObjectApiName AND DeveloperName = :devName LIMIT 1 ].Id;
    }
    
    @AuraEnabled(cacheable=true)
    public static Customer_Unit__c getCustomerUnit(Id cuId) {
        return [
            SELECT Id, Block_Financial_Transactions__c
            FROM Customer_Unit__c
            WHERE Id = :cuId
        ];
    }
}