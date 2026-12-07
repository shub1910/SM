public with sharing class DiscountController {
    @AuraEnabled
    public static List<Discounts__c> getDiscountRecords(String recordType) {
        return [SELECT Id, Name, Standard_Discount_Percent__c, Additioanl_Discount_Percent__c, Bulk_Discount_Percent__c, Total_Discount_Percent__c, recordType.Name 
                FROM Discounts__c 
                WHERE RecordTypeId =:recordType];
    }
    @AuraEnabled
    public static List<Eligible_Discount__c> getEligibleDiscountRecords(String recordType,Id buildingId,Id paymentPlanId) {
        return [SELECT Id, Name, Building__c, Discount__c, Discount__r.Name, Discount__r.Allow_Plan_Amendment__c, Standard_Discount_Percent__c, Additioanl_Discount_Percent__c, Bulk_Discount_Percent__c, Total_Discount_Percent__c, recordType.Name 
                FROM Eligible_Discount__c 
                WHERE RecordTypeId =:recordType AND Approval_Status__c = 'Approved' 
                AND  Building__c =:buildingId AND ( Payment_Plan__c = null OR Payment_Plan__c =: paymentPlanId ) ];
                
    }
    @AuraEnabled
    public static List<Eligible_Discount__c> getEligibleDiscountForBuiling(Id buildingId, Id paymentPlanId) {
        Id eligibleDiscountId;
        if(paymentPlanId != null){
            eligibleDiscountId = [SELECT Id FROM Eligible_Discount__c WHERE Default__c = true AND Payment_Plan__c = :paymentPlanId AND Approval_Status__c = 'Approved'  LIMIT 1]?.Id;
            // Payment_Plan__c pp = [SELECT Id, Eligible_Discount__c FROM Payment_Plan__c WHERE Id = :paymentPlanId LIMIT 1];
            // eligibleDiscountId = pp.Eligible_Discount__c;
        }
        if(eligibleDiscountId != null){
            return [SELECT Id, Name, Building__c, Discount__c, Discount__r.Name, Discount__r.Allow_Plan_Amendment__c, Standard_Discount_Percent__c, Additioanl_Discount_Percent__c, Bulk_Discount_Percent__c, Total_Discount_Percent__c, recordType.Name 
                    FROM Eligible_Discount__c 
                    WHERE Id =:eligibleDiscountId];
        }else if(buildingId != null && paymentPlanId == null){
            return [SELECT Id, Name, Building__c, Discount__c, Discount__r.Name, Discount__r.Allow_Plan_Amendment__c, Standard_Discount_Percent__c, Additioanl_Discount_Percent__c, Bulk_Discount_Percent__c, Total_Discount_Percent__c, recordType.Name 
                    FROM Eligible_Discount__c 
                    WHERE Building__c =:buildingId AND Approval_Status__c = 'Approved' AND Payment_Plan__c = null];
        }else{
            return new List<Eligible_Discount__c>();
        }
    }
}