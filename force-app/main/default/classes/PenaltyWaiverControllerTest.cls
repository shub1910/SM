@isTest
public class PenaltyWaiverControllerTest {
   @TestSetup
    static void setupTestData() {
        // Create test UserRole
        UserRole testRole = new UserRole(
            Name = 'Manager',
            DeveloperName = 'Manager'
        );
        insert testRole;
        
        // Create test user with role
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@test.com',
            Username = 'testuser' + DateTime.now().getTime() + '@test.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = p.Id,
            UserRoleId = testRole.Id,
            Alias = 'tuser'
        );
        insert testUser;
        System.runAs(testUser){
            Sales_Booking__c sb =new Sales_Booking__c();
            insert sb;
               Customer_Unit__c testUnit = new Customer_Unit__c(
            Name = 'Test Unit',
                   Sales_Booking__c =sb.Id
        );
        insert testUnit;
        
        // Create test Invoice
        Invoice__c testInvoice = new Invoice__c(
            Customer_Unit__c = testUnit.Id,
            Penalty_Amount__c = 1000
         );
        insert testInvoice;
        
        // Create test Debit Memo
        Debit_Memo__c testDebitMemo = new Debit_Memo__c(
            Invoice__c = testInvoice.Id,
            Debit_Memo_Type__c = 'Penalty On Late Payment',
            Debit_Amount_Number__c = 200,
            Customer_Unit__c = testUnit.Id
        );
        insert testDebitMemo;
            Invoice__c inv =new Invoice__c(
            Penalty_Amount__c=1000,
                Customer_Unit__c =testunit.id
            );
            insert inv;
             Invoice_Item__c invitem =new Invoice_Item__c(
  Due_Amount_Number__c  =1000,
                 Invoice__c = inv.Id
  
  
  
  );
        insert invitem;
        }
 
        // Create test Customer Unit
     
    }
    
    @isTest
    static void testGetApproverIdsWithValidRole() {
        Decimal penaltyAmount = 1000;
        String penaltyReason = 'Foreign Remittance Delay';
        
        Test.startTest();
        
        List<Id> approverIds = PenaltyWaiverController.getApproverIds(
            penaltyAmount, 
            penaltyReason
        );
        
        Test.stopTest();
        
        System.assertNotEquals(null, approverIds, 'Approver IDs should not be null');
        System.assertNotEquals(0, approverIds.size(), 'Should return at least one approver ID');
    }
    
    @isTest
    static void testGetApproverIdsWithNoValidRole() {
        Decimal penaltyAmount = 1000;
        String penaltyReason = 'Invalid Reason';
        
        Test.startTest();
        
        List<Id> approverIds = PenaltyWaiverController.getApproverIds(
            penaltyAmount, 
            penaltyReason
        );
        
        Test.stopTest();
        
        System.assertEquals(3, approverIds.size(), 'Should return current user ID three times');
        System.assertEquals(UserInfo.getUserId(), approverIds[0], 'Should return current user ID');
    }
    
    @isTest
    static void testGetInvoiceAmountBalance() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        
        Decimal balance = PenaltyWaiverController.getInvoiceAmountBalanceForCustomerUnit(
            testUnit.Id
        );
        
        Test.stopTest();
        
        System.assertNotEquals(null, balance, 'Balance should not be null');
        System.assertEquals(1000, balance, 'Balance should match penalty amount');
    }
    
    @isTest
    static void testSavePenaltyWaiverRequests() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        List<Penaty_Waiver_Request__c> requests = new List<Penaty_Waiver_Request__c>{
            new Penaty_Waiver_Request__c(
              //  Customer_Unit__c = testUnit.Id,
                Amount__c = 500
            )
        };
        
        Test.startTest();
        
        String result = PenaltyWaiverController.savePenaltyWaiverRequests(requests);
        
        Test.stopTest();
        
        System.assertEquals('success', result, 'Should return success message');
        
        List<Penaty_Waiver_Request__c> savedRequests = [
            SELECT Id FROM Penaty_Waiver_Request__c 
            
        ];
        System.assertEquals(1, savedRequests.size(), 'One request should be saved');
    }
    
    @isTest
    static void testGetPenaltyInvoices() {
        Customer_Unit__c testUnit = [SELECT Id FROM Customer_Unit__c LIMIT 1];
        
        Test.startTest();
        
        List<Map<String, Object>> invoices = PenaltyWaiverController.getPenaltyInvoices(
            testUnit.Id
        );
        
        Test.stopTest();
        
        System.assertNotEquals(null, invoices, 'Invoices list should not be null');
        System.assertNotEquals(0, invoices.size(), 'Should return at least one invoice');
        
        Map<String, Object> firstInvoice = invoices[0];
        System.assertEquals(false, firstInvoice.get('isChecked'), 'Invoice should not be checked by default');
        System.assertNotEquals(null, firstInvoice.get('Id'), 'Invoice ID should not be null');
        System.assertNotEquals(null, firstInvoice.get('InvoiceName'), 'Invoice name should not be null');
        System.assertNotEquals(null, firstInvoice.get('penaltyAmount'), 'Penalty amount should not be null');
    }
    
    @isTest
    static void testExceptionHandling() {
        Test.startTest();
        
      /*  try {
            // Test invalid customer unit ID
            PenaltyWaiverController.getInvoiceAmountBalanceForCustomerUnit(null);
            System.assert(false, 'Should throw exception for null customer unit ID');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception handled correctly');
        }*/
        
        try {
            // Test invalid penalty waiver requests
            PenaltyWaiverController.savePenaltyWaiverRequests(null);
            System.assert(false, 'Should throw exception for null requests');
        } catch (AuraHandledException e) {
            System.assert(true, 'Exception handled correctly');
        }
        
        Test.stopTest();
    }
    
    @isTest
