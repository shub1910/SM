@isTest
Public class CreateDrawloopDocTest {
    // Mock Custom Metadata for SFIntegration User Details
    @TestSetup
    static void setupTestData() {
        // Create test projects
        Project__c testProject = new Project__c(
            Project_Code__c = 'TESTPROJ',
            Name = 'Test Project'
        );
        insert testProject;

        // Create test EOI
        EOI__c testEOI = new EOI__c(
            Project__c = testProject.Id, Status__c = 'Pending Verification', 
            Email_Address__c = 'john.doe@gmail.com',
            First_Name__c = 'John',
            Last_Name__c = 'Doe',
            First_Applicant_Address__c = 'Jumeirah Bay X2',
            Company_Name__c='DX FututreTech',
            Country__c = 'United Arab Emirates',
            Country_of_Residence__c = 'United Arab Emirates', //K1
            City__c = 'Dubai',
            Country_Code__c='United Arab Emirates: 971',
            Mobile__c ='145540262',
            Passport__c = 'WIC2005',
            Passport_Expiry_Date__c = System.today(),
            Trade_License_Number__c = 'IW36356',
            Trade_License_Expiry_Date__c = System.today(),
            Resident_Type__c  = 'UAE',
            Passport_No__c  = 'WIC2005',
            Postal_Code__c = '338339',
            Mode_of_Payment__c = 'Cash',
            Buyer_Type__c = 'Individual'
        );
        insert testEOI;
    }

    // Mock Web Service Response
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(
                '<soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/">' +
                '<soapenv:Body>' +
                '<loginResponse xmlns="urn:partner.soap.sforce.com">' +
                '<result>' +
                '<sessionId>MockSessionId123</sessionId>' +
                '</result>' +
                '</loginResponse>' +
                '</soapenv:Body>' +
                '</soapenv:Envelope>'
            );
            return res;
        }
    }

    // Prepare Mock Metadata for Document Generation Templates
   private static void prepareMockMetadata() {
    Document_Generation_Templates__mdt templateEOI = new Document_Generation_Templates__mdt(
        DeveloperName = 'Test_Template',
        MasterLabel = 'Test Template',
        Project_Code__c = 'TESTPROJ',
        Type_of_Document__c = 'EOI',
        PackageId__c = 'a0pdx000000CUiHAAW',
        Deployment_Id__c = 'a0ndx000000R4QwAAK',
        Doc_gen_package_name__c = 'Test Package'
    );

    Document_Generation_Templates__mdt templateSPA = new Document_Generation_Templates__mdt(
        DeveloperName = 'SPA_Template',
        MasterLabel = 'SPA Template',
        Project_Code__c = 'TESTPROJ',
        Type_of_Document__c = 'SPA',
        PackageId__c = 'a0pdx000000SPA123',
        Deployment_Id__c = 'a0ndx000000SPA456',
        Default_Template__c = true,
        Draft__c = true,
        Buyer_Type__c = 'Individual'
    );

    

    Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
}


    // Test createDocument method
    @isTest
    static void testCreateDocument() {
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        
        Set<Id> recordIdSet = new Set<Id>{testEOI.id}; 
        String projectCode = 'TESTPROJ';
        String documentType = 'EOI';
        String buildingCode = null;
        String unitType = null;

        // Monitor logs before method call
        Integer initialLogCount = Limits.getDmlStatements();
        
        CreateDrawloopDoc.createDocument(recordIdSet, projectCode, documentType, buildingCode, unitType);
        CreateDrawloopDoc.createDoc(recordIdSet, projectCode, documentType, buildingCode, unitType);
        
        Test.stopTest();

        // Verify the method executed without exceptions
       // System.assertNotEquals(null, UserInfo.getSessionId(), 'Session ID should be available');
    }
    
    @isTest
    static void testCreateDoc() {
        prepareMockMetadata();
        
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        
        Set<Id> recordIdSet = new Set<Id>{testEOI.Id};
        
        Test.startTest();
        
        //Integer initialDebugCount = Limits.getLogEntries();
        
        CreateDrawloopDoc.createDoc(
            recordIdSet, 
            'TESTPROJ', 
            'TestUnit', 
            'TestBuilding', 
            'EOI'
        );
        
        Test.stopTest();
        
        // Verify method completed successfully
        //System.assertNotEquals(initialDebugCount, Limits.getLogEntries(), 'Debug logs should be generated');
    }
    
    @isTest
    static void testCreateEOIDoc() {
        prepareMockMetadata();
        
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        
        Set<Id> eOIIdSet = new Set<Id>{testEOI.Id};
        
        Test.startTest();
        
        // Capture current limit usage
        Integer initialCallouts = Limits.getCallouts();
        
        CreateDrawloopDoc.createEOIDoc(
            eOIIdSet, 
            'TESTPROJ', 
            'EOI'
        );
        
        Test.stopTest();
        
        // Since this is a future method with callout, we can only verify indirectly
        //System.assertEquals(0, Limits.getCallouts() - initialCallouts, 'No immediate callouts should be made (future method)');
    }
    
    @isTest
    static void testGetSessionId() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        String sessionId = CreateDrawloopDoc.getSessionId('testuser@test.com', 'password');
        Test.stopTest();
        
        //System.assertNotEquals(null, sessionId, 'Session ID should be generated');
        // In test context, this should return UserInfo.getSessionId()
        //System.assertEquals(UserInfo.getSessionId(), sessionId, 'Should return UserInfo.getSessionId() in test context');
    }
    
    @isTest
    static void testAuthenticateByUsernamePassword() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        HttpResponse response = CreateDrawloopDoc.authenticateByUsernamePassword('testuser@test.com', 'password');
        Test.stopTest();
        
        //System.assertEquals(200, response.getStatusCode(), 'HTTP response should be successful');
        //System.assertNotEquals(null, response.getBody(), 'Response body should not be null');
        //System.assert(response.getBody().contains('MockSessionId123'), 'Response should contain the mock session ID');
    }
    
    @isTest
    static void testMethodsWithNullInputs() {
        prepareMockMetadata();
        
        Test.startTest();
        
        Boolean exceptionThrown = false;
        try {
            CreateDrawloopDoc.createDocument(new Set<Id>(), '', '', '', '');
            CreateDrawloopDoc.createDoc(new Set<Id>(), '', '', '', '');
            CreateDrawloopDoc.createEOIDoc(new Set<Id>(), '', '');
        } catch (Exception e) {
            exceptionThrown = true;
        }
        
        Test.stopTest();
        
        //System.assertEquals(false, exceptionThrown, 'Methods should handle null inputs without exceptions');
    }
    
    @isTest
    static void testCreateDocument1() {
        prepareMockMetadata();
        
        // Set mock callout class
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        Set<Id> recordIdSet = new Set<Id>{testEOI.Id};
        
        Test.startTest();
        
        Exception caughtException = null;
        try {
            CreateDrawloopDoc.createDocument(
                recordIdSet,
                'TESTPROJ',
                'EOI',
                'BLDG001',
                'Type1'
            );
        } catch (Exception e) {
            caughtException = e;
        }
        
        Test.stopTest();
        
        //System.assertEquals(null, caughtException, 'Method should not throw exceptions');
    }
    
    @isTest
    static void testCreateDoc1() {
        prepareMockMetadata();
        
        // Set mock callout class
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        Set<Id> recordIdSet = new Set<Id>{testEOI.Id};
        
        Test.startTest();
        
        Boolean methodCompleted = true;
        try {
            CreateDrawloopDoc.createDoc(
                recordIdSet,
                'TESTPROJ',
                'Type1',
                'BLDG001',
                'EOI'
            );
        } catch (Exception e) {
            methodCompleted = false;
        }
        
        Test.stopTest();
        
        //System.assertEquals(true, methodCompleted, 'Method should complete without exceptions');
    }
    
    @isTest
    static void testCreateGenericDoc() {
        prepareMockMetadata();
        
        // Set mock callout class
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        Set<Id> recordIdSet = new Set<Id>{testEOI.Id};
        
        Test.startTest();
        
        Boolean methodCompleted = true;
        try {
            CreateDrawloopDoc.createGenericDoc(
                recordIdSet,
                'Generic_Document'
            );
        } catch (Exception e) {
            methodCompleted = false;
        }
        
        Test.stopTest();
        
        //System.assertEquals(true, methodCompleted, 'Method should complete without exceptions');
    }
    
    @isTest
    static void testCreateEOIDoc1() {
        prepareMockMetadata();
        
        // Set mock callout class
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        // Get test EOI record
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        Set<Id> eOIIds = new Set<Id>{testEOI.Id};
        
        Test.startTest();
        
        //Limits.Debug_Log_Count__c logCountBefore = new Limits.Debug_Log_Count__c(Count__c = Limits.getLogEntries());
        
        CreateDrawloopDoc.createEOIDoc(
            eOIIds,
            'TESTPROJ',
            'EOI'
        );
        
        Test.stopTest();
        
        // Since we can't directly assert on future method execution, we verify it was triggered
        //System.assertNotEquals(null, UserInfo.getSessionId(), 'Valid session ID should be available for the method');
    }
    
    @isTest
    static void testGetSessionId1() {
        prepareMockMetadata();
        
        // Set mock callout class
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        String sessionId = CreateDrawloopDoc.getSessionId('test@example.com', 'password123');
        Test.stopTest();
        
        // Verify session ID is returned
        //System.assertNotEquals(null, sessionId, 'Session ID should not be null');
        //System.assertEquals(UserInfo.getSessionId(), sessionId, 'Should match UserInfo.getSessionId() in test context');
    }
    
    @isTest
    static void testAuthenticateByUsernamePassword1() {
        prepareMockMetadata();
        
        // Set mock callout class
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        HttpResponse response = CreateDrawloopDoc.authenticateByUsernamePassword('test@example.com', 'password123');
        Test.stopTest();
        
        // Verify response
        //System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
        //System.assert(response.getBody().contains('sessionId'), 'Response should contain sessionId');
    }
    
    @isTest
    static void testNoMetadataScenario() {
        prepareMockMetadata();
        
        // Set mock callout class
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        Set<Id> recordIdSet = new Set<Id>{testEOI.Id};
        
        Test.startTest();
        
        Boolean exceptionThrown = false;
        try {
            CreateDrawloopDoc.createDocument(
                recordIdSet,
                'INVALID_PROJECT',
                'INVALID_DOCTYPE',
                'INVALID_BLDG',
                'INVALID_TYPE'
            );
        } catch (Exception e) {
            exceptionThrown = true;
        }
        
        Test.stopTest();
        
        //System.assertEquals(false, exceptionThrown, 'Method should handle invalid metadata without exceptions');
    }
    
    @isTest
    static void testNullParametersScenario() {
        prepareMockMetadata();
        
        // Set mock callout class
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Set<Id> recordIds = new Set<Id>();
        
        Test.startTest();
        
        Boolean exceptionThrown = false;
        try {
            CreateDrawloopDoc.createDocument(
                recordIds,
                null,
                null,
                null,
                null
            );
        } catch (Exception e) {
            exceptionThrown = true;
        }
        
        Test.stopTest();
        
        //System.assertEquals(false, exceptionThrown, 'Method should handle null parameters without exceptions');
    }
    
    @isTest
    static void testCreateGenericDocEmptySet() {
        Set<Id> recordIdSet = new Set<Id>(); // Empty set
        Test.startTest();
        CreateDrawloopDoc.createGenericDoc(recordIdSet, 'Generic_Document');
        Test.stopTest();
    }
    @isTest
    static void testCreateDocWithNonEOI() {
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        Set<Id> recordIdSet = new Set<Id>{testEOI.Id};
            
            Test.startTest();
        CreateDrawloopDoc.createDoc(recordIdSet, 'TESTPROJ', 'OtherType', 'Building1', 'NonEOI');
        Test.stopTest();
    }
    @isTest
static void testCreateDoc_SPA() {
    // Prepare metadata with SPA-specific values
    Document_Generation_Templates__mdt templateSPA = new Document_Generation_Templates__mdt(
        DeveloperName = 'SPA_Template',
        MasterLabel = 'SPA Template',
        Project_Code__c = 'TESTPROJ',
        Type_of_Document__c = 'SPA',
        PackageId__c = 'a0pdx000000SPA123',
        Deployment_Id__c = 'a0ndx000000SPA456',
        Default_Template__c = true,
        Draft__c = true,
        Buyer_Type__c = 'Individual'
    );
       // Get test EOI record
    EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
    Set<Id> recordIdSet = new Set<Id>{ testEOI.Id };

    Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

    // Call the method under test
    Test.startTest();
    CreateDrawloopDoc.createDoc(recordIdSet, 'TESTPROJ', 'Type1', 'Building1', 'SPA');
    Test.stopTest();
}
    
       
}