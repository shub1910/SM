@isTest
public class LoggerTest {
    
    @TestSetup
    static void makeData(){
        Lead testLead = TestDataFactoryClass.getLead();
        List<Account> accList = TestDataFactoryClass.CreateAccountRecord(1,true);
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, true);
        List<Building__c> buildList = TestDataFactoryClass.createBuildingRecord(1,projList[0].Id,true);
        List<Inventory__c> InvList = TestDataFactoryClass.createInventoryRecords(1, projList[0].Id, buildList[0].Id,true);
        Test.setMock(HttpCalloutMock.class, new RestMock());
        Test.startTest();
        List<Sales_Booking__c> sbList = TestDataFactoryClass.createSalesBookingRecord(testLead.Id, accList[0].Id, projList[0].Id, 1, true);
        List<Customer_Unit__c> CusUnitList = TestDataFactoryClass.createUnitRecord(accList[0].Id, projList[0].Id, buildList[0].Id,InvList[0].Id,sbList[0].Id,1,true);
        List<Invoice__c> invoiceList = TestDataFactoryClass.createInvoices(CusUnitList[0].Id, sbList[0].Id, 1, true);
        List<Invoice_Item__c> invLinList = TestDataFactoryClass.createInvoiceItem(invoiceList[0].Id, 1, true);
        List<Receipt__c> recList = TestDataFactoryClass.createReceipts(CusUnitList[0].Id, sbList[0].Id, 1, false);
        recList[0].Currency__c = 'AED';
        insert recList;
        //List<Transaction__c> transList = TestDataFactoryClass.createTransactions(recList[0].Id, invLinList[0].Id, 1, true);
        Test.stopTest();
        
    }
    
    @IsTest
    static void createLog(){
        List<Invoice__c> invList = [Select Id, Name from Invoice__c Limit 1];
        List<Receipt__c> recList = [Select Id, Name from Receipt__c Limit 1];
        List<Transaction__c> tranList = [Select Id, Name from Transaction__c Limit 1];
        
        Test.startTest();
        Exception exception1 = new System.MathException();
		exception1.setMessage('my message');
        Map<Id, List<Database.Error>> errorResults = new Map<Id,List<Database.Error>>();
        errorResults.put(invList[0].Id, new List<Database.Error>());
        String exc = Logger.createLog('DEBUG','Class.OCRServiceHandler.getAttributesInfo: line 204',null,'Test','Failure','TestFailure',invList[0].Id);
        String exc1 = Logger.createLog('DEBUG','Class.OCRServiceHandler.getAttributesInfo: line 204',null,'Test','Failure','TestFailure',recList[0].Id);
        //String exc2 = Logger.createLog('DEBUG','Class.OCRServiceHandler.getAttributesInfo: line 204',null,'Test','Failure','TestFailure',tranList[0].Id);
        Exception__c excep = Logger.createInvoiceLog('DEBUG', 'Test', 'Failure', 'hjkg', invList[0].Id, 'className', 'methodName', true);
        Exception__c excep1 = Logger.createSObjectLog('DEBUG', 'Test', 'Failure', 'hjkg', invList[0].Id, 'className', 'methodName', true);
        Exception__c excep2 = Logger.createSObjectLog('DEBUG', 'Test', 'Failure', 'hjkg', recList[0].Id, 'className', 'methodName', true);
        //Exception__c excep3 = Logger.createSObjectLog('DEBUG', 'Test', 'Failure', 'hjkg', tranList[0].Id, 'className', 'methodName', true);
        String fgh = Logger.logException(null,'Test','output','details');
        String fgh1 = Logger.logException(null,'Test','output');
        String fgh2 = Logger.logException(null,'Test');
        String ggh = Logger.logError('ERROR','Test','output','details');
        String kkj = Logger.logError('Test','output');
        Logger.exceptionSetup(exception1,invList[0].Id,'Test','Test','Test');
        Logger.exceptionMultipleRecords(errorResults, 'Test', 'Test', 'Test');
        String logType = 'Error';
        String details = 'Test exception log details';
        Id objId = invList[0].Id;
        String input = 'Sample input data';
        String output = 'Sample output data';

        try {
            // Force an exception
            Integer result = 1 / 0;
        } catch (Exception e) {
            // Call the method
            Exception__c log = Logger.createIntegrationExpLog(logType, e, details, objId, input, output);
        }
        
    
        String className = 'MyClass';
        String methodName = 'testMethod';
        String result = 'Success';
        Boolean isInsert = true;

        // Call the method
        Exception__c log = Logger.createIntegrationLog(logType, input, output, details, objId, className, methodName, result, isInsert);

        Test.stopTest();
    }
    
    class RestMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {
            String fullJson = '{"access_token":"64fr37423"}';
            HTTPResponse res = new HTTPResponse();
            res.setBody(fullJson);
            res.setStatusCode(400);
            return res;
        }
    }
    
     @isTest
    static void testCreateIntegrationExceptionLog() {
       
        String logType = 'Test Log Type';
        String details = 'Test details';
        Id objId = Schema.SObjectType.Account.getKeyPrefix() + '000000000000001'; 
        String req = 'Test Request Data';
        String res = 'Test Response Data';
        

        Exception testException;
        try {
            Integer num = 1 / 0; 
        } catch (Exception e) {
            testException = e;
        }


        Test.startTest();
        Exception__c exceptionLog = Logger.createIntegrationExceptionLog(logType, testException, details, objId, req, res);
        Test.stopTest();
    }
    
    @isTest
    static void testCreateLogWithoutInsert() {
       
        String logType = 'Test Log Type';
        String stackTrace = 'Class.TestClass.method: line 10, column 1';
        String input = 'Test Input Data';
        String output = 'Test Output Data';
        String details = 'Test Details';
        Id invoiceId = Schema.SObjectType.Invoice__c.getKeyPrefix() + '000000000000001'; 

        Exception testException;
        try {
            Integer result = 1 / 0; 
        } catch (Exception e) {
            testException = e;
        }

       
        Test.startTest();
        Exception__c exceptionLog = Logger.createLogWithoutInsert(logType, stackTrace, testException, input, output, details, invoiceId);
        Test.stopTest();
    }

    class LoggerTestException extends Exception {}

    static final List<String> LOGGED_OBJECTS = new List<String>{
        'Invoice__c', 'Receipt__c', 'Transaction__c', 'Advance__c', 'Agency__c', 'Credit_Memo__c',
        'Debit_Memo__c', 'PDC__c', 'CommissionPayable__c', 'Inventory__c', 'Case', 'Customer_Unit__c',
        'FGR_Payment_Schedule__c', 'AP_Invoice__c', 'AP_Credit_Memo__c', 'Merchant_Settlement__c',
        'Commission_Detail__c', 'Calling_List__c', 'Lead', 'Sales_Booking__c', 'Account'
    };

    // Fake (non-existent) record Id for an object, enough to drive the object-type branches
    static Id fakeId(String objectName) {
        return Id.valueOf(Schema.getGlobalDescribe().get(objectName).getDescribe().getKeyPrefix() + '000000000001');
    }

    @isTest
    static void testRecordLookupsForEveryObjectType() {
        Exception withCause = new LoggerTestException('Outer error', new LoggerTestException('Root cause'));

        Test.startTest();
        for (String objectName : LOGGED_OBJECTS) {
            Id recId = fakeId(objectName);
            Exception__c integrationLog = Logger.createIntegrationLog('INTEGRATION', 'in', 'out', 'details', recId, 'Cls', 'mtd', 'Success', false);
            Exception__c sObjectLog = Logger.createSObjectLog('DEBUG', 'in', 'out', 'details', recId, 'Cls', 'mtd', false);
            Exception__c noInsertLog = Logger.createLogWithoutInsert('DEBUG', 'Class.Cls.mtd: line 1, column 1', withCause, 'in', 'out', 'details', recId);
            // Lookup points to a fake record, so the insert fails and is swallowed by insertException
            Logger.createLog('DEBUG', '', withCause, 'in', 'out', 'details', recId);

            System.assertEquals(null, integrationLog.Id, 'Log should not be inserted when isInsert is false');
            System.assertEquals(null, sObjectLog.Id);
            System.assert(noInsertLog.Details__c.contains('Cause'), 'Cause should be appended to details');
        }
        Exception__c expLog = Logger.createExceptionLog('Exception', withCause, 'details', null);
        Exception__c intExpLog = Logger.createIntegrationExceptionLog('Exception', withCause, 'details', null, 'req', 'res');
        Test.stopTest();

        System.assert(expLog.Error__c.contains('Cause'), 'Cause should be appended to the error');
        System.assert(intExpLog.Error__c.contains('Cause'), 'Cause should be appended to the error');
        // Sales Booking / Account fall back to the generic Sobject Id field
        System.assertEquals(String.valueOf(fakeId('Account')),
            Logger.createIntegrationLog('INTEGRATION', null, null, null, fakeId('Account'), null, null, null, false).Sobject_Id__c);
    }

    @isTest
    static void testHelperFallbacks() {
        // Real DML errors to log
        List<Database.SaveResult> results = Database.insert(new List<Account>{ new Account() }, false);
        Map<Id, List<Database.Error>> errorResults = new Map<Id, List<Database.Error>>{
            fakeId('Account') => results[0].getErrors()
        };

        Test.startTest();
        String logNumber = Logger.logException(new LoggerTestException('Plain exception'));
        String missingNumber = Logger.getExceptionNumber(fakeId('Exception__c'));
        Id badInsert = Logger.insertException(new Exception__c(Invoice__c = fakeId('Invoice__c')));
        Logger.exceptionMultipleRecords(errorResults, 'Context', 'Cls', 'mtd');
        Test.stopTest();

        System.assertNotEquals(null, logNumber, 'Exception log number should be returned');
        System.assertEquals(null, missingNumber, 'Unknown exception Id should return null');
        System.assertEquals(null, badInsert, 'Failed insert should return null');
        System.assertEquals(1, [SELECT COUNT() FROM Exception__c WHERE Class_Name__c = 'Cls' AND Method_Name__c = 'mtd'], 'DML errors should be logged');
    }
    
}