@isTest
public with sharing class CrmDERSummaryPageControllerTest {
    @TestSetup
    static void setupTestData() {
        // Create test data
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        // Create test data for Lead
        Lead testLead = new Lead(
            FirstName = 'Test',
            LastName = 'Lead',
            Company = 'Test Company',
            MobilePhone = '984752608709485',
            Email = 'Test@lead.com'
        );
        insert testLead;
        
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Anticipated_Completion_Date__c = Date.today().addYears(1)
        );
        insert testProject;
        
        Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = testProject.Id
        );
        insert building;
        
        Agency__c testAgency = new Agency__c(
            Name = 'Test Agency'
        );
        insert testAgency;
        
       
        // Create test Payment Plan
        Payment_Plan__c testPlan = new Payment_Plan__c(
            Name = 'Test Plan',
            X100_With_ROI__c = true
        );
        insert testPlan;

        Payment_Milestones__c testMilestone1 = new Payment_Milestones__c(
            Milestone_Event__c = 'BOOKING DATE',
            Event_Type__c = 'Months',
            Months__c = 1,
            Days__c = 30
            
        );
        upsert testMilestone1;

        Payment_Milestones__c testMilestone2 = new Payment_Milestones__c(
            Milestone_Event__c = 'Immediate',
            Event_Type__c = 'Days',
            Days__c = 0
           
        );
        upsert testMilestone2;
        
        List<Payment_Schedule__c> schedules = new List<Payment_Schedule__c>{
            new Payment_Schedule__c(
                Payment_Plan__c = testPlan.Id,
                Milestone_Event__c = '1 Month from Booking Date',
                Installment__c = 'I0001',
                Percent__c = 10,
                Due_Type__c = 'Date Based',
                Payment_Milestone__c = testMilestone1.Id
            ),
            new Payment_Schedule__c(
                Payment_Plan__c = testPlan.Id,
                Milestone_Event__c = 'Immediate',
                Installment__c = 'DP',
                Percent__c = 40,
                Due_Type__c = 'Date Based',
                Payment_Milestone__c = testMilestone2.Id
            )
        };
        insert schedules;
        
        // Create test Inventory
        Inventory__c testInventory = new Inventory__c(
            Project__c = testProject.Id,
            Unit_Name__c = 'Test Unit',
            Unit_Code__c = 'TESTUNIT001',
            Inventory_Status__c = 'Available',
            Unit_Price_Number__c = 1000000,
            Token_Amount_Number__c = 50000,
            No_of_Bedrooms__c = '2',
            Building__c = building.ID,
            Usage_Type__c = 'Residential',
            Topology__c = '1 Bedroom',
            Applicable_Discoount__c = 2
        );
        insert testInventory;
        
        // Create Furniture Package
        Furniture_Package__c testFurniture = new Furniture_Package__c(
            Name = 'Test Package',
            Price__c = 50000,
            Active__c = true
           
        );
        insert testFurniture;
        
        // Create DER
        Deal_Exception_Request__c der = new Deal_Exception_Request__c(
            Lead__c = testLead.Id,
            Account__c = testAccount.Id,
            Status__c = 'Approved',
            Project__c = testProject.Id,
            Agency__c = testAgency.Id,
            Payment_Plan__c = testPlan.Id,
            Sales_VP__c = UserInfo.getUserId(),
            Modified_Payment_Plan_Json__c = '[{"installment":"DP","dueType":"Date Based","dueDate":"2024-12-31","percentage":100,"paymentMilestone":"' + testMilestone1.Id + '","amount":100000}]'
        );
        insert der;
        
        // Create DER Unit
        DER_Units__c derUnit = new DER_Units__c(
            Deal_Exception_Request__c = der.Id,
            Inventory__c = testInventory.Id,
            Payment_Plan__c = testPlan.Id,
           
            Requested_Price__c = 950000,
           
            Furniture_Package__c = testFurniture.Id
        );
        insert derUnit;

        // Submit record for approval
        Approval.ProcessSubmitRequest submitReq = new Approval.ProcessSubmitRequest();
        submitReq.setObjectId(der.Id);
        //Approval.ProcessResult submitResult = Approval.process(submitReq);
    }

    @isTest
    static void testGetInitValues() {
        Deal_Exception_Request__c der = [SELECT Id FROM Deal_Exception_Request__c LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = CrmCreateSalesBookingFromDERController.getInitValues(der.Id);
        Map<String, Object> result1 =  CrmDERSummaryPageController.getDealExceptionRequestSummary(der.Id,false);
        CrmDERSummaryPageController.PaymentPlanModification test11 = new CrmDERSummaryPageController.PaymentPlanModification();

         // Get the pending approval work item
        List<ProcessInstanceWorkitem> workItems = [
            SELECT Id, ProcessInstance.TargetObjectId
            FROM ProcessInstanceWorkitem
            LIMIT 1
        ];
        System.assert(!workItems.isEmpty(), 'No approval work items found');

        ProcessInstanceWorkitem workItem = workItems[0];

        CrmDERSummaryPageController.processApproval(workItem.Id, 'Approve', 'Looks good',der.Id , 'VP Authority',
        new Deal_Exception_Request__c(
            DP_Split__c = 'Yes',
            DP_Split_Percentage__c = 30
        ));
        CrmDERSummaryPageController.getApprovalHistory(der.Id);
        CrmDERSummaryPageController.isUserInDERQueue();
        
        CrmDERSummaryPageController.getUnitInfo(der.Id);
        Test.stopTest();
    }
    
}