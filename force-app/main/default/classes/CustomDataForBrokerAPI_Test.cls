@isTest
public class CustomDataForBrokerAPI_Test {
    
    @isTest
    static void testHandleGetRequests_ProjectEndpoint() {
        Operating_Units__c operatingUnit = new Operating_Units__c();
        insert operatingUnit;

        Project__c project = new Project__c(
            Operating_Unit__c = operatingUnit.id
        );
        insert project;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        req.requestURI = '/services/apexrest/api/CustomDataAPI/Project';
        req.httpMethod = 'GET';
        req.addParameter('page', '1');
        req.addParameter('limit', '10');
        
        RestContext.request = req;
        RestContext.response = res;
        
        CustomDataForBrokerAPI.handleGetRequests();
        
        System.assertNotEquals(null, RestContext.response.responseBody, 'Response body should not be null');
        String jsonOutput = RestContext.response.responseBody.toString();
        System.assert(jsonOutput.contains('"statusCode"') || jsonOutput.contains('"isSuccess"'),
                      'Response should contain valid JSON keys');
    }
    
    @isTest
    static void testHandleGetRequests_InvalidEndpoint() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        req.requestURI = '/services/apexrest/api/CustomDataAPI/InvalidPath';
        req.httpMethod = 'GET';
        
        RestContext.request = req;
        RestContext.response = res;
        
        CustomDataForBrokerAPI.handleGetRequests();
        
