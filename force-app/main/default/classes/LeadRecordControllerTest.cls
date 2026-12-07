@IsTest
public class LeadRecordControllerTest {
    
	@isTest
    static void testGetLead(){
        Test.startTest();
        
        Lead testLead = TestDataFactoryClass.getLead();
        
        Lead retrievedLead = LeadRecordController.getLead(testLead.Id);
        
        System.assertNotEquals(null, retrievedLead, 'Lead should not be null');
        System.assertEquals(testLead.Id, retrievedLead.Id, 'Lead ID should match');
        System.assertEquals(testLead.Status, retrievedLead.Status, 'Lead Status should match');
        
        Test.stopTest();
    }
}