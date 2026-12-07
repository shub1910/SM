@isTest
public class HandoverUndertakingControllerTest {
@isTest
    static void testGetCaseNGenerateUndertaking() {
        
        Project__c proj = new Project__c(Name = 'Test Project', Project_Code__c = 'TP01');
        insert proj;

       
        Sales_Booking__c sb = new Sales_Booking__c(Project__c = proj.Id);
        insert sb;

        
        Building__c building = new Building__c(Name = 'B1', Building_Code__c = 'B001', Project__c = proj.Id);
        insert building;

       
        Inventory__c inv = new Inventory__c(
            //Name = 'Unit 101',
            Unit_Type__c = 'Apartment',
            Unit_Name__c = 'Unit101',
            Unit_Code__c = 'U101',
            Project__c = proj.Id
        );
        insert inv;

        
        Customer_Unit__c cu = new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Project__c = proj.Id,
            Building__c = building.Id,
            Inventory__c = inv.Id,
            Status__c = 'Active'
        );
        insert cu;

       
        RecordType rt = [SELECT Id FROM RecordType WHERE SObjectType = 'Case' AND DeveloperName = 'Handover' LIMIT 1];

       
        Case testCase = new Case(
            RecordTypeId = rt.Id,
            New_Customer_Unit__c = cu.Id,
            Is_SPA_Generated__c = false,
            Status = 'New',
            Origin = 'Phone'
        );
        insert testCase;

       
        Test.startTest();
        String result = handoverUndertakingController.getCaseNGenerateUndertaking(testCase.Id);
        Test.stopTest();

        System.assertEquals('success', result);
    }
}