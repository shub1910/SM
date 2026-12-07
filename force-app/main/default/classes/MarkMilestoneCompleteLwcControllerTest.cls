@isTest
public class MarkMilestoneCompleteLwcControllerTest {
	 @isTest
    static void testGetProjectPlans() {
        // Set up test data
        Building__c testBuilding = new Building__c(Name = 'Test Building');
        insert testBuilding;
        
        Payment_Plan__c testPlan1 = new Payment_Plan__c(Name = 'Test Plan 1', Building__c = testBuilding.Id);
        Payment_Plan__c testPlan2 = new Payment_Plan__c(Name = 'Test Plan 2', Building__c = testBuilding.Id);
        insert new List<Payment_Plan__c>{testPlan1, testPlan2};
        
        // Call the method
        Test.startTest();
        List<Payment_Plan__c> result = MarkMilestoneCompleteLwcController.getProjectPlans(testBuilding.Id);
        Test.stopTest();
        
        // Assert results
        System.assertNotEquals(result.size(), 0, 'Payment plans should be retrieved');
    }
    @isTest
    static void testGetPaymentScheduleForPaymentPlan() {
        // Set up test data
        Payment_Plan__c testPlan = new Payment_Plan__c(Name = 'Test Plan');
        insert testPlan;
        
        Payment_Schedule__c testSchedule = new Payment_Schedule__c(
            Payment_Plan__c = testPlan.Id
        );
        insert testSchedule;
        
        Test.startTest();
        List<Payment_Schedule__c> result = MarkMilestoneCompleteLwcController.getPaymentScheduleForPaymentPlan(testPlan.Id);
        Test.stopTest();
        
    }
    @isTest
    static void testGetUniqueMilestonesForTheBuilding() {
        // Set up test data
        Building__c testBuilding = new Building__c(Name = 'Test Building');
        insert testBuilding;
        
        Payment_Plan__c testPlan = new Payment_Plan__c(Name = 'Test Plan', Building__c = testBuilding.Id);
        insert testPlan;
        
        Payment_Schedule__c testSchedule = new Payment_Schedule__c(
            Payment_Plan__c = testPlan.Id
        );
        insert testSchedule;
        
        Test.startTest();
        List<Payment_Schedule__c> result = MarkMilestoneCompleteLwcController.getUniqueMilestonesForTheBuilding(testBuilding.Id);
        Test.stopTest();
    }
    @isTest
    static void testUpdatePaymentSchedules() {
        Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Project_Currency__c = 'AED'
        );
        insert proj;
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        
        Building__c testBuilding = new Building__c(Name = 'Test Building');
        insert testBuilding;
        	Aggregated_Payment_Line_Item__c apli= new Aggregated_Payment_Line_Item__c(
        Sales_Booking__c = sb.Id);
            insert apli;
        Payment_Plan__c testPlan = new Payment_Plan__c(Name = 'Test Plan', Building__c = testBuilding.Id);
        insert testPlan;
        
        Customer_Unit_Other_Charges__c additionalcharges = new Customer_Unit_Other_Charges__c();
        insert additionalcharges;
          Payment_Milestones__c pm=new Payment_Milestones__c(
        Type__c = 'Construction Based',
             Milestone_Event__c = 'Test'
            
        );
        insert pm;
        Payment_Schedule__c testSchedule1 = new Payment_Schedule__c(
            Payment_Plan__c = testPlan.Id,
            Payment_Milestone__c = pm.id,
            Date__c = Date.today().addDays(1)
        );
        Payment_Schedule__c testSchedule2 = new Payment_Schedule__c(
            Payment_Plan__c = testPlan.Id,
            Payment_Milestone__c = pm.id,
            Date__c = Date.today().addDays(2)
        );
        insert new List<Payment_Schedule__c>{testSchedule1, testSchedule2};
               Selected_Payment_Plan__c spp= new Selected_Payment_Plan__c(
            Payment_Plan__c = testPlan.Id
        );
        insert spp;
       
        Payment_Line_Item__c pli = new Payment_Line_Item__c(Selected_Payment_Plan__c = spp.Id,
                                                           Aggregated_Payment_Line_Item__c = apli.Id,
                                                          Installment__c = 'I0001',
                                                            Milestone__c =pm.Id,
                                                            Payment_Date__c =Date.today().addDays(2),
                                                         Percent__c = 2);
        insert pli;
        
        Other_Charges__c oc =new Other_Charges__c(
        Project__c = proj.Id
        );
        insert oc;
        Other_Charges_Payment_Plan__c ocpp =new Other_Charges_Payment_Plan__c(
        Other_Charge__c =oc.Id
        );
        insert ocpp;
            
        Other_Charges_Payment_Schedule__c Ocps=new Other_Charges_Payment_Schedule__c(
        Payment_Milestone__c =pm.Id,
            Other_Charges_Payment_Plan__c =ocpp.Id,
            Date__c = date.Today()
        
        );
        insert Ocps;
        
        Customer_Unit_Other_Charges__c ac=new Customer_Unit_Other_Charges__c(
        Other_Charge__c = oc.Id
        );
        insert ac;
        
        Additional_Charge_Line_Item__c acli=new Additional_Charge_Line_Item__c(
        Payment_Milestone_ID__c = pm.Id,
            Additional_Charges__c =ac.Id,
            Payment_Date__c = Date.today().addDays(2),
            Due_Type__c = 'Construction Based'
        );
        insert acli;
       
        Test.startTest();
        String result = MarkMilestoneCompleteLwcController.updatePaymentSchedules(new List<Payment_Schedule__c>{testSchedule1, testSchedule2}, testBuilding.Id, new List<Other_Charges_Payment_Schedule__c>{Ocps});
        Test.stopTest();
        
