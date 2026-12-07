@IsTest
public class LeadReassignmentApexClassTest {
	@TestSetup
    public static void setupData(){
        //create test leads
       	Lead testLead1 = TestDataFactoryClass.createLead('Test1', 'New', 'test@gmail.com', '12345678');

        Lead testLead2 = TestDataFactoryClass.createLead('Test2', 'New', 'test12@gmail.com', '12846678');

        // Create Campaign for testing
        Campaign testCampaign = new Campaign(Name = 'Test Campaign');
        insert testCampaign;

      //  Interested_Project__c testProject = new Interested_Project__c(Name = 'Test Project');
     //   insert testProject;

        User testUser = [SELECT Id FROM User WHERE IsActive = true LIMIT 1];

     //   QueueSObject queue = new QueueSObject(QueueId = testUser.Id, SObjectType = 'Lead');
     //   insert queue;
    }
    @IsTest
    static void testGetPicklistFieldsValueset(){
        Test.startTest();
        List<LeadReassignmentApexClass.PicklistFieldDetails> picklistFields = LeadReassignmentApexClass.getPicklistFieldsValueset();
        Boolean leadSourceFound = false;
        for (LeadReassignmentApexClass.PicklistFieldDetails field : picklistFields) {
            if (field.fieldLabel == 'LeadSource') {
                leadSourceFound = true;
                System.assertNotEquals(0, field.picklistValueSet.size(), 'LeadSource picklist values should not be empty');
            }
        }
        System.assertEquals(true, leadSourceFound, 'LeadSource picklist field should be found');
        Test.stopTest();
    }
    @IsTest
    static void testGetFilteredList(){
        Test.startTest();

        //create a Filter Object for testing 
        LeadReassignmentApexClass.Filter filterObj = new LeadReassignmentApexClass.Filter();
        filterObj.Leadsource = 'web';
       // filterObj.status = 'Open';
        filterObj.Nationality = 'TestNationality';
        filterObj.PreferredLanguage = 'English';
        filterObj.Campaign = null;
        filterObj.Owners = new List<String>{UserInfo.getUserId()}; 

        List<Lead> filteredLeads = LeadReassignmentApexClass.getFilteredList(filterObj);
        for (Lead lead : filteredLeads) {
            System.assertEquals('Web', lead.LeadSource, 'Lead source should be Web');
            System.assertEquals('TestNationality', lead.Nationality__c, 'Nationality should be TestNationality');
            System.assertEquals('Open', lead.Status, 'Lead status should be Open');
            System.assertEquals('English', lead.Preferred_Language__c, 'Preferred language should be English');
        }
        Test.stopTest();
    }
}