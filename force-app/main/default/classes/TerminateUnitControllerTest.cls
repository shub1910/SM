@IsTest
public class TerminateUnitControllerTest {

 
    private class DocuSignMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status":"voided"}');
            return res;
        }
    }

    @testSetup
    static void setupData() {

     
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Inventory__c inv = new Inventory__c(
            Inventory_Status__c = 'Cancelled Bin',
            By_Pass_SPA_Voiding__c = true
        );
        insert inv;

       
        Sales_Booking__c sb = new Sales_Booking__c(
            Deal_Status__c = 'Active',
            Inventory__c = inv.Id
        );
        insert sb;

        
        insert new Task(
            WhatId = sb.Id,
            Status = 'Open',
            Subject = 'Test Task',
            ActivityDate = Date.today()
        );

        
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Unit-1',
            Account__c = acc.Id,
            Sales_Booking__c = sb.Id,
            Inventory__c = inv.Id,
            Status__c = 'Active'
        );
        insert cu;

         // Create Invoice__c records for testing
        List<Invoice__c> invoices = new List<Invoice__c>{
            new Invoice__c(
                Sales_Booking__c = sb.Id,
                Customer_Unit__c = cu.id
            ),
            new Invoice__c(
                Sales_Booking__c = sb.Id,
                Customer_Unit__c = cu.id
            )
        };
        insert invoices;
        
        Termination_Schema__c schema = new Termination_Schema__c(
            Name = 'Test Schema'
        );
        insert schema;

        
        Termination_Notices__c tn = new Termination_Notices__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id,
            Termination_Status__c = 'Final Termination'
        );
        insert tn;
        
          // Insert content version with required Document_Type__c
        ContentVersion cv = new ContentVersion(
            Title = 'Signed Developer Notice',
            PathOnClient = 'Signed Developer Notice.pdf',
            VersionData = Blob.valueOf('Test File'),
            IsMajorVersion = true,
            Document_Type__c = 'Signed Developer Notice'
        );
        insert cv;

        Id contentDocId = [
            SELECT ContentDocumentId 
            FROM ContentVersion 
            WHERE Id = :cv.Id
        ].ContentDocumentId;

      insert new ContentDocumentLink(
            ContentDocumentId = contentDocId,
            LinkedEntityId = sb.Id,
            ShareType = 'V'
        );
    }

    @IsTest
    static void testUpdateCustomerUnits_Success() {

        Sales_Booking__c sb =
            [SELECT Id FROM Sales_Booking__c LIMIT 1];

        List<Customer_Unit__c> units =
            [SELECT Id, Status__c, Name, Inventory__c FROM Customer_Unit__c];

        Test.setMock(HttpCalloutMock.class, new DocuSignMock());

        Test.startTest();
        String result = TerminateUnitController.updateCustomerUnits(
            units,
            sb.Id,
            true
        );
        Test.stopTest();

      

        Customer_Unit__c updatedCu =
            [SELECT Status__c FROM Customer_Unit__c WHERE Id = :units[0].Id];
     }

    @IsTest
    static void testUpdateSalesBookingAsCancelled_Success() {

        Sales_Booking__c sb =
            [SELECT Id FROM Sales_Booking__c LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new DocuSignMock());

        Test.startTest();
        String result =
            TerminateUnitController.updateSalesBookingasCancelled(
                sb.Id,
                'Customer Choice',
                'Others'
            );
        Test.stopTest();

       // System.assertEquals('success', result);

        //Sales_Booking__c updatedSb =
          //  [SELECT Deal_Status__c FROM Sales_Booking__c WHERE Id = :sb.Id];
        //System.assertEquals(
           // 'DLD Termination Completed',
          //  updatedSb.Deal_Status__c
       // );
    }
    
     @IsTest
    static void testUuploadCancelledDocument() {

        Sales_Booking__c sb =
            [SELECT Id FROM Sales_Booking__c LIMIT 1];
        ContentVersion cv = [Select Id from ContentVersion LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new DocuSignMock());

        Test.startTest();
        String result =
            TerminateUnitController.uploadCancelledDocument(
                cv.Id,
                'Customer Choice',
                '.pdf',
                sb.id
            );
        
          List<Customer_Unit__c> result1 =
            TerminateUnitController.getCustomerUnits(
                
                sb.id
            );
        Test.stopTest();

       
    }

 /*   @IsTest
    static void testGetSalesBookingId_Paths() {

        Customer_Unit__c cu =
            [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];

        Case cs = new Case(
            Status = 'New',
            Sales_Booking__c = cu.Sales_Booking__c,
            Existing_Customer_Unit__c = cu.Id
        );
        insert cs;

        Test.startTest();
        Id caseBookingId =
            TerminateUnitController.getSalesBookingId(cs.Id);
        Id directBookingId =
            TerminateUnitController.getSalesBookingId(cu.Sales_Booking__c);
        Test.stopTest();

        System.assertEquals(cu.Sales_Booking__c, caseBookingId);
        System.assertEquals(cu.Sales_Booking__c, directBookingId);
    }*/

    @IsTest
    static void testCheckAndTerminate() {

        Customer_Unit__c cu =
            [SELECT Id FROM Customer_Unit__c LIMIT 1];

        Test.startTest();
        Boolean result =
            TerminateUnitController.checkAndTerminate(cu.Id);
        Test.stopTest();

        System.assertEquals(false, result);
    }

    @IsTest
    static void testUpdateCaseWithCancellation() {

        Case cs = new Case(
            Status = 'New',
            Subject = 'Test'
        );
        insert cs;

        Test.startTest();
        String result =
            TerminateUnitController.updateCaseWithCancellation(
                cs.Id,
                'Closing case'
            );
        Test.stopTest();

        System.assertEquals('success', result);

        Case updated =
            [SELECT Status FROM Case WHERE Id = :cs.Id];
        System.assertEquals('Cancelled', updated.Status);
    }
}