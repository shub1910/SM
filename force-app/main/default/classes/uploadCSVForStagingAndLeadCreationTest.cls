/**
* @File Name : uploadCSVForStagingAndLeadCreationTest.cls
* @Description :
* @Author : Anuradha Kakade
* @Last Modified On : October 25, 2024
*==============================================================================
**/
@IsTest
public class uploadCSVForStagingAndLeadCreationTest {
	@IsTest
	static void testUploadFile(){
		String batchName = 'Test Batch';
		String csvData = '[{"FirstName__c": "John", "LastName__c": "Doe", "Email__c": "john.doe@example.com", "Mobile__c": "1234567890"}, {"FirstName__c": "Jane", "LastName__c": "Doe", "Email__c": "jane.doe@example.com", "Mobile__c": "0987654321"}]';

		Blob blobData = Blob.valueOf(csvData);
        String base64Data = EncodingUtil.base64Encode(blobData); 
			
		Test.startTest();
        try{
        String result = uploadCSVForStagingAndLeadCreation.uploadFile(base64Data, batchName);
            } catch(AuraHandledException e) {
       // System.debug('AuraHandledException: ' +e.getMessage());
      //  System.assert(false, e.getMessage());
    	}
        Test.stopTest();

        // Verify that the Staging_Batch__c record was created
        List<Staging_Batch__c> batches = [SELECT Id, Batch_Name__c, Batch_Job_Id__c FROM Staging_Batch__c WHERE Batch_Name__c = :batchName];
        System.assertEquals(1, batches.size(), 'One Staging Batch should be created');
	}
	@IsTest
	static void testPrepareCSVData(){
		 List<String> csvLines = new List<String>{
            'FirstName__c,LastName__c,Email__c,Mobile__c',
            'John,Doe,john.doe@example.com,1234567890',
            'Jane,Doe,jane.doe@example.com,0987654321'
        };
		String batchName = 'Test Batch';
        String batchId = 'someId'; 

		Test.startTest();
        List<sObject> result = uploadCSVForStagingAndLeadCreation.prepairCSVData(csvLines, batchName, batchId);
        Test.stopTest();

		System.assertNotEquals(null, result, 'The result should not be null');
        System.assertEquals(2, result.size(), 'Should have prepared 2 Staging__c records');

	}
	@IsTest
	static void testGetStagingData(){
		Staging__c stagingRecord1 = new Staging__c(FirstName__c = 'Test1', LastName__c = 'User1', Email__c = 'test1@example.com', Mobile__c = '1234567890', Status__c = 'New');
        Staging__c stagingRecord2 = new Staging__c(FirstName__c = 'Test2', LastName__c = 'User2', Email__c = 'test2@example.com', Mobile__c = '0987654321', Status__c = 'Processed');

		insert new List<Staging__c> { stagingRecord1, stagingRecord2 };

		Test.startTest();
        List<Staging__c> results = uploadCSVForStagingAndLeadCreation.getStagingData(stagingRecord1.Staging_Batch__c, 'New');
        Test.stopTest();

		System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals(1, results.size(), 'Should return 1 record with New status');
	}
}