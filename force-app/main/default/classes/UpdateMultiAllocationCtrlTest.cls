@isTest
public class UpdateMultiAllocationCtrlTest {

    @isTest
    static void testUpdateMultiAllocation() {
        Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;

        Customer_Unit__c unit1 = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        Customer_Unit__c unit2 = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert new List<Customer_Unit__c>{unit1, unit2};

        Receipt__c rec = new Receipt__c();
        rec.Mode_of_Payment__c = 'Credit Card';
        insert rec;

        String jsonData = '[{"Customer_Unit__c":"' + unit1.Id + '", "amountToTransfer": 200}]';
        Case c = new Case(
            Sales_Booking__c = sb.Id,
            Existing_Customer_Unit__c = unit2.Id,
            Amount__c = 1000,
            Receipt__c = rec.Id,
            JSON_Data__c = jsonData
        );
        insert c;

        Test.startTest();

        /*UpdateMultiAllocationCtrl.ResponseWrapper wrappers = UpdateMultiAllocationCtrl.fetchSalesBookingDetails(c.Id);
        System.assertNotEquals(0, wrappers.size(), 'Wrappers should be returned');*/

        c.JSON_Finance__c = jsonData;
        update c;
        UpdateMultiAllocationCtrl.fetchSalesBookingDetails(c.Id);

        //UpdateMultiAllocationCtrl.updateCase(c.Id, jsonData, 0,0);

        try {
            UpdateMultiAllocationCtrl.updateCase(c.Id, jsonData, 5000,0);
        } catch (AuraHandledException e) {
        }

        Test.stopTest();
    }
}