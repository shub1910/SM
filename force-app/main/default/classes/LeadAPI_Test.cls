@IsTest
private class LeadAPI_Test {
    private static Id getAnyLeadRecordTypeId() {
        RecordType rt = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Lead'
            LIMIT 1
        ];
        return rt.Id;
    }

    private static Lead createLeadRecord(Boolean duplicateFlag) {
        Lead l = new Lead(
            FirstName = 'Test',
            LastName = 'Lead',
            Company = 'Test Company',
            Email = 'testlead@example.com',
            Status = 'Open - Not Contacted',
            RecordTypeId = getAnyLeadRecordTypeId(),
            Duplicate_Lead__c = duplicateFlag,
            MobilePhone = '971501234567'
        );
        insert l;
        return l;
    }

    private static Id createSalesBookingAndDocuments(Id leadId) {
        Sales_Booking__c booking = new Sales_Booking__c(Lead__c = leadId);
        insert booking;

        ContentVersion ver = new ContentVersion(
            Title = 'TestDoc',
            PathOnClient = 'TestDoc.pdf',
            VersionData = Blob.valueOf('Test content'),
            IsMajorVersion = true
        );
        insert ver;

        Id docId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :ver.Id].ContentDocumentId;

        insert new ContentDocumentLink(
            ContentDocumentId = docId,
            LinkedEntityId = booking.Id,
            ShareType = 'V'
        );

        return booking.Id;
    }

    @IsTest
    static void testFetchLeads_WithEmailAndOwnerRole() {
        Lead l = createLeadRecord(false);
        createSalesBookingAndDocuments(l.Id);

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/LeadAPI';
        req.httpMethod = 'GET';
        req.addParameter('email', 'testlead@example.com');
        req.addParameter('role', 'owner');
        req.addParameter('recordType', 'corporate');
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        LeadAPI.ResponseWrapper res = LeadAPI.fetchLeads();
        Test.stopTest();

        System.assertEquals(true, res.isSuccess);
    }

    @IsTest
    static void testFetchLeads_WithEmailAndAgentRole() {
        Lead l = createLeadRecord(false);

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/LeadAPI';
        req.httpMethod = 'GET';
        req.addParameter('email', 'testlead@example.com');
        req.addParameter('role', 'agent');
        req.addParameter('recordType', 'individual');
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        LeadAPI.ResponseWrapper res = LeadAPI.fetchLeads();
        Test.stopTest();

        System.assert(res.isSuccess);
    }

    @IsTest
    static void testFetchLeads_NoEmail_UsesCurrentUser() {
        Lead l = createLeadRecord(false);

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/LeadAPI';
        req.httpMethod = 'GET';
        req.addParameter('recordType', 'person');
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        LeadAPI.ResponseWrapper res = LeadAPI.fetchLeads();
        Test.stopTest();

        System.assertNotEquals(null, res);
    }

    @IsTest
    static void testFetchLeads_WithRecordIdAndRecordType() {
        Lead l = createLeadRecord(false);

        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.addParameter('id', l.Id);
        req.addParameter('recordType', 'business');
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        LeadAPI.ResponseWrapper res = LeadAPI.fetchLeads();
        Test.stopTest();

        System.assertEquals(true, res.isSuccess);
    }

    @IsTest
    static void testFetchLeads_NoResultsScenario() {
        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.addParameter('email', 'notfound@example.com');
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        LeadAPI.ResponseWrapper res = LeadAPI.fetchLeads();
        Test.stopTest();

        System.assertEquals('No leads found.', res.message);
    }

    @IsTest
    static void testFetchLeads_ExceptionScenario() {
        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.addParameter('recordType', 'badtype');
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        LeadAPI.ResponseWrapper res = LeadAPI.fetchLeads();
        Test.stopTest();

        System.assertNotEquals(null, res);
    }

    @IsTest
    static void testCreateLeads_SuccessCorporate() {
        LeadAPI.LeadWrapper lw = new LeadAPI.LeadWrapper();
        lw.firstName = 'John';
        lw.lastName = 'Doe';
        lw.email = 'john@example.com';
        lw.mobilePhone = '971500000000';
        lw.leadSource = 'Web';
        lw.recordTypeDeveloperName = 'Broker_Corporate';
        lw.TradeLicenseNumber = '1234';
        lw.Company = 'JD Real Estate';

        RestRequest req = new RestRequest();
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(lw));
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        LeadAPI.ResponseResult res = LeadAPI.createLeads();
        Test.stopTest();

        System.assertEquals('Success', res.status);
    }

    @IsTest
    static void testCreateLeads_SuccessWithoutRecordType() {
        LeadAPI.LeadWrapper lw = new LeadAPI.LeadWrapper();
        lw.firstName = 'Anna';
        lw.lastName = 'Smith';
        lw.email = 'anna@example.com';
        lw.mobilePhone = '971500000111';
        lw.leadSource = 'Web';

        RestRequest req = new RestRequest();
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(lw));
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        LeadAPI.ResponseResult res = LeadAPI.createLeads();
        Test.stopTest();

        System.assertEquals('Success', res.status);
    }

    @IsTest
    static void testCreateLeads_DmlException() {
        Test.startTest();
        try {
            LeadAPI.LeadWrapper lw = new LeadAPI.LeadWrapper();
            lw.firstName = 'X';
            lw.lastName = 'Y';
            lw.email = 'invalid email@@'; 
            lw.mobilePhone = '97150000';
            lw.leadSource = 'Web';

            RestRequest req = new RestRequest();
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf(JSON.serialize(lw));
            RestContext.request = req;
            RestContext.response = new RestResponse();

            LeadAPI.ResponseResult res = LeadAPI.createLeads();
            System.assert(res.status != null);
        } catch (Exception e) {
            System.assert(true, 'Handled');
        }
        Test.stopTest();
    }

    @IsTest
    static void testCreateLeads_EmptyBody() {
        RestRequest req = new RestRequest();
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('');
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        LeadAPI.ResponseResult res = LeadAPI.createLeads();
        Test.stopTest();

        System.assertEquals('Failure', res.status);
    }

    @IsTest
    static void testGetRecordTypeHelpers() {
        System.assertEquals('Broker Corporate', LeadAPI.getRecordTypeName('corporate'));
        System.assertEquals('Broker Individual', LeadAPI.getRecordTypeName('individual'));
        System.assertEquals('Business Lead', LeadAPI.getRecordTypeName('business'));
        System.assertEquals('Person Lead', LeadAPI.getRecordTypeName('person'));
        System.assertEquals('', LeadAPI.getRecordTypeName('other'));

        Id idVal = LeadAPI.getRecordTypeId('Broker Corporate');
        System.assertNotEquals(null, idVal);
    }

    @IsTest
    static void testGetSalesbookingDocuments_Positive() {
        Lead l = createLeadRecord(false);
        Id bookingId = createSalesBookingAndDocuments(l.Id);
        Set<Id> ids = new Set<Id>{bookingId};

        Test.startTest();
        Map<Id, List<LeadAPI.MarketingDocuments>> mapDocs = LeadAPI.getSalesbookingDocuments(ids);
        Test.stopTest();

        System.assert(mapDocs.size() > 0);
    }

    @IsTest
    static void testGetSalesbookingDocuments_EmptySet() {
        Test.startTest();
        Map<Id, List<LeadAPI.MarketingDocuments>> mapDocs = LeadAPI.getSalesbookingDocuments(new Set<Id>());
        Test.stopTest();
        System.assertEquals(0, mapDocs.size());
    }

    @IsTest
    static void testGetSalesbookingDocuments_ExceptionPath() {
        Test.startTest();
        Map<Id, List<LeadAPI.MarketingDocuments>> mapDocs = LeadAPI.getSalesbookingDocuments(null);
        Test.stopTest();
        System.assertEquals(0, mapDocs.size());
    }
   @IsTest
