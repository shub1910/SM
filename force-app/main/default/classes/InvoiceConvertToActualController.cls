public with sharing class InvoiceConvertToActualController{
    public InvoiceConvertToActualController() {
    }

    @AuraEnabled
    public static Result updateInvoiceAndOracleCallout(String invoiceId){
        if (String.isNotBlank(invoiceId)) {
            Id recordId = (Id)invoiceId;

            if (recordId.getSObjectType() == Commission_Detail__c.SObjectType) {
                return updateCommissionDetailToActualAndDoCallout(invoiceId);
            }
        }
        Result resultRec = new Result();
        System.debug('invoiceId ::::: '+invoiceId);
        String invoiceCategoryBeforeUpdate = '';
        List<Payment_Line_Item__c> updatePaymentLineItemList = new List<Payment_Line_Item__c>();
        Invoice__c invoiceRecord = [SELECT Id, Validated__c, Sync_Invoice_to_Oracle__c, Invoice_Category__c,Payment_Term__c, BalanceToPay__c, Invoice_Due_Date__c, overdued__c 
                                    FROM Invoice__c 
                                    WHERE Id =:invoiceId];
        invoiceCategoryBeforeUpdate = invoiceRecord.Invoice_Category__c;
        System.debug('invoiceCategoryBeforeUpdate ::::: '+invoiceCategoryBeforeUpdate);
        if(invoiceRecord.Invoice_Category__c.equalsIgnoreCase('Proforma')){
            invoiceRecord.Sync_Invoice_to_Oracle__c= true;
            invoiceRecord.Invoice_Category__c= 'Actual';
            if(invoiceRecord.Payment_Term__c != null) {
                 Payment_Line_Item__c paymentRec = new Payment_Line_Item__c(
                                                    Id = invoiceRecord.Payment_Term__c,
                                                    Invoice_Generated__c = true);
                 updatePaymentLineItemList.add(paymentRec);
            }
        }

        invoiceRecord.Validated__c= true;
        invoiceRecord.Billing_Date__c = System.today();
        invoiceRecord.GL_Date__c = System.today();

        if (invoiceRecord.BalanceToPay__c > 0 && 
            invoiceRecord.Invoice_Due_Date__c < System.today()) {           
            invoiceRecord.overdued__c = true;
        }
        else {
            invoiceRecord.overdued__c = false;
        }
        //Invoice__c invoiceRec = new Invoice__c(Id= invoiceId, Validated__c= true, Sync_Invoice_to_Oracle__c= true, Invoice_Category__c='Actual');
        try {
            update invoiceRecord;
            if(updatePaymentLineItemList != null) {
                update updatePaymentLineItemList;
            }
            system.debug('invoiceRecord ::::: '+ invoiceRecord);
            //if(invoiceRecord.Invoice_Category__c.equalsIgnoreCase('Proforma')){
            if(invoiceCategoryBeforeUpdate.equalsIgnoreCase('Proforma')){
                resultRec.responseMsg = 'success';
                resultRec.IdOrErrorMsg = 'Invoice converted and synced.';
            } else {
                resultRec.responseMsg = 'success';
                resultRec.IdOrErrorMsg = 'Invoice validated.';
            }
        } catch (Exception e) {
            //throw new AuraHandledException(e.getMessage());
            resultRec.responseMsg = 'error';
            resultRec.IdOrErrorMsg = e.getMessage();
            return resultRec;
        }
        return resultRec;
    }

    @AuraEnabled
    public static Result updateCommissionDetailToActualAndDoCallout(String commissionDetailId) {
        System.debug('commission Detail Id: '+commissionDetailId);
        Result resultRec = new Result();
        String cdCategoryBeforeUpdate = '';
        Commission_Detail__c commissionDetailRecord = [SELECT Id, Sync_To_CRE__c, Commission_Category__c, Type__c, Status__c, Customer_Unit__c, Realised_Collection__c, 
                                                        Customer_Unit__r.Realise_Collection__c, Customer_Unit__r.Selling_Price_Number__c, Customer_Unit__r.Down_payment_amount__c,
                                                       Customer_Unit__r.Selling_Price_Inclusive_VAT__c
                                                FROM Commission_Detail__c 
                                                WHERE Id =:commissionDetailId
                                            ];
        cdCategoryBeforeUpdate = commissionDetailRecord.Status__c;
        System.debug('cd Category Before Update: '+cdCategoryBeforeUpdate);

        if(commissionDetailRecord.Status__c.equalsIgnoreCase('Proforma')){
            commissionDetailRecord.Sync_To_CRE__c = true;
            commissionDetailRecord.Status__c = 'Actual';
            
            if(commissionDetailRecord.Customer_Unit__c != null) {
                commissionDetailRecord.Realised_Collection__c = commissionDetailRecord.Customer_Unit__r.Realise_Collection__c;
                commissionDetailRecord.Selling_Price__c = commissionDetailRecord.Customer_Unit__r.Selling_Price_Number__c;
                commissionDetailRecord.Down_Payment_Amount__c = commissionDetailRecord.Customer_Unit__r.Down_payment_amount__c;
                commissionDetailRecord.Commission_Sales_Value__c = commissionDetailRecord.Customer_Unit__r.Selling_Price_Inclusive_VAT__c;
            }
        }

        try {
            update commissionDetailRecord;
            if(cdCategoryBeforeUpdate.equalsIgnoreCase('Proforma')) {
                resultRec.responseMsg = 'success';
                resultRec.IdOrErrorMsg = 'Commission Detail record converted and synced.';
            } else {
                resultRec.responseMsg = 'success';
                resultRec.IdOrErrorMsg = 'Commission Detail record validated.';
            }
        } catch (Exception ex) {
            resultRec.responseMsg = 'error';
            resultRec.IdOrErrorMsg = ex.getMessage();
            return resultRec;
        }
        return resultRec;
    }

    public class Result {
        @AuraEnabled
        public String responseMsg { get;set; }
        @AuraEnabled
        public String IdOrErrorMsg { get;set; }
    }
}