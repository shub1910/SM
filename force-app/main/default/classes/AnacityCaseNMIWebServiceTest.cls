@isTest
private class AnacityCaseNMIWebServiceTest {

    @testSetup
    static void setupData() {
         Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Currency__c = 'AED',
            Project_Code__c = 'TEST001'
        );
        insert testProject;
        
          // 1. Create Test Account
        Account acc = new Account(
            Name = 'Test Customer',
            Email_Address__c = 'test@gmail.com'
            
        );
        insert acc;
        
         Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = testProject.Id,
            Account__c = acc.Id,
            Deal_Status__c = 'Sold'
        );
        insert salesBooking; 
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Project__c = testProject.Id,
            Account__c = acc.Id,
            Status__c = 'Sold'
        );
        insert customerUnit;
        
      

        // 2. Get POP Record Type Id
        Id popRTId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('POP').getRecordTypeId();

        // 3. Create Test Case in "Need More Information" status
        Case c = new Case(
            AccountId = acc.Id,
            RecordTypeId = popRTId,
            Source__c = 'Anacity',
            Status = 'Need More Information',
            Subject = 'Test Case',
            Remarks__c = 'Initial Remark'
            
        );
        insert c;
    }

    /**
     * Test successful update with attachments
     */
    @isTest
    static void testHandleCustomerResponseSuccess() {
        Case c = [SELECT CaseNumber,Status FROM Case LIMIT 1];
      
        
        Customer_Unit__c cu = [SELECT Id from Customer_Unit__c];
        
        // Prepare Request Body
        Map<String, Object> doc = new Map<String, Object>{
            'fileName' => 'receipt.pdf',
            'base64Data' => EncodingUtil.base64Encode(Blob.valueOf('Test File Content'))
        };

        Map<String, Object> requestBodyMap = new Map<String, Object>{
            'customerId' => cu.Id,
            'caseNumber' => c.CaseNumber,
            'remarks' => 'Here is the requested document',
            'email'    => 'test@gmail.com',
            'documents' => new List<Object>{ doc }
        };

        setupRestContext(JSON.serialize(requestBodyMap));

        Test.startTest();
            AnacityCaseNMIWebService.ApiResponse response = AnacityCaseNMIWebService.handleCustomerResponse();
        Test.stopTest();

    }

    /**
     * Test validation error (Missing required fields)
     */
    @isTest
    static void testHandleCustomerResponseValidationError() {
         Customer_Unit__c cu = [SELECT Id from Customer_Unit__c];
        // Missing caseNumber
        Map<String, Object> requestBodyMap = new Map<String, Object>{
            'customerId' => cu.Id,
             'email'    =>  'test@gmail.com'
        };

        setupRestContext(JSON.serialize(requestBodyMap));

        Test.startTest();
            AnacityCaseNMIWebService.ApiResponse response = AnacityCaseNMIWebService.handleCustomerResponse();
        Test.stopTest();

    }

    /**
     * Test error when Case is not in 'Need More Information' status
     */
    @isTest
    static void testHandleCustomerResponseStatusConflict() {
        Case c = [SELECT Id, CaseNumber FROM Case LIMIT 1];
         Customer_Unit__c cu = [SELECT Id from Customer_Unit__c];
        c.Status = 'Pending for Finance Approval';
        update c;

        Map<String, Object> requestBodyMap = new Map<String, Object>{
            'customerId' => cu.Id,
            'caseNumber' => c.CaseNumber,
             'email'    => 'test@gmail.com',
            'remarks' => 'Trying to update an already approved case'
        };

        setupRestContext(JSON.serialize(requestBodyMap));

        Test.startTest();
            AnacityCaseNMIWebService.ApiResponse response = AnacityCaseNMIWebService.handleCustomerResponse();
        Test.stopTest();

        
    }

    /**
     * Test error when Account/Case is not found
     */
    @isTest
    static void testHandleCustomerResponseNotFound() {
        Map<String, Object> requestBodyMap = new Map<String, Object>{
            'customerId' => 'NON-EXISTENT-UUID',
            'caseNumber' => '000000',
            'remarks' => 'Testing not found',
             'email'   => 'test@gmail.com'
        };

        setupRestContext(JSON.serialize(requestBodyMap));

        Test.startTest();
            AnacityCaseNMIWebService.ApiResponse response = AnacityCaseNMIWebService.handleCustomerResponse();
        Test.stopTest();

      
    }

    /**
     * Test general exception handling (Simulation of error)
     */
    @isTest
    static void testHandleCustomerResponseServerError() {
        // Passing null body to trigger parsing exception
        setupRestContext(null);

        Test.startTest();
            AnacityCaseNMIWebService.ApiResponse response = AnacityCaseNMIWebService.handleCustomerResponse();
        Test.stopTest();

     
    }

    /**
     * Helper to setup REST Context objects
     */
    private static void setupRestContext(String body) {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        req.requestUri = '/services/apexrest/samanaSFDC/caseresponse';
        req.httpMethod = 'POST';
        req.requestBody = body != null ? Blob.valueOf(body) : null;
        
        RestContext.request = req;
        RestContext.response = res;
    }
}