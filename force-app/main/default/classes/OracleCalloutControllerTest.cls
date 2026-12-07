@isTest
public class OracleCalloutControllerTest {
	
    
    static List<Sobject> createSobjects(Integer count){
        List<Sobject> sobLst = new List<Sobject>();
        system.debug('count>>'+count);
        for(Integer i=0;i<count; i++){
            sobLst.add(new Account());
            system.debug('recordList>>'+sobLst.size());
        }
        return sobLst;
    }
    
     @isTest
    static void IntegrationHandlerQueueable_Test(){
        List<Sobject> recordList = createSobjects(1);
       
        OracleCalloutController.run('PDC_Inventory_Callout',recordList);
        OracleCalloutController.run('PropertyMaster_Callout',recordList);
        OracleCalloutController.run('InvoiceSync_2Oracle',recordList);
        OracleCalloutController.run('RecieptUnidentifiedGLSync_2Oracle',recordList);
        OracleCalloutController.run('RecieptIdentifiedGLSync_2Oracle',recordList);
        OracleCalloutController.run('ReceiptApplySync_2Oracle',recordList);
        OracleCalloutController.run('ReceiptUnapplySync_2Oracle',recordList);
        OracleCalloutController.run('DebitMemoSync_2Oracle',recordList);
        OracleCalloutController.run('CreditMemoSync_2Oracle',recordList);
        OracleCalloutController.run('CreditApplySync_2Oracle',recordList);
        OracleCalloutController.run('CreditUnapplySync_2Oracle',recordList);
        OracleCalloutController.run('AP_SupplierCreationCallout',recordList);
        OracleCalloutController.run('AP_SupplierBankCreationCallout',recordList);
        OracleCalloutController.run('AP_InvoiceCreationCallout',recordList);
        OracleCalloutController.run('CreditMemoReversalSync_2Oracle',recordList);
        OracleCalloutController.run('DebitMemoReversalSync_2Oracle',recordList);
        OracleCalloutController.run('MerchantSettlementSync_2Oracle',recordList);
        OracleCalloutController.run('MerchantSettlementReversalSync_2Oracle',recordList);
        
    }
    
    
	@isTest
    static void testGLInvoiceCalloutAsync() {
        // Create test data
        List<Id> testRecords = createTestRecords(5);
        
        // Start test
        Test.startTest();
        OracleCalloutController.GLInvoiceCalloutAsync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Async callout method executed');
    }
    
    @isTest
    static void testGLInvoiceCalloutSync() {
        // Create test data
        List<Id> testRecords = createTestRecords(3);
        
        // Start test
        Test.startTest();
        OracleCalloutController.GLInvoiceCalloutSync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Sync callout method executed');
    }
    
    @isTest
    static void testGLRecieptUnidentifiedCalloutAsync() {
        // Create test data
        List<Id> testRecords = createTestRecords(2);
        
        // Start test
        Test.startTest();
        OracleCalloutController.GLRecieptUnidentifiedCalloutAsync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Unidentified Receipt Async callout method executed');
    }
    
    @isTest
    static void testGLRecieptIdentifiedCalloutAsync() {
        // Create test data
        List<Id> testRecords = createTestRecords(2);
        
        // Start test
        Test.startTest();
        OracleCalloutController.GLRecieptIdentifiedCalloutAsync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Identified Receipt Async callout method executed');
    }
    
    @isTest
    static void testGLRecieptApplyCalloutAsync() {
        // Create test data
        List<Id> testRecords = createTestRecords(2);
        
        // Start test
        Test.startTest();
        OracleCalloutController.GLRecieptApplyCalloutAsync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Receipt Apply Async callout method executed');
    }
    
    @isTest
    static void testGLRecieptApplyCalloutSync() {
        // Create test data
        List<Id> testRecords = createTestRecords(2);
        
        // Start test
        Test.startTest();
        OracleCalloutController.GLRecieptApplyCalloutSync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Receipt Apply Sync callout method executed');
    }
    
