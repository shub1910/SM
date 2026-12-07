/********************************************************************************
 * Class Name   : GenerateSPALWCController.cls
 * Created date : 
 * Created by   : Adarsh Puthalath
 * Description  : 
 * 
 * Version  | Modified Date | Modified By      |  Description
 * ------------------------------------------------------------------------------
 * 1.1      | 23-10-2025    | Adarsh Puthalath | Added RERA Registration Flag Validation
 * 1.2      | 05-11-2025    | MS               | Added KYC Validation for SPA Generation
 *************************************************************************************/
public without sharing class GenerateSPALWCController {
    
    @AuraEnabled
    public static String getCustomerUnitsAndGenerateSPA(String salesBookingId){
        System.debug('salesBookingId ::::: '+salesBookingId);
        String result = 'error';
        Map<Id,Customer_Unit__c> customerUnitMap;
        
        try {
            //logButtonClick(salesBookingId);
            Sales_Booking__c salesBooking=[SELECT Id,Unregistered_Agency_Name__c,Agency__c,Project__c, Project__r.Property_Status__c,
                                           Project__r.Registered_with_RERA__c  FROM Sales_Booking__c Where Id=: salesBookingId];

            //v1.1
            if(salesBooking.Project__r.Registered_with_RERA__c != 'Yes' && !Test.isRunningTest()){
                return 'reraRegistrationValidation';
            }

            // Fetch active Escrow and Corporate accounts for the project
            List<Bank_Master__c> bankMasterList = [
                SELECT Id, Project__c, Account_Type__c 
                FROM Bank_Master__c 
                WHERE Project__c = :salesBooking.Project__c
                AND Active__c = true
                AND Account_Type__c IN ('Escrow Account', 'Corporate Account')
            ];
            
            // 1.2 
            List<Buyer__c> buyerList = [
                SELECT Id, Buyer_Name__c, Arabic_Buyer_Name__c 
                FROM Buyer__c 
                WHERE Sales_Booking__c = :salesBookingId AND ( Status__c = 'Active' OR  Status__c = null ) AND KYC_Approval_Status__c != 'KYC Approved'
            ];
            
            // Check for Escrow Account
            Boolean hasEscrow = false;
            Boolean hasCorporate = false;
            
            for (Bank_Master__c bm : bankMasterList) {
                if (bm.Account_Type__c == 'Escrow Account') {
                    hasEscrow = true;
                }
                if (bm.Account_Type__c == 'Corporate Account') {
                    hasCorporate = true;
                }
            }
            
            // Validation
            if (!hasEscrow) {
                // If no escrow account exists
                if (!(salesBooking.Project__r.Property_Status__c == 'Ready' && hasCorporate)) {
                    // Only throw error if project is not Ready with corporate account
                    return 'escrowValidation';
                }
            }

            if(!buyerList.isEmpty()){
                return 'kycNotCompleted';
            }
            /*List<Bank_Master__c> bankMasterList=[SELECT Id,Project__c,Account_Type__c FROM Bank_Master__c where Account_Type__c = 'Escrow Account' and Project__c =: salesBooking.Project__c and Active__c =true];
            if(bankMasterList.isEmpty()){
                return 'escrowValidation';
            }*/
            customerUnitMap = new Map<Id,Customer_Unit__c>([SELECT Id, Sales_Booking__r.Project__r.Project_Code__c, Inventory__r.Unit_Type__c,Inventory__r.Unit_Name__c FROM Customer_Unit__c WHERE Sales_Booking__c = :salesBookingId]);
            system.debug('customerUnitMap ::::: '+ customerUnitMap);
            if(!customerUnitMap.isEmpty()){
                CreateDrawloopDoc.createDoc(customerUnitMap.keySet(), customerUnitMap.values()[0].Sales_Booking__r.Project__r.Project_Code__c, null,null,'SPA');
            }

            result = 'success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
        return result;
    }
   
}