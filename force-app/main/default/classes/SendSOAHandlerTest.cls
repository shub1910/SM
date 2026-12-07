@isTest 
public with sharing class SendSOAHandlerTest {
    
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
            Name = 'Test Project',
            Country__c = 'Saudi Arabia'
        );
        insert testProject;
        
        // Create Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = testProject.Id
        );
        insert sb;
        
        // Create Customer Unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No',
            Snags_Completed__c = true,
            Reminder1_Notice_Date__c = System.today()
        );
        insert testUnit;
        
        // Create Case
        Case caseRecord = new Case(
            Subject = 'Test Case',
            Existing_Customer_Unit__c = testUnit.Id
        );
        insert caseRecord;
        
        // Create test Invoice with minimal required fields
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Invoice_Category__c = 'Advance',
            Sales_Booking__c = sb.Id
        );
        insert testInvoice;
    }
    
    @isTest
    public static void testGenerateInvoiceAndEmailPDF(){
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        SendSOAHandler.generateInvoiceAndEmailPDF(caseRec.Id);
        Test.stopTest();
    }
    
    @isTest
    public static void testGenerateAndEmailPDF(){
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        SendSOAHandler.generateAndEmailPDF(caseRec.Id);
        Test.stopTest();
    }
    
    @isTest
    public static void testGenerateInvoiceWithCustomOWEA(){
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        try {
            SendSOAHandler.generateInvoiceAndEmailPDFWithOWEA(caseRec.Id, 'Test OWEA');
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testGenerateSOAWithCustomOWEA(){
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        try {
            SendSOAHandler.generateAndEmailPDFWithOWEA(caseRec.Id, 'Test OWEA');
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testGetAvailableOrgWideEmailAddresses(){
        Test.startTest();
        SendSOAHandler.getAvailableOrgWideEmailAddresses();
        Test.stopTest();
    }
    
    @isTest
    public static void testValidateEmailConfiguration(){
        Test.startTest();
        SendSOAHandler.validateEmailConfiguration('Test OWEA');
        Test.stopTest();
    }
    
    @isTest
    public static void testSendBulkInvoiceEmails(){
        List<Case> cases = [SELECT Id FROM Case];
        List<Id> recordIds = new List<Id>();
        for(Case c : cases) {
            recordIds.add(c.Id);
        }
        
        Test.startTest();
        try {
            SendSOAHandler.sendBulkInvoiceEmailsWithOWEA(recordIds, 'Test OWEA');
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testSendBulkSOAEmails(){
        List<Case> cases = [SELECT Id FROM Case];
        List<Id> recordIds = new List<Id>();
        for(Case c : cases) {
            recordIds.add(c.Id);
        }
        
        Test.startTest();
        try {
            SendSOAHandler.sendBulkSOAEmailsWithOWEA(recordIds, 'Test OWEA');
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testSendEmailWithValidationInvoice(){
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        try {
            SendSOAHandler.sendEmailWithValidation(caseRec.Id, 'Invoice', 'Test OWEA');
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testSendEmailWithValidationSOA(){
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        try {
            SendSOAHandler.sendEmailWithValidation(caseRec.Id, 'SOA', 'Test OWEA');
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testGetDefaultOrgWideEmailAddress(){
        Test.startTest();
        SendSOAHandler.getDefaultOrgWideEmailAddress();
        Test.stopTest();
    }
    
    @isTest
    public static void testEmptyRecordIdsList(){
        Test.startTest();
        try {
            SendSOAHandler.sendBulkInvoiceEmailsWithOWEA(new List<Id>(), 'Test OWEA');
        } catch (Exception e) {
            // Expected exception for empty list
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testNullRecordIdsList(){
        Test.startTest();
        try {
            SendSOAHandler.sendBulkSOAEmailsWithOWEA(null, 'Test OWEA');
        } catch (Exception e) {
            // Expected exception for null list
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testInvalidEmailType(){
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        try {
            SendSOAHandler.sendEmailWithValidation(caseRec.Id, 'InvalidType', 'Test OWEA');
        } catch (Exception e) {
            // Expected exception for invalid email type
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testBlankEmailType(){
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        try {
            SendSOAHandler.sendEmailWithValidation(caseRec.Id, '', 'Test OWEA');
        } catch (Exception e) {
            // Expected exception for blank email type
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testNullOWEAName(){
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        try {
            SendSOAHandler.generateInvoiceAndEmailPDFWithOWEA(caseRec.Id, null);
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testBlankOWEAName(){
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        try {
            SendSOAHandler.generateAndEmailPDFWithOWEA(caseRec.Id, '');
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testCaseWithoutEmail(){
        // Create account without email
        Account testAccountNoEmail = new Account(
            Name = 'Test Account No Email'
        );
        insert testAccountNoEmail;
        
        Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
        
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = testProject.Id
        );
        insert sb;
        
        Customer_Unit__c testUnitNoEmail = new Customer_Unit__c(
            Name = 'Test Unit No Email',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id,
            Account__c = testAccountNoEmail.Id
        );
        insert testUnitNoEmail;
        
        Case caseRecordNoEmail = new Case(
            Subject = 'Test Case No Email',
            Existing_Customer_Unit__c = testUnitNoEmail.Id
        );
        insert caseRecordNoEmail;
        
        Test.startTest();
        try {
            SendSOAHandler.generateInvoiceAndEmailPDF(caseRecordNoEmail.Id);
            SendSOAHandler.generateAndEmailPDF(caseRecordNoEmail.Id);
        } catch (Exception e) {
            // Expected exceptions for missing email
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testPrivateHelperMethods(){
        // Test coverage for private methods through reflection of public methods
        Test.startTest();
        try {
            // This will exercise the private getOrganizationWideEmailAddress method
            SendSOAHandler.validateEmailConfiguration('');
            SendSOAHandler.validateEmailConfiguration(null);
        } catch (Exception e) {
            // Expected exceptions
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testEmailBodyBuilding(){
        // Create a case with null account name to test fallback logic
        Project__c testProject = new Project__c(
            Name = 'Test Project 2',
            Country__c = 'United Arab Emirates'
        );
        insert testProject;
        
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = testProject.Id
        );
        insert sb;
        
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit 2',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id
        );
        insert testUnit;
        
        Case caseRecord = new Case(
            Subject = 'Test Case 2',
            Existing_Customer_Unit__c = testUnit.Id
        );
        insert caseRecord;
        
        Test.startTest();
        try {
            SendSOAHandler.generateInvoiceAndEmailPDF(caseRecord.Id);
            SendSOAHandler.generateAndEmailPDF(caseRecord.Id);
        } catch (Exception e) {
            // Expected exceptions for missing email
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testMultipleCasesForBulk(){
        // Create additional test data for bulk operations
        Account testAccount2 = new Account(
            Name = 'Test Account 2',
            Email_Address__c = 'test2@example.com'
        );
        insert testAccount2;
        
        Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
        
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = testProject.Id
        );
        insert sb;
        
        Customer_Unit__c testUnit2 = new Customer_Unit__c(
            Name = 'Test Unit 2',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id,
            Account__c = testAccount2.Id
        );
        insert testUnit2;
        
        Case caseRecord2 = new Case(
            Subject = 'Test Case 2',
            Existing_Customer_Unit__c = testUnit2.Id
        );
        insert caseRecord2;
        
        List<Id> recordIds = new List<Id>();
        for(Case c : [SELECT Id FROM Case]) {
            recordIds.add(c.Id);
        }
        
        Test.startTest();
        try {
            SendSOAHandler.sendBulkInvoiceEmailsWithOWEA(recordIds, 'Test OWEA');
            SendSOAHandler.sendBulkSOAEmailsWithOWEA(recordIds, 'Test OWEA');
            SendSOAHandler.sendBulkInvoiceEmailsWithOWEA(recordIds, null);
            SendSOAHandler.sendBulkSOAEmailsWithOWEA(recordIds, '');
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testInvoiceStatusScenarios(){
        // Create invoices with different statuses to test filtering logic
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        Invoice__c testInvoice2 = new Invoice__c(
            Customer_Unit__c = cu.Id,
            Invoice_Category__c = 'Proforma',
            Sales_Booking__c = sb.Id
        );
        
        Invoice__c testInvoice3 = new Invoice__c(
            Customer_Unit__c = cu.Id,
            Invoice_Category__c = 'Actual',
            Sales_Booking__c = sb.Id
        );
        
        insert new List<Invoice__c>{testInvoice2, testInvoice3};
        
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        try {
            SendSOAHandler.generateInvoiceAndEmailPDF(caseRec.Id);
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testErrorScenarios(){
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        try {
            // Test various error scenarios
            SendSOAHandler.sendEmailWithValidation(null, 'Invoice', 'Test OWEA');
            SendSOAHandler.sendEmailWithValidation(caseRec.Id, 'InvalidType', 'Test OWEA');
            SendSOAHandler.sendEmailWithValidation(caseRec.Id, null, 'Test OWEA');
        } catch (Exception e) {
            // Expected exceptions
        }
        Test.stopTest();
    }
    
    @isTest
    public static void testDefaultOWEAFallbacks(){
        Case caseRec = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        try {
            // Test default OWEA fallback logic
            SendSOAHandler.generateInvoiceAndEmailPDFWithOWEA(caseRec.Id, '');
            SendSOAHandler.generateAndEmailPDFWithOWEA(caseRec.Id, null);
            SendSOAHandler.getDefaultOrgWideEmailAddress();
        } catch (Exception e) {
            // Handle expected exceptions
        }
        Test.stopTest();
    }
}