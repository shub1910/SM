@isTest
public class createRefundSRControllerTest {
    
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
         GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        glPeriod.Module__c='GL';
        glPeriod.Oracle_Period_Id__c='testGL';
        glPeriod.PeriodEndDate__c = Date.today().addYears(10);
        glPeriod.PeriodStartDate__c= Date.today().addYears(-10);
        glPeriod.Status__c='Open';
     insert glPeriod;
        
        GL_Period_Master__c glPeriod1 = new GL_Period_Master__c();
        glPeriod1.Module__c='AP';
        glPeriod1.Oracle_Period_Id__c='testAP';
        glPeriod1.PeriodEndDate__c = Date.today().addYears(10);
        glPeriod1.PeriodStartDate__c= Date.today().addYears(-10);
        glPeriod1.Status__c='Open';
     insert glPeriod1;
        Customer_Unit__c c = [SELECT Id, Unit_Active__c FROM Customer_Unit__c WHERE Id =: csuList[0].Id];
        system.debug('csuList==>0'+c);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(csuList[0].Id, sbList[0].Id, 1, true);
        List<Case> caseList = TestDataFactoryClass.createCase(1, true, sbList[0].Id);
        
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        // Create test Sales Booking
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(Account__c = testAccount.Id);
        insert testSalesBooking;
        
        // Create test Customer Units
        Customer_Unit__c existingCU = new Customer_Unit__c(Name = 'Existing CU', Sales_Booking__c = testSalesBooking.Id, Account__c = testAccount.Id);
        insert existingCU;
        
        Customer_Unit__c newCU = new Customer_Unit__c(Name = 'New CU', Sales_Booking__c = testSalesBooking.Id);
        insert newCU;
        
        // Create test Receipt 1
        Receipt__c receipt1 = new Receipt__c(
            Customer_Unit__c = existingCU.Id,
            Sales_Booking__c = testSalesBooking.Id,
            Applied_Amount_Number__c = 0,
            Receipt_Amount_Number__c = 25000,
            Exchange_Rate__c = 5,
            Receipt_Date__c = Date.today()
        );
        insert receipt1;
        
        // Create test Receipt 2
        Receipt__c receipt2 = new Receipt__c(
            Customer_Unit__c = existingCU.Id,
            Sales_Booking__c = testSalesBooking.Id,
            Applied_Amount_Number__c = 0,
            Receipt_Amount_Number__c = 110651,
            Exchange_Rate__c = 5,
            Receipt_Date__c = Date.today(),
            OIC_Paas_Id__c = '6589'
        );
        insert receipt2;
        
        Credit_Memo__c creditMemos = new Credit_Memo__c(Customer_Unit__c = existingCU .Id,
                                                    Synch_Credit_Memo_to_Oracle__c = false,
                                                    Credit_Memo_Type__c = 'Fund Transfer',
                                                    GL_Date__c = System.today(),
                                                    Applied_Amount_Number__c = 0);
        insert creditMemos;
        // Construct JSON_Data__c
        List<Object> receiptList = new List<Object>{
            new Map<String, Object>{
                'Id' => receipt1.Id,
                    'Name' => receipt1.Name,
                    'Applied_Amount_Number__c' => receipt1.Applied_Amount_Number__c,
                    'Customer_Unit__c' => receipt1.Customer_Unit__c,
                    'Receipt_Amount_Number__c' => receipt1.Receipt_Amount_Number__c,
                    'Receipt_Date__c' => String.valueOf(Date.today()),
                    'Sales_Booking__c' => receipt1.Sales_Booking__c,
                    'Unapplied_Amount__c' => 20000,
                    'amountToTransfer' => 20000,
                    'refundAmount' => 2000
                    },
                        new Map<String, Object>{
                            'Id' => receipt2.Id,
                                'Name' => receipt2.Name,
                                'Applied_Amount_Number__c' => receipt2.Applied_Amount_Number__c,
                                'Customer_Unit__c' => receipt2.Customer_Unit__c,
                                'Receipt_Amount_Number__c' => receipt2.Receipt_Amount_Number__c,
                                'Receipt_Date__c' => String.valueOf(Date.today()),
                                'Sales_Booking__c' => receipt2.Sales_Booking__c,
                                'Unapplied_Amount__c' => 109000,
                                'amountToTransfer' => 109000,
                                'refundAmount' => 3000
                                },
                                 new Map<String, Object>{
                            'CreditMemoId' => creditMemos.Id,
                                'Name' => creditMemos.Name,
                                'Applied_Amount_Number__c' => creditMemos.Applied_Amount_Number__c,
                                'Customer_Unit__c' => creditMemos.Customer_Unit__c,
                                'Receipt_Date__c' => String.valueOf(Date.today()),
                                'Sales_Booking__c' => creditMemos.Sales_Booking__c,
                                'Unapplied_Amount__c' => 109000,
                                'amountToTransfer' => 109000,
                                'refundAmount' => 4000
                                }
        };
            
