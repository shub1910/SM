public class ProformaInvoiceCreatorBatch implements Database.Batchable<SObject> {

    private String query;
    private Set<String> uprecordIdset = new Set<String> ();

    public ProformaInvoiceCreatorBatch(String query) {
        this.query = query;
    }

    public ProformaInvoiceCreatorBatch(Set<String> uptRecordSet) {
        uprecordIdset = uptRecordSet;
    }

    public ProformaInvoiceCreatorBatch() {}

    public Database.QueryLocator start(Database.BatchableContext BC) {

        if(!uprecordIdset.isEmpty()) {

            this.query = 'SELECT Id, Name, Payment_Date__c, Milestone__c, Milestone__r.Type__c, Milestone__r.Name, Milestone__r.Event_Type__c, Installment__c, Final_Amount__c, ' +
            'Milestone__r.Days__c, Milestone__r.Months__c, Invoice_Generated__c, VAT__c, Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__c, porformaInvoiceGenerationFailed__c, ' +
            'Invoice_Status__c, Balance_to_Pay__c, Selected_Payment_Plan__r.Sales_Booking__c, Due_Amount_Number__c, VAT_Rate__c, Payment_Milestone_Name__c, actualInvoiceGenerationFailed__c, ' +
            'Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c, isProformaInvoiceGenerated__c, ' +
            'Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c, Paid_Amount_Number__c, Selected_Payment_Plan__r.Customer_Unit__c, ' +
            '(SELECT Id, Name, Sync_Invoice_to_Oracle__c, Payment_Term__r.Invoice_Generated__c, Invoice_Category__c, Auto_created_by_Batch__c, Payment_Term__r.Payment_Date__c, Due_Amount_Inclusive_VAT__c FROM Invoices__r WHERE Invoice_Status__c != \'Canceled\') ' +
            'FROM Payment_Line_Item__c WHERE Id IN :uprecordIdset';

        } else if (this.query == null) {
            List<String> statusList = Label.Invoices_Status_List.split(',');
            Date invDate = System.today().addDays(30);
            this.query = 'SELECT Id, Name, Payment_Date__c, Milestone__c, Milestone__r.Type__c, Milestone__r.Name, Milestone__r.Event_Type__c, Installment__c, Final_Amount__c, ' +
                'Milestone__r.Days__c, Milestone__r.Months__c, Invoice_Generated__c, VAT__c, Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__c, porformaInvoiceGenerationFailed__c, ' +
                'Invoice_Status__c, Balance_to_Pay__c, Selected_Payment_Plan__r.Sales_Booking__c, Due_Amount_Number__c, VAT_Rate__c, Payment_Milestone_Name__c, actualInvoiceGenerationFailed__c, ' +
                'Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Project_Currency__c, isProformaInvoiceGenerated__c, ' +
                'Selected_Payment_Plan__r.Sales_Booking__r.Project__r.Project_Currency__c, Paid_Amount_Number__c, Selected_Payment_Plan__r.Customer_Unit__c, ' +
                '(SELECT Id, Name, Sync_Invoice_to_Oracle__c, Payment_Term__r.Invoice_Generated__c, Invoice_Category__c, Auto_created_by_Batch__c, Payment_Term__r.Payment_Date__c, Due_Amount_Inclusive_VAT__c FROM Invoices__r WHERE Invoice_Status__c != \'Canceled\') ' +
                'FROM Payment_Line_Item__c WHERE Invoice_Generated__c = false AND Payment_Date__c <= :invDate AND Payment_Date__c != null ' +
                'AND Selected_Payment_Plan__r.Customer_Unit__r.Status__c != \'Transferred\' AND Selected_Payment_Plan__r.Is_Active__c = true ' +
                'AND Selected_Payment_Plan__r.Customer_Unit__r.Unit_Active__c = \'Yes\' AND Installment__c != \'DP\' ' +
                'AND Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Deal_Status__c NOT IN :statusList ' +
                'AND Selected_Payment_Plan__r.Sales_Booking__r.Token_Acknowledgement__c = true ' +
                'AND Selected_Payment_Plan__r.Customer_Unit__r.Sales_Booking__r.Project__r.Allow_Auto_Invoice_Generation__c = true';
        }
        System.debug('Batch Query: ' + this.query);
        return Database.getQueryLocator(this.query);
    }
    
    public void execute(Database.BatchableContext BC, List<Payment_Line_Item__c> paymentTermList) {
        // commeting below code due to we had to run 
        List<String> paymentTermId = new List<String> ();
        Set<String> ptIdSet = new Set<String> ();
        for(Payment_Line_Item__c pl :paymentTermList) {
            ptIdSet.add(pl.Id);
        }

        paymentTermId.addAll(ptIdSet);
        if(!paymentTermId.isEmpty()) {
            CreateInvoiceController.byPassQuery = true;
            CreateInvoiceController.ProfromaInvoiveCreationFromInstallment(paymentTermId, true);
        }

        // System.debug('Processing ' + paymentTermList.size() + ' payment terms');
        // Map<Id, Decimal> paymentTermIdTotalDueAmountMap = new Map<Id, Decimal>();
        // List<Payment_Line_Item__c> pTList = new List<Payment_Line_Item__c>();
        // for (Payment_Line_Item__c pl : paymentTermList) {
        //     Decimal finalAmt = 0.0;
        //     if (!pl.Invoices__r.isEmpty()) {
        //         for (Invoice__c inv : pl.Invoices__r) {
        //             if (inv.Invoice_Category__c != 'Proforma' && pl.Invoice_Generated__c == true) {
        //                 finalAmt += inv.Due_Amount_Inclusive_VAT__c;
        //             }
        //         }
        //         if (finalAmt > 0) {
        //             paymentTermIdTotalDueAmountMap.put(pl.Id, finalAmt);
        //         }
        //         if (finalAmt > 0 && finalAmt < pl.Final_Amount__c && pl.isProformaInvoiceGenerated__c == false) {
        //             pTList.add(pl);
        //         }
        //     } else if (pl.isProformaInvoiceGenerated__c == false && pl.Invoice_Generated__c == false && pl.Final_Amount__c == pl.Balance_to_Pay__c) {
        //         pTList.add(pl);
        //     }
        // }
        // System.debug('Payment terms for proforma invoice generation: ' + pTList.size());
        // if (!pTList.isEmpty()) {
        //     Set<Id> paymentTermIds = PaymentLineItemTriggerHandler.createPorformaInvoiceForPaymentTerms(pTList, false, paymentTermIdTotalDueAmountMap, false);
        // }
    }

    public void finish(Database.BatchableContext BC) {
        System.debug('Proforma invoice batch job finished successfully.');
    }
}