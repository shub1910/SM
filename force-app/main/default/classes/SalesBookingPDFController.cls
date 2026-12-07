//-- Created by Suresh
//-- Controller for FGR_ROI.vfp (PDF)
public with sharing class SalesBookingPDFController {

    public Sales_Booking__c sb { get; private set; }
    public Buyer__c buyer { get; private set; }
    public Fixed_Guaranteed_Returns__c fgr { get; private set; }
    public String SignatureEmail { get; set; }

    public SalesBookingPDFController() {

        String fgrIdParam = ApexPages.currentPage().getParameters().get('id');
        this.SignatureEmail = System.Label.SamanaSignatureEmail;
        if (String.isBlank(fgrIdParam)) {
            return;
        }

        List<Fixed_Guaranteed_Returns__c> fgrList = [
            SELECT Id,
                   Agreement_Start_Date__c,
                   No_Of_Years__c,
                   DED_License_Number__c,
                   Annual_FGR_Amount__c,
                   Sales_Booking__c
            FROM Fixed_Guaranteed_Returns__c
            WHERE Id = :fgrIdParam
        ];

        if (fgrList.isEmpty()) {
            return;
        }

        fgr = fgrList[0];

        if (fgr.Sales_Booking__c == null) {
            return;
        }

        List<Sales_Booking__c> sbList = [
            SELECT Id,
                   Name,
                   List_of_Units__c,
                   Selling_Price__c,
                   Project__r.Name,
                   Inventory__r.Usage_Type__c,
                   Project__r.Master_Community__c,
                   Project__r.Operating_Unit__r.Name,
                   (
                       SELECT Id,
                              Buyer_Type__c,
                              Buyer_Name__c,
                              Nationality__c,
                              Trade_License_Number__c,
                              Account__r.Name,
                              Account__r.Nationality__c,
                              Account__r.Passport_Number__c
                       FROM Buyers__r
                       ORDER BY CreatedDate ASC
                   )
            FROM Sales_Booking__c
            WHERE Id = :fgr.Sales_Booking__c
        ];

        if (sbList.isEmpty()) {
            return;
        }

        sb = sbList[0];

        if (sb.Buyers__r != null && !sb.Buyers__r.isEmpty()) {
            buyer = sb.Buyers__r[0];
        }
    }
}