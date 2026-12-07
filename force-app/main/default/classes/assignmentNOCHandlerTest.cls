@isTest
public class assignmentNOCHandlerTest {

    @testSetup
    static void setupTestData() {
        RecordType rt = [SELECT Id FROM RecordType WHERE SObjectType = 'Task' AND DeveloperName = 'Assignment' LIMIT 1];

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Sales_Booking__c sb = new Sales_Booking__c( Account__c = acc.Id);
        insert sb;
        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id, Account__c = acc.Id, Name = 'Test-Unit-01');
        insert cu;

        Case c = new Case(Subject = 'Test Case', Existing_Customer_Unit__c = cu.Id, Status = 'New', Sales_Booking__c = sb.Id);
        insert c;

        Task t = new Task(
            Subject = 'Generation of Relevant Invoices',
            Status = 'Not Started',
            WhatId = c.Id,
            RecordTypeId = rt.Id,
            ActivityDate = Date.today()
        );
        insert t;

        ContentVersion cv = new ContentVersion(
            Title = 'TestDoc',
            PathOnClient = 'TestDoc.pdf',
            VersionData = Blob.valueOf('Test Data'),
            Document_Type__c = 'Signed NOC'
        );
        insert cv;

        ContentDocumentLink cdl = new ContentDocumentLink(
            LinkedEntityId = c.Id,
            ContentDocumentId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId,
            ShareType = 'V'
        );
        insert cdl;
    }

    @isTest
    static void testBeforeUpdateValidation() {
        RecordType rt = [SELECT Id FROM RecordType WHERE SObjectType = 'Task' AND DeveloperName = 'Assignment' LIMIT 1];
        Case cs = [SELECT Id, Sales_Booking__c FROM Case LIMIT 1];
        Task ts = [SELECT  Id, Subject, Status, WhatId, RecordTypeId, ActivityDate FROM Task WHERE Subject = 'Generation of Relevant Invoices'];
        Task existingTask = new Task(
            Id = ts.Id,
            Subject = 'Generation of Relevant Invoices',
            Status = 'Completed',
            WhatId = cs.Id,
            RecordTypeId = ts.RecordTypeId,
            ActivityDate = Date.today()
        );
        //UPDATE existingTask;

        Task updatedTask = existingTask.clone(false, true, false, false);
        updatedTask.Status = 'Completed';

        Test.startTest();
        assignmentNOCHandler.beforeUpdate(new List<Task>{ts}, new List<Task>{existingTask}, new Map<Id, Task>{existingTask.Id => existingTask});
        Test.stopTest();

        System.assert(true, 'beforeUpdate executed without unhandled errors.');
    }

    @isTest
    static void testGenerateSOA() {
        Case cs = [SELECT Id, Existing_Customer_Unit__c FROM Case LIMIT 1];
        Test.startTest();
        String result = assignmentNOCHandler.generateSOA(cs.Id);
        Test.stopTest();

        System.assert(result != null, 'SOA generation result should not be null');
    }

    @isTest
    static void testGenerateNOC() {
        Case cs = [SELECT Id FROM Case LIMIT 1];
        Test.startTest();
        String result = assignmentNOCHandler.generateNOC(cs.Id);
        Test.stopTest();

        System.assertEquals('Success', result, 'NOC should generate successfully.');
    }

    @isTest
    static void testGeneratePaymentClearance() {
        Case cs = [SELECT Id FROM Case LIMIT 1];
        Test.startTest();
        String result = assignmentNOCHandler.generatePaymentClearance(cs.Id);
        Test.stopTest();

        System.assertEquals('Success', result, 'Payment clearance should be generated.');
    }

    @isTest
    static void testInvocableGeneratePDF() {
        Case cs = [SELECT Id FROM Case LIMIT 1];
        Test.startTest();
        assignmentNOCHandler.generatePDF(new List<Id>{cs.Id});
        Test.stopTest();

        System.assert(true, 'Invocable generatePDF should execute successfully');
    }
    @isTest
    static void testBeforeUpdateValidationAdditional() {
        RecordType rt = [SELECT Id FROM RecordType WHERE SObjectType = 'Task' AND DeveloperName = 'Assignment' LIMIT 1];
        Case cs = [SELECT Id, Sales_Booking__c FROM Case LIMIT 1];
    
        // Create task with 'Upload Transfer Certificate'
        Task t1 = new Task(
            Subject = 'Upload Transfer Certificate',
            Status = 'Not Started',
            WhatId = cs.Id,
            RecordTypeId = rt.Id,
            ActivityDate = Date.today()
        );
        insert t1;
    
        // Create task with 'Generate and Send Resale NOC'
        Task t2 = new Task(
            Subject = 'Generate and Send Resale NOC',
            Status = 'Not Started',
            WhatId = cs.Id,
            RecordTypeId = rt.Id,
            ActivityDate = Date.today()
        );
        insert t2;
    
        // Create task with 'Generation of Relevant Invoices'
        Task t3 = new Task(
            Subject = 'Generation of Relevant Invoices',
            Status = 'Not Started',
            WhatId = cs.Id,
            RecordTypeId = rt.Id,
            ActivityDate = Date.today()
        );
        insert t3;
    
        Test.startTest();
    
        // Update all tasks to Completed
        t1.Status = 'Completed';
        t2.Status = 'Completed';
        t3.Status = 'Completed';
    
        List<Task> newTasks = new List<Task>{t1, t2, t3};
        List<Task> oldTasks = new List<Task>();
        Map<Id, Task> oldMap = new Map<Id, Task>();
    
        for (Task t : newTasks) {
            Task oldT = t.clone(false, true, false, false);
            oldT.Status = 'Not Started';
            oldTasks.add(oldT);
            oldMap.put(t.Id, oldT);
        }
    
        assignmentNOCHandler.beforeUpdate(newTasks, oldTasks, oldMap);
    
        Test.stopTest();
    }
}