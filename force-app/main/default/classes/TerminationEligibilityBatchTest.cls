@IsTest
public class TerminationEligibilityBatchTest {

    @testSetup
    static void setupData() {

        Project__c proj = new Project__c(Name = 'Test Project', Completion__c = 10.3);
        insert proj;
          Project__c proj1 = new Project__c(Name = 'Testr Project', Completion__c = 1);
        insert proj1;
        
        Account acc = new Account(Name = 'Test Account');
        insert acc;

      
        Sales_Booking__c booking = new Sales_Booking__c(
            Account__c = acc.Id,
            Status__c = 'Closed',
             Project__c = proj.Id
        );
        insert booking;

       
        Id catART = Schema.SObjectType.Termination_Schema__c
            .getRecordTypeInfosByDeveloperName()
            .get('Category_A')
            .getRecordTypeId();

        Id catBRT = Schema.SObjectType.Termination_Schema__c
            .getRecordTypeInfosByDeveloperName()
            .get('Category_B')
            .getRecordTypeId();

        Id catCRT = Schema.SObjectType.Termination_Schema__c
            .getRecordTypeInfosByDeveloperName()
            .get('Category_C')
            .getRecordTypeId();

       
        insert new List<Termination_Schema__c>{
            new Termination_Schema__c(
                Name = 'Category A',
                RecordTypeId = catART,
                Evaluation_Logic_Category_A__c = 'Project_Completion__c <= {{Project_Completion__c}}',
                Project_Completion__c = 20
            ),
            new Termination_Schema__c(
                Name = 'Category B',
                RecordTypeId = catBRT,
                Evaluation_Logic_Category_B__c = 'Project_Completion__c <= {{Project_Completion__c}}',
                Project_Completion__c = 1
            ),
            new Termination_Schema__c(
                Name = 'Category C',
                RecordTypeId = catCRT
            )
        };

         Termination_Schema__c ter = [Select id from Termination_Schema__c  where name = 'Category A' LIMIT 1];
        ter.Project_Completion__c = 30;
        update ter;
    
        insert new List<Customer_Unit__c>{
            new Customer_Unit__c(
                Name = 'CU-1',
                Account__c = acc.Id,
                Sales_Booking__c = booking.Id,
                Outstanding_Installment_Amount__c = 1000,
                DLD_Fee_Number__c = 111,
                Project__c = proj.Id,
                Selling_Price_Number__c = 333
            ),
            new Customer_Unit__c(
                Name = 'CU-2',
                Account__c = acc.Id,
                Sales_Booking__c = booking.Id,
                Project__c = proj1.Id,
                Outstanding_Installment_Amount__c = 1000,
                DLD_Fee_Number__c = 111,
                Selling_Price_Number__c = 333)
        };
            
        Customer_Unit__c cu = [Select id from Customer_Unit__c where name = 'CU-1' LIMIT 1];
        cu.name = 'cd';
        update cu;
    }

    @IsTest
    static void testBatchExecution() {
   Customer_Unit__c checkCU = [SELECT Id, Project_Completion__c FROM Customer_Unit__c LIMIT 1];
    System.debug('Formula Value in Test: ' + checkCU.Project_Completion__c);
        Test.startTest();
        Database.executeBatch(new TerminationEligibilityBatch(), 5);
        Test.stopTest();

       
    }
    
     @IsTest
    static void testBatchExecutionNegative() {
        Project__c proj = [SELECT Id, name FROM Project__c LIMIT 1];
        proj.Completion__c = 99;
        update proj;
       Test.startTest(); 
        Database.executeBatch(new TerminationEligibilityBatch(), 5);
        Test.stopTest();

       
    }
    
    @IsTest
    static void testBatchExecutionError() {
      Termination_Schema__c ter = [Select id from Termination_Schema__c where Name = 'Category A'];
        ter.Evaluation_Logic_Category_A__c = '1+@';
        update ter;
       Test.startTest(); 
        Database.executeBatch(new TerminationEligibilityBatch(), 5);
        Test.stopTest();

       
    }


    @IsTest
    static void testScheduledExecution() {

        Test.startTest();
        System.schedule(
            'TerminationEligibilityBatchSchedule',
            '0 0 0 1 1 ? 2099',
            new TerminationEligibilityBatch()
        );
        Test.stopTest();

       
    }
}