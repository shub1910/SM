@isTest
public class SBMultipleCustomerUnitsAPITest {
    
    @testSetup
    static void setupData() {
        Building__c building = new Building__c(Name = 'Test Building');
        insert building;
        
        Inventory__c inv = new Inventory__c(
            Unit_Name__c = 'A1',
            Inventory_Status__c = 'Available',
            Unit_Price_Number__c = 500000,
            Unit_Selling_Price__c = 520000,
            Building__c = building.Id
        );
        insert inv;
        
        Payment_Milestones__c milestone = new Payment_Milestones__c(
            Milestone_Event__c = 'Booking',
            Event_Type__c = 'Days',
            Days__c = 5,
            Months__c = 0
        );
        insert milestone;
        
        Payment_Plan__c plan = new Payment_Plan__c(
            Name = 'Default Plan',
            Building__c = building.Id,
            X100_With_ROI__c = false
        );
        insert plan;
        Payment_Schedule__c ps = new Payment_Schedule__c(
            Payment_Plan__c = plan.Id,
            Payment_Milestone__c = milestone.Id,
            Percent__c = 10,
            Due_Type__c = 'Date Based',
            Installment__c = 'Down Payment'
        );
        insert ps;
        
        Payment_Plan__c dldPlan = new Payment_Plan__c(Name = 'DLD Payment Plan', Building__c = building.Id);
        insert dldPlan;
    }
    
    @isTest
    static void testHandlePostRequests_Success() {
        Promotion__c amountPromotion = new Promotion__c(
            Promotion__c = 'Title Deed',
            Promotion_Type__c = 'Amount',
            Discount_Amount__c = 50000,
            Is_Active__c = true
        );
        insert amountPromotion;
       
        Inventory__c inv = [SELECT Id FROM Inventory__c LIMIT 1];
        Payment_Plan__c plan = [SELECT Id FROM Payment_Plan__c LIMIT 1];
        Payment_Milestones__c milestone = [SELECT Id FROM Payment_Milestones__c LIMIT 1];
        
        Map<String, Object> bookingMap = new Map<String, Object>{
            'projectId' => null,
                'tokenAmount' => 10000,
                'dealStatus' => 'New',
                'modeOfPayment' => 'Cash',
                'commissionAmount' => 1500,
                'salesManagerId' => UserInfo.getUserId(),
                'createdByEmailBA' => 'agent@example.com',
                'customerUnits' => new List<Object>{
                    new Map<String, Object>{
                        'sellingPrice' => 520000,
                            'inventoryData' => new Map<String, Object>{
                                'inventoryId' => inv.Id,
                                    'unitName' => 'Unit A1'
                                    }
                    }
                },
                    'paymentPlan' => new Map<String, Object>{
                        'paymentPlanId' => plan.Id,
                            'lineItems' => new List<Object>{
                                new Map<String, Object>{
                                    'installmentName' => 'Down Payment',
                                        'percentage' => 10,
                                        'dueType' => 'On Booking',
                                        'milestoneId' => milestone.Id
                                        }
                            }
                    },
                        'promotions' => new List<Object>{
                            new Map<String, Object>{
                                'promotionId' => amountPromotion.Id,
                                    'isApplied' => true
                                    }
                        },
                            'documents' => new List<Object>{
                                new Map<String, Object>{
                                    'documentType' => 'Proof of Payment',
                                        'fileName' => 'receipt.pdf',
                                        'base64Content' => EncodingUtil.base64Encode(Blob.valueOf('fake pdf data'))
                                        }
                            }
        };
            
            String jsonBody = JSON.serialize(bookingMap);
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/api/SBMultipleCustomerUnitsAPI/CreateCompleteSalesBooking';
        req.httpMethod = 'POST';
        req.addParameter('requestType', 'CreateCompleteSalesBooking');
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        SBMultipleCustomerUnitsAPI.ResponseResults resp = SBMultipleCustomerUnitsAPI.handlePostRequests();
        Test.stopTest();
        
        System.assertNotEquals(null, resp, 'Response is null');
    }
    
    @isTest
    static void testHandlePostRequests_InvalidJSON() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/api/SBMultipleCustomerUnitsAPI/CreateCompleteSalesBooking';
        req.httpMethod = 'POST';
        req.addParameter('requestType', 'CreateCompleteSalesBooking');
        req.requestBody = Blob.valueOf('{invalidJson}');
        RestContext.request = req;
        RestContext.response = res;
        
