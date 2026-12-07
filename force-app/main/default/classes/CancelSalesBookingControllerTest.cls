@isTest
public class CancelSalesBookingControllerTest {

    private class DocuSignMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status":"voided"}');
            return res;
        }
    }

    @TestSetup
    static void setupTestData() {
        
        Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Project_Currency__c = 'AED'
        );
        insert proj;

        
        Sales_Booking__c booking = new Sales_Booking__c(
            Deal_Status__c = 'Sold'
        );
        insert booking;

        
        List<Inventory__c> inventories = new List<Inventory__c>();
        for (Integer i = 0; i < 2; i++) {
            inventories.add(new Inventory__c(
                Inventory_Status__c = 'Available',
                Project__c = proj.Id,
                By_Pass_SPA_Voiding__c = true
            ));
        }
        insert inventories;

        List<Customer_Unit__c> units = new List<Customer_Unit__c>();
        for (Integer i = 0; i < 2; i++) {
            units.add(new Customer_Unit__c(
                Sales_Booking__c = booking.Id,
                Status__c        = 'Active',
                Inventory__c     = inventories[i].Id
            ));
        }
        insert units;

        
        Task t = new Task(
            WhatId  = booking.Id,
            Status  = 'Open',
            Subject = 'Test Task'
        );
        insert t;
        
        Receipt__c receipt = new Receipt__c(
            Sales_Booking__c = booking.Id,
            Customer_Unit__c = units[0].Id
        );
        insert receipt;

        Invoice__c invoice = new Invoice__c(
            Sales_Booking__c  = booking.Id,
            Customer_Unit__c  = units[0].Id,
            Cancelled__c      = false,
            Oracle_Invoice__c = 'OInvoice001'
        );
        insert invoice;

        Payment_Plan__c pp = new Payment_Plan__c();
        insert pp;

        Selected_Payment_Plan__c paymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = units[0].Id,
            Is_Active__c     = true,
            Payment_Plan__c  = pp.Id
        );
        insert paymentPlan;

        Group financeQueue = new Group(
            Name = 'Finance Queue',
            Type = 'Queue'
        );
        insert financeQueue;
    }

    private static List<Customer_Unit__c> getUnitsForBooking(Id bookingId) {
        return [SELECT Id, Name, Status__c, Cancellation_Reason__c,
                       Cancellation_Date__c, Inventory__c
                FROM Customer_Unit__c
                WHERE Sales_Booking__c = :bookingId];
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
        List<Customer_Unit__c> units = getUnitsForBooking(booking.Id);

        Test.setMock(HttpCalloutMock.class, new DocuSignMock());

        Test.startTest();
        String result = CancelSalesBookingController.updateCustomerUnits(
            units, booking.Id, true, 'Others'
        );
        Test.stopTest();

        List<Customer_Unit__c> updatedUnits = [
            SELECT Id, Status__c FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id
        ];
        List<Inventory__c> updatedInventories = [
            SELECT Id, Inventory_Status__c FROM Inventory__c
            WHERE Id IN (SELECT Inventory__c FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id)
        ];
        List<Selected_Payment_Plan__c> paymentPlans = [
            SELECT Id, Is_Active__c FROM Selected_Payment_Plan__c
            WHERE Customer_Unit__c IN :units
        ];

        System.assertEquals('success', result, 'Should return success');
        System.assertEquals('Cancelled', updatedUnits[0].Status__c,
                            'Customer Unit status should be Cancelled');
        System.assertEquals('Cancelled Bin', updatedInventories[0].Inventory_Status__c,
                            'Inventory status should be Cancelled Bin');
        System.assertEquals(false, paymentPlans[0].Is_Active__c,
                            'Payment Plan should be inactive');
    }

    @isTest
    static void testUpdateCustomerUnits_DLDTermination() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        List<Customer_Unit__c> units = getUnitsForBooking(booking.Id);

        Test.setMock(HttpCalloutMock.class, new DocuSignMock());

        Test.startTest();
        String result = CancelSalesBookingController.updateCustomerUnits(
            units, booking.Id, true, 'DLD Termination Completed'
        );
        Test.stopTest();

        List<Inventory__c> updatedInventories = [
            SELECT Id, Inventory_Status__c FROM Inventory__c
            WHERE Id IN (SELECT Inventory__c FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id)
        ];

        System.assertEquals('success', result, 'DLD path should return success');
        System.assertEquals('Cancelled for Repricing', updatedInventories[0].Inventory_Status__c,
                            'Inventory should be Cancelled for Repricing on DLD path');
    }

    @isTest
    static void testUpdateCustomerUnits_PartialCancellation() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        List<Customer_Unit__c> units = getUnitsForBooking(booking.Id);

        Test.setMock(HttpCalloutMock.class, new DocuSignMock());

        Test.startTest();
        String result = CancelSalesBookingController.updateCustomerUnits(
            units, booking.Id, false, 'Others'
        );
        Test.stopTest();

        System.assertEquals('success', result, 'Partial cancellation should return success');
        List<Customer_Unit__c> updatedUnits = [
            SELECT Id, Status__c FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id
        ];
        System.assertEquals('Cancelled', updatedUnits[0].Status__c,
                            'Customer Unit status should be Cancelled even on partial cancellation');
    }

    @isTest
    static void testUpdateSalesBookingasCancelled() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        String cancellationReason = 'Test Cancellation';

        Test.setMock(HttpCalloutMock.class, new DocuSignMock());

        Test.startTest();
        String result = CancelSalesBookingController.updateSalesBookingasCancelled(
            booking.Id, cancellationReason, 'Test Booking'
        );
        Test.stopTest();

        Sales_Booking__c updatedBooking = [
            SELECT Id, Deal_Status__c, Cancellation_Reason__c
            FROM Sales_Booking__c WHERE Id = :booking.Id
        ];
        List<Customer_Unit__c> units = [
            SELECT Id, Status__c FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id
        ];

        System.assertEquals('success', result, 'Should return success');
        System.assertEquals('Cancelled', updatedBooking.Deal_Status__c,
                            'Booking status should be Cancelled');
        System.assertEquals(cancellationReason, updatedBooking.Cancellation_Reason__c,
                            'Cancellation reason should match');
        System.assertEquals('Cancelled', units[0].Status__c,
                            'Customer Units should be cancelled');
    }

    @isTest
    static void testUpdateSalesBookingasCancelled_DLDPath() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new DocuSignMock());

        Test.startTest();
        String result = CancelSalesBookingController.updateSalesBookingasCancelled(
            booking.Id, 'DLD Reason', 'DLD Termination Completed'
        );
        Test.stopTest();

        Sales_Booking__c updatedBooking = [
            SELECT Id, Deal_Status__c FROM Sales_Booking__c WHERE Id = :booking.Id
        ];
        System.assertEquals('success', result, 'DLD path should return success');
        System.assertEquals('DLD Termination Completed', updatedBooking.Deal_Status__c,
                            'Booking status should be DLD Termination Completed');
    }

    @isTest
    static void testUpdateSalesBookingasCancelled_NotAllowedStatus() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        booking.Deal_Status__c = 'Auto Rejected';
        update booking;

        Test.setMock(HttpCalloutMock.class, new DocuSignMock());

        Test.startTest();
        try {
            CancelSalesBookingController.updateSalesBookingasCancelled(
                booking.Id, 'reason', 'Others'
            );
            System.assert(false, 'Expected AuraHandledException was not thrown');
        } catch (AuraHandledException e) {
            System.assert(String.isNotBlank(e.getMessage()),
                          'Exception message should not be blank');
        }
        Test.stopTest();
    }

    @isTest
    static void testUploadCancelledDocument() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];

        ContentVersion cv = new ContentVersion();
        cv.Title          = 'Test Document';
        cv.PathOnClient   = 'TestDoc.pdf';
        cv.VersionData    = Blob.valueOf('Test Content');
        cv.IsMajorVersion = true;
        insert cv;

        Test.setMock(HttpCalloutMock.class, new DocuSignMock());

        Test.startTest();
        String result = CancelSalesBookingController.uploadCancelledDocument(
            cv.Id,
            'TestDoc.pdf',
            'pdf',
            booking.Id
        );
        Test.stopTest();

        List<Document__c> docs = [
            SELECT Id, Document_Type__c, Sales_Booking__c
            FROM Document__c WHERE Sales_Booking__c = :booking.Id
        ];

        System.assert(result.startsWith('Success'), 'Should return success message');
        System.assertEquals(1, docs.size(), 'Should create one document record');
        System.assertEquals('Cancellation', docs[0].Document_Type__c,
                            'Document type should be Cancellation');
    }

    @isTest
    static void testCaseCancellation() {
        Test.startTest();
        Case caseRecord = new Case(Subject = 'Test Case', Status = 'New');
        insert caseRecord;
        String result = CancelSalesBookingController.updateCaseWithCancellation(
            caseRecord.Id, 'remarks'
        );
        Test.stopTest();

        System.assertEquals('success', result,
                            'updateCaseWithCancellation should return success');
        Case updated = [SELECT Status, Remarks__c FROM Case WHERE Id = :caseRecord.Id];
        System.assertEquals('Cancelled', updated.Status, 'Case status should be Cancelled');
        System.assertEquals('remarks', updated.Remarks__c, 'Remarks should match');
    }

    
    @isTest
    static void testGetCustomerUnits_viaCaseId() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];

        Case cs = new Case(
            Subject          = 'Test Case for Booking',
            Status           = 'New',
            Sales_Booking__c = booking.Id
        );
        insert cs;

        Test.startTest();
        // Passing a Case Id – getSalesBookingId should resolve it to the booking Id
        List<Customer_Unit__c> units = CancelSalesBookingController.getCustomerUnits(cs.Id);
        Test.stopTest();

        System.assertEquals(2, units.size(),
                            'Should return customer units for the booking linked to the case');
    }

    @isTest
    static void testCallVoidEnvelope_EmptySet() {
        Test.startTest();
        CancelSalesBookingController.callVoidEnvelope(new Set<Id>(), 'SPA');
        Test.stopTest();
        System.assert(true, 'callVoidEnvelope with empty set should complete without error');
    }

    @isTest
    static void testCallVoidEnvelope_NonSPADocumentType() {
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        Test.startTest();
        CancelSalesBookingController.callVoidEnvelope(new Set<Id>{ cu.Id }, 'OTHER');
        Test.stopTest();
        System.assert(true, 'callVoidEnvelope with non-SPA type should complete without error');
    }

    @isTest
    static void testCancelCarParkings_Cancellation() {
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Inventory__c inv = [SELECT Id FROM Inventory__c LIMIT 1];

        Car_Parking__c cp1 = new Car_Parking__c(
            Project__c = proj.Id,
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = cu.Id,
            Inventory__c = inv.Id,
            Parking_Status__c = 'Sold'
        );
        Car_Parking__c cp2 = new Car_Parking__c(
            Project__c = proj.Id,
            Customer_Unit__c = cu.Id,
            Parking_Status__c = 'Sold'
        );
        insert new List<Car_Parking__c>{ cp1, cp2 };

        Test.startTest();
        CancelSalesBookingController.cancelCarParkings(sb.Id, new Set<Id>{ cu.Id });
        Test.stopTest();

        List<Car_Parking__c> updatedParkings = [
            SELECT Id, Parking_Status__c, Sales_Booking__c, Customer_Unit__c, Inventory__c 
            FROM Car_Parking__c 
            WHERE Id IN :new List<Id>{ cp1.Id, cp2.Id }
        ];
        for (Car_Parking__c cp : updatedParkings) {
            System.assertEquals('Canceled Bin', cp.Parking_Status__c, 'Status should be Canceled Bin');
            System.assertNotEquals(null, cp.Customer_Unit__c, 'Customer_Unit__c should be retained in cancellation');
        }
    }

    @isTest
    static void testCancelCarParkings_NullSafety() {
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];

        Car_Parking__c cp = new Car_Parking__c(
            Project__c = proj.Id,
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = cu.Id,
            Parking_Status__c = 'Sold'
        );
        insert cp;

        Test.startTest();
        // Standard cancellation
        CancelSalesBookingController.cancelCarParkings(sb.Id, new Set<Id>{ cu.Id });
        // Null safety check
        CancelSalesBookingController.cancelCarParkings(null, null);
        Test.stopTest();

        Car_Parking__c updatedCp = [
            SELECT Id, Parking_Status__c 
            FROM Car_Parking__c 
            WHERE Id = :cp.Id
        ];
        System.assertEquals('Canceled Bin', updatedCp.Parking_Status__c, 'Status should be Canceled Bin');
    }

    @isTest
    static void testGetCustomerUnits_viaCaseWithExistingCustomerUnit() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c WHERE Sales_Booking__c = :booking.Id LIMIT 1];

        Case cs = new Case(
            Subject = 'Test Case via Existing CU',
            Status = 'New',
            Existing_Customer_Unit__c = cu.Id
        );
        insert cs;

        Test.startTest();
        List<Customer_Unit__c> units = CancelSalesBookingController.getCustomerUnits(cs.Id);
        Test.stopTest();

        System.assertEquals(2, units.size(), 'Should resolve booking via Existing_Customer_Unit__c');
    }

    @isTest
    static void testUpdateCaseWithCancellation_Error() {
        Test.startTest();
        try {
            Id fakeCaseId = '500000000000000AAA';
            CancelSalesBookingController.updateCaseWithCancellation(fakeCaseId, 'Remarks');
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException ex) {
            System.assert(String.isNotBlank(ex.getMessage()), 'Exception message should be populated');
        }
        Test.stopTest();
    }

    @isTest
    static void testUploadCancelledDocument_Error() {
        Test.startTest();
        try {
            CancelSalesBookingController.uploadCancelledDocument('068000000000000AAA', 'doc.pdf', 'pdf', 'invalid-id');
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException ex) {
            System.assert(String.isNotBlank(ex.getMessage()), 'Exception message should be populated');
        }
        Test.stopTest();
    }

    @isTest
    static void testUpdateCustomerUnits_Error() {
        Sales_Booking__c booking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        List<Customer_Unit__c> units = getUnitsForBooking(booking.Id);

        Test.startTest();
        try {
            CancelSalesBookingController.updateCustomerUnits(units, 'invalid-id', true, 'Others');
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException ex) {
            System.assert(String.isNotBlank(ex.getMessage()), 'Exception message should be populated');
        }
        Test.stopTest();
    }

    @isTest
    static void testUpdateSalesBookingasCancelled_Error() {
        Test.startTest();
        try {
            CancelSalesBookingController.updateSalesBookingasCancelled('invalid-id', 'Reason', 'Others');
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException ex) {
            System.assert(String.isNotBlank(ex.getMessage()), 'Exception message should be populated');
        }
        Test.stopTest();
    }
}