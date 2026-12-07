@isTest
public class ProjectTriggerHandlerTest {
    @isTest
    static void testAfterInsert() {
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;
    }

    @isTest
    static void testAfterUpdate() {
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;

        proj.Name = 'Updated Test Project';
        update proj;
    }

    @isTest
    static void testRERAValidation() {
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;

        proj.Name = 'Updated Test Project';
        proj.Registered_with_RERA__c = 'Yes';

        try{
            update proj;
        } catch (DmlException e) {

        }
    }

    @isTest
    static void testRERAValidation1() {
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;

        proj.Name = 'Updated Test Project';
        proj.Registered_with_RERA__c = 'Yes';
        proj.RERA_Registration_Number__c = 'RERA123';

        try{
            update proj;
        } catch (DmlException e) {

        }
    }
}