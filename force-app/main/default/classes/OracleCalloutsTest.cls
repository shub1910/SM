@isTest
public class OracleCalloutsTest {
    private class OracleCalloutsMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setHeader('Content-Type', 'application/json');
            response.setStatusCode(200);
            
            if (request.getEndpoint().contains('Token')) {
                response.setBody('{"token":"64fkl37423"}');
            } else if (request.getEndpoint().contains('GetConversionRate')) {
                response.setBody('{"retStatus":"S","retMessage":"Receipts applied"}');
            } else if (request.getEndpoint().contains('CREATE_Invoice')) {
                response.setBody('{"status":"Invoice Created"}');
            } else {
                response.setBody('{"status":"Success"}');
            }
            
            return response;
        }
    }
    
    @isTest
    static void testGetToken() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());
        Test.startTest();
        String token = OracleCallouts.getToken();
        Test.stopTest();
        
    }
    
    @isTest
    static void testGetConversion() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());
        Test.startTest();
        HttpResponse response = OracleCallouts.getConversion('USD', Date.today());
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
    }
    
    @isTest
    static void testCreateCampaign() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());
        OracleCalloutsWrapper.createCampaign payload = new OracleCalloutsWrapper.createCampaign();
        payload.eventName = 'Test Campaign';
        
        Test.startTest();
        HttpResponse response = OracleCallouts.CreateCampaign(payload);
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
        System.assert(response.getBody().contains('Success'), 'Response should indicate success');
    }
    
    @isTest
    static void testRetrieveCampaignCost() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());
        
        Test.startTest();
        HttpResponse response = OracleCallouts.retrieveCampaignCost('testEventId');
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
        System.assert(response.getBody().contains('Success'), 'Response should indicate success');
    }
    
    @isTest
    static void testCreateInvoice() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());
        List<OracleCalloutsWrapper.CreateInvoice> invoices = new List<OracleCalloutsWrapper.CreateInvoice>();
        OracleCalloutsWrapper.CreateInvoice invoice = new OracleCalloutsWrapper.CreateInvoice();
        invoice.invoiceAmount = '1000';
        invoices.add(invoice);
        
        Test.startTest();
        HttpResponse response = OracleCallouts.CreateInvoice(invoices);
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
        System.assert(response.getBody().contains('Invoice Created'), 'Response should indicate invoice creation');
    }
    
    @isTest
    static void testCancelInvoice() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());
        List<OracleCalloutsWrapper.CancelInvoice> invoices = new List<OracleCalloutsWrapper.CancelInvoice>();
        OracleCalloutsWrapper.CancelInvoice invoice = new OracleCalloutsWrapper.CancelInvoice();
        invoice.invoiceId = 'testInvoiceId';
        invoices.add(invoice);
        
        Test.startTest();
        HttpResponse response = OracleCallouts.CancelInvoice(invoices);
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
        System.assert(response.getBody().contains('Success'), 'Response should indicate success');
    }
    
    @isTest
    static void testReverseReceipt() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());
        List<OracleCalloutsWrapper.reverseReceipt> receipts = new List<OracleCalloutsWrapper.reverseReceipt>();
        OracleCalloutsWrapper.reverseReceipt receipt = new OracleCalloutsWrapper.reverseReceipt();
        receipt.oracleReceiptId = 'testReceiptId';
        receipts.add(receipt);
        
        Test.startTest();
        HttpResponse response = OracleCallouts.ReverseReceipt(receipts);
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
        System.assert(response.getBody().contains('Success'), 'Response should indicate success');
    }
    
    @isTest
    static void testCreateCustomer() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());
        OracleCalloutsWrapper.CreateCustomer customer = new OracleCalloutsWrapper.CreateCustomer();
        customer.p_CUSTOMER_NAME = 'Test Customer';
        
        Test.startTest();
        HttpResponse response = OracleCallouts.CreateCustomer(customer);
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
        System.assert(response.getBody().contains('Success'), 'Response should indicate success');
    }
    
    @isTest
    static void testCreateReceipt() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());
        List<OracleCalloutsWrapper.CreateReceipt> receipts = new List<OracleCalloutsWrapper.CreateReceipt>();
        OracleCalloutsWrapper.CreateReceipt receipt = new OracleCalloutsWrapper.CreateReceipt();
        receipt.receiptAmount = '150';
        receipts.add(receipt);
        
        Test.startTest();
        HttpResponse response = OracleCallouts.CreateReceipt(receipts);
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
        System.assert(response.getBody().contains('Success'), 'Response should indicate success');
    }
    
    @isTest
    static void testCreateReceiptApplication() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());
        List<OracleCalloutsWrapper.ReceiptApplication> applications = new List<OracleCalloutsWrapper.ReceiptApplication>();
        OracleCalloutsWrapper.ReceiptApplication application = new OracleCalloutsWrapper.ReceiptApplication();
        application.oracleReceiptId = 12345;
        applications.add(application);
        
        Test.startTest();
        HttpResponse response = OracleCallouts.CreateReceiptApplication(applications);
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
        System.assert(response.getBody().contains('Success'), 'Response should indicate success');
    }
    
    @isTest
    static void testUnapplyReceiptApplication() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());
        List<OracleCalloutsWrapper.UnapplyReceipt> unapplications = new List<OracleCalloutsWrapper.UnapplyReceipt>();
        OracleCalloutsWrapper.UnapplyReceipt unapplication = new OracleCalloutsWrapper.UnapplyReceipt();
        unapplication.oracleReceiptId = 12345;
        unapplications.add(unapplication);
        
        Test.startTest();
        HttpResponse response = OracleCallouts.UnapplyReceiptApplication(unapplications);
        Test.stopTest();
        
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
        System.assert(response.getBody().contains('Success'), 'Response should indicate success');
    }
    @isTest
    static void testReceiptRefund() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());

        OracleCalloutsWrapper.RefundReceipt wrapper = new OracleCalloutsWrapper.RefundReceipt();
        wrapper.ouName = 'testValue';

        HttpResponse response = OracleCallouts.ReceiptRefund(wrapper);
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
    }
     @isTest
    static void testCreateAgreement() {
        Test.setMock(HttpCalloutMock.class, new OracleCalloutsMock());

        List<OracleCalloutsWrapper.CreateAgreement> wrapper = new List<OracleCalloutsWrapper.CreateAgreement>();
        OracleCalloutsWrapper.CreateAgreement agreement = new OracleCalloutsWrapper.CreateAgreement();
        agreement.brokerName = 'testValue';
        wrapper.add(agreement);

        HttpResponse response = OracleCallouts.CreateAgreement(wrapper);
        System.assertEquals(200, response.getStatusCode(), 'Status code should be 200');
    }
	 @isTest
    static void testCreateCreditMemoApplication() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        OracleCalloutsWrapper.CreditMemoApplicationWrapper creditMemoWrapper = new OracleCalloutsWrapper.CreditMemoApplicationWrapper();
        HttpResponse response = OracleCallouts.CreateCreditMemoApplication(creditMemoWrapper);
        System.assertEquals(200, response.getStatusCode());
      //  System.assertEquals('{"status":"success"}', response.getBody());
    }
    
    @isTest
    static void testIdentifiedReceipt() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        List<OracleCalloutsWrapper.IdentifiedReceipt> wrapper = new List<OracleCalloutsWrapper.IdentifiedReceipt>();
        HttpResponse response = OracleCallouts.identifiedReceipt(wrapper);
        System.assertEquals(200, response.getStatusCode());
      //  System.assertEquals('{"status":"success"}', response.getBody());
    }
    
    @isTest
    static void testCreateCreditMemo() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        List<OracleCalloutsWrapper.CreditMemoApplication> wrapper = new List<OracleCalloutsWrapper.CreditMemoApplication>();
        HttpResponse response = OracleCallouts.CreateCreditMemo(wrapper);
        System.assertEquals(200, response.getStatusCode());
      //  System.assertEquals('{"status":"success"}', response.getBody());
    }
   
}