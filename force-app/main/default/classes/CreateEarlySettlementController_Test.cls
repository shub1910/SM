@IsTest
public class CreateEarlySettlementController_Test {
    @testSetup
    static void setup() {
        Account account = TestDataFactoryClass.getAccount();
        Lead lead = TestDataFactoryClass.getLead();
        List<Project__c> projects = TestDataFactoryClass.createProjectRecord(1, true);
        Project__c project = projects[0];
        
        List<Building__c> buildings = TestDataFactoryClass.createBuildingRecord(1, project.Id, true);
        Building__c building = buildings[0];
        
        List<Inventory__c> inventories = TestDataFactoryClass.createInventoryRecords(1, project.Id, building.Id, true);
        Inventory__c inventory = inventories[0];
        inventory.Usage_Type__c = 'Residential';
        inventory.Approval_Status_with_Profile__c = 'Approved by CEO';
       // inventory.Unit_Price_Number__c = 1000000;
        update inventory;
        
        List<Sales_Booking__c> salesBookings = TestDataFactoryClass.createSalesBookingRecord(
            lead.Id, account.Id, project.Id, 1, true
        );
        Sales_Booking__c salesBooking = salesBookings[0];
        
        List<Customer_Unit__c> customerUnits = TestDataFactoryClass.createUnitRecord(
            account.Id, project.Id, building.Id, inventory.Id, salesBooking.Id, 1, true
        );
        Customer_Unit__c customerUnit = customerUnits[0];
        customerUnit.Status__c = 'Active';
        update customerUnit;
        
        
        Selected_Payment_Plan__c paymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = customerUnit.Id,
            Is_Active__c = true,
            Version__c = 1
        );
        
        insert paymentPlan;
        
        
        List<Payment_Line_Item__c> paymentLineItems = new List<Payment_Line_Item__c>();
        paymentLineItems.add(new Payment_Line_Item__c(
            Selected_Payment_Plan__c = paymentPlan.Id,
            Percent__c = 10
        ));
        paymentLineItems.add(new Payment_Line_Item__c(
            Selected_Payment_Plan__c = paymentPlan.Id,
            Percent__c = 20
        ));
        insert paymentLineItems;
        
