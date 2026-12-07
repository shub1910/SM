@isTest
public class createRefundController_Test {
    
    @testSetup
    public static void setup() {
        Lead lead = TestDataFactoryClass.getLead();
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, true);
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1, true);
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(lead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Building__c> builList = TestDataFactoryClass.createBuildingRecord(1, projList[0].Id, true);
        List<Inventory__c> invenList = TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, builList[0].Id, false);
        List<Customer_Unit__c> csuList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, builList[0].Id, invenList[0].Id, sbList[0].Id, 1, false);
        for(Customer_Unit__c cu : csuList){
            cu.Status__c = 'Verified';
        }
        Insert csuList[0];
        Customer_Unit__c c = [SELECT Id, Unit_Active__c FROM Customer_Unit__c WHERE Id =: csuList[0].Id];
        system.debug('csuList==>0'+c);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, true);
        List<Case> caseList = TestDataFactoryClass.createCase(1, true, sbList[0].Id);
       // createRefundController.getCustomerUnitDetails(csuList[0].Id);
    }
    @isTest
    static void testGetCustomerUnitDetails_EOIRefund() {
        // Fetch test Account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Call the method with 'EOI Refund'
        createRefundController.customerUnitWrapper result = createRefundController.getCustomerUnitDetails(testAccount.Id, 'EOI Refund');

    }
    @isTest
    static void testCreateRefundCase_Success() {
        Receipt__c rc = [SELECT Id FROM Receipt__c LIMIT 1];
        
        Case testCase = new Case(
            Subject = 'Refund Request',
            Status = 'New',
            Origin = 'Web',
            Receipt__c = rc.Id
        );
        
        // Call the method
        Id caseId = createRefundController.createRefundCase(testCase);
        
        
        // Verify the case is inserted
        Case insertedCase = [SELECT Id, Subject, Status FROM Case WHERE Id = :caseId];
        System.assertEquals('Refund Request', insertedCase.Subject);
        System.assertEquals('New', insertedCase.Status);
    }
    @isTest
    static void testCreateRefundCase_Exception() {
        try {
            // Create an invalid Case record (missing required fields)
            Case invalidCase = new Case();
            createRefundController.createRefundCase(invalidCase);
           // System.assert(false, 'Expected exception was not thrown');
        } catch (AuraHandledException e) {
          //  System.assert(e.getMessage().contains('Error creating case'), 'Exception message should indicate error');
        }
    }
    @isTest
    public static void testGetReceiptDetails() {
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Receipt__c receipt = [SELECT Id, Customer_Unit__c, Receipt_Status__c, Receipt_Amount_Number__c, Applied_Amount_Number__c, Receipt_Amount_Project_Currency__c, Unapplied_Amount__c 
                              FROM Receipt__c];
        Test.startTest();
        createRefundController.receiptWrapper receiptResult = createRefundController.getReceiptDetails(unit.Id, 'Token and DP Refund');
        Test.stopTest();
    }
    @isTest
    static void testBankDetailsObject() {
        // Create an instance of bankDetails class
        createRefundController.bankDetails bankDetailObj = new createRefundController.bankDetails();
        
        // Set test values
        bankDetailObj.bankName = 'Test Bank';
        bankDetailObj.bankAccountName = 'Test Account';
        bankDetailObj.bankAccountNo = '1234567890';
        bankDetailObj.accIBAN = 'IBAN123456789';
        bankDetailObj.swiftCode = 'SWIFT12345';
        bankDetailObj.bankBranch = 'Test Branch';
        
    }
    @isTest
    static void testGetBanks() {
        BankBranch__c bankBranch = new BankBranch__c(
            Name = 'Dubai Mall',
            BankName__c = 'DIB',
            BranchCode__c = '89408',
            BranchName__c = 'Dubai Mall',
            FusionBanknameID__c = '8940828',
            FusionBranchID__c = '8940828'
        );
        insert bankBranch;
        
        Test.startTest();
        List<BankBranch__c> banks = createRefundController.getBanks();
        Test.stopTest();
        System.assertNotEquals(banks, null, 'The list of banks should not be null');
    }
    
  /*  @isTest
    public static void testUpdateDocumentsWithCase2() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Receipt__c receipt = [SELECT Id, Customer_Unit__c, Receipt_Status__c, Receipt_Amount_Number__c, Applied_Amount_Number__c, Receipt_Amount_Project_Currency__c, Unapplied_Amount__c 
                              FROM Receipt__c WHERE Customer_Unit__c = :unit.Id LIMIT 1];
        Document__c doc1 = new Document__c(Receipt__c  = receipt.Id);
        insert doc1;
        Document__c doc2 = new Document__c(Receipt__c  = receipt.Id);
        insert doc2;
        List<String> docIds = new List<String>{doc1.Id, doc2.Id};
            Test.startTest();
        Map<String, Object> updateResult = createRefundController.updateDocumentsWithCase(docIds, testCase.Id);
        Test.stopTest();
    }
    
    
   @isTest
    public static void testUpdateDocumentsWithCase() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        List<Document__c> docs = [SELECT Id FROM Document__c LIMIT 2];
        List<String> docIds = new List<String>();
        for (Document__c doc : docs) {
            docIds.add(doc.Id);
        }
        Test.startTest();
        Map<String, Object> updateResult = createRefundController.updateDocumentsWithCase(docIds, testCase.Id);
        Test.stopTest();
        List<Document__c> updatedDocs = [SELECT Case__c FROM Document__c WHERE Id IN :docIds];
        for (Document__c doc : updatedDocs) {
            System.assertEquals(testCase.Id, doc.Case__c, 'Document should be associated with the correct case');
        }
    }
    
    @isTest
    public static void testUpdateDocumentsWithCaseNoDocs() {
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        Test.startTest();
        Map<String, Object> updateResult = createRefundController.updateDocumentsWithCase(new List<String>(), testCase.Id);
        Test.stopTest();
        System.assertEquals('error', updateResult.get('status'), 'Status should be error');
        System.assertEquals('No Documents found.', updateResult.get('payload'), 'Payload message should be correct');
    }
    
    @isTest
    public static void testUpdateDocumentsWithCaseNoCaseId() {
        List<Document__c> docs = [SELECT Id FROM Document__c LIMIT 1];
        List<String> docIds = new List<String>();
        for (Document__c doc : docs) {
            docIds.add(doc.Id);
        }
        Test.startTest();
        Map<String, Object> updateResult = createRefundController.updateDocumentsWithCase(docIds, null);
        Test.stopTest();
        System.assertEquals('error', updateResult.get('status'), 'Status should be error');
        System.assertEquals('Case Id cannot be blank', updateResult.get('payload'), 'Payload message should be correct');
    }*/
}