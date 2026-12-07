@isTest
public class CreatePaymentPlanFromCaseControllerTest {
   @TestSetup
    static void setupTestData() {
        // Create test Booking
        Sales_Booking__c booking = new Sales_Booking__c(
        );
        insert booking;
        
        // Create test Customer Units
        Customer_Unit__c existingUnit = new Customer_Unit__c(
            Sales_Booking__c = booking.Id,
            Selling_Price_Number__c = 1000000
        );
        insert existingUnit;
        
        Customer_Unit__c newUnit = new Customer_Unit__c(
            Sales_Booking__c = booking.Id,
            Selling_Price_Number__c = 1000000
        );
        insert newUnit;
        
        // Create test Case
        Case testCase = new Case(
            Existing_Customer_Unit__c = existingUnit.Id,
            New_Customer_Unit__c = newUnit.Id
        );
        insert testCase;
        
        // Create Payment Plan
        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Name = 'Test Payment Plan',
            Monthly_Installments_Plan__c = true
        );
        insert paymentPlan;
        
        // Create Selected Payment Plan
        Selected_Payment_Plan__c selectedPP = new Selected_Payment_Plan__c(
            Sales_Booking__c = booking.Id,
            Customer_Unit__c = existingUnit.Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c = true,
            Version__c = 1
        );
        insert selectedPP;
        
        // Create Payment Milestone
        Payment_Milestones__c milestone = new Payment_Milestones__c(
            Days__c = 30
        );
        insert milestone;
        
        // Create Payment Line Items
        Payment_Line_Item__c pli1 = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPP.Id,
            Installment__c = 'I0002',
            Percent__c = 20,
            Due_Type__c = 'Date Based',
            Payment_Date__c = System.today(),
            Milestone__c = milestone.Id
        );
        
        Payment_Line_Item__c pli2 = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPP.Id,
            Installment__c = 'I0001',
            Percent__c = 80,
           Due_Type__c = 'Date Based',
            Payment_Date__c = System.today().addMonths(1),
            Milestone__c = milestone.Id
        );
        
        insert new List<Payment_Line_Item__c>{pli1, pli2};
    }
    
    @isTest
    static void testGetInitValues() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        CreatePaymentPlanFromCaseController.InitValues result = CreatePaymentPlanFromCaseController.getInitValues(testCase.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'InitValues should not be null');
        System.assertNotEquals(null, result.bookingId, 'Booking Id should not be null');
        System.assertNotEquals(null, result.selectedPaymentPlanAndItsOriginalInstallments, 'Original installments should not be null');
        System.assertNotEquals(null, result.selectedPaymentPlanAndItsRevisedInstallments, 'Revised installments should not be null');
    }
    
    @isTest
    static void testGetPaymentLineItemsForSelectedPaymentPlan() {
        Selected_Payment_Plan__c selectedPP = [SELECT Id FROM Selected_Payment_Plan__c LIMIT 1];
        
        Test.startTest();
        List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> result = 
            CreatePaymentPlanFromCaseController.getPaymentLineItemsForSelectedPaymentPlan(selectedPP.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Payment line items should not be null');
        //System.assertEquals(1, result.size(), 'Should return 1 payment line items');
    }
    
    @isTest
    static void testSubmitHandler() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        Selected_Payment_Plan__c selectedPP = [SELECT Id FROM Selected_Payment_Plan__c LIMIT 1];
        List<Payment_Line_Item__c> plis = [SELECT Id, Payment_Date__c, Installment__c, Percent__c, 
                                         Milestone__c, Due_Type__c, Invoice_Generated__c 
                                         FROM Payment_Line_Item__c 
                                         WHERE Selected_Payment_Plan__c = :selectedPP.Id];
        
        List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper> revisedPPs = 
            new List<PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper>();
        
        // Create wrapper for existing PLIs
        for(Payment_Line_Item__c pli : plis) {
            PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper wrapper = 
                new PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper();
            wrapper.paymentPlanLineItemId = pli.Id;
            wrapper.SPDate = pli.Payment_Date__c;
            wrapper.SPName = pli.Installment__c;
            wrapper.SPPercent = pli.Percent__c;
            wrapper.SPPayment_Milestone = pli.Milestone__c;
            wrapper.DueType = pli.Due_Type__c;
            wrapper.isInvoiceGenerated = pli.Invoice_Generated__c;
            revisedPPs.add(wrapper);
        }
        
        // Add a new payment line item
        PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper newWrapper = 
            new PaymentPlanModificationsController.scheduledPPForSelectedPaymentPlanWrapper();
        newWrapper.SPDate = System.today().addMonths(2);
        newWrapper.SPName = 'I0001';
        newWrapper.SPPercent = 10;
        newWrapper.DueType = 'Date Based';
        revisedPPs.add(newWrapper);
        
        Test.startTest();
        String result = CreatePaymentPlanFromCaseController.submitHandler(revisedPPs, testCase.Id);
        Test.stopTest();
        
        System.assertEquals('success', result, 'Submit handler should return success');
        
        Case updatedCase = [SELECT Payment_Plan_Created__c FROM Case WHERE Id = :testCase.Id];
        System.assertEquals(true, updatedCase.Payment_Plan_Created__c, 'Case should be marked as payment plan created');
    }
    
    @isTest
    static void testSubmitHandlerError() {
        Test.startTest();
        String result = CreatePaymentPlanFromCaseController.submitHandler(null, null);
        Test.stopTest();
        
        System.assertNotEquals('success', result, 'Submit handler should return error message for invalid input');
    }
}