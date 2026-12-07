@isTest
public class SalesOfferWrapperTest {
	@testSetup
    static void setupTestData() {
        // Create a sample Payment Plan
        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Name = 'Test Payment Plan',
            Start_Date__c = Date.today(),
            End_Date__c = Date.today().addMonths(12),
            Active__c = true
        );
        insert paymentPlan;
        
        Project__c p = new Project__c();
        insert p;
        // Create a sample Inventory
        Inventory__c inventoryItem = new Inventory__c(
            Area_Sqft__c = 1000,
            Token_Amount__c = 5000,
            Unit_Type__c = 'Apartment',
            Project__c = p.Id
        );
        insert inventoryItem;
        
        // Create a sample SalesOffer
        Sales_Offer__c salesOffer = new Sales_Offer__c(
            Customer_Name__c = 'John Doe',
            Customer_Email__c = 'john.doe@test.com'
        );
        insert salesOffer;
        
        // Create Payment Schedule Items
        List<Payment_Schedule__c> paymentSchedules = new List<Payment_Schedule__c>();
        for(Integer i = 1; i <= 3; i++) {
            paymentSchedules.add(new Payment_Schedule__c(Payment_Plan__c =paymentPlan.Id ));
        }
        insert paymentSchedules;
    }
    
    @isTest
    static void testSalesOfferWrapper() {
        // Fetch the test data
        Sales_Offer__c salesOffer = [SELECT Id, Name FROM Sales_Offer__c LIMIT 1];
        Payment_Plan__c paymentPlan = [SELECT Id, Name FROM Payment_Plan__c LIMIT 1];
        Inventory__c inventoryItem = [SELECT Id, Name FROM Inventory__c LIMIT 1];
        
        // Create the wrapper object
        SalesOfferWrapper wrapper = new SalesOfferWrapper();
        wrapper.customerName = 'John Doe';
        wrapper.firstName = 'John';
        wrapper.lastName = 'Doe';
        wrapper.mobileCountryCode = '+1';
        wrapper.mobile = '5555555555';
        wrapper.customerEmail = 'john.doe@test.com';
        wrapper.customerMobile = '5555555555';
        wrapper.countryCode = 'US';
        wrapper.address = '123 Main Street';
        wrapper.city = 'Test City';
        wrapper.country = 'USA';
        
        // Create inventory list for the wrapper
        SalesOfferWrapper.Inventory inventory = new SalesOfferWrapper.Inventory();
        inventory.itemCode = 'INV123';
        inventory.itemId = inventoryItem.Id;
        inventory.noOfBedroom = '2';
        inventory.areaSqft = '1000';
        inventory.price = 500000;
        inventory.discount = 0.05;
        inventory.tokenAmount = 5000;
        inventory.unitType = 'Condo';
        inventory.projectName = 'Test Project';
        inventory.projectId = 'TestProject001';
        inventory.selectedPaymentPlanId = paymentPlan.Id;
        
        // Add payment schedule items to the inventory
        List<SalesOfferWrapper.PaymentScheduleItem> paymentLines = new List<SalesOfferWrapper.PaymentScheduleItem>();
        for(Integer i = 1; i <= 3; i++) {
            SalesOfferWrapper.PaymentScheduleItem scheduleItem = new SalesOfferWrapper.PaymentScheduleItem();
            scheduleItem.installmentName = 'Installment ' + i;
            scheduleItem.dueDate = Date.today().addMonths(i);
            scheduleItem.milestoneName = 'Milestone ' + i;
            scheduleItem.percent = '33.33';
            scheduleItem.amount = String.valueOf((500000 / 3)); // Installment amount
            paymentLines.add(scheduleItem);
        }
        inventory.paymentLines = paymentLines;
        
        // Add the inventory to the wrapper
        wrapper.inventory = new List<SalesOfferWrapper.Inventory>{inventory};
        
        // Assert that the wrapper is populated as expected
        System.assertNotEquals(null, wrapper.customerName, 'Customer name should be populated');
        System.assertNotEquals(0, wrapper.inventory.size(), 'Inventory list should contain inventory items');
        
        // Check the payment lines for the inventory
        System.assertNotEquals(0, wrapper.inventory[0].paymentLines.size(), 'Payment lines should be populated');
    }
}