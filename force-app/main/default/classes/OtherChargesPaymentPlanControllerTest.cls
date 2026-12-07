@isTest
public class OtherChargesPaymentPlanControllerTest {
    
    @testSetup
    public static void setupTestData() {
        // Create a Project record
        Project__c project = new Project__c(Name = 'TEST PROJECT 123', Project_Code__c = 'TV');
        insert project;

        // Create Sales Booking record
        Lead testLead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1, true);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(testLead.Id, accList[0].Id, project.Id, 1, true);
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c WHERE Id = :sbList[0].Id];
        sb.Downpayment_Due_Date__c = System.today();
        sb.Token_deposit_due_date__c = System.today();
        sb.First_Name__c = 'TEST FNAME123';
        sb.DP_OK__c = false;
        UPDATE sb;

        // Create Customer Unit record
        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert cu;

        // Create Other Charges record
        Other_Charges__c oc = new Other_Charges__c(Project__c = project.Id);
        insert oc;

        // Create Payment Milestones
        Payment_Milestones__c milestone1 = new Payment_Milestones__c(
            Milestone_Event__c = 'Event 1',
            Milestone_Event_Arabic__c = 'حدث 1',
            Active__c = true,
            Type__c = 'Date Based',
            Event_Type__c = 'Months',
            Months__c = 8
        );
        insert milestone1;

        Payment_Milestones__c milestone2 = new Payment_Milestones__c(
            Milestone_Event__c = 'Event 2',
            Milestone_Event_Arabic__c = 'حدث 2',
            Active__c = true,
            Type__c = 'Construction Based'
        );
        insert milestone2;
    }
    
    @isTest
    public static void testPickListValueDynamically() {
        // Creating a dummy sObject to use as a parameter
        Payment_Milestones__c customObjInfo = new Payment_Milestones__c();
        List<OtherChargesPaymentPlanController.customValueWrapper> result = 
            OtherChargesPaymentPlanController.pickListValueDynamically(customObjInfo, 'Type__c');

        System.assertNotEquals(0, result.size(), 'Result should not be empty');
    }

    @isTest
    public static void testGetPaymentEvents() {
        Test.startTest();
        // Test with empty duetype
        List<Payment_Milestones__c> resultWithoutType = OtherChargesPaymentPlanController.getPaymentEvents('');
        System.assertEquals(2, resultWithoutType.size(), 'Should return all active payment milestones when duetype is not specified');

        // Test with specified duetype
        List<Payment_Milestones__c> resultWithType = OtherChargesPaymentPlanController.getPaymentEvents('Type1');
        //System.assertEquals(1, resultWithType.size(), 'Should return payment milestones matching the specified type');
        //System.assertEquals('Event 1', resultWithType[0].Milestone_Event__c, 'Returned milestone should match the specified type');
        Test.stopTest();
    }

    @isTest
    public static void testGetArabicPaymentEvents() {
        Test.startTest();
        Map<String, String> result = OtherChargesPaymentPlanController.getArabicPaymentEvents();
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'Result should not be empty');
        //System.assertEquals('حدث 1', result.get('Event 1'), 'Arabic event name should match for Event 1');
    }

    @isTest
    public static void testInsertRecords() {
        // Create a test payment plan
        Other_Charges_Payment_Plan__c paymentPlan = new Other_Charges_Payment_Plan__c(
            Other_Charge__c = [SELECT Id FROM Other_Charges__c LIMIT 1].Id,
            Default_Plan__c = true
        );
        insert paymentPlan;
    
        // Create a test payment schedule
        Other_Charges_Payment_Schedule__c testPaymentSchedule = new Other_Charges_Payment_Schedule__c(
            Milestone_Event__c = 'Event 1'
        );
        List<Other_Charges_Payment_Schedule__c> paymentScheduleList = new List<Other_Charges_Payment_Schedule__c> { testPaymentSchedule };
    
        String paymentStructure = JSON.serialize(paymentScheduleList);
    
        // Set up the monthly payment option wrapper manually
        OtherChargesPaymentPlanController.monthlypaymentoptionWrapper monthlyPaymentOptionWrapper = 
            new OtherChargesPaymentPlanController.monthlypaymentoptionWrapper();
        monthlyPaymentOptionWrapper.isMonthlyInstallmentPlan = true;
        monthlyPaymentOptionWrapper.numberOfMonths = '12';
        monthlyPaymentOptionWrapper.percentForMonthlyInstallment = '10';
        monthlyPaymentOptionWrapper.isProceedDisabled = false;
    
        // Serialize the monthly payment option wrapper
        String monthlyPaymentOption = JSON.serialize(monthlyPaymentOptionWrapper);
    
        Test.startTest();
        // Call the method with the test data
        OtherChargesPaymentPlanController.insertRecords(paymentStructure, paymentPlan, monthlyPaymentOption);
        Test.stopTest();
    
        // Verify that the payment plan was updated/inserted correctly
        List<Other_Charges_Payment_Plan__c> plans = [SELECT Id FROM Other_Charges_Payment_Plan__c];
        System.assertEquals(1, plans.size(), 'One payment plan should be inserted');
    
        // Verify that the payment schedule was inserted correctly
        List<Other_Charges_Payment_Schedule__c> schedules = [SELECT Id FROM Other_Charges_Payment_Schedule__c];
        //System.assertEquals(1, schedules.size(), 'One payment schedule should be inserted');
    }
}