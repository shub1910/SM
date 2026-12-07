@IsTest
public class UpdatePaymentDateOnPaymentTermBatchTest {
	@TestSetup
    static void setupTestData() {
        // Create Project
        Project__c project = new Project__c(
            Name = 'Test Project',
            Anticipated_Completion_Date__c = Date.today().addMonths(12),
            Anticipated_Handover_Date__c = Date.today().addMonths(13)
        );
        insert project;
        
        // Create Building
        Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = project.Id,
            Completion_Date__c = Date.today().addMonths(11),
            Handover_Date__c = Date.today().addMonths(12),
            Estimated_Completion_Date__c = Date.today().addMonths(11),
            Estimated_Handover_Date__c = Date.today().addMonths(12)
        );
        insert building;
        
        // Create Floor
        Floor__c floor = new Floor__c(
            Name = 'Test Floor',
            Anticipated_Completion_Date__c = Date.today().addMonths(10),
            Completion_Date__c = Date.today().addMonths(10),
            Handover_Date__c = Date.today().addMonths(11),
            Anticipated_Handover_Date__c = Date.today().addMonths(11),
            Building__c = building.Id,
            Floor_Code__c = 'FL001'
        );
        insert floor;
        
        // Create Inventory
        Inventory__c inventory = new Inventory__c(
            Floor__c = floor.Id,
            Project__c = project.id
       );
        insert inventory;
        
        Sales_Booking__c Sb = new Sales_Booking__c();
        insert Sb;
        
