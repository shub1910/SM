global class SendPaymentReminderBatch 
implements Database.Batchable<SObject>, Database.Stateful {

    private Integer totalFetched = 0;
    private Integer totalProcessed = 0;
    global Integer batchSize = 200;

    private Set<Id> myInvoiceIds;
    global SendPaymentReminderBatch() {
        this.myInvoiceIds = null;
    }

    global SendPaymentReminderBatch(Set<Id> myInvoiceIds) {
        this.myInvoiceIds = myInvoiceIds;
    }

    global Database.QueryLocator start(Database.BatchableContext bc) {

        Date today = Date.today();
        List<Date> targetDates = new List<Date>{
            today, today.addDays(7), today.addDays(14),
            today.addDays(-5), today.addDays(-20)
        };

        if (myInvoiceIds != null && !myInvoiceIds.isEmpty()) {
            return Database.getQueryLocator([
                SELECT Id, Name, Invoice_Due_Date__c, Invoice_Status__c, Invoice_Category__c,
                       Due_Amount_Inclusive_VAT__c, BalanceToPay__c, Billing_Date__c,
                       Customer_Unit__c, Customer_Unit__r.Name,
                       Customer_Unit__r.Unit_Active__c,
                       Customer_Unit__r.Balance_to_Pay_Installment__c,
                       Customer_Unit__r.Project__r.Name,
                       Customer_Unit__r.Account__r.Name,
                       Customer_Unit__r.Account__r.Email_Address__c
                FROM Invoice__c
                WHERE Id IN :myInvoiceIds
              AND Customer_Unit__r.Unit_Active__c = 'Yes'
              AND Invoice_Status__c NOT IN ('Paid','Canceled','Reversed')
              AND TransactionType_Name__c = 'Payment plan Invoices'
              AND BalanceToPay__c >= 1000
              AND Invoice_Due_Date__c IN :targetDates
              AND Customer_Unit__r.Is_Investor_Unit__c = false
              AND Customer_Unit__r.Is_JV_Unit__c = false
              AND Customer_Unit__r.Is_Management_Unit__c = false
              AND Customer_Unit__r.DNC__c = false
            ORDER BY Customer_Unit__c, Invoice_Due_Date__c
            ]);
        }

        return Database.getQueryLocator([
            SELECT Id, Name, Invoice_Due_Date__c, Invoice_Status__c, Invoice_Category__c,
                   Due_Amount_Inclusive_VAT__c, BalanceToPay__c, Billing_Date__c,
                   Customer_Unit__c, Customer_Unit__r.Name,
                   Customer_Unit__r.Unit_Active__c,
                   Customer_Unit__r.Balance_to_Pay_Installment__c,
                   Customer_Unit__r.Project__r.Name,
                   Customer_Unit__r.Account__r.Name,
                   Customer_Unit__r.Account__r.Email_Address__c
            FROM Invoice__c
            WHERE Customer_Unit__r.Unit_Active__c = 'Yes'
              AND Invoice_Status__c NOT IN ('Paid','Canceled','Reversed')
              AND TransactionType_Name__c = 'Payment plan Invoices'
              AND BalanceToPay__c >= 1000
              AND Invoice_Due_Date__c IN :targetDates
              AND Customer_Unit__r.Is_Investor_Unit__c = false
              AND Customer_Unit__r.Is_JV_Unit__c = false
              AND Customer_Unit__r.Is_Management_Unit__c = false
              AND Customer_Unit__r.DNC__c = false
            ORDER BY Customer_Unit__c, Invoice_Due_Date__c
        ]);
    }

    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        List<Invoice__c> invoices = (List<Invoice__c>) scope;
        if (invoices.isEmpty()) return;

        totalFetched += invoices.size();

        try {
            ReminderEmailService.sendReminderEmails(invoices);
            totalProcessed += invoices.size();
        } catch (Exception e) {
            System.debug('ERROR: ' + e.getMessage());
        }
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('>>> [BATCH] finished | fetched=' + totalFetched +' | processed=' + totalProcessed);
    }
}