            // Create test Case
            Case testCase = new Case(
                Subject = 'Test Case',
                JSON_Data__c = JSON.serialize(receiptList)
            );
        insert testCase;
        GL_Period_Master__c gl = new GL_Period_Master__c(
            Name = 'Test GL Master', 
            Module__c = 'GL', 
            Status__c = 'Open', 
            PeriodStartDate__c = Date.today().addDays(-2),
            PeriodEndDate__c = Date.today().addDays(2)
        );
        insert gl;
        System.debug('gl==>'+gl);
        Case_Unit__c cu = new Case_Unit__c(Amount__c = 500,Receipt__c = receipt2.Id, Case__c = testCase.Id);
        INSERT cu;
       // createRefundController.getCustomerUnitDetails(csuList[0].Id);
    }
    @isTest
    static void testGetCustomerUnitDetails_EOIRefund() {
        // Fetch test Account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Call the method with 'EOI Refund'
        createRefundSRController.customerUnitWrapper result = createRefundSRController.getCustomerUnitDetails(testAccount.Id, 'EOI Refund');

    }
    @isTest
    static void testGetCustomerUnitDetails_TokenAndDefaultRefund() {
        Customer_Unit__c unit = [
            SELECT Id, Account__c, Sales_Booking__c
            FROM Customer_Unit__c
            WHERE Name = 'Existing CU'
            LIMIT 1
        ];
        update new Sales_Booking__c(
            Id = unit.Sales_Booking__c,
            Deal_Status__c = 'Cancelled'
        );
        
        Test.startTest();
        createRefundSRController.customerUnitWrapper tokenResult =
            createRefundSRController.getCustomerUnitDetails(unit.Account__c, 'Token and DP Refund');
        createRefundSRController.customerUnitWrapper defaultResult =
            createRefundSRController.getCustomerUnitDetails(unit.Account__c, 'Other Refund');
        Test.stopTest();
        
        System.assertNotEquals(null, tokenResult.unitList);
        System.assert(tokenResult.unitList.size() > 0);
        System.assertNotEquals(null, defaultResult.unitList);
        System.assert(defaultResult.unitList.size() > 0);
    }
    @isTest
    static void testCreateRefundCase_Success() {
        Receipt__c rc = [SELECT Id FROM Receipt__c LIMIT 1];
        Case cs = [SELECT Id,Subject,JSON_Data__c, Status,Receipt__c FROM Case WHERE Subject = 'Test Case' LIMIT 1];
        Case testCase = new Case(
            Subject = 'Refund Request',
            Status = 'New',
            Origin = 'Web',
            Receipt__c = rc.Id,
            JSON_Data__c = cs.JSON_Data__c
        );
        
        // Call the method
        Id caseId = createRefundSRController.createRefundCase(testCase);
        
        
        // Verify the case is inserted
        Case insertedCase = [SELECT Id, Subject, Status FROM Case WHERE Id = :caseId];
        System.assertEquals('Refund Request', insertedCase.Subject);
        System.assertEquals('New', insertedCase.Status);
        
        List<Case_Unit__c> caseUnits = [
            SELECT Id, Amount__c, Receipt__c, Credit_Memo__c
            FROM Case_Unit__c
            WHERE Case__c = :caseId
        ];
        System.assertEquals(3, caseUnits.size(), 'Receipt and credit memo rows should create case unit records');
    }
    @isTest
    static void testCreateRefundCase_Exception() {
        try {
            // Create an invalid Case record (missing required fields)
            Case cs = [SELECT Id,Subject,JSON_Data__c, Status,Receipt__c FROM Case WHERE Subject = 'Test Case' LIMIT 1];
            Case invalidCase = new Case(JSON_Data__c = cs.JSON_Data__c);
            createRefundSRController.createRefundCase(invalidCase);
           // System.assert(false, 'Expected exception was not thrown');
        } catch (AuraHandledException e) {
          //  System.assert(e.getMessage().contains('Error creating case'), 'Exception message should indicate error');
        }
    }
    @isTest
    public static void testGetReceiptDetails() {
        Customer_Unit__c unit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        Case cs = [SELECT Id,Subject,JSON_Data__c, Status,Receipt__c FROM Case WHERE Subject = 'Test Case' LIMIT 1];
        Receipt__c receipt = [SELECT Id, Customer_Unit__c, Receipt_Status__c, Receipt_Amount_Number__c, Applied_Amount_Number__c, Receipt_Amount_Project_Currency__c, Unapplied_Amount__c 
                              FROM Receipt__c LIMIT 1];
        
        Test.startTest();
        createRefundSRController.getReceiptDetails(unit.Id, 'Token and DP Refund');
        Test.stopTest();
    }
    @isTest
    public static void testGetReceiptDetails_WithReceiptAndCreditMemoWrappers() {
        Customer_Unit__c unit = [
            SELECT Id, Sales_Booking__c
            FROM Customer_Unit__c
            WHERE Name = 'Existing CU'
            LIMIT 1
        ];
        Receipt__c receipt = [
            SELECT Id
            FROM Receipt__c
            WHERE Customer_Unit__c = :unit.Id
            LIMIT 1
        ];
        update new Receipt__c(
            Id = receipt.Id,
            Receipt_Amount_Number__c = 1000,
            Applied_Amount_Number__c = 100,
            Refund_Amount__c = 0,
            Fund_Transfer_Amount__c = 0,
            Exchange_Rate__c = 1,
            Receipt_Category__c = 'DP',
            Oracle_Receipt_Status__c = 'CLEARED',
            OIC_Paas_Id__c = 'TEST-OIC'
        );
        
        Credit_Memo__c creditMemo = [
            SELECT Id
            FROM Credit_Memo__c
            WHERE Customer_Unit__c = :unit.Id
            LIMIT 1
        ];
        update new Credit_Memo__c(
            Id = creditMemo.Id,
            Credit_Amount_Number__c = 750,
            Applied_Amount_Number__c = 50,
            Refund_Amount__c = 0,
            Fund_Transfer_Amount__c = 0,
            Exchange_Rate__c = 1,
            Credit_Memo_Type__c = 'Fund Transfer',
            cancelled__c = false
        );
        
        Case openCase = new Case(Subject = 'Open Refund Case', Status = 'New');
        insert openCase;
        insert new List<Case_Unit__c>{
            new Case_Unit__c(Case__c = openCase.Id, Receipt__c = receipt.Id, Amount__c = 75),
            new Case_Unit__c(Case__c = openCase.Id, Credit_Memo__c = creditMemo.Id, Amount__c = 125)
        };
        
        Test.startTest();
        createRefundSRController.receiptWrapperFinal result =
            createRefundSRController.getReceiptDetails(unit.Id, 'Token and DP Refund');
        Test.stopTest();
        
        System.assertEquals(true, result.isSuccess);
        System.assert(result.receiptDetails.size() > 0, 'Receipt wrapper data should be returned');
        System.assert(result.creditMemoDetails.size() > 0, 'Credit memo wrapper data should be returned');
        System.assert(result.wrapperData.size() >= 2, 'Both payment sources should be represented');
    }
    @isTest
    static void testBankDetailsObject() {
        // Create an instance of bankDetails class
        createRefundSRController.bankDetails bankDetailObj = new createRefundSRController.bankDetails();
        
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
        List<BankBranch__c> banks = createRefundSRController.getBanks();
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