@isTest
public class GenerateSPAForCaseControllerTest {
    @isTest
    static void testGetCustomerUnitsAndGenerateSPA_Success() {
        // Create test data
        RecordType assignmentRecordType = [
            SELECT Id FROM RecordType WHERE SObjectType = 'Case' AND DeveloperName = 'Assignment' LIMIT 1
        ];
		Sales_Booking__c sb = new Sales_Booking__c();
        insert sb;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Status__c = 'Active',
            Sales_Booking__c = sb.Id
        );
        insert customerUnit;

        Case caseRecord = new Case(
            RecordTypeId = assignmentRecordType.Id,
            New_Customer_Unit__c = customerUnit.Id
        );
        insert caseRecord;

        // Mock CreateDrawloopDoc call
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        String result = GenerateSPAForCaseController.getCustomerUnitsAndGenerateSPA(caseRecord.Id);
        Test.stopTest();

        System.assertEquals('success', result, 'Expected result to be success');
    }

    @isTest
    static void testGetCustomerUnitsAndGenerateSPA_Exception() {
        // Test for exception scenario
        Test.startTest();
        try {
            String result = GenerateSPAForCaseController.getCustomerUnitsAndGenerateSPA(null);
            System.assert(false, 'Expected AuraHandledException to be thrown');
        } catch (AuraHandledException e) {
          //  System.assert(e.getMessage().contains('null'), 'Expected exception message to contain null');
        }
        Test.stopTest();
    }

    // Mock Http Callout Class
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('Document created successfully');
            return res;
        }
    }
}