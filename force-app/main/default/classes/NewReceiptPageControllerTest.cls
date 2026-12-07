@isTest
public class NewReceiptPageControllerTest {
    @testSetup
    static void setupTestData(){
        Operating_Units__c operatingUnit = new Operating_Units__c();
        insert operatingUnit;

        Project__c project = new Project__c(
            Operating_Unit__c = operatingUnit.id
        );
        insert project;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.id);
        insert salesBooking;

        Receipt_Method__c receiptMethod = new Receipt_Method__c(Project__c = salesBooking.Project__c, Name = 'TestReceiptMethod');
        insert receiptMethod;

    }
    @isTest
    static void testGetReceiptCategory() {
        Test.startTest();
        List<String> categories = NewReceiptPageController.getReceiptCategory();
        Test.stopTest();
    }
    @isTest
    static void testGetReceiptMethodWithValidSalesBookingId() {
        Sales_Booking__c salesBooking = [SELECT Id, Project__c FROM Sales_Booking__c LIMIT 1];
        
        Receipt_Method__c receiptMethod = new Receipt_Method__c(Project__c = salesBooking.Project__c, Name = 'TestReceiptMethod');
        insert receiptMethod;

        Test.startTest();
        NewReceiptPageController.getSalesBookingDetail(salesBooking.Id);
        NewReceiptPageController.Result result = NewReceiptPageController.getReceiptMethod(salesBooking.Id);
        Test.stopTest();

        System.assertEquals('success', result.responseMsg, 'Response message should be success');
    }
    @isTest
    static void testGetReceiptMethodWithNoSalesBookingId() {
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        Receipt_Method__c receiptMethod = new Receipt_Method__c(Project__c = project.Id, Name = 'TestReceiptMethod');
        insert receiptMethod;

        Test.startTest();
        NewReceiptPageController.Result result = NewReceiptPageController.getReceiptMethod(null);
        Test.stopTest();

        System.assertEquals('success', result.responseMsg, 'Response message should be success');
    }
    @isTest
    static void testGetReceiptMethodByUnitId() {
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        
        Sales_Booking__c salesBooking = [SELECT Id, Project__c FROM Sales_Booking__c LIMIT 1];
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Project__c = project.Id, Sales_Booking__c = salesBooking.Id);
        insert customerUnit;

        Receipt_Method__c receiptMethod = new Receipt_Method__c(Project__c = customerUnit.Project__c, Name = 'TestReceiptMethod');
        insert receiptMethod;

        Test.startTest();
        NewReceiptPageController.Result result = NewReceiptPageController.getReceiptMethodByUnitId(customerUnit.Id);
        Test.stopTest();

        System.assertEquals('success', result.responseMsg, 'Response message should be success');
    }
    @isTest
    static void testGetReceiptMethodForOperatingUnit() {
        Project__c project =[SELECT Id FROM Project__c LIMIT 1];

        Receipt_Method__c receiptMethod = new Receipt_Method__c(Project__c = project.Id, Name = 'TestReceiptMethod', Mode_Of_Payment__c='Cash');
        insert receiptMethod;

        Test.startTest();
        NewReceiptPageController.Result result = NewReceiptPageController.getReceiptMethodForOperatingUnit('TestOperatingUnitId','Cash');
        Test.stopTest();

        System.assertEquals('success', result.responseMsg, 'Response message should be success');
    }
    @isTest
    static void testGetReceiptMethodByCustomerUnit() {
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        
        Sales_Booking__c salesBooking = [SELECT Id, Project__c FROM Sales_Booking__c LIMIT 1];
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Project__c = project.Id, Sales_Booking__c = salesBooking.id);
        insert customerUnit;

        Receipt_Method__c receiptMethod = new Receipt_Method__c(Project__c = customerUnit.Project__c, Name = 'TestReceiptMethod');
        insert receiptMethod;

        Test.startTest();
        NewReceiptPageController.Result result = NewReceiptPageController.getReceiptMethodByCustomerUnit(customerUnit.Id);
        Test.stopTest();

        System.assertEquals('success', result.responseMsg, 'Response message should be success');
    }

    @isTest
    static void testgetReceiptMethodNew() {
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];

        Sales_Booking__c salesBooking = [SELECT Id, Project__c FROM Sales_Booking__c LIMIT 1];
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Project__c = project.Id, Sales_Booking__c = salesBooking.id);
        insert customerUnit;

        List<Operating_Units__c> operatingUnits = TestDataFactoryClass.createOperatingUnits(1, true);

        List<Receipt_Method__c>  recMethods = new List<Receipt_Method__c>();
        Receipt_Method__c receiptMethod = new Receipt_Method__c(Project__c = customerUnit.Project__c,Business_Unit__c= operatingUnits[0].Id, Name = 'TestReceiptMethod1', Mode_Of_Payment__c='Cash');
        Receipt_Method__c receiptMethod2 = new Receipt_Method__c(Project__c = customerUnit.Project__c, Business_Unit__c= operatingUnits[0].Id, Name = 'TestReceiptMethod2', Mode_Of_Payment__c='Bank Transfer');
        Receipt_Method__c receiptMethod3 = new Receipt_Method__c(Project__c = customerUnit.Project__c, Business_Unit__c= operatingUnits[0].Id, Name = 'TestReceiptMethod3', Mode_Of_Payment__c='Check');
        recMethods.add(receiptMethod);
        recMethods.add(receiptMethod2);
        recMethods.add(receiptMethod3);
        insert recMethods;

        Test.startTest();
        NewReceiptPageController.Result result = NewReceiptPageController.getReceiptMethodNew(false, 'Cash', customerUnit.Id, '');
        NewReceiptPageController.Result result2 = NewReceiptPageController.getReceiptMethodNew(false, 'Cash', customerUnit.Id, operatingUnits[0].Id);
        NewReceiptPageController.Result result3 = NewReceiptPageController.getReceiptMethodNew(false, 'Bank Transfer', customerUnit.Id, '');
        NewReceiptPageController.Result result4 = NewReceiptPageController.getReceiptMethodNew(false, 'Bank Transfer', customerUnit.Id, operatingUnits[0].Id);
        NewReceiptPageController.Result result5 = NewReceiptPageController.getReceiptMethodNew(false, 'Cheque', customerUnit.Id, '');
        NewReceiptPageController.Result result6 = NewReceiptPageController.getReceiptMethodNew(true, 'Cash', customerUnit.Id, '');
        NewReceiptPageController.Result result7 = NewReceiptPageController.getReceiptMethodNew(true, 'Cash', customerUnit.Id, operatingUnits[0].Id);
        NewReceiptPageController.Result result8 = NewReceiptPageController.getReceiptMethodNew(true, 'Bank Transfer', customerUnit.Id, '');
        NewReceiptPageController.Result result9 = NewReceiptPageController.getReceiptMethodNew(true, 'Bank Transfer', customerUnit.Id, operatingUnits[0].Id);
        NewReceiptPageController.Result result10 = NewReceiptPageController.getReceiptMethodNew(true, 'Cheque', customerUnit.Id, '');
        
        Test.stopTest();

       //System.assertEquals('success', result.responseMsg, 'Response message should be success');
    }

    @isTest
    static void testGetReceiptMethodName() {
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];

        Sales_Booking__c salesBooking = [SELECT Id, Project__c FROM Sales_Booking__c LIMIT 1];
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Project__c = project.Id, Sales_Booking__c = salesBooking.id);
        insert customerUnit;

        List<Operating_Units__c> operatingUnits = TestDataFactoryClass.createOperatingUnits(1, true);

        List<Receipt_Method__c>  recMethods = new List<Receipt_Method__c>();
        Receipt_Method__c receiptMethod = new Receipt_Method__c(Project__c = customerUnit.Project__c,Business_Unit__c= operatingUnits[0].Id, Name = 'TestReceiptMethod1', Mode_Of_Payment__c='Cash');
        Receipt_Method__c receiptMethod2 = new Receipt_Method__c(Project__c = customerUnit.Project__c, Business_Unit__c= operatingUnits[0].Id, Name = 'TestReceiptMethod2', Mode_Of_Payment__c='Bank Transfer');
        Receipt_Method__c receiptMethod3 = new Receipt_Method__c(Project__c = customerUnit.Project__c, Business_Unit__c= operatingUnits[0].Id, Name = 'TestReceiptMethod3', Mode_Of_Payment__c='Check');
        recMethods.add(receiptMethod);
        recMethods.add(receiptMethod2);
        recMethods.add(receiptMethod3);
        insert recMethods;

        Test.startTest();
        List<Receipt_Method__c> result = NewReceiptPageController.getReceiptMethodName('Cash', customerUnit.Id, true, project.Id);
        List<Receipt_Method__c> result2 = NewReceiptPageController.getReceiptMethodName('Cash', customerUnit.Id, false, project.Id);
        List<Receipt_Method__c> result3 = NewReceiptPageController.getReceiptMethodName('Bank Transfer', customerUnit.Id,true, project.Id);
        List<Receipt_Method__c> result4 = NewReceiptPageController.getReceiptMethodName('Bank Transfer', customerUnit.Id, false, project.Id);
        List<Receipt_Method__c> result5 = NewReceiptPageController.getReceiptMethodName('Cheque', customerUnit.Id, true, project.Id);

        List<Receipt_Method__c> result6 = NewReceiptPageController.getReceiptMethodName2('Cash', customerUnit.Id, operatingUnits[0].Id, true, project.Id);
        List<Receipt_Method__c> result66 = NewReceiptPageController.getReceiptMethodName2('Cash', customerUnit.Id, '', true, project.Id);
        List<Receipt_Method__c> result7 = NewReceiptPageController.getReceiptMethodName2('Cash', customerUnit.Id,'', false, project.Id);
        List<Receipt_Method__c> result8 = NewReceiptPageController.getReceiptMethodName2('Bank Transfer', customerUnit.Id,'',true, project.Id);
        List<Receipt_Method__c> result9 = NewReceiptPageController.getReceiptMethodName2('Bank Transfer', customerUnit.Id, '',false, project.Id);
        List<Receipt_Method__c> result10 = NewReceiptPageController.getReceiptMethodName2('Cheque', customerUnit.Id, '',true, project.Id);
       
        
        Test.stopTest();

       //System.assertEquals('success', result.responseMsg, 'Response message should be success');
    }

    @isTest
    static void testGetBankMaster() {
        Account acc = TestDataFactoryClass.getAccount();
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];

        Bank_Master__c bankMaster = new Bank_Master__c(Project__c = project.Id, Name = 'TestBankMaster', FusionBankAccountID__c = acc.id);
        insert bankMaster;

        Test.startTest();
        NewReceiptPageController.Result result = NewReceiptPageController.getBankMaster(project.Id, 'TestMode', null);
        Test.stopTest();

        System.assertEquals('success', result.responseMsg, 'Response message should be success');
    }
    @isTest
    static void testValidateGLDate() {
        GL_Period_Master__c glPeriod = new GL_Period_Master__c(
            Module__c = 'GL',
            Status__c = 'Open',
            PeriodStartDate__c = Datetime.now().addDays(-30),
            PeriodEndDate__c = Datetime.now().addDays(30)
        );
        insert glPeriod;
        //Wed Feb 19 2025 05:30:00 GMT+0530 (India Standard Time)  2025-02-18T00:00:00.000Z


        Test.startTest();
        Boolean result = NewReceiptPageController.ValidateGLDate('2025-02-18');
        Test.stopTest();

      
    }

    @isTest
    static void testGetCustomerUnitDetails() {
        Sales_Booking__c salesBooking = [SELECT Id, Project__c FROM Sales_Booking__c LIMIT 1];

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = salesBooking.Id
        );
        insert customerUnit;

        Test.startTest();
        NewReceiptPageController.Result resultWithId = NewReceiptPageController.getCustomerUnitDetails(salesBooking.Id);
        System.assertEquals('success', resultWithId.responseMsg, 'Expected success message');
        System.assertEquals(1, resultWithId.unitRecordList.size(), 'Expected one unit record');

        NewReceiptPageController.Result resultWithoutId = NewReceiptPageController.getCustomerUnitDetails(null);
        Test.stopTest();
        System.assertEquals('success', resultWithoutId.responseMsg, 'Expected success message');
    }
    @isTest
    static void testCreateReceipt() {
        
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.Id);
        insert salesBooking;
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Name = 'Test Unit', Sales_Booking__c = salesBooking.Id);
        insert customerUnit;
        
        Receipt_Method__c receiptMethod = new Receipt_Method__c(Name = 'Test Method', Receipt_Method_ID__c = 'a0a123');
        insert receiptMethod;
        
        // Create a receipt object for serialization
        Receipt__c receipt = new Receipt__c();
        receipt.Exchange_Rate__c = 1;
        receipt.Receipt_Date__c = Date.today();
        String receiptJson = JSON.serialize(receipt);
        
        // Test with bulkCreation = true
        String jsonData = '[{"installmentId":"123", "Mode_of_Payment__c":"Cash", "Cheque__c":"12345", "Customer_Bank_Name__c":"Test Bank", "Cheque_Date__c":"2025-01-01", "Receipt_Amount__c":100.0}]';
        
        Test.startTest();
        NewReceiptPageController.Result result1 = NewReceiptPageController.createReceipt(
            receiptJson, 
            customerUnit.Id, 
            receiptMethod.Name, 
            receiptMethod.Id, 
            'Test Purpose', 
            '12345', 
            null,
            jsonData,
            true,
            null,
            null
        );
        
        // Test with bulkCreation = false
        NewReceiptPageController.Result result2 = NewReceiptPageController.createReceipt(
            receiptJson, 
            customerUnit.Id, 
            receiptMethod.Name, 
            receiptMethod.Id, 
            'Test Purpose', 
            '12345', 
            null,
            '',
            false,
            null,
            null
        );
        
        // Test with blank selectedCustomerUnit
        NewReceiptPageController.Result result3 = NewReceiptPageController.createReceipt(
            receiptJson, 
            '',
            receiptMethod.Name, 
            receiptMethod.Id, 
            'Test Purpose', 
            '12345', 
            null,
            jsonData,
            true,
            null,
            null
        );
        
        // Test with invalid data to trigger exception
        NewReceiptPageController.Result result4 = NewReceiptPageController.createReceipt(
            receiptJson, 
            customerUnit.Id, 
            receiptMethod.Name, 
            receiptMethod.Id, 
            'Test Purpose', 
            '12345', 
            null,
            'INVALID_JSON',
            true,
            null,
            null
        );
        Test.stopTest();
    }
    @isTest
    static void testGetPaymentPurpose() {
        Sales_Booking__c salesBooking = [SELECT Id, Project__c FROM Sales_Booking__c LIMIT 1];
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Name = 'Test Unit', Sales_Booking__c = salesBooking.Id);
        insert customerUnit;

        Selected_Payment_Plan__c paymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = customerUnit.Id, 
            Is_Active__c = true
        );
        insert paymentPlan;

        Payment_Line_Item__c paymentLine = new Payment_Line_Item__c(
            Installment__c = 'DP',
            Selected_Payment_Plan__c = paymentPlan.Id
        );
        insert paymentLine;

        Test.startTest();
        NewReceiptPageController.Result result = NewReceiptPageController.getPaymentPurpose(customerUnit.Id);
        Test.stopTest();
        System.assertEquals('success', result.responseMsg, 'Expected success message');
        System.assertEquals(1, result.paymentLineItems.size(), 'Expected one payment line item');
    }
    @isTest
    static void testGetPrimaryBuyerNameByUnitId() {
        Sales_Booking__c salesBooking = [SELECT Id, Project__c FROM Sales_Booking__c LIMIT 1];
        
        Customer_Unit__c customerUnit = new Customer_Unit__c(Name = 'Test Unit', Sales_Booking__c = salesBooking.id);
        insert customerUnit;

        Buyer__c buyer = new Buyer__c(
            Name = 'Primary Buyer',
            Sales_Booking__c = customerUnit.Sales_Booking__c,
            Primary_Party__c = true
        );
        insert buyer;

        Test.startTest();
        Buyer__c result = NewReceiptPageController.getPrimaryBuyerNameByUnitId(customerUnit.Id);
        Test.stopTest();
    }
    @IsTest
    static void testGetCustomerUnitById() {
        // Create a test Customer_Unit__c record
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Customer Unit',
            Sales_Booking__c = [SELECT Id, Project__c FROM Sales_Booking__c LIMIT 1].Id,
            Project__c = [SELECT Id FROM Project__c LIMIT 1].Id
        );
        insert customerUnit;
        
        Test.startTest();
        NewReceiptPageController.Result resultWithValidId = NewReceiptPageController.getCustomerUnitById(customerUnit.Id);
        System.assertEquals('success', resultWithValidId.responseMsg, 'Response message should be "success".');
        System.assertEquals(1, resultWithValidId.unitRecordList.size(), 'Should return one record.');
        
        NewReceiptPageController.Result resultWithNullId = NewReceiptPageController.getCustomerUnitById(null);
        Test.stopTest();
        System.assertEquals('no customer units are found.', resultWithNullId.responseMsg, 'Response message should be "no customer units are found."');
        
        delete customerUnit;
    }
    @IsTest
    static void testGetSalesBookingDetails() {
        // Create a test Customer_Unit__c record
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Customer Unit',
            Sales_Booking__c = [SELECT Id, Project__c FROM Sales_Booking__c LIMIT 1].Id
        );
        insert customerUnit;
        
        Test.startTest();
        NewReceiptPageController.Result resultWithValidId = NewReceiptPageController.getSalesBookingDetails(customerUnit.Id);
        System.assertEquals('success', resultWithValidId.responseMsg, 'Response message should be "success".');
        
        NewReceiptPageController.Result resultWithNullId = NewReceiptPageController.getSalesBookingDetails(null);
        
        NewReceiptPageController.Result resultWithInvalidId = NewReceiptPageController.getSalesBookingDetails('InvalidId');
        Test.stopTest();
        System.assertEquals('no sales booking is associated.', resultWithInvalidId.responseMsg, 'Response message should be "no sales booking is associated."');
        
        delete customerUnit;
    }
    @isTest
    static void testGetPaymentPlanDetailsByCustomerUnitId() {
        // Retrieve the test Customer Unit ID
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Customer Unit',
            Sales_Booking__c = [SELECT Id, Project__c FROM Sales_Booking__c LIMIT 1].Id,
            Project__c = [SELECT Id FROM Project__c LIMIT 1].Id
        );
        insert customerUnit;
        
        Test.startTest();
        List<Payment_Line_Item__c> result = NewReceiptPageController.getPaymentPlanDetailsByCustomerUnitId(customerUnit.Id);
        NewReceiptPageController.getServiceChargePercent();
        NewReceiptPageController.getMetadataValue('CCModeOfPayment');
        NewReceiptPageController.getThirdPartyMOP('Third_Party_MOP');
        Test.stopTest();
    }
}