        System.assertEquals(result, 'success', 'Payment schedules should be updated successfully');
    }
    
    @isTest
    static void testUpdatePaymentSchedulesDate() {
       Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Project_Currency__c = 'AED'
        );
        insert proj;
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        
        Building__c testBuilding = new Building__c(Name = 'Test Building');
        insert testBuilding;
        	Aggregated_Payment_Line_Item__c apli= new Aggregated_Payment_Line_Item__c(
        Sales_Booking__c = sb.Id);
            insert apli;
        Payment_Plan__c testPlan = new Payment_Plan__c(Name = 'Test Plan', Building__c = testBuilding.Id);
        insert testPlan;
        
        Customer_Unit_Other_Charges__c additionalcharges = new Customer_Unit_Other_Charges__c();
        insert additionalcharges;
          Payment_Milestones__c pm=new Payment_Milestones__c(
        Type__c = 'Construction Based',
             Milestone_Event__c = 'Test'
            
        );
        insert pm;
        Payment_Schedule__c testSchedule1 = new Payment_Schedule__c(
            Payment_Plan__c = testPlan.Id,
            Payment_Milestone__c = pm.id,
            Date__c = Date.today().addDays(1)
        );
        Payment_Schedule__c testSchedule2 = new Payment_Schedule__c(
            Payment_Plan__c = testPlan.Id,
            Payment_Milestone__c = pm.id,
            Date__c = Date.today().addDays(2)
        );
        insert new List<Payment_Schedule__c>{testSchedule1, testSchedule2};
               Selected_Payment_Plan__c spp= new Selected_Payment_Plan__c(
            Payment_Plan__c = testPlan.Id
        );
        insert spp;
       
        Payment_Line_Item__c pli = new Payment_Line_Item__c(Selected_Payment_Plan__c = spp.Id,
                                                           Aggregated_Payment_Line_Item__c = apli.Id,
                                                          Installment__c = 'I0001',
                                                            Milestone__c =pm.Id,
                                                            Payment_Date__c =Date.today().addDays(2),
                                                         Percent__c = 2);
        insert pli;
        
        Other_Charges__c oc =new Other_Charges__c(
        Project__c = proj.Id
        );
        insert oc;
        Other_Charges_Payment_Plan__c ocpp =new Other_Charges_Payment_Plan__c(
        Other_Charge__c =oc.Id
        );
        insert ocpp;
            
        Other_Charges_Payment_Schedule__c Ocps=new Other_Charges_Payment_Schedule__c(
        Payment_Milestone__c =pm.Id,
            Other_Charges_Payment_Plan__c =ocpp.Id,
            Date__c = date.Today()
        
        );
        insert Ocps;
        
        Customer_Unit_Other_Charges__c ac=new Customer_Unit_Other_Charges__c(
        Other_Charge__c = oc.Id
        );
        insert ac;
        
        Additional_Charge_Line_Item__c acli=new Additional_Charge_Line_Item__c(
        Payment_Milestone_ID__c = pm.Id,
            Additional_Charges__c =ac.Id,
            Payment_Date__c = Date.today().addDays(2),
            Due_Type__c = 'Construction Based'
        );
        insert acli;
        
        Test.startTest();
        MarkMilestoneCompleteLwcController.updatePaymentSchedulesDate(new List<Payment_Schedule__c>{testSchedule1}, testPlan.Id);
        Test.stopTest();
        
        Payment_Schedule__c updatedSchedule = [SELECT Date__c FROM Payment_Schedule__c WHERE Id = :testSchedule1.Id];
        System.assertEquals(updatedSchedule.Date__c, testSchedule1.Date__c, 'Payment schedule date should be updated');
    }
    @isTest
    static void testGetUniqueMilestonesForTheProject() {
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;
        
        Building__c building = new Building__c(Name = 'Test Building', Project__c = project.Id);
        insert building;
        
        Other_Charges__c otherCharge = new Other_Charges__c(Project__c = project.Id);
        insert otherCharge;
        
        Other_Charges_Payment_Plan__c paymentPlan = new Other_Charges_Payment_Plan__c(
            Name = 'Test Payment Plan',
            Active__c = true,
            Project__c = project.Id
        );
        insert paymentPlan;
         // Create Payment Milestone records first to get valid IDs
        Payment_Milestones__c milestone1 = new Payment_Milestones__c(
            Milestone_Event__c = 'Test Event 1',
            Type__c = 'Construction Based'
        );
        insert milestone1;

        Payment_Milestones__c milestone2 = new Payment_Milestones__c(
            Milestone_Event__c = 'Test Event 2',
            Type__c = 'Construction Based'
        );
        insert milestone2;
        // Create an Other Charges Payment Schedule with a Milestone Type 'Construction Based'
        Other_Charges_Payment_Schedule__c paymentSchedule = new Other_Charges_Payment_Schedule__c(
            Other_Charges_Payment_Plan__c = paymentPlan.Id
        );
        insert paymentSchedule;
        
        // Create another schedule with the same project but different data
        Other_Charges_Payment_Schedule__c paymentSchedule2 = new Other_Charges_Payment_Schedule__c(
            Other_Charges_Payment_Plan__c = paymentPlan.Id
        );
        insert paymentSchedule2;

        Test.startTest();
        
        List<Other_Charges_Payment_Schedule__c> result = MarkMilestoneCompleteLwcController.getUniqueMilestonesForTheProject(building.Id);
        
        Test.stopTest();
        
    }
}