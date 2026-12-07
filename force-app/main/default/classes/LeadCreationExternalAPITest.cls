@isTest
public class LeadCreationExternalAPITest {

    // Utility: Get Record Type Id for Telesales Leads safely
    private static Id getTelesalesRecordTypeId() {
        Map<String, Schema.RecordTypeInfo> rtMap = Schema.SObjectType.Lead.getRecordTypeInfosByName();
        if (rtMap.containsKey('Telesales Leads')) {
            return rtMap.get('Telesales Leads').getRecordTypeId();
        }
        return null;
    }

    @isTest
    static void testLeadCreationAPIMethod_Success() {
        String jsonPayload = JSON.serialize(new List<Object>{
            new Map<String, Object>{
                'firstName' => 'API',
                'lastName' => 'Tester',
                'email' => 'john.doe@yopmail.com',
                'mobile' => '12345678',
                'companyName' => 'Tech Innovations',
                'Budget' => '500000'
            }
        });

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestBody = Blob.valueOf(jsonPayload);
        req.httpMethod = 'POST';
        req.requestURI = '/services/apexrest/createLead';
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        LeadCreationExternalAPI.LeadCreationAPIMethod();
        Test.stopTest();

        List<LeadCreationExternalAPI.ResponseWrapper> responseList =
            (List<LeadCreationExternalAPI.ResponseWrapper>) JSON.deserialize(
                RestContext.response.responseBody.toString(),
                List<LeadCreationExternalAPI.ResponseWrapper>.class
            );

        System.assertEquals(1, responseList.size());
        System.assertEquals('Success', responseList[0].status);

        // Verify the lead was inserted with correct flags
        Lead insertedLead = [SELECT Id, Is_Web_to_Lead__c, RecordTypeId FROM Lead WHERE Id = :responseList[0].SFID LIMIT 1];
        System.assertEquals(true, insertedLead.Is_Web_to_Lead__c, 'Is_Web_to_Lead__c should be true');
        System.assertEquals(getTelesalesRecordTypeId(), insertedLead.RecordTypeId, 'RecordTypeId should match Telesales Leads');
    }

    @isTest
    static void testLeadCreationAPIMethod_InvalidEmailOrMobile() {
        String jsonPayload = JSON.serialize(new List<Object>{
            new Map<String, Object>{
                'firstName' => 'Invalid',
                'lastName' => 'Lead',
                'email' => 'invalid-email',
                'mobile' => '12ABC',
                'companyName' => 'Fail Inc.'
            }
        });

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestBody = Blob.valueOf(jsonPayload);
        req.httpMethod = 'POST';
        req.requestURI = '/services/apexrest/createLead';
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        LeadCreationExternalAPI.LeadCreationAPIMethod();
        Test.stopTest();

        List<LeadCreationExternalAPI.ResponseWrapper> responseList =
            (List<LeadCreationExternalAPI.ResponseWrapper>) JSON.deserialize(
                RestContext.response.responseBody.toString(),
                List<LeadCreationExternalAPI.ResponseWrapper>.class
            );

        System.assertEquals(1, responseList.size());
        System.assertEquals('Failure', responseList[0].status);
        System.assert(responseList[0].message.contains('Invalid'));
    }

    @isTest
    static void testLeadCreationAPIMethod_LeadLimitExceeded() {
        List<String> labelValues = System.Label.API_Callout_Limit.split('/');
        Integer maxAllowedLeads = labelValues.size() > 0 ? Integer.valueOf(labelValues[0]) : 20;

        List<Lead> leads = new List<Lead>();
        for (Integer i = 0; i < maxAllowedLeads; i++) {
            Integer suffix = Math.mod(i, 10);
            leads.add(new Lead(
                FirstName = 'Limit',
                LastName = 'Tester' + i,
                Email = 'test' + i + '@mail.com',
                Company = 'CompanyX',
                MobilePhone = '9876543' + String.valueOf(suffix)
            ));
        }
        insert leads;

        String jsonPayload = JSON.serialize(new List<Object>{
            new Map<String, Object>{
                'firstName' => 'Overflow',
                'lastName' => 'Lead',
                'email' => 'overflow@mail.com',
                'mobile' => '1234567890',
                'companyName' => 'Overflow Inc.'
            }
        });

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestBody = Blob.valueOf(jsonPayload);
        req.httpMethod = 'POST';
        req.requestURI = '/services/apexrest/createLead';
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        LeadCreationExternalAPI.LeadCreationAPIMethod();
        Test.stopTest();

        List<LeadCreationExternalAPI.ResponseWrapper> responseList =
            (List<LeadCreationExternalAPI.ResponseWrapper>) JSON.deserialize(
                RestContext.response.responseBody.toString(),
                List<LeadCreationExternalAPI.ResponseWrapper>.class
            );

        System.assertEquals(1, responseList.size());
        System.assertEquals('Failure', responseList[0].status);
        System.assert(responseList[0].message.contains('Maximum number of leads'));
    }

    @isTest
    static void testLeadCreationAPIMethod_MissingRequiredFields() {
        String jsonPayload = JSON.serialize(new List<Object>{
            new Map<String, Object>{
                'companyName' => 'Empty Fields Inc.'
            }
        });

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestBody = Blob.valueOf(jsonPayload);
        req.httpMethod = 'POST';
        req.requestURI = '/services/apexrest/createLead';
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        LeadCreationExternalAPI.LeadCreationAPIMethod();
        Test.stopTest();

        List<LeadCreationExternalAPI.ResponseWrapper> responseList =
            (List<LeadCreationExternalAPI.ResponseWrapper>) JSON.deserialize(
                RestContext.response.responseBody.toString(),
                List<LeadCreationExternalAPI.ResponseWrapper>.class
            );

        System.assertEquals('Failure', responseList[0].status);
    }
}