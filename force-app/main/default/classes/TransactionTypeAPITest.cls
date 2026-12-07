@isTest
public class TransactionTypeAPITest {
     @isTest
    static void testSyncTransactionType() {
        
        // Set up test data: create necessary records for Transaction_Type__c and Project__c
        Project__c project1 = new Project__c(OracleProjectId__c = 'OracleProj123');
        insert project1;

        Transaction_Type__c transactionType1 = new Transaction_Type__c(
            Transaction_Type_ID__c = 'TxnType123',
            Project__c = project1.Id
        );
        insert transactionType1;
        
        Transaction_Type__c transactionType2 = new Transaction_Type__c(
            Transaction_Type_ID__c = 'TxnType12344',
            Project__c = project1.Id
        );
        insert transactionType2;
        
        TransactionTypeAPI.convertSetIdToListString(new Set<ID>{transactionType2.id});

        // Create the RequestBodyData for the test
        TransactionTypeAPI.RequestBodyData requestData1 = new TransactionTypeAPI.RequestBodyData();
        requestData1.SFID = transactionType1.Id;
        requestData1.OracleProjectId = project1.OracleProjectId__c;
        requestData1.TransactionTypeName = 'Test Transaction Name';
        requestData1.TransactionTypeID = 'TxnType123';
        requestData1.EffectiveStartdate = '2025-01-01';
        requestData1.EffectiveEndDate = '2025-12-31';
        requestData1.TaxClassification = 'Tax Class';
        requestData1.TransactionTypeDescription = 'Test Description';
        requestData1.TransactionCategory = 'Test Category';
        requestData1.OracleTransactionTypeName = 'TestOracle';
        
        
        // Create RequestBodyData with invalid SFID
        TransactionTypeAPI.RequestBodyData requestData2 = new TransactionTypeAPI.RequestBodyData();
        requestData2.SFID = transactionType2.Id;
        requestData2.OracleProjectId = 'OracleProjError';
        requestData2.TransactionTypeName = 'Test Transaction Name1';
        requestData2.TransactionTypeID = 'TxnType12344';
        requestData2.EffectiveStartdate = '2025-01-02';
        requestData2.EffectiveEndDate = '2025-12-31';
        requestData2.TaxClassification = 'Tax Class';
        requestData2.TransactionTypeDescription = 'Test Description';
        requestData2.TransactionCategory = 'Test Category';
        requestData2.OracleTransactionTypeName = 'TestOracle';
        
        
        // Create RequestBodyData with invalid SFID
        TransactionTypeAPI.RequestBodyData requestData3 = new TransactionTypeAPI.RequestBodyData();
        requestData3.SFID = transactionType2.Id;
        requestData3.OracleProjectId = 'OracleProjError';
        requestData3.TransactionTypeName = 'Test Transaction Name1';
        requestData3.TransactionTypeID = 'TxnType123445';
        requestData3.EffectiveStartdate = '2025-01-02';
        requestData3.EffectiveEndDate = '2025-12-31';
        requestData3.TaxClassification = 'Tax Class';
        requestData3.TransactionTypeDescription = 'Test Description';
        requestData3.TransactionCategory = 'Test Category';
        requestData3.OracleTransactionTypeName = 'TestOracle';

    
        
        List<TransactionTypeAPI.RequestBodyData> requestList = new List<TransactionTypeAPI.RequestBodyData>{requestData1,requestData2,requestData3};
            
            

        // Mock HTTP request and response
        Test.startTest();
        
        // Set up the mock request
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        
        // Set up mock RestContext
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        // Set the HTTP method (workaround to simulate a POST request)
        RestContext.request.httpMethod = 'POST';

        // Invoke the method
        TransactionTypeAPI.syncTransactionType();
        
        // Validate the response and behavior
        RestResponse response = RestContext.response;
     //   System.assertEquals(200, response.statusCode);
        String responseBody = response.responseBody.toString();
        
        // Check that the response body contains a success message
  //      System.assert(responseBody.contains('Transaction Successfully Created.'));
        
        // Optionally, check the data in the database to confirm the Transaction_Type__c record was upserted correctly
        List<Transaction_Type__c> updatedTransactionTypes = [SELECT Id, Transaction_Type_ID__c FROM Transaction_Type__c WHERE Transaction_Type_ID__c = 'TxnType123'];
        System.assertEquals(1, updatedTransactionTypes.size(), 'Transaction type record should exist.');
        System.assertEquals('TxnType123', updatedTransactionTypes[0].Transaction_Type_ID__c);
        
        Test.stopTest();
    }

