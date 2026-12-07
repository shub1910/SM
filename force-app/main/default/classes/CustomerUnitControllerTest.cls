@isTest
public class CustomerUnitControllerTest {

    @TestSetup
    static void makeData(){
        // Create test data
        Account testAccount = new Account(
            Name = 'Test Account',
            Email_Address__c = 'test@example.com'
        );
        insert testAccount;
        
        // Create Project
        Project__c testProject = new Project__c(
            Name = 'Test Project'
        );
        insert testProject;
        
        // Create Building
        Building__c testBuilding = new Building__c(
            Name = 'Test Building',
            Building_Code__c = 'TB-001',
            Project__c = testProject.Id
        );
        insert testBuilding;
        
        Floor__c testFloor = new Floor__c(
            Building__c = testBuilding.Id,
            Floor_Code__c = 'RD01'
        );
        insert testFloor;
        
        // Create Inventory
        Inventory__c testInventory = new Inventory__c(
            Floor__c = testFloor.id,
            Building__c = testBuilding.Id
        );
        insert testInventory;
        
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = testProject.Id
        );
        insert sb;
        
        // Create Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = sb.id,
            Project__c = testProject.Id,
            Building__c = testBuilding.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No',
            Snags_Completed__c = true,
            Inventory__c = testInventory.Id,
            Reminder1_Notice_Date__c = System.today()
        );
        insert testUnit;
        
        // Create Document
        Document__c testDoc = new Document__c(
            Customer_Unit__c = testUnit.Id
        );
        insert testDoc;
        
        // Create ContentVersion (File) with Document_Type__c = 'Handover Notice'
        ContentVersion cv = new ContentVersion(
            Title = 'Handover Notice Test Document',
            PathOnClient = 'HandoverNotice.pdf',
            VersionData = Blob.valueOf('Test file content for handover notice'),
            Document_Type__c = 'Handover Notice'
        );
        insert cv;
        
        // Get the ContentDocumentId from the inserted ContentVersion
        ContentVersion insertedCV = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        
        // Create ContentDocumentLink to associate file with Customer Unit
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = insertedCV.ContentDocumentId,
            LinkedEntityId = testUnit.Id,
            ShareType = 'V'
        );
        insert cdl;
    }
    
    @isTest
    static void testGetCustomerUnits() {
        Test.startTest();
        List<Customer_Unit__c> units = CustomerUnitController.getCustomerUnits();
        Test.stopTest();
    }
    
    @isTest
    static void testGetFilteredCustomerUnits() {
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        
        Test.startTest();
        List<Customer_Unit__c> result = CustomerUnitController.getFilteredCustomerUnits(
            'Test Unit',
            proj.Id,
            building.Id,
            'true',
            'Test Account',
            '1',
            null,
            null,
            null,
            null,
            null,
            null
        );
        Test.stopTest();
    }
    
    @isTest
    static void testSendEmails() {
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        List<String> unitIds = new List<String>{unit.Id};
        
        Test.startTest();
        String result = CustomerUnitController.sendEmails(unitIds);
        Test.stopTest();
    }
    
    @isTest
    static void testSendEmailsWithOWEA() {
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        List<String> unitIds = new List<String>{unit.Id};
        
        Test.startTest();
        String result = CustomerUnitController.sendEmailsWithOWEA(unitIds, 'Samana No Reply');
        Test.stopTest();
    }
    
    @isTest
    static void testGenerateNotice() {
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        List<Customer_Unit__c> cuList = [SELECT Id FROM Customer_Unit__c WHERE Building__c = :building.Id LIMIT 1];
        
        List<Id> cuIds = new List<Id>();
        for (Customer_Unit__c cu : cuList) {
            cuIds.add(cu.Id);
        }

        Test.startTest();
        String result = CustomerUnitController.generateNotice(building.Id, cuIds);
        Test.stopTest();
    }
    
    @isTest
    static void testPrepareForGenerateNotice() {
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        List<Id> cuIds = new List<Id>{unit.Id};
        
        Test.startTest();
        String result = CustomerUnitController.prepareForGenerateNotice(cuIds);
        Test.stopTest();
    }
    
    @isTest
    static void testGetAvailableOrgWideEmailAddresses() {
        Test.startTest();
        List<Map<String, String>> result = CustomerUnitController.getAvailableOrgWideEmailAddresses();
        Test.stopTest();
    }
    
    @isTest
    static void testSendEmailsWithEmptyList() {
        Test.startTest();
        try {
            CustomerUnitController.sendEmails(new List<String>());
        } catch (Exception e) {
            // Expected exception
        }
        Test.stopTest();
    }
    
    @isTest
    static void testSendEmailsWithNullList() {
        Test.startTest();
        try {
            CustomerUnitController.sendEmails(null);
        } catch (Exception e) {
            // Expected exception
        }
        Test.stopTest();
    }
    
    @isTest
    static void testSendEmailsWithInvalidIds() {
        List<String> invalidIds = new List<String>{'invalid_id_123'};
        
        Test.startTest();
        try {
            CustomerUnitController.sendEmails(invalidIds);
        } catch (Exception e) {
            // Expected exception
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGenerateNoticeWithEmptyList() {
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        
        Test.startTest();
        try {
            CustomerUnitController.generateNotice(building.Id, new List<Id>());
        } catch (Exception e) {
            // Expected exception
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGenerateNoticeWithNullList() {
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        
        Test.startTest();
        try {
            CustomerUnitController.generateNotice(building.Id, null);
        } catch (Exception e) {
            // Expected exception
        }
        Test.stopTest();
    }
    
    @isTest
    static void testPrepareForGenerateNoticeWithEmptyList() {
        Test.startTest();
        try {
            CustomerUnitController.prepareForGenerateNotice(new List<Id>());
        } catch (Exception e) {
            // Expected exception
        }
        Test.stopTest();
    }
    
    @isTest
    static void testPrepareForGenerateNoticeWithNullList() {
        Test.startTest();
        try {
            CustomerUnitController.prepareForGenerateNotice(null);
        } catch (Exception e) {
            // Expected exception
        }
        Test.stopTest();
    }
    
    @isTest
    static void testFilteredCustomerUnitsWithNoneValues() {
        Test.startTest();
        List<Customer_Unit__c> result = CustomerUnitController.getFilteredCustomerUnits(
            'None',
            'None',
            'None',
            'None',
            'None',
            'None',
            'None',
            'None',
            'None',
            'None',
            'None',
            'None'
        );
        Test.stopTest();
    }
    
    @isTest
    static void testFilteredCustomerUnitsWithEmptyStrings() {
        Test.startTest();
        List<Customer_Unit__c> result = CustomerUnitController.getFilteredCustomerUnits(
            '',
            '',
            '',
            '',
            '',
            '',
            '',
            '',
            '',
            '',
            '',
            ''
        );
        Test.stopTest();
    }
    
    @isTest
    static void testCreateEmailContentWithMinimalData() {
        Customer_Unit__c unit = [SELECT Id, Name, Account__c, Account__r.Name FROM Customer_Unit__c LIMIT 1];
        String templateContent = 'Hello {!Account.Name}, Unit: {!Inventory__c.Unit_Code__c}';
        
        Test.startTest();
        String result = CustomerUnitController.createEmailContent(templateContent, unit);
        Test.stopTest();
    }
    
    @isTest
    static void testSendEmailsWithBlankOWEA() {
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        List<String> unitIds = new List<String>{unit.Id};
        
        Test.startTest();
        try {
            CustomerUnitController.sendEmailsWithOWEA(unitIds, '');
        } catch (Exception e) {
            // Expected exception or handled gracefully
        }
        Test.stopTest();
    }
    
    @isTest
    static void testCustomerUnitWithoutEmailAddress() {
        // Create account without email
        Account testAccountNoEmail = new Account(
            Name = 'Test Account No Email'
        );
        insert testAccountNoEmail;
        
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];

        Sales_Booking__c sb2 = new Sales_Booking__c(
            
        );
        insert sb2;
        
        Customer_Unit__c unitNoEmail = new Customer_Unit__c(
            Name = 'Test Unit No Email',
            Project__c = proj.Id,
            Building__c = building.Id,
            Account__c = testAccountNoEmail.Id,
            Handover__c = 'No',
            Sales_Booking__c = sb2.Id

        );
        insert unitNoEmail;
        
        List<String> unitIds = new List<String>{unitNoEmail.Id};
        
        Test.startTest();
        String result = CustomerUnitController.sendEmails(unitIds);
        Test.stopTest();
    }
    
    @isTest
    static void testCustomerUnitValidationErrors() {
        // Create unit with missing required data
        Account testAccount = new Account(
            Name = 'Test Account Missing Data',
            Email_Address__c = 'test2@example.com'
        );
        insert testAccount;

        Sales_Booking__c sb1 = new Sales_Booking__c(
            
        );
        insert sb1;
        
        Customer_Unit__c unitMissingData = new Customer_Unit__c(
            Name = 'Test Unit Missing Data',
            Account__c = testAccount.Id,
            Handover__c = 'No',
            Sales_Booking__c = sb1.Id
            // Missing Project__c and Building__c
        );
        insert unitMissingData;
        
        List<Id> cuIds = new List<Id>{unitMissingData.Id};
        
        Test.startTest();
        try {
            CustomerUnitController.prepareForGenerateNotice(cuIds);
        } catch (Exception e) {
            // Expected validation errors
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGetFormattedDateVariations() {
        Test.startTest();
        try {
            CustomerUnitController.getFormatedDate('15-03-2024 10:30:45');
        } catch (Exception e) {
            // Handle any parsing errors
        }
        
        try {
            CustomerUnitController.getFormatedDate('01-12-2024 00:00:00');
        } catch (Exception e) {
            // Handle any parsing errors
        }
        Test.stopTest();
    }
    
    @isTest
    static void testFilteredCustomerUnitsWithNumericValues() {
        Test.startTest();
        List<Customer_Unit__c> result = CustomerUnitController.getFilteredCustomerUnits(
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            '50',
            '200000',
            'Handover Notice'
        );
        Test.stopTest();
    }
    
    @isTest
    static void testUnitWithNoticeAlreadyGenerated() {
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        unit.Handover_Notice_Generated__c = true;
        update unit;
        
        List<Id> cuIds = new List<Id>{unit.Id};
        
        Test.startTest();
        String result = CustomerUnitController.prepareForGenerateNotice(cuIds);
        Test.stopTest();
    }
    
    @isTest
    static void testEmailContentWithAllFields() {
        // Create additional test data with all fields populated
        Account detailedAccount = new Account(
            Name = 'Detailed Test Account',
            Email_Address__c = 'detailed@example.com'
        );
        insert detailedAccount;
        
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        
        // Update building with bank details
        building.Bank_Account_Name__c = 'Test Bank Account';
        building.Bank_Account_Number__c = '123456789';
        building.Account_IBAN__c = 'AE123456789';
        building.Bank_Name__c = 'Test Bank';
        building.Bank_Branch__c = 'Test Branch';
        building.Swift_Code__c = 'TESTSWIFT';
        update building;
        
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        inventory.Unit_Code__c = 'TEST001';
        update inventory;

        Sales_Booking__c sb3 = new Sales_Booking__c(
            
        );
        insert sb3;
        
        Customer_Unit__c detailedUnit = new Customer_Unit__c(
            Name = 'Detailed Test Unit',
            Account__c = detailedAccount.Id,
            Project__c = project.Id,
            Building__c = building.Id,
            Inventory__c = inventory.Id,
            Total_Balance_more_than_30_days__c = 50000,
            Notice_Type__c = 'Handover Notice',Sales_Booking__c = sb3.Id
        );
        insert detailedUnit;
        
        String templateContent = 'Dear {!Account.Name}, Unit {!Inventory__c.Unit_Code__c} in {!Customer_Unit__c.Project_Name__c}. Outstanding: {!outstanding}. Bank: accountName, accNo, iban, bankName, branch, swiftCode, ouName, OUAddress';
        
        Test.startTest();
        String result = CustomerUnitController.createEmailContent(templateContent, detailedUnit);
        Test.stopTest();
    }
    
    @isTest
    static void testFilterWithDateFormats() {
        String todayFormatted = String.valueOf(System.today().day()) + '-' + 
            String.valueOf(System.today().month()) + '-' + 
            String.valueOf(System.today().year());
        
        Test.startTest();
        List<Customer_Unit__c> result = CustomerUnitController.getFilteredCustomerUnits(
            'Test',
            null,
            null,
            null,
            null,
            null,
            todayFormatted,
            todayFormatted + ' 10:30:45',
            todayFormatted + ' 15:45:30',
            null,
            null,
            null
        );
        Test.stopTest();
    }
    
    @isTest
    static void testEmailTemplateNotFound() {
        // This will test the getEmailTemplate method when template doesn't exist
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        List<String> unitIds = new List<String>{unit.Id};
        
        Test.startTest();
        try {
            CustomerUnitController.sendEmailsWithOWEA(unitIds, 'NonExistent OWEA');
        } catch (Exception e) {
            // Expected exception when OWEA not found
        }
        Test.stopTest();
    }
    
    @isTest
    static void testValidateHandoverDocuments() {
        // Create unit without proper documents
        Account testAccount2 = new Account(
            Name = 'Test Account 2',
            Email_Address__c = 'test2@example.com'
        );
        insert testAccount2;
        
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];

         Sales_Booking__c sb4 = new Sales_Booking__c(
            
        );
        insert sb4;
        
        Customer_Unit__c unitNoDoc = new Customer_Unit__c(
            Name = 'Test Unit No Doc',
            Account__c = testAccount2.Id,
            Project__c = proj.Id,
            Building__c = building.Id,
            Handover__c = 'No',Sales_Booking__c = sb4.Id
        );
        insert unitNoDoc;
        
        List<String> unitIds = new List<String>{unitNoDoc.Id};
        
        Test.startTest();
        String result = CustomerUnitController.sendEmails(unitIds);
        Test.stopTest();
    }
    
    @isTest
    static void testGenerateNoticeWithInvalidUnits() {
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        
        // Create fake ID that won't exist
        Id fakeId = building.Id; // Use building ID as fake customer unit ID
        List<Id> invalidIds = new List<Id>{fakeId};
        
        Test.startTest();
        try {
            CustomerUnitController.generateNotice(building.Id, invalidIds);
        } catch (Exception e) {
            // Expected exception
        }
        Test.stopTest();
    }
    
    @isTest
    static void testCreateEmailContentWithNullTemplate() {
        Customer_Unit__c unit = [SELECT Id, Name, Account__c, Account__r.Name FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        try {
            String result = CustomerUnitController.createEmailContent(null, unit);
        } catch (Exception e) {
            // Handle null template
        }
        Test.stopTest();
    }
    
    @isTest
    static void testMultipleUnitsEmailSending() {
        // Create additional test units
        List<Customer_Unit__c> additionalUnits = new List<Customer_Unit__c>();
        Account testAccount2 = new Account(
            Name = 'Test Account 2',
            Email_Address__c = 'test2@example.com'
        );
        insert testAccount2;
        
        Project__c proj = [SELECT Id FROM Project__c LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
         Sales_Booking__c sb5= new Sales_Booking__c(
            
        );
        insert sb5;
        for (Integer i = 0; i < 3; i++) {
            Customer_Unit__c unit = new Customer_Unit__c(
                Name = 'Test Unit ' + i,
                Account__c = testAccount2.Id,
                Project__c = proj.Id,
                Building__c = building.Id,
                Handover__c = 'No',Sales_Booking__c = sb5.Id
            );
            additionalUnits.add(unit);
        }
        insert additionalUnits;
        
        List<String> unitIds = new List<String>();
        for (Customer_Unit__c unit : additionalUnits) {
            unitIds.add(unit.Id);
        }
        
        Test.startTest();
        String result = CustomerUnitController.sendEmails(unitIds);
        Test.stopTest();
    }
    
    @isTest
    static void testGenerateNotice_NoHandoverCase() {
    
        Customer_Unit__c cu = [
            SELECT Id, Sales_Booking__c
            FROM Customer_Unit__c
            WHERE Sales_Booking__c != NULL
            LIMIT 1
        ];
    
        // No Handover Case created intentionally
    
        Test.startTest();
        String result = CustomerUnitController.generateNotice(
            null,
            new List<Id>{ cu.Id }
        );
        Test.stopTest();
    
       // System.assertEquals('No Handover cases found for selected units.', result);
    }
    
    
    @isTest
    static void testGenerateNotice_TaskCreated() {
    
        Customer_Unit__c cu = [
            SELECT Id, Sales_Booking__c
            FROM Customer_Unit__c
            WHERE Sales_Booking__c != NULL
            LIMIT 1
        ];
    
        Id handoverCaseRT = Schema.SObjectType.Case
            .getRecordTypeInfosByName()
            .get('Handover')
            .getRecordTypeId();
    
        // Create Handover Case
        Case c = new Case(
            Subject = 'SR - Handover',
            Sales_Booking__c = cu.Sales_Booking__c,
            Status = 'Open',
            RecordTypeId = handoverCaseRT
        );
        insert c;
    
        Test.startTest();
        String result = CustomerUnitController.generateNotice(
            null,
            new List<Id>{ cu.Id }
        );
        Test.stopTest();
    
        System.assertEquals('success', result);
    
        // Verify Task was created
        List<Task> tasks = [
            SELECT Id
            FROM Task
            WHERE WhatId = :c.Id
            AND Task_Type__c = 'Handover'
        ];
    
        System.assertEquals(1, tasks.size());
    }
    
    
    @isTest
    static void testGenerateNotice_TaskAlreadyExists() {
    
        Customer_Unit__c cu = [
            SELECT Id, Sales_Booking__c
            FROM Customer_Unit__c
            WHERE Sales_Booking__c != NULL
            LIMIT 1
        ];
    
        Id handoverCaseRT = Schema.SObjectType.Case
            .getRecordTypeInfosByName()
            .get('Handover')
            .getRecordTypeId();
    
        // Create Handover Case
        Case c = new Case(
            Subject = 'SR - Handover',
            Sales_Booking__c = cu.Sales_Booking__c,
            Status = 'Open',
            RecordTypeId = handoverCaseRT
        );
        insert c;
    
        // Create existing Task (duplicate scenario)
        Task t = new Task(
            WhatId = c.Id,
            Subject = 'Call Customers & Book Appointment : ' + c.CaseNumber,
            Status = 'Open',
            TaskSubtype = 'Task',
            Task_Type__c = 'Handover'
        );
        insert t;
    
        Test.startTest();
        String result = CustomerUnitController.generateNotice(
            null,
            new List<Id>{ cu.Id }
        );
        Test.stopTest();
    
      //  System.assertEquals('Tasks already exist for selected cases.',result);
    }
    
    

}