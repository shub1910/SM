/**
* @Name : CTI_ProcessSOAQueueable
* @Description : Queueable class for processing SOA requests from Genesys CTI.
*                Asynchronously generates and emails SOA PDF documents for customer units.
* @Author : Prajwal Tijare
* @Last Modified By :
* @Last Modified On : Feb 11, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Feb 3, 2026 | Prajwal Tijare  | Initial Version
**/
public class CTI_ProcessSOAQueueable implements Queueable, Database.AllowsCallouts {

    private Id recordId;

    public CTI_ProcessSOAQueueable(Id recordId) {
        this.recordId = recordId;
    }

    public void execute(QueueableContext context) {
        SendSOAHandlerFromCallingList.generateAndEmailPDF(recordId);
    }
}