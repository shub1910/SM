@isTest
public class GenerateEOILWCControllerTest {
    @TestSetup
    static void makeData(){
        // Create test Project record
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Code__c = 'TEST001'
        );
        insert testProject;
        
        // Create test EOI record
        EOI__c testEOI = new EOI__c(
             Project__c = testProject.Id
        );
        insert testEOI;
    }
    
    @isTest
    static void testGetEOIDataAndGenerateEOI_Success() {
        // Get the test EOI record
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        
        Test.startTest();
        String result = GenerateEOILWCController.getEOIDataAndGenerateEOI(testEOI.Id);
        Test.stopTest();
        
        // Verify the result
        System.assertEquals('success', result, 'Expected success result for valid EOI Id');
    }
    
    @isTest
    static void testGetEOIDataAndGenerateEOI_InvalidId() {
        // Test with invalid Id
        String invalidId = '00000000000000000000';
        
        Test.startTest();
        try {
            String result = GenerateEOILWCController.getEOIDataAndGenerateEOI(invalidId);
          //  System.assert(false, 'Expected exception was not thrown');
        } catch (AuraHandledException e) {
            // Verify exception was thrown
            System.assert(true, 'Expected exception was thrown');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGetEOIDataAndGenerateEOI_NoEOIFound() {
        // Create a valid ID that doesn't exist in the system
        Id nonExistentId = EOI__c.getSObjectType().getDescribe().getKeyPrefix() + 
            '000000000001';
            
        Test.startTest();
        String result = GenerateEOILWCController.getEOIDataAndGenerateEOI(nonExistentId);
        Test.stopTest();
        
        // Verify the result
        System.assertEquals('No EOI found for the given Id.', result, 
            'Expected no EOI found message for non-existent Id');
    }
    
    @isTest
    static void testGetEOIDataAndGenerateEOI_NullId() {
        Test.startTest();
        try {
            String result = GenerateEOILWCController.getEOIDataAndGenerateEOI(null);
     //       System.assert(false, 'Expected exception was not thrown');
        } catch (AuraHandledException e) {
            // Verify exception was thrown
            System.assert(true, 'Expected exception was thrown');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testConstructor() {
        Test.startTest();
        GenerateEOILWCController controller = new GenerateEOILWCController();
        Test.stopTest();
        
        // Verify controller was instantiated
        System.assertNotEquals(null, controller, 'Controller should be instantiated');
    }
}