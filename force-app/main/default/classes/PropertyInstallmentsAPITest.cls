@isTest
private class PropertyInstallmentsAPITest {
    
    private static void setupTestData(Id bookingId, Id propertyId) {
        
        Aggregated_Payment_Line_Item__c aggregatedItem = new Aggregated_Payment_Line_Item__c(
            Sales_Booking__c = bookingId
        );
        insert aggregatedItem;
        GL_Period_Master__c glPeriod = new GL_Period_Master__c();
        Date todayDate = Date.today();
        glPeriod.PeriodStartDate__c = todayDate.addDays(-15);
        glPeriod.PeriodEndDate__c = todayDate.addDays(+15);
        glPeriod.Status__c  ='Open';
        glPeriod.Name  ='Test Open GL';
        glPeriod.Module__c = 'GL';
        insert glPeriod;
        
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Project_Currency__c = 'AED',
            Project_Code__c = 'TEST001'
        );
        insert testProject;
        
        Account acc = new Account(Name = 'Test Account');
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
        
        Receipt__c receipt = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
            Receipt_Amount_Number__c = 2000,
            Receipt_Date__c = System.today(),
            Applied_Amount_Number__c = 0,
            OIC_Paas_Id__c = '123',
            Exchange_Rate__c = 1,
            Sync_Receipt_Reversal_to_Oracle__c = false,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert receipt;
        
        Receipt__c receipt1 = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
            Receipt_Amount_Number__c = 24000,
            Receipt_Date__c = System.today().addDays(-10),
            Applied_Amount_Number__c = 0,
            OIC_Paas_Id__c = '123',
            Exchange_Rate__c = 1,
            Sync_Receipt_Reversal_to_Oracle__c = false,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert receipt1;
        
        Receipt__c receipt2 = new Receipt__c(
            Customer_Unit__c = customerUnit.Id,
            Receipt_Amount_Number__c = 24000,
            Receipt_Date__c = System.today().addDays(10),
            Applied_Amount_Number__c = 0,
            OIC_Paas_Id__c = '123',
            Exchange_Rate__c = 1,
            Sync_Receipt_Reversal_to_Oracle__c = false,
            Oracle_Receipt_Status__c = 'CLEARED'
        );
        insert receipt2;
        
        Selected_Payment_Plan__c paymentPlan = new Selected_Payment_Plan__c(
            Sales_Booking__c = salesBooking.Id,
            Customer_Unit__c = customerUnit.Id,
            Is_Active__c = true
        );
        insert paymentPlan;
        
