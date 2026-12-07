@isTest
public class PaymentPlanTriggerHandlerTest {

    @testSetup
    static void setupData() {
        // Create building
        Building__c building = new Building__c(
            Name = 'Test Building'
        );
        insert building;

        // Create Payment Plans
        Payment_Plan__c payPlan1 = new Payment_Plan__c(
            Name = 'Plan 1', 
            DP_Plan__c = true, 
            Building__c = building.Id, 
            Status__c = 'Active',
            Approval_Check__c = true
        );
        insert payPlan1;

        Payment_Plan__c payPlan2 = new Payment_Plan__c(
            Name = 'Plan 2', 
            DP_Plan__c = true, 
            Building__c = building.Id, 
            Status__c = 'Active',
            Approval_Check__c = true
        );
        insert payPlan2;

    

        List<String> newListName = new List<String>();
     //   newListName.add(payPlan2.id);
        newListName.add(payPlan1.id);

        PaymentPlanCreationController.submitRecordsForApproval(newListName);

      
    }

    @isTest
    static void testGetPaymentPlanRejectionComments() {
        // Get inserted plans
        List<Payment_Plan__c> plans = [SELECT Id, Approval_Check__c, DP_Plan__c, Building__c, Status__c FROM Payment_Plan__c];
        Payment_Plan__c payPlan1 = plans[0];
     //   Payment_Plan__c payPlan2 = plans[1];

        // Simulate old map with Approval_Check__c false → true
        Map<Id, Payment_Plan__c> oldMap = new Map<Id, Payment_Plan__c>();
        oldMap.put(payPlan1.Id, new Payment_Plan__c(Id = payPlan1.Id, Approval_Check__c = false));
      //  oldMap.put(payPlan2.Id, new Payment_Plan__c(Id = payPlan2.Id, Approval_Check__c = false));

        // Flip Approval_Check__c to true to trigger logic
        payPlan1.Approval_Check__c = true;
      //  payPlan2.Approval_Check__c = true;
        update plans;

        Test.startTest();
        PaymentPlanTriggerHandler.getPaymentPlanRejectionComments(plans, oldMap);
        Test.stopTest();
    }

    @isTest
    static void testSkipLogic() {
        // Test branch where oldPP is null
        Payment_Plan__c newPlan = new Payment_Plan__c(Name='New Plan', Approval_Check__c = true);
        insert newPlan;

        Map<Id, Payment_Plan__c> emptyOldMap = new Map<Id, Payment_Plan__c>();
        Test.startTest();
        PaymentPlanTriggerHandler.getPaymentPlanRejectionComments(new List<Payment_Plan__c>{newPlan}, emptyOldMap);
        Test.stopTest();
    }
}