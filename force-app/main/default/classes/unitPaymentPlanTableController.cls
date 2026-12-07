public class unitPaymentPlanTableController {
    @AuraEnabled(cacheable=true)
    public static List<Selected_Payment_Plan__c> getUnitPaymentPlans(String sbId){
        List<Selected_Payment_Plan__c> sppList = [SELECT Id, Name, Type__c,Customer_Unit__r.Name,Payment_Plan__r.Type__c, Payment_Plan__r.Name, CreatedDate,Is_Active__c, 
                                                  (SELECT Id, Name, Installment__c, Due_Type__c, Milestone__r.Name, Milestone__r.Milestone_Event__c,
                                                  Payment_Date__c, Final_Amount__c, Invoice_Generated__c FROM Payment_Line_Items__r ORDER  BY Payment_Date__c ASC NULLS LAST, Installment__c ASC)   
                                                  from Selected_Payment_Plan__c WHERE Sales_Booking__c !=null AND Sales_Booking__c =:sbId AND Payment_Plan__r.DP_Plan__c = false AND Is_Furniture_Package__c = false];
        return sppList;
    }

    @AuraEnabled(cacheable=true)
    public static List<Selected_Payment_Plan__c> getUnitPaymentPlansCase(String CaseId){
        List<Selected_Payment_Plan__c> sppList = [SELECT Id, Name, Customer_Unit__r.Name, Payment_Plan__r.Name, CreatedDate, Is_Active__c,  
                                                  (SELECT Id, Name, Installment__c, Due_Type__c, Milestone__r.Name, Milestone__r.Milestone_Event__c,
                                                  Payment_Date__c, Final_Amount__c, Invoice_Generated__c FROM Payment_Line_Items__r ORDER BY Payment_Date__c)   
                                                  FROM Selected_Payment_Plan__c WHERE Case__c !=null AND Case__c =: CaseId];
        return sppList;
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getPaymentPlanComparisonData(String caseId) {
        Map<String, Object> result = new Map<String, Object>();
        
        try {
            // Step 1: Get the case record to access the Existing_Customer_Unit__c field
            Case caseRecord = [SELECT Id, Existing_Customer_Unit__c FROM Case WHERE Id = :caseId LIMIT 1];
            
            // Step 2: Get the current payment plan for the case (regardless of Existing_Customer_Unit__c)
            List<Selected_Payment_Plan__c> casePlans = [SELECT Id, Name, Customer_Unit__r.Name, Payment_Plan__r.Name, CreatedDate, Is_Active__c, 
                                                        (SELECT Id, Name, Installment__c, Due_Type__c, Milestone__r.Name, Milestone__r.Milestone_Event__c, Payment_Date__c, Final_Amount__c, Invoice_Generated__c 
                                                        FROM Payment_Line_Items__r ORDER BY Payment_Date__c) FROM Selected_Payment_Plan__c WHERE Case__c = :caseId
            ];
            
            result.put('casePlans', casePlans);
            
            // Step 3: Get the original payment plan from the customer unit if it exists
            if (caseRecord.Existing_Customer_Unit__c != null) {
                List<Selected_Payment_Plan__c> originalPlans = [SELECT Id, Name, Customer_Unit__r.Name, Payment_Plan__r.Name, CreatedDate, Is_Active__c, 
                                                                (SELECT Id, Name, Installment__c, Due_Type__c, Milestone__r.Name, Milestone__r.Milestone_Event__c, Payment_Date__c, Final_Amount__c, Invoice_Generated__c 
                                                                FROM Payment_Line_Items__r ORDER BY Payment_Date__c) FROM Selected_Payment_Plan__c WHERE Customer_Unit__c = :caseRecord.Existing_Customer_Unit__c
                                                                AND Is_Active__c = true AND Payment_Plan__r.DP_Plan__c = false ORDER BY CreatedDate DESC LIMIT 1
                ];
                result.put('originalPlans', originalPlans);
            } else {
                result.put('originalPlans', new List<Selected_Payment_Plan__c>());
            }
        } catch (Exception e) {
            System.debug('Error in getPaymentPlanComparisonData: ' + e.getMessage());
            result.put('casePlans', new List<Selected_Payment_Plan__c>());
            result.put('originalPlans', new List<Selected_Payment_Plan__c>());
        }
        return result;
    }
    
    // New class based on PaymentPlanModification structure
    public class PaymentPlanWrapper {
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public Boolean isActive { get; set; }
        @AuraEnabled public String customerUnitName { get; set; }
        @AuraEnabled public String paymentPlanName { get; set; }
        @AuraEnabled public List<PaymentLineItemWrapper> paymentLineItems { get; set; }
        
        public PaymentPlanWrapper() {
            this.paymentLineItems = new List<PaymentLineItemWrapper>();
        }
    }
    
    public class PaymentLineItemWrapper {
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String installment { get; set; }
        @AuraEnabled public String dueType { get; set; }
        @AuraEnabled public String milestoneName { get; set; }
        @AuraEnabled public Date paymentDate { get; set; }
        @AuraEnabled public Decimal finalAmount { get; set; }
        @AuraEnabled public Boolean invoiceGenerated { get; set; }
    }

    @AuraEnabled(cacheable=true)
    public static List<Selected_Payment_Plan__c> getUnitPaymentPlanCU(String cuId){
        List<Selected_Payment_Plan__c> sppList = [SELECT Id, Name, Customer_Unit__r.Name, Payment_Plan__r.Name, CreatedDate,Is_Active__c, 
                                                  (SELECT Id, Name, Installment__c, Due_Type__c, Milestone__r.Name, 
                                                  Payment_Date__c, Final_Amount__c, Invoice_Generated__c FROM Payment_Line_Items__r ORDER BY Payment_Date__c)   
                                                  FROM Selected_Payment_Plan__c WHERE Customer_Unit__c !=null AND Customer_Unit__c =: cuId AND Payment_Plan__r.DP_Plan__c = false AND Is_Active__c = true];
        return sppList;
    }
}