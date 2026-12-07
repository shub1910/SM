global class ScheduleBatch_LeadAssignments implements Schedulable {
    global void execute(SchedulableContext sc) {
        
        Database.executeBatch(new Batch_UpdateLeadPVtoTSAOwner(), 200);
        
        System.scheduleBatch(new Batch_UpdateLeadTSAOwner(), 'Batch_UpdateLeadTSAOwner', 60); 
        
        System.scheduleBatch(new Batch_UpdateLeadSalesRMOwner(), 'Batch_UpdateLeadSalesRMOwner', 120);
    }
    
    /* ScheduleBatch_LeadAssignments m = new ScheduleBatch_LeadAssignments();
        String sch = '0 0 4 * * ?';
        String jobID = System.schedule('Batch_UpdateLeadPVtoTSAOwner', sch, m);

		CronTrigger jobRecord = [SELECT  Id FROM CronTrigger  where CronJobDetail.Name = 'Batch_UpdateLeadPVtoTSAOwner'];
		System.abortJob(jobRecord.Id);
	*/
    
}