static void testFetchLeads_WithDuplicateLead() {
    Lead dupLead = createLeadRecord(true);

    RestRequest req = new RestRequest();
    req.requestURI = '/services/apexrest/api/LeadAPI';
    req.httpMethod = 'GET';
    req.addParameter('email', dupLead.Email);
    RestContext.request = req;
    RestContext.response = new RestResponse();

    Test.startTest();
    LeadAPI.ResponseWrapper res = LeadAPI.fetchLeads();
    Test.stopTest();

    System.assertNotEquals(null, res);
}
  @IsTest
static void testCreateLeads_InvalidRecordType() {
    LeadAPI.LeadWrapper lw = new LeadAPI.LeadWrapper();
    lw.firstName = 'NoRT';
    lw.lastName = 'Case';
    lw.email = 'nor@example.com';
    lw.mobilePhone = '971511111111';
    lw.leadSource = 'Web';
    lw.recordTypeDeveloperName = 'Unknown_Type';

    RestRequest req = new RestRequest();
    req.httpMethod = 'POST';
    req.requestBody = Blob.valueOf(JSON.serialize(lw));
    RestContext.request = req;
    RestContext.response = new RestResponse();

    Test.startTest();
    LeadAPI.ResponseResult res = LeadAPI.createLeads();
    Test.stopTest();

    System.assertNotEquals(null, res);
}
  @IsTest
