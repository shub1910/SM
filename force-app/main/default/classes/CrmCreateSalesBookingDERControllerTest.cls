@isTest
public class CrmCreateSalesBookingDERControllerTest {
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
            Original_DP_Percentage__c = 1,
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
    }
    
    @isTest
    static void testGetInitValues() {
        Deal_Exception_Request__c der = [SELECT Id, Status__c FROM Deal_Exception_Request__c LIMIT 1];
        Inventory__c invRec = [SELECT Id, Name, Inventory_Status__c FROM Inventory__c];
        invRec.Inventory_Status__c = 'Available';
        UPDATE invRec;
        System.debug('der ==>'+ JSON.serialize(der));
        System.debug('invRec ==>'+ JSON.serialize(invRec));
        Test.startTest();
        Map<String, Object> result = CrmCreateSalesBookingFromDERController.getInitValues(der.Id);
        Map<String, Object> result1 =  CrmDERSummaryPageController.getDealExceptionRequestSummary(der.Id,false);
        Test.stopTest();
    }
    
    @isTest
    static void testGetInitValuesWithUnavailableInventory() {
        Deal_Exception_Request__c der = [SELECT Id FROM Deal_Exception_Request__c LIMIT 1];
        Inventory__c inv = [SELECT Id FROM Inventory__c LIMIT 1];
        
        // Update inventory status to make it unavailable
        inv.Inventory_Status__c = InventoryBookingControllerBulk.INVENTORY_STATUS_RESERVED;
        update inv;
        
        Test.startTest();
        Map<String, Object> result = CrmCreateSalesBookingFromDERController.getInitValues(der.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testGetInitValuesWithPendingDER() {
        Deal_Exception_Request__c der = [SELECT Id FROM Deal_Exception_Request__c LIMIT 1];
        
        // Update DER status to pending
        der.Status__c = 'Pending for DER Team Approval';
        update der;
        
        Test.startTest();
        Map<String, Object> result = CrmCreateSalesBookingFromDERController.getInitValues(der.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testSubmitHandler() {
        Deal_Exception_Request__c der = [SELECT Id FROM Deal_Exception_Request__c LIMIT 1];
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        
        // Create test Buyer
        Buyer__c buyer = new Buyer__c(
            Name = 'Test Buyer',
            Lead__c = testLead.Id
        );
        insert buyer;
        
        List<Id> buyerIds = new List<Id>{buyer.Id};
        
        Test.startTest();
        Map<String, Object> result = CrmCreateSalesBookingFromDERController.submitHandler(der.Id, buyerIds);
        Test.stopTest();
    }

    @isTest
    static void testSubmitHandlerASYN() {
        Deal_Exception_Request__c der = [SELECT Id FROM Deal_Exception_Request__c LIMIT 1];
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        
        // Create test Buyer
        Buyer__c buyer = new Buyer__c(
            Name = 'Test Buyer',
            Lead__c = testLead.Id
        );
        insert buyer;
        
        List<Id> buyerIds = new List<Id>{buyer.Id};
        
        Test.startTest();
        // Map<String, Object> result = CrmCreateSalesBookingFromDERController.submitHandlerAsync(der.Id, buyerIds);
        Test.stopTest();
    }

    @isTest
    static void testSubmitHandlerqUEABLE() {
        Deal_Exception_Request__c der = [SELECT Id FROM Deal_Exception_Request__c LIMIT 1];
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        
        // Create test Buyer
        Buyer__c buyer = new Buyer__c(
            Name = 'Test Buyer',
            Lead__c = testLead.Id
        );
        insert buyer;
        
        List<Id> buyerIds = new List<Id>{buyer.Id};
        
        Test.startTest();
       // Map<String, Object> result = CrmCreateSalesBookingFromDERController.submitHandlerAsync(der.Id, buyerIds);
        // Id jobId = System.enqueueJob(new CrmCreateSalesBookingFromDERController.DERProcessingQueueable(der.Id, buyerIds));
        Test.stopTest();
    }
    
    @isTest
    static void testSubmitHandlerWithPendingDER() {
        Deal_Exception_Request__c der = [SELECT Id FROM Deal_Exception_Request__c LIMIT 1];
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        
        // Update DER status to pending
        der.Status__c = 'Pending';
        update der;
        Buyer__c buyer = new Buyer__c(
            Name = 'Test Buyer',
            Lead__c = testLead.Id
        );
        insert buyer;
        
        List<Id> buyerIds = new List<Id>{buyer.Id};
        
        
        Test.startTest();
        Map<String, Object> result = CrmCreateSalesBookingFromDERController.submitHandler(der.Id, buyerIds);
        Test.stopTest();
    }
    
    @isTest
    static void testSubmitHandlerWithError() {
        Id invalidId = '001000000000000';
        List<Id> buyerIds = new List<Id>();
        
        Test.startTest();
        try {
            Map<String, Object> result = CrmCreateSalesBookingFromDERController.submitHandler(invalidId, buyerIds);            
        } catch (Exception exc) {
            System.debug(exc.getMessage());
            System.assertEquals('Script-thrown exception', exc.getMessage());
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGetInitValuesWithError() {
        Id invalidId = '001000000000000';
        
        Test.startTest();
        Map<String, Object> result = CrmCreateSalesBookingFromDERController.getInitValues(invalidId);
        Test.stopTest();
    }
    
    @isTest
    static void testOtherChargesProcessing() {
        Deal_Exception_Request__c der = [SELECT Id FROM Deal_Exception_Request__c LIMIT 1];
        Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
        
        // Create Other Charges
        Other_Charges__c percentageCharge = new Other_Charges__c(
            Project__c = testProject.Id,
            Charges_Name__c = 'Oqood Transaction Fee',
            Calculation_Type__c = '% of Basic',
            Rate__c = 5,
            Charges_for_CRM__c = false
        );
        insert percentageCharge;
        
        Other_Charges__c fixedCharge = new Other_Charges__c(
            Project__c = testProject.Id,
            Charges_Name__c = 'Administration Fees',
            Calculation_Type__c = '% of Basic',
            Price_Number__c = 10000,
            Charges_for_CRM__c = false
        );
        insert fixedCharge;
        
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        Buyer__c buyer = new Buyer__c(
            Name = 'Test Buyer',
            Lead__c = testLead.Id
        );
        insert buyer;
        
        List<Id> buyerIds = new List<Id>{buyer.Id};
        
        Test.startTest();
        Map<String, Object> result = CrmCreateSalesBookingFromDERController.submitHandler(der.Id, buyerIds);
        Test.stopTest();
    }
    
    @isTest
    static void testBusinessHours() {
        // Create Business Hours if not exists
        BusinessHours bh = new BusinessHours(
            Name = 'UAE Business Hours',
            IsActive = true,
            SundayStartTime = Time.newInstance(8, 0, 0, 0),
            SundayEndTime = Time.newInstance(17, 0, 0, 0),
            MondayStartTime = Time.newInstance(8, 0, 0, 0),
            MondayEndTime = Time.newInstance(17, 0, 0, 0),
            TuesdayStartTime = Time.newInstance(8, 0, 0, 0),
            TuesdayEndTime = Time.newInstance(17, 0, 0, 0),
            WednesdayStartTime = Time.newInstance(8, 0, 0, 0),
            WednesdayEndTime = Time.newInstance(17, 0, 0, 0),
            ThursdayStartTime = Time.newInstance(8, 0, 0, 0),
            ThursdayEndTime = Time.newInstance(17, 0, 0, 0),
            FridayStartTime = Time.newInstance(8, 0, 0, 0),
            FridayEndTime = Time.newInstance(17, 0, 0, 0),
            SaturdayStartTime = Time.newInstance(8, 0, 0, 0),
            SaturdayEndTime = Time.newInstance(17, 0, 0, 0)
        );
       // insert bh;        
        Deal_Exception_Request__c der = [SELECT Id FROM Deal_Exception_Request__c LIMIT 1];
        
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        Buyer__c buyer = new Buyer__c(
            Name = 'Test Buyer',
            Lead__c = testLead.Id
        );
        insert buyer;
        
        List<Id> buyerIds = new List<Id>{buyer.Id};
        
        Test.startTest();
        Map<String, Object> result = CrmCreateSalesBookingFromDERController.submitHandler(der.Id, buyerIds);
        Test.stopTest();
    }
}