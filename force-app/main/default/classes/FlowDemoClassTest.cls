@isTest
public class FlowDemoClassTest {
	@TestSetup
    static void setupTestData() {
        // Create test lead
        Lead testLead = new Lead(
            FirstName = 'Test',
            LastName = 'User',
            Company = 'Test Company',
            Preferred_Language__c = 'English',
            LeadSource = 'Web',
            Priority__c = 'P1',
            MobilePhone = '12345678',
            Email = 'test@example.com'
        );
        insert testLead;
    }
    @isTest
    static void testGetLeadId() {
        // Get the test lead
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        List<Id> leadIdList = new List<Id>{testLead.Id};
        
        Test.startTest();
        FlowDemoClass.getLeadId(leadIdList);
        Test.stopTest();
                   
        Lead updatedLead = [SELECT Id, Name, Preferred_Language__c, LeadSource, Priority__c 
                          FROM Lead 
                          WHERE Id = :testLead.Id];
                          
       Assert.isNotNull(updatedLead, 'Lead should still exist after processing');
    }
    
    @isTest
    static void testGetLeadIdWithEmptyList() {
        List<Id> emptyLeadList = new List<Id>();
        
        Test.startTest();
        FlowDemoClass.getLeadId(emptyLeadList);
        Test.stopTest();
        
        Assert.isTrue(LeadTriggerHandler.bypassLoadBalancing, 
            'Load balancing bypass should be set to true even with empty list');
    }
}