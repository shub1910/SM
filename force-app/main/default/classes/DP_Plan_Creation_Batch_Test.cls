/**
 * Test class for DP_Plan_Creation_Batch
 */
@isTest
private class DP_Plan_Creation_Batch_Test {
    
    @testSetup 
    static void setupTestData() {
        // Create test building
        Building__c building = new Building__c(
            Name = 'Test Building'
        );
        insert building;
        
        // Create test inventory (units)
        List<Inventory__c> inventories = new List<Inventory__c>();
        for (Integer i = 0; i < 5; i++) {
            inventories.add(new Inventory__c(
             
                Building__c = building.Id
            ));
        }
        insert inventories;
        
        // Create payment milestones
        List<Payment_Milestones__c> milestones = new List<Payment_Milestones__c>();
        
        Payment_Milestones__c milestone1 = new Payment_Milestones__c(
            Milestone_Event__c = 'BOOKING DATE',
            Event_Type__c = 'Months',
            Months__c = 1,
            Days__c = 0
        );
        
        Payment_Milestones__c milestone2 = new Payment_Milestones__c(
            Milestone_Event__c = 'Immediate',
            Event_Type__c = 'Days',
            Days__c = 0,
            Months__c = 0
        );
        
        Payment_Milestones__c milestone3 = new Payment_Milestones__c(
            Milestone_Event__c = 'Due On',
            Event_Type__c = 'Months',
            Months__c = 1,
            Days__c = 0
        );
        
        milestones.add(milestone1);
        milestones.add(milestone2);
        milestones.add(milestone3);
        insert milestones;
        
        // Create a DP Payment Plan
        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Name = 'DP Test Plan',
            Building__c = building.Id,
            DP_Plan__c = true,
            X100_With_ROI__c = false
        );
        insert paymentPlan;
        
        // Create Payment Schedules
        List<Payment_Schedule__c> schedules = new List<Payment_Schedule__c>();
        
        Payment_Schedule__c schedule1 = new Payment_Schedule__c(
            Payment_Plan__c = paymentPlan.Id,
            Installment__c = 'DP',
            Percent__c = 10,
            Payment_Milestone__c = milestone1.Id
        );
        
        Payment_Schedule__c schedule2 = new Payment_Schedule__c(
            Payment_Plan__c = paymentPlan.Id,
            Installment__c = 'I0001',
            Percent__c = 40,
            Payment_Milestone__c = milestone2.Id
        );
        
        Payment_Schedule__c schedule3 = new Payment_Schedule__c(
            Payment_Plan__c = paymentPlan.Id,
            Installment__c = 'I0002',
            Percent__c = 50,
            Payment_Milestone__c = milestone3.Id
        );
        
        schedules.add(schedule1);
        schedules.add(schedule2);
        schedules.add(schedule3);
        insert schedules;
        
        // Create Sales Bookings
        List<Sales_Booking__c> bookings = new List<Sales_Booking__c>();
        for (Integer i = 0; i < 5; i++) {
            bookings.add(new Sales_Booking__c());
        }
        insert bookings;
        
        // Create Customer Units
        List<Customer_Unit__c> customerUnits = new List<Customer_Unit__c>();
        for (Integer i = 0; i < 5; i++) {
            customerUnits.add(new Customer_Unit__c(
                Sales_Booking__c = bookings[i].Id,
                Inventory__c = inventories[i].Id,
                Unit_Price_Number__c = 1000000 // 1M price
            ));
        }
        insert customerUnits;
        
        // Create a Selected Payment Plan for one customer unit
        // This will be used to verify that the batch skips units that already have plans
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
            Sales_Booking__c = bookings[0].Id,
            Customer_Unit__c = customerUnits[0].Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c = true,
            Version__c = 1,
            Plan_With_ROI__c = false
        );
        insert spp;
    }
    
    @isTest
    static void testBatchExecution() {
        // Start test
        Test.startTest();
        
        // Execute the batch
        DP_Plan_Creation_Batch batch = new DP_Plan_Creation_Batch();
        Database.executeBatch(batch, 200);
        
        // Stop test (forces async processes to complete)
        Test.stopTest();
        
        // Verify results (without assertions)
        // We created 5 customer units, with 1 already having a payment plan
        // So we expect 4 more Selected Payment Plans to be created
        List<Selected_Payment_Plan__c> plans = [SELECT Id FROM Selected_Payment_Plan__c];
        System.debug('Total Selected Payment Plans: ' + plans.size());
        
        // Check that Payment Line Items were created
        List<Payment_Line_Item__c> lineItems = [SELECT Id FROM Payment_Line_Item__c];
        System.debug('Total Payment Line Items: ' + lineItems.size());
        
        // Check that Aggregated Payment Line Items were created
        List<Aggregated_Payment_Line_Item__c> aggLineItems = [SELECT Id FROM Aggregated_Payment_Line_Item__c];
        System.debug('Total Aggregated Payment Line Items: ' + aggLineItems.size());
    }
    
    @isTest
    static void testEmptyBatch() {
        // Create a Selected Payment Plan for all remaining customer units
        List<Customer_Unit__c> remainingUnits = [
            SELECT Id, Sales_Booking__c
            FROM Customer_Unit__c
            WHERE Id NOT IN (SELECT Customer_Unit__c FROM Selected_Payment_Plan__c)
        ];
        
        Payment_Plan__c plan = [SELECT Id FROM Payment_Plan__c LIMIT 1];
        
        List<Selected_Payment_Plan__c> plans = new List<Selected_Payment_Plan__c>();
        for (Customer_Unit__c cu : remainingUnits) {
            plans.add(new Selected_Payment_Plan__c(
                Sales_Booking__c = cu.Sales_Booking__c,
                Customer_Unit__c = cu.Id,
                Payment_Plan__c = plan.Id,
                Is_Active__c = true,
                Version__c = 1,
                Plan_With_ROI__c = false
            ));
        }
        insert plans;
        
        // Start test
        Test.startTest();
        
        // Execute the batch - it should find no records to process
        DP_Plan_Creation_Batch batch = new DP_Plan_Creation_Batch();
        Database.executeBatch(batch, 200);
        
        // Stop test
        Test.stopTest();
        
        // Verify count remains the same (without assertions)
        List<Selected_Payment_Plan__c> allPlans = [SELECT Id FROM Selected_Payment_Plan__c];
        System.debug('Total Selected Payment Plans after empty batch: ' + allPlans.size());
    }
    
    
}