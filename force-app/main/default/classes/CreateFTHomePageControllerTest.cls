@isTest
private class CreateFTHomePageControllerTest {
    
    @testSetup
    static void setupTestData() {
        // Create test Account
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
        
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        glPeriod.Module__c='GL';
        glPeriod.Oracle_Period_Id__c='testGL';
        glPeriod.PeriodEndDate__c = Date.today().addYears(10);
        glPeriod.PeriodStartDate__c= Date.today().addYears(-10);
        glPeriod.Status__c='Open';
		 insert glPeriod;
        
        // Create test Receipt 1
        Receipt__c receipt1 = new Receipt__c(
            Customer_Unit__c = existingCU.Id,
            Sales_Booking__c = testSalesBooking.Id,
            Applied_Amount_Number__c = 0,
            Receipt_Amount_Number__c = 25000,
            Receipt_Date__c = Date.today()
        );
        insert receipt1;
        
        // Create test Receipt 2
        Receipt__c receipt2 = new Receipt__c(
            Customer_Unit__c = existingCU.Id,
            Sales_Booking__c = testSalesBooking.Id,
            Applied_Amount_Number__c = 1000,
            Receipt_Amount_Number__c = 110651,
            Receipt_Date__c = Date.today()
        );
        insert receipt2;
        Integer i = 0;
        Credit_Memo__c creditMemos = new Credit_Memo__c(
            Customer_Unit__c = existingCU.Id,
            Sales_Booking__c = testSalesBooking.Id,
                                        Synch_Credit_Memo_to_Oracle__c = false,
                                        Credit_Memo_Type__c = 'Fund Transfer',
                                        GL_Date__c = System.today(),
                                        Applied_Amount_Number__c = 0
                                    );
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
                    'amountToTransfer' => 20000
                    },
                        new Map<String, Object>{
                            'CreditMemoId' => creditMemos.Id,
                                'Name' => creditMemos.Name,
                                'Applied_Amount_Number__c' => receipt2.Applied_Amount_Number__c,
                                'Customer_Unit__c' => receipt2.Customer_Unit__c,
                                'Receipt_Amount_Number__c' => receipt2.Receipt_Amount_Number__c,
                                'Receipt_Date__c' => String.valueOf(Date.today()),
                                'Sales_Booking__c' => receipt2.Sales_Booking__c,
                                'Unapplied_Amount__c' => 109000,
                                'amountToTransfer' => 109000
                                }
                                    
        };
            
            // Create test Case
            Case testCase = new Case(
                Subject = 'Test Case',
                Existing_Customer_Unit__c = existingCU.Id,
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
        
        Debit_Memo__c db = new Debit_Memo__c(
            Case__c = testCase.Id, 
            Customer_Unit__c = existingCU.Id, 
            Debit_Amount_Number__c = 45000, 
            Debit_Memo_Date__c = Date.today(),
            Debit_Memo_Type__c = 'Fund Transfer',
            Exchange_Rate__c = 1,
            GL_Date__c = Date.today(),
            Sales_Booking__c = testSalesBooking.Id
        );
        insert db;
        Buyer__c byr = new Buyer__c(Sales_Booking__c = testSalesBooking.Id, Primary_Party__c = true, Name = 'Test Buyer');
        insert byr;
        
        Selected_Payment_Plan__c paymentPlan = new Selected_Payment_Plan__c(Customer_Unit__c = existingCU.Id, Is_Active__c = true);
        insert paymentPlan;
        
        Case_Unit__c cu1 = new Case_Unit__c(Amount__c=100, 
                                            Case__c = testCase.Id, 
                                           Receipt__c=receipt1.id
                                           );
        insert cu1;
        Case_Unit__c cu2 = new Case_Unit__c(
            Case__c = testCase.Id, Amount__c=100,                                           
                                           Credit_Memo__c=creditMemos.id);
        insert cu2;
    }
    
    @isTest
    static void testGetDocuments() {
        Test.startTest();
        List<CreateFTHomePageController.DocList> docs = CreateFTHomePageController.getDocuments();
        Test.stopTest();
        //System.assertNotEquals(0, docs.size(), 'Expected at least one document');
    }
    
    @isTest
    static void testGetCaseJSONData() {
        Case cs = [SELECT Id FROM Case LIMIT 1];
        Test.startTest();
        CreateFTHomePageController.getCaseJSONData(cs.Id);
        Test.stopTest();
    }
    @isTest
    static void testCheckForActiveCases() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Test.startTest();
        CreateFTHomePageController.checkForActiveCases(sb.Id,null);
        Test.stopTest();
    }
    @isTest
    static void testGetUnitActiveStatus() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Test.startTest();
        CreateFTHomePageController.getUnitActiveStatus(sb.Id);
        Test.stopTest();
    }
    @isTest
    static void testGetUninvoicedPaymentLines() {
        Case testCase = [SELECT Id FROM Case WHERE Subject = 'Test Case' LIMIT 1];
        Test.startTest();
        CreateFTHomePageController.getUninvoicedPaymentLines(testCase.Id);
        CreateFTHomePageController.submitInvoices(new List<Id>());
        Test.stopTest();
    }
    
    @isTest
    static void testCreateTransactions() {
        Case testCase = [SELECT Id FROM Case WHERE Subject = 'Test Case' LIMIT 1];
        Debit_Memo__c db1 = [SELECT Id FROM Debit_Memo__c LIMIT 1];
        Map<String, Object> dataMap = new Map<String, Object>{
            'case' => testCase.Id,
                'Amount_Number__c' => '',
                'Debit_Memo__c' => db1.Id, // Replace with a real test Debit Memo ID if needed
                'GL_Date__c' => String.valueOf(Date.today()),
                'Trnasaction_Date__c' => String.valueOf(Date.today()),
                'Type__c' => 'Fund Transfer'
                };
                    
                    String jsonData = JSON.serialize(dataMap);
        List<String> jsonDataList = new List<String>{ jsonData };
            
            Test.startTest();
        CreateFTHomePageController.createTransactions(jsonDataList);
        Test.stopTest();
        
        List<Transaction__c> transactions = [SELECT Id FROM Transaction__c WHERE Receipt__c != null];
    }
    
    @isTest
    static void testGetFilteredReceiptRecords() {
        Sales_Booking__c testSalesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        
        CreateFTHomePageController.Filter filter = new CreateFTHomePageController.Filter();
        filter.cuId = testSalesBooking.Id;
        //filter.custName = 'u';
        Test.startTest();
        CreateFTHomePageController.getFilteredReceiptRecords(filter);
        Test.stopTest();
    }
    @isTest
    static void testCheckHeadOfSales() {
        Sales_Booking__c testSalesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Test.startTest();
        CreateFTHomePageController.checkHeadOfSales(testSalesBooking.Id);
        Test.stopTest();
    }
    
    @isTest
    static void testCreateFundTransferCase() {
        Sales_Booking__c testSalesBooking = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Case newCase = [SELECT Id,JSON_Data__c,Status,Existing_Customer_Unit__c, New_Sales_Booking__c FROM Case LIMIT 1];
        Case cs = new Case(
            Status = newCase.Status,
            JSON_Data__c = newCase.JSON_Data__c,
            Existing_Customer_Unit__c = newCase.Existing_Customer_Unit__c,
            New_Sales_Booking__c = newCase.New_Sales_Booking__c
        );
        
        Test.startTest();
        Case createdCase = CreateFTHomePageController.createFundTransferCase(cs, false, testSalesBooking.Id, testSalesBooking.Id);
        Test.stopTest();
        
        //System.assertNotEquals(null, createdCase.Id, 'Expected the case to be created');
    }
    
    @isTest
