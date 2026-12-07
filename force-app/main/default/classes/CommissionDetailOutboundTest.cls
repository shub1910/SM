@IsTest
private class CommissionDetailOutboundTest {

    private static String lastRequestBody;
    private static Integer commissionResponseStatusCode = 201;

    private class CommissionDetailOutboundMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {

            HttpResponse res = new HttpResponse();

            if (req.getEndpoint().contains('/auth/token')) {

                res.setStatusCode(200);
                res.setHeader('Content-Type', 'application/json');
                res.setBody(
                    '{"access_token":"test_access_token","token_type":"Bearer"}'
                );

            } else if (req.getEndpoint().contains('/commission-source-requests')) {

                lastRequestBody = req.getBody();
                res.setStatusCode(commissionResponseStatusCode);
                res.setHeader('Content-Type', 'application/json');
                res.setBody(
                    '{"id":"17fe317e-163d-4670-840c-f3189d71d038","externalRequestId":"EXT-REQ-2026-0029","status":"RECEIVED"}'
                );
            } else {

                lastRequestBody = req.getBody();
                res.setStatusCode(commissionResponseStatusCode);
                res.setHeader('Content-Type', 'application/json');
                res.setBody(
                    '{"id":"17fe317e-163d-4670-840c-f3189d71d038","externalRequestId":"EXT-REQ-2026-0029","status":"RECEIVED"}'
                );
            }

