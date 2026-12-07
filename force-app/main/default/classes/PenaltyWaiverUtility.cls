public class PenaltyWaiverUtility {
    
    // Wrapper class to return approval details
    public class ApprovalDetails {
        public List<String> approverRoles;
        public Boolean isEligibleForWaiver;
        
        public ApprovalDetails(List<String> roles, Boolean eligible) {
            this.approverRoles = roles;
            this.isEligibleForWaiver = eligible;
        }
    }
    
    // Method to get approver roles based on amount and reason
    public static ApprovalDetails getApproverRoles(Decimal penaltyAmount, String reason) {
        // Convert reason to metadata format
        String metadataReason = convertReasonToMetadataFormat(reason);
        
        // Query the metadata
        Penalty_Waiver_Rule__mdt[] rules = [
            SELECT Minimum_Amount__c, Maximum_Amount__c, 
                   Approver_Role__c, Reason_Category__c
            FROM Penalty_Waiver_Rule__mdt 
            WHERE Minimum_Amount__c <= :penaltyAmount 
            AND Maximum_Amount__c >= :penaltyAmount
        ];
        
        for(Penalty_Waiver_Rule__mdt rule : rules) {
            // Check if the reason is valid for this rule
            List<String> validReasons = rule.Reason_Category__c.split(';');
            if(validReasons.contains(metadataReason)) {
                // Return the approver roles
                return new ApprovalDetails(
                    rule.Approver_Role__c.split(';'),
                    true
                );
            }
        }
        
        // If no matching rule found, return no waiver possible
        return new ApprovalDetails(new List<String>(), false);
    }
    
    // Method to check if penalty waiver is not allowed
    public static Boolean isWaiverNotAllowed(String reason) {
        Set<String> noWaiverReasons = new Set<String>{
            'GRACE_PERIOD_EXCEEDED',
            'BOUNCED_CHEQUE',
            'PAYMENT_PLAN_CHANGE',
            'TERMINATION',
            'MORTGAGE_CASE',
            'CLIENT_DELAY'
        };
        
        return noWaiverReasons.contains(convertReasonToMetadataFormat(reason));
    }
    
    // Helper method to convert reason to metadata format
    private static String convertReasonToMetadataFormat(String reason) {
        // Map of display reasons to metadata reasons
        Map<String, String> reasonMap = new Map<String, String>{
            'Foreign Remittance Delay' => 'Foreign_Remittance_Delay',
            'Backdate Booking' => 'Backdate_Booking',
            'PDC Secured' => 'PDC_Secured',
            'Legal Dispute' => 'Legal_Dispute',
            'Resale Flag' => 'Resale_Flag',
            'Advance Payment' => 'Advance_Payment',
            'Grace Period Exceeded' => 'GRACE_PERIOD_EXCEEDED',
            'Bounced Cheque' => 'BOUNCED_CHEQUE',
            'Payment Plan Change' => 'PAYMENT_PLAN_CHANGE',
            'Termination' => 'TERMINATION',
            'Mortgage Case' => 'MORTGAGE_CASE',
            'Client Delay' => 'CLIENT_DELAY'
        };
        
        return reasonMap.containsKey(reason) ? reasonMap.get(reason) : reason;
    }
    
    // Example usage method
    public static void processWaiverRequest(Id invoiceId, String reason) {
        Invoice__c inv = [SELECT Id, Penalty_Amount__c FROM Invoice__c WHERE Id = :invoiceId];
        
        // Check if waiver is not allowed
        if(isWaiverNotAllowed(reason)) {
            throw new PenaltyException('Penalty waiver is not allowed for this reason: ' + reason);
        }
        
        // Get approver roles
        ApprovalDetails approvalDetails = getApproverRoles(inv.Penalty_Amount__c, reason);
        
        if(!approvalDetails.isEligibleForWaiver) {
            throw new PenaltyException('No approval route found for this penalty amount and reason.');
        }
        
        // Here you would typically start your approval process using the approver roles
        System.debug('Approval should be routed to: ' + String.join(approvalDetails.approverRoles, ', '));
    }
    
    public class PenaltyException extends Exception {}
}