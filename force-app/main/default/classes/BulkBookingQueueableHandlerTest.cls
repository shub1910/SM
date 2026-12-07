@isTest
public class BulkBookingQueueableHandlerTest {
    @testSetup
    static void setupTestData() {
        // Create Payment Milestone first
        Payment_Milestones__c testMilestone1 = new Payment_Milestones__c(
            Milestone_Event__c = 'BOOKING DATE',
            Event_Type__c = 'Months',
            Months__c = 1,
            Days__c = 30
        );
        upsert testMilestone1;
	
        Payment_Milestones__c testMilestone2 = new Payment_Milestones__c(
            Milestone_Event__c = 'Immediate',
            Event_Type__c = 'Days',
            Days__c = 0
        );
        upsert testMilestone2;

        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create test data for Lead
        Lead testLead = new Lead(
            FirstName = 'Test',
            LastName = 'Lead',
            Company = 'Test Company',
            MobilePhone = '984752608709485',
            Email = 'Test@lead.com'
        );
        insert testLead;

        EOI__c eoi = new EOI__c(
            Deposit_Amount__c = 1000
        );
        insert eoi;

        Receipt__c receipt2 = new Receipt__c(
            EOI__c = eoi.Id,
            Applied_Amount_Number__c = 0,
            Receipt_Amount_Number__c = 110651,
            Receipt_Date__c = Date.today(),
            OIC_Paas_Id__c = '6589'
        );
        insert receipt2;

        // Create test Project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Anticipated_Completion_Date__c = Date.today().addYears(2)
        );
        insert testProject;

        Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = testProject.Id
        );
        insert building;

        // Create test Inventory
        Inventory__c testInventory = new Inventory__c(
            Project__c = testProject.Id,
            Unit_Name__c = 'Test Unit',
            Unit_Code__c = 'TESTUNIT001',
            Inventory_Status__c = 'Available',
            Unit_Price_Number__c = 1000000,
            Token_Amount_Number__c = 50000,
            No_of_Bedrooms__c = '2',
            Building__c = building.ID,
            Usage_Type__c = 'Residential',
            Topology__c = '1 Bedroom',
            Applicable_Discoount__c = 2
        );
        insert testInventory;

        Agency__c testagency = new Agency__c();
        insert testagency;

        // Create Payment Plan
        Payment_Plan__c testPlan = new Payment_Plan__c(
            Name = 'Test Plan',
            X100_With_ROI__c = true
        );
        insert testPlan;

        // Create Payment Schedules
        List<Payment_Schedule__c> schedules = new List<Payment_Schedule__c>{
            new Payment_Schedule__c(
                Payment_Plan__c = testPlan.Id,
                Milestone_Event__c = '1 Month from Booking Date',
                Installment__c = 'I0001',
                Percent__c = 10,
                Due_Type__c = 'Date Based',
                Payment_Milestone__c = testMilestone1.Id
            ),
            new Payment_Schedule__c(
                Payment_Plan__c = testPlan.Id,
                Milestone_Event__c = 'Immediate',
                Installment__c = 'DP',
                Percent__c = 40,
                Due_Type__c = 'Date Based',
                Payment_Milestone__c = testMilestone2.Id
            )
        };
        insert schedules;

        Booking_Batch__c bb = new Booking_Batch__c();
        insert bb;

        Sales_Booking__c testBooking = new Sales_Booking__c(Account__c = testAccount.Id);
        insert testBooking;

        Customer_Unit__c testUnit = new Customer_Unit__c(
            Sales_Booking__c = testBooking.Id,
            Inventory__c = testInventory.Id
        );
        insert testUnit;

        Selected_Payment_Plan__c testSelectedPlan = new Selected_Payment_Plan__c(
            Payment_Plan__c = testPlan.Id,
            Sales_Booking__c = testBooking.Id,
            Customer_Unit__c = testUnit.id,
            Is_Active__c = true,
            Version__c = 1,
            Plan_With_ROI__c = true
        );
        insert testSelectedPlan;

        ContentVersion cv = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDoc.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true,
            Document_Type__c = 'Proof of Payment'
        );
        insert cv;

        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        ContentDocumentLink cdl = new ContentDocumentLink(
            LinkedEntityId = testLead.Id,
            ContentDocumentId = conDocId,
            ShareType = 'V'
        );
        insert cdl;

        Project__c projFGR = new Project__c(Name = 'Test Project');
        insert projFGR;

        Sales_Booking__c salesBookingFGR = new Sales_Booking__c(Account_Email__c = 'test@gmail.com');
        insert salesBookingFGR;

        Customer_Unit__c customerUnitFGR = new Customer_Unit__c(
            Name = 'Test Customer Unit',
            Project__c = projFGR.Id,
            Sales_Booking__c = salesBookingFGR.Id
        );
        insert customerUnitFGR;

        insert new List<Other_Charges__c>{
            new Other_Charges__c(
                Project__c = projFGR.Id,
                Charges_Name__c = 'Oqood Transaction Fee',
                Calculation_Type__c = 'Amount',
                Price_Number__c = 100
            ),
            new Other_Charges__c(
                Project__c = projFGR.Id,
                Charges_Name__c = 'Administration Fees',
                Calculation_Type__c = 'Amount',
                Price_Number__c = 200
            )
        };

        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Project__c = projFGR.Id,
            Customer_Unit__c = customerUnitFGR.Id,
            Agreement_Start_Date__c = Date.today().addMonths(-6),
            Agreement_End_Date__c = Date.today().addMonths(6),
            Mode_of_Payment__c = 'Cheque',
            Approval_Status__c = 'Under Approval'
        );
        insert fgr;
    }

    @isTest
    static void testFullCoverage() {
        // Retrieve test data
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        Inventory__c testInventory = [SELECT Id, Unit_Code__c, Unit_Name__c, Usage_Type__c, Project__r.Anticipated_Completion_Date__c, 
                                    Topology__c, No_of_Bedrooms__c, Applicable_Discoount__c, Building__c, Project__c, Gross_Area__c,
                                    Token_Amount_Number__c, Unit_Price_Number__c,Furnished__c,Maid_s_Room__c,Unit_Type__c FROM Inventory__c LIMIT 1];
        EOI__c eoiRecord = [SELECT Id FROM EOI__c LIMIT 1];
        Booking_Batch__c bb = [SELECT Id FROM Booking_Batch__c LIMIT 1];
        Payment_Plan__c testPlan = [SELECT Id FROM Payment_Plan__c LIMIT 1];
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id FROM Fixed_Guaranteed_Returns__c LIMIT 1];

        // Prepare inventory wrapper
        InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper invWrapper = 
            new InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper();
        invWrapper.inventory = testInventory;
        invWrapper.newTokenAmount = 45000;
        invWrapper.paymentMode = 'Cash';
        invWrapper.sellingPrice = 1000000;
        invWrapper.isChangedScheduledPPLineItems = true;
        invWrapper.isDiscountApplied = true;
        invWrapper.newjvamount = 50000;
        invWrapper.discountAmount = 200;
        invWrapper.regisFees = 2000;
        invWrapper.selectedPaymentPlan = testPlan.Id;

        // Set up scheduled payment plan line items
        Payment_Milestones__c testMilestone = [SELECT Id FROM Payment_Milestones__c LIMIT 1];
        List<InventoryBookingControllerBulk.scheduledPPLineItems> scheduledItems = new List<InventoryBookingControllerBulk.scheduledPPLineItems>();
        InventoryBookingControllerBulk.scheduledPPLineItems item = new InventoryBookingControllerBulk.scheduledPPLineItems();
        item.SPName = 'Test Installment';
        item.SPPercent = 10;
        item.SPDate = System.today();
        item.DueType = 'Immediate';
        item.SPPayment_Milestone = testMilestone.Id;
        item.percentAmount = 100000; // 10% of 1000000
        scheduledItems.add(item);
        invWrapper.scheduledPPLineItemsData = scheduledItems;

        // Promotions
        invWrapper.promotionList = new List<InventoryBookingControllerBulk.PromotionApplicationsWrapper>();
        InventoryBookingControllerBulk.PromotionApplicationsWrapper promotion = new InventoryBookingControllerBulk.PromotionApplicationsWrapper();
        promotion.isAppliedPromotion = true;
        promotion.promotionId = null; // No need to create a real promotion for this test
        invWrapper.promotionList.add(promotion);

        // Other Charges
        invWrapper.listOfOtherCharges = new List<InventoryBookingControllerBulk.OtherChargesWrapper>();
        InventoryBookingControllerBulk.OtherChargesWrapper otherCharge = new InventoryBookingControllerBulk.OtherChargesWrapper();
        otherCharge.chargesName = 'Test Charge';
        otherCharge.chargesAmount = 500;
        invWrapper.listOfOtherCharges.add(otherCharge);

        List<InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper> inventoryList = 
            new List<InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper>{invWrapper};

        // Prepare token payment details
        InventoryBookingControllerBulk.tokenPaymentDetailsWrapper tokenPaymentDetails = 
            new InventoryBookingControllerBulk.tokenPaymentDetailsWrapper();
        tokenPaymentDetails.eoiReferenceNumber = eoiRecord.Id;

        // Prepare buyers list
        List<CreateBuyersController.BuyerWrapper> listOfBuyers = new List<CreateBuyersController.BuyerWrapper>();
        CreateBuyersController.BuyerWrapper buyer = new CreateBuyersController.BuyerWrapper();
        buyer.buyerName = 'Test Buyer';
        listOfBuyers.add(buyer);

        // Prepare deals split details
        List<InventoryBookingControllerBulk.DealsSplitWrapper> dealSplitDetails = 
            new List<InventoryBookingControllerBulk.DealsSplitWrapper>();
        for (Integer i = 0; i < 3; i++) {
            InventoryBookingControllerBulk.DealsSplitWrapper split = 
                new InventoryBookingControllerBulk.DealsSplitWrapper();
            split.actualManagerId = UserInfo.getUserId();
            split.selectedManagerId = UserInfo.getUserId();
            dealSplitDetails.add(split);
        }

        // Prepare sales executive deals split
        List<InventoryBookingControllerBulk.SalesExecutiveDealsSplit> salesExecutiveDealsSplitData = 
            new List<InventoryBookingControllerBulk.SalesExecutiveDealsSplit>();
        InventoryBookingControllerBulk.SalesExecutiveDealsSplit execSplit = 
            new InventoryBookingControllerBulk.SalesExecutiveDealsSplit();
        execSplit.salesExecutiveId = UserInfo.getUserId();
        salesExecutiveDealsSplitData.add(execSplit);

        // Prepare agency wrapper
        InventoryBookingControllerBulk.agencyWrapper agencyWrapperParam = 
            new InventoryBookingControllerBulk.agencyWrapper();

        Test.startTest();
        BulkBookingQueueableHandler queueableHandler = new BulkBookingQueueableHandler(
            inventoryList, 
            testLead.Id, 
            bb.Id, 
            tokenPaymentDetails, 
            listOfBuyers, 
            dealSplitDetails, 
            salesExecutiveDealsSplitData, 
            50000, 
            null, 
            agencyWrapperParam, 
            false, 
            'Test JV', 
            'Samana', 
            'Full',
            fgr.Id,
            0, 
            10,
            new Map<String, Object> {'dealType' => 'Direct Sale', 'bookingType' => 'Sale'}
        );
        System.enqueueJob(queueableHandler);
        Test.stopTest();
    }

    @isTest
    static void testExceptionHandling() {
        Test.startTest();
        try {
            BulkBookingQueueableHandler queueableHandler = new BulkBookingQueueableHandler(
                null, null, null, null, null, null, null, 0, null, null, false, null, null, null, null, 0, 1, new Map<String, Object>()
            );
            System.enqueueJob(queueableHandler);
        } catch (Exception e) {
            // This is expected to fail and create an exception record
        }
        Test.stopTest();
    }
}