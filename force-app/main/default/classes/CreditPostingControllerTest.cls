@isTest
private class CreditPostingControllerTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Project__c proj = new Project__c(
            Project_Code__c = 'TV',
            Project_Currency__c = 'AED'
        );
        insert proj;
        
        Building__c bld = new Building__c(Project__c = proj.Id);
        insert bld;
        
        Floor__c fl = new Floor__c(Building__c = bld.Id,Floor_Code__c ='0012',Project__c = proj.Id,Alias__c='F!2');
        insert fl;
        
      
        
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(
            First_Name__c = 'Test Booking',
            Email__c = 'test@example.com',
            KYC_Done__c = false,
           
            Project__c = proj.Id
            
        );
        insert testSalesBooking;
        
        Customer_Unit__c cu = new Customer_Unit__c(
          
            Project__c = proj.Id,
            Sales_Booking__c = testSalesBooking.Id
        );
        insert cu;
        
        // Create test case
        Case testCase = new Case(
            Subject = 'Test Case',
            Existing_Customer_Unit__c = cu.id,
            Credit_Posted__c = false
        );
        insert testCase;
        
        // Create test invoice (assuming there's an Invoice__c object)
        // Adjust the fields according to your actual Invoice__c object schema
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = cu.Id
            // Add any required fields here
        );
        insert testInvoice;
        
        // Create Penalty Waiver Request associated with Case and Invoice
        Penaty_Waiver_Request__c pwr = new Penaty_Waiver_Request__c(
            Case__c = testCase.Id,
            Invoice__c = testInvoice.Id
        );
        insert pwr;
        
        // Create Transaction Type
        Transaction_Type__c tt = new Transaction_Type__c(
           
            AR_Transaction_Type_Name__c = 'Test AR Transaction Type',
            Transaction_Category__c = 'Credit Note',
            Transaction_Type_ID__c = 'TT-001',
            SF_Transaction_Type_Name__c = 'Penalty Invoice',
            Transaction_Type_Description__c = 'Test Description'
        );
        insert tt;
        
        // Create Debit Memo
        Debit_Memo__c dm = new Debit_Memo__c(
            Invoice__c = testInvoice.Id,
            Transaction_Type__c = 'Penalty',
            Debit_Amount_Number__c = 100.00
        );
        insert dm;
    }
    
    @isTest
    static void testCreateCreditPostingSuccess() {
        // Get the test case
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        Test.startTest();
        Map<String, Object> result = CreditPostingController.createCreditPosting(testCase.Id);
        Test.stopTest();
        
        // Verify the result
        System.assertEquals(true, result.get('success'), 'Expected successful credit posting');
        
        // Verify that Credit Memos were created
        List<Credit_Memo__c> creditMemos = [SELECT Id, Debit_Memo__c, Credit_Amount_Number__c FROM Credit_Memo__c];
        System.assertNotEquals(0, creditMemos.size(), 'Expected at least one Credit Memo to be created');
        
        // Verify that Case was updated
        Case updatedCase = [SELECT Id, Credit_Posted__c FROM Case WHERE Id = :testCase.Id];
        System.assertEquals(true, updatedCase.Credit_Posted__c, 'Expected Credit_Posted__c to be true after posting');
    }
    
    @isTest
    static void testCreateCreditPostingWithNoInvoice() {
        // Create a new case with no associated invoices
        Case caseWithNoInvoice = new Case(
            Subject = 'Case Without Invoice',
           
            Credit_Posted__c = false
        );
        insert caseWithNoInvoice;
        
        Test.startTest();
        Map<String, Object> result = CreditPostingController.createCreditPosting(caseWithNoInvoice.Id);
        Test.stopTest();
        
        // Should still be successful but no credit memos created
        System.assertEquals(true, result.get('success'), 'Expected successful processing even with no invoices');
        
        // Case should still be updated
        Case updatedCase = [SELECT Id, Credit_Posted__c FROM Case WHERE Id = :caseWithNoInvoice.Id];
        System.assertEquals(true, updatedCase.Credit_Posted__c, 'Expected Credit_Posted__c to be true after posting');
    }
    
    @isTest
    static void testCreateCreditPostingWithNoTransactionType() {
        // Get the test case
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        
        // Delete the transaction type
        delete [SELECT Id FROM Transaction_Type__c];
        
        Test.startTest();
        Map<String, Object> result = CreditPostingController.createCreditPosting(testCase.Id);
        Test.stopTest();
        
        // Should still be successful even with no transaction type
        System.assertEquals(true, result.get('success'), 'Expected successful processing even with no transaction type');
        
        // Verify Credit Memos were created with null transaction type
        List<Credit_Memo__c> creditMemos = [SELECT Id, Transaction_Type__c FROM Credit_Memo__c];
        System.assertNotEquals(0, creditMemos.size(), 'Expected at least one Credit Memo to be created');
        System.assertEquals(null, creditMemos[0].Transaction_Type__c, 'Expected Transaction_Type__c to be null');
    }
    
    @isTest
    static void testCreateCreditPostingError() {
        // Create an invalid ID to force an error
        Id invalidId = '001000000000000AAA';
        
        Test.startTest();
        Map<String, Object> result = CreditPostingController.createCreditPosting(invalidId);
        Test.stopTest();
        
        // Verify the error result
        System.assertEquals(false, result.get('success'), 'Expected failure for invalid ID');
        System.assertNotEquals(null, result.get('message'), 'Expected error message to be returned');
    }
}