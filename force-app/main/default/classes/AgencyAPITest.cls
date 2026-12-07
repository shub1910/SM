@IsTest
private class AgencyAPITest {

    static Agency__c setupAgency() {
        Agency__c ag = new Agency__c(
            Name = 'Test Agency',
            Role__c = 'Agent',
            Company_Email__c = 'agency@test.com',
            Trade_License_Number__c = 'TL12345'
        );
        insert ag;
        return ag;
    }
    
    static void setGetContext(String endpoint, Map<String, String> params) {
        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = endpoint;
        req.addHeader('Content-Type', 'application/json');
        if (params != null) req.params.putAll(params);
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    static void setPostContext(String endpoint, Object body, Map<String, String> params) {
        RestRequest req = new RestRequest();
        req.httpMethod = 'POST';
        req.requestURI = endpoint;
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueOf(JSON.serialize(body));
        if (params != null) req.params.putAll(params);
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }
    
    @IsTest
    static void testHandleGetRequests_Agency() {
        Agency__c ag = setupAgency();

        setGetContext('/services/apexrest/api/AgencyAPI/Agency',
            new Map<String, String>{'page' => '1', 'limit' => '2', 'email' => ag.Company_Email__c});

        Test.startTest();
        AgencyAPI.handleGetRequests();
        Test.stopTest();

        System.assertNotEquals(null, RestContext.response.responseBody, 'Should return JSON');
    }

    @IsTest
    static void testHandleGetRequests_InvalidEndpoint() {
        setGetContext('/services/apexrest/api/AgencyAPI/InvalidPath', null);

        Test.startTest();
        AgencyAPI.handleGetRequests();
        Test.stopTest();

        System.assert(RestContext.response.responseBody.toString().contains('Invalid endpoint'));
    }

    @IsTest
    static void testGetAgencyBankDetails() {
        Agency__c ag = setupAgency();

        setGetContext('/services/apexrest/api/AgencyAPI/AgencyBankInfo',
            new Map<String, String>{'email' => ag.Company_Email__c});

        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getAgencyBankDetails();
        Test.stopTest();

        System.assertNotEquals(null, res, 'Response should not be null');
    }

    @IsTest
    static void testGetAgencyDocuments_NoDocs() {
        Agency__c ag = setupAgency();

        setGetContext('/services/apexrest/api/AgencyAPI/AgencyDocuments',
            new Map<String, String>{'email' => ag.Company_Email__c});

        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getAgencyDocuments();
        Test.stopTest();

        System.assert(res.isSuccess, 'Should not fail if no documents exist');
    }
    
    @IsTest
    static void testGetAgencyDocuments() {
        Agency__c ag = setupAgency();
        ContentVersion cv = new ContentVersion(
            Title = 'Ntx_SPA_Test',
            PathOnClient = 'Ntx_SPA_Test.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true,
            Document_Type__c = 'Generated SPA',
            isGeneratedByNintex__c = true
        );
        insert cv;
        
        // Create ContentDocumentLink
        cv = [SELECT ContentDocumentId,Document_Type__c,isGeneratedByNintex__c FROM ContentVersion WHERE Id = :cv.Id];
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = cv.ContentDocumentId,
            LinkedEntityId = ag.Id,
            ShareType = 'V'
        );
        insert cdl;

        setGetContext('/services/apexrest/api/AgencyAPI/AgencyDocuments',
            new Map<String, String>{'email' => ag.Company_Email__c});

        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getAgencyDocuments();
        Test.stopTest();

        System.assert(res.isSuccess, 'Should not fail if no documents exist');
    }

    @IsTest
    static void testGetAgencyEmployee_NoFilter() {
        Agency__c agency = new Agency__c(
            Name = 'Test Agency',
            Trade_License_Number__c = 'TL123456',
            Bank_Name__c = 'Test Bank',
            Bank_Account_Number__c = '1234567890',
            Company_Email__c = 'test@test.com',
            Company_Phone__c = '1234567890',
            Status__c = 'Active',
            Passport_Number__c = '5648548489'
        );
        insert agency;
        
        Agency_Employee__c employee = new Agency_Employee__c(
            First_Name__c = 'Test',
            Last_Name__c = 'Employee',
            Agent__c = agency.Id,
            Signatory_Email__c = 'test@test.com',
            Signatory_RERA_Number__c = 'RERA123'
        );
        insert employee;
        
        setGetContext('/services/apexrest/api/AgencyAPI/AgencyEmployee', null);

        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getAgencyEmployee();
        Test.stopTest();

        System.assert(res != null, 'Should execute without error');
    }

