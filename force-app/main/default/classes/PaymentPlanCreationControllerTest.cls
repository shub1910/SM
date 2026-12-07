@isTest
public class PaymentPlanCreationControllerTest {
	@testSetup
    static void setupTestData() {
        // Create a Building__c record
        Building__c building = new Building__c(Name = 'Test Building');
        insert building;

        // Create Inventory__c records
    //    insert new List<Inventory__c>{
   //         new Inventory__c(Building__c = building.Id, Approval_Status__c = 'Approved'),
     //       new Inventory__c(Building__c = building.Id, Approval_Status__c = 'Pending for Approval')
    //    };
		Discounts__c discount = new Discounts__c(End_Date__c = System.today().addDays(10));
        insert discount;
        // Create Eligible_Discount__c records
        insert new List<Eligible_Discount__c>{
            new Eligible_Discount__c(Discount__c = discount.Id, Building__c = building.Id),
            new Eligible_Discount__c(Discount__c = discount.Id, Building__c = building.Id)
        };

        // Create Payment_Milestones__c records
       insert new List<Payment_Milestones__c>{
            new Payment_Milestones__c(Milestone_Event__c = 'Event 1', Milestone_Event_Arabic__c = 'Arabic Event 1', Active__c = true, Type__c = 'Construction Based'),
            new Payment_Milestones__c(Milestone_Event__c = 'Event 2', Milestone_Event_Arabic__c = 'Arabic Event 2', Active__c = true)
       };
    }
    @isTest
    static void testGetAllInventoryForBuilding() {
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        Test.startTest();
        List<Inventory__c> inventoryList = PaymentPlanCreationController.getAllInventoryForBuilding(building.Id);
        Test.stopTest();
    }

    @isTest
    static void testGetEligibileDiscountForBuilding() {
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        Test.startTest();
        List<Eligible_Discount__c> discountList = PaymentPlanCreationController.getEligibileDiscountForBuilding(building.Id);
        Test.stopTest();
    }
    @isTest
    static void testPickListValueDynamically() {
        // Use a dynamic sObject instance
        Payment_Milestones__c dynamicSObject = [SELECT Id, Type__c FROM Payment_Milestones__c LIMIT 1];
        Test.startTest();
        List<PaymentPlanCreationController.customValueWrapper> picklistValues = 
            PaymentPlanCreationController.pickListValueDynamically(dynamicSObject, 'Type__c');
        Test.stopTest();
        
    }
    @isTest
    static void testGetPaymentEvents() {
        Test.startTest();
        List<Payment_Milestones__c> milestones = PaymentPlanCreationController.getPaymentEvents('Construction Based');
        Test.stopTest();

    }
    @isTest
    static void testGetArabicPaymentEvents() {
        Test.startTest();
        Map<String, String> arabicEvents = PaymentPlanCreationController.getArabicPaymentEvents();
        Test.stopTest();
    }
    @isTest
    static void testInsertRecords() {
        Payment_Milestones__c milestones = [SELECT Id FROM Payment_Milestones__c LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Name = 'Test Plan',
            Building__c = building.Id,
            Default_Plan__c = true
        );

        List<Payment_Schedule__c> paymentSchedule = new List<Payment_Schedule__c>{
            new Payment_Schedule__c(Milestone_Event__c = 'Milestone 1'),
            new Payment_Schedule__c(Milestone_Event__c = 'Milestone 2')
        };

        String paymentStructure = JSON.serialize(paymentSchedule);
        String monthlyOption = '{"IsMonthlyIsntallmentPlan":true,"NumberOfMonths":"12","PercentForMonthlyInstallment":"10"}';

        Test.startTest();
        try {
            PaymentPlanCreationController.getInitValues(building.Id);
            List<String> buildId = new List<String>();
            buildId.add(building.Id);
            PaymentPlanCreationController.returnAllInProgressPaymentPlan();
            PaymentPlanCreationController.insertRecords(paymentStructure, paymentPlan, monthlyOption);
            PaymentPlanCreationController.getBuildingDetails(buildId); 
            List<Payment_Plan__c> plans = [SELECT Id, Default_Plan__c FROM Payment_Plan__c];
            List<String> subId = new List<String>();
            subId.add(plans[0].Id); 
            PaymentPlanCreationController.submitRecordsForApproval(subId);
            
            //PaymentPlanCreationController.insertRecordsMultipleBuildings(paymentStructure, paymentPlan, monthlyOption,buildId);
        Test.stopTest();
        } catch (AuraHandledException e) {
           // System.assert(true, 'Exception was thrown as expected');
        }
        List<Payment_Schedule__c> schedules = [SELECT Id FROM Payment_Schedule__c];
            
    }
    
    @isTest
    static void testInsertRecords1() {
        Payment_Milestones__c milestones = [SELECT Id FROM Payment_Milestones__c LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Name = 'Test Plan',
            Building__c = building.Id,
            Default_Plan__c = true
        );

        List<Payment_Schedule__c> paymentSchedule = new List<Payment_Schedule__c>{
            new Payment_Schedule__c(Milestone_Event__c = 'Milestone 1'),
            new Payment_Schedule__c(Milestone_Event__c = 'Milestone 2')
        };

        String paymentStructure = JSON.serialize(paymentSchedule);
        String monthlyOption = '{"IsMonthlyIsntallmentPlan":true,"NumberOfMonths":"12","PercentForMonthlyInstallment":"10"}';

        Test.startTest();
        try {
            PaymentPlanCreationController.getInitValues(building.Id);
            List<String> buildId = new List<String>();
            buildId.add(building.Id);
            PaymentPlanCreationController.getBuildingDetails(buildId); 
            Map<String, Map<String, Object>> buildingMap = new  Map<String, Map<String, Object>> ();
            PaymentPlanCreationController.insertRecordsMultipleBuildings(paymentStructure, paymentPlan, monthlyOption,buildId,  buildingMap);
        Test.stopTest();
        } catch (AuraHandledException e) {
           // System.assert(true, 'Exception was thrown as expected');
        }

        List<Payment_Plan__c> plans = [SELECT Id, Default_Plan__c FROM Payment_Plan__c];
        List<Payment_Schedule__c> schedules = [SELECT Id FROM Payment_Schedule__c];
            
    }
}