/**
 * Class: CustomerUnitOtherChargesHandler
 * Description: Handler class for CustomerUnitOtherChargesTrigger
 */
public class CustomerUnitOtherChargesHandler {

    /**
     * Updates the Customer Unit fields based on the provided other charges.
     */
    public static void updateCustomerUnitFields(List<Customer_Unit_Other_Charges__c> newCharges) {

        // Collect Customer Unit Ids from the incoming charges
        Set<Id> customerUnitIds = new Set<Id>();
        for (Customer_Unit_Other_Charges__c c : newCharges) {
            if (c.Customer_Unit__c != null) {
                customerUnitIds.add(c.Customer_Unit__c);
            }
        }

        if (customerUnitIds.isEmpty()) return;

        // Query related units and their charges
        List<Customer_Unit__c> customerUnits = [
            SELECT Id, DLD_Fee_Number__c, Admin_Fee__c,Other_Charges__c,Other_Charges_Number__c, Net_Amount_Number__c,Selling_Price_Inclusive_VAT__c, (SELECT Id, Charges_Name__c, Amount_IncVAT__c  FROM Customer_Unit_Other_Charges__r)
            FROM Customer_Unit__c
            WHERE Id IN :customerUnitIds
        ];

        List<Customer_Unit__c> unitsToUpdate = new List<Customer_Unit__c>();

        for (Customer_Unit__c unit : customerUnits) {
            Decimal regFee = 0, adminFee = 0,  otherfee = 0, netTotal = 0;

            for (Customer_Unit_Other_Charges__c charge : unit.Customer_Unit_Other_Charges__r) {
                Decimal amt = charge.Amount_IncVAT__c == null ? 0 : charge.Amount_IncVAT__c;

                netTotal += amt;

                if (charge.Charges_Name__c == 'Registration Fees') {
                    regFee += amt;
                } else if (charge.Charges_Name__c == 'Administration Fees') {
                    adminFee += amt;
                }else{
                    otherfee += amt;
                }
            }

            Boolean needsUpdate = false;

            if (unit.DLD_Fee_Number__c != regFee) {
                unit.DLD_Fee_Number__c = regFee;
                needsUpdate = true;
            }
            if (unit.Admin_Fee__c != adminFee) {
                unit.Admin_Fee__c = adminFee;
                needsUpdate = true;
            }

            if (unit.Other_Charges_Number__c != otherfee) {
                unit.Other_Charges_Number__c = otherfee;
                 needsUpdate = true;
            }

            netTotal += unit.Selling_Price_Inclusive_VAT__c;

            if (unit.Net_Amount_Number__c != netTotal) {
                unit.Net_Amount_Number__c = netTotal;
                needsUpdate = true;
            }

            if (needsUpdate) {
                unitsToUpdate.add(unit);
            }
        }

        if (!unitsToUpdate.isEmpty()) {
            update unitsToUpdate;
        }
    }


}