private static void testGetCustomerUnits() {
    // Create test data
    Account testAccount = new Account(
        Name = 'Test Account'
    );
    insert testAccount;
    Sales_Booking__c sb =[Select id from Sales_Booking__c limit 1];
    // Create Customer Unit (assuming this is a custom object)
    Customer_Unit__c customerUnit = new Customer_Unit__c(
        Name = 'Test Unit',
        Account__c = testAccount.Id,
        Sales_Booking__c=sb.Id
    );
    insert customerUnit;
    
    // Create Invoice (assuming this is a custom object)
    Invoice__c invoice = new Invoice__c(
        Customer_Unit__c = customerUnit.Id
    );
    insert invoice;
    
    // Create Debit Memo
    Debit_Memo__c debitMemo = new Debit_Memo__c(
        Debit_Memo_Type__c = 'Penalty On Late Payment',
        Invoice__c = invoice.Id,
        Customer_Unit__c = customerUnit.Id
    );
    insert debitMemo;
    
    // Test the method
    Test.startTest();
    List<Map<String, String>> result = PenaltyWaiverController.getCustomerUnits(testAccount.Id);
    Test.stopTest();
    
    // Assertions
    System.assertEquals(1, result.size(), 'Should return one customer unit');
    System.assertEquals('Test Unit', result[0].get('label'), 'Label should match customer unit name');
    System.assertEquals(customerUnit.Id, result[0].get('value'), 'Value should match customer unit Id');
   
}
  @isTest
private static void testGetCustomerUnits1() {
    // Create test data
    Account testAccount = new Account(
        Name = 'Test Account'
    );
    insert testAccount;
    Sales_Booking__c sb =[Select id from Sales_Booking__c limit 1];
    // Create Customer Unit (assuming this is a custom object)
    Customer_Unit__c customerUnit = new Customer_Unit__c(
        Name = 'Test Unit',
        Account__c = testAccount.Id,
        Sales_Booking__c=sb.Id
    );
    insert customerUnit;
    
    // Create Invoice (assuming this is a custom object)
    Invoice__c invoice = new Invoice__c(
        Customer_Unit__c = customerUnit.Id
    );
    insert invoice;
    
    // Create Debit Memo
    Debit_Memo__c debitMemo = new Debit_Memo__c(
        Debit_Memo_Type__c = 'Penalty On Late Payment',
        Invoice__c = invoice.Id,
        Customer_Unit__c = customerUnit.Id,
        Debit_Memo_Category__c = 'Proforma'
    );
    insert debitMemo;
    RecordType rt = [SELECT Id FROM RecordType WHERE DeveloperName = 'Penalty_Waiver' AND SObjectType = 'Case' LIMIT 1];
    Case existingCase = new Case(
        RecordTypeId = rt.Id,
        AccountId = testAccount.Id,
        Status = 'New',
        Sales_Booking__c = sb.Id,
        Existing_Customer_Unit__c = customerUnit.Id
        
    );
    insert existingCase;
    

    
    // Test the method
  
    // Test with invalid account Id
    Test.startTest();
    
    List<Map<String, String>> emptyResult = PenaltyWaiverController.getCustomerUnits('500dx00000D8fUkAAJ');    
    debitMemo.Case__c = existingCase.Id;
    update debitMemo;
    
    PenaltyWaiverController.updateCaseOnDebitMemo(existingCase.Id,new List<Id>{debitMemo.Id});
    PenaltyWaiverController.getCaseDebitMemoData(existingCase.Id);
    PenaltyWaiverController.updateCaseDebitMemos(existingCase.Id,new List<Id>{debitMemo.Id},100);  
    PenaltyWaiverController.updateDebitMemos(new List<Id>{existingCase.Id});
    Test.stopTest();
    
    System.assertEquals(0, emptyResult.size(), 'Should return empty list for invalid account');
    
    // Test exception scenario
  
}

