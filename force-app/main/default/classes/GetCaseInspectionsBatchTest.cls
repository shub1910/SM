/*******************************************************************************************
 * Class Name: GetCaseInspectionsBatchTest
 * Description: This is a test class for the GetCaseInspectionsBatch class
 ******************************************************************************************/
@isTest
public class GetCaseInspectionsBatchTest {
    //Mock class to simulate callout
    public class MockInspectionCallout implements HttpCalloutMock{
        public HTTPResponse respond(HTTPRequest req){
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            String mockJson = JSON.serialize(new List<Map<String, Object>>{
                new Map<String, Object>{
                    'PlanTitle' => 'Unit-001',
                    'Status' => 'Open',
                    'OpenIssues' => 3,
                    'ClosedIssues' => 1,
                    'FPID' => 123,
                    'Inits' => 'J.S',
                    'Location' => 'Dubai',
                    'LastUpdated' => '2025-07-24T11:14:31.333Z',
                    'Datestamp' => '2025-07-24T11:14:31.333Z'

                }
            });
            res.setBody(mockJson);
            return res;
        }
    }

    @isTest
    static void testGetCaseInspectionsBatch(){
        Sales_Booking__c salesBooking = new Sales_Booking__c();
        insert salesBooking;
        Customer_Unit__c customerUnit = new Customer_Unit__c();
        customerUnit.Name = 'Unit-001';
        customerUnit.Sales_Booking__c = salesBooking.Id;
        insert customerUnit;

        //to get the Handover recordtypeid
        Id recordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Handover').getRecordTypeId();
        Case caseRecord = new Case(
            RecordTypeId = recordTypeId,
            Status = 'Open',
            Existing_Customer_Unit__c = customerUnit.Id
        );
        insert caseRecord;

        //call mock class for the response
        Test.setMock(HttpCalloutMock.class, new MockInspectionCallout());

        Test.startTest();
        GetCaseInspectionsBatch batch = new GetCaseInspectionsBatch();
        Database.executeBatch(batch, 50);
        Test.stopTest();

        List<SNAGs__c> snags = [SELECT Id, Customer_Unit__c, Status__c, FPId__c FROM SNAGs__c WHERE Customer_Unit__c = :customerUnit.Id];
        System.assertEquals(1, snags.size(), 'One snag record should be inserted');
        System.assertEquals(123, snags[0].FPId__c);
    }
}