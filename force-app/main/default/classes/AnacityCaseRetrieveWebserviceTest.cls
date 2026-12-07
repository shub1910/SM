@IsTest
private class AnacityCaseRetrieveWebserviceTest {

    @TestSetup
    static void setupData() {

        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Currency__c = 'AED',
            Project_Code__c = 'TEST001'
        );
        insert testProject;
        
              // 1. Create Test Account
        Account acc = new Account(
            Name = 'Test Customer',
            Email_Address__c = 'test@gmail.com'
           
        );
        insert acc;
        
         Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = testProject.Id,
            Account__c = acc.Id,
            Deal_Status__c = 'Sold'
        );
        insert salesBooking; 
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Project__c = testProject.Id,
            Account__c = acc.Id,
            Status__c = 'Sold'
        );
        insert customerUnit;

        Id popRTId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('POP').getRecordTypeId();

        Case c = new Case(
            AccountId = acc.Id,
            RecordTypeId = popRTId,
            Status = 'Pending for Finance Approval',
            Source__c = 'Anacity',
            Remarks__c = 'Test Remarks',
            Subject = 'Test POP Case'
        );
        insert c;

        Task t = new Task(
            WhatId = c.Id,
            Subject = 'Review',
            Status = 'Open',
            Description = 'Finance review pending'
        );
        insert t;
        
       
        ContentVersion cv = new ContentVersion(
            Title = 'Receipt_Attachment',
            PathOnClient = 'receipt.txt',
            VersionData = Blob.valueOf('This is the content of the simple test file.')
        );
        insert cv;

        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;

        ContentDocumentLink cdl = new ContentDocumentLink(
            LinkedEntityId = c.Id,
            ContentDocumentId = conDocId,
            ShareType = 'V',
            Visibility = 'AllUsers' 
        );
        insert cdl;
    }

    private static void setupRestRequest(String body) {
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/samanaSFDC/caseretrieve';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueOf(body);

        RestResponse res = new RestResponse();

        RestContext.request = req;
        RestContext.response = res;
    }

    @IsTest
    static void testSuccessResponse() {
           Customer_Unit__c cu = [SELECT Id from Customer_Unit__c];
        setupRestRequest('{"email":"test@gmail.com","customerId":"'+cu.Id+'"}');

        Test.startTest();
        AnacityCaseRetrieveWebservice.AnacityApiResponse response =
            AnacityCaseRetrieveWebservice.getCaseDetails();
        Test.stopTest();

    }

    @IsTest
    static void testMissingCustomerId() {

        setupRestRequest('{}');

        Test.startTest();
        AnacityCaseRetrieveWebservice.AnacityApiResponse response =
            AnacityCaseRetrieveWebservice.getCaseDetails();
        Test.stopTest();

        System.assertEquals(false, response.success);
        System.assertEquals('INVALID_REQUEST', response.errorCode);
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void testAccountNotFound() {

        setupRestRequest('{"customerId":"INVALID"}');

        Test.startTest();
        AnacityCaseRetrieveWebservice.AnacityApiResponse response =
            AnacityCaseRetrieveWebservice.getCaseDetails();
        Test.stopTest();

        System.assertEquals(false, response.success);
        System.assertEquals('ACCOUNT_NOT_FOUND', response.errorCode);
        System.assertEquals(404, RestContext.response.statusCode);
    }

    @IsTest
    static void testNoAccountFound() {

        Account acc = new Account(
            Name = 'No Case Account',
          Email_Address__c = 'test@gmal.com'
        );
        insert acc;

        Customer_Unit__c cu = [SELECT Id from Customer_Unit__c];
        setupRestRequest('{"email":"test123@gmail.com","customerId":"'+cu.Id+'"}');

        Test.startTest();
        AnacityCaseRetrieveWebservice.AnacityApiResponse response = AnacityCaseRetrieveWebservice.getCaseDetails();
        Test.stopTest();

        System.assertEquals(false, response.success);
        System.assertEquals('ACCOUNT_NOT_FOUND', response.errorCode);
        System.assertEquals(404, RestContext.response.statusCode);
    }
}