static void testGetCaseJSONData_AllBranches() {

    Receipt__c receipt = [
        SELECT Id, Name, Customer_Unit__c, Sales_Booking__c
        FROM Receipt__c
        LIMIT 1
    ];

    Credit_Memo__c cm = [
        SELECT Id, Name
        FROM Credit_Memo__c
        LIMIT 1
    ];

    Customer_Unit__c cu = [
        SELECT Id
        FROM Customer_Unit__c
        LIMIT 1
    ];

    // Blank Id path
    Test.startTest();
    List<CreateFTHomePageController.jsonWrapper> blankResult =
        CreateFTHomePageController.getCaseJSONData(null);
    Test.stopTest();

    System.assertEquals(0, blankResult.size());

    Map<String, Id> rtMap = new Map<String, Id>();

    for (RecordType rt : [
        SELECT Id, DeveloperName
        FROM RecordType
        WHERE SObjectType = 'Case'
        AND DeveloperName IN (
            'Fund_Transfer',
            'Refund',
            'Receipt_Multi_Allocation',
            'POP',
            'FGR_Fund_Transfer'
        )
    ]) {
        rtMap.put(rt.DeveloperName, rt.Id);
    }

    List<Case> casesToInsert = new List<Case>();

    // Fund Transfer
    casesToInsert.add(new Case(
        Subject = 'FT',
        RecordTypeId = rtMap.get('Fund_Transfer'),
        JSON_Data__c = JSON.serialize(
            new List<Object>{
                new Map<String,Object>{
                    'Id' => receipt.Id,
                    'amountToTransfer' => 100
                }
            }
        )
    ));

    // Refund
    casesToInsert.add(new Case(
        Subject = 'Refund',
        RecordTypeId = rtMap.get('Refund'),
        JSON_Data__c = JSON.serialize(
            new List<Object>{
                new Map<String,Object>{
                    'Id' => receipt.Id,
                    'refundAmount' => 200
                }
            }
        )
    ));

    // Receipt Multi Allocation
    casesToInsert.add(new Case(
        Subject = 'RMA',
        RecordTypeId = rtMap.get('Receipt_Multi_Allocation'),
        JSON_Data__c = JSON.serialize(
            new List<Object>{
                new Map<String,Object>{
                    'Id' => receipt.Id,
                    'Customer_Unit__c' => cu.Id,
                    'Sales_Booking__c' => receipt.Sales_Booking__c,
                    'SalesBookingName' => 'Test SB',
                    'amountToTransfer' => 300
                }
            }
        )
    ));

    // POP
    casesToInsert.add(new Case(
        Subject = 'POP',
        RecordTypeId = rtMap.get('POP'),
        Receipt__c = receipt.Id,
        JSON_Data__c = JSON.serialize(
            new List<Object>{
                new Map<String,Object>{
                    'Customer_Unit__c' => cu.Id,
                    'Sales_Booking__c' => receipt.Sales_Booking__c,
                    'SalesBookingName' => 'Test SB',
                    'amountToTransfer' => 400
                }
            }
        )
    ));

    // FGR Fund Transfer (AP Invoice path)
    casesToInsert.add(new Case(
        Subject = 'FGR',
        RecordTypeId = rtMap.get('FGR_Fund_Transfer'),
        JSON_Data__c = JSON.serialize(
            new List<Object>{
                new Map<String,Object>{
                    'Id' => 'a01234567890123AAA',
                    'Name' => 'AP-001',
                    'Due_Amount__c' => 1000,
                    'Amount_Paid__c' => 500,
                    'Balance_To_Pay__c' => 500,
                    'Customer_Unit__c' => cu.Id,
                    'FGR_Payment_Schedule__c' => 'a02234567890123AAA',
                    'FGR_Payment_Schedule_Name' => 'Schedule 1',
                    'amountToTransfer' => 500,
                    'isAPInvoice' => true
                }
            }
        )
    ));

    insert casesToInsert;

    for (Case c : [
        SELECT Id
        FROM Case
        WHERE Id IN :casesToInsert
    ]) {
        List<CreateFTHomePageController.jsonWrapper> result =
            CreateFTHomePageController.getCaseJSONData(c.Id);

        System.assert(result.size() > 0);
    }

}
    
    @IsTest
static void testGetCustomerUnit() {

    // Create test Sales Booking
    Sales_Booking__c sb = new Sales_Booking__c(
    );
    insert sb;

    // Create Customer Unit
    Customer_Unit__c cu = new Customer_Unit__c(
        Sales_Booking__c = sb.Id
    );
    insert cu;

    Test.startTest();

    Customer_Unit__c result =
        CreateFTHomePageController.getCustomerUnit(sb.Id);

    Test.stopTest();

    System.assertNotEquals(null, result);
    System.assertEquals(cu.Id, result.Id);
    System.assertEquals(sb.Id, result.Sales_Booking__c);
}
}