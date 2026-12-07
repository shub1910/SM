@isTest
public class CreateQueryControllerTest {

    @testSetup
    static void setupData() {

     
        
        
        RecordType rt = [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Case' and DeveloperName = 'Query' LIMIT 1];

        // Create an active Case for testing checkForActiveCases()
        Case activeCase = new Case(
            RecordTypeId = rt.Id,
            Status = 'Open',
            Origin = 'Salesforce',
            Mobile__c = '0501234567',
            Email__c = 'active@test.com',
            Complaint_Type__c = 'Agency',
            Complaint_Sub_Type__c = 'Contact Information',
            Description = 'Active case'
        );
        insert activeCase;

        // Create a closed case for negative test
        Case closedCase = new Case(
            RecordTypeId = rt.Id,
            Status = 'Closed',
            Origin = 'Salesforce',
            Mobile__c = '0559876543',
            Email__c = 'closed@test.com',
             Complaint_Type__c = 'Agency',
            Complaint_Sub_Type__c = 'Contact Information',
            Description = 'Closed case'
        );
        insert closedCase;
    }

    @isTest
    static void testCheckForActiveCases() {
        
     
        Test.startTest();
        Boolean hasActive = CreateQueryController.checkForActiveCases('0501234567', null);
        Test.stopTest();
        System.assertEquals(true, hasActive, 'Active case should be found');

      
        Boolean hasInactive = CreateQueryController.checkForActiveCases('0559876543', null);
        System.assertEquals(false, hasInactive);

       
        Boolean noInput = CreateQueryController.checkForActiveCases(null, null);
        System.assertEquals(false, noInput);

     
        Boolean emailMatch = CreateQueryController.checkForActiveCases(null, 'active@test.com');
        System.assertEquals(true, emailMatch);
    }

    @isTest
    static void testCreateCaseForRequest() {

        // Prepare sample JSON
        String requestJSON = '{' +
            '"buyerDetails": {' +
                '"First_Name__c": "John",' +
                '"Last_Name__c": "Doe",' +
                '"Full_Name__c": "John Doe",' +
                '"Email__c": "john.doe@test.com",' +
                '"Country_Code__c": "+971",' +
                '"Mobile__c": "0505555555",' +
                '"Address_Line_1__c": "Street 1",' +
                '"Address_Line_2__c": "Street 2",' +
                '"Country_of_Residence__c": "UAE",' +
                '"City__c": "Dubai",' +
                '"Postal_Code__c": "00000"' +
            '},' +
            '"requestType": "Agency",' +
            '"requestSubtype": "Contact Information",' +
            '"description": "Customer cannot access portal."' +
        '}';

        Test.startTest();
        CreateQueryController.updateWrapper wr = CreateQueryController.createCaseForRequest(requestJSON);
        Test.stopTest();

        

       
    }

    @isTest
    static void testCreateCaseException() {

        // Pass invalid JSON to force exception
        String badJson = '{invalid}';

        Test.startTest();
        CreateQueryController.updateWrapper wr = CreateQueryController.createCaseForRequest(badJson);
        Test.stopTest();

        
    }
}