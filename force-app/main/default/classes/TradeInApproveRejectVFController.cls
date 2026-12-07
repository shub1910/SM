public class TradeInApproveRejectVFController {
    public Id recordId { get; set; }
    public String message { get; set; }
    public Boolean actionTaken { get; set; }
    public Boolean isInitialLoad { get; set; } // Tracks initial load
    public Trade_in__c tradeInDetails { get; set; } // Holds Trade_in__c details

    public TradeInApproveRejectVFController(ApexPages.StandardController controller) {
        recordId = ApexPages.currentPage().getParameters().get('id'); 
        isInitialLoad = true; // Set to true only on initial load
        if (recordId == null) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Record ID is missing or invalid.'));
        } else {
            try {
                // Fetch the Trade_in__c record and check if Customer_Accepted__c is true
                tradeInDetails = [SELECT Name, Account__r.Name, Lead__r.Name,First_Name__c,Last_Name__c,Company_Name__c, Retail_Price__c, Final_Valuation__c, Customer_Accepted__c 
                                   FROM Trade_in__c 
                                   WHERE Id = :recordId LIMIT 1];
                actionTaken = tradeInDetails.Customer_Accepted__c; // Set actionTaken to true if Customer_Accepted__c is true
            } catch (Exception e) {
                ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, e.getMessage()));
            }
        }
        this.message = '';
    }

    public void accept() {
        updateCheckboxFields(true, false);
        message = 'Thank you, Samana Team will contact you for the next steps.';
        ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.CONFIRM, message));
        actionTaken = true; // Set to true after action
        isInitialLoad = false; // Set to false after action
    }

    public void reject() {
        updateCheckboxFields(false, true);
        message = 'Thank you, We are not going further for this Request!';
        ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.CONFIRM, message));
        actionTaken = true; // Set to true after action
        isInitialLoad = false; // Set to false after action
    }

    private void updateCheckboxFields(Boolean isAccepted, Boolean isRejected) {
        try {
            if (recordId == null) {
                throw new IllegalArgumentException('Record ID is not specified.');
            }
            Trade_in__c tradeIn = [SELECT Id, Customer_Accepted__c, Customer_Rejected__c
                                   FROM Trade_in__c
                                   WHERE Id = :recordId LIMIT 1];
            tradeIn.Customer_Accepted__c = isAccepted;
            tradeIn.Customer_Rejected__c = isRejected;
            update tradeIn;
        } catch (Exception e) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, e.getMessage()));
        }
    }
}