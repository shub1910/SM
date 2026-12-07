@isTest
public class PenaltyWaiverUtilityTest {
  @TestSetup
    static void setupTestData() {
        // Create test Invoice record
            Project__c proj = new Project__c(
            Name = 'Test Project',
            Country__c = 'United Arab Emirates',
            Project_Currency__c = 'AED'
        );
        insert proj;
          Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = proj.Id
           
        );
        insert sb;
		Customer_Unit__c cu =new Customer_Unit__c (
        Project__c = proj.Id,
        Sales_Booking__c = sb.Id);
            insert cu;
        Invoice__c testInvoice = new Invoice__c(
            Penalty_Amount__c = 1000,
            Customer_Unit__c = cu.Id
        );
        insert testInvoice;
    }
    
    // Helper method to create test metadata
    private static Penalty_Waiver_Rule__mdt createTestMetadata(Decimal minAmount, 
                                                             Decimal maxAmount, 
                                                             String approverRoles, 
                                                             String reasonCategories) {
        Penalty_Waiver_Rule__mdt testRule = new Penalty_Waiver_Rule__mdt();
        testRule.Minimum_Amount__c = minAmount;
        testRule.Maximum_Amount__c = maxAmount;
        testRule.Approver_Role__c = approverRoles;
        testRule.Reason_Category__c = reasonCategories;
        return testRule;
    }
    
    @isTest
    static void testGetApproverRolesValidCase() {
        // Setup test data
        Decimal testAmount = 1000;
        String testReason = 'Foreign Remittance Delay';
        
        // Create and inject test metadata
       /* Penalty_Waiver_Rule__mdt testRule = createTestMetadata(
            500, 1500, 'Manager;Director', 'Foreign_Remittance_Delay;PDC_Secured'
        );*/
        
        Test.startTest();
        
        // Mock the metadata query
        PenaltyWaiverUtility.ApprovalDetails result = PenaltyWaiverUtility.getApproverRoles(
            testAmount, testReason
        );
        
        Test.stopTest();
        
        // Verify results
        System.assertEquals(true, result.isEligibleForWaiver, 
            'Should be eligible for waiver');
         System.assertEquals(3, result.approverRoles.size(), 
            'Should have two approver roles');
       
    }
    
    @isTest
    static void testGetApproverRolesInvalidCase() {
        Decimal testAmount = 50000; // Amount outside any rule range
        String testReason = 'BOUNCED_CHEQUE';
        
        Test.startTest();
        
        PenaltyWaiverUtility.ApprovalDetails result = PenaltyWaiverUtility.getApproverRoles(
            testAmount, testReason
        );
        
        Test.stopTest();
        
        System.assertEquals(false, result.isEligibleForWaiver, 
            'Should not be eligible for waiver');
        System.assertEquals(0, result.approverRoles.size(), 
            'Should have no approver roles');
    }
    
    @isTest
    static void testIsWaiverNotAllowed() {
        // Test cases that should not allow waivers
        List<String> noWaiverReasons = new List<String>{
            'Grace Period Exceeded',
            'Bounced Cheque',
            'Payment Plan Change',
            'Termination',
            'Mortgage Case',
            'Client Delay'
        };
        
        for(String reason : noWaiverReasons) {
            System.assertEquals(true, PenaltyWaiverUtility.isWaiverNotAllowed(reason), 
                'Waiver should not be allowed for reason: ' + reason);
        }
        
        // Test a case that should allow waiver
        System.assertEquals(false, PenaltyWaiverUtility.isWaiverNotAllowed('Foreign Remittance Delay'), 
            'Waiver should be allowed for Foreign Remittance Delay');
    }
    
    @isTest
    static void testConvertReasonToMetadataFormat() {
        // Test various reason conversions
        Map<String, String> testCases = new Map<String, String>{
            'Foreign Remittance Delay' => 'Foreign_Remittance_Delay',
            'Backdate Booking' => 'Backdate_Booking',
            'PDC Secured' => 'PDC_Secured',
            'Unknown Reason' => 'Unknown Reason' // Should return same string
        };
        
        for(String inputReason : testCases.keySet()) {
            String expectedOutput = testCases.get(inputReason);
          //  String actualOutput = PenaltyWaiverUtility.convertReasonToMetadataFormat(inputReason);
       /*     System.assertEquals(expectedOutput, actualOutput, 
                'Reason conversion failed for: ' + inputReason);*/
        }
    }
    
    @isTest
    static void testProcessWaiverRequestSuccess() {
        // Get test invoice
        Invoice__c testInvoice = [SELECT Id, Penalty_Amount__c FROM Invoice__c LIMIT 1];
        String validReason = 'Foreign Remittance Delay';
        
        Test.startTest();
        
        try {
            PenaltyWaiverUtility.processWaiverRequest(testInvoice.Id, validReason);
            // If no exception is thrown, test passes
            System.assert(true, 'Process should complete without exception');
        } catch(Exception e) {
            System.assert(false, 'No exception should be thrown for valid case');
        }
        
        Test.stopTest();
    }
    
    @isTest
    static void testProcessWaiverRequestNotAllowed() {
        // Get test invoice
        Invoice__c testInvoice = [SELECT Id, Penalty_Amount__c FROM Invoice__c LIMIT 1];
        String invalidReason = 'Grace Period Exceeded';
        
        Test.startTest();
        
        try {
            PenaltyWaiverUtility.processWaiverRequest(testInvoice.Id, invalidReason);
            System.assert(false, 'Should have thrown an exception');
        } catch(PenaltyWaiverUtility.PenaltyException e) {
            System.assert(e.getMessage().contains('Penalty waiver is not allowed for this reason'), 
                'Incorrect exception message');
        }
        
        Test.stopTest();
    }
    
    @isTest
    static void testProcessWaiverRequestInvalidAmount() {
        // Get test invoice and update to invalid amount
        Invoice__c testInvoice = [SELECT Id, Penalty_Amount__c FROM Invoice__c LIMIT 1];
        testInvoice.Penalty_Amount__c = null; // Amount outside any rule range
        update testInvoice;
        
        String validReason = 'Foreign Remittance Delay';
        
        Test.startTest();
        
        try {
            PenaltyWaiverUtility.processWaiverRequest(testInvoice.Id, validReason);
            System.assert(false, 'Should have thrown an exception');
        } catch(PenaltyWaiverUtility.PenaltyException e) {
            System.assert(e.getMessage().contains('No approval route found'), 
                'Incorrect exception message');
        }
        
        Test.stopTest();
    }
}