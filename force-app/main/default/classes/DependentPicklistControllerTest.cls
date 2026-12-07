//created by: salwa.nasr@dxfuturetech.com

@isTest
public class DependentPicklistControllerTest {

    @testSetup
    static void setupTestData() {
     
        List<Operating_Units__c> operatingUnits = new List<Operating_Units__c>{
            new Operating_Units__c(Name = 'Operating Unit 1'),
            new Operating_Units__c(Name = 'Operating Unit 2')
        };
        insert operatingUnits;

     
        List<Project__c> projects = new List<Project__c>{
            new Project__c(Name = 'Project 1', Project_Code__c = 'P1', Operating_Unit__c = operatingUnits[0].Id),
            new Project__c(Name = 'Project 2', Project_Code__c = 'P2', Operating_Unit__c = operatingUnits[1].Id)
        };
        insert projects;


        insert new Agency__c(Name = 'Agency 1');
    }
    
     @isTest
    static void testGetOperatingUnits() {
      
        Test.startTest();
        List<Operating_Units__c> operatingUnits = DependentPicklistController.getOperatingUnits();
        Test.stopTest();


        System.assertNotEquals(null, operatingUnits, 'Operating Units should not be null.');
        System.assertEquals(2, operatingUnits.size(), 'There should be 2 Operating Units.');
       
    }
    
        @isTest
    static void testGetProjectsByOperatingUnit() {
     
        Operating_Units__c operatingUnit = [SELECT Id FROM Operating_Units__c WHERE Name = 'Operating Unit 1' LIMIT 1];


        Test.startTest();
        List<Project__c> projects = DependentPicklistController.getProjectsByOperatingUnit(operatingUnit.Id);
        Test.stopTest();
    }

    @isTest
    static void testUpdateAgencyRecord_WithMock() {
      
        Agency__c agency = [SELECT Id FROM Agency__c WHERE Name = 'Agency 1' LIMIT 1];
        Operating_Units__c operatingUnit = [SELECT Id FROM Operating_Units__c WHERE Name = 'Operating Unit 1' LIMIT 1];
        Project__c project = [SELECT Id, Name FROM Project__c WHERE Name = 'Project 1' LIMIT 1];

        // Prepare input parameters
        List<Project__c> selectedProjects = new List<Project__c>{ project };
        String selectedOperatingUnit = operatingUnit.Id;
        String agencyId = agency.Id;

      
        Test.setMock(HttpCalloutMock.class, new MockGenerateNOCLWCController());

 
        Test.startTest();
        DependentPicklistController.updateAgencyRecord(selectedProjects, selectedOperatingUnit, agencyId);
        Test.stopTest();

    
        Agency__c updatedAgency = [SELECT Interested_Project__c, Operating_Unit__c, NOC_Generated__c FROM Agency__c WHERE Id = :agencyId];
        System.assertEquals(selectedOperatingUnit, updatedAgency.Operating_Unit__c, 'Operating Unit mismatch.');
        System.assertEquals('Project 1', updatedAgency.Interested_Project__c, 'Interested Project mismatch.');
        System.assertEquals(true, updatedAgency.NOC_Generated__c, 'NOC Generated flag should be true.');
    }


    public class MockGenerateNOCLWCController implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"success": true}');
            return res;
        }
    }
}