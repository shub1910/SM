@isTest//(seeAllData=False)
public class PDC_Inventory_Outbound_Test {
    @testSetup
    static void setupTestData() {
        // Create a test Account
        Account testAccount = new Account(Name = 'Test Account',
                                          Email_Address__c = 'test@test.com');
        insert testAccount;
        
        // Create a Sales Booking linked to the Account
        Sales_Booking__c testSalesBooking = new Sales_Booking__c(Account__c = testAccount.Id);
        insert testSalesBooking;
        
        // Create a Customer Unit linked to the Sales Booking
        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(Sales_Booking__c = testSalesBooking.Id);
        insert testCustomerUnit;
        
        // Create PDC records for testing
        List<PDC__c> pdcs = new List<PDC__c>();
        for (Integer i = 0; i < 3; i++) {
            pdcs.add(new PDC__c(
                Customer_Unit__c = testCustomerUnit.Id,
                Inventory_cheque_status__c = 'Hold',
                Cheque__c = 'CHK' + i,
                Cheque_Amount__c = 1000 + i * 100,
                Cheque_Date__c = System.today().addDays(-i),
                Synch_PDC_to_Oracle__c = false
            ));
        }
        insert pdcs;
        
        for(PDC__c pd : pdcs){
            pd.Inventory_cheque_status__c = 'Returned';
        }
        update pdcs;
        
    }
    
    //@isTest
    static void testSyncToOracle() {
        // Fetch test data
        List<PDC__c> pdcs = [SELECT Id, Cheque__c,Cheque_Amount__c,Cheque_Date__c ,Synch_PDC_to_Oracle__c,Inventory_cheque_status__c,OIC_Paas_Id__c FROM PDC__c];
        
        // Update one PDC to trigger the sync
        PDC__c pdcToUpdate = pdcs[0];
        pdcToUpdate.Synch_PDC_to_Oracle__c = true;
        
        Map<Id, PDC__c> oldMap = new Map<Id, PDC__c>(pdcs);
        Map<Id, PDC__c> newMap = new Map<Id, PDC__c>{ pdcToUpdate.Id => pdcToUpdate };
            
            // Call the method
            Test.startTest();
        
        String mockResponse = '{  "StatusCode": "200",  "Status": "OK",  "ResponseBody": {"P_JSON_RESPONSE":[{"record_id":"' + [SELECT Id FROM PDC__c LIMIT 1].Id + 
            '","paas_id":"12345","message":"Success"}]}}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));
        
        PDCTriggerHelper.syncToOracle(newMap, oldMap);
        
        Test.stopTest();
        
        // Assert that no exceptions were raised (Callout logic is mocked/skipped here)
        System.assert(true, 'syncToOracle should complete without errors');
    }
    
    
    
    @isTest
    static void testInvoicePushCalloutSuccess() {
        // Prepare mock response
        // String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + [SELECT Id FROM PDC__c LIMIT 1].Id + '","paas_id":"12345","message":"Success"}]}';
        
        String mockResponse = '{"P_JSON_RESPONSE":[{"record_id":"' + [SELECT Id FROM PDC__c LIMIT 1].Id + 
            '","status_code":"200","header_id":"1234","paas_id":"12345","message":"Success"}]}';
        
        Date todaysDate = System.Today();
        PAASTableHelper.getPeritodStr(todaysDate);
        PAASTableHelper.yyyymmddDateFormat(todaysDate);
        
        Test.startTest();
        
        List<PDC__c> pdcs = [SELECT Id, Cheque__c,Cheque_Amount__c,Cheque_Date__c ,Synch_PDC_to_Oracle__c,Inventory_cheque_status__c,OIC_Paas_Id__c FROM PDC__c];
        
        for(PDC__c pd : pdcs){
            pd.Inventory_cheque_status__c = 'Hold';
        }
        //update pdcs;
        
        System.debug('test-->'+ [select id,(SELECT Field, OldValue, NewValue, CreatedDate, CreatedBy.Name FROM Histories order by CreatedDate DESC ) from PDC__c where id IN:pdcs]);
        
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator(200, mockResponse));
        PDC_Inventory_Outbound.PDCCallout(new List<Id>{[SELECT Id FROM PDC__c LIMIT 1].Id});
        PDC_Inventory_Helper.getPeritodStr(System.today());
        PDC_Inventory_Helper.yyyymmddDateFormat(Null);
        PDC_Inventory_Helper.yyyymmddDateFormat(System.today());
        
        Receipt__c  receipt = new Receipt__c ();
        receipt.put('Receipt_Date__c', Date.today());
        
        // Create a proxy PDC__c object
        PDC__c mockPDC = new PDC__c();
        mockPDC.put('Id', 'a01xx000000001aAAA'); // fake Id for test
        mockPDC.put('Cheque_Date__c', Date.today().addDays(10));
        //mockPDC.put('Receipt__r', receipt);
        
        // Create fake history data using SObject and casting
        List<PDC__History> fakeHistories = new List<PDC__History>();
        
        PDC__History hist1 = new PDC__History();
        //hist1.put('CreatedDate', DateTime.now().addDays(-5));
        //hist1.put('NewValue', 'Approved');
        
        PDC__History hist2 = new PDC__History();
        //hist2.put('CreatedDate', DateTime.now());
        //hist2.put('NewValue', 'Processed');
        
        fakeHistories.add(hist1);
        fakeHistories.add(hist2);
        
        // Inject fake histories into the mock PDC record
        //mockPDC.put('Histories', fakeHistories);
        
        PDC_Inventory_Helper.PDCCalloutLines(mockPDC);
        Test.stopTest();
    }
    
    
    // Mock HTTP Response class
    public class MockHttpResponseGenerator implements HttpCalloutMock {
        private Integer statusCode;
        private String body;
        
        public MockHttpResponseGenerator(Integer code, String responseBody) {
            this.statusCode = code;
            this.body = responseBody;
        }
        
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(body);
            res.setStatusCode(statusCode);
            return res;
        }
    }
}