    @IsTest
    static void testHandlePostRequests_CreateAgencyOnboarding() {
        Agency__c ag = setupAgency();

        AgencyAPI.AgencyOnbaordingWrapper wrapper = new AgencyAPI.AgencyOnbaordingWrapper();
        wrapper.Agency_Name = ag.Name;
        wrapper.Company_Email = ag.Company_Email__c;
        wrapper.Trade_License_Number = 'TL12345';
        wrapper.Property_Consultant = 'Consultant Name';

        AgencyAPI.AgencyPartnerWrapper partner = new AgencyAPI.AgencyPartnerWrapper();
        partner.First_Name = 'John';
        partner.Last_Name = 'Doe';
        partner.Passport = 'P123';
        partner.Signatory_Email = 'john@demo.com';
        wrapper.partnersList = new List<AgencyAPI.AgencyPartnerWrapper>{ partner };
        AgencyAPI.AttachmentWrapper document = new AgencyAPI.AttachmentWrapper();
        document.base64 = 'test';
        document.fileName = 'test1';
        document.documentType = 'pdf';
        wrapper.agencyAttachments = new List<AgencyAPI.AttachmentWrapper>{document};

        setPostContext('/services/apexrest/api/AgencyAPI/AgencyOnboarding', wrapper,
            new Map<String, String>{'requestType' => 'agencyRegistration'});

        Test.startTest();
        AgencyAPI.ResponseResults res = AgencyAPI.handlePostRequests();
        Test.stopTest();

        System.assertNotEquals(null, res, 'Response should not be null');
    }

    @IsTest
    static void testHandlePostRequests_UploadFiles() {
        Agency__c ag = setupAgency();
        
        Agency_Onboarding__c onb = new Agency_Onboarding__c(
            Agency__c = ag.Id,
            Agency_Name__c = 'Agency Z',
            Email__c = 'register@test.com',
            recordTypeId = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByName().get('Agency Registration').getRecordTypeId(),
            Status__c = 'Approved',
            First_Name__c = 'FName',
            Last_Name__c = 'LName',
            Company_RERA_Registration_Number__c = '12345'
        );
        insert onb;
        
        Agency_Partner__c partner = new Agency_Partner__c();
        partner.Agency_Onboarding__c = onb.Id;
        partner.First_Name__c = 'Test';
        partner.Last_Name__c = 'Test';
        insert partner;

        AgencyAPI.AttachmentWrapper attach = new AgencyAPI.AttachmentWrapper();
        attach.recordId = partner.Id;
        attach.base64 = EncodingUtil.base64Encode(Blob.valueOf('sample file'));
        attach.fileName = 'license.pdf';
        attach.documentType = 'Trade License';

        setPostContext('/services/apexrest/api/AgencyAPI/UploadAgencyOnboardingFiles', attach, null);

        Test.startTest();
        AgencyAPI.ResponseResults res = AgencyAPI.handlePostRequests();
        Test.stopTest();

        System.assert(res != null, 'UploadFiles response should not be null');
    }
    
    @IsTest
    static void testHandlePostRequests_UploadFilesOnboarding() {
        Agency__c ag = setupAgency();
        
        Agency_Onboarding__c onb = new Agency_Onboarding__c(
            Agency__c = ag.Id,
            Agency_Name__c = 'Agency Z',
            Email__c = 'register@test.com',
            recordTypeId = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByName().get('Agency Registration').getRecordTypeId(),
            Status__c = 'Approved',
            First_Name__c = 'FName',
            Last_Name__c = 'LName',
            Company_RERA_Registration_Number__c = '12345'
        );
        insert onb;

        AgencyAPI.AttachmentWrapper attach = new AgencyAPI.AttachmentWrapper();
        attach.recordId = onb.Id;
        attach.base64 = EncodingUtil.base64Encode(Blob.valueOf('sample file'));
        attach.fileName = 'license.pdf';
        attach.documentType = 'Trade License';

        setPostContext('/services/apexrest/api/AgencyAPI/UploadAgencyOnboardingFiles', attach, null);

        Test.startTest();
        AgencyAPI.ResponseResults res = AgencyAPI.handlePostRequests();
        Test.stopTest();

        System.assert(res != null, 'UploadFiles response should not be null');
    }
    
