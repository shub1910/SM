/**********************************************************************************************************
* Class Name: EmailDispatcherBatch
* Description : Batch Class for Sending an Email in chunks
* Test Class : EmailDispatcherServiceTest
*************************************************************************************************************/
public class EmailDispatcherBatch implements Database.Batchable<EmailDispatcherService.EmailMessageWrapper> {
    private List<EmailDispatcherService.EmailMessageWrapper> emailMessageWrapper = new List<EmailDispatcherService.EmailMessageWrapper>();
    /*******************************************************************************************************************************
* Method Name: constructor for EmailDispatcherBatch
* Description :
*********************************************************************************************************************************/
    public EmailDispatcherBatch(List<EmailDispatcherService.EmailMessageWrapper> emailMessageWrapper) {
        this.emailMessageWrapper = emailMessageWrapper;
    }
    /*******************************************************************************************************************************
* Method Name: Iterable Start Method
* Description :
*********************************************************************************************************************************/
    public Iterable<EmailDispatcherService.EmailMessageWrapper> start(Database.BatchableContext bc) {
        return emailMessageWrapper;
    }
    /*******************************************************************************************************************************
* Method Name: Execute Method
* Description :
*********************************************************************************************************************************/
    public void execute(Database.BatchableContext bc, List<EmailDispatcherService.EmailMessageWrapper> scope) {
        EmailDispatcherService.SendEmail(scope);
    }
    /*******************************************************************************************************************************
* Method Name: Finish Method
* Description :
*********************************************************************************************************************************/
    public void finish(Database.BatchableContext bc) {
        System.debug(LoggingLevel.DEBUG,'EmailDispatcherBatch is completed.');
    }
}