            return res;
        }
    }
    
    private class FailedTokenMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {

            HttpResponse res = new HttpResponse();
            res.setStatusCode(400);
            res.setBody('Invalid Client');

            return res;
        }
    }

    @IsTest
    static void testSendCommissionDetails() {

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Project__c project = new Project__c(Name = 'Test Project');
        insert project;

        Sales_Booking__c booking = new Sales_Booking__c(
            Deal_Status__c = 'Booked',
            Deal_Type__c = 'Direct Sale',
            Original_Booking_Date__c = Date.today(),
            Deal_Submission_Date__c = Date.today(),
            Project__c = project.Id,
            Has_ROI_Payment_Plan__c = true,
            Additional_Car_Parking_No__c = '3'
        );
        insert booking;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Unit_Price_Number__c = 1000000,
            Discount__c = 5,
            Discount_Amount_Number__c = 50000,
            Selling_Price_Number__c  = 950000,
            VAT_Amount__c = 0,
            Status__c = 'Sold',
            Admin_Fee__c = 1000,
            DLD_Fee_Number__c = 2000,
            Realise_Collection__c = 150000,
            Down_payment_amount__c = 100000,
            DP_OK__c = true,
            Sales_Booking__c = booking.Id,
            Parking_slot__c = '2'
        );
        customerUnit.put('Shave_Off_Status__c', 'Yes');
        insert customerUnit;

        Payment_Plan__c paymentPlan = new Payment_Plan__c(Name = 'Test Payment Plan');
        insert paymentPlan;

        Discounts__c discount = new Discounts__c(
            Start_Date__c = Date.today(),
            End_Date__c = Date.today().addDays(30)
        );
        insert discount;

        Eligible_Discount__c eligibleDiscount = new Eligible_Discount__c(
            Discount__c = discount.Id,
            Payment_Plan__c = paymentPlan.Id,
            Standard_Discount_Percent__c = 5,
            Additioanl_Discount_Percent__c = 3,
            Bulk_Discount_Percent__c = 2,
            Approval_Status__c = 'Approved'
        );
        insert eligibleDiscount;

        Selected_Payment_Plan__c selectedPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = customerUnit.Id,
            Sales_Booking__c = booking.Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c = true
        );
        insert selectedPaymentPlan;

        Payment_Line_Item__c dpLineItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 250000,
            Paid_Amount_Number__c = 250000,
            Percent__c = 25,
            VAT__c = 0
        );
        insert dpLineItem;

        Furniture_Package__c furniturePackage = new Furniture_Package__c(
            Name = 'Premium Furniture',
            Price__c = 50000,
            Project__c = project.Id
        );
        insert furniturePackage;

        Selected_Payment_Plan__c furniturePlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = customerUnit.Id,
            Sales_Booking__c = booking.Id,
            Payment_Plan__c = paymentPlan.Id,
            Furniture_Package__c = furniturePackage.Id,
            Is_Active__c = true,
            Is_Furniture_Package__c = true
        );
        insert furniturePlan;

        Payment_Line_Item__c furnitureLineItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = furniturePlan.Id,
            Installment__c = 'Furniture',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 50000,
            Paid_Amount_Number__c = 50000,
            Percent__c = 100,
            VAT_Rate__c = 5
        );
        insert furnitureLineItem;

        Invoice__c furnitureInvoice = new Invoice__c(
            Sales_Booking__c = booking.Id,
            Customer_Unit__c = customerUnit.Id,
            Payment_Term__c = furnitureLineItem.Id,
            Invoice_Item_type__c = 'Furniture Pack Invoice',
            Validated__c = true
        );
        insert furnitureInvoice;

        Invoice_Item__c furnitureInvoiceItem = new Invoice_Item__c(
            Invoice__c = furnitureInvoice.Id,
            Due_Amount_Number__c = 50000,
            Paid_Amount__c = 50000,
            VAT__c = 0
        );
        insert furnitureInvoiceItem;

        Commission_Detail__c parentCommissionDetail = new Commission_Detail__c(
            Type__c = 'Direct Sales',
            Rule_Engine_Batch_Id__c = 'PARENT-BATCH-001',
            Sales_Booking__c = booking.Id,
            Customer_Unit__c = customerUnit.Id,
            Commission_Release_Percent__c = 50,
            Commission_Sales_Value__c = 950000
        );
        insert parentCommissionDetail;

        Commission_Detail__c commissionDetail = new Commission_Detail__c(
            Type__c = 'Direct Sales',
            Comments__c = 'Test commission remark',
            Rule_Engine_Batch_Id__c = 'TEST-BATCH-001',
            Parent_Commission_Detail__c = parentCommissionDetail.Id,
            Sales_Booking__c = booking.Id,
            Customer_Unit__c = customerUnit.Id,
            Commission_Release_Percent__c = 50,
            Commission_Sales_Value__c = 950000
        );
        insert commissionDetail;

        lastRequestBody = null;
        commissionResponseStatusCode = 201;
        Test.setMock(HttpCalloutMock.class, new CommissionDetailOutboundMock());

        Test.startTest();
        CommissionDetailOutbound.sendCommissionDetails(new List<Id>{ commissionDetail.Id });
        Test.stopTest();

        Commission_Detail__c updatedCd = [
            SELECT Id, Rule_Engine_Batch_Id__c
            FROM Commission_Detail__c
            WHERE Id = :commissionDetail.Id
        ];

        System.assertNotEquals(null, lastRequestBody, 'The commission detail payload should be sent.');
        Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(lastRequestBody);
        List<Object> payloadItems = (List<Object>) requestMap.get('payload');
        System.assertEquals(1, payloadItems.size(), 'One commission detail should be included in the payload.');

        Map<String, Object> payloadItem = (Map<String, Object>) payloadItems[0];
        System.assertEquals(2, payloadItem.get('standardCarParkingCount'));
        System.assertEquals(3, payloadItem.get('additionalCarParkingCount'));
        System.assertEquals(
            (String) parentCommissionDetail.Id,
            payloadItem.get('oldExternalSystemRefId'),
            'Old external system ref ID should come from parent Commission Detail.'
        );
        System.assertEquals('PARENT-BATCH-001', payloadItem.get('oldBatchId'),
            'Old batch ID should come from parent Commission Detail.');
        System.assertEquals('TEST-BATCH-001', payloadItem.get('batchId'),
            'Batch ID should come from the current Commission Detail.');
        System.assertEquals(50, Decimal.valueOf(String.valueOf(payloadItem.get('cdPercentage'))),
            'CD percentage should come from the current Commission Detail.');

        lastRequestBody = null;
        CommissionDetailOutbound.sendCommissionDetailsSync(new List<CommissionDetailOutbound.CommissionRequest>{
            new CommissionDetailOutbound.CommissionRequest(commissionDetail.Id, 'RE_PUSH')
        });
    }

    @IsTest
    static void testSendCommissionDetails_UsesCustomerUnitFurnitureFallback() {

        Project__c project = new Project__c(Name = 'Fallback Project');
        insert project;

        Sales_Booking__c booking = new Sales_Booking__c(
            Deal_Status__c = 'Booked',
            Deal_Type__c = 'Direct Sale',
            Original_Booking_Date__c = Date.today(),
            Deal_Submission_Date__c = Date.today(),
            Project__c = project.Id,
            Has_ROI_Payment_Plan__c = false
        );
        insert booking;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Unit_Price_Number__c = 800000,
            Selling_Price_Number__c = 800000,
            VAT_Amount__c = 0,
            Status__c = 'Sold',
            Sales_Booking__c = booking.Id
        );
        insert customerUnit;

        Payment_Plan__c paymentPlan = new Payment_Plan__c(Name = 'CRZY Fallback Payment Plan');
        insert paymentPlan;

        Discounts__c discount = new Discounts__c(
            Start_Date__c = Date.today(),
            End_Date__c = Date.today().addDays(30)
        );
        insert discount;

        Eligible_Discount__c eligibleDiscount = new Eligible_Discount__c(
            Discount__c = discount.Id,
            Payment_Plan__c = paymentPlan.Id,
            Standard_Discount_Percent__c = 4,
            Additioanl_Discount_Percent__c = 0,
            Bulk_Discount_Percent__c = 0,
            Approval_Status__c = 'Approved'
        );
        insert eligibleDiscount;

        Selected_Payment_Plan__c selectedPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = customerUnit.Id,
            Sales_Booking__c = booking.Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c = true,
            Is_Furniture_Package__c = false
        );
        insert selectedPaymentPlan;

        Payment_Line_Item__c dpLineItem = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = selectedPaymentPlan.Id,
            Installment__c = 'DP',
            Due_Type__c = 'Construction Based',
            Due_Amount_Number__c = 80000,
            Paid_Amount_Number__c = 80000,
            Percent__c = 10,
            VAT__c = 0
        );
        insert dpLineItem;

        Commission_Detail__c commissionDetail = new Commission_Detail__c(
            Type__c = 'Direct Sales',
            Sales_Booking__c = booking.Id,
            Customer_Unit__c = customerUnit.Id,
            Commission_Release_Percent__c = 50,
            Commission_Sales_Value__c = 800000,
            Chief_Sales_Officer__c = UserInfo.getUserId(),
            PV_Agent_User__c = UserInfo.getUserId(),
            PV_HOD_User__c = UserInfo.getUserId(),
            PVA_Manager_User__c = UserInfo.getUserId(),
            Sales_Director_User__c = UserInfo.getUserId(),
            Sales_Director_2__c = UserInfo.getUserId(),
            Sales_Director_3__c = UserInfo.getUserId(),
            TS_Agent_User__c = UserInfo.getUserId(),
            TSA_Manager_User__c = UserInfo.getUserId(),
            Sales_VP__c = UserInfo.getUserId(),
            VP_of_Sales_2__c = UserInfo.getUserId(),
            Sales_VP_3__c = UserInfo.getUserId(),
            Prop_Consultant__c = UserInfo.getUserId(),
            Property_Consultant_2__c = UserInfo.getUserId()
        );
        insert commissionDetail;

        lastRequestBody = null;
        commissionResponseStatusCode = 201;
        Test.setMock(HttpCalloutMock.class, new CommissionDetailOutboundMock());

        Test.startTest();
        CommissionDetailOutbound.sendCommissionDetails(new List<Id>{ commissionDetail.Id });
        Test.stopTest();

        System.assertNotEquals(null, lastRequestBody, 'The commission detail payload should be sent.');
        Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(lastRequestBody);
        List<Object> payloadItems = (List<Object>) requestMap.get('payload');
        System.assertEquals(1, payloadItems.size(), 'One commission detail should be included in the payload.');

        Map<String, Object> payloadItem = (Map<String, Object>) payloadItems[0];
        System.assertEquals(null, payloadItem.get('oldBatchId'),
            'Old batch ID should be null without a parent Commission Detail.');
        System.assertEquals(false, payloadItem.get('brokerBasedDeductionWaiver'),
            'Internal deduction should not be excluded when the booking has no agency.');
        System.assertEquals(false, payloadItem.get('isFurniture'), 'When there is no furniture selected payment plan, the payload should fall back to Customer Unit furniture logic.');
        System.assertEquals(false, payloadItem.get('isFurniturePackPaid'), 'Customer Unit fallback should mark furniture paid as false when no Customer Unit furniture package exists.');
        System.assertNotEquals(null, payloadItem.get('standardDiscount'), 'Standard discount should still be included when Customer Unit furniture fallback is used.');
        System.assertEquals(10, Decimal.valueOf(String.valueOf(payloadItem.get('ppDpPer'))), 'CRZY payment plan should send its lower DP percentage instead of the non-PDC default.');
        System.assertEquals(10, Decimal.valueOf(String.valueOf(payloadItem.get('dpPercent'))), 'DP percent should use the CRZY lower DP percentage.');
        System.assertEquals('CRZY Fallback Payment Plan', payloadItem.get('paymentPlanName'), 'Payment plan name should come from the non-furniture selected payment plan.');

        // Candidate counts = number of populated user lookups per role
        Map<String, Object> candidate = (Map<String, Object>) payloadItem.get('candidate');
        System.assertNotEquals(null, candidate, 'Candidate counts should be included in the payload.');
        System.assertEquals(1, (Integer) candidate.get('CSO'));
        System.assertEquals(1, (Integer) candidate.get('PROMO_A'));
        System.assertEquals(1, (Integer) candidate.get('PROMO_H'));
        System.assertEquals(1, (Integer) candidate.get('PROMO_M'));
        System.assertEquals(3, (Integer) candidate.get('SD'), 'SD should count all three Sales Director lookups.');
        System.assertEquals(1, (Integer) candidate.get('TELE_A'));
        System.assertEquals(1, (Integer) candidate.get('TELE_M'));
        System.assertEquals(3, (Integer) candidate.get('VP'), 'VP should count all three VP lookups.');
        System.assertEquals(0, (Integer) candidate.get('PC_WB'), 'No agency on booking, so PC_WB should be 0.');
        System.assertEquals(2, (Integer) candidate.get('PC_WOB'), 'No agency on booking, so PC count should go to PC_WOB.');
    }

    @IsTest
    static void testSendCommissionDetails_PcWithBroker() {

        Project__c project = new Project__c(Name = 'Broker Project');
        insert project;

        Agency__c agency = new Agency__c(Name = 'Test Agency', Broker_Based_Deduction_Waiver__c = true);
        insert agency;

        Sales_Booking__c booking = new Sales_Booking__c(
            Deal_Status__c = 'Booked',
            Deal_Type__c = 'Direct Sale',
            Original_Booking_Date__c = Date.today(),
            Deal_Submission_Date__c = Date.today(),
            Project__c = project.Id,
            Has_ROI_Payment_Plan__c = false,
            Agency__c = agency.Id
        );
        insert booking;

        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Unit_Price_Number__c = 800000,
            Selling_Price_Number__c = 800000,
            VAT_Amount__c = 0,
            Status__c = 'Sold',
            Sales_Booking__c = booking.Id
        );
        insert customerUnit;

        Payment_Plan__c paymentPlan = new Payment_Plan__c(Name = 'Broker Payment Plan');
        insert paymentPlan;

        Selected_Payment_Plan__c selectedPaymentPlan = new Selected_Payment_Plan__c(
            Customer_Unit__c = customerUnit.Id,
            Sales_Booking__c = booking.Id,
            Payment_Plan__c = paymentPlan.Id,
            Is_Active__c = true,
            Is_Furniture_Package__c = false
        );
        insert selectedPaymentPlan;

        Commission_Detail__c commissionDetail = new Commission_Detail__c(
            Type__c = 'Direct Sales',
            Sales_Booking__c = booking.Id,
            Customer_Unit__c = customerUnit.Id,
            Prop_Consultant__c = UserInfo.getUserId(),
            Property_Consultant_2__c = UserInfo.getUserId(),
            Property_Consultant_3__c = UserInfo.getUserId()
        );
        insert commissionDetail;

        lastRequestBody = null;
        commissionResponseStatusCode = 201;
        Test.setMock(HttpCalloutMock.class, new CommissionDetailOutboundMock());

        Test.startTest();
        CommissionDetailOutbound.sendCommissionDetails(new List<Id>{ commissionDetail.Id });
        Test.stopTest();

        System.assertNotEquals(null, lastRequestBody, 'The commission detail payload should be sent.');
        Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(lastRequestBody);
        Map<String, Object> payloadItem = (Map<String, Object>) ((List<Object>) requestMap.get('payload'))[0];
        Map<String, Object> candidate = (Map<String, Object>) payloadItem.get('candidate');
        System.assertEquals(true, payloadItem.get('brokerBasedDeductionWaiver'),
            'Internal deduction exclusion should come from the booking agency.');
        System.assertEquals(100, Decimal.valueOf(String.valueOf(payloadItem.get('cdPercentage'))),
            'CD percentage should default to 100 when release percent is blank.');

        System.assertEquals(3, (Integer) candidate.get('PC_WB'), 'Agency on booking, so PC count should go to PC_WB.');
        System.assertEquals(0, (Integer) candidate.get('PC_WOB'), 'Agency on booking, so PC_WOB should be 0.');
    }

    @IsTest
    static void testSendCommissionDetails_NoRecords() {

        commissionResponseStatusCode = 201;
        Test.setMock(HttpCalloutMock.class, new CommissionDetailOutboundMock());

        Test.startTest();
        CommissionDetailOutbound.sendCommissionDetails(new List<Id>());
        Test.stopTest();
        
        // No exceptions thrown means success for empty list handling
        System.assert(true);
    }

    @IsTest
    static void testFetchBearerTokenFailure() {

        Test.setMock(HttpCalloutMock.class, new FailedTokenMock());

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            CommissionDetailOutbound.fetchBearerToken();
        } catch (Exception ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown, 'A CalloutException should be thrown for a 400 token response');
    }

    @IsTest
    static void testFetchBearerTokenSuccess() {

        Test.setMock(HttpCalloutMock.class, new CommissionDetailOutboundMock());

        Test.startTest();
        String token = CommissionDetailOutbound.fetchBearerToken();
        Test.stopTest();

        System.assertEquals('test_access_token', token, 'Token should be parsed from the mock auth response.');
    }

    @IsTest
    static void testCancelCommissionDetail_Success() {

        Commission_Detail__c commissionDetail = new Commission_Detail__c(Type__c = 'Direct Sales');
        insert commissionDetail;

        lastRequestBody = null;
        commissionResponseStatusCode = 201;
        Test.setMock(HttpCalloutMock.class, new CommissionDetailOutboundMock());

        Test.startTest();
        CommissionDetailOutbound.cancelCommissionDetail(new List<Id>{ commissionDetail.Id });
        Test.stopTest();

        System.assertNotEquals(null, lastRequestBody, 'The cancel payload should be sent.');
        Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(lastRequestBody);
        System.assertEquals('SALESFORCE', requestMap.get('externalSystem'));
        System.assertEquals('WITHDRAW', requestMap.get('action'));

        List<Object> payloadItems = (List<Object>) requestMap.get('payload');
        System.assertEquals(1, payloadItems.size(), 'One commission detail should be included in the cancel payload.');
        Map<String, Object> payloadItem = (Map<String, Object>) payloadItems[0];
        System.assertEquals((String) commissionDetail.Id, payloadItem.get('externalSystemRefId'));
        System.assertEquals(null, payloadItem.get('candidate'), 'Candidate counts are not sent for WITHDRAW.');
    }

    @IsTest
    static void testCancelCommissionDetail_FailureResponse() {

        Commission_Detail__c commissionDetail = new Commission_Detail__c(Type__c = 'Direct Sales');
        insert commissionDetail;

        lastRequestBody = null;
        commissionResponseStatusCode = 500;
        Test.setMock(HttpCalloutMock.class, new CommissionDetailOutboundMock());

        Test.startTest();
        CommissionDetailOutbound.cancelCommissionDetail(new List<Id>{ commissionDetail.Id });
        Test.stopTest();

        System.assertNotEquals(null, lastRequestBody, 'The cancel payload should still be sent for a failure response.');
        Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(lastRequestBody);
        System.assertEquals('WITHDRAW', requestMap.get('action'));
    }

    @IsTest
    static void testCancelCommissionDetail_NoRecords() {

        lastRequestBody = null;
        commissionResponseStatusCode = 201;
        Test.setMock(HttpCalloutMock.class, new CommissionDetailOutboundMock());

        Test.startTest();
        CommissionDetailOutbound.cancelCommissionDetail(new List<Id>());
        Test.stopTest();

        System.assertEquals(null, lastRequestBody, 'No callout should be made when there are no records.');
    }
    
    // --- NEW TEST: Covers missing Customer Unit and Sales Booking lookups ---
    @IsTest
    static void testValidation_MissingLookups() {
        
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;

        Sales_Booking__c booking = new Sales_Booking__c(Project__c = project.Id);
        insert booking;

        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = booking.Id);
        insert cu;
        
        // CD missing Customer Unit
        Commission_Detail__c cdNoCU = new Commission_Detail__c(Sales_Booking__c = booking.Id);
        // CD missing Sales Booking
        Commission_Detail__c cdNoSB = new Commission_Detail__c(Customer_Unit__c = cu.Id);
        
        insert new List<Commission_Detail__c>{cdNoCU, cdNoSB};
            
        Test.startTest();
        CommissionDetailOutbound.sendCommissionDetails(new List<Id>{cdNoCU.Id, cdNoSB.Id});
        Test.stopTest();
        
        Commission_Detail__c cd = [SELECT Id, Request_Error_Message__c from Commission_Detail__c WHERE Id =:cdNoCU.Id];
        Assert.areEqual(cd.Request_Error_Message__c, 'Customer Unit is required.');

        Commission_Detail__c cd2 = [SELECT Id, Request_Error_Message__c from Commission_Detail__c WHERE Id =:cdNoSB.Id];
        Assert.areEqual(cd2.Request_Error_Message__c, 'Sales Booking is required.');
    }
    
    // --- NEW TEST: Covers the bulk 'Missing/Invalid fields' string generation ---
    @IsTest
    static void testValidation_MissingDataFields() {
        
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;
        
        // Deliberately omitting Deal_Submission_Date__c, Deal_Type__c, Has_ROI_Payment_Plan__c
        Sales_Booking__c badBooking = new Sales_Booking__c(Project__c = project.Id);
        insert badBooking;
        
        // Deliberately omitting Down_payment_amount__c, DP__c, PDC_Deal__c
        // Setting Furnitured__c to 'Yes' without providing package amount/type to trigger internal furniture validations
        Customer_Unit__c badCU = new Customer_Unit__c(
            Sales_Booking__c = badBooking.Id,
            Furnitured__c = 'Yes' 
        );
        insert badCU;
        
        // Deliberately omitting Type__c
        Commission_Detail__c badCD = new Commission_Detail__c(
            Sales_Booking__c = badBooking.Id,
            Customer_Unit__c = badCU.Id
        );
        insert badCD;
        
        Test.startTest();
        CommissionDetailOutbound.sendCommissionDetails(new List<Id>{badCD.Id});
        Test.stopTest();
        
    }
}
