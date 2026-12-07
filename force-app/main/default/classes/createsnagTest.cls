@isTest
public class createsnagTest {
	@isTest
    public static void test01() {
        Lead testLead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1,true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, false);
        projList[0].Country__c = 'United Arab Emirates';
        projList[0].Project_Currency__c = 'OMR';
        insert projList;
        List<Building__c> buildList = TestDataFactoryClass.createBuildingRecord(1,projList[0].Id,true);
        List<Inventory__c> InvList = TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, buildList[0].Id,false);
        InvList[0].Usage_Type__c = 'Residential';
        insert InvList;
        Test.setMock(HttpCalloutMock.class, new RestMock());
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(testLead.Id, accList[0].Id, projList[0].Id, 1, true);
        // List<Customer_Unit__c> CusUnitList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, buildList[0].Id,InvList[0].Id,sbList[0].Id,1,true);
        List<Customer_Unit__c> CusUnitList = new List<Customer_Unit__c>();//= TestDataFactoryClass.createUnitRecord(testAccount.Id, testProject.Id, testBuilding.Id, testInventory.Id, testSalesBooking.Id, 1, true);
        for (Integer i=0; i <= 1 ; i++) {
            Customer_Unit__c unit = new Customer_Unit__c();
            unit.Name = 'test unit';
            unit.Account__c = accList[0].Id;
            unit.Building__c = buildList[0].Id;
            unit.Project__c = projList[0].Id;
            unit.Inventory__c = InvList[0].Id;
            unit.Sales_Booking__c = sbList[0].Id;
            CusUnitList.add(unit);
        }
        Insert CusUnitList;
        
        List<createsnag.SnagWrapper> snagWrapperRecList = new List<createsnag.SnagWrapper>();
        createsnag.SnagWrapper snagWrapperRec = new createsnag.SnagWrapper();
        snagWrapperRec.category = 'MEP';
        snagWrapperRec.defectId = 'test';
        snagWrapperRec.defectStatus = 'Open';
        snagWrapperRec.description = 'test';
        snagWrapperRec.dueBy = System.today();
        snagWrapperRec.imageURL = 'https://www.google.com';
        snagWrapperRec.raisedBy = 'test';
        snagWrapperRec.raisedDate = System.today();
        snagWrapperRec.severity = 'Medium';
        snagWrapperRec.unitName = 'test unit';
        snagWrapperRec.userDescription = 'test';
        
        snagWrapperRecList.add(snagWrapperRec);
        
        Map<String, object> requestMap = new Map<String, object>();
        requestMap.put('snagList',snagWrapperRecList);
        
        RestRequest req = new RestRequest(); 
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/api/createsnag';  //Request URL
        req.httpMethod = 'POST';//HTTP Request Type
        
        req.requestBody = Blob.valueof(JSON.serialize(requestMap));
        RestContext.request = req;
        RestContext.response= res;
        
        createsnag.createsnag();
    }
    
    class RestMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {
            String fullJson = '{"access_token":"64fr37423"}';
            HTTPResponse res = new HTTPResponse();
            res.setBody(fullJson);
            res.setStatusCode(400);
            return res;
        }
    }
}