@IsTest
public class LeadAssignmentServiceTest {
	@IsTest
	static void testAssignLeadsToQueue(){
		//create Lead assignment Rule
		Lead_Assignments_Rules__c rule1 = new Lead_Assignments_Rules__c (
			Sequence__c = 1,
            Lead_Source__c = 'Digital',
            Priority__c = 'P1',
            Assignment_Pool__c = 'Queue1',
         //   Evaluation_Logic__c = 'Preferred_Language__c == true && LeadSource == true && Priority__c == true',
            Active__c = true
		);
		Lead_Assignments_Rules__c rule2 = new Lead_Assignments_Rules__c (
			Sequence__c = 2,
            Lead_Source__c = 'Advertisement',
            Priority__c = 'P3',
            Assignment_Pool__c = 'Queue2',
            Active__c = true
		);
		Lead_Assignments_Rules__c rule3 = new Lead_Assignments_Rules__c (
			Sequence__c = 3,
            Assignment_Pool__c = 'Default_Queue',
            Active__c = true
		);
		insert new List<Lead_Assignments_Rules__c>{rule1, rule2, rule3};

		List<Lead> leads = new List<Lead>();
		for (Integer i = 0; i < 5; i++) {
            Lead lead = new Lead(
                FirstName = 'TestLead' + i,
                LastName = 'LastName',
                Company = 'TestCompany' + i,
                MobilePhone = '12345678' + i,  
            	Email = 'test' + i + '@gmail.com'
            );
            leads.add(lead);
		}
		insert leads;

		Test.startTest();
        Map<String, Set<Id>> result = LeadAssignmentService.assignLeadsToQueue(leads);
        Test.stopTest();
	}
	@IsTest
	static void testEvaluateComplexLogic(){
		//Create lead in rule 
		Lead lead = new Lead(
			LastName = 'LastName',
            LeadSource = 'Advertisement',
            Priority__c = 'P1',
			MobilePhone = '12345678',
			Email = 'test@gmail.com'
		);

		Lead_Assignments_Rules__c rule = new Lead_Assignments_Rules__c(
            Lead_Source__c = 'Advertisement',
            Priority__c = 'P1'
        //   	Evaluation_Logic__c = 'Preferred_Language__c == true && LeadSource == true && Priority__c == true'
        );

		Map<String, String> fieldValuesMap = new Map<String, String>{
            'LeadSource' => lead.LeadSource,
            'Priority__c' => lead.Priority__c
        };

		Test.startTest();
        Boolean result = LeadAssignmentService.evaluateComplexLogic(fieldValuesMap, rule.Evaluation_Logic__c, rule);
        Test.stopTest();

	//	System.assert(result, 'Evaluation logic should return true for matching lead and rule.');
	}
	@IsTest
	static void testReplacePlaceholdersWithValues(){
		// Create a Lead and a Rule
        Lead lead = new Lead(
            LeadSource = 'Advertisement',
            Priority__c = 'P2',
			MobilePhone = '12345678',
			Email = 'test@gmail.com'
        );
        
        Lead_Assignments_Rules__c rule = new Lead_Assignments_Rules__c(
            Lead_Source__c = 'Advertisement',
            Priority__c = 'P2',
            Evaluation_Logic__c = 'Preferred_Language__c == true && LeadSource == true && Priority__c == true'
        );

        Map<String, String> fieldValuesMap = new Map<String, String>{
            'LeadSource' => lead.LeadSource,
            'Priority__c' => lead.Priority__c
        };

        String result = LeadAssignmentService.replacePlaceholdersWithValues(fieldValuesMap, rule.Evaluation_Logic__c, rule);
	}
}