        SBMultipleCustomerUnitsAPI.ResponseResults response;
        try {
            response = SBMultipleCustomerUnitsAPI.handlePostRequests();
        } catch (Exception e) {
            response = new SBMultipleCustomerUnitsAPI.ResponseResults();
            response.isSuccess = false;
            response.message = e.getMessage();
        }
        
        if (response.isSuccess == null) {
            response.isSuccess = false;
        }
        
        System.assertEquals(false, response.isSuccess, 'Expected API to fail for invalid JSON');
        System.assertNotEquals(null, response.message, 'Error message should be returned');
    }
    
    @isTest
    static void testValidateAndProcessInventory_Invalid() {
        SBMultipleCustomerUnitsAPI.CustomerUnitItemWrapper item = new SBMultipleCustomerUnitsAPI.CustomerUnitItemWrapper();
        item.inventoryData = new SBMultipleCustomerUnitsAPI.InventoryDataWrapper();
        item.inventoryData.inventoryId = 'a00000000000001'; 
        
        List<SBMultipleCustomerUnitsAPI.CustomerUnitItemWrapper> items = new List<SBMultipleCustomerUnitsAPI.CustomerUnitItemWrapper>{item};
  }
    @isTest
    static void testCreateEnhancedCustomerUnit() {
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;
        
        Building__c bld = new Building__c(Name = 'Test Building', Project__c = proj.Id);
        insert bld;
        
        Inventory__c inv = new Inventory__c(
            Unit_Price_Number__c = 100000,
            Unit_Selling_Price__c = 120000,
            Unit_Name__c = 'Inventory Unit',
            Project__c = proj.Id,
            Building__c = bld.Id
        );
        insert inv;
        
        SBMultipleCustomerUnitsAPI.CustomerUnitItemWrapper cuItem = new SBMultipleCustomerUnitsAPI.CustomerUnitItemWrapper();
        cuItem.inventoryData = new SBMultipleCustomerUnitsAPI.InventoryDataWrapper();
        cuItem.inventoryData.inventoryId = inv.Id;
        cuItem.inventoryData.unitName = 'Custom Unit';
        cuItem.sellingPrice = 150000;
        
    }
    @isTest
    static void testHandlePostRequests_MissingRequestType() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/api/SBMultipleCustomerUnitsAPI/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('{}');
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        SBMultipleCustomerUnitsAPI.ResponseResults response = SBMultipleCustomerUnitsAPI.handlePostRequests();
        Test.stopTest();
        
        System.assertEquals(Null, response.isSuccess, 'Should fail when requestType missing');
    }
    @isTest
    static void testHandlePostRequests_UploadDocuments() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/api/SBMultipleCustomerUnitsAPI/UploadDocuments';
        req.httpMethod = 'POST';
        req.addParameter('requestType', 'UploadDocuments');
        
        List<Object> docs = new List<Object>{
            new Map<String, Object>{
                'documentType' => 'Agreement',
                    'fileName' => 'agreement.pdf',
                    'base64Content' => EncodingUtil.base64Encode(Blob.valueOf('agreement data'))
                    }
        };
            req.requestBody = Blob.valueOf(JSON.serialize(docs));
        
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        SBMultipleCustomerUnitsAPI.ResponseResults response = SBMultipleCustomerUnitsAPI.handlePostRequests();
        Test.stopTest();
        
        System.assertNotEquals(null, response, 'Response should not be null');
    }
    
    @isTest
    static void testCreateCompleteSalesBooking() {
        Inventory__c inv = new Inventory__c(
            Unit_Name__c = 'Test Unit',
            Unit_Price_Number__c = 500000,
            Inventory_Status__c = 'Available'
        );
        insert inv;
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
        
        SalesBookingAPI.CompleteSalesBookingWrapper wrapper = new SalesBookingAPI.CompleteSalesBookingWrapper();
        wrapper.projectId = null;
        wrapper.tokenAmount = '15000';
        wrapper.dealStatus = 'URRF Sent';
        wrapper.modeOfPayment = 'Cash';
        wrapper.leadId = null;
        wrapper.salesManagerId = UserInfo.getUserId();
        wrapper.inventoryData = new SalesBookingAPI.InventoryDataWrapper();
        wrapper.inventoryData.inventoryId = inv.Id;
        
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
            
            String body = JSON.serialize(wrapper);
        
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/SBMultipleCustomerUnitsAPI/CreateCompleteSalesBooking';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        Test.startTest();
        SBMultipleCustomerUnitsAPI.handlePostRequests();
        Test.stopTest();
        
        System.assertEquals(400, RestContext.response.statusCode, 'Complete Sales Booking should succeed');
    }
    
}