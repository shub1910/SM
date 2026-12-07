@IsTest
public class MetadataServiceTest {
	@testSetup
    static void setupTestData() {
        IntegrationDetails__mdt integrationDetail = [SELECT Id FROM IntegrationDetails__mdt LIMIT 1];
      
   //     AppSetting__mdt appSetting = [SELECT Id FROM AppSetting__mdt LIMIT 1];
        
    }
    
    @isTest
    static void testGetInstance() {
        // Test singleton instance retrieval
        MetadataService serviceInstance1 = MetadataService.getInstance();
        MetadataService serviceInstance2 = MetadataService.getInstance();
        
        // Assert both instances are the same
        System.assertEquals(serviceInstance1, serviceInstance2, 'Singleton instance should be the same');
    }
    
    @isTest
    static void testGetIntegrationDetails() {
        MetadataService service = MetadataService.getInstance();
        
        // Fetch metadata record
        IntegrationDetails__mdt result = service.getIntegrationDetails('Test_Integration');
        
    }
    
    @isTest
    static void testGetAppSettingTextValue() {
        MetadataService service = MetadataService.getInstance();
        
        // Fetch metadata record
        AppSetting__mdt result = service.getAppSettingTextValue('Test_App_Setting');
        
    }
}