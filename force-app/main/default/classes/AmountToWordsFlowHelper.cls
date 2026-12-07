public without sharing class AmountToWordsFlowHelper {
    @InvocableMethod(label='Convert Amount to Words' description='Convert Amount to Words and Update Customer_Unit__c Field')
    public static void convertAmountToWordsFlow(List<Id> recordIds) {
        try {
            List<Customer_Unit__c> unitRecords = [SELECT Id, Selling_Price_Number__c, Selling_price_in_words__c, Selling_Price_Inclusive_VAT__c FROM Customer_Unit__c WHERE Id IN :recordIds];

            List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();
            for (Customer_Unit__c unit : unitRecords) {
                if (unit.Selling_Price_Number__c != null) {
                    unit.Selling_price_in_words__c = AmountToWordsConverter.convertAmountToWords(unit.Selling_Price_Inclusive_VAT__c);
                    unitsToUpdate.add(unit);
                }
            }

            if (!unitsToUpdate.isEmpty()) {
                update unitsToUpdate;
            }
        } catch (Exception e) {
            System.debug('Error in Flow Apex: ' + e.getMessage());
            throw new FlowException('Error updating Amount in Words: ' + e.getMessage());
        }
    }
}