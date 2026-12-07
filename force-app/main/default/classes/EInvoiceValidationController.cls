/*************************************************************************************************************************
 * Class Name       : EInvoiceValidationController
 * Test Class       : EInvoiceValidationControllerTest
 * Description      : Controller for the eInvoiceValidation LWC. Lists invoices and credit memos eligible for E-Invoicing that are not
 *                    yet validated for E-Invoicing. Loads pages, selects pending IDs and queues batch validation.
 *
 * | Author  :  InfoBeans             |
 * |-----------------------------------------------------------------------------------------------------------
 **************************************************************************************************************************/
public with sharing class EInvoiceValidationController {

    // Keep this scope shared by loading, counting, Select All and batch processing.
    public static String pendingCriteria() {
        return 'Is_Eligible_For_E_Invoicing__c = true AND Validated_For_E_Invoicing__c = false';
    }

    public static String objectApiName(String documentType) {
        if (documentType == 'Invoice') {
            return 'Invoice__c';  
        }
        if (documentType == 'Credit Memo') {
            return 'Credit_Memo__c';
        }
        throw new AuraHandledException('Select Invoice or Credit Memo.');
    }

    private static Integer checkedOffset(Integer rowOffset) {
        Integer offsetValue;
        if (rowOffset == null) {
            offsetValue = 0;
        } else {
            offsetValue = rowOffset;
        }
        if (offsetValue > 2000) {
            throw new AuraHandledException('Scrolling supports an offset up to 2,000. Use Select All to select all pending records.');
        }
        return offsetValue;
    }

    @AuraEnabled
    public static List<Invoice__c> getEligibleInvoices(Integer rowOffset, Integer pageSize) {
        Integer offsetValue = checkedOffset(rowOffset);
        Integer limitValue = 50;
        return Database.query(
            'SELECT Id, Name, Document_Identifier__c, Operating_Unit_Name__c, Project_Name__c, ' +
            'Invoice_Category__c, Invoice_Due_Date__c, Due_Amount__c, VAT_Amount__c, ' +
            'Due_Amount_Inclusive_VAT__c, BalanceToPay__c, Invoice_Item_type__c, Invoice_Description__c ' +
            'FROM Invoice__c WHERE ' + pendingCriteria() +
            ' ORDER BY CreatedDate DESC, Id DESC LIMIT :limitValue OFFSET :offsetValue'
        );
    }

    @AuraEnabled
    public static List<Credit_Memo__c> getEligibleCreditMemos(Integer rowOffset, Integer pageSize) {
        Integer offsetValue = checkedOffset(rowOffset);
        Integer limitValue = 50;
        return Database.query(
            'SELECT Id, Name, Invoice__c, Invoice__r.Name, Document_Identifier__c, ' +
            'Operating_Unit_Name__c, Project_Name__c, Credit_Memo_Date__c, ' +
            'Credit_Memo_Amount_Project_Currency__c, Credit_Amount_Number__c, ' +
            'VAT_Amount__c, Credit_Amount_inclusive_vat__c, Status__c, Credit_Memo_Type__c ' +
            'FROM Credit_Memo__c WHERE ' + pendingCriteria() +
            ' ORDER BY CreatedDate DESC, Id DESC LIMIT :limitValue OFFSET :offsetValue'
        );
    }

    @AuraEnabled
    public static Integer getPendingCount(String documentType) {
        return Database.countQuery('SELECT COUNT() FROM ' + objectApiName(documentType) + ' WHERE ' + 
        ());
    }

    @AuraEnabled
    public static List<Id> getAllSelectableRecordIds(String documentType) {
        List<Id> ids = new List<Id>();
        for (SObject record : Database.query('SELECT Id FROM ' + objectApiName(documentType) +
            ' WHERE ' + pendingCriteria() + ' ORDER BY CreatedDate DESC, Id DESC LIMIT 50000')) {
            ids.add((Id) record.get('Id'));
        }
        return ids;
    }

    @AuraEnabled
    public static Id queueValidation(String documentType, List<Id> recordIds) {
        Set<Id> selectedIds = new Set<Id>();
        if (recordIds != null) {
            selectedIds.addAll(recordIds);
        }
        return Database.executeBatch(new EInvoiceValidationBatch(documentType, selectedIds), 200);
    }
}
