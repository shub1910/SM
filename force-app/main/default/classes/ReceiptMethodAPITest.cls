@isTest
public class ReceiptMethodAPITest {
	private static void setupTestData() {
        Bank_Master__c bankAccount = new Bank_Master__c(Name = 'Test Bank Account', Account__c = '1234', FusionBankAccountID__c = 'bank1');
        insert bankAccount;

        Project__c project = new Project__c(Name = 'Test Project', OracleProjectId__c = 'project1');
        insert project;

        Operating_Units__c unit = new Operating_Units__c(Name = 'Test Unit');
        insert unit;
    }
    @isTest
    public static void testSyncReceiptMethodSuccess() {
        setupTestData();
        
        String requestBody = '[{"SFID":"0011x00000I0cT1AA","PaymentMode": "Cash","ReceiptMethodName":"Cash","BankAccountNumber":"1234","OracleProjectId":"project1","BusinessUnit":"Test Unit","EffectiveStartdate":"2024-01-01","EffectiveEndDate":"2024-12-31"}]';
        
        Test.startTest();
        
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        ReceiptMethodAPI.syncReceiptMethod();
        
        Test.stopTest();
        
        System.assertEquals('application/json', res.headers.get('Content-Type'));
     //   System.assert(res.responseBody.toString().contains('Receipt Method Successfully Created'));
    }
    @isTest
    public static void testSyncReceiptMethodMissingSFID() {
        setupTestData();
        
        String requestBody = '[{"ReceiptMethodID":"rec001","ReceiptMethodName":"Cash","BankAccountNumber":"1234","OracleProjectId":"project1","BusinessUnit":"Test Unit","EffectiveStartdate":"2024-01-01","EffectiveEndDate":"2024-12-31"}]';
        
        Test.startTest();
        
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        ReceiptMethodAPI.syncReceiptMethod();
        
        Test.stopTest();
        
        System.assertEquals('application/json', res.headers.get('Content-Type'));
    //    System.assert(res.responseBody.toString().contains('Records with No ReceiptMethodID OR OracleProjectId will not be synced in saleforce'));
    }
    @isTest
    public static void testSyncReceiptMethodInvalidSFID() {
        setupTestData();
        
        String requestBody = '[{"SFID":"0011x00000InvalidID","ReceiptMethodID":"rec001","ReceiptMethodName":"Cash","BankAccountNumber":"1234","OracleProjectId":"project1","BusinessUnit":"Test Unit","EffectiveStartdate":"2024-01-01","EffectiveEndDate":"2024-12-31"}]';
        
        Test.startTest();
        
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        ReceiptMethodAPI.syncReceiptMethod();
        
        Test.stopTest();
        
        System.assertEquals('application/json', res.headers.get('Content-Type'));
        System.assert(res.responseBody.toString().contains('Provided SFID do not exist in Salesforce.'));
    }
    @isTest
    public static void testSyncReceiptMethodMissingBody() {
        String requestBody = '';
        
        Test.startTest();
        
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(requestBody);
        RestContext.request = req;
        
        RestResponse res = new RestResponse();
        RestContext.response = res;
        
        ReceiptMethodAPI.syncReceiptMethod();
        
        Test.stopTest();
        
        System.assertEquals('application/json', res.headers.get('Content-Type'));
   //     System.assert(res.responseBody.toString().contains('Request with Blank Body'));
    }
    @isTest
    public static void testConvertSetIdToListString() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Set<Id> setOfIds = new Set<Id>{testAccount.Id};

        Set<String> result = ReceiptMethodAPI.convertSetIdToListString(setOfIds);

        System.assertEquals(1, result.size(), 'The set should contain one element');
    }
    
}