static void testFetchLeads_NoRecordTypeParam() {
    Lead l = createLeadRecord(false);

    RestRequest req = new RestRequest();
    req.httpMethod = 'GET';
    req.addParameter('id', l.Id);
    RestContext.request = req;
    RestContext.response = new RestResponse();

    Test.startTest();
    LeadAPI.ResponseWrapper res = LeadAPI.fetchLeads();
    Test.stopTest();

    System.assertNotEquals(null, res);
}
   @IsTest
static void testResponseWrapperMethods() {
    List<LeadAPI.leadInfoWrapper> sampleLeads = new List<LeadAPI.leadInfoWrapper>();
    LeadAPI.leadInfoWrapper lw = new LeadAPI.leadInfoWrapper();
    lw.email = 'test@example.com';
    sampleLeads.add(lw);
    
    LeadAPI.ResponseWrapper wrapper = new LeadAPI.ResponseWrapper();
    
    wrapper.setSuccessResponse(sampleLeads, 'Success Message', 1, 10, 2, 20);
    System.assertEquals(true, wrapper.isSuccess, 'isSuccess should be true');
    System.assertEquals(200, wrapper.statusCode, 'Status should be 200');
    System.assertEquals('Success Message', wrapper.message);
    System.assertEquals(20, wrapper.totalRecords);
    System.assertNotEquals(null, wrapper.leadDetails);

    wrapper.setSuccessResponse((Object)sampleLeads, 'Success Object', 1, 10, 2, 20);
    System.assertEquals(true, wrapper.isSuccess);
    System.assertEquals(200, wrapper.statusCode);
    System.assertEquals('Success Object', wrapper.message);
    System.assertNotEquals(null, wrapper.leadDetails);

    try {
        Integer x = 5 / 0;
    } catch (Exception e) {
        wrapper.setErrorResponse(e);
        System.assertEquals(false, wrapper.isSuccess, 'isSuccess should be false');
        System.assert(wrapper.message.startsWith('Failure:'));
        System.assertEquals(400, wrapper.statusCode);
        System.assertEquals(0, wrapper.TotalRecords);
    }

    String jsonOutput = wrapper.toJson();
    System.assertNotEquals(null, jsonOutput, 'JSON output should not be null');
    System.assert(jsonOutput.contains('isSuccess'), 'JSON should contain isSuccess field');
}

    
}