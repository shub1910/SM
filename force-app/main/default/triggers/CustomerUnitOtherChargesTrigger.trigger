/**
 * Trigger: CustomerUnitOtherChargesTrigger
 * Description: Updates Customer Unit fields based on the Customer Unit Other Charges
 *              - DLD_Fee_Number__c for Registration Fees
 *              - Admin_Fee__c for Administration Fees
 */
trigger CustomerUnitOtherChargesTrigger on Customer_Unit_Other_Charges__c (after insert, after update) {
    // Only process if trigger is running after insert or update
    if (Trigger.isAfter && (Trigger.isInsert || Trigger.isUpdate)) {
        // Call handler method
        CustomerUnitOtherChargesHandler.updateCustomerUnitFields(Trigger.new);
    }
}