        Payment_Line_Item__c testInstallment = new Payment_Line_Item__c(
            Installment__c = 'Inst 1',
            Payment_Date__c = Date.today().addDays(-5), 
            Due_Amount_Number__c = 1000.00,
            VAT_Rate__c = 5.0,
            Aggregated_Payment_Line_Item__c = aggregatedItem.Id,
            Paid_Amount_Number__c = 0.0,
            Selected_Payment_Plan__c = paymentPlan.Id
        );
        insert testInstallment;
        
        
        testInstallment = [SELECT Invoice_Status__c, Total_Amount_Incl_VAT__c FROM Payment_Line_Item__c WHERE Id = :testInstallment.Id];
        
        
        Debit_Memo__c testPenalty = new Debit_Memo__c(
            Debit_Memo_Date__c = Date.today().addDays(-1),
            Vat__c = 0.0,
            Debit_Amount_Number__c = 50.00,
            Applied_Amount_Number__c = 0,
            Currency__c = 'AED',
            Debit_Memo_Type__c = 'Penalty On Late Payment', 
            Sales_Booking__c = bookingId,
            Customer_Unit__c = propertyId
        );
        insert testPenalty;
    }
    
    
    @isTest
    static void testGetInstallments_Success() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        Sales_Booking__c booking = new Sales_Booking__c(Account__c = acc.Id);
        insert booking;
        Customer_Unit__c property = new Customer_Unit__c(Account__c = acc.Id,Sales_Booking__c=booking.Id);
        insert property;
        
        
        setupTestData(booking.Id, property.Id);
        Map<String,List<PropertyInstallmentsAPI.InstallmentDetails>> result = PropertyInstallmentsAPI.createInstallmentWrapper( property.Id,booking.Id,'');
        
        PropertyInstallmentsAPI.RequestWrapper reqWrapper = new PropertyInstallmentsAPI.RequestWrapper();
        reqWrapper.propertyId = property.Id;
        reqWrapper.bookingId = booking.Id;
        Aggregated_Payment_Line_Item__c aggregatedItem = new Aggregated_Payment_Line_Item__c(
            Sales_Booking__c = booking.Id
        );
        insert aggregatedItem;
        
        Selected_Payment_Plan__c paymentPlan = new Selected_Payment_Plan__c(
            Sales_Booking__c = booking.Id,
            Customer_Unit__c = property.Id,
            Is_Active__c = true
        );
        insert paymentPlan;
        
        Payment_Line_Item__c testInstallment = new Payment_Line_Item__c(
            Installment__c = 'Inst 1',
            Payment_Date__c = Date.today().addDays(-5), 
            Due_Amount_Number__c = 1000.00,
            VAT_Rate__c = 5.0,
            Aggregated_Payment_Line_Item__c = aggregatedItem.Id,
            Paid_Amount_Number__c = 0.0,
            Selected_Payment_Plan__c = paymentPlan.Id
        );
        insert testInstallment;
        
        String requestBody = JSON.serialize(reqWrapper);
        
        RestRequest req = new RestRequest();
        req.requestUri = '/property/installments';
        req.httpMethod = 'GET';
        req.requestBody = Blob.valueOf(requestBody); 
        RestContext.request = req;
        
        Test.startTest();
        PropertyInstallmentsAPI.InstallmentResponseWrapper response = PropertyInstallmentsAPI.getInstallments();
        Test.stopTest();
        
        
        PropertyInstallmentsAPI.InstallmentDetails installment = null;
        for(String key : response.response_data.Keyset()){
            for (PropertyInstallmentsAPI.InstallmentDetails detail : response.response_data.get(key)){
                if (detail.type == 'Installment') {
                    installment = detail;
                    break;
                }
            }
        }
        
        
    }
    
    
    @isTest
    static void testGetInstallments_MissingParams() {
        Map<String, String> bodyMap = new Map<String, String>{'propertyId' => 'a00xx000000aaaaAAA', 'bookingId' => null};
            String requestBody = JSON.serialize(bodyMap);
        
        RestRequest req = new RestRequest();
        req.requestUri = '/property/installments';
        req.httpMethod = 'GET';
        req.requestBody = Blob.valueOf(requestBody); 
        RestContext.request = req;
        
        Test.startTest();
        PropertyInstallmentsAPI.InstallmentResponseWrapper response = PropertyInstallmentsAPI.getInstallments();
        Test.stopTest();
        
        
    }
    
    @isTest
    static void testGetInstallments_NoDataFound() {
        Account acc = new Account(Name = 'Test Account 2');
        insert acc;
        Sales_Booking__c booking = new Sales_Booking__c(Account__c = acc.Id);
        insert booking;
        Customer_Unit__c property = new Customer_Unit__c(Account__c = acc.Id,Sales_Booking__c=booking.Id);
        insert property;
        
        PropertyInstallmentsAPI.RequestWrapper reqWrapper = new PropertyInstallmentsAPI.RequestWrapper();
        reqWrapper.propertyId = property.Id;
        reqWrapper.bookingId = booking.Id;
        String requestBody = JSON.serialize(reqWrapper);
        
        RestRequest req = new RestRequest();
        req.requestUri = '/property/installments';
        req.httpMethod = 'GET';
        req.requestBody = Blob.valueOf(requestBody); 
        RestContext.request = req;
        
        Test.startTest();
        PropertyInstallmentsAPI.InstallmentResponseWrapper response = PropertyInstallmentsAPI.getInstallments();
        Test.stopTest();
        
    }
    
    
    @isTest
    static void testGetInstallments_ExceptionHandling() {
        
        String malformedBody = '{"propertyId": "validId", "bookingId": "validId"'; 
        
        RestRequest req = new RestRequest();
        req.requestUri = '/property/installments';
        req.httpMethod = 'GET';
        req.requestBody = Blob.valueOf(malformedBody); 
        RestContext.request = req;
        
        Test.startTest();
        PropertyInstallmentsAPI.InstallmentResponseWrapper response = PropertyInstallmentsAPI.getInstallments();
        Test.stopTest();
        
        
    }
    
    
    @isTest
    static void testCreateInstallmentWrapper_NullIds() {
        Test.startTest();
        Map<String,List<PropertyInstallmentsAPI.InstallmentDetails>> result = PropertyInstallmentsAPI.createInstallmentWrapper(null, null,'');
        Test.stopTest();
        
    }
}