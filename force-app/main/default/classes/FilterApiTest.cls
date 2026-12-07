@IsTest
private class FilterApiTest {

    // Utility: safely fetch valid picklist value for restricted fields
    private static String getValidPicklistValue(Schema.SObjectField fieldRef) {
        List<Schema.PicklistEntry> values = fieldRef.getDescribe().getPicklistValues();
        return (values.isEmpty() ? null : values[0].getValue());
    }

    // Utility: create a valid Project parent record depending on lookup target
    private static Id createValidProjectParent() {
        // Detect lookup type of Project__c field on Inventory__c
        Schema.DescribeFieldResult f = Inventory__c.Project__c.getDescribe();
        List<Schema.sObjectType> refTypes = f.getReferenceTo();
        String refName = refTypes.isEmpty() ? null : refTypes[0].getDescribe().getName();

        // Case 1: lookup to Account
        if (refName == 'Account') {
            Account acc = new Account(Name = 'Test Account Project');
            insert acc;
            return acc.Id;
        }

        // Case 2: lookup to custom Project__c object
        if (refName == 'Project__c') {
            Project__c proj = new Project__c(Name = 'Test Project');
            insert proj;
            return proj.Id;
        }

        // Default fallback (should not happen)
        Account acc = new Account(Name = 'Fallback Account');
        insert acc;
        return acc.Id;
    }

    @TestSetup
    static void setupData() {
        Id projectId = createValidProjectParent();

        // Get valid picklist values dynamically (safe for restricted picklists)
        String validTopology = getValidPicklistValue(Inventory__c.Topology__c);
        String validView = getValidPicklistValue(Inventory__c.Unit_View__c);
        String validUnitType = getValidPicklistValue(Inventory__c.Unit_Type__c);

        // Create test Inventory records
        List<Inventory__c> invList = new List<Inventory__c>();
        for (Integer i = 1; i <= 3; i++) {
            invList.add(new Inventory__c(
                Unit_Name__c = 'Unit ' + i,
                Gross_Area__c = 100 + i,
                Unit_Price_Number__c = 500000 + (i * 10000),
                Topology__c = validTopology,
                Unit_View__c = validView,
                Project__c = projectId,
                Unit_Type__c = validUnitType
            ));
        }
        insert invList;
    }

    @IsTest
    static void testSearchInventoryGet_AllFilters() {
        String viewVal = getValidPicklistValue(Inventory__c.Unit_View__c);
        String topologyVal = getValidPicklistValue(Inventory__c.Topology__c);

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/filterAPI';
        req.httpMethod = 'GET';
        req.params.put('minArea', '100');
        req.params.put('maxArea', '200');
        req.params.put('minPrice', '400000');
        req.params.put('maxPrice', '600000');
        req.params.put('view', viewVal);
        req.params.put('typology', topologyVal);

        RestContext.request = req;
        RestContext.response = new RestResponse();

        FilterApi.responseBody response = FilterApi.searchInventoryGet();
        System.assertEquals('Success', response.status);
        System.assert(response.data.size() > 0, 'Should return at least one record');
    }

    @IsTest
    static void testSearchInventoryGet_PriceOnly() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/filterAPI';
        req.httpMethod = 'GET';
        req.params.put('minPrice', '400000');
        req.params.put('maxPrice', '600000');

        RestContext.request = req;
        RestContext.response = new RestResponse();

        FilterApi.responseBody response = FilterApi.searchInventoryGet();
        System.assertEquals('Success', response.status);
        System.assert(response.data.size() > 0);
    }

    @IsTest
    static void testSearchInventoryGet_ViewOnly() {
        String viewVal = getValidPicklistValue(Inventory__c.Unit_View__c);

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/filterAPI';
        req.httpMethod = 'GET';
        req.params.put('view', viewVal);

        RestContext.request = req;
        RestContext.response = new RestResponse();

        FilterApi.responseBody response = FilterApi.searchInventoryGet();
        System.assertEquals('Success', response.status);
        System.assert(response.data.size() > 0);
    }

    @IsTest
    static void testSearchInventoryGet_NoFilters_Failure() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/filterAPI';
        req.httpMethod = 'GET';

        RestContext.request = req;
        RestContext.response = new RestResponse();

        FilterApi.responseBody response = FilterApi.searchInventoryGet();
        System.assertEquals('Failure', response.status);
        System.assertEquals('At least one filter (area, price, view, typology) is required.', response.errorMessage);
    }
}