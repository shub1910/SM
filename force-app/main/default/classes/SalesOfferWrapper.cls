public without sharing class SalesOfferWrapper {
    @AuraEnabled public String customerName        { get; set; }
    //added by amay
    @AuraEnabled public String firstName        { get; set; }
    @AuraEnabled public String lastName        { get; set; }
    @AuraEnabled public String mobileCountryCode        { get; set; }
    @AuraEnabled public String mobile           { get; set; }
    @AuraEnabled public String customerEmail      { get; set; }
    @AuraEnabled public String customerMobile      { get; set; }
    @AuraEnabled public String countryCode         { get; set; }
    @AuraEnabled public String address             { get; set; }
    @AuraEnabled public String city                { get; set; }
    @AuraEnabled public String country             { get; set; }
    @AuraEnabled public List<Inventory> inventory  { get; set; }
    @AuraEnabled public Blob offerAttachment       { get; set; }

    public Class Inventory{
        @AuraEnabled public String itemCode                        { get; set; } // inventory code
        @AuraEnabled public String itemId                          { get; set; } // inventory id
        @AuraEnabled public String noOfBedroom                     { get; set; } // take it from inventory
        @AuraEnabled public String areaSqft                        { get; set; } // take it from inventory
        @AuraEnabled public Decimal price                          { get; set; }
        @AuraEnabled public Decimal discount                       { get; set; }
        @AuraEnabled public Decimal tokenAmount                    { get; set; }
        @AuraEnabled public String unitType                        { get; set; }
        @AuraEnabled public String projectName                     { get; set; }
        @AuraEnabled public String projectId                       { get; set; }  //project id
        @AuraEnabled public Id selectedPaymentPlanId               { get; set; }  // can only pass id
        @AuraEnabled public PaymentPlan selectedPaymentPlan        { get; set; }  // retrieve from Payment_Plan__c based on the selected payment plan Id ie shared above
        @AuraEnabled public List<PaymentScheduleItem> paymentLines { get; set; } //if null then query Payment_Schedule__c records based on selectedPaymentPlanId else if not null it will have values
        @AuraEnabled public Decimal regisFees                       { get; set; }
        @AuraEnabled public Decimal otherCharges                    { get; set; }
        @AuraEnabled public Decimal sellingPrice                    { get; set; }
        @AuraEnabled public Id discountId                           { get; set; }
    }

    public Class PaymentPlan{
        @AuraEnabled public String name    { get; set; }
        @AuraEnabled public Date startDate { get; set; } 
        @AuraEnabled public Date endDate   { get; set; }
        @AuraEnabled public String type    { get; set; }
        @AuraEnabled public Boolean active { get; set; }
    }

    public Class PaymentScheduleItem{
        @AuraEnabled public String installmentName { get; set; }
        @AuraEnabled public Date dueDate           { get; set; }
        @AuraEnabled public String milestoneName   { get; set; }
        @AuraEnabled public String percent         { get; set; }
        @AuraEnabled public String amount          { get; set; } // percent/100 * price
    }

    //Create sales offer record with projct Id, Inventory Id
    //create Selected_Payment_Plan__c record using paymentPlan Id and salesoffer Id
    //create Payment_Line_Item__c record using PaymentScheduleItem wrapper

}