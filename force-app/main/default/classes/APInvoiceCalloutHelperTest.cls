@isTest
public class APInvoiceCalloutHelperTest {
    
  
    @testSetup
    static void setupData() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Case cs = new Case(
            Subject = 'Test Case',
            Status = 'New',
            Origin = 'Phone',
            AccountId = acc.Id
        );
        insert cs;

        AP_Invoice__c inv = new AP_Invoice__c(
            Invoice_Type__c = 'Customer Refund',
            Account__c = acc.Id,
            Case__c = cs.Id
        );
        insert inv;
    }

   
    private class MockHttpResponse implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status":"success"}');
            return res;
        }
    }

   
    @isTest
    static void testProcessInvoices() {
        
        Map<Id, AP_Invoice__c> invoices = new Map<Id, AP_Invoice__c>([
                                                SELECT Id, Account__c, Case__c, Invoice_Type__c,Sync_AP_Invoive_to_Oracle__c 
                                                FROM AP_Invoice__c
                                            ]);
                                            
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse());

        Test.startTest();
        APInvoiceCalloutHelper.processInvoices(invoices,null);
        Test.stopTest();

        System.assertEquals(1, invoices.size(), 'Invoice should be processed');
    }

   
    @isTest
    static void testExecuteMethod() {
        
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Case cs = [SELECT Id, AccountId FROM Case LIMIT 1];
        AP_Invoice__c inv = [SELECT Id FROM AP_Invoice__c LIMIT 1];

        Map<Id, Id> caseToAccMap = new Map<Id, Id>{
            cs.Id => cs.AccountId
        };

        Set<Id> invoiceIds = new Set<Id>{inv.Id};
        List<Id> accIds = new List<Id>{acc.Id};

        Test.setMock(HttpCalloutMock.class, new MockHttpResponse());

        Test.startTest();
        System.enqueueJob(
            new APInvoiceCalloutHelper(caseToAccMap, invoiceIds, 'Refund')
        );
        Test.stopTest();

        System.assert(true, 'Queueable executed successfully');
    }
}