     @IsTest
    static void testHandlePostRequests_UploadFilesSalesBooking() {
        Agency__c ag = setupAgency();
        Project__c project = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates'
        );
        insert project;

        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = project.Id,
            Agency__c = ag.Id,
            Booking_Type__c = 'Sale'
        );
        insert salesBooking;

        AgencyAPI.AttachmentWrapper attach = new AgencyAPI.AttachmentWrapper();
        attach.recordId = salesBooking.Id;
        attach.base64 = EncodingUtil.base64Encode(Blob.valueOf('sample file'));
        attach.fileName = 'license.pdf';
        attach.documentType = 'Trade License';

        setPostContext('/services/apexrest/api/AgencyAPI/UploadAgencyOnboardingFiles', attach, null);

        Test.startTest();
        AgencyAPI.ResponseResults res = AgencyAPI.handlePostRequests();
        Test.stopTest();

        System.assert(res != null, 'UploadFiles response should not be null');
    }

    @IsTest
    static void testGetAgencyDocumentBlob_MissingParam() {
        setGetContext('/services/apexrest/api/AgencyAPI/AgencyDocumentBlob', new Map<String, String>{});

        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getAgencyDocumentBlob();
        Test.stopTest();

        System.assert(!res.isSuccess, 'Should fail for missing documentId');
        System.assertEquals(400, res.statusCode);
    }
    
    @IsTest
    static void testGetAgencyDocumentBlob() {
        Agency__c ag = setupAgency();
        ContentVersion cv = new ContentVersion(
            Title = 'Ntx_SPA_Test',
            PathOnClient = 'Ntx_SPA_Test.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true,
            Document_Type__c = 'Generated SPA',
            isGeneratedByNintex__c = true
        );
        insert cv;
        
        // Create ContentDocumentLink
        cv = [SELECT ContentDocumentId,Document_Type__c,isGeneratedByNintex__c FROM ContentVersion WHERE Id = :cv.Id];
        ContentDocumentLink cdl = new ContentDocumentLink(
            ContentDocumentId = cv.ContentDocumentId,
            LinkedEntityId = ag.Id,
            ShareType = 'V'
        );
        insert cdl;
        
        setGetContext('/services/apexrest/api/AgencyAPI/AgencyDocumentBlob', 
                      new Map<String, String>{'documentId' => cv.ContentDocumentId});

        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getAgencyDocumentBlob();
        Test.stopTest();
        
        System.assertEquals(200, res.statusCode);
    }


    @IsTest
    static void testGetAgencyOnboardingByEmail() {
        Id rtId;
        try {
            rtId = [SELECT Id FROM RecordType WHERE SObjectType = 'Agency_Onboarding__c' LIMIT 1].Id;
        } catch (Exception e) {
            rtId = null;
        }

        if (rtId != null) {
            insert new Agency_Onboarding__c(
                RecordTypeId = rtId,
                Agency_Name__c = 'Agency Name',
                Email__c = 'agency@x.com',
                Status__c = 'Approved'
            );
        }

        setGetContext('/services/apexrest/api/AgencyAPI/AgencyOnboardingByEmail',
            new Map<String, String>{'email' => 'agency@x.com'});

        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getAgencyOnboardingByEmail();
        Test.stopTest();

        System.assertNotEquals(null, res, 'Should execute without error');
    }
    
    @IsTest
    static void testGetAgencyOnboardingByEmailNull() {
        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/api/AgencyAPI/AgencyOnboardingByEmail';
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getAgencyOnboardingByEmail();
        Test.stopTest();
        
        System.assertEquals(400, res.statusCode, 'Should return 400 status code');
        System.assertEquals(res.message, 'Failure: Missing required parameter: email');
        System.assertEquals(0, res.TotalRecords, 'Total Records should be 0');
    }

    @IsTest
    static void testGetRoleAndStatusByEmail_NoRecord() {
        setGetContext('/services/apexrest/api/AgencyAPI/AgencyRoleStatusByEmail',
            new Map<String, String>{'email' => 'none@x.com'});

        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getRoleAndStatusByEmail();
        Test.stopTest();

        System.assert(res.statusCode == 404 || res.statusCode == 500, 'Should handle gracefully');
    }

    @IsTest
    static void testGetAgencyOnboardingPagination() {
        setGetContext('/services/apexrest/api/AgencyAPI/AgentServiceRequest',
            new Map<String, String>{'page' => '1', 'limit' => '5'});

        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getAgencyOnbaording(1, 5);
        Test.stopTest();

        System.assertNotEquals(null, res, 'Response should not be null');
    }

    @IsTest
    static void testGetAllServiceRequest_NoData() {
        setGetContext('/services/apexrest/api/AgencyAPI/ServiceRequestDetail', null);

        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getAllServiceRequest();
        Test.stopTest();

        System.assert(res.isSuccess, 'Should succeed even if empty');
    }
    
    @IsTest
    static void testGetAllServiceRequests() {
        Agency__c ag = new Agency__c(
            Name = 'Test Agency',
            Role__c = 'Agent',
            Email__c = 'agency@test.com',
            Trade_License_Number__c = 'TL123'
        );
        insert ag;
        
        List<Agency_Onboarding__c> onboardings = new List<Agency_Onboarding__c>();
        
        onboardings.add(new Agency_Onboarding__c(
            Agency__c = ag.Id,
            Agency_Name__c = 'Agency X',
            Email__c = 'agentdetails@test.com',
            recordTypeId = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByName().get('Agent Details Update').getRecordTypeId(),
            Status__c = 'Under Approval',
            Trade_License_Number__c = 'TL-001',
            Preferred_Sales_Person__c = 'John Doe'
        ));
        
        onboardings.add(new Agency_Onboarding__c(
            Agency__c = ag.Id,
            Agency_Name__c = 'Agency Y',
            Email__c = 'bankupdate@test.com',
            recordTypeId = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByName().get('Bank Detail Update').getRecordTypeId(),
            Status__c = 'Approved',
            Bank_Name__c = 'Test Bank',
            IBAN_Number__c = 'AE12345'
        ));
        
        onboardings.add(new Agency_Onboarding__c(
            Agency__c = ag.Id,
            Agency_Name__c = 'Agency Z',
            Email__c = 'register@test.com',
            recordTypeId = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByName().get('Agency Registration').getRecordTypeId(),
            Status__c = 'Approved',
            First_Name__c = 'FName',
            Last_Name__c = 'LName',
            Company_RERA_Registration_Number__c = '12345'
        ));
        
        insert onboardings;
        
        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/api/AgencyAPI/ServiceRequestDetail';
        req.params.put('email', 'agency@test.com');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getAllServiceRequest();
        Test.stopTest();

        System.assert(res != null, 'Response should not be null');
        System.assert(res.isSuccess, 'Response should be successful');
        System.assert(res.message.contains('Success') || res.message.contains('No records'),
                      'Should have a success or no record message');
        System.assert(res.TotalRecords >= 0, 'Total records should be non-negative');
    }
    
     @IsTest
    static void testCreateAgencyOnboardingUpdateCompany() {
        Agency__c ag = setupAgency();

        AgencyAPI.AgencyOnbaordingWrapper wrapper = new AgencyAPI.AgencyOnbaordingWrapper();
        wrapper.Agency_Name = ag.Name;
        wrapper.Company_Email = ag.Company_Email__c;
        wrapper.Trade_License_Number = 'TL12345';
        wrapper.Property_Consultant = 'Consultant Name';

        AgencyAPI.AgencyPartnerWrapper partner = new AgencyAPI.AgencyPartnerWrapper();
        partner.First_Name = 'John';
        partner.Last_Name = 'Doe';
        partner.Passport = 'P123';
        partner.Signatory_Email = 'john@demo.com';
        wrapper.partnersList = new List<AgencyAPI.AgencyPartnerWrapper>{ partner };

        setPostContext('/services/apexrest/api/AgencyAPI/AgencyOnboarding', wrapper,
            new Map<String, String>{'requestType' => 'updateCompany'});

        Test.startTest();
        AgencyAPI.ResponseResults res = AgencyAPI.handlePostRequests();
        Test.stopTest();

        System.assertNotEquals(null, res, 'Response should not be null');
    }
	
    @IsTest
    static void testCreateAgencyOnboardingUpdateAgentDetail() {
        Agency__c ag = setupAgency();

        AgencyAPI.AgencyOnbaordingWrapper wrapper = new AgencyAPI.AgencyOnbaordingWrapper();
        wrapper.Agency_Name = ag.Name;
        wrapper.Company_Email = ag.Company_Email__c;
        wrapper.Trade_License_Number = 'TL12345';
        wrapper.Property_Consultant = 'Consultant Name';

        AgencyAPI.AgencyPartnerWrapper partner = new AgencyAPI.AgencyPartnerWrapper();
        partner.First_Name = 'John';
        partner.Last_Name = 'Doe';
        partner.Passport = 'P123';
        partner.Signatory_Email = 'john@demo.com';
        wrapper.partnersList = new List<AgencyAPI.AgencyPartnerWrapper>{ partner };

        setPostContext('/services/apexrest/api/AgencyAPI/AgencyOnboarding', wrapper,
            new Map<String, String>{'requestType' => 'updateAgentDetail'});

        Test.startTest();
        AgencyAPI.ResponseResults res = AgencyAPI.handlePostRequests();
        Test.stopTest();

        System.assertNotEquals(null, res, 'Response should not be null');
    }
	
    @IsTest
    static void testCreateAgencyOnboardingUpdateBank() {
        Agency__c ag = setupAgency();

        AgencyAPI.AgencyOnbaordingWrapper wrapper = new AgencyAPI.AgencyOnbaordingWrapper();
        wrapper.Agency_Name = ag.Name;
        wrapper.Company_Email = ag.Company_Email__c;
        wrapper.Trade_License_Number = 'TL12345';
        wrapper.Property_Consultant = 'Consultant Name';

        AgencyAPI.AgencyPartnerWrapper partner = new AgencyAPI.AgencyPartnerWrapper();
        partner.First_Name = 'John';
        partner.Last_Name = 'Doe';
        partner.Passport = 'P123';
        partner.Signatory_Email = 'john@demo.com';
        wrapper.partnersList = new List<AgencyAPI.AgencyPartnerWrapper>{ partner };

        setPostContext('/services/apexrest/api/AgencyAPI/AgencyOnboarding', wrapper,
            new Map<String, String>{'requestType' => 'updateBank'});

        Test.startTest();
        AgencyAPI.ResponseResults res = AgencyAPI.handlePostRequests();
        Test.stopTest();

        System.assertNotEquals(null, res, 'Response should not be null');
    }
    
    @IsTest
    static void testGetAgencyOnbaordingMethod() {
        Agency__c ag = new Agency__c(
            Name = 'Test Agency',
            Role__c = 'Agent',
            Email__c = 'agency@test.com',
            Trade_License_Number__c = 'TL123'
        );
        insert ag;
        
        List<Agency_Onboarding__c> onboardings = new List<Agency_Onboarding__c>();
        
        Id agentDetailsRT = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByName().containsKey('Agent Details Update') ?
            Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByName().get('Agent Details Update').getRecordTypeId() : null;
        Id bankDetailsRT = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByName().containsKey('Bank Detail Update') ?
            Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByName().get('Bank Detail Update').getRecordTypeId() : null;
        Id agencyRegRT = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByName().containsKey('Agency Registration') ?
            Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByName().get('Agency Registration').getRecordTypeId() : null;
        
        onboardings.add(new Agency_Onboarding__c(
            Agency__c = ag.Id,
            Agency_Name__c = 'Agency X',
            Email__c = 'agentdetails@test.com',
            RecordTypeId = agentDetailsRT,
            Status__c = 'Under Approval',
            Trade_License_Number__c = 'TL-001',
            Preferred_Sales_Person__c = 'John Doe'
        ));
        
        onboardings.add(new Agency_Onboarding__c(
            Agency__c = ag.Id,
            Agency_Name__c = 'Agency Y',
            Email__c = 'bankupdate@test.com',
            RecordTypeId = bankDetailsRT,
            Status__c = 'Approved',
            Bank_Name__c = 'Test Bank',
            IBAN_Number__c = 'AE12345'
        ));
        
        onboardings.add(new Agency_Onboarding__c(
            Agency__c = ag.Id,
            Agency_Name__c = 'Agency Z',
            Email__c = 'register@test.com',
            RecordTypeId = agencyRegRT,
            Status__c = 'Approved'
        ));
        
        insert onboardings;
        
        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/api/AgencyAPI/AgentServiceRequest';
        req.params.put('email', ag.Email__c);
        req.params.put('role', ag.Role__c);
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getAgencyOnbaording(1, 2);
        Test.stopTest();
        
        System.assertNotEquals(null, res, 'Response should not be null');
        System.assert(res.isSuccess, 'Response should indicate success');
        System.assertEquals(200, res.statusCode, 'Response should return 200 status code');
        System.assert(res.TotalRecords > 0, 'Total records should be positive');
        System.assert(!res.serviceRequests.isEmpty(), 'Service requests should not be empty');
        System.assertEquals('Success', res.message, 'Message should indicate success');
    }
    
    @IsTest
    static void testGetRoleAndStatusByEmail_Positive() {
        Agency__c ag = new Agency__c(
            Name = 'Test Agency',
            Role__c = 'Agent',
            Email__c = 'agency@test.com',
            Trade_License_Number__c = 'TL123'
        );
        insert ag;
        
        Id rtId;
        Map<String, Schema.RecordTypeInfo> rtMap = Schema.SObjectType.Agency_Onboarding__c.getRecordTypeInfosByName();
        if (rtMap.containsKey('Agent Details Update')) {
            rtId = rtMap.get('Agent Details Update').getRecordTypeId();
        } else {
            rtId = null;
        }
        
        Agency_Onboarding__c onboarding = new Agency_Onboarding__c(
            Agency__c = ag.Id,
            Agency_Name__c = ag.Name,
            Email__c = 'agency@test.com',
            Signatory_Email__c = 'signatory@test.com',
            Role__c = 'Agent Role',
            Status__c = 'Approved',
            RecordTypeId = rtId
        );
        insert onboarding;
        
        Task task = new Task(
            WhatId = onboarding.Id,
            Subject = 'Agent Profile Review - Document Check',
            Status = 'Open'
        );
        insert task;
       
        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/api/AgencyAPI/AgencyRoleStatusByEmail';
        req.params.put('email', 'agency@test.com');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getRoleAndStatusByEmail();
        Test.stopTest();
        
        System.assert(res.isSuccess, 'Response should be successful');
        System.assertEquals(200, res.statusCode, 'Should return 200 status code');
        System.assertEquals('Success', res.message, 'Message should indicate success');
        System.assertEquals(1, res.TotalRecords, 'Should return 1 record');
        System.assertNotEquals(null, res.simpleAgencyData, 'simpleAgencyData should not be null');
        System.assertEquals('agency@test.com', res.simpleAgencyData[0].email);
    }
    
     @IsTest
    static void testGetRoleAndStatusByEmailNull() {
        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/api/AgencyAPI/AgencyRoleStatusByEmail';
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        AgencyAPI.ResponseWrapper res = AgencyAPI.getRoleAndStatusByEmail();
        Test.stopTest();
        
        System.assertEquals(400, res.statusCode, 'Should return 400 status code');
        System.assertEquals(res.message, 'Failure: Missing required parameter: email');
        System.assertEquals(0, res.TotalRecords, 'Total Records should be 0');
    }
