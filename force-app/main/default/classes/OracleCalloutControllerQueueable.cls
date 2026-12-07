public class OracleCalloutControllerQueueable implements Queueable , Database.AllowsCallouts{
	
	public List<Id> recordIds;
	public String methodName;
	public String receiptCategory;

	public OracleCalloutControllerQueueable(List<Id> recordIds, String methodName, String receiptCategory) {
        this.recordIds = recordIds;
		this.methodName = methodName;
		this.receiptCategory = receiptCategory;
    }

    public void execute(QueueableContext context) {
		system.debug('recordIds '+recordIds);
		system.debug('methodName '+methodName);
		system.debug('receiptCategory '+receiptCategory);
		if(this.methodName == 'InvoicePushCallout'){
			JLPaymentCalloutService.InvoicePushCallout(recordIds);
		}
		if(this.methodName == 'RecieptCallout'){
			JLPaymentCalloutService.RecieptCallout(recordIds, receiptCategory);
		}
        
    }
    
}