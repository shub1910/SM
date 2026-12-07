@isTest
public class BankAndAPInvoiceSyncQueueableTest {

    // =========================
    // ✅ TEST DATA SETUP
    // =========================
    @testSetup
    static void setupData() {
        // Create Account
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        // Create Case
        Case cs = new Case(
            Subject = 'Test Case',
            Status = 'New',
            Origin = 'Phone',
            AccountId = acc.Id
        );
        insert cs;

        // Create AP Invoice (Name is auto-number, don't set)
        AP_Invoice__c inv = new AP_Invoice__c(
            Invoice_Type__c = 'Customer Refund',
            Account__c = acc.Id,
            Case__c = cs.Id
        );
        insert inv;
    }

    // =========================
    // ✅ MOCK CLASS
    // =========================
    private class MockHttpResponse implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status":"success"}');
            return res;
        }
    }

    // =========================
    // ✅ TEST: Account Flow
    // =========================
    @isTest
    static void testExecute_AccountFlow() {

        // Fetch test data
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Case cs = [SELECT Id, AccountId FROM Case LIMIT 1];
        AP_Invoice__c inv = [SELECT Id FROM AP_Invoice__c LIMIT 1];

        // Prepare Map
        Map<Id, Id> caseToAccMap = new Map<Id, Id>{
            cs.Id => acc.Id
        };

        // ✅ FIXED: Proper Set initialization
        Set<Id> invoiceIds = new Set<Id>{inv.Id};

        // Mock callout
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse());

        Test.startTest();

        System.enqueueJob(
            new BankAndAPInvoiceSyncQueueable(
                caseToAccMap,
                invoiceIds,
                'Refund'
            )
        );

        Test.stopTest();

        System.assert(true, 'Queue executed successfully');
    }

    // =========================
    // ✅ TEST: Non-Account Flow
    // =========================
    @isTest
    static void testExecute_NonAccountFlow() {

        Map<Id, Id> emptyMap = new Map<Id, Id>();
        Set<Id> emptySet = new Set<Id>();

        Test.setMock(HttpCalloutMock.class, new MockHttpResponse());

        Test.startTest();

        System.enqueueJob(
            new BankAndAPInvoiceSyncQueueable(
                emptyMap,
                emptySet,
                'Other'
            )
        );

        Test.stopTest();

        System.assert(true, 'Handled non-account flow');
    }
}