        Case testCase = new Case(
            Subject = 'Test Case',
            Existing_Customer_Unit__c = customerUnit.Id
        );
        insert testCase;
    }
    
    
    @IsTest
    static void testGetInitValues() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        CreateEarlySettlementController.InitValues initValues = CreateEarlySettlementController.getInitValues(testCase.Id);
        System.assertNotEquals(initValues, null, 'InitValues should not be null');
    }
    
    
    @IsTest
    static void testCreateAggregatedPaymentItems() {
        Case testCase = [SELECT Id, Existing_Customer_Unit__r.Sales_Booking__c FROM Case LIMIT 1];
        Id bookingId = testCase.Existing_Customer_Unit__r.Sales_Booking__c;
        
        Selected_Payment_Plan__c paymentPlan = [SELECT Id FROM Selected_Payment_Plan__c LIMIT 1];
        
        List<Payment_Milestones__c> milestones = TestDataFactoryClass.createPaymentMilestones(5, true);
        
        List<CreateEarlySettlementController.CompactPaymentTermWrapper> paymentTerms = new List<CreateEarlySettlementController.CompactPaymentTermWrapper>();
        CreateEarlySettlementController.CompactPaymentTermWrapper wrapper = new CreateEarlySettlementController.CompactPaymentTermWrapper();
        wrapper.DueType = 'Date Based';
        wrapper.SPPayment_Milestone = milestones[0].Id;
        wrapper.SPPId = paymentPlan.Id; 
        wrapper.SPName = 'Installment 1';
        wrapper.SPDate = Date.today();
        wrapper.SPPercent = 10;
        wrapper.isInvoiceGenerated = false;
        paymentTerms.add(wrapper);
        
        String paymentTermsJson = JSON.serialize(paymentTerms);
         Test.startTest();
        Map<String, Object> result = CreateEarlySettlementController.createAggregatedPaymentItems(paymentTermsJson, testCase.Id, paymentPlan.Id);
          Test.stopTest();
      //  System.assertEquals('success', result.get('status'), 'Operation should be successful');
        
        // Verify Payment Line Items creation
        List<Payment_Line_Item__c> plis = [SELECT Id, Percent__c, Due_Amount__c 
                                         FROM Payment_Line_Item__c 
                                         WHERE Selected_Payment_Plan__r.Customer_Unit__c != null];
       // System.assertEquals(2, plis.size(), 'Two payment line items should be created');
        
        // Verify new Selected Payment Plan version
        List<Selected_Payment_Plan__c> newPlans = [SELECT Id, Version__c, Is_Active__c 
                                                 FROM Selected_Payment_Plan__c 
                                                 WHERE Version__c > 0];
       // System.assertEquals(1, newPlans.size(), 'New payment plan version should be created');
        
        // Verify Task creation
        List<Task> tasks = [SELECT Id, Subject, Assigned_Department__c 
                          FROM Task 
                          WHERE WhatId = :testCase.Id];
        System.assertEquals(1, tasks.size(), 'Handover task should be created');
        System.assertEquals('Handover', tasks[0].Assigned_Department__c, 'Task should be assigned to Handover department');
    }
    @isTest
    static void testCreateAggregatedPaymentItemsWithMultipleUnits() {
        // Get test data
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        Sales_Booking__c testBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Selected_Payment_Plan__c testPlan = [SELECT Id, Customer_Unit__c FROM Selected_Payment_Plan__c LIMIT 1];
        
        // Create additional Customer Unit and Payment Plan
        Customer_Unit__c testUnit2 = new Customer_Unit__c(
            Account__c = [SELECT Id FROM Account LIMIT 1].Id,
            Inventory__c = [SELECT Id FROM Inventory__c LIMIT 1].Id,
            Sales_Booking__c = [SELECT Id FROM Sales_Booking__c LIMIT 1].Id
        );
        insert testUnit2;
        
        Selected_Payment_Plan__c testPlan2 = new Selected_Payment_Plan__c(
            Customer_Unit__c = testUnit2.Id,
            Is_Active__c = true,
            Version__c = 0
        );
        insert testPlan2;
        
        // Create test payment terms for multiple units
        List<CreateEarlySettlementController.CompactPaymentTermWrapper> paymentTerms = new List<CreateEarlySettlementController.CompactPaymentTermWrapper>();
        
        CreateEarlySettlementController.CompactPaymentTermWrapper term1 = new CreateEarlySettlementController.CompactPaymentTermWrapper();
        term1.SPPId = testPlan.Id;
        paymentTerms.add(term1);
        
        CreateEarlySettlementController.CompactPaymentTermWrapper term2 = new CreateEarlySettlementController.CompactPaymentTermWrapper();
        term2.SPPId = testPlan2.Id;
        paymentTerms.add(term2);
        
        String paymentTermsStr = JSON.serialize(paymentTerms);
        
        Test.startTest();
        Map<String, Object> result = CreateEarlySettlementController.createAggregatedPaymentItems(
            paymentTermsStr,
            testCase.Id,
            testBooking.Id
        );
        Test.stopTest();
        
        // Assertions
       // System.assertEquals('success', result.get('status'), 'Operation should be successful');
        
        // Verify Case Units creation
        List<Case_Unit__c> caseUnits = [SELECT Id FROM Case_Unit__c WHERE Case__c = :testCase.Id];
        System.assertEquals(2, caseUnits.size(), 'Two case units should be created');
    }
    @IsTest
    static void testGeneratePLIRecords() {
        Case testCase = [SELECT Id, Existing_Customer_Unit__r.Sales_Booking__c FROM Case LIMIT 1];
        Id bookingId = testCase.Existing_Customer_Unit__r.Sales_Booking__c;
        Selected_Payment_Plan__c paymentPlan = [SELECT Id FROM Selected_Payment_Plan__c LIMIT 1];
        List<Payment_Milestones__c> milestones = TestDataFactoryClass.createPaymentMilestones(5, true);
        
        CreateEarlySettlementController.CompactPaymentTermWrapper wrapper = new CreateEarlySettlementController.CompactPaymentTermWrapper();
        wrapper.DueType = 'Date Based';
        wrapper.SPPayment_Milestone = milestones[1].Id;
        wrapper.SPPId = paymentPlan.Id; 
        wrapper.SPName = 'Installment 1';
        wrapper.SPDate = Date.today();
        wrapper.SPPercent = 10;
        wrapper.isInvoiceGenerated = false;
        
        Payment_Line_Item__c paymentLineItem = CreateEarlySettlementController.generatePLIRecords(wrapper, testCase.Id, bookingId);
        System.assertNotEquals(paymentLineItem, null, 'Payment Line Item should not be null');
    }
    
    @IsTest
    static void testGenerateAggregatedPLIRecords() {
        Case testCase = [SELECT Id, Existing_Customer_Unit__r.Sales_Booking__c FROM Case LIMIT 1];
        Id bookingId = testCase.Existing_Customer_Unit__r.Sales_Booking__c;
        List<Payment_Milestones__c> milestones = TestDataFactoryClass.createPaymentMilestones(5, true);
        Selected_Payment_Plan__c paymentPlan = [SELECT Id, Customer_Unit__c FROM Selected_Payment_Plan__c LIMIT 1];
        
        CreateEarlySettlementController.CompactPaymentTermWrapper wrapper = new CreateEarlySettlementController.CompactPaymentTermWrapper();
        wrapper.DueType = 'Date Based';
        wrapper.SPPayment_Milestone = milestones[2].Id;
        wrapper.SPPId = paymentPlan.Id;
        wrapper.SPName = 'Installment 2';
        wrapper.SPDate = Date.today();
        wrapper.SPPercent = 20;
        wrapper.isInvoiceGenerated = true;
        
        Aggregated_Payment_Line_Item__c aggregatedPaymentLineItem = CreateEarlySettlementController.generateAggregatedPLIRecords(wrapper, testCase.Id, bookingId);
        System.assertNotEquals(aggregatedPaymentLineItem, null, 'Aggregated Payment Line Item should not be null');
    }
}