@isTest
private static void testCaseHelpersAndFinanceBranch() {
    Account testAccount = new Account(Name = 'Penalty Branch Account');
    insert testAccount;

    Sales_Booking__c sb = new Sales_Booking__c(Account__c = testAccount.Id);
    insert sb;

    Customer_Unit__c customerUnit = new Customer_Unit__c(
        Name = 'Penalty Branch Unit',
        Account__c = testAccount.Id,
        Sales_Booking__c = sb.Id
    );
    insert customerUnit;

    Invoice__c invoice = new Invoice__c(
        Customer_Unit__c = customerUnit.Id,
        Invoice_Due_Date__c = Date.today().addDays(-10),
        Penalty_Amount__c = 750
    );
    insert invoice;

    Debit_Memo__c accountantMemo = new Debit_Memo__c(
        Invoice__c = invoice.Id,
        Customer_Unit__c = customerUnit.Id,
        Debit_Memo_Type__c = 'Penalty On Late Payment',
        Debit_Memo_Category__c = 'Proforma',
        Debit_Amount_Number__c = 300,
        Debit_Memo_Date__c = Date.today()
    );
    Debit_Memo__c financeMemo = new Debit_Memo__c(
        Invoice__c = invoice.Id,
        Customer_Unit__c = customerUnit.Id,
        Debit_Memo_Type__c = 'Penalty On Late Payment',
        Debit_Memo_Category__c = 'Proforma',
        Debit_Amount_Number__c = 450,
        Debit_Memo_Date__c = Date.today()
    );
    Debit_Memo__c actualMemo = new Debit_Memo__c(
        Invoice__c = invoice.Id,
        Customer_Unit__c = customerUnit.Id,
        Debit_Memo_Type__c = 'Penalty On Late Payment',
        Debit_Memo_Category__c = 'Actual',
        Debit_Amount_Number__c = 125,
        Debit_Memo_Date__c = Date.today()
    );
    insert new List<Debit_Memo__c>{accountantMemo, financeMemo, actualMemo};

    String penaltySubType = null;
    for (Schema.PicklistEntry entry : Case.Penalty_Sub_Type__c.getDescribe().getPicklistValues()) {
        if (entry.isActive()) {
            penaltySubType = entry.getValue();
            break;
        }
    }

    Case accountantCase = new Case(
        AccountId = testAccount.Id,
        Status = 'Pending With Accountant',
        Sales_Booking__c = sb.Id,
        Existing_Customer_Unit__c = customerUnit.Id,
        Penalty_Sub_Type__c = penaltySubType
    );
    Case financeCase = new Case(
        AccountId = testAccount.Id,
        Status = 'Pending With Finance Manager',
        Sales_Booking__c = sb.Id,
        Existing_Customer_Unit__c = customerUnit.Id,
        Penalty_Sub_Type__c = penaltySubType
    );
    Case actualDebitMemoCase = new Case(
        AccountId = testAccount.Id,
        Status = 'New',
        Sales_Booking__c = sb.Id,
        Existing_Customer_Unit__c = customerUnit.Id
    );
    insert new List<Case>{accountantCase, financeCase, actualDebitMemoCase};
    actualMemo.Case__c = actualDebitMemoCase.Id;
    update actualMemo;

    Test.startTest();
    PenaltyWaiverController controllerInstance = new PenaltyWaiverController();
    String caseNumber = PenaltyWaiverController.getCaseNumber(accountantCase.Id);
    List<PenaltyWaiverController.DocList> docs =
        PenaltyWaiverController.fetchCRMDocumentDetails(penaltySubType);
    PenaltyWaiverController.updateCaseDebitMemos(
        accountantCase.Id,
        new List<Id>{accountantMemo.Id},
        300
    );
    PenaltyWaiverController.updateCaseDebitMemos(
        financeCase.Id,
        new List<Id>{financeMemo.Id},
        450
    );
    PenaltyWaiverController.CaseDebitMemoWrapper wrapper =
        PenaltyWaiverController.getCaseDebitMemoData(financeCase.Id);
    PenaltyWaiverController.updateCaseDebitMemos(financeCase.Id, new List<Id>(), 0);
    PenaltyWaiverController.updateDebitMemos(new List<Id>{actualDebitMemoCase.Id});
    String jsonBody = PenaltyWaiverController.buildJson(new List<Debit_Memo__c>{accountantMemo, financeMemo});
    Test.stopTest();

    System.assertNotEquals(null, controllerInstance);
    System.assert(String.isNotBlank(caseNumber), 'Case number should be returned');
    System.assertNotEquals(null, docs, 'Document metadata response should be initialized');
    System.assertEquals(customerUnit.Id, wrapper.customerUnitId);
    System.assertEquals(penaltySubType, wrapper.penaltyReason);
    System.assert(wrapper.invoices.size() > 0, 'Debit memo rows should be returned');
    System.assert(jsonBody.contains((String)accountantMemo.Id), 'JSON should include selected debit memo ids');

    Case updatedAccountantCase = [SELECT JSON_Data__c, Amount__c FROM Case WHERE Id = :accountantCase.Id];
    Case updatedFinanceCase = [SELECT JSON_Finance__c, Amount_Finance__c FROM Case WHERE Id = :financeCase.Id];
    System.assert(String.isNotBlank(updatedAccountantCase.JSON_Data__c), 'Accountant JSON should be populated');
    System.assertEquals(300, updatedAccountantCase.Amount__c);
    System.assert(String.isNotBlank(updatedFinanceCase.JSON_Finance__c), 'Finance JSON should be populated');
    System.assertEquals(450, updatedFinanceCase.Amount_Finance__c);

    Debit_Memo__c untaggedFinanceMemo = [SELECT Case__c FROM Debit_Memo__c WHERE Id = :financeMemo.Id];
    System.assertEquals(null, untaggedFinanceMemo.Case__c, 'Empty selection should clear existing debit memo tags');

    Debit_Memo__c updatedActualMemo = [
        SELECT cancelled__c, Sync_Cancellation_To_Oracle__c, Cancellation_GL_Date__c, waived_off__c
        FROM Debit_Memo__c
        WHERE Id = :actualMemo.Id
    ];
    System.assertEquals(true, updatedActualMemo.cancelled__c);
    System.assertEquals(true, updatedActualMemo.Sync_Cancellation_To_Oracle__c);
    System.assertEquals(System.today(), updatedActualMemo.Cancellation_GL_Date__c);
    System.assertEquals(true, updatedActualMemo.waived_off__c);
}