        // Create Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Inventory__c = inventory.Id,
            Sales_Booking__c = Sb.Id
        );
        insert customerUnit;
        
        // Create Payment Plan
        Payment_Plan__c paymentPlan = new Payment_Plan__c(
            Name = 'Test Payment Plan',
            Building__c = building.Id
        );
        insert paymentPlan;
        
        // Create Selected Payment Plan
        Selected_Payment_Plan__c selectedPlan = new Selected_Payment_Plan__c(
            Payment_Plan__c = paymentPlan.Id,
            Customer_Unit__c = customerUnit.Id,
            Is_Active__c = true,
            Sales_Booking__c = Sb.Id
        );
        insert selectedPlan;
        
         Selected_Payment_Plan__c selectedPlan2 = new Selected_Payment_Plan__c(
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c = true,
            Sales_Booking__c = Sb.Id
        );
        insert selectedPlan2;
        
        // Create Milestones
        List<Payment_Milestones__c> milestones = new List<Payment_Milestones__c>{
            new Payment_Milestones__c(
                Type__c = 'Date Based',
                Event_Type__c = 'Days',
                Days__c = 30,
                Active__c = true
            ),
            new Payment_Milestones__c(
                Type__c = 'Date Based',
                Event_Type__c = 'Months',
                Months__c = 2,
                Active__c = true
            )
        };
        insert milestones;
        
        // Create Payment Line Items
        List<Payment_Line_Item__c> paymentLines = new List<Payment_Line_Item__c>();
        for(Payment_Milestones__c milestone : milestones) {
            paymentLines.add(new Payment_Line_Item__c(
                Selected_Payment_Plan__c = selectedPlan.Id,
                Milestone__c = milestone.Id,
                Payment_Date__c = null,
                Forecast_Payment_Date__c = null
            ));
            paymentLines.add(new Payment_Line_Item__c(
                Selected_Payment_Plan__c = selectedPlan2.Id,
                Milestone__c = milestone.Id,
                Payment_Date__c = Date.today(),
                Forecast_Payment_Date__c = null
            ));
        }
        insert paymentLines;
    }
    
    @isTest
    static void testBatchExecutionWithFloorCompletionDate() {
        // Update Floor Completion Date
        Floor__c floor = [SELECT Id FROM Floor__c LIMIT 1];
      //  floor.Completion_Date__c = Date.today();
     //   update floor;
        
        Test.startTest();
        UpdatePaymentDateOnPaymentTermBatch batch = new UpdatePaymentDateOnPaymentTermBatch();
        Database.executeBatch(batch);
        Test.stopTest();
        
        // Verify results
        List<Payment_Line_Item__c> updatedItems = [
            SELECT Id, Payment_Date__c, Forecast_Payment_Date__c, Milestone__r.Event_Type__c
            FROM Payment_Line_Item__c
        ];
        
        for(Payment_Line_Item__c item : updatedItems) {
            System.assertNotEquals(null, item.Payment_Date__c, 'Payment date should be populated');
            System.assertNotEquals(null, item.Forecast_Payment_Date__c, 'Forecast payment date should be populated');
        }
    }
    
    @isTest
    static void testBatchExecutionWithBuildingCompletionDate() {
        // Update Building Completion Date
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        building.Completion_Date__c = Date.today();
        update building;
        
        Test.startTest();
        UpdatePaymentDateOnPaymentTermBatch batch = new UpdatePaymentDateOnPaymentTermBatch();
        Database.executeBatch(batch);
        Test.stopTest();
        
        // Verify results
        List<Payment_Line_Item__c> updatedItems = [
            SELECT Id, Payment_Date__c, Forecast_Payment_Date__c
            FROM Payment_Line_Item__c
        ];
        
        for(Payment_Line_Item__c item : updatedItems) {
            System.assertNotEquals(null, item.Payment_Date__c, 'Payment date should be populated');
            System.assertNotEquals(null, item.Forecast_Payment_Date__c, 'Forecast payment date should be populated');
        }
    }
    
    @isTest
    static void testBatchExecutionWithAnticipatedDates() {
        // Update Anticipated Completion Dates
        Floor__c floor = [SELECT Id FROM Floor__c LIMIT 1];
    //    floor.Anticipated_Completion_Date__c = Date.today();
   //     update floor;
        
        Test.startTest();
        UpdatePaymentDateOnPaymentTermBatch batch = new UpdatePaymentDateOnPaymentTermBatch();
        Database.executeBatch(batch);
        Test.stopTest();
        
        // Verify results
        List<Payment_Line_Item__c> updatedItems = [
            SELECT Id, Payment_Date__c, Forecast_Payment_Date__c
            FROM Payment_Line_Item__c
        ];
        
        for(Payment_Line_Item__c item : updatedItems) {
            System.assertNotEquals(null, item.Forecast_Payment_Date__c, 'Forecast payment date should be populated');
        }
    }
    
    @isTest
    static void testSchedulableExecution() {
        Test.startTest();
        String jobId = System.schedule('Test Payment Date Update Job', 
                                     '0 0 0 * * ?', 
                                     new UpdatePaymentDateOnPaymentTermBatch());
        Test.stopTest();
        
        // Verify the scheduled job was created
        List<CronTrigger> cronTriggers = [SELECT Id, CronExpression 
                                         FROM CronTrigger 
                                         WHERE Id = :jobId];
        System.assertEquals(1, cronTriggers.size(), 'Job should be scheduled');
    }
    
    @isTest
    static void testBatchExecutionWithNoRecords() {
        // Delete all payment line items
        delete [SELECT Id FROM Payment_Line_Item__c];
        
        Test.startTest();
        UpdatePaymentDateOnPaymentTermBatch batch = new UpdatePaymentDateOnPaymentTermBatch();
        Database.executeBatch(batch);
        Test.stopTest();
        
        // Verify no errors occurred
        List<AsyncApexJob> jobs = [SELECT Id, Status, NumberOfErrors 
                                  FROM AsyncApexJob 
                                  WHERE ApexClass.Name = 'UpdatePaymentDateOnPaymentTermBatch'
                                  ORDER BY CreatedDate DESC 
                                  LIMIT 1];
        System.assertEquals(0, jobs[0].NumberOfErrors, 'Batch should complete without errors');
    }
}