@IsTest
private class CommissionVisibilityAPITest {

    @TestSetup
    static void makeData(){
        Profile userProfile = [SELECT Id FROM Profile WHERE Name = 'Sales Executive' LIMIT 1];

        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + System.currentTimeMillis() + '@example.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = userProfile.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;

        Agency__c agency=new Agency__c(Name='Test Agency');
        Insert agency;
    }

    private static CommissionVisibilityAPI.ResponseWrapper sendRequest(String commissionId, Boolean flag) {
        CommissionVisibilityAPI.RequestWrapper input = new CommissionVisibilityAPI.RequestWrapper();
        input.commissionId = commissionId;
        input.visibilityFlag = flag;

        RestContext.request = new RestRequest();
        RestContext.request.requestUri = '/services/apexrest/api/CommissionVisibility/';
        RestContext.request.httpMethod = 'PATCH';
        RestContext.request.requestBody = Blob.valueOf(JSON.serialize(input));

        RestContext.response = new RestResponse();
        CommissionVisibilityAPI.updateLimitVisibility();
        String respBody = RestContext.response.responseBody != null ? RestContext.response.responseBody.toString() : '{}';
        return (CommissionVisibilityAPI.ResponseWrapper) JSON.deserialize(respBody, CommissionVisibilityAPI.ResponseWrapper.class);
    }

    @IsTest
    static void testPositiveCase() {
        User propertyUser=[Select Id from User limit 1];
        Agency__c agencyUser=[Select Id from Agency__c limit 1];

        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        Commission_Detail__c com = new Commission_Detail__c(Sales_Booking__c = sb.Id, Status__c = 'New',PC_Commission__c =2000,VP_of_Sales_Amount__c=2000,Sales_Director_Amount__c=2000, Broker_Commission_Amount__c=2000, Prop_Consultant__c=propertyUser.Id , Sales_VP__c= propertyUser.Id, Sales_Director_User__c= propertyUser.Id, Agency__c= agencyUser.Id);
        insert com;

        CommissionVisibilityAPI.ResponseWrapper resp = sendRequest(com.Id, true);

        System.assertEquals(true, resp.success, 'Expected success for valid commission record.');
        System.assertEquals('Visibility By Owner updated successfully.', resp.message);

        Commission_Detail__c updated = [SELECT Limit_Visibility_By_Owner__c FROM Commission_Detail__c WHERE Id = :com.Id];
        System.assertEquals(true, updated.Limit_Visibility_By_Owner__c, 'Field should be updated to true.');
    }

    @IsTest
    static void testMissingCommissionId() {
        CommissionVisibilityAPI.ResponseWrapper resp = sendRequest(null, true);
        System.assertEquals(false, resp.success);
    }

    @IsTest
    static void testNullVisibilityFlag() {
        User propertyUser=[Select Id from User limit 1];
        Agency__c agencyUser=[Select Id from Agency__c limit 1];

        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        Commission_Detail__c com = new Commission_Detail__c(Sales_Booking__c = sb.Id, Status__c = 'New',PC_Commission__c =2000,VP_of_Sales_Amount__c=2000,Sales_Director_Amount__c=2000, Broker_Commission_Amount__c=2000, Prop_Consultant__c=propertyUser.Id , Sales_VP__c= propertyUser.Id, Sales_Director_User__c= propertyUser.Id, Agency__c= agencyUser.Id);
        insert com;

        CommissionVisibilityAPI.ResponseWrapper resp = sendRequest(com.Id, null);
        System.assertEquals(false, resp.success);
    }

    @IsTest
    static void testInvalidIdLength() {
        CommissionVisibilityAPI.ResponseWrapper resp = sendRequest('123', true);
        System.assertEquals(false, resp.success);
        System.assert(resp.message.contains('recordId is null or too short'));
    }

    @IsTest
    static void testWrongObjectType() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        CommissionVisibilityAPI.ResponseWrapper resp = sendRequest(acc.Id, true);
        System.assertEquals(false, resp.success);
        System.assert(resp.message.contains('Unsupported object type'));
    }

    @IsTest
    static void testCannotDetermineObjectType() {
        String invalidId = 'AAA00000000000000A';

        CommissionVisibilityAPI.ResponseWrapper resp = sendRequest(invalidId, true);

        System.assertEquals(false, resp.success, 'Expected failure for unknown object type.');
    }
}