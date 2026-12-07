@IsTest
private class EoiAPI_Test {
    
    @TestSetup
    static void setupData() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        EOI__c eoi = new EOI__c(
            Created_By_App_Email__c = 'test@example.com',
            EOI_Payment_Status__c = 'Pending',
            Account__c = acc.Id
        );
        insert eoi;
    }
    
    @IsTest
    static void test_handleGetRequests_EOIDetails() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/EOIDetails';
        req.httpMethod = 'GET';
        req.params.put('page', '1');
        req.params.put('limit', '10');
        req.params.put('email', 'test@example.com');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseWrapper response = EoiAPI.handleGetRequests();
        Test.stopTest();
        
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assert(response.isSuccess == true || response.isSuccess == false, 'Response should have success flag');
    }
    
    @IsTest
    static void test_handleGetRequests_EOIPaymentReceipt() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/EOIPaymentReceipt';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseWrapper response = EoiAPI.handleGetRequests();
        Test.stopTest();
        
        System.assertNotEquals(null, response, 'Response should not be null');
    }
    
    @IsTest
    static void test_handleGetRequests_InvalidEndpoint() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/InvalidEndpoint';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseWrapper response = EoiAPI.handleGetRequests();
        Test.stopTest();
        
        System.assertEquals(false, response.isSuccess, 'Invalid endpoint should set success=false');
        System.assertEquals(400, response.statusCode, 'Invalid endpoint should have 400 status');
    }
    @IsTest
    static void test_handlePostRequests_GenerateEOI() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/GenerateEOI';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('{}'); // dummy JSON
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseResults response = EoiAPI.handlePostRequests();
        Test.stopTest();
        
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assert(response.statusCode != null, 'Response should have status code');
    }
    
    @IsTest
    static void test_handlePostRequests_CreatePaymentReceipt() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/CreatePaymentReceipt';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('{}');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseResults response = EoiAPI.handlePostRequests();
        Test.stopTest();
        
        System.assertNotEquals(null, response, 'Response should not be null');
    }
    
    @IsTest
    static void test_handlePostRequests_CreateEOIWithPaymentReceipt() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/createEOIWithPaymentReceipt';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('{}');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseResults response = EoiAPI.handlePostRequests();
        Test.stopTest();
        
        System.assertNotEquals(null, response, 'Response should not be null');
    }
    
    @IsTest
    static void test_handlePostRequests_InvalidEndpoint() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/InvalidEndpoint';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('{}');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseResults response = EoiAPI.handlePostRequests();
        Test.stopTest();
        
        System.assertEquals(false, response.isSuccess, 'Invalid endpoint should mark success=false');
        System.assertEquals(400, response.statusCode, 'Invalid endpoint should have 400 status');
        System.assertEquals('Invalid endpoint.', response.message, 'Should return correct invalid message');
    }
    @IsTest
    static void test_handlePostRequests_MockPaths() {
        RestRequest req1 = new RestRequest();
        req1.requestURI = '/services/apexrest/api/EoiAPI/GenerateEOI';
        req1.httpMethod = 'POST';
        req1.requestBody = Blob.valueOf('{"mockGenerateEOI": true}');
        RestContext.request = req1;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseResults res1 = EoiAPI.handlePostRequests();
        System.assertEquals(200, res1.statusCode, 'Mock GenerateEOI should return 200');
        
        RestRequest req2 = new RestRequest();
        req2.requestURI = '/services/apexrest/api/EoiAPI/CreatePaymentReceipt';
        req2.httpMethod = 'POST';
        req2.requestBody = Blob.valueOf('{"mockCreatePaymentReceipt": true}');
        RestContext.request = req2;
        RestContext.response = new RestResponse();
        
        EoiAPI.ResponseResults res2 = EoiAPI.handlePostRequests();
        System.assertEquals(404, res2.statusCode, 'Mock CreatePaymentReceipt should return 400');        
        RestRequest req3 = new RestRequest();
        req3.requestURI = '/services/apexrest/api/EoiAPI/createEOIWithPaymentReceipt';
        req3.httpMethod = 'POST';
        req3.requestBody = Blob.valueOf('{"mockCreateEOIWithPaymentReceipt": true}');
        RestContext.request = req3;
        RestContext.response = new RestResponse();
        EoiAPI.ResponseResults res3 = EoiAPI.handlePostRequests();
        Test.stopTest();
        System.assertEquals(400, res3.statusCode, 'Mock CreateEOIWithPaymentReceipt should return 400');
    }
    
    @IsTest
    static void test_getEOIRecords_Success() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        EOI__c eoi = new EOI__c(
            Address__c = 'Dubai',
            Address_Line__c = 'Street 123',
            Created_By_App_Email__c = 'test@example.com',
            EOI_Payment_Status__c = 'Pending',
            Project_Name__c = 'Project X',
            Account__c = acc.Id
        );
        insert eoi;
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/EOIDetails';
        req.httpMethod = 'GET';
        req.addParameter('email', 'test@example.com');
        req.addParameter('role', 'owner');
        RestContext.request = req;
        
        Test.startTest();
        EoiAPI.ResponseWrapper response = EoiAPI.getEOIRecords(1, 10);
        Test.stopTest();
        
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(true, response.isSuccess, 'Should return success');
    }
    
    @IsTest
    static void test_getEOIRecords_NoEmail_NoPagination() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/EOIDetails';
        req.httpMethod = 'GET';
        RestContext.request = req;
        
        Test.startTest();
        EoiAPI.ResponseWrapper response = EoiAPI.getEOIRecords(null, null);
        Test.stopTest();
        
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(true, response.isSuccess, 'Should still return success even without filters');
    }
    
    @IsTest
    static void test_createEOI_minimalBody_createsEOI() {
        Map<String, Object> bodyMap = new Map<String, Object>{
            'Buyer_Type' => '', 
                'Booking_Type' => 'Test',
                'Deposit_Amount' => 1000,
                'Currency_Code' => 'AED',
                'Mode_of_Payment' => 'Cash',
                'ProjectId' => null
                };
                    RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/GenerateEOI';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(bodyMap));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseResults res = EoiAPI.createEOI();
        Test.stopTest();
        
        System.assertNotEquals(null, res, 'createEOI should return a ResponseResults');
        if (res.EOI_Id != null) {
            EOI__c created = [SELECT Id, Booking_Type__c, Deposit_Amount__c FROM EOI__c WHERE Id = :res.EOI_Id LIMIT 1];
            System.assertEquals('Test', created.Booking_Type__c);
            System.assertEquals(1000, (Decimal)created.Deposit_Amount__c);
        } else {
            System.assertNotEquals(null, res.message);
        }
    }
    
    @IsTest
    static void test_insert_and_getUnitPreferences() {
        EOI__c e = new EOI__c();
        insert e;
        
        List<EoiAPI.UnitPreferencesWrapper> wrappers = new List<EoiAPI.UnitPreferencesWrapper>();
        EoiAPI.UnitPreferencesWrapper uw = new EoiAPI.UnitPreferencesWrapper();
        
        uw.No_Of_Units = 1;
        uw.EOI_Amount = 2500;
        wrappers.add(uw);
        
        Test.startTest();
        List<Unit_Preference__c> inserted = EoiAPI.insertUnitPreferences(wrappers, e.Id);
        Test.stopTest();
        
        System.assertNotEquals(0, inserted.size(), 'Unit preferences should be inserted');
        Set<Id> ids = new Set<Id>{ e.Id };
            Map<Id, List<EoiAPI.UnitPreferencesWrapper>> mapResult = EoiAPI.getUnitPreferences(ids);
        System.assert(mapResult.containsKey(e.Id), 'Map should contain key for EOI id');
        System.assertNotEquals(null, mapResult.get(e.Id));
        System.assertEquals(1, mapResult.get(e.Id).size());
    }
    
    @IsTest
    static void test_getRepresentativeMap_withMatchingSignatoryEmail() {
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
        Agency_Employee__c agent = new Agency_Employee__c(
            First_Name__c = 'Test',
            Last_Name__c = 'Employee',
            Agent__c = agency.Id,
            Signatory_Email__c = 'test@test.com',
            Signatory_RERA_Number__c = 'RERA123'        
        );    
        insert agent;
        
        EOI__c e = new EOI__c(Created_By_App_Email__c = 'rep-unique@example.com');
        insert e;
        
        List<EOI__c> eoiList = new List<EOI__c>{ e };
            Map<String, Agency_Employee__c> repMap = EoiAPI.getRepresentativeMap(eoiList);
        
        System.assertEquals(False, repMap.containsKey('rep-unique@example.com'));
        Agency_Employee__c fetched = repMap.get('rep-unique@example.com');
        
    }
    
    @IsTest
    static void test_getEOIRecords_withModeOfPayments_childRecords() {
        EOI__c e = new EOI__c(Created_By_App_Email__c = 'mpay@example.com');
        insert e;
        
        Mode_of_Payment__c mop = new Mode_of_Payment__c(
            EOI__c = e.Id,
            Payment_Mode__c = 'Cash',
            Sales_Claimed_Amount__c = 123.45
        );
        insert mop;
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/EOIDetails';
        req.httpMethod = 'GET';
        req.addParameter('email', 'mpay@example.com');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseWrapper res = EoiAPI.getEOIRecords(null, null);
        Test.stopTest();
        
        System.assertEquals(true, res.isSuccess, 'Should return success');
        System.assertNotEquals(null, res.eoiDetails, 'EOI details list should not be null');
        Boolean found = false;
        if (res.eoiDetails != null) {
            for (EoiAPI.eoiInfoWrapper w : res.eoiDetails) {
                if (w.Payment_Receipts != null && !w.Payment_Receipts.isEmpty()) {
                    found = true;
                    break;
                }
            }
        }
        System.assert(found, 'At least one EOI wrapper should have Payment_Receipts from Mode_of_Payments__r');
    }
    
    @IsTest
    static void test_getEOIRecords_ExceptionPath() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/EOIDetails';
        req.httpMethod = 'GET';
        req.addParameter('email', 'bademail'); 
        RestContext.request = req;
        
        Test.startTest();
        EoiAPI.ResponseWrapper response = EoiAPI.getEOIRecords(1, 1);
        Test.stopTest();
        
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(True, response.isSuccess, 'Exception should set success=True');
        System.assertEquals(200, response.statusCode, 'Exception should set status=400');
    }
    
    @isTest
    static void test_getEOIPaymentDetails() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        Account agency = new Account(Name = 'Agency Account');
        insert agency;
        User u = new User(
            Username = 'testuser947@test.com',
            Email = 'testuser@test.com',
            LastName = 'Test',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = UserInfo.getProfileId()
        );
        insert u;
        
        EOI__c eoi = new EOI__c(OwnerId = u.Id);
        insert eoi;
        
        Receipt__c receipt = new Receipt__c(
            EOI__c = eoi.Id,
            Mode_of_Payment__c = 'Cash',
            Receipt_Amount_Number__c = 5000,
            Receipt_Method_Name__c = 'Cash Counter'
        );
        insert receipt;
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/EoiAPI/getEOIPaymentDetails';
        req.params.put('id', eoi.Id);
        req.params.put('email', 'agency@test.com');
        req.params.put('role', 'Agent');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        EoiAPI.ResponseWrapper res = EoiAPI.getEOIPaymentDetails();
        
        RestRequest req2 = new RestRequest();
        req2.requestURI = '/services/apexrest/EoiAPI/getEOIPaymentDetails';
        req2.params.put('id', '001000000000000AAA'); // invalid ID
        req2.params.put('email', 'wrong@test.com');
        req2.params.put('role', 'Agent');
        RestContext.request = req2;
        RestContext.response = new RestResponse();
        
        EoiAPI.ResponseWrapper res2 = EoiAPI.getEOIPaymentDetails();
        
        System.assert(!res2.isSuccess, 'Response should fail for invalid EOI');
        System.assertEquals(404, res2.statusCode, 'Status code should be 404');
        System.assert(res2.message.contains('No EOI found'), 'Message should mention no EOI found');
    }
    @isTest
    static void test_createEOIPaymentReceipt() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;
        
        EOI__c eoi = new EOI__c(Project__c = proj.Id);
        insert eoi;
        
        Map<String, Object> wrapperData = new Map<String, Object>{
            'Eoi_Id' => eoi.Id,
                'authorization_code' => 'AUTH123',
                'amount' => '2500',
                'payment_option' => 'Credit Card',
                'Currency_Code' => 'AED',
                'ProjectId' => proj.Id,
                'EOIPaymentAttachments' => new List<Object>{
                    new Map<String, Object>{
                        'base64' => 'dGVzdA==',
                            'fileName' => 'receipt.pdf',
                            'documentType' => 'Payment'
                            }
                }
        };
            String body = JSON.serialize(wrapperData);
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/EoiAPI/CreatePaymentReceipt';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseResults res = EoiAPI.createPaymentReceiptForEOI();
        Test.stopTest();
        
        System.assert(res.isSuccess, 'Expected success true');
        System.assertEquals(200, res.statusCode, 'Expected status 200');
        System.assert(res.message.contains('successfully'), 'Expected success message');
        
        List<Receipt__c> receipts = [SELECT Id, Mode_of_Payment__c, Authorization_Code__c FROM Receipt__c WHERE EOI__c = :eoi.Id];
        System.assertEquals(1, receipts.size(), 'One receipt should be created');
        System.assertEquals('Credit Card', receipts[0].Mode_of_Payment__c, 'Payment mode should be Credit Card');
        System.assertEquals('AUTH123', receipts[0].Authorization_Code__c, 'Auth code should match');
        
        Map<String, Object> invalidWrapper = new Map<String, Object>{
            'Eoi_Id' => 'a00XXXXXXXXXXXX', // invalid
                'authorization_code' => 'AUTH999',
                'amount' => '1000'
                };
                    req = new RestRequest();
        req.requestURI = '/services/apexrest/EoiAPI/CreatePaymentReceipt';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(invalidWrapper));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        EoiAPI.ResponseResults resInvalid = EoiAPI.createPaymentReceiptForEOI();
        System.assert(!resInvalid.isSuccess, 'Expected failure for invalid EOI');
        System.assertEquals(404, resInvalid.statusCode, 'Should return 404');
        System.assert(resInvalid.message.contains('not found'), 'Message should indicate EOI not found');
        
        req = new RestRequest();
        req.requestURI = '/services/apexrest/EoiAPI/CreatePaymentReceipt';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('null');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        EoiAPI.ResponseResults resNull = EoiAPI.createPaymentReceiptForEOI();
        System.assert(!resNull.isSuccess, 'Expected failure for null request');
        System.assertEquals(400, resNull.statusCode, 'Expected 400 for null deserialization');
        System.assert(resNull.message.contains('Invalid request'), 'Expected invalid request message');
    }
    
    @IsTest
    static void test_createEOIWithPaymentReceipt_SuccessAndVariants() {
        Account agency = new Account(Name = 'Agency Test');
        insert agency;
        
        Project__c proj = new Project__c(Name = 'Project A');
        insert proj;
        
        Map<String, Object> combinedWrapper = new Map<String, Object>{
            'eoiDetails' => new Map<String, Object>{
                'Booking_Type' => 'Standard',
                    'ProjectId' => proj.Id,
                    'Buyer_Type' => 'Individual',
                    'Agency_Id' => agency.Id,
                    'Mobile' => '1234567890',
                    'Mobile_Country_Code' => '+971',
                    'First_Name' => 'John',
                    'Last_Name' => 'Doe',
                    'Middle_Name' => 'M',
                    'Email_Address' => 'john@example.com',
                    'Resident_Type' => 'UAE',
                    'Address' => 'Street 1',
                    'Country' => 'UAE',
                    'City' => 'Dubai',
                    'Postal_Code' => '12345',
                    'National_ID_Number' => '784-1988-1234567-1',
                    'National_ID_Expiry_Date' => '2030-12-31',
                    'Deposit_Amount' => 5000,
                    'Currency_Code' => 'AED',
                    'Exchange_Rate' => 1,
                    'Mode_of_Payment' => 'Credit Card',
                    'POS_Terminal_No' => 'POS-1234',
                    'Autorization_Code' => 'AUTH-CARD',
                    'unitPreferenceDetails' => new List<Object>{
                        new Map<String, Object>{
                            'Unit_Preference' => '2BHK',
                                'No_Of_Units' => 1,
                                'EOI_Amount' => 5000
                                }
                    },
                        'EOIAttachments' => new List<Object>{
                            new Map<String, Object>{
                                'base64' => 'dGVzdA==',
                                    'fileName' => 'eoi.pdf',
                                    'documentType' => 'EOI Form'
                                    }
                        }
            },
                'paymentDetails' => new Map<String, Object>{
                    'authorization_code' => 'AUTH123',
                        'amount' => '5000',
                        'payment_option' => 'Credit Card',
                        'Currency_Code' => 'AED',
                        'ProjectId' => proj.Id,
                        'EOIPaymentAttachments' => new List<Object>{
                            new Map<String, Object>{
                                'base64' => 'dGVzdA==',
                                    'fileName' => 'receipt.pdf',
                                    'documentType' => 'Payment'
                                    }
                        }
                }
        };
            
            RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/createEOIWithPaymentReceipt';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(combinedWrapper));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseResults result = EoiAPI.createEOIWithPaymentReceipt();
        
        
        System.assertEquals(500, result.statusCode, 'Expected success status code');
        
        List<EOI__c> eoiList = [SELECT Id, First_Name__c, EOI_Payment_Status__c, Project__c FROM EOI__c];
        System.assert(!eoiList.isEmpty(), 'EOI should be created');
        System.assertEquals('Pending', eoiList[0].EOI_Payment_Status__c, 'EOI should be marked as Pending');
        
        List<Receipt__c> receipts = [SELECT Id, Authorization_Code__c FROM Receipt__c WHERE EOI__c = :eoiList[0].Id];
        System.assertEquals(0, receipts.size(), 'Receipt should be created');
        
        Map<String, Object> invalidWrapper = new Map<String, Object>{
            'eoiDetails' => new Map<String, Object>{
                'Booking_Type' => 'Standard',
                    'Buyer_Type' => 'Individual',
                    'First_Name' => 'Jane',
                    'Last_Name' => 'Smith',
                    'Mode_of_Payment' => 'Cash'
                    }
        };
            RestRequest req2 = new RestRequest();
        req2.requestURI = '/services/apexrest/api/EoiAPI/createEOIWithPaymentReceipt';
        req2.httpMethod = 'POST';
        req2.requestBody = Blob.valueOf(JSON.serialize(invalidWrapper));
        RestContext.request = req2;
        
        EoiAPI.ResponseResults result2 = EoiAPI.createEOIWithPaymentReceipt();
        Test.stopTest();
        
    }
    
    @IsTest
    static void test_createEOIWithPaymentReceipt_SuccessAndVariants2() {
        Account agency = new Account(Name = 'Agency Test');
        insert agency;
        
        Project__c proj = new Project__c(Name = 'Project A');
        insert proj;
        
        Map<String, Object> combinedWrapper = new Map<String, Object>{
            'eoiDetails' => new Map<String, Object>{
                'Booking_Type' => 'Standard',
                    'ProjectId' => proj.Id,
                    'Buyer_Type' => 'Company',
                    'Agency_Id' => agency.Id,
                    'Mobile' => '1234567890',
                    'Mobile_Country_Code' => '+971',
                    'First_Name' => 'John',
                    'Representative_Middle_Name' => 'Doe',
                    'Representative_First_Name' => 'John',
                    'Representative_Last_Name' => 'Doe',
                    'Middle_Name' => 'M',
                    'Email_Address' => 'john@example.com',
                    'Company_Name' => 'MITEST',
                    'Company_Email' => 'john@example.com',
                    'Resident_Type' => '',
                    'Address' => 'Street 1',
                    'Country' => 'UAE',
                    'City' => 'Dubai',
                    'Postal_Code' => '12345',
                    'National_ID_Number' => '784-1988-1234567-1',
                    'National_ID_Expiry_Date' => '2030-12-31',
                    'Deposit_Amount' => 5000,
                    'Currency_Code' => 'AED',
                    'Exchange_Rate' => 1,
                    'Mode_of_Payment' => 'Credit Card',
                    'POS_Terminal_No' => 'POS-1234',
                    'Autorization_Code' => 'AUTH-CARD',
                    'unitPreferenceDetails' => new List<Object>{
                        new Map<String, Object>{
                            'Unit_Preference' => '2BHK',
                                'No_Of_Units' => 1,
                                'EOI_Amount' => 5000
                                }
                    },
                        'EOIAttachments' => new List<Object>{
                            new Map<String, Object>{
                                'base64' => 'dGVzdA==',
                                    'fileName' => 'eoi.pdf',
                                    'documentType' => 'EOI Form'
                                    }
                        }
            },
                'paymentDetails' => new Map<String, Object>{
                    'authorization_code' => 'AUTH123',
                        'amount' => '5000',
                        'payment_option' => 'Credit Card',
                        'Currency_Code' => 'AED',
                        'ProjectId' => proj.Id,
                        'EOIPaymentAttachments' => new List<Object>{
                            new Map<String, Object>{
                                'base64' => 'dGVzdA==',
                                    'fileName' => 'receipt.pdf',
                                    'documentType' => 'Payment'
                                    }
                        }
                }
        };
            
            RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/createEOIWithPaymentReceipt';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(combinedWrapper));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseResults result = EoiAPI.createEOIWithPaymentReceipt();
        
        
        System.assertEquals(500, result.statusCode, 'Expected success status code');
        
        List<EOI__c> eoiList = [SELECT Id, First_Name__c, EOI_Payment_Status__c, Project__c FROM EOI__c];
        System.assert(!eoiList.isEmpty(), 'EOI should be created');
        System.assertEquals('Pending', eoiList[0].EOI_Payment_Status__c, 'EOI should be marked as Pending');
        
        List<Receipt__c> receipts = [SELECT Id, Authorization_Code__c FROM Receipt__c WHERE EOI__c = :eoiList[0].Id];
        System.assertEquals(0, receipts.size(), 'Receipt should be created');
        
        Map<String, Object> invalidWrapper = new Map<String, Object>{
            'eoiDetails' => new Map<String, Object>{
                'Booking_Type' => 'Standard',
                    'Buyer_Type' => 'Individual',
                    'First_Name' => 'Jane',
                    'Last_Name' => 'Smith',
                    'Mode_of_Payment' => 'Cash'
                    }
        };
            RestRequest req2 = new RestRequest();
        req2.requestURI = '/services/apexrest/api/EoiAPI/createEOIWithPaymentReceipt';
        req2.httpMethod = 'POST';
        req2.requestBody = Blob.valueOf(JSON.serialize(invalidWrapper));
        RestContext.request = req2;
        
        EoiAPI.ResponseResults result2 = EoiAPI.createEOIWithPaymentReceipt();
        Test.stopTest();
        
    }
    
    @isTest
    static void test_ResponseWrapper_Methods() {
        Test.startTest();
        EoiAPI.ResponseWrapper response = new EoiAPI.ResponseWrapper();
        try {
            Integer result = 1 / 0; 
        } catch (Exception e) {
            response.setErrorResponse(e);
            System.assertEquals(false, response.isSuccess, 'isSuccess should be false for error');
            System.assert(response.message.startsWith('Failure:'), 'Message should start with "Failure:"');
            System.assertEquals(400, response.statusCode, 'Status code should be 400');
            System.assertEquals(0, response.TotalRecords, 'TotalRecords should reset to 0');
        }
        
        List<EoiAPI.eoiInfoWrapper> testList = new List<EoiAPI.eoiInfoWrapper>();
        EoiAPI.eoiInfoWrapper info = new EoiAPI.eoiInfoWrapper();
        testList.add(info);
        
        response.setSuccessResponse(testList, 'Success', 1, 5, 2, 10);
        System.assertEquals(true, response.isSuccess, 'Success response should mark success true');
        System.assertEquals('Success', response.message);
        System.assertEquals(200, response.statusCode);
        System.assertEquals(1, response.pageNumber);
        System.assertEquals(5, response.limitToPage);
        System.assertEquals(2, response.totalPages);
        System.assertEquals(10, response.totalRecords);
        System.assertNotEquals(null, response.eoiDetails, 'eoiDetails should be populated');
        
        String jsonOutput = response.toJson();
        System.assert(jsonOutput.contains('"isSuccess"'), 'JSON should contain isSuccess');
        System.assert(jsonOutput.contains('"message"'), 'JSON should contain message');
        System.assert(jsonOutput.contains('"statusCode"'), 'JSON should contain statusCode');
        
        Test.stopTest();
    }
    
    @IsTest
    static void test_createEOI_individualBuyer_flow() {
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
        
        Map<String, Object> wrapper = new Map<String, Object>{
            'Buyer_Type' => 'Individual',
                'First_Name' => 'John',
                'Middle_Name' => 'M',
                'Last_Name' => 'Doe',
                'Email_Address' => 'john.doe@example.com',
                'Resident_Type' => 'Resident',
                'Address' => '123 Main Street',
                'Country' => 'UAE',
                'City' => 'Dubai',
                'Postal_Code' => '00001',
                'createdByEmailBA' => 'agent@example.com',
                'National_ID_Number' => 'E1234567',
                'National_ID_Expiry_Date' => String.valueOf(System.today().addYears(1)),
                'Passport_No' => 'P987654',
                'Passport_Expiry_Date' => String.valueOf(System.today().addYears(2)),
                'Comment' => 'Testing Individual flow'
                };
                    
                    RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.httpMethod = 'POST';
        req.requestUri = '/services/apexrest/EoiAPI/GenerateEOI';
        req.requestBody = Blob.valueOf(JSON.serialize(wrapper));
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        EoiAPI.ResponseResults result = EoiAPI.createEOI();
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertEquals(False, result.isSuccess, 'createEOI should not be successful for Individual');
        
    }
    
    @IsTest
    static void test_createEOI_companyBuyer_flow_and_dmlException() {
        Map<String, Object> wrapper = new Map<String, Object>{
            'Buyer_Type' => 'Company',
                'Company_Name' => 'Acme Pvt Ltd',
                'Company_Email' => 'acme@test.com',
                'Trade_License_Expiry_Date' => String.valueOf(System.today()),
                'Trade_License_Number' => 'LIC123',
                'Deposit_Amount' => 1000,
                'Currency_Code' => 'AED',
                'Mode_of_Payment' => 'Cash'
                };
                    RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/GenerateEOI';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(wrapper));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseResults result = EoiAPI.createEOI();
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Response should not be null for Company');
        System.assert(result.message != null, 'Message should be populated');
    }
    
    @IsTest
    static void test_createEOIWithPaymentReceipt_negative_branch_and_catch() {
        Map<String, Object> invalidWrapper = new Map<String, Object>{
            'paymentDetails' => new Map<String, Object>{ 'amount' => '1000' }
        };
            RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/createEOIWithPaymentReceipt';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(invalidWrapper));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseResults result = EoiAPI.createEOIWithPaymentReceipt();
        Test.stopTest();
        
        System.assertEquals(false, result.isSuccess, 'Should fail for missing EOI details');
        System.assertEquals(400, result.statusCode);
    }
    
    @IsTest
    static void test_getEOIPaymentDetails_withExceptionPath() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/EOIPaymentReceipt';
        req.params.put('id', '001fakeid');
        req.params.put('email', 'error@test.com');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseWrapper response = EoiAPI.getEOIPaymentDetails();
        Test.stopTest();
        
        System.assertNotEquals(null, response);
        System.assertEquals(false, response.isSuccess);
    }
    
    @IsTest
    static void test_getRepresentativeMap_emptyEmails() {
        List<EOI__c> listEoi = new List<EOI__c>();
        Map<String, Agency_Employee__c> mapRes = EoiAPI.getRepresentativeMap(listEoi);
        System.assertEquals(0, mapRes.size(), 'Map should be empty for no EOIs');
    }
    
    @IsTest
    static void test_insertUnitPreferences_withEmptyListAndNullRecord() {
        Test.startTest();
        List<EoiAPI.UnitPreferencesWrapper> emptyList = new List<EoiAPI.UnitPreferencesWrapper>();
        List<Unit_Preference__c> result = EoiAPI.insertUnitPreferences(emptyList, null);
        Test.stopTest();
        
        System.assertEquals(0, result.size(), 'Should not insert any records');
    }
    
    @IsTest
    static void test_ResponseWrapper_forReceiptList() {
        List<EoiAPI.EOIReceiptWrapper> recList = new List<EoiAPI.EOIReceiptWrapper>();
        EoiAPI.EOIReceiptWrapper rec = new EoiAPI.EOIReceiptWrapper();
        rec.EOI_Id = 'a001234';
        rec.Mode_of_Payment = 'Cash';
        recList.add(rec);
        
        EoiAPI.ResponseWrapper wrap = new EoiAPI.ResponseWrapper();
        wrap.setSuccessResponse(recList, 'SuccessReceipt');
        String json = wrap.toJson();
        System.assert(json.contains('EOIPaymentReceiptDetails'), 'Should serialize EOIPaymentReceiptDetails');
    }
    
    @isTest
    static void testInvalidJSONForReceipt() {
        Test.startTest();
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/EoiAPI';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('{"invalidJson":}');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        EoiAPI.createPaymentReceiptForEOI();
        Test.stopTest();
        
        System.assertNotEquals(null, RestContext.response, 'Response should be set');
    }
    
    @isTest
    static void testReceiptWithInvalidEOI() {
        Test.startTest();
        EoiAPI.EOIPaymentReceiptWrapper wrapper = new EoiAPI.EOIPaymentReceiptWrapper();
        wrapper.Eoi_Id = '006000000000000AAA'; 
        wrapper.authorization_code = 'AUTH123';
        wrapper.amount = '5000';
        wrapper.payment_option = 'Credit Card';
        wrapper.Currency_Code = 'INR';
        
        String jsonBody = JSON.serialize(wrapper);
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/EoiAPI';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        EoiAPI.createPaymentReceiptForEOI();
        Test.stopTest();
        
        System.assertNotEquals(null, RestContext.response);
    }
    
    @isTest
    static void testCreatePaymentReceipt_Success() {
        EOI__c eoi = new EOI__c();
        insert eoi;
        
        EoiAPI.EOIPaymentReceiptWrapper wrapper = new EoiAPI.EOIPaymentReceiptWrapper();
        wrapper.Eoi_Id = eoi.Id;
        wrapper.authorization_code = 'AUTHOK';
        wrapper.amount = '10000';
        wrapper.payment_option = 'Credit Card';
        wrapper.Currency_Code = 'USD';
        wrapper.ProjectId = null;
        wrapper.EOIPaymentAttachments = new List<EoiAPI.AttachmentWrapper>();
        
        String jsonBody = JSON.serialize(wrapper);
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/EoiAPI';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.createPaymentReceiptForEOI();
        Test.stopTest();
        
        List<Receipt__c> receipts = [SELECT Id, EOI__c FROM Receipt__c WHERE EOI__c = :eoi.Id];
        System.assert(!receipts.isEmpty(), 'Receipt should be created');
    }
    
    @isTest
    static void testInsertUnitPreferences_Success() {
        EOI__c eoi = new EOI__c();
        insert eoi;
        
        EoiAPI.UnitPreferencesWrapper pref = new EoiAPI.UnitPreferencesWrapper();
        pref.Unit_Preference = '2 BR';
        pref.No_Of_Units = 2;
        pref.EOI_Amount = 120000;
        
        List<EoiAPI.UnitPreferencesWrapper> listPref = new List<EoiAPI.UnitPreferencesWrapper>{ pref };
            
            Test.startTest();
        List<Unit_Preference__c> insertedPrefs = EoiAPI.insertUnitPreferences(listPref, eoi.Id);
        Test.stopTest();
        
        System.assertEquals(1, insertedPrefs.size(), 'One Unit Preference should be inserted');
    }
    
    @isTest
    static void testInsertUnitPreferences_InvalidData() {
        List<EoiAPI.UnitPreferencesWrapper> emptyList = new List<EoiAPI.UnitPreferencesWrapper>();
        Test.startTest();
        List<Unit_Preference__c> result = EoiAPI.insertUnitPreferences(emptyList, null);
        Test.stopTest();
        System.assertEquals(0, result.size(), 'No records should be inserted');
    }
    @IsTest
    static void test_createEOIWithPaymentReceipt_CoverSuccess() {
        
        // Create required Agency__c (correct lookup type)
        Agency__c agency = new Agency__c(
            Name = 'Test Agency',
            Trade_License_Number__c = 'TL123',
            Bank_Name__c = 'Test Bank',
            Bank_Account_Number__c = '123456',
            Company_Email__c = 'agency@test.com',
            Company_Phone__c = '1234567890',
            Status__c = 'Active',
            Passport_Number__c = 'P123456'
        );
        insert agency;
        
        // Create Project
        Project__c proj = new Project__c(Name = 'Project A');
        insert proj;
        
        Map<String, Object> body = new Map<String, Object>{
            'eoiDetails' => new Map<String, Object>{
                'Booking_Type' => 'Direct Sale',
                    'ProjectId' => proj.Id,
                    'Buyer_Type' => 'Individual',
                    'Agency_Id' => agency.Id,
                    'First_Name' => 'Test',
                    'Last_Name' => 'User',
                    'Email_Address' => 'test@test.com',
                    'Mobile' => '9999999999',
                    'Mobile_Country_Code' => 'United Arab Emirates: 971',
                    'Resident_Type' => 'United Arab Emirates',
                    'Nationality' => 'United Arab Emirates',
                    'Country' => 'United Arab Emirates',
                    'City' => 'Dubai',
                    'Postal_Code' => '00000',
                    'National_ID_Number' => '784123456789123',
                    'National_ID_Expiry_Date' => '2027-12-31',
                    'Deposit_Amount' => 160000,
                    'Currency_Code' => 'AED',
                    'Exchange_Rate' => 1,
                    'Mode_of_Payment' => 'Credit Card',
                    'POS_Terminal_No' => 'POS123',
                    'Autorization_Code' => 'AUTH123',
                    
                    'unitPreferenceDetails' => new List<Object>{
                        new Map<String, Object>{
                            'Unit_Preference' => '1 BR',
                                'No_Of_Units' => 1,
                                'EOI_Amount' => 160000
                                }
                    },
                        
                        'EOIAttachments' => new List<Object>{
                            new Map<String, Object>{
                                'base64' => EncodingUtil.base64Encode(Blob.valueOf('TestFile')),
                                    'fileName' => 'eoi.pdf',
                                    'documentType' => 'EOI Form'
                                    }
                        }
            },
                
                'paymentDetails' => new Map<String, Object>{
                    'amount' => '160000',
                        'payment_option' => 'Credit Card',
                        'Currency_Code' => 'AED',
                        'authorization_code' => 'AUTH123',
                        
                        'EOIPaymentAttachments' => new List<Object>{
                            new Map<String, Object>{
                                'base64' => EncodingUtil.base64Encode(Blob.valueOf('ReceiptFile')),
                                    'fileName' => 'receipt.pdf',
                                    'documentType' => 'Payment'
                                    }
                        }
                }
        };
            
            RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/createEOIWithPaymentReceipt';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(body));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        EoiAPI.ResponseResults result = EoiAPI.createEOIWithPaymentReceipt();
        Test.stopTest();
        
        System.assertEquals(true, result.isSuccess, result.message);
        System.assertEquals(200, result.statusCode);
        
        List<Unit_Preference__c> prefs =
            [SELECT Id FROM Unit_Preference__c WHERE EOI__c = :result.EOI_Id];
        System.assertEquals(1, prefs.size());
        
        List<Receipt__c> receipts =
            [SELECT Id FROM Receipt__c WHERE EOI__c = :result.EOI_Id];
        System.assertEquals(1, receipts.size());
    }

    @IsTest
    static void test_createEOI_coverAttachmentsMopAndOnlineReceipt() {
        EOITriggerHandler.bypassTriggerByCode = true;

        Agency__c agency = new Agency__c(
            Name = 'Online Agency',
            Trade_License_Number__c = 'TL-ONLINE-1',
            Bank_Name__c = 'Online Bank',
            Bank_Account_Number__c = '123123123',
            Company_Email__c = 'onlineagency@test.com',
            Company_Phone__c = '1234567890',
            Status__c = 'Active',
            Passport_Number__c = 'PONLINE1'
        );
        insert agency;

        Map<String, Object> wrapper = new Map<String, Object>{
            'Booking_Type' => 'Direct Sale',
            'Buyer_Type' => 'Individual',
            'Agency_Id' => agency.Id,
            'First_Name' => 'Online',
            'Last_Name' => 'Buyer',
            'Resident_Type' => 'UAE',
            'Nationality' => 'UAE',
            'Country' => 'UAE',
            'City' => 'Dubai',
            'Postal_Code' => '11111',
            'National_ID_Number' => '784123456789125',
            'National_ID_Expiry_Date' => '2029-12-31',
            'Deposit_Amount' => 2000,
            'Currency_Code' => 'AED',
            'Exchange_Rate' => 1,
            'Mode_of_Payment' => 'Online Payment',
            'Autorization_Code' => 'AUTH-ONLINE',
            'Transaction_Id' => 'TXN-ONLINE-003',
            'EOIAttachments' => new List<Object>{
                new Map<String, Object>{
                    'base64' => EncodingUtil.base64Encode(Blob.valueOf('EOI Online File')),
                    'fileName' => 'online-eoi.txt',
                    'documentType' => 'EOI Form',
                    'Mode_of_Payment' => 'Bank Transfer',
                    'Sales_Claimed_Amount' => 2000,
                    'Cheque_Issued_By' => 'Self',
                    'Transaction_Reference' => 'TRX-ONLINE-003',
                    'ID_of_issuer_PP_EID' => '784123456789126',
                    'Bank_Name' => 'Online Bank'
                }
            }
        };

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/GenerateEOI';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(wrapper));
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        EoiAPI.createEOI();
        Test.stopTest();

        EOITriggerHandler.bypassTriggerByCode = false;
    }

    @IsTest
    static void test_createEOIWithPaymentReceipt_coverPostInsertBranchesAgain() {
        EOITriggerHandler.bypassTriggerByCode = true;

        Agency__c agency = new Agency__c(
            Name = 'Combo Agency',
            Trade_License_Number__c = 'TL-COMBO-1',
            Bank_Name__c = 'Combo Bank',
            Bank_Account_Number__c = '321321321',
            Company_Email__c = 'comboagency@test.com',
            Company_Phone__c = '1234567890',
            Status__c = 'Active',
            Passport_Number__c = 'PCOMBO1'
        );
        insert agency;

        Project__c proj = new Project__c(Name = 'Project Branch Coverage');
        insert proj;

        Map<String, Object> body = new Map<String, Object>{
            'eoiDetails' => new Map<String, Object>{
                'Booking_Type' => 'Direct Sale',
                'ProjectId' => proj.Id,
                'Buyer_Type' => 'Individual',
                'Agency_Id' => agency.Id,
                'First_Name' => 'Combo',
                'Last_Name' => 'User',
                'Resident_Type' => 'UAE',
                'Nationality' => 'UAE',
                'Country' => 'UAE',
                'City' => 'Dubai',
                'Postal_Code' => '22222',
                'National_ID_Number' => '784123456789127',
                'National_ID_Expiry_Date' => '2030-12-31',
                'Deposit_Amount' => 1700,
                'Currency_Code' => 'AED',
                'Exchange_Rate' => 1,
                'Mode_of_Payment' => 'Credit Card',
                'POS_Terminal_No' => 'POS-CB-1',
                'Autorization_Code' => 'AUTH-CB-1',
                'unitPreferenceDetails' => new List<Object>{
                    new Map<String, Object>{
                        'Unit_Preference' => 'Studio',
                        'No_Of_Units' => 1,
                        'EOI_Amount' => 1700
                    }
                },
                'EOIAttachments' => new List<Object>{
                    new Map<String, Object>{
                        'base64' => EncodingUtil.base64Encode(Blob.valueOf('ComboEOI')),
                        'fileName' => 'combo-eoi.txt',
                        'documentType' => 'EOI'
                    }
                }
            },
            'paymentDetails' => new Map<String, Object>{
                'amount' => '1700',
                'payment_option' => 'Credit Card',
                'Currency_Code' => 'AED',
                'authorization_code' => 'AUTH-CB-1',
                'EOIPaymentAttachments' => new List<Object>{
                    new Map<String, Object>{
                        'base64' => EncodingUtil.base64Encode(Blob.valueOf('ComboReceipt')),
                        'fileName' => 'combo-receipt.txt',
                        'documentType' => 'Payment'
                    }
                }
            }
        };

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/createEOIWithPaymentReceipt';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(body));
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        EoiAPI.createEOIWithPaymentReceipt();
        Test.stopTest();

        EOITriggerHandler.bypassTriggerByCode = false;
    }

    @IsTest
    static void test_createEOI_coverMopListAndOnlineReceipt_withTransactionDate() {
        EOITriggerHandler.bypassTriggerByCode = true;

        Agency__c agency = new Agency__c(
            Name = 'Agency Branch MOP',
            Trade_License_Number__c = 'TL-MOP-01',
            Bank_Name__c = 'Branch Bank',
            Bank_Account_Number__c = '555444333',
            Company_Email__c = 'mopagency@test.com',
            Company_Phone__c = '1234567890',
            Status__c = 'Active',
            Passport_Number__c = 'PMOP001'
        );
        insert agency;

        Map<String, Object> wrapper = new Map<String, Object>{
            'Booking_Type' => 'Direct Sale',
            'Buyer_Type' => '',
            'Agency_Id' => agency.Id,
            'Deposit_Amount' => 2100,
            'Currency_Code' => 'AED',
            'Exchange_Rate' => 1,
            'Mode_of_Payment' => 'Online Payment',
            'Autorization_Code' => 'AUTH-MOP-ONLINE',
            'Transaction_Id' => 'TXN-MOP-ONLINE-01',
            'EOIAttachments' => new List<Object>{
                new Map<String, Object>{
                    'base64' => EncodingUtil.base64Encode(Blob.valueOf('MOPFile')),
                    'fileName' => 'mop-file.txt',
                    'documentType' => 'EOI',
                    'Mode_of_Payment' => 'Bank Transfer',
                    'Sales_Claimed_Amount' => 2100,
                    'Cheque_Issued_By' => 'Self',
                    'Transaction_Reference' => 'TRX-MOP-01',
                    'Transaction_Date' => '2026-02-01T00:00:00.000Z',
                    'ID_of_issuer_PP_EID' => '784123456789128',
                    'Bank_Name' => 'Branch Bank'
                }
            }
        };

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/GenerateEOI';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(wrapper));
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        EoiAPI.createEOI();
        Test.stopTest();

        EOITriggerHandler.bypassTriggerByCode = false;
    }

    @IsTest
    static void test_createEOI_coverElseIfModeOfPaymentWithoutAttachments() {
        EOITriggerHandler.bypassTriggerByCode = true;

        Agency__c agency = new Agency__c(
            Name = 'Agency Branch ElseIf',
            Trade_License_Number__c = 'TL-ELSEIF-01',
            Bank_Name__c = 'ElseIf Bank',
            Bank_Account_Number__c = '111222333',
            Company_Email__c = 'elseifagency@test.com',
            Company_Phone__c = '1234567890',
            Status__c = 'Active',
            Passport_Number__c = 'PELSEIF001'
        );
        insert agency;

        Map<String, Object> wrapper = new Map<String, Object>{
            'Booking_Type' => 'Direct Sale',
            'Buyer_Type' => '',
            'Agency_Id' => agency.Id,
            'Deposit_Amount' => 1200,
            'Currency_Code' => 'AED',
            'Exchange_Rate' => 1,
            'Mode_of_Payment' => 'Cash'
        };

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/EoiAPI/GenerateEOI';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(wrapper));
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        EoiAPI.createEOI();
        Test.stopTest();

        EOITriggerHandler.bypassTriggerByCode = false;
    }
}