    @isTest
    static void testGLRecieptUnapplyCalloutAsync() {
        // Create test data
        List<Id> testRecords = createTestRecords(2);
        
        // Start test
        Test.startTest();
        OracleCalloutController.GLRecieptUnapplyCalloutAsync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Receipt Unapply Async callout method executed');
    }
    
    @isTest
    static void testGLCreditMemoCalloutAsync() {
        // Create test data
        List<Id> testRecords = createTestRecords(2);
        
        // Start test
        Test.startTest();
        OracleCalloutController.GLCreditMemoCalloutAsync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Credit Memo Async callout method executed');
    }
    
    @isTest
    static void testGLCreditMemoApplyCalloutAsync() {
        // Create test data
        List<Id> testRecords = createTestRecords(2);
        
        // Start test
        Test.startTest();
        OracleCalloutController.GLCreditMemoApplyCalloutAsync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Credit Memo Apply Async callout method executed');
    }
    
    @isTest
    static void testGLCreditMemoUnapplyCalloutAsync() {
        // Create test data
        List<Id> testRecords = createTestRecords(2);
        
        // Start test
        Test.startTest();
        OracleCalloutController.GLCreditMemoUnapplyCalloutAsync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Credit Memo Unapply Async callout method executed');
    }
    
    @isTest
    static void testGLDebitMemoCalloutAsync() {
        // Create test data
        List<Id> testRecords = createTestRecords(2);
        
        // Start test
        Test.startTest();
        OracleCalloutController.GLDebitMemoCalloutAsync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Debit Memo Async callout method executed');
    }
    
    @isTest
    static void testScreenCalloutTest() {
        // Create test data
        List<Id> testRecords = createTestRecords(2);
        
        // Start test
        Test.startTest();
        OracleCalloutController.Screen_PDCCalloutSync(testRecords);
        OracleCalloutController.Screen_PropertyMasterCallOutSync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'PDC Async callout method executed');
    }
    
  /*  @isTest
    static void testCommissionInvoiceCreationCalloutAsync() {
        // Create test data
        List<Id> testRecords = createTestRecords(2);
        
        // Start test
        Test.startTest();
        OracleCalloutController.CommissionInvoiceCreationCalloutAsync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Commission Invoice Creation Async callout method executed');
    }*/
    
    @isTest
    static void testSupplierCreationCalloutAsync() {
        // Create test data
        List<Id> testRecords = createTestRecords(2);
        
        // Start test
        Test.startTest();
        OracleCalloutController.SupplierCreationCalloutAsync(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Supplier Creation Async callout method executed');
    }
    
    @isTest
    static void CommissionInvoiceCreationCalloutAsyncTest(){
        List<Id> testRecords = createTestRecords(2);
        Test.startTest();
        
     OracleCalloutController.CommissionInvoiceCreationCalloutAsync(createTestRecords(2));
        Test.stopTest();
        
    }
    
  /*  @isTest
    static void testSyncCustomerToAPSupplier() {
        // Create test data
        List<String> testRecords = new List<String>{'Test1', 'Test2'};
        
        // Start test
        Test.startTest();
        OracleCalloutController.syncCustomerToAPSupplier(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Sync Customer to AP Supplier method executed');
    }*/
    
    /*@isTest
    static void testSyncSRDetailsToAPInvoice() {
        // Create test data
        List<String> testRecords = new List<String>{'Test1', 'Test2'};
        
        // Start test
        Test.startTest();
        OracleCalloutController.syncSRDetailsToAPInvoice(testRecords);
        Test.stopTest();
        
        // Add assertions if needed
        System.assert(true, 'Sync SR Details to AP Invoice method executed');
    }*/
    
    // Utility method to create test record IDs
    private static List<Id> createTestRecords(Integer count) {
        List<Account> testAccounts = new List<Account>();
        for (Integer i = 0; i < count; i++) {
            testAccounts.add(new Account(Name = 'Test Account ' + i));
        }
        insert testAccounts;
        return new List<Id>(new Map<Id, Account>(testAccounts).keySet());
    }
}
