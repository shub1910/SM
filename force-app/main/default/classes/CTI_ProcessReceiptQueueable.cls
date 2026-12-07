/**
* @Name : CTI_ProcessReceiptQueueable
* @Description : Queueable class for processing Receipt requests from Genesys CTI.
*                Retrieves most recent valid receipt, generates PDF, and emails to customer.
* @Author : Prajwal Tijare
* @Last Modified By :
* @Last Modified On : Feb 11, 2026
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Feb 3, 2026 | Prajwal Tijare  | Initial Version
**/
public class CTI_ProcessReceiptQueueable implements Queueable, Database.AllowsCallouts {
    private String unitId;
    
    public CTI_ProcessReceiptQueueable(String unitId) {
        this.unitId = unitId;
    }
    
    public void execute(QueueableContext qc) {
        try {
            Receipt__c recentReceipt = getMostRecentReceipt(unitId);
            if (recentReceipt != null) {
                Map<Id, Id> receiptToContentVerId = ReceiptEmailHelper.generateAndLinkDocuments(
                    new List<Receipt__c>{recentReceipt}
                );
                if (!receiptToContentVerId.isEmpty()) {
                    ReceiptEmailHelper.sendEmails(new List<Receipt__c>{recentReceipt},receiptToContentVerId);
                }
            }
        } catch(Exception e) {
            System.debug('Error processing receipt for unit ' + unitId + ': ' + e.getMessage());
        }
    }
    
    private Receipt__c getMostRecentReceipt(String unitId) {
        try {
            Set<String> oracleStatuses = Constants.RECEIPT_ORACLE_STATUS;
            Set<String> approvalStatuses = Constants.RECEIPT_APPROVAL_STATUS;
            
            return [SELECT Id, Name, Sales_Booking__c, Customer_Unit__c,Customer_Unit__r.Sales_Booking__c 
                    FROM Receipt__c 
                    WHERE Customer_Unit__c = :unitId 
                    AND Oracle_Receipt_Status__c IN :oracleStatuses
                    AND Approval_Status__c IN :approvalStatuses
                    ORDER BY CreatedDate DESC 
                    LIMIT 1];
        } catch(Exception e) {
            return null;
        }
    }
}