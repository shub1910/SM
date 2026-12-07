@isTest
public class InventoryAllocationAPITest {

    private static void setupTestData() {
        Agency__c broker = new Agency__c(
            Name = 'Test Broker'
        );
        insert broker;
        
        Agency_Employee__c employee = new Agency_Employee__c(
            Signatory_Email__c = 'agent@test.com',
            Agent__c = broker.Id
        );
        insert employee;

        Project__c project = new Project__c(Name = 'Test Project');
        insert project;

        Building__c building = new Building__c(
            Name = 'Building A',
            Project__c = project.Id
        );
        insert building;

        Inventory__c inv = new Inventory__c(
            Broker_Name__c = broker.Id,
            Inventory_Status__c = 'Assigned',
            Allocate_start_date_time__c = System.now().addDays(-1),
            Allocate_end_date_time__c = System.now().addDays(2),
            Auto_Released_Date_Time__c = System.now().addDays(3),
            Reason_For_Alocated__c = 'Test Reason',
            Unit_Name__c = 'Unit A',
            Unit_View__c = 'Sea View',
            Topology__c = '2 Bedroom',
            Unit_Price_Number__c = 250000,
            Gross_Area__c = 1500,
            Project__c = project.Id,
            Building__c = building.Id, 
            Unit_Type__c = 'Flat'
        );
        insert inv;
    }

    @isTest
    static void testWithAgencyId() {
        setupTestData();

        Agency__c broker = [SELECT Id FROM Agency__c LIMIT 1];

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestURI = '/services/apexrest/api/CheckInventoryStatus';
        req.httpMethod = 'GET';
        req.addParameter('agencyId', broker.Id);

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        InventoryAllocationAPI.checkInventoryStatusByEmailAgencyId();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        System.assert(RestContext.response.responseBody != null);
    }

    @isTest
    static void testWithEmail() {
        setupTestData();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestURI = '/services/apexrest/api/CheckInventoryStatus';
        req.httpMethod = 'GET';
        req.addParameter('email', 'agent@test.com');

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        InventoryAllocationAPI.checkInventoryStatusByEmailAgencyId();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
    }

    @isTest
    static void testWithNoParams() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestURI = '/services/apexrest/api/CheckInventoryStatus';
        req.httpMethod = 'GET';

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        InventoryAllocationAPI.checkInventoryStatusByEmailAgencyId();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @isTest
    static void testWithInvalidEmail() {
        setupTestData();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestURI = '/services/apexrest/api/CheckInventoryStatus';
        req.httpMethod = 'GET';
        req.addParameter('email', 'notfound@test.com');

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        InventoryAllocationAPI.checkInventoryStatusByEmailAgencyId();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode);
    }

    @isTest
    static void testWithNoInventoryFound() {
        Agency__c broker = new Agency__c(Name = 'Empty Broker');
        insert broker;

        Agency_Employee__c emp = new Agency_Employee__c(
            Signatory_Email__c = 'noinv@test.com',
            Agent__c = broker.Id
        );
        insert emp;

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestURI = '/services/apexrest/api/CheckInventoryStatus';
        req.httpMethod = 'GET';
        req.addParameter('email', 'noinv@test.com');

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        InventoryAllocationAPI.checkInventoryStatusByEmailAgencyId();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode);
    }
}