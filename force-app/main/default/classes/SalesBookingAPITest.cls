@IsTest
private class SalesBookingAPITest {
    
    private static Inventory__c createInventory() {
        Inventory__c inv = new Inventory__c(
            Unit_Name__c = 'Test Unit',
            Unit_Price_Number__c = 500000,
            Inventory_Status__c = 'Available'
        );
        insert inv;
        return inv;
    }

    private static Payment_Plan__c createPaymentPlan() {
        Payment_Plan__c plan = new Payment_Plan__c(Name = 'Standard Plan');
        insert plan;

        Payment_Milestones__c milestone = new Payment_Milestones__c(
            Milestone_Event__c = 'Immediate',
            Event_Type__c = 'Days',
            Days__c = 10
        );
        insert milestone;

        Payment_Schedule__c schedule = new Payment_Schedule__c(
            Payment_Plan__c = plan.Id,
            Installment__c = '1st Installment',
            Percent__c = 10,
            Due_Type__c = 'Date Based',
            Payment_Milestone__c = milestone.Id
        );
        insert schedule;

        return plan;
    }

    @isTest
    static void testCreateSalesBooking() {
        Inventory__c inv = createInventory();

        SalesBookingAPI.SalesBookingWrapper wrapper = new SalesBookingAPI.SalesBookingWrapper();
        wrapper.projectId = null;
        wrapper.tokenAmount = '10000';
        wrapper.dealStatus = 'URRF Sent';
        wrapper.modeOfPayment = 'Cash';
        wrapper.leadId = null;
        wrapper.InventoryId = inv.Id;
        wrapper.salesManagerId = UserInfo.getUserId();
        wrapper.createdByEmailBA = 'agent@test.com';

        SalesBookingAPI.BuyerWrapper buyer = new SalesBookingAPI.BuyerWrapper();
        buyer.firstName = 'John';
        buyer.lastName = 'Doe';
        buyer.buyerType = 'Individual';
        buyer.email = 'john@test.com';

        String body = JSON.serialize(wrapper);

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/SalesBookingAPI/CreateSalesBooking';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        SalesBookingAPI.handlePostRequests();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Sales booking creation should succeed');
    }
    
    @isTest
    static void testCreateSalesBookingBodyNull() {

        Test.startTest();
        SalesBookingAPI.ResponseResults response = SalesBookingAPI.createSalesBooking();
        Test.stopTest();

        System.assertEquals(400, response.statusCode, 'Status code should be 400');
        System.assertEquals('Request body is empty', response.message, 'Request body should be empty');
    }


    @isTest
    static void testHandlePostRequest_CreateCustomerUnit() {
        Inventory__c inv = createInventory();
        Operating_Units__c operatingUnit = new Operating_Units__c();
        insert operatingUnit;

        Project__c project = new Project__c(
            Operating_Unit__c = operatingUnit.id
        );
        insert project;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.id);
        insert salesBooking;

        SalesBookingAPI.CustomerUnitWrapper wrapper = new SalesBookingAPI.CustomerUnitWrapper();
        wrapper.salesBookingId = salesBooking.Id;
        wrapper.inventoryId = inv.Id;
        wrapper.customerUnitName = 'Unit A';
        String body = JSON.serialize(wrapper);

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/SalesBookingAPI/CreateCustomerUnit';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        SalesBookingAPI.handlePostRequests();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Customer Unit should be created successfully');
    }
    
    @isTest
    static void testCreateCustomerUnitMissingInventoryId() {

        SalesBookingAPI.CustomerUnitWrapper wrapper = new SalesBookingAPI.CustomerUnitWrapper();
        wrapper.customerUnitName = 'Unit A';
        String body = JSON.serialize(wrapper);

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/SalesBookingAPI/CreateCustomerUnit';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        SalesBookingAPI.handlePostRequests();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Should be Missing required fields: salesBookingId or inventoryId');
    }
    
    @isTest
    static void testCreateCustomerUnitBodyNull() {

        Test.startTest();
        SalesBookingAPI.ResponseResults response = SalesBookingAPI.createCustomerUnit();
        Test.stopTest();

        System.assertEquals(400, response.statusCode, 'Status code should be 400');
        System.assertEquals('Request body is empty', response.message, 'Request body should be empty');
    }

    @isTest
    static void testCreatePaymentForSalesBooking() {
        Operating_Units__c operatingUnit = new Operating_Units__c();
        insert operatingUnit;

        Project__c project = new Project__c(
            Operating_Unit__c = operatingUnit.id
        );
        insert project;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.id);
        insert salesBooking;

        SalesBookingAPI.paymentInfo payInfo = new SalesBookingAPI.paymentInfo();
        payInfo.amount = 10000;
        payInfo.currency_code = 'AED';
        payInfo.payment_option = 'Credit Card';
        payInfo.transaction_id = 'TXN123';
        payInfo.transaction_status = 'SUCCESS';
        payInfo.transaction_timestamp = String.valueOf(Datetime.now());

        SalesBookingAPI.PaymentReceiptWrapper wrapper = new SalesBookingAPI.PaymentReceiptWrapper();
        wrapper.salesbookingId = salesBooking.Id;
        wrapper.paymentInfo = payInfo;
        SalesBookingAPI.AttachmentWrapper att = new SalesBookingAPI.AttachmentWrapper();
        att.base64 = 'ABC123';
        att.fileName = 'receipt.pdf';
        att.documentType = 'Proof of Payment';
        wrapper.PaymentAttachments = new List<SalesBookingAPI.AttachmentWrapper>{ att };
        String body = JSON.serialize(wrapper);

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/SalesBookingAPI/PaymentForSalesBooking';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        SalesBookingAPI.handlePostRequests();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Receipt should be created successfully');
    }
    
    @isTest
    static void testcreatePaymentreceiptForBookingsBodyNull() {

        Operating_Units__c operatingUnit = new Operating_Units__c();
        insert operatingUnit;

        Project__c project = new Project__c(
            Operating_Unit__c = operatingUnit.id
        );
        insert project;
        
        Sales_Booking__c salesBooking = new Sales_Booking__c(Project__c = project.id);
        insert salesBooking;

        SalesBookingAPI.paymentInfo payInfo = new SalesBookingAPI.paymentInfo();
        payInfo.amount = 10000;
        payInfo.currency_code = 'AED';
        payInfo.payment_option = 'Credit Card';
        payInfo.transaction_id = 'TXN123';
        payInfo.transaction_status = 'SUCCESS';
        payInfo.transaction_timestamp = String.valueOf(Datetime.now());

        SalesBookingAPI.PaymentReceiptWrapper wrapper = new SalesBookingAPI.PaymentReceiptWrapper();
        wrapper.paymentInfo = payInfo;
        SalesBookingAPI.AttachmentWrapper att = new SalesBookingAPI.AttachmentWrapper();
        att.base64 = 'ABC123';
        att.fileName = 'receipt.pdf';
        att.documentType = 'Proof of Payment';
        wrapper.PaymentAttachments = new List<SalesBookingAPI.AttachmentWrapper>{ att };
        String body = JSON.serialize(wrapper);

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/SalesBookingAPI/PaymentForSalesBooking';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        SalesBookingAPI.handlePostRequests();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Status code should be 400');
    }

    @isTest
    static void testCreateCompleteSalesBooking() {
        Inventory__c inv = createInventory();
        Payment_Plan__c plan = createPaymentPlan();
        
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;
        
        EOI__c eoi = new EOI__c(Project__c = proj.Id);
        insert eoi;
        
        Discounts__c discount = new Discounts__c(
            Name = 'Test Discount',
            Standard_Discount_Percent__c = 10,
            Additioanl_Discount_Percent__c = 5,
            Bulk_Discount_Percent__c = 2,
            End_Date__c = Date.today().addDays(30)
        );
        insert discount;
        
        Eligible_Discount__c eligibleDiscount = new Eligible_Discount__c(
            Payment_Plan__c = plan.Id,
            Approval_Status__c = 'Approved',
            Discount__c = discount.Id,
            Standard_Discount_Percent__c = 10,
            Additioanl_Discount_Percent__c = 5,
            Bulk_Discount_Percent__c = 2,
            Default__c = true
        );
        insert eligibleDiscount;
        
        Payment_Milestones__c testMilestone1 = new Payment_Milestones__c(
            Milestone_Event__c = 'BOOKING DATE 1',
            Event_Type__c = 'Months',
            Months__c = 1,
            Days__c = 30
            
        );
        Insert testMilestone1;
        
        Payment_Milestones__c testMilestone2 = new Payment_Milestones__c(
            Milestone_Event__c = 'BOOKING DATE',
            Event_Type__c = 'Days',
            Months__c = 0,
            Days__c = 1
            
        );
        upsert testMilestone2;
        
        Payment_Milestones__c testMilestone3 = new Payment_Milestones__c(
            Milestone_Event__c = 'Due On',
            Event_Type__c = 'Days',
            Months__c = 0,
            Days__c = 1
            
        );
        upsert testMilestone3;
        
        Lead l1 = new Lead(
   
            FirstName = 'Future',
                    LastName = 'Lead',
                    Company = 'Future Company ',
                    Email = 'future.lead@example.com',
                    MobilePhone = '55512345',
                    Mobile_Country_Code__c = 'Afghanistan: 93',
            LeadSource = 'Website',
            Is_Web_to_Lead__c = true,
            Inquiry_Status__c = 'New'
        );
        insert l1;
        
        Other_Charges__c testOtherCharge = new Other_Charges__c(
            Project__c = proj.Id,
            Charges_Name__c = 'Administration Fees',
            Rate__c = 4,
            Calculation_Type__c = '% of Basic',
            Default_Flag__c = true,
            Price_Number__c= 5000
            
        );
        
        Other_Charges__c testOtherCharge2 = new Other_Charges__c(
            Project__c = proj.Id,
            Charges_Name__c = 'Registration Fees',
            Rate__c = 4,
            Calculation_Type__c = '% of Basic',
            Default_Flag__c = true,
            Price_Number__c= 5000
            
        );
        insert new List<Other_Charges__c>{testOtherCharge, testOtherCharge2};

        SalesBookingAPI.CompleteSalesBookingWrapper wrapper = new SalesBookingAPI.CompleteSalesBookingWrapper();
        wrapper.projectId = proj.Id;
        wrapper.tokenAmount = '15000';
        wrapper.dealStatus = 'URRF Sent';
        wrapper.modeOfPayment = 'Cash';
        wrapper.salesManagerId = UserInfo.getUserId();
        wrapper.inventoryData = new SalesBookingAPI.InventoryDataWrapper();
        wrapper.inventoryData.inventoryId = inv.Id;
		wrapper.eoiId = eoi.Id;
        wrapper.leadId = l1.Id;
        
        SalesBookingAPI.BuyerWrapper buyer = new SalesBookingAPI.BuyerWrapper();
        buyer.firstName = 'Jane';
        buyer.lastName = 'Doe';
        buyer.buyerType = 'Individual';
        buyer.email = 'jane@test.com';
        buyer.emiratesId = 'TEST1234';
        SalesBookingAPI.DocumentWrapper documents = new SalesBookingAPI.DocumentWrapper();
        documents.documentType = 'pdf';
        documents.documentName = 'Test';
        documents.base64Content = 'Test';
        documents.fileName = 'Test';
        SalesBookingAPI.DocumentWrapper document2 = new SalesBookingAPI.DocumentWrapper();
        document2.documentType = 'Proof of Payment';
        document2.documentName = 'Test';
        document2.base64Content = 'Test';
        document2.fileName = 'Test';
        buyer.documents = new List<SalesBookingAPI.DocumentWrapper>{documents, document2};
        wrapper.documents = new List<SalesBookingAPI.DocumentWrapper>{documents, document2};
        wrapper.primaryBuyers = new List<SalesBookingAPI.BuyerWrapper>{buyer};
            

        SalesBookingAPI.PaymentPlanWrapper paymentPlan = new SalesBookingAPI.PaymentPlanWrapper();
        paymentPlan.paymentPlanId = plan.Id;
        SalesBookingAPI.ScheduledLineItemWrapper lineItem = new SalesBookingAPI.ScheduledLineItemWrapper();
        lineItem.installmentName = 'Down Payment';
        lineItem.percentage = 10;
        lineItem.milestoneId = testMilestone1.Id;
        lineItem.dueType = 'Immediate';
        
        SalesBookingAPI.ScheduledLineItemWrapper lineItem2 = new SalesBookingAPI.ScheduledLineItemWrapper();
        lineItem2.installmentName = 'Down Payment';
        lineItem2.percentage = 10;
        lineItem2.milestoneId = testMilestone2.Id;
        lineItem2.dueType = 'Due On';
        
         SalesBookingAPI.ScheduledLineItemWrapper lineItem3 = new SalesBookingAPI.ScheduledLineItemWrapper();
        lineItem3.installmentName = 'Down Payment';
        lineItem3.percentage = 10;
        lineItem3.milestoneId = testMilestone3.Id;
        lineItem3.dueType = 'Due On';
        
        paymentPlan.lineItems = new List<SalesBookingAPI.ScheduledLineItemWrapper>{ lineItem, lineItem2, lineItem3 };

        wrapper.paymentPlan = paymentPlan;
        
        SalesBookingAPI.PromotionWrapper promo = new SalesBookingAPI.PromotionWrapper();
        promo.promotionId = null;
        promo.isApplied = true;
        wrapper.promotions = new List<SalesBookingAPI.PromotionWrapper>{ promo };
        wrapper.salesExecutiveName = UserInfo.getName();
        wrapper.salesManagerName = UserInfo.getName();
        wrapper.headOfSalesName = UserInfo.getName();

        String body = JSON.serialize(wrapper);

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/SalesBookingAPI/CreateCompleteSalesBooking';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        SalesBookingAPI.handlePostRequests();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Complete Sales Booking should succeed');
    }
    
    @isTest
    static void testCreateCompleteSalesBookingBodyNull() {
        
        Test.startTest();
        SalesBookingAPI.ResponseResults response = SalesBookingAPI.createCompleteSalesBooking();
        Test.stopTest();

        System.assertEquals(400, response.statusCode, 'Status code should be 400');
        System.assertEquals('Request body is empty', response.message, 'Request body should be empty');
    } 

    @isTest
    static void test_createCompleteSalesBooking_InvalidJSON_Exception() {

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/SalesBookingAPI/CreateCompleteSalesBooking';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('{ invalid json ');

        RestContext.request = req;
        RestContext.response = new RestResponse();

        SalesBookingAPI.ResponseResults resp = SalesBookingAPI.handlePostRequests();

        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(400, resp.statusCode);
        System.assert(resp.message.contains('Invalid JSON format'));
    }
    
    @isTest
    static void testCreateSalesBooking_InvalidJSON_Exception() {

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/SalesBookingAPI/CreateSalesBooking';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('{ invalid json ');

        RestContext.request = req;
        RestContext.response = new RestResponse();

        SalesBookingAPI.ResponseResults resp = SalesBookingAPI.handlePostRequests();

        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(400, resp.statusCode);
        System.assert(resp.message.contains('Invalid JSON format'));
    }
    
    @isTest
    static void testCreateCustomerUnit_InvalidJSON_Exception() {

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/SalesBookingAPI/CreateSalesBooking';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('{ invalid json ');

        RestContext.request = req;
        RestContext.response = new RestResponse();

        SalesBookingAPI.ResponseResults resp = SalesBookingAPI.handlePostRequests();

        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(400, resp.statusCode);
        System.assert(resp.message.contains('Invalid JSON format'));
    }
}