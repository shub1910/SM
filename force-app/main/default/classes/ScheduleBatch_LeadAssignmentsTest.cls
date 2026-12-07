@isTest
private class ScheduleBatch_LeadAssignmentsTest {

    @isTest
    static void testScheduleBatchExecution() {
        
       List<Lead> leads = new List<Lead>();
        for (Integer i = 0; i < 5; i++) {
            leads.add(new Lead(LastName = 'Test' + i, Company = 'Company' + i, MobilePhone = '902834659', email='test@mail.com', Status = 'New', Last_activity_date_time__c = system.today().adddays(-30)));
        }
        insert leads;

        Test.startTest();
        ScheduleBatch_LeadAssignments scheduler = new ScheduleBatch_LeadAssignments();
        scheduler.execute(null); 
        Test.stopTest();

        List<AsyncApexJob> jobs = [
            SELECT Id, Status, JobType, NumberOfErrors, JobItemsProcessed
            FROM AsyncApexJob
            WHERE JobType = 'BatchApex'
        ];
    }
}