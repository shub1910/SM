/*
 * Name:  ReopenPopCaseController.cls
 * Description: Controller for the 'Reopen Case' Quick Action on POP Case.
 *              1. Queries the linked Receipt and validates it meets criteria.
 *              2. Clones the Receipt (all fields) as a backup.
 *              3. Reverses the original Receipt.
 * Created Date: 10th June 2026
 */
public class ReopenPopCaseController {

    @AuraEnabled
    public static Id reopenCase(Id caseId) {
        try {
            // Step 1: Query the Case to get the linked Receipt and ALL fields for cloning
            Set<String> caseFieldApiNames = Schema.SObjectType.Case.fields.getMap().keySet();
            String caseQuery = 'SELECT ' + String.join(new List<String>(caseFieldApiNames), ', ')
                             + ' FROM Case WHERE Id = :caseId LIMIT 1';
            Case originalCase = Database.query(caseQuery);

            if (originalCase.Receipt__c == null) {
                throw new AuraHandledException(
                    'No receipt is linked to this case. Cannot proceed with reopen.'
                );
            }

            // Step 1.5: Verify no child cases exist with 'Receipt Multi Allocation' RecordType
            Integer multiAllocationChildren = [SELECT COUNT() FROM Case WHERE ParentId = :caseId AND RecordType.DeveloperName = 'Receipt_Multi_Allocation'];
            if (multiAllocationChildren > 0) {
                throw new AuraHandledException(
                    'This Reopen functionality is not applicable for Multi Allocation POP cases.'
                );
            }

            Id originalReceiptId = originalCase.Receipt__c;

            // Step 2: Dynamically build query to fetch ALL fields on Receipt
            Set<String> receiptFieldApiNames = Schema.SObjectType.Receipt__c.fields.getMap().keySet();
            String receiptQuery = 'SELECT ' + String.join(new List<String>(receiptFieldApiNames), ', ')
                                + ' FROM Receipt__c WHERE Id = :originalReceiptId LIMIT 1';
            Receipt__c originalReceipt = Database.query(receiptQuery);

            // Step 3: Clone ALL fields of the Receipt and insert
            Receipt__c clonedReceipt = buildUnidentifiedReceiptClone(originalReceipt, System.today());
            
            insert clonedReceipt;

            // Step 5: Reverse the original Receipt
            update new Receipt__c(
                Id                       = originalReceiptId,
                Is_Receipt_Reversed__c   = true,
                Oracle_Receipt_Status__c = 'REVERSED',
                Reason_For_Revesal__c    = 'Case Reopen',
                Reversal_Date__c         = System.today(),
                Reversal_GL_Date__c      = System.today(),
                Case__c                  = caseId
            );

            // Step 6: Update the CURRENT Case instead of cloning
            originalCase.Receipt__c = null;
            
            // Replicate 'Create SR' LWC logic to automatically trigger the flow
            String newStatus = 'Pending for Finance Approval';
            if (originalCase.Is_Customer_POA__c == true) {
                newStatus = 'Pending with Legal Team';
            } else if (originalCase.Mode_of_payment__c == 'Crypto' && originalCase.USDT_Amount__c >= 25000) {
                newStatus = 'Pending for Finance Crypto Validation Approval';
            }
            originalCase.Status = newStatus;
            
            update originalCase;

            // Return the current Case Id so the UI can refresh it
            return caseId;

        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            System.debug('ReopenPopCaseController Error: ' + e.getMessage() + ' | ' + e.getStackTraceString());
            throw new AuraHandledException('An error occurred while reopening the case: ' + e.getMessage());
        }
    }

    public static Receipt__c buildUnidentifiedReceiptClone(Receipt__c originalReceipt, Date unidentifiedGlDate) {
        Receipt__c clonedReceipt = originalReceipt.clone(false, false, false, false);
        clonedReceipt.Parent_Receipt__c = originalReceipt.Id;

        clonedReceipt.Unidentified__c = true;
        clonedReceipt.Is_Converted_To_Identified__c = false;
        clonedReceipt.Sales_Booking__c = null;
        clonedReceipt.Customer_Unit__c = null;
        clonedReceipt.Project__c = null;
        clonedReceipt.Case__c = null;

        // Reset specific fields as per requirements
        clonedReceipt.Fund_Transfer_Amount__c = 0;
        clonedReceipt.Refund_Amount__c = 0;
        clonedReceipt.Applied_Amount_Number__c = 0;
        clonedReceipt.Oracle_Number__c = null;
        clonedReceipt.GL_Date__c = null;
        clonedReceipt.Reversal_GL_Date__c = null;
        clonedReceipt.Sync_Receipt_to_Oracle__c = false;
        clonedReceipt.Sync_Receipt_Reversal_to_Oracle__c = false;
        clonedReceipt.Sync_Unidentified_Receipt_to_Oracle__c = true;
        clonedReceipt.OIC_Paas_Id__c = null;
        clonedReceipt.Reason_For_Revesal__c = null;
        clonedReceipt.Is_Receipt_Reversed__c = false;
        //clonedReceipt.Copado_External_Id__c = null;
        clonedReceipt.GL_Date_Unidentified__c = unidentifiedGlDate;
        clonedReceipt.AML_Case_Status__c = null;
        clonedReceipt.Receipt_Due_Deligence_Status__c = null;
        clonedReceipt.Reversal_Type__c = null;
        clonedReceipt.Reversal_Date__c = null;
        clonedReceipt.Receipt_Reversal_OIC_Paas_Id__c = null;
        clonedReceipt.Receipt_Reversal_Response_Message__c = null;
        clonedReceipt.Receipt_Reversal_Response_Status__c = null;
        clonedReceipt.Oracle_Receipt_Status__c = 'CLEARED';

        return clonedReceipt;
    }
}