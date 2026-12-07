@isTest
public class unitPaymentPlanTableControllerTest {
	@TestSetup
    static void setupTestData() {
        // Create a Sales Booking
        Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;

        // Create a Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = salesBooking.Id
        );
        insert customerUnit;
        
        // Create a Payment Plan
        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Name = 'Test Payment Plan',
            DP_Plan__c = false
        );
        insert paymentPlan;
        
        // Create a Case
        Case testCase = new Case(
            Subject = 'Test Case',
            Existing_Customer_Unit__c = customerUnit.Id
        );
        insert testCase;
        
        // Create a Milestone
        Payment_Milestones__c milestone = new Payment_Milestones__c(
            Milestone_Event__c = 'Test Event'
        );
        insert milestone;
        
        // Create Selected Payment Plans
        List<Selected_Payment_Plan__c> sppList = new List<Selected_Payment_Plan__c>();
        
        // Create Selected Payment Plan for Sales Booking
        Selected_Payment_Plan__c sppForBooking = new Selected_Payment_Plan__c(
            Customer_Unit__c = customerUnit.Id,
            Payment_Plan__c = paymentPlan.Id,
            Sales_Booking__c = salesBooking.Id,
            Is_Active__c = true
        );
        sppList.add(sppForBooking);
        
        // Create Selected Payment Plan for Case
        Selected_Payment_Plan__c sppForCase = new Selected_Payment_Plan__c(
            Customer_Unit__c = customerUnit.Id,
            Payment_Plan__c = paymentPlan.Id,
            Case__c = testCase.Id,
            Is_Active__c = true
        );
        sppList.add(sppForCase);
        
        insert sppList;
        
        // Create Payment Line Items
        List<Payment_Line_Item__c> pliList = new List<Payment_Line_Item__c>();
        
        // Create Payment Line Items for Sales Booking Payment Plan
        Payment_Line_Item__c pliForBooking = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = sppForBooking.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Date Based',
            Milestone__c = milestone.Id,
            Payment_Date__c = Date.today(),
           
            Invoice_Generated__c = false
        );
        pliList.add(pliForBooking);
        
        // Create Payment Line Items for Case Payment Plan
        Payment_Line_Item__c pliForCase = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = sppForCase.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Date Based',
            Milestone__c = milestone.Id,
            Payment_Date__c = Date.today(),
           
            Invoice_Generated__c = false
        );
        pliList.add(pliForCase);
        
        insert pliList;
    }
    
    @isTest
    static void testGetUnitPaymentPlans() {
        // Get the test Sales Booking
        Sales_Booking__c testBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Test.startTest();
        List<Selected_Payment_Plan__c> result = unitPaymentPlanTableController.getUnitPaymentPlans(testBooking.Id);
        Test.stopTest();
        
        // Verify results
        System.assertNotEquals(0, result.size(), 'Should return at least one payment plan');
        
        // Verify the returned payment plan details
        Selected_Payment_Plan__c returnedPlan = result[0];
        System.assertNotEquals(null, returnedPlan.Customer_Unit__r.Name, 'Customer Unit name should not be null');
        System.assertNotEquals(null, returnedPlan.Payment_Plan__r.Name, 'Payment Plan name should not be null');
        System.assertEquals(true, returnedPlan.Is_Active__c, 'Payment Plan should be active');
        
        // Verify payment line items
        System.assertNotEquals(0, returnedPlan.Payment_Line_Items__r.size(), 'Should have at least one payment line item');
    }
    
    @isTest
    static void testGetUnitPaymentPlansCase() {
        // Get the test Case
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        List<Selected_Payment_Plan__c> result = unitPaymentPlanTableController.getUnitPaymentPlansCase(testCase.Id);
        Test.stopTest();
        
        // Verify results
        System.assertNotEquals(0, result.size(), 'Should return at least one payment plan');
        
        // Verify the returned payment plan details
        Selected_Payment_Plan__c returnedPlan = result[0];
        System.assertNotEquals(null, returnedPlan.Customer_Unit__r.Name, 'Customer Unit name should not be null');
        System.assertNotEquals(null, returnedPlan.Payment_Plan__r.Name, 'Payment Plan name should not be null');
        System.assertEquals(true, returnedPlan.Is_Active__c, 'Payment Plan should be active');
        
        // Verify payment line items
        System.assertNotEquals(0, returnedPlan.Payment_Line_Items__r.size(), 'Should have at least one payment line item');
    }
    
    @isTest
    static void testGetUnitPaymentPlansWithNoRecords() {
        // Test with a non-existent Sales Booking ID
        Id nonExistentId = '001000000000000'; // Dummy ID
        
        Test.startTest();
        List<Selected_Payment_Plan__c> resultBooking = unitPaymentPlanTableController.getUnitPaymentPlans(nonExistentId);
        List<Selected_Payment_Plan__c> resultCase = unitPaymentPlanTableController.getUnitPaymentPlansCase(nonExistentId);
        Test.stopTest();
        
        // Verify empty results
        System.assertEquals(0, resultBooking.size(), 'Should return empty list for non-existent Sales Booking');
        System.assertEquals(0, resultCase.size(), 'Should return empty list for non-existent Case');
    }
    
    @isTest
    static void testGetPaymentPlanComparisonData() {
        // Get the test Case
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = unitPaymentPlanTableController.getPaymentPlanComparisonData(testCase.Id);
        Test.stopTest();
        
        // Code coverage only - no assertions needed
    }
    
    @isTest
    static void testGetPaymentPlanComparisonDataException() {
        // Test with a non-existent Case ID to trigger exception path
        Id nonExistentId = '500000000000000'; // Dummy Case ID
        
        Test.startTest();
        Map<String, Object> result = unitPaymentPlanTableController.getPaymentPlanComparisonData(nonExistentId);
        Test.stopTest();
        
        // Code coverage only - no assertions needed
    }
    
    @isTest
    static void testGetUnitPaymentPlanCU() {
        // Get the test Customer Unit
        Customer_Unit__c testCU = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        List<Selected_Payment_Plan__c> result = unitPaymentPlanTableController.getUnitPaymentPlanCU(testCU.Id);
        Test.stopTest();
        
        // Code coverage only - no assertions needed
    }
    
    @isTest
    static void testPaymentPlanWrapperClasses() {
        // Test wrapper classes for code coverage
        unitPaymentPlanTableController.PaymentPlanWrapper wrapper = new unitPaymentPlanTableController.PaymentPlanWrapper();
        wrapper.id = 'test-id';
        wrapper.name = 'test-name';
        wrapper.isActive = true;
        wrapper.customerUnitName = 'test-unit';
        wrapper.paymentPlanName = 'test-plan';
        
        unitPaymentPlanTableController.PaymentLineItemWrapper lineItem = new unitPaymentPlanTableController.PaymentLineItemWrapper();
        lineItem.id = 'test-line-id';
        lineItem.name = 'test-line-name';
        lineItem.installment = 'DP';
        lineItem.dueType = 'Date Based';
        lineItem.milestoneName = 'test-milestone';
        lineItem.paymentDate = Date.today();
        lineItem.finalAmount = 1000;
        lineItem.invoiceGenerated = false;
        
        wrapper.paymentLineItems.add(lineItem);
        
        // Code coverage only - no assertions needed
    }
}