@IsTest
static void testGetAgency_WithAllFilters() {
    Agency__c ag = AgencyAPITest.setupAgency();

    AgencyAPITest.setGetContext(
        '/services/apexrest/api/AgencyAPI/Agency',
        new Map<String,String>{
            'role' => ag.Role__c,
            'email' => ag.Company_Email__c,
            'id' => ag.Id
        }
    );

    Test.startTest();
    AgencyAPI.handleGetRequests();
    Test.stopTest();
}
 @IsTest
static void testGetAgencyOnboarding_WithEmailRole() {

    Agency__c ag = AgencyAPITest.setupAgency();

    Agency_Onboarding__c ob = new Agency_Onboarding__c(
        Agency__c = ag.Id,
        Email__c = ag.Company_Email__c,
        Status__c = 'Approved'
    );
    insert ob;

    AgencyAPITest.setGetContext(
        '/services/apexrest/api/AgencyAPI/AgentServiceRequest',
        new Map<String,String>{
            'email' => ag.Company_Email__c,
            'role' => ag.Role__c,
            'page' => '1',
            'limit' => '5'
        }
    );

    Test.startTest();
    AgencyAPI.handleGetRequests();
    Test.stopTest();
}
 @IsTest
static void testCreateAgencyOnboarding_FullAgencyRegistration() {

    Agency__c ag = AgencyAPITest.setupAgency();

    AgencyAPI.AgencyOnbaordingWrapper w = new AgencyAPI.AgencyOnbaordingWrapper();

    // Agency Info
    w.Agency_Name = 'Big Agency';
    w.Company_Email = 'full@test.com';
    w.Company_Phone = '9999999999';
    w.Agency_Type = 'Corporate';
    w.Agency_Sub_Type = 'Real Estate';
    w.Trade_License_Number = 'TL999';
    w.Trade_License_Expiry = Date.today().addYears(1);
    w.Company_Trade_License_Registration_Type = 'Mainland';
    w.Company_RERA_Registration_No = 'RERA999';
    w.Company_RERA_Registration_Exp_Date = Date.today().addYears(1);
    w.Address_Line1 = 'Street 1';
    w.Address_Line2 = 'Building A';
    w.City = 'Dubai';
    w.Country = 'UAE';
    w.Country_Code = '+971';
    w.PO_Box = '12345';
    w.haveTRN = 'Yes';
    w.TRN_Number = 'TRN123';
    w.how_To_Know_Samana = 'Google';
    w.Agency_ManagerId = UserInfo.getUserId();
    w.Property_Consultant = 'Consultant';
    w.Ownership = 'Partnership';

    // Bank
    w.Bank_Name = 'Emirates Bank';
    w.Bank_Account_No = '123456';
    w.Beneficiary_Name = 'Agency Beneficiary';
    w.IBAN_Number = 'AE999';
    w.Swift_Code = 'SWFT';
    w.Currency_Code = 'AED';
    w.Bank_Branch_Name = 'Main';
    w.Bank_Address = 'Dubai';

    // Partner FULL data
    AgencyAPI.AgencyPartnerWrapper p = new AgencyAPI.AgencyPartnerWrapper();
    p.First_Name = 'John';
    p.Last_Name = 'Doe';
    p.Nationality = 'Indian';
    p.Phone = '8888888888';
    p.Signatory_Email = 'john@full.com';
    p.Country_Code = '+971';
    p.Passport = 'P999';
    p.Passport_Exp_Date = Date.today().addYears(2);
    p.Emirates_ID = 'EID999';
    p.EID_Expiry_Date = Date.today().addYears(2);
    p.Visa_No = 'VISA999';
    p.Visa_Expiry = Date.today().addYears(2);
    p.National_Id = 'NID999';
    p.National_Id_Expiry = '2027-01-01';
    p.Broker_RERA_Registration_No = 'RERA-P';
    p.Broker_RERA_Registration_Exp_Date = Date.today().addYears(1);

    w.partnersList = new List<AgencyAPI.AgencyPartnerWrapper>{p};

    AgencyAPI.AttachmentWrapper att = new AgencyAPI.AttachmentWrapper();
    att.base64 = EncodingUtil.base64Encode(Blob.valueOf('file'));
    att.fileName = 'doc.pdf';
    att.documentType = 'Trade License';

    w.agencyAttachments = new List<AgencyAPI.AttachmentWrapper>{att};

    AgencyAPITest.setPostContext(
        '/services/apexrest/api/AgencyAPI/AgencyOnboarding',
        w,
        new Map<String,String>{'requestType' => 'agencyRegistration'}
    );

    Test.startTest();
    AgencyAPI.handlePostRequests();
    Test.stopTest();
}

}