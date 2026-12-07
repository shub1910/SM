public with sharing class GenerateResaleInvoicesController {
    
    @AuraEnabled
    public static String generateInvoices(Id caseId) {
        try {
            // 1. Query Case
            Case cs = [SELECT Id, Amount_Finance__c, Existing_Customer_Unit__c, Accelerated_Invoice_Generated__c,
                       Existing_Customer_Unit__r.Sales_Booking__c 
                       FROM Case WHERE Id = :caseId LIMIT 1];
                       
            if (cs.Accelerated_Invoice_Generated__c == true) {
                return 'Accelerated invoices have already been generated for this case.';
            }
            
            if (cs.Amount_Finance__c == null || cs.Amount_Finance__c <= 0) {
                return 'Case Amount Finance is zero or null. Cannot process.';
            }
            if (cs.Existing_Customer_Unit__c == null) {
                return 'Existing Customer Unit is missing on the Case.';
            }
            
            Id oldSalesBookingId = cs.Existing_Customer_Unit__r.Sales_Booking__c;
            if (oldSalesBookingId == null) {
                return 'Sales Booking missing on Existing Customer Unit.';
            }

            // 2. Query only UN-INVOICED tail-end PLIs
            List<Payment_Line_Item__c> uninvoicedPlis = [
                SELECT Id, Due_Amount_Number__c, Payment_Date__c 
                FROM Payment_Line_Item__c 
                WHERE Selected_Payment_Plan__r.Is_Active__c = true 
                  AND Selected_Payment_Plan__r.Sales_Booking__c = :oldSalesBookingId 
                  AND Invoice_Generated__c = false 
                ORDER BY Payment_Date__c DESC, Installment__c DESC
            ];
            
            if (uninvoicedPlis.isEmpty()) {
                return 'No un-invoiced Payment Line Items found for the old Sales Booking.';
            }

            // 3. Collect PLI IDs using FinanceUtility
            List<String> pliIds = FinanceUtility.getRequiredPaymentLineItemIds(cs.Amount_Finance__c, uninvoicedPlis);
            
            if (pliIds.isEmpty()) {
                return 'No eligible PLIs found to generate invoices.';
            }
            
            // 4. Generate Invoices
            Boolean oldFlag = CreateInvoiceController.byPassQuery;
            Map<Id, Id> invoiceMap;
            try {
                CreateInvoiceController.byPassQuery = true;
                invoiceMap = CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(pliIds, true);
            } finally {
                CreateInvoiceController.byPassQuery = oldFlag;
            }
            
            List<Id> newInvoiceIds = new List<Id>();
            for(String pliId : pliIds) {
                if(invoiceMap != null && invoiceMap.containsKey(pliId)) {
                    newInvoiceIds.add(invoiceMap.get(pliId));
                }
            }
            
            if (newInvoiceIds.isEmpty()) {
                return 'No invoices were generated.';
            }
            
            List<Invoice__c> invoicesToTag = new List<Invoice__c>();
            for (Id invId : newInvoiceIds) {
                invoicesToTag.add(new Invoice__c(
                    Id = invId,
                    SubType__c = 'Accelerated Payment',
                    Is_Accelerated_Payment__c = true
                ));
            }
            if (!invoicesToTag.isEmpty()) {
                update invoicesToTag;
            }

            List<Invoice__c> invoices = [SELECT Id, Name FROM Invoice__c WHERE Id IN :newInvoiceIds];
            
            // Query Receipts and Credit Memos for application
            Id customerUnitId = cs.Existing_Customer_Unit__c;
            
            List<Receipt__c> receipts = [
                SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Receipt_Date__c, Applied_Amount_Number__c
                FROM Receipt__c 
                WHERE Customer_Unit__c = :customerUnitId 
                  AND (Receipt_Status__c = 'Available' OR Receipt_Status__c = 'Partially Applied' OR Receipt_Status__c = 'Open')
                  AND Unapplied_Amount__c > 0
            ];
            
            List<Credit_Memo__c> creditMemos = [
                SELECT Id, Name, Customer_Unit__c, Unapplied_Amount__c, Credit_Memo_Date__c, Applied_Amount_Number__c
                FROM Credit_Memo__c 
                WHERE Customer_Unit__c = :customerUnitId
                  AND Cancelled__c = false
                  AND Unapplied_Amount__c > 0
            ];

            // 5. Apply Payments
            if(!invoices.isEmpty() && (!receipts.isEmpty() || !creditMemos.isEmpty())) {
                InvoiceTailendApplication.applyPayments(invoices, receipts, creditMemos);
            }
            
            update new Case(Id = caseId, Accelerated_Invoice_Generated__c = true);

            return 'Success';
        } catch (Exception e) {
            return 'Error: ' + e.getMessage() + ' at line ' + e.getLineNumber();
        }
    }
}