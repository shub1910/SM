@IsTest
private class ReceiptAPI_Test {

    @TestSetup
    static void setup() {    
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-15);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+15);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        Project__c testProject = new Project__c(Name = 'Test Project', Project_Currency__c = 'AED', Project_Code__c = 'TEST001');
        insert testProject;
        
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = testProject.Id, Account__c = acc.Id, Deal_Status__c = 'Sold');
        insert salesBooking; 
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Sales_Booking__c = salesBooking.Id, Project__c = testProject.Id, Account__c = acc.Id, Status__c = 'Sold');
        insert customerUnit;
    }
    
    private static String buildTransactionJson(Boolean withMissingFields) {
        List<ReceiptAPI.TransactionWrapper> txns = new List<ReceiptAPI.TransactionWrapper>();

        ReceiptAPI.TransactionWrapper t = new ReceiptAPI.TransactionWrapper();
        t.bankName = 'Test Bank';
        t.bankAccountNumber = withMissingFields ? '' : '1234567';
        t.currencyCode = 'USD';
        t.trxType = 'EFT';
        t.amount = withMissingFields ? '' : '200.00';
        t.valueDate = '2024-10-10';
        t.exchangeRate = withMissingFields ? '' : '1.0';
        t.modeOfPayment = withMissingFields ? '' : 'Bank Transfer';
        
        String sbId = (String)[SELECT Id FROM Sales_Booking__c LIMIT 1].Id;
        String customerId = (String)[SELECT Id FROM Customer_Unit__c LIMIT 1].Id;
        t.salesBookingNumber = sbId;//'a12Vo00000187BpIAI';
        t.customerUnitNumber = customerId;//'a0SVo0000058KEnMAM';
        t.receiptSource = 'Anacity';
        t.receiptCategory = 'Normal';
        t.referenceId = 'REF-99';
        t.serviceChargePercent = 5;
        t.waivedOffBankCharge = false;
        t.reconciliationReference = '20251107BBM6B981';
        t.addendaTxt = 'IPP 20251107BBM6B981112221631152520251107BBM6B98111222163115AE/D 11016 MISS SALIKA MOSKUB MUSTAFA GDSSKYROS 1206';

        txns.add(t);
        return JSON.serialize(txns);
    }

    @IsTest
    static void testHandleGenerateReceiptsSuccess() {
        Test.startTest();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestBody = Blob.valueOf(buildTransactionJson(false));
        req.httpMethod = 'POST';
        //req.resource = '/sfapi/receipts';

        RestContext.request = req;
        RestContext.response = res;

        ReceiptAPI.handleGenerateReceipts();

        System.assertEquals(200, RestContext.response.statusCode);

        String responseBody = RestContext.response.responseBody.toString();
      //  System.assert(responseBody.contains('"status_code":200'), 'Response should contain success status');

        // Validate receipts inserted
        List<Receipt__c> recs = [
            SELECT Id, External_Reference_Id__c 
            FROM Receipt__c Limit 1
         //   WHERE External_Reference_Id__c = 'REF-99'
        ];
   //     System.assertEquals(1, recs.size(), 'Receipt should have been created');

        Test.stopTest(); // executes Queueable job

        // Verify invoice created by queueable job
 
    //    System.assertEquals(1, items.size(), 'Invoice Item should be created');
    }


    // ---------------------- TEST POST FAILURE (missing fields) ----------------------
    @IsTest
    static void testHandleGenerateReceipts_missingFields() {
        Test.startTest();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestBody = Blob.valueOf(buildTransactionJson(true)); // missing required fields
        req.httpMethod = 'POST';

        RestContext.request = req;
        RestContext.response = res;

        ReceiptAPI.handleGenerateReceipts();

 //       System.assertEquals(200, RestContext.response.statusCode);

        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('Missing required field'));

        Test.stopTest();
    }



    // ---------------------- TEST GET SUCCESS ----------------------
    @IsTest
    static void testHandleGetReceipts_success() {
        Receipt__c r = new Receipt__c();
        insert r;

        Test.startTest();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.httpMethod = 'GET';
        req.requestBody = Blob.valueOf(
            '{"ids":["' + r.Id + '"]}'
        );

        RestContext.request = req;
        RestContext.response = res;

        ReceiptAPI.handleGetReceipts();

        System.assertEquals(200, RestContext.response.statusCode);

        String responseBody = RestContext.response.responseBody.toString();
        System.assert(responseBody.contains(r.Id));

        Test.stopTest();
    }


    // ---------------------- TEST GET INVALID INPUT ----------------------
    @IsTest
    static void testHandleGetReceipts_badInput() {
        Test.startTest();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.httpMethod = 'GET';
        req.requestBody = Blob.valueOf('{}'); // Missing ids

        RestContext.request = req;
        RestContext.response = res;

        ReceiptAPI.handleGetReceipts();

        System.assertEquals(400, RestContext.response.statusCode);

        Test.stopTest();
    }
}