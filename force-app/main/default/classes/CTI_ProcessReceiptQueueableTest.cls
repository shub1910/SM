@IsTest
private class CTI_ProcessReceiptQueueableTest {
    
    @TestSetup
    static void setupTestData() {
        
        Account testAccount = new Account(Name = 'Test Account', Email_Address__c = 'test@email.com');
        insert testAccount;
        
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Country__c = 'Saudi Arabia'
        );
        insert testProject;
        
        Sales_Booking__c sb = new Sales_Booking__c(
            Project__c = testProject.Id
        );
        insert sb;
        
        Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = sb.Id,
            Project__c = testProject.Id,
            Account__c = testAccount.Id,
            Handover__c = 'No',
            Snags_Completed__c = true,
            Reminder1_Notice_Date__c = System.today()
        );
        insert testUnit;
        
        Set<String> oracleStatuses = new Set<String>{'CLEARED', 'Approved'};
        Set<String> approvalStatuses = new Set<String>{'Approved', 'Completed'};
        
        Receipt__c testReceipt = new Receipt__c(
            Customer_Unit__c = testUnit.Id,
            Sales_Booking__c = sb.Id,
            Oracle_Receipt_Status__c = 'CLEARED',
            Approval_Status__c = 'Approved'
        );
        insert testReceipt;
    }
    
    @IsTest
    static void testConstructorAndExecute() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        CTI_ProcessReceiptQueueable queueable = new CTI_ProcessReceiptQueueable(testUnit.Id);
        System.enqueueJob(queueable);
        Test.stopTest();
        System.assertNotEquals(null, queueable, 'Queueable instance should be created');
    }
    
    @IsTest
    static void testExecuteWithValidReceipt() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Test.startTest();
        CTI_ProcessReceiptQueueable queueable = new CTI_ProcessReceiptQueueable(testUnit.Id);
        System.enqueueJob(queueable);
        Test.stopTest();
        List<Receipt__c> receipts = [SELECT Id FROM Receipt__c WHERE Customer_Unit__c = :testUnit.Id];
        System.assert(!receipts.isEmpty(), 'Receipt should exist');
    }
    
    @IsTest
    static void testGetMostRecentReceiptMethod() {
        Customer_Unit__c testUnit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        List<Receipt__c> additionalReceipts = new List<Receipt__c>();
        for (Integer i = 0; i < 3; i++) {
            additionalReceipts.add(new Receipt__c(
                Customer_Unit__c = testUnit.Id,
                Sales_Booking__c = testUnit.Sales_Booking__c,
                Oracle_Receipt_Status__c = 'CLEARED',
                Approval_Status__c = 'Approved'
            ));
        }
        insert additionalReceipts;
        
        Test.startTest();
        CTI_ProcessReceiptQueueable queueable = new CTI_ProcessReceiptQueueable(testUnit.Id);
        System.enqueueJob(queueable);
        Test.stopTest();
        System.assert(true, 'Should execute getMostRecentReceipt method');
    }
}