    @isTest
    static void testMissingParameters() {
        
        // Create RequestBodyData with missing required parameters
        TransactionTypeAPI.RequestBodyData requestData1 = new TransactionTypeAPI.RequestBodyData();
        requestData1.SFID = '';
        requestData1.OracleProjectId = '';
        requestData1.TransactionTypeName = 'Test Transaction Name';
        requestData1.TransactionTypeID = '';
        requestData1.EffectiveStartdate = '2025-01-01';
        requestData1.EffectiveEndDate = '2025-12-31';
        requestData1.TaxClassification = 'Tax Class';
        requestData1.TransactionTypeDescription = 'Test Description';
        requestData1.TransactionCategory = 'Test Category';
        requestData1.OracleTransactionTypeName = 'TestOracle';

        List<TransactionTypeAPI.RequestBodyData> requestList = new List<TransactionTypeAPI.RequestBodyData>{requestData1};

        // Mock HTTP request and response
        Test.startTest();
        
        // Set up the mock request
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        
        // Set up mock RestContext
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        // Set the HTTP method (workaround to simulate a POST request)
        RestContext.request.httpMethod = 'POST';

        // Invoke the method
        TransactionTypeAPI.syncTransactionType();
        
        // Validate the response and behavior
        RestResponse response = RestContext.response;
      //  System.assertEquals(400, response.statusCode);
        String responseBody = response.responseBody.toString();
        
        // Check that the response body contains the expected error message
        System.assert(responseBody.contains('Records with No TransactionTypeID OR OracleProjectId or OracleTransactionTypeName will not be synced in saleforce'));

        Test.stopTest();
    }

    @isTest
    static void testExceptionHandling() {
        
        // Create RequestBodyData with invalid SFID
        TransactionTypeAPI.RequestBodyData requestData1 = new TransactionTypeAPI.RequestBodyData();
        requestData1.SFID = 'InvalidSFID';
        requestData1.OracleProjectId = 'OracleProjError';
        requestData1.TransactionTypeName = 'Test Transaction Name';
        requestData1.TransactionTypeID = 'TxnTypeError';
        requestData1.EffectiveStartdate = '2025-01-01';
        requestData1.EffectiveEndDate = '2025-12-31';
        requestData1.TaxClassification = 'Tax Class';
        requestData1.TransactionTypeDescription = 'Test Description';
        requestData1.TransactionCategory = 'Test Category';
        requestData1.OracleTransactionTypeName = 'TestOracle';
        
        // Create RequestBodyData with invalid SFID
        TransactionTypeAPI.RequestBodyData requestData2 = new TransactionTypeAPI.RequestBodyData();
        requestData2.SFID = 'InvalidSFID2';
        requestData2.OracleProjectId = 'OracleProjError';
        requestData2.TransactionTypeName = 'Test Transaction Name';
        requestData2.TransactionTypeID = 'TxnTypeError';
        requestData2.EffectiveStartdate = '2025-01-01';
        requestData2.EffectiveEndDate = '2025-12-31';
        requestData2.TaxClassification = 'Tax Class';
        requestData2.TransactionTypeDescription = 'Test Description';
        requestData2.TransactionCategory = 'Test Category';
        requestData2.OracleTransactionTypeName = 'TestOracle';
        
        List<TransactionTypeAPI.RequestBodyData> requestList = new List<TransactionTypeAPI.RequestBodyData>{requestData1};

        // Mock HTTP request and response
        Test.startTest();
        
        // Set up the mock request
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(requestList));
        
        // Set up mock RestContext
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        // Set the HTTP method (workaround to simulate a POST request)
        RestContext.request.httpMethod = 'POST';

        // Invoke the method
        TransactionTypeAPI.syncTransactionType();
        
        // Validate the response and behavior
        RestResponse response = RestContext.response;
    //    System.assertEquals(400, response.statusCode);
        String responseBody = response.responseBody.toString();
        
        Test.stopTest();
    }
}