@isTest
private class DP_Plan_Creator_Test {
    
    @testSetup
    static void setupTestData() {
        // Create test building
        Building__c building = new Building__c(
            Name = 'Test Building'
        );
        insert building;
        
        // Create test inventory (units)
        Inventory__c inventory = new Inventory__c(
          
            Building__c = building.Id
        );
        insert inventory;
        
        // Create sales booking
        Sales_Booking__c salesBooking = new Sales_Booking__c(
        
        );
        insert salesBooking;
        
        // Create customer unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Inventory__c = inventory.Id,
            Unit_Price_Number__c = 1000000,
            Selling_Price_Number__c = 1000000
        );
        insert customerUnit;
        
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
        
        // Create payment plan
        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Name = 'Test DP Plan',
            Building__c = building.Id,
            DP_Plan__c = true,
            Status__c = 'Active',
            Default_Plan__c = true,
            Active__c = true,
            End_Date__c = Date.today().addDays(30),
            Start_Date__c = Date.today().addDays(-30),
            X100_With_ROI__c = false,
            Approval_Step_Status__c = 'Approved by Audit CAO'
        );
        insert paymentPlan;
        
        // Create payment schedules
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
    }
    
    @isTest
    static void testCreateDPPlan() {
        // Get the customer unit ID
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c  LIMIT 1];
        
        // Create a set with customer unit ID
        Set<Id> customerUnitIds = new Set<Id>{customerUnit.Id};
        
        Test.startTest();
        // Call the method being tested
        DP_Plan_Creator.createDPPlan(customerUnitIds);
        Test.stopTest();
        
        // Verify records were created (without assertions)
        List<Selected_Payment_Plan__c> selectedPlans = [SELECT Id FROM Selected_Payment_Plan__c];
        List<Payment_Line_Item__c> lineItems = [SELECT Id FROM Payment_Line_Item__c];
        List<Aggregated_Payment_Line_Item__c> aggregatedItems = [SELECT Id FROM Aggregated_Payment_Line_Item__c];
        
        // You can add System.debug statements to see results
        System.debug('Selected Plans created: ' + selectedPlans.size());
        System.debug('Payment Line Items created: ' + lineItems.size());
        System.debug('Aggregated Line Items created: ' + aggregatedItems.size());
    }
    
    @isTest
    static void testCreateDPPlanAsync() {
        // Get the customer unit ID
        Customer_Unit__c customerUnit = [SELECT Id FROM Customer_Unit__c   LIMIT 1];
        
        // Create a set with customer unit ID
        Set<Id> customerUnitIds = new Set<Id>{customerUnit.Id};
        
        Test.startTest();
        // Call the async method
        DP_Plan_Creator.createDPPlanAsync(customerUnitIds);
        Test.stopTest();
        
        // Future methods complete after Test.stopTest()
        // Verify records were created (without assertions)
        List<Selected_Payment_Plan__c> selectedPlans = [SELECT Id FROM Selected_Payment_Plan__c];
        List<Payment_Line_Item__c> lineItems = [SELECT Id FROM Payment_Line_Item__c];
        List<Aggregated_Payment_Line_Item__c> aggregatedItems = [SELECT Id FROM Aggregated_Payment_Line_Item__c];
        
        System.debug('Selected Plans created: ' + selectedPlans.size());
        System.debug('Payment Line Items created: ' + lineItems.size());
        System.debug('Aggregated Line Items created: ' + aggregatedItems.size());
    }
    
    @isTest
    static void testCreateDPPlanWithNoMatchingPaymentPlan() {
        // Create a new building without a payment plan
        Building__c newBuilding = new Building__c(
            Name = 'Building Without Plan'
        );
        insert newBuilding;
        
        // Create inventory for the new building
        Inventory__c newInventory = new Inventory__c(
           
            Building__c = newBuilding.Id
        );
        insert newInventory;
        
        // Create a sales booking
        Sales_Booking__c newBooking = new Sales_Booking__c(
           
        );
        insert newBooking;
        
        // Create customer unit for the new building
        Customer_Unit__c newCustomerUnit = new Customer_Unit__c(
            Sales_Booking__c = newBooking.Id,
            Inventory__c = newInventory.Id,
            Unit_Price_Number__c = 1000000,
            Selling_Price_Number__c = 1000000

        );
        insert newCustomerUnit;
        
        // Create a set with the customer unit ID
        Set<Id> customerUnitIds = new Set<Id>{newCustomerUnit.Id};
        
        Test.startTest();
        // Call the method being tested
        DP_Plan_Creator.createDPPlan(customerUnitIds);
        Test.stopTest();
        
        // Verify no records were created (without assertions)
        List<Selected_Payment_Plan__c> selectedPlans = [
            SELECT Id FROM Selected_Payment_Plan__c 
            WHERE Customer_Unit__c = :newCustomerUnit.Id
        ];
        
        System.debug('Selected Plans created: ' + selectedPlans.size());
    }
    
    @isTest
    static void testCreateDPPlanWithEmptySet() {
        // Create an empty set
        Set<Id> emptySet = new Set<Id>();
        
        Test.startTest();
        // Call the method with an empty set
        DP_Plan_Creator.createDPPlan(emptySet);
        Test.stopTest();
        
        // No assertions needed as we're just verifying the code executes without errors
    }
}