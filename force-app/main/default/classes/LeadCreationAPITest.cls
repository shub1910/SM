@isTest
public class LeadCreationAPITest {
    public class RequestBodyData {
        String saluation;
        String firstName;
        String middleName;
        String lastName;
        String fullNameInArabic;
        String birthdate;
        String gender;
        String maritalStatus;
        String mobileCountryCode;
        String mobile;
        String email;
        
        String Budget;
        String propertyRequirement;
        String PropertyStage;
        
        String LocationConstraints;
        string StateProvince;
        String CallBackDateTime;
        String Description;
        
        String CompanyName;
        String TradeLicenseNumber;
        String TradeLicenseExpiryDate;
        
        String EmiratesId;
        String eidExpiryDate;
        String nationality;
        String passport;
        String passportExpiryDate;
        String PassportIssuePlace;
        
        
    }
    @IsTest
    static void testSuccessfulLeadCreation() {
        // Prepare test data
        List<RequestBodyData> requestList = new List<RequestBodyData>();
        RequestBodyData reqData = new RequestBodyData();
        reqData.saluation = 'Mr.';
        reqData.email = 'test@test.com';
        reqData.firstName = 'John';
        reqData.lastName = 'Doe';
        reqData.gender = 'Male';
        reqData.fullNameInArabic = 'جون دو';
        reqData.birthdate = '01/02/1995';
        reqData.mobileCountryCode = '+971';
        reqData.mobile = '501234567';
        reqData.nationality = 'UAE';
        reqData.passport = 'P123456';
        reqData.passportExpiryDate = '01/01/2026';
        reqData.PassportIssuePlace = 'Dubai';
        reqData.EmiratesId = 'EID123456';
        reqData.eidExpiryDate = '01/01/2026';
        reqData.Budget = '500000';
        reqData.propertyRequirement = 'Apartment';
        reqData.propertyStage = 'Interested';
        reqData.StateProvince = 'Dubai';
        reqData.locationConstraints = 'Near Metro';
        reqData.callBackDateTime = '10/14/2024 11:46:12 PM';
        reqData.Description = 'Looking for a 2-bedroom apartment.';
        reqData.CompanyName = 'ABC Corp';
        reqData.TradeLicenseNumber = '12345';
        reqData.TradeLicenseExpiryDate = '2025-01-01';
        requestList.add(reqData);
        
        // Create test request
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        LeadCreationAPI.LeadCreationAPIMethod();
        Test.stopTest();
     
    }
    
    @IsTest
    static void testLeadCreationWithMissingEmail() {
        // Prepare test data with missing email
        List<RequestBodyData> requestList = new List<RequestBodyData>();
        RequestBodyData reqData = new RequestBodyData();
        reqData.firstName = 'John';
        reqData.lastName = 'Doe';
        requestList.add(reqData);
        
        // Create test request
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        LeadCreationAPI.LeadCreationAPIMethod();
        Test.stopTest();
        
        // Verify response
        List<LeadCreationAPI.ResponseWrapper> response = (List<LeadCreationAPI.ResponseWrapper>)JSON.deserialize(
            RestContext.response.responseBody.toString(), 
            List<LeadCreationAPI.ResponseWrapper>.class
        );
        
        System.assertEquals(1, response.size(), 'Should have one response');
        System.assertEquals('Failure', response[0].status, 'Status should be Failure');
        System.assertEquals(400, response[0].statusCode, 'Status code should be 400');
    }
    
    @IsTest
    static void testLeadCreationWithInvalidData() {
        // Prepare test data with invalid date format
        List<RequestBodyData> requestList = new List<RequestBodyData>();
        RequestBodyData reqData = new RequestBodyData();
        reqData.email = 'test@test.com';
        reqData.birthdate = 'invalid-date'; // Invalid date format
        requestList.add(reqData);
        
        // Create test request
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        LeadCreationAPI.LeadCreationAPIMethod();
        Test.stopTest();
        
        // Verify response
        List<LeadCreationAPI.ResponseWrapper> response = (List<LeadCreationAPI.ResponseWrapper>)JSON.deserialize(
            RestContext.response.responseBody.toString(), 
            List<LeadCreationAPI.ResponseWrapper>.class
        );
        
        System.assertEquals(1, response.size(), 'Should have one response');
        System.assertEquals('Failure', response[0].status, 'Status should be Failure');
        System.assertEquals(400, response[0].statusCode, 'Status code should be 400');
    }
    
    @IsTest
    static void testBulkLeadCreation() {
        // Prepare multiple test records
        List<RequestBodyData> requestList = new List<RequestBodyData>();
        for(Integer i = 0; i < 5; i++) {
            RequestBodyData reqData = new RequestBodyData();
            reqData.email = 'test' + i + '@test.com';
            reqData.firstName = 'Test' + i;
            reqData.lastName = 'User' + i;
            reqData.birthdate = '1990-01-01';
            requestList.add(reqData);
        }
        
        // Create test request
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        LeadCreationAPI.LeadCreationAPIMethod();
        Test.stopTest();
        
        // Verify response
        List<LeadCreationAPI.ResponseWrapper> response = (List<LeadCreationAPI.ResponseWrapper>)JSON.deserialize(
            RestContext.response.responseBody.toString(), 
            List<LeadCreationAPI.ResponseWrapper>.class
        );
        
    }
}