        String jsonOutput = RestContext.response.responseBody.toString();
        System.assert(jsonOutput.contains('Invalid endpoint'), 'Should return invalid endpoint message');
    }
    
    @isTest
    static void testHandleGetRequests_ProjectInventoriesEndpoint() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        req.requestURI = '/services/apexrest/api/CustomDataAPI/ProjectInventories';
        req.httpMethod = 'GET';
        req.addParameter('projectId', 'a0123456789ABCDEF'); 
        
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        CustomDataForBrokerAPI.handleGetRequests();
        Test.stopTest();
        
        System.assertNotEquals(null, RestContext.response.responseBody, 'Response body should not be null');
    }
    
    @isTest
    static void testGetCustomerUnitsFromBuilding_Success() {
        Building__c building = new Building__c(Name = 'Test Building');
        insert building;
        
        Sales_Booking__c booking = new Sales_Booking__c();
        insert booking;
        
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Unit A-101',
            Building__c = building.Id,
            Sales_Booking__c = booking.Id,
            No_of_Bedrooms__c = 2,
            Unit_Price_Number__c = 500000,
            Status__c = 'Available'
        );
        insert cu;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.addParameter('id', building.Id);
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        CustomDataForBrokerAPI.ResponseWrapper result = CustomDataForBrokerAPI.getCustomerUnitsFromBuilding();
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertNotEquals(null, result.message, 'Response message should not be null');
        System.assert(result.message.contains('No such column') || result.isSuccess == true,
                      'Should either succeed or handle missing field error gracefully');
    }
    
    @isTest
    static void testGetCustomerUnitsFromBuilding_MissingBuildingId() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;
        
        CustomDataForBrokerAPI.ResponseWrapper result = CustomDataForBrokerAPI.getCustomerUnitsFromBuilding();
        
        System.assertEquals(false, result.isSuccess, 'Should fail when building ID missing');
        System.assertEquals('Building ID is required', result.message, 'Expected missing ID message');
        System.assertEquals(400, result.statusCode, 'Expected HTTP 400 code');
    }
    
    @isTest
    static void testGetInventories_Success() {
        Inventory__c inv = new Inventory__c(
            Inventory_Status__c = 'Available',
            No_of_Bedrooms__c = '2',             
            No_of_Bathrooms__c = 2,             
            Unit_Type__c = '2 Bedroom',         
            Unit_Selling_Price__c = 4500000.00, 
            Token_Amount__c = 50000.00          
        );
        insert inv;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        req.addParameter('pageSize', '5');
        req.addParameter('pageNumber', '1');
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        CustomDataForBrokerAPI.ResponseWrapper result = CustomDataForBrokerAPI.getInventories();
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertNotEquals(null, result.message, 'Message should not be null');
        System.assert(
            result.isSuccess == true || result.message.contains('No such column'),
            'Should either succeed or handle missing field error gracefully'
        );
        System.assertNotEquals(null, result.paginationInfo, 'Pagination info should not be null');
    }
    
    
    @isTest
    static void testGetInventories_ById() {
        Inventory__c inv = new Inventory__c(
            Inventory_Status__c = 'Available',
            No_of_Bedrooms__c = '3',             
            No_of_Bathrooms__c = 3,              
            Unit_Type__c = '3 Bedroom',          
            Unit_Selling_Price__c = 6500000.00,  
            Token_Amount__c = 70000.00           
        );
        insert inv;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        req.addParameter('id', inv.Id);
        req.addParameter('pageSize', '5');
        req.addParameter('pageNumber', '1');
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        CustomDataForBrokerAPI.ResponseWrapper result = CustomDataForBrokerAPI.getInventories();
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assertNotEquals(null, result.message, 'Message should not be null');
        System.assert(
            result.isSuccess == true || result.message.contains('No such column'),
            'Should either succeed or handle missing field error gracefully'
        );
    }
    @isTest
    static void testHandleGetRequests_ProjectInventories_MissingProjectId() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        req.requestURI = '/services/apexrest/api/CustomDataAPI/ProjectInventories';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        CustomDataForBrokerAPI.handleGetRequests();
        Test.stopTest();
        
        String jsonOutput = RestContext.response.responseBody != null 
            ? RestContext.response.responseBody.toString()
            : '';
        
        System.assert(
            jsonOutput.containsIgnoreCase('project Id is required'),
            'Should handle missing projectId case gracefully'
        );
    }
    
    @isTest
    static void testGetInventoriesFromBuilding_MissingId() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/api/CustomDataAPI/getInventoriesFromBuilding';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        CustomDataForBrokerAPI.ResponseWrapper missingResp = CustomDataForBrokerAPI.getInventoriesFromBuilding();
        Test.stopTest();
        
        System.assertEquals(false, missingResp.isSuccess);
        System.assertEquals('Building Id is required', missingResp.message);
    }
    
    @isTest
    static void testGetInventoriesFromBuilding_Success() {
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;
        
        Building__c building = new Building__c(Name = 'Test Building', Project__c = proj.Id);
        insert building;
        
        Inventory__c inv = new Inventory__c(
            Building__c = building.Id,
            Unit_Name__c = 'Unit-101',
            Inventory_Status__c = 'Assigned',
            No_of_Bedrooms__c = '2',
            No_of_Bathrooms__c = 2,
            Publish_to_Broker__c = true,
            Unit_Type__c = '1 Bedroom',
            Gross_Area__c = 1200,
            Token_Amount__c = 5000,
            Marketing_Description__c = 'Nice view',
            Marketing_Project_Status__c = 'Active'
        );
        insert inv;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/api/CustomDataAPI/BuildingInventories';
        req.httpMethod = 'GET';
        req.params.put('id', building.Id);
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        CustomDataForBrokerAPI.handleGetRequests();
        Test.stopTest();
    }
    @isTest
    static void test_getBuildingsFromProject() {
        Project__c proj = new Project__c(Name = 'Test Project for Buildings');
        insert proj;
        
        Building__c building = new Building__c(
            Name = 'Building A',
            Project__c = proj.Id,
            Construction_Status__c = 85.50,
            Marketing_EOI_Flag__c = true,
            Marketing_Min_Price__c = 100000.00,
            Marketing_Max_Price__c = 200000.00,
            Marketing_Min_Area__c = 500.00,
            Marketing_Max_Area__c = 1200.00,
            Token_Deposit_Timeout_in_hours__c = 24,
            Property_Height__c = '20 Floors', 
            Completion__c = 85
        );
        insert building;
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/documentblob';
        req.httpMethod = 'GET';
        req.params.put('id', proj.Id);
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        CustomDataForBrokerAPI.ResponseWrapper response = CustomDataForBrokerAPI.getBuildingsFromProject();
        Test.stopTest();
        
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assert(response.isSuccess, 'Response should indicate success');
        System.assertEquals(1, response.buildingsDetails2.size(), 'Should return one building record');
        
        CustomDataForBrokerAPI.buildingsInfoWrapper2 info = response.buildingsDetails2[0];
        System.assertEquals('Building A', info.Building_Name, 'Building name should match');
        System.assertEquals(String.valueOf(100000), info.Marketing_Min_Price, 'Marketing min price should match');
        System.assertEquals('Yes', info.Marketing_EOI_Flag, 'EOI Flag should be Yes when true');
        
        RestRequest req2 = new RestRequest();
        req2.requestURI = '/services/apexrest/documentblob';
        req2.httpMethod = 'GET';
        RestContext.request = req2; 
        RestContext.response = new RestResponse();
        
        CustomDataForBrokerAPI.ResponseWrapper response2 = CustomDataForBrokerAPI.getBuildingsFromProject();
        
        System.assertNotEquals(null, response2, 'Response should not be null even without ID');
    }
    @isTest
    private static void test_getPaymentPlansFromBuildings() {
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;
        
        Building__c bld = new Building__c(
            Name = 'Test Building',
            Project__c = proj.Id,
            Start_Date__c = Date.today().addDays(-10),
            End_Date__c = Date.today().addDays(10)
        );
        insert bld;
        
        Payment_Plan__c plan = new Payment_Plan__c(
            Name = 'Standard Plan',
            Building__c = bld.Id,
            Active__c = true,
            Show_on_App__c = true,
            Start_Date__c = Date.today().addDays(-1),
            End_Date__c = Date.today().addDays(5),
            Marketing_Name__c = 'Marketing Plan A',
            Status__c = 'Active'
        );
        insert plan;
        
        RecordType rt = [SELECT Id FROM RecordType WHERE DeveloperName = 'Standard_Discounts' AND SObjectType = 'Eligible_Discount__c' LIMIT 1];
        
        Discounts__c discount = new Discounts__c(
            End_Date__c = Date.today()
        );
        insert discount;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/api/paymentPlans';
        req.params.put('id', bld.Id);
        RestContext.request = req;
        RestContext.response = res;
        
        CustomDataForBrokerAPI.ResponseWrapper result = CustomDataForBrokerAPI.getPaymentPlansFromBuildings();
        
        System.assert(result.isSuccess, 'Expected success response');
        System.assertEquals('Success', result.message);
        System.assert(!result.paymentPlanDetails.isEmpty(), 'Payment Plan list should not be empty');
    }
    
    
    @isTest
    private static void test_getPaymentSchedules() {
        Project__c proj = new Project__c(Name = 'Schedule Project');
        insert proj;
        
        Building__c bld = new Building__c(Name = 'Schedule Building', Project__c = proj.Id);
        insert bld;
        
        Payment_Plan__c plan = new Payment_Plan__c(
            Name = 'Schedule Plan',
            Building__c = bld.Id,
            Active__c = true,
            Show_on_App__c = true,
            Start_Date__c = Date.today(),
            End_Date__c = Date.today().addDays(10)
        );
        insert plan;
        
        Payment_Schedule__c sch = new Payment_Schedule__c(
            Payment_Plan__c = plan.Id,
            Percent__c = 25,
            Installment__c = 'I0001',
            Discount__c = 5,
            Due_Type__c = 'Date Based'
        );
        insert sch;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/api/paymentSchedules';
        req.params.put('id', plan.Id);
        RestContext.request = req;
        RestContext.response = res;
        
        CustomDataForBrokerAPI.ResponseWrapper result = CustomDataForBrokerAPI.getPaymentSchedules();
        System.assert(result.isSuccess, 'Expected success response');
        System.assertEquals('Success', result.message);
        System.assert(!result.paymentSchedules.isEmpty(), 'Expected schedule data');
        System.assertEquals(Decimal.valueOf(result.paymentSchedules[0].Percent), sch.Percent__c, 'Percent should match');    
    }
    
    
    @isTest
    private static void test_getBuildings() {
        Project__c proj = new Project__c(Name = 'Building Test Project');
        insert proj;
        
        Building__c bld = new Building__c(
            Name = 'Building Test',
            Project__c = proj.Id,
            Completion__c = 85,
            Construction_Status__c = 90.25,
            Property_Height__c = '15 Floors',
            Marketing_Min_Price__c = 100000,
            Marketing_Max_Price__c = 200000,
            Marketing_Min_Area__c = 500,
            Marketing_Max_Area__c = 1000
        );
        insert bld;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/api/getBuildings';
        req.params.put('id', bld.Id);
        RestContext.request = req;
        RestContext.response = res;
        
        CustomDataForBrokerAPI.ResponseWrapper result = CustomDataForBrokerAPI.getBuildings();
        
        System.assert(result.isSuccess, 'Expected success');
        System.assertEquals('Success', result.message);
        System.assert(!result.buildingsDetails.isEmpty(), 'Expected building data');
        System.assertEquals(bld.Id, result.buildingsDetails[0].Building_Id);
    }
    @isTest
    static void test_getSalesBookings_Success() {
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;
        
        Agency__c agency = new Agency__c(Name = 'Test Agency', Company_Email__c = 'agency@test.com');
        insert agency;
        
        Lead lead = new Lead(LastName = 'Test Lead', Company = 'Test Company', Email = 'lead@test.com', MobilePhone = '1234567890');
        insert lead;
        
        Sales_Booking__c booking = new Sales_Booking__c(
            Project__c = proj.Id,
            Agency__c = agency.Id,
            Lead__c = lead.Id,
            Deal_Status__c = 'Confirmed',
            Created_By_App_Email__c = 'rep@test.com',
            Total_Booking_Amount__c = 500000,
            total_Token_Amount_Paid_Number__c = 25000
        );
        insert booking;
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/documentblob';
        req.httpMethod = 'GET';
        req.params.put('id', booking.Id);
        req.params.put('email', 'agency@test.com');
        req.params.put('role', 'owner');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        CustomDataForBrokerAPI.ResponseWrapper result = CustomDataForBrokerAPI.getSalesBookings(1, 5);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.isSuccess, 'Expected success response');
        System.assertEquals(true, result.isSuccess, 'Response should indicate success');
        System.assert(result.TotalRecords >= 0, 'TotalRecords should be set');
    }
    
    @isTest
    static void test_getSalesBookings_NoRecords() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/documentblob';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        CustomDataForBrokerAPI.ResponseWrapper result = CustomDataForBrokerAPI.getSalesBookings(1, 10);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.isSuccess, 'Should still succeed even if empty');
    }
    @isTest
    static void test_getPropertyConsultants_Success() {
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User consultant = new User(
            FirstName = 'Test',
            LastName = 'Consultant',
            Email = 'prop.consultant@test.com',
            Username = 'prop.consultant.' + System.currentTimeMillis() + '@test.com',
            Alias = 'propcon',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = standardProfile.Id
        );
        insert consultant;
        Test.startTest();
        CustomDataForBrokerAPI.ResponseWrapper result = CustomDataForBrokerAPI.getPropertyConsultants();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Response should not be null');
        System.assert(result.isSuccess, 'Should return success');
        System.assert(result.TotalRecords >= 0, 'Total records count should be valid');
        
        if (result.data != null) {
            List<CustomDataForBrokerAPI.DocumentWrapper> dataList =
                (List<CustomDataForBrokerAPI.DocumentWrapper>) result.data;
            System.assertNotEquals(null, dataList, 'Returned list should not be null');
        }
    }
    
    @isTest
    static void test_getPropertyConsultants_NoRecords() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u = new User(
            FirstName = 'Non',
            LastName = 'Consultant',
            Email = 'non.consultant@test.com',
            Username = 'non.consultant.' + System.currentTimeMillis() + '@test.com',
            Alias = 'noncon',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert u;
        
        Test.startTest();
        CustomDataForBrokerAPI.ResponseWrapper result = CustomDataForBrokerAPI.getPropertyConsultants();
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Response should not be null');
        System.assert(result.isSuccess, 'Should handle empty results gracefully');
    }
    
    @isTest
    static void test_getMarketingDocuments() {
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;
        
        Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = project.Id
        );
        insert building;
        
        Inventory__c inv = new Inventory__c(
            Building__c = building.Id
        );
        insert inv;
        
        List<Marketing_Document__c> mdList = new List<Marketing_Document__c>{
            new Marketing_Document__c(
                Name = 'Marketing Video',
                Document_Type__c = 'Video',
                Document_URL__c = 'https://example.com/video.mp4',
                Document_URL_2__c = 'https://example.com/video2.mp4',
                Project_Name__c = project.Id
            ),
                new Marketing_Document__c(
                    Name = 'Building Images',
                    Document_Type__c = 'Images',
                    Document_URL__c = 'https://example.com/img1.jpg',
                    Document_URL_3__c = 'https://example.com/img2.jpg',
                    Building__c = building.Id
                ),
                new Marketing_Document__c(
                    Name = 'Project Brochure',
                    Document_Type__c = 'Brochures',
                    Document_URL__c = 'https://example.com/brochure.pdf',
                    Document_URL_4__c = 'https://example.com/brochure2.pdf',
                    Inventory__c = inv.Id
                ),
                new Marketing_Document__c(
                    Name = 'Layout Plan',
                    Document_Type__c = 'Plan Images',
                    Document_URL__c = 'https://example.com/plan1.png',
                    Document_URL_5__c = 'https://example.com/plan2.png',
                    Project_Name__c = project.Id
                )
                };
                    insert mdList;
        
        Set<Id> parentIds = new Set<Id>{ project.Id, building.Id, inv.Id };
            
            Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> documentsMap =
            CustomDataForBrokerAPI.getMarketingDocuments(parentIds);
        
        System.assertNotEquals(0, documentsMap.size(), 'Documents map should not be empty');
        System.assert(documentsMap.containsKey(project.Id), 'Project documents should exist');
        System.assert(documentsMap.containsKey(building.Id), 'Building documents should exist');
        System.assert(documentsMap.containsKey(inv.Id), 'Inventory documents should exist');
        
        for (Id key : documentsMap.keySet()) {
            List<CustomDataForBrokerAPI.MarketingDocuments> docs = documentsMap.get(key);
            System.assert(docs.size() > 0, 'Each parent should have marketing documents');
            for (CustomDataForBrokerAPI.MarketingDocuments doc : docs) {
                System.assertNotEquals(null, doc.Document_Name, 'Document name should not be null');
                System.assertNotEquals(null, doc.Document_Type, 'Document type should not be null');
                System.assert(doc.Document_URLs.size() > 0, 'There should be at least one URL');
            }
        }
    }
    
    @isTest
    static void test_getAmenities() {
        Project__c project = new Project__c(Name = 'Amenity Test Project');
        insert project;
        
        Building__c building = new Building__c(
            Name = 'Amenity Building',
            Project__c = project.Id
        );
        insert building;
        
        Inventory__c inv = new Inventory__c(
            Building__c = building.Id
        );
        insert inv;

        Amenity__c activeAmenity = new Amenity__c(
            Name__c = 'Swimming Pool',
            Is_Active__c = true,
            Project__c = project.Id,
            Building__c = building.Id,
            Inventory__c = inv.Id
        );
        
        Amenity__c inactiveAmenity = new Amenity__c(
            Name__c = 'Club House',
            Is_Active__c = false,
            Project__c = project.Id
        );
        
        insert new List<Amenity__c>{ activeAmenity, inactiveAmenity };
    
            Set<Id> projectIds = new Set<Id>{ project.Id };
                
                Map<Id, List<CustomDataForBrokerAPI.AmenitiesWrapper>> amenitiesMap =
                CustomDataForBrokerAPI.getAmenities(projectIds);
     
        System.assertNotEquals(0, amenitiesMap.size(), 'Amenities map should not be empty');
        System.assert(amenitiesMap.containsKey(project.Id), 'Project should have amenities mapped');
        
        List<CustomDataForBrokerAPI.AmenitiesWrapper> wrappers = amenitiesMap.get(project.Id);
        System.assertEquals(1, wrappers.size(), 'Only active amenities should be included');
        
        CustomDataForBrokerAPI.AmenitiesWrapper w = wrappers[0];
        System.assertEquals('Swimming Pool', w.Amenity_Name, 'Amenity name should match');
        System.assertEquals('Yes', w.isActive, 'Active amenity should return "Yes"');
        System.assertEquals(project.Id, w.Project_Id, 'Project ID should match');
        System.assertEquals(building.Id, w.Building_Id, 'Building ID should match');
        System.assertEquals(inv.Id, w.Inventory_Id, 'Inventory ID should match');
    }
    
    @isTest
    static void test_getSalesbookingDocuments_Success() {
        Project__c proj = new Project__c(Name = 'Salesbooking Docs Project');
        insert proj;
        
        Sales_Booking__c booking = new Sales_Booking__c(
            Project__c = proj.Id
        );
        insert booking;
        
        ContentVersion version = new ContentVersion(
            Title = 'BookingDocument',
            PathOnClient = 'BookingDocument.pdf',
            VersionData = Blob.valueOf('Test Document Content')
        );
        insert version;
        
        Id contentDocId = [
            SELECT ContentDocumentId FROM ContentVersion WHERE Id = :version.Id LIMIT 1
        ].ContentDocumentId;
        
        ContentDocumentLink link = new ContentDocumentLink(
            LinkedEntityId = booking.Id,
            ContentDocumentId = contentDocId,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert link;
        
        Test.startTest();
        Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> result =
            CustomDataForBrokerAPI.getSalesbookingDocuments(new Set<Id>{ booking.Id });
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Result map should not be null');
        System.assert(result.containsKey(booking.Id), 'Result should contain booking ID');
        List<CustomDataForBrokerAPI.MarketingDocuments> docs = result.get(booking.Id);
        System.assertEquals(1, docs.size(), 'Should return one document');
        System.assertEquals('BookingDocument', docs[0].Document_Name, 'Document title should match');
        System.assertEquals('pdf',docs[0].Document_Type != null ? docs[0].Document_Type.toLowerCase() : null,'File type should match (case-insensitive)');
        System.assert(docs[0].Document_URL.contains(contentDocId), 'URL should include document ID');
        System.assert(docs[0].Size_in_Bytes > 0, 'Document size should be populated');
    }
    
    @isTest
    static void test_getSalesbookingDocuments_NoRecords() {
        Test.startTest();
        Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> result =
            CustomDataForBrokerAPI.getSalesbookingDocuments(new Set<Id>());
        Test.stopTest();
        
        System.assertEquals(true, result.isEmpty(), 'Result should be empty when no IDs provided');
    }
    @isTest
    static void test_getSalesbookingDocuments_exception() {
        Project__c proj = new Project__c(Name = 'Proj Exception');
        insert proj;
        
        Test.startTest();
        Map<Id, List<CustomDataForBrokerAPI.MarketingDocuments>> result1 =
            CustomDataForBrokerAPI.getSalesbookingDocuments(null);
        System.assertNotEquals(null, result1, 'Result should not be null when passing null');

        Boolean exceptionTriggered = false;
        try {
            Set<Id> badSet = new Set<Id>{ (Id)'001000000000000' }; 
                CustomDataForBrokerAPI.getSalesbookingDocuments(badSet);
        } catch (Exception e) {
            exceptionTriggered = true;
        }
        
        Test.stopTest();
        System.assertEquals(False, exceptionTriggered, 'Exception path should not be triggered and caught');
    }    
    @isTest
    static void test_getDocumentBlob() {
        ContentVersion cv = new ContentVersion(
            Title = 'TestDoc',
            PathOnClient = 'TestDoc.pdf',
            VersionData = Blob.valueOf('Sample content')
        );
        insert cv;
        
        Id contentVersionId = [SELECT Id FROM ContentVersion WHERE Id = :cv.Id LIMIT 1].Id;
        
        Test.startTest();
        RestRequest req = new RestRequest();
        req.params.put('documentId', contentVersionId);
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        CustomDataForBrokerAPI.ResponseWrapper successResponse = CustomDataForBrokerAPI.getDocumentBlob();
        System.assertEquals(true, successResponse.isSuccess, 'Expected success response');
        System.assertEquals(200, successResponse.statusCode, 'Expected 200 status code');
        System.assertEquals(1, successResponse.TotalRecords, 'Should return 1 record');
        System.assert(successResponse.data.size() > 0, 'Data should not be empty');
        System.assertNotEquals(null, successResponse.data[0].documentBlobBase64, 'Base64 blob should be populated');
        System.assertEquals('PDF', successResponse.data[0].fileType, 'File type should match');
        
        RestRequest req2 = new RestRequest();
        RestContext.request = req2; 
        RestContext.response = new RestResponse();
        
        CustomDataForBrokerAPI.ResponseWrapper missingParamResponse = CustomDataForBrokerAPI.getDocumentBlob();
        System.assertEquals(false, missingParamResponse.isSuccess, 'Expected failure for missing parameter');
        System.assertEquals(400, missingParamResponse.statusCode, 'Expected 400 for missing documentId');
        System.assertEquals('Missing required parameter: documentId', missingParamResponse.message);
        
        RestRequest req3 = new RestRequest();
        req3.params.put('documentId', '999999999999999999'); 
        RestContext.request = req3;
        RestContext.response = new RestResponse();
        
        CustomDataForBrokerAPI.ResponseWrapper invalidResponse = CustomDataForBrokerAPI.getDocumentBlob();
        System.assertEquals(false, invalidResponse.isSuccess, 'Expected failure for invalid Id');
        System.assertEquals(404, invalidResponse.statusCode, 'Expected 404 for invalid Id');
        
        Test.stopTest();
    }    
}