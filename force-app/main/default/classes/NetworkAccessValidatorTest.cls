@IsTest
public class NetworkAccessValidatorTest {
    
    @testSetup
    static void setupTestData() {
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User testUser = new User(
            Alias = 'testusr',
            Email = 'defadsdsultuser@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Test User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            MobilePhone = '1234567890',
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'testuser'+Math.round(Math.random()*10000)+'@test.com',
            ProfileId = profile.Id
        );
        insert testUser;
    }
    
    @IsTest
    static void testInvocableMethod() {
        List<String> ips = new List<String>{'192.168.1.10','8.8.8.8','10.0.0.5'};
            
            Test.startTest();
        List<Boolean> results = NetworkAccessValidator.validateIP(ips);
        Test.stopTest();
        
        System.assertEquals(3, results.size());
    }
    
    @IsTest
    static void testHasBypassPermissionFalse() {
        User testUser = [SELECT Id FROM User WHERE Name = 'Test User' LIMIT 1];
        
        System.runAs(testUser) {
            Boolean hasPermission = NetworkAccessValidator.hasBypassPermission();
            System.assertEquals(false, hasPermission);
        }
    }
    
    @IsTest
    static void testValidateIP_WithBypassPermission() {
        
        User testUser = [SELECT Id FROM User WHERE Alias = 'testusr' LIMIT 1];
        PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'Bypass_IP_Restrictions' LIMIT 1];
        
        insert new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = ps.Id);
        
        System.runAs(testUser) {
            
            List<String> ips = new List<String>{'192.168.1.10','8.8.8.8','10.0.0.5'};
                
                Test.startTest();
            List<Boolean> results = NetworkAccessValidator.validateIP(ips);
            Test.stopTest();
            
            System.assertEquals(3, results.size());
        }
    }
    @IsTest
    static void testSwapLogic_Active_And_Inactive() {
        
        NetworkAccessValidator.IPRange activeSwap = new NetworkAccessValidator.IPRange('192.168.1.50','192.168.1.10');
        
        NetworkAccessValidator.IPRange inactiveSwap = new NetworkAccessValidator.IPRange('10.0.0.50','10.0.0.10');
        
        NetworkAccessValidator.activeRanges = new List<NetworkAccessValidator.IPRange>{ activeSwap };
            
            NetworkAccessValidator.inactiveRanges = new List<NetworkAccessValidator.IPRange>{ inactiveSwap };
                
                List<String> ips = new List<String>{'192.168.1.20','10.0.0.20'};
                    
                    Test.startTest();
        List<Boolean> results = NetworkAccessValidator.validateIP(ips);
        Test.stopTest();
        
        System.assertEquals(2, results.size());
        
        System.assertEquals(true, results[0],'Active swap range should allow');
        
        System.assertEquals(true, results[1],'Inactive swap range should allow');
    }
}