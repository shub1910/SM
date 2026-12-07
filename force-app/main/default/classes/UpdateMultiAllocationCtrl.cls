//Test class :- UpdateMultiAllocationCtrlTest

public class UpdateMultiAllocationCtrl {
    
    public class ResponseWrapper {
        @AuraEnabled
        public List<SalesBookingWrapper> salesBookings;
        
        @AuraEnabled
        public ReceiptWrapper receiptData;
    }
    
    public class ReceiptWrapper {
        @AuraEnabled
        public Boolean displayFields;
        
        @AuraEnabled
        public Boolean identified;
        
        @AuraEnabled
        public String chargesBornByCustomer;
        
        @AuraEnabled
        public Decimal totalAmt;
        
        @AuraEnabled
        public Decimal creditCardAmt;
        
        @AuraEnabled
        public Decimal unAppliedAmt;
        
        @AuraEnabled
        public Boolean cleared;
        
        @AuraEnabled
        public Decimal calculatedAmt;
        
        public ReceiptWrapper(){
            this.displayFields = false;
        }
    }
    
    public class SalesBookingWrapper {
        @AuraEnabled
        public string name;
        @AuraEnabled
        public integer index;
        @AuraEnabled
        public Decimal amountToTransfer;
        @AuraEnabled
        public Decimal totalOutstanding;
        @AuraEnabled
        public Boolean isPrimary;
        @AuraEnabled
        public string customerUnit;
        @AuraEnabled
        public string json;
    }

