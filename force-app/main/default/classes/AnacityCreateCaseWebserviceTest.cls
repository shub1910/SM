@IsTest
private class AnacityCreateCaseWebserviceTest {
    
    @TestSetup
    static void setupData() {
        
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Currency__c = 'AED',
            Project_Code__c = 'TEST001'
        );
        insert testProject;
        
         // 1. Create Test Account
        Account acc = new Account(
            Name = 'Test Customer',
            Email_Address__c = 'test@gmail.com'
            
        );
        insert acc;
        
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c = testProject.Id,
            Account__c = acc.Id,
            Deal_Status__c = 'Sold'
        );
        insert salesBooking; 
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id,
            Project__c = testProject.Id,
            Account__c = acc.Id,
            Status__c = 'Sold'
        );
        insert customerUnit;
        
    }
    
    private static void setupRestContext(String body) {
        RestRequest req = new RestRequest();
        req.requestUri = '/services/apexrest/samanaSFDC/createcase';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');
        req.requestBody = Blob.valueOf(body);
        
        RestResponse res = new RestResponse();
        RestContext.request = req;
        RestContext.response = res;
    }
    
    @IsTest
    static void testCreateCaseChequePDC() {
        
        Customer_Unit__c  CustomerUnit = [SELECT Id from Customer_Unit__c ];
        Sales_Booking__c SalesBooking = [SELECT Id from Sales_Booking__c];
        
        String jsonBody =
            '{' +
            '"modeOfPayment":"Cheque",' +
            '"customerId":"' + CustomerUnit.Id + '",' +
            '"customerunitid":"' + CustomerUnit.Id + '",' +
            '"transferDateTime":"' + Datetime.now().addDays(2).formatGmt('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'') + '",' +
            '"currencyy":"INR",' +
            '"CheckNo":"CHK123",' +
            '"paymentType":"Local",' +
            '"remarks":"Test cheque payment",' +
            '"amount":1000,' +
            '"email":"test@gmail.com",' +
            '"salesBookingId":"' + SalesBooking.Id + '",' + // Added missing comma here
            '"attachments":[' +
            '{' +
            '"fileName":"test.pdf",' +
            '"contentType":"application/pdf",' +
            '"base64Data":"' + EncodingUtil.base64Encode(Blob.valueOf('Test File')) + '"' +
            '}' +
            ']' +
            '}';
        
        setupRestContext(jsonBody);
        
        Test.startTest();
        AnacityCreateCaseWebservice.CaseResponse resp =
            AnacityCreateCaseWebservice.createCase();
        Test.stopTest();
        
        Case c = [
            SELECT Cheque_Type__c, Status, Subject
            FROM Case
            WHERE Id = :resp.caseId
        ];
        System.assertEquals('PDC', c.Cheque_Type__c);
        System.assertEquals('Pending for Finance Approval', c.Status);
        System.assert(c.Subject.startsWith('SR - POP'));
    }
    
    @IsTest
    static void testCreateCaseBankTransfer() {
        
        Customer_Unit__c  CustomerUnit = [SELECT Id from Customer_Unit__c ];
        Sales_Booking__c SalesBooking = [SELECT Id from Sales_Booking__c];
        
        String jsonBody =
            '{' +
            '"modeOfPayment":"Bank Transfer",' +
            '"customerId":"' + CustomerUnit.Id + '",' +
            '"customerunitid":"' + CustomerUnit.Id + '",' +
            '"transferDateTime":"' + Datetime.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'') + '",' +
            '"currencyy":"INR",' +
            '"CheckNo":"REF-999",' +
            '"paymentType":"Local",' +
            '"email":"test@gmail.com",' +
            '"remarks":"Bank transfer test",' +
            '"amount":2500.0,' +
            '"salesBookingId":"'+ SalesBooking.Id + '"' +
            '}';
        
        setupRestContext(jsonBody);
        
        Test.startTest();
        AnacityCreateCaseWebservice.CaseResponse resp =
            AnacityCreateCaseWebservice.createCase();
        Test.stopTest();
        
        POP_Bank_Details__c bankDetails = [
            SELECT Amount__c
            FROM POP_Bank_Details__c
            WHERE Case__c = :resp.caseId
            LIMIT 1
        ];
        
    }

    @IsTest
    static void testCreateCaseChequeCDCWithEOI() {
        
        Account acc = [SELECT Id FROM Account LIMIT 1];
        EOI__c eoi = new EOI__c(
            Account__c = acc.Id,
            Email_Address__c = 'test@gmail.com'
        );
        insert eoi;
        
        Datetime transferDateTime = Datetime.newInstanceGmt(
            Date.today(),
            Time.newInstance(0, 0, 0, 0)
        );
        
        String jsonBody =
            '{' +
            '"modeOfPayment":"Cheque",' +
            '"eoiId":"' + eoi.Id + '",' +
            '"transferDateTime":"' + transferDateTime.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss.SSS\'Z\'') + '",' +
            '"currencyy":"INR",' +
            '"CheckNo":"CDC123",' +
            '"paymentType":"Local",' +
            '"remarks":"Test CDC cheque payment",' +
            '"amount":1500,' +
            '"email":"test@gmail.com"' +
            '}';
        
        setupRestContext(jsonBody);
        
        Test.startTest();
        AnacityCreateCaseWebservice.CaseResponse resp =
            AnacityCreateCaseWebservice.createCase();
        Test.stopTest();
        
        System.assertEquals(true, resp.success);
        
        Case c = [
            SELECT AccountId, Cheque_Type__c, Cheque_Number__c, EOI__c, Existing_Customer_Unit__c
            FROM Case
            WHERE Id = :resp.caseId
        ];
        System.assertEquals(acc.Id, c.AccountId);
        System.assertEquals('CDC', c.Cheque_Type__c);
        System.assertEquals('CDC123', c.Cheque_Number__c);
        System.assertEquals(eoi.Id, c.EOI__c);
        System.assertEquals(null, c.Existing_Customer_Unit__c);
    }
    
    @IsTest
    static void testAccountNotFound() {
        
        String jsonBody =
            '{' +
            '"modeOfPayment":"Cheque",' +
            '"customerId":"CUST-003",' +
            '"customerunitid":"INVALID",' +
            '"email":"test@gmail.com",' +
            '"transferDateTime":"' + String.valueOf(Datetime.now()) + '",' +
            '"amount":500' +
            '}';
        
        setupRestContext(jsonBody);
        
        Test.startTest();
        AnacityCreateCaseWebservice.CaseResponse resp =
            AnacityCreateCaseWebservice.createCase();
        Test.stopTest();
        
        System.assertEquals(false, resp.success);
        System.assert(resp.message.startsWith('Error'));
    }
    
    @IsTest
    static void testInvalidJson() {
        
        setupRestContext('{ invalid json }');
        
        Test.startTest();
        AnacityCreateCaseWebservice.CaseResponse resp =
            AnacityCreateCaseWebservice.createCase();
        Test.stopTest();
        
        System.assertEquals(false, resp.success);
        System.assert(resp.message.contains('Error'));
    }
}
