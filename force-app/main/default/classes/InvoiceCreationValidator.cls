public class InvoiceCreationValidator {

    @InvocableMethod(label='Validate Invoice Creation' description='Checks whether Service Charges and Hand Over Invoice have been created for the Customer Unit.')
    public static List<Response> validateInvoiceCreation(List<Request> requests) {
        List<Response> responses = new List<Response>();
        Set<Id> caseIds = new Set<Id>();
        Map<Id, Response> responseMap = new Map<Id, Response>();

        for (Request req : requests) {
            Response res = new Response();

            if (req.recId == null) {
                res.success = false;
                res.message = 'Record Id is required.';
                responses.add(res);
                continue;
            }

            if (req.recId.getSObjectType() != Case.SObjectType) {
                res.success = false;
                res.message = 'Provided record is not a Case.';
                responses.add(res);
                continue;
            }

            caseIds.add(req.recId);
            responseMap.put(req.recId, res);
        }

        if (!caseIds.isEmpty()) {
            Map<Id, Case> caseMap = new Map<Id, Case>([SELECT Id, Existing_Customer_Unit__c, Existing_Customer_Unit__r.Selling_Price_Inclusive_VAT__c,
                                                       		Existing_Customer_Unit__r.Project__r.Handover_Eligibility_Percent__c FROM Case WHERE Id IN :caseIds]);
            
            Set<Id> customerUnitIds = new Set<Id>();
            for(Case c : caseMap.values()) {
                if (c.Existing_Customer_Unit__c != null) {
                    customerUnitIds.add(c.Existing_Customer_Unit__c);
                }
            }

            Map<Id, Set<String>> customerUnitInvoiceTypes = new Map<Id, Set<String>>();
            if (!customerUnitIds.isEmpty()) {
                for (Invoice__c inv : [SELECT Customer_Unit__c, Invoice_Item_type__c FROM Invoice__c WHERE Customer_Unit__c IN :customerUnitIds
                    AND Invoice_Item_type__c IN ('Service Charges', 'Hand Over Invoice')
                ]) {
                    if (!customerUnitInvoiceTypes.containsKey(inv.Customer_Unit__c)) {
                        customerUnitInvoiceTypes.put(inv.Customer_Unit__c, new Set<String>());
                    }

                    customerUnitInvoiceTypes.get(inv.Customer_Unit__c).add(inv.Invoice_Item_type__c);
                }
            }
            
            Map<Id, Decimal> customerUnitVsPaidAmountMap = GenerateEligibleInvoices.getCustomerUnitVsPaidAmount(customerUnitIds);
            for (Id caseId : caseIds) {
                Response res = responseMap.get(caseId);

                Case c = caseMap.get(caseId);

                if (c == null || c.Existing_Customer_Unit__c == null) {
                    res.success = false;
                    res.message = 'Customer Unit not found.';
                    continue;
                }
                
                Decimal paidAmount = customerUnitVsPaidAmountMap.get(c.Existing_Customer_Unit__c) != null ? customerUnitVsPaidAmountMap.get(c.Existing_Customer_Unit__c) : 0;
                Decimal sellingPrice = c.Existing_Customer_Unit__r.Selling_Price_Inclusive_VAT__c != null ? c.Existing_Customer_Unit__r.Selling_Price_Inclusive_VAT__c : 0;
                Decimal thresholdPercent = (c.Existing_Customer_Unit__r.Project__r != null && c.Existing_Customer_Unit__r.Project__r.Handover_Eligibility_Percent__c != null) 
                    ? c.Existing_Customer_Unit__r.Project__r.Handover_Eligibility_Percent__c : 0;
                
                Decimal thresholdAmount = (sellingPrice * thresholdPercent) / 100;
                
                if (paidAmount < thresholdAmount) {
                    res.success = false;
                    res.message = 'Please ensure that invoices for ' + c.Existing_Customer_Unit__r.Project__r.Handover_Eligibility_Percent__c + '% payment have been created.';
                    continue;
                }

                Set<String> invoiceTypes = customerUnitInvoiceTypes.get(c.Existing_Customer_Unit__c);

                if (invoiceTypes != null && invoiceTypes.contains('Service Charges') && invoiceTypes.contains('Hand Over Invoice')) {
                    res.success = true;
                    res.message = 'Invoices created.';
                    
                } else {
                    res.success = false;
                    res.message = 'Please ensure that both the Hand Over Invoice and Service Charges Invoice have been created before completing the task.';
                }
            }

            for (Request req : requests) {
                if (req.recId != null && req.recId.getSObjectType() == Case.SObjectType) {
                    responses.add(responseMap.get(req.recId));
                }
            }
        }

        return responses;
    }
    
    public class Request {
        @InvocableVariable(required=true) public Id recId;
    }
    
    public class Response {
        @InvocableVariable public Boolean success;
        @InvocableVariable public String message;
    }
}