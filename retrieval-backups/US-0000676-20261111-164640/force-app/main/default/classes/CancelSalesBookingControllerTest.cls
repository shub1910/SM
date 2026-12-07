@isTest
public class CancelSalesBookingControllerTest {
  @TestSetup
    static void setupTestData() {
        // Create test data
        Sales_Booking__c booking = new Sales_Booking__c(
            Deal_Status__c = 'Sold'
        );
        insert booking;
        Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Project_Currency__c = 'AED'
        );
        insert proj;
        // Create Inventory records
        List<Inventory__c> inventories = new List<Inventory__c>();
        for(Integer i = 0; i < 2; i++) {
            inventories.add(new Inventory__c(
                Inventory_Status__c = 'Available',
                Project__c =proj.Id
            ));
        }
        insert inventories;
        
        // Create Customer Units
        List<Customer_Unit__c> units = new List<Customer_Unit__c>();
        for(Integer i = 0; i < 2; i++) {
            units.add(new Customer_Unit__c(
                Sales_Booking__r = booking,
                Sales_Booking__c = booking.Id,
                Status__c = 'Active',
                Inventory__c = inventories[i].Id
            ));
        }
        insert units;
        
        // Create Tasks
        Task t = new Task(
            WhatId = booking.Id,
            Status = 'Open'
        );
        insert t;
        
        // Create Receipt
        Receipt__c receipt = new Receipt__c(
            Sales_Booking__c = booking.Id,
                     Customer_Unit__c = units[0].Id
           // Unapplied_Amount__c = 5000,
         //   Receipt_Amount_Number__c =10000,
          // Applied_Amount_Number__c=5000
           // Refund_Amount__c = 0
        );
        insert receipt;
        
        // Create Invoice
        Invoice__c invoice = new Invoice__c(
            Sales_Booking__c = booking.Id,
            Customer_Unit__c = units[0].Id,
            Cancelled__c = true,
            Oracle_Invoice__c = 'OInvoice001'
        );
        insert invoice;
        Payment_Plan__c pp =new Payment_Plan__c();
        insert pp;
        // Create Selected Payment Plan
        Selected_Payment_Plan__c paymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = units[0].Id,
            Is_Active__c = true,
            Payment_Plan__c =pp.Id
        );
        insert paymentPlan;
        
        // Create Finance Queue
        Group financeQueue = new Group(
            Name = 'Finance Queue',
            Type = 'Queue'
        );
        insert financeQueue;
    }
    
    @isTest
    static void testGetCustomerUnits() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Test.startTest();
        List<Customer_Unit__c> units = CancelSalesBookingController.getCustomerUnits(booking.Id);
        Test.stopTest();
        
        System.assertEquals(2, units.size(), 'Should return 2 active customer units');
    }
    
    @isTest
    static void testGetCustomerUnitsfromBooking() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Test.startTest();
        List<Customer_Unit__c> units = CancelSalesBookingController.getCustomerUnitsfromBooking(booking.Id);
        Test.stopTest();
        
        System.assertEquals(2, units.size(), 'Should return all customer units');
    }
    
    @isTest
    static void testUpdateCustomerUnits() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        List<Customer_Unit__c> units = [SELECT Id, Name, Status__c FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id];
        List<Group> financegroup = [Select Id from Group Where Name = 'Finance Queue' AND Type = 'Queue'];
        Test.startTest();
        String result = CancelSalesBookingController.updateCustomerUnits(booking.Id,true,'Others');//(units, booking.Id, false);
        Test.stopTest();
        
        // Verify results
        List<Customer_Unit__c> updatedUnits = [SELECT Id, Status__c FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id];
        List<Inventory__c> updatedInventories = [SELECT Id, Inventory_Status__c FROM Inventory__c WHERE Id IN (SELECT Inventory__c FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id)];
        List<Task> tasks = [SELECT Id, Cancelled__c FROM Task WHERE WhatId = :booking.Id];
        List<Selected_Payment_Plan__c> paymentPlans = [SELECT Id, Is_Active__c FROM Selected_Payment_Plan__c WHERE Customer_Unit__c IN :units];
        
        System.assertEquals('success', result, 'Should return success');
        System.assertEquals('Cancelled', updatedUnits[0].Status__c, 'Customer Unit status should be Cancelled');
        System.assertEquals('Cancelled Bin', updatedInventories[0].Inventory_Status__c, 'Inventory status should be Cancelled Bin');
        System.assertEquals(false, paymentPlans[0].Is_Active__c, 'Payment Plan should be inactive');
    }
    
    @isTest
    static void testUpdateSalesBookingasCancelled() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        String cancellationReason = 'Test Cancellation';
        
        Test.startTest();
        String result = CancelSalesBookingController.updateSalesBookingasCancelled(booking.Id, cancellationReason, 'Test Booking');
        Test.stopTest();
        
        // Verify results
        Sales_Booking__c updatedBooking = [SELECT Id, Deal_Status__c, Cancellation_Reason__c FROM Sales_Booking__c WHERE Id = :booking.Id];
        List<Customer_Unit__c> units = [SELECT Id, Status__c FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id];
        
        System.assertEquals('success', result, 'Should return success');
        System.assertEquals('Cancelled', updatedBooking.Deal_Status__c, 'Booking status should be Cancelled');
        System.assertEquals(cancellationReason, updatedBooking.Cancellation_Reason__c, 'Cancellation reason should match');
        System.assertEquals('Cancelled', units[0].Status__c, 'Customer Units should be cancelled');
    }
    
    @isTest
    static void testUploadCancelledDocument() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        // Create test ContentVersion
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'TestDoc.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        insert cv;
        
        Test.startTest();
        String result = CancelSalesBookingController.uploadCancelledDocument(
            cv.Id,
            'TestDoc.pdf',
            'pdf',
            booking.Id
        );
        Test.stopTest();
        
        // Verify results
        List<Document__c> docs = [SELECT Id, Document_Type__c, Sales_Booking__c FROM Document__c WHERE Sales_Booking__c = :booking.Id];
        
        System.assert(result.startsWith('Success'), 'Should return success message');
        System.assertEquals(1, docs.size(), 'Should create one document record');
        System.assertEquals('Cancellation', docs[0].Document_Type__c, 'Document type should be Cancellation');
    }
    
    // @isTest
    // static void testNegativeScenarios() {
    //     // Test with invalid booking ID
    //     Test.startTest();
    //     try {
    //         CancelSalesBookingController.updateSalesBookingasCancelled(null, 'Test', 'Test2');
    //         System.assert(false, 'Should throw exception for invalid booking ID');
    //     } catch(AuraHandledException e) {
    //         System.assert(true, 'Exception thrown as expected');
    //     }
        
    //     // Test with invalid customer units
    //     try {
    //         List<Customer_Unit__c> invalidUnits = new List<Customer_Unit__c>{
    //             new Customer_Unit__c(Id = null)
    //         };
    //         CancelSalesBookingController.updateCustomerUnits(invalidUnits, null, false);
    //         System.assert(false, 'Should throw exception for invalid units');
    //     } catch(AuraHandledException e) {
    //         System.assert(true, 'Exception thrown as expected');
    //     }
    //     Test.stopTest();
    // }

    @IsTest
    static void testCaseCancellation(){
        
        Test.startTest();
            Case caseRecord = new Case(Subject = 'Test Case', Status = 'New');
            insert caseRecord;
            CancelSalesBookingController.updateCaseWithCancellation(caseRecord.Id, 'remarks');
        Test.stopTest();
        
    }
}