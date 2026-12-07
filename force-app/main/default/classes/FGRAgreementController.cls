public with sharing class FGRAgreementController {
    public Fixed_Guaranteed_Returns__c fgr { get; set; }
    public List<Buyer__c> lstBuyers { get; set; }
     public String SignatureEmail { get; set; }

   
    public FGRAgreementController(ApexPages.StandardController stdCtrl) {
        Id fgrId = stdCtrl.getId();
        this.SignatureEmail = System.Label.SamanaSignatureEmail; 
        try {
         
            fgr = [
                SELECT Id, Name, No_Of_Years__c, Annual_FGR_Amount__c,
                       Project__r.Name,
                       DED_License_Number__c,
                       Project__r.Address_1__c,
                       Project__r.Operating_Unit__r.Name,
                       Sales_Booking__c,
                       Sales_Booking__r.Id,     
                       Sales_Booking__r.Selling_Price__c,
                       Sales_Booking__r.Trade_License_Number__c,
                       Customer_Unit__r.Name,
                	   Customer_Unit__r.Inventory__r.Usage_Type__c,
                       Agreement_Start_Date__c
                       
                FROM Fixed_Guaranteed_Returns__c
                WHERE Id = :fgrId
                LIMIT 1
            ];

            if (fgr.Sales_Booking__r != null) {                
               lstBuyers = [SELECT Id, Buyer_Type__c, Buyer_Name__c, Nationality__c, Passport_Number__c, Sales_Booking__c FROM Buyer__c WHERE Sales_Booking__c = :fgr.Sales_Booking__c AND Status__c = 'Active' order by Primary_Party__c desc limit 3];
            }

        } catch (Exception e) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'FGR record not found.'));
        }
    }
}