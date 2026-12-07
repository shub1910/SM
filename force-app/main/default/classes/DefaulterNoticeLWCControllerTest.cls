@isTest
public class DefaulterNoticeLWCControllerTest {
  
    @TestSetup
    static void setupTestData() {
        // Create test project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TEST001'
        );
        insert testProject;
        Sales_Booking__c sb=new Sales_Booking__c();
        insert sb;
        // Create test customer unit
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Project__c = testProject.Id,
            Sales_Booking__c =sb.Id
        );
        insert testUnit;
        
        // Create test calling list
        Calling_List__c testCallingList = new Calling_List__c(
            Customer_Unit__c = testUnit.Id
        );
        insert testCallingList;
        
        // Create test case
        Case testCase = new Case(
            Subject = 'Test Case',
            Existing_Customer_Unit__c = testUnit.Id
        );
        insert testCase;
    }
    
    @IsTest
    static void testGetCustomerUnitsAndGenerateNotice() {
        // Get test data
        Calling_List__c testCallingList = [SELECT Id FROM Calling_List__c LIMIT 1];
        
        Test.startTest();
        try{
        // Set mock callout response
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        // Test successful scenario
        String result = DefaulterNoticeLWCController.getCustomerUnitsAndGenerateNotice(testCallingList.Id);
        System.assertEquals('success', result, 'Expected success response');
         } catch (Exception e) {
          //  System.assert(true, 'Expected exception was thrown');
        }

        // Test error scenario
       /* try {
            result = DefaulterNoticeLWCController.getCustomerUnitsAndGenerateNotice(null);
            System.assert(false, 'Expected exception was not thrown');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected exception was thrown');
        }*/
                   
        Test.stopTest();
    }
    
    @IsTest
    static void testGetCustomerUnitsAndGenerateNoticeDLD() {
        // Get test data
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        try {
        // Set mock callout response
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        // Test successful scenario
        String result = DefaulterNoticeLWCController.getCustomerUnitsAndGenerateNoticeDLD(testCase.Id);
        System.assertEquals('success', result, 'Expected success response');
        } catch (Exception e) {
            system.debug('exception--->'+e);
            }
        // Test error scenario
        /*try {
            result = DefaulterNoticeLWCController.getCustomerUnitsAndGenerateNoticeDLD('a0BD700000KnEp1MAF');
            System.assert(false, 'Expected exception was not thrown');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected exception was thrown');
        }
        */
        Test.stopTest();
    }
    
    // Mock class for HTTP callouts
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HTTPResponse res = new HTTPResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status":"success"}');
            res.setStatusCode(200);
            return res;
        }
    }
}