@isTest
private static void testWrapperAccessors() {
    PenaltyWaiverController.DocList doc = new PenaltyWaiverController.DocList();
    doc.docName = 'Passport';
    doc.required = true;

    PenaltyWaiverController.DebitMemoRow row = new PenaltyWaiverController.DebitMemoRow();
    row.Id = UserInfo.getUserId();
    row.debitMemoName = 'DM-1';
    row.InvoiceName = 'INV-1';
    row.penaltyAmount = 100;
    row.isChecked = true;
    row.invoiceURL = '/invoice';
    row.debitMemoURL = '/dm';
    row.debitMemoCategory = 'Proforma';
    row.debitMemoStatus = 'New';
    row.debitMemoDate = Date.today();
    row.invoiceDueDate = Date.today().addDays(1);

    PenaltyWaiverController.CaseDebitMemoWrapper wrapper = new PenaltyWaiverController.CaseDebitMemoWrapper();
    wrapper.customerUnitId = UserInfo.getUserId();
    wrapper.penaltyReason = 'Reason';
    wrapper.invoices = new List<PenaltyWaiverController.DebitMemoRow>{row};

    System.assertEquals('Passport', doc.docName);
    System.assertEquals(true, doc.required);
    System.assertEquals('DM-1', wrapper.invoices[0].debitMemoName);
    System.assertEquals('Reason', wrapper.penaltyReason);
}
 
}
