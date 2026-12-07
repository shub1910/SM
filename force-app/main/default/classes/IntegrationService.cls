/*
* @Author : Jayprakash Bharti
* @CreatedDate : 19th AUG 2025
* @Description : Integration common service class
* @TestClass : IntegrationServiceTest
*/
/*****************************************************************************************************
* Version       Author      Date             Comment      
* 1.0           Jayprakash  19JUN2025        Initial draft
*****************************************************************************************************/
public class IntegrationService {
    private static String MDT_RECORD_LIMIT ='IntegrationService_RecordLimit';
    private static IntegrationService instance;
    private static Integer recordLimit =10;

    public IntegrationService(){
        List<AppSetting__mdt> apsMdt = [SELECT Id, TextValue__c, Label FROM AppSetting__mdt WHERE Label =:MDT_RECORD_LIMIT];
        recordLimit = (apsMdt!=null && apsMdt.size() > 0) ? Integer.valueOf(apsMdt[0].TextValue__c) : 10;
        system.debug('recordLimit>>'+recordLimit);
    }
    
  //  IntegrationService.handleIntegrations('integrationType', new List<Sobject>{'abc'});
    public static void handleIntegrations(String integrationType, List<Sobject> recordList) {
        if(Constants.isOracleSyncOn == true) {
            if((Trigger.isExecuting)){
                handleAsyncIntegrations(integrationType, recordList);
            }else{
                handleSyncIntegrations(integrationType, recordList); 
            }
            if(Test.isRunningTest()){
                 handleSyncIntegrations(integrationType, recordList); 
            }
        }
    }
    
    private static void handleAsyncIntegrations(String integrationType, List<Sobject> recordList){
        if(recordList != NULL) {
            
            // BIFURCATION: Only run Platform Event logic for the Sales Booking Cancellation scenario
            if (CancelBookingProcessEventHandler.isCancellationFlow == true) {
                
                //Sales Booking Cancellation Async Governor Limit Fix
                List<Cancel_Booking_Invoice_Sync__e> eventsToPublish = new List<Cancel_Booking_Invoice_Sync__e>();
                for(SObject rec : recordList) {
                    eventsToPublish.add(new Cancel_Booking_Invoice_Sync__e(
                        Record_Id__c = (String)rec.get('Id'),
                        Integration_Type__c = integrationType
                    ));
                }
                EventBus.publish(eventsToPublish);
                
            } else {
                // ORIGINAL LOGIC: Runs for everything else in the org untouched
            if(System.isQueueable()) {
                Database.executeBatch(new IntegrationHandlerBatchIterable(integrationType, recordList,recordLimit), recordLimit);
            }
                // Added by Akshay: Prevent AsyncException (Database.executeBatch cannot be called from a batch/future method).
                // If already in a future or batch context, we must use System.enqueueJob instead of executeBatch.
                else if (System.isFuture() || System.isBatch()) {
                    if (Limits.getQueueableJobs() < Limits.getLimitQueueableJobs()) {
                        System.enqueueJob(new IntegrationHandlerQueueable(integrationType, recordList));
                    } else {
                        System.debug('IntegrationService Limit reached: Cannot enqueue ' + integrationType + ' for ' + recordList.size() + ' records.');
                    }
                }
            else {
                if(recordList.size() < recordLimit){
                    System.enqueueJob(new IntegrationHandlerQueueable(integrationType, recordList));
                }else{
                    Database.executeBatch(new IntegrationHandlerBatchIterable(integrationType, recordList,recordLimit), recordLimit);
                }
            }
        } 
    }
    }
    
    private static void handleSyncIntegrations(String integrationType, List<Sobject> recordList ){
        OracleCalloutController.run(integrationType,recordList);
    }
}