    @AuraEnabled(cacheable=true)
    public static ResponseWrapper fetchSalesBookingDetails(string recordId){
        ResponseWrapper response = new ResponseWrapper();
        response.salesBookings = new List<SalesBookingWrapper>();
        response.receiptData = new ReceiptWrapper();
        Case data = [SELECT Id,JSON_Data__c,JSON_Finance__c,Existing_Customer_Unit__c,Sales_Booking__r.Name,Amount__c,
                     Receipt__r.Receipt_Amount_Number__c,
                     Receipt__r.Mode_of_Payment__c,
                     Receipt__r.Unidentified__c,Receipt__r.Sales_Booking__c,Receipt__r.Customer_Unit__c,
                     Receipt__r.Credit_Card_Service_Charge_Amount__c,
                     Receipt__r.Unapplied_Amount__c,
                     Receipt__r.Charges_Born_By_Customer__c,
                     Receipt__r.Oracle_Receipt_Status__c,
                     Receipt__r.Service_Charge_Percent__c
                     FROM case WHERE Id=:recordId];
        if (data.Receipt__r.Mode_of_Payment__c == 'Credit Card') {
            Invoice_VAT_Map__mdt metadata = [SELECT DeveloperName, Label,Item_Type__c,VAT_Rate__c,VAT_Type__c
                                        FROM Invoice_VAT_Map__mdt
                                        WHERE Item_Type__c='Credit Card Charges'];
            response.receiptData.displayFields = true;
            response.receiptData.identified = data.Receipt__r.Unidentified__c == false
                && data.Receipt__r.Sales_Booking__c == null
                && data.Receipt__r.Customer_Unit__c == null;
            response.receiptData.totalAmt = data.Receipt__r.Receipt_Amount_Number__c;
            response.receiptData.unAppliedAmt = data.Receipt__r.Unapplied_Amount__c != null ? data.Receipt__r.Unapplied_Amount__c : 0;
            response.receiptData.chargesBornByCustomer = data.Receipt__r.Charges_Born_By_Customer__c;
            if (response.receiptData.chargesBornByCustomer == 'Yes') {
                if (data.Receipt__r.Credit_Card_Service_Charge_Amount__c != null && data.Receipt__r.Credit_Card_Service_Charge_Amount__c > 0){
                    response.receiptData.creditCardAmt = data.Receipt__r.Credit_Card_Service_Charge_Amount__c;
                } else {
                    Decimal receiptAmt = response.receiptData.unAppliedAmt;
                    Decimal invItemAmt = CreateInvoiceController.getInvoiceDueAmount(response.receiptData.unAppliedAmt,data.Receipt__r.Service_Charge_Percent__c != null ? data.Receipt__r.Service_Charge_Percent__c : 2.5);
                    Decimal invItemWithVAT = invItemAmt - CreateInvoiceController.getInvoiceDueAmount(invItemAmt,metadata.VAT_Rate__c);
                    Decimal invPaidAmtIncVat = invItemWithVAT + ((invItemWithVAT * metadata.VAT_Rate__c) /100);
                    response.receiptData.creditCardAmt = invPaidAmtIncVat;
                    response.receiptData.unAppliedAmt = response.receiptData.unAppliedAmt - response.receiptData.creditCardAmt;
                }
            }
            
            
            response.receiptData.cleared = data.Receipt__r.Oracle_Receipt_Status__c == 'CLEARED';
            response.receiptData.calculatedAmt = 101;//TODO
        }
        Integer index = 1;
        Decimal amountToTransfer = data.Amount__c;
        List<Object> rawList = new List<Object>();
        if (!String.isBlank(data.JSON_Finance__c)) {
            rawList = (List<Object>) JSON.deserializeUntyped(data.JSON_Finance__c);
        } else if (!String.isBlank(data.JSON_Data__c)) {
            rawList = (List<Object>) JSON.deserializeUntyped(data.JSON_Data__c);
        }
        for (Object item : rawList) {
            Map<String, Object> receipt = (Map<String, Object>) item;
            Customer_Unit__c customerUnit = [SELECT Id, Name, Total_Outstanding_Amount__c,Sales_Booking__r.Name
                                             From Customer_Unit__c WHERE Id =:String.valueOf(receipt.get('Customer_Unit__c'))];
            SalesBookingWrapper wrapper = new SalesBookingWrapper();
            wrapper.customerUnit = customerUnit.Name;
            wrapper.totalOutstanding = customerUnit.Total_Outstanding_Amount__c;
            wrapper.amountToTransfer = Decimal.valueOf(String.valueOf(receipt.get('amountToTransfer')));
            wrapper.name = customerUnit.Sales_Booking__r.Name;
            wrapper.json = JSON.serialize(item);
            wrapper.index = index++;
            response.salesBookings.add(wrapper);
            amountToTransfer = amountToTransfer - wrapper.amountToTransfer;
        }
        Customer_Unit__c customerUnit = [SELECT Id, Name, Total_Outstanding_Amount__c
                                                  From Customer_Unit__c WHERE Id =: data.Existing_Customer_Unit__c];
        SalesBookingWrapper wrapper = new SalesBookingWrapper();
        wrapper.name = data.Sales_Booking__r.Name;
        wrapper.isPrimary = true;
        wrapper.amountToTransfer = amountToTransfer;
        wrapper.customerUnit = customerUnit.Name;
        wrapper.totalOutstanding = customerUnit.Total_Outstanding_Amount__c;
        wrapper.index = index++;
        response.salesBookings.add(wrapper);
        return response;
    }
    
    @AuraEnabled
    public static void updateCase(string recordId, string updatedJSON, Decimal totalAmount, Decimal uiLimit){
        Case data = [SELECT Id,JSON_Data__c,JSON_Finance__c,Existing_Customer_Unit__c,Sales_Booking__r.Name,Amount__c,
                     Receipt__c,Receipt__r.Unapplied_Amount__c,Amount_Finance__c
                     FROM case WHERE Id=:recordId];
       Decimal effectiveLimit = (uiLimit != null && uiLimit > 0) ? uiLimit : data.Receipt__r.Unapplied_Amount__c;
       if(effectiveLimit != null) {
        effectiveLimit = effectiveLimit.setScale(2);
        }
        if (totalAmount > effectiveLimit) {
            throw new AuraHandledException('Total amount Entered: '+totalAmount+' cannot be greater than receipt unapplied amount: '+effectiveLimit);
        }
        else if(totalAmount <= 0) {
             throw new AuraHandledException('Total amount Entered should be greater than 0');
        }
        UPDATE new Case(Id=recordId,JSON_Finance__c=updatedJSON,Amount_Finance__c=totalAmount);
    }
}