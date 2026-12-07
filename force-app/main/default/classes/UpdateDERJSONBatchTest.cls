@isTest
public class UpdateDERJSONBatchTest {

    @isTest
    static void testBatchExecutionForCoverage() {

        // Create required test data
        Deal_Exception_Request__c der = new Deal_Exception_Request__c();
        insert der;
        Integer queryLimit = 1; 
        UpdateDERJSONBatch batch = new UpdateDERJSONBatch(queryLimit);
        Database.executeBatch(batch, 1);
    }
}