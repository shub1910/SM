@isTest
public class InventoryBookingControllerBulkTest {
	@TestSetup
    static void setupTestData() {
       // Create admin user for test run
    Profile adminProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
    User adminUser = new User(
        LastName = 'Admin',
        Email = 'admin@testorg.com',
        Username = 'admin@testorg.com' + System.currentTimeMillis(),
        CompanyName = 'TEST',
        Title = 'title',
        Alias = 'alias',
        TimeZoneSidKey = 'America/Los_Angeles',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US',
        LocaleSidKey = 'en_US', 
        ProfileId = adminProfile.Id
    );
    insert adminUser;
		Sales_Booking__c booking = new Sales_Booking__c();
        insert booking;
        
        // Create test Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Name = 'Test Unit',
            Sales_Booking__c = booking.Id
        );
        insert customerUnit;
        
        Account testAccount = new Account(
            Name = 'Test Account'
        );
        insert testAccount;
        
        // Create a ContentVersion (file)
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDoc.pdf',
            VersionData = Blob.valueOf('Test Content'),
            IsMajorVersion = true
        );
        insert contentVersion;
        List<Trade_in__c> tradeIns = new List<Trade_in__c>{
            new Trade_in__c(
                Deposit_Amount__c = 5000
            ),
            new Trade_in__c(
                Deposit_Amount__c = null
            )
        };
        insert tradeIns;
    System.runAs(adminUser) {
        // Create test user
        Profile p = [SELECT Id FROM Profile WHERE Name LIKE: '%Sales Admin%' LIMIT 1];
        
        User u = new User(
            LastName = 'Test',
            Email = 'test@test.com',
            Username = 'test@test.com' + System.currentTimeMillis(),
            CompanyName = 'TEST',
            Title = 'title',
            Alias = 'alias',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            IsActive = true
        );
        insert u;
        
        // Create test project
        Project__c testProject = new Project__c(
            Name = 'Test Project',
            Active_Property__c = true,
            Country__c = 'United Arab Emirates',
            Project_City__c = 'Dubai'
        );
        insert testProject;
        
        // Create test building
        Building__c testBuilding = new Building__c(
            Name = 'Test Building',
            Project__c = testProject.Id,
            Building_Code__c = 'TB01'
        );
        insert testBuilding;
        
        // Create test floor
        Floor__c testFloor = new Floor__c(
            Name = 'Test Floor',
            Building__c = testBuilding.Id,
            Floor_Code__c = 'FLR87'
        );
        insert testFloor;
        
        // Create test Lead
        Lead testLead = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            Status = 'Open',
            MobilePhone = '45698217',
            Email = 'test@outlook.com'
        );
        insert testLead;
        
        // Create test Inventory
        Inventory__c testInventory = new Inventory__c(
            Unit_Name__c = 'Unit-001',
            Inventory_Status__c = 'Available',
            Head_of_Sales_Discount__c = 10,
            Sales_Executive_Discount__c = 5,
            Sales_Manager_Discount__c = 7,
            Applicable_Discoount__c = 3,
            Is_Under_Approval__c = FALSE,
            Unit_Price_Number__c = 3,
            Project__c = testProject.id,
            Building__c = testBuilding.Id
        );
        insert testInventory;
        
        List<EOI__c> eoi = TestDataFactoryClass.createEOIs(1, true, testProject.Id, null);
  /*      // Create test EOI
        EOI__c testEOI = new EOI__c(
            Lead__c = testLead.Id,
            First_Name__c = 'Test1',
            Last_Name__c  = 'test2',
            Deposit_Amount__c = 5000,
            Country_Code__c = 'Afghanistan: 93',
            Mobile__c = '25874631',
            Status__c = 'EOI Received',
            Mode_of_Payment__c = 'Cash',
            Buyer_Type__c = 'Company',
            Email_Address__c = 'test12@gmail.com'
        );
        insert testEOI;*/
        
        // Create test payment plan
        Payment_Plan__c testPaymentPlan = new Payment_Plan__c(
            Name = 'Test Payment Plan',
            Building__c = testBuilding.Id,
            Project__c = testProject.Id,
            Status__c = 'Active',
            Default_Plan__c = true,
            Active__c = true,
            End_Date__c = Date.today().addDays(30)
        );
        insert testPaymentPlan;
        
        // Create test other charges
        Other_Charges__c testOtherCharges = new Other_Charges__c(
            Project__c = testProject.Id,
            Price_Number__c = 5000,
            Rate__c = 5,
            Calculation_Type__c = '% of Basic',
            Charges_Name__c = 'Registration Fees',
            Default_Flag__c = true,
            Charges_for_CRM__c = false
        );
        insert testOtherCharges;
        
        // Create test transaction type
        Transaction_Type__c testTransType = new Transaction_Type__c(
            Project__c = testProject.Id,
            Usage_Type__c = 'Residential',
            VAT_Rate__c = 5,
            Memo_Line_Name__c = 'Registration Fees',
            Billing_Line__c = 'Installment'
        );
        insert testTransType;
        
        List<Payment_Milestones__c> milestones = new List<Payment_Milestones__c>();
        
        Payment_Milestones__c monthBasedMilestone = new Payment_Milestones__c(
            Milestone_Event__c = 'Month Based',
            Event_Type__c = 'Months',
            Months__c = 1,
            Active__c = true,
            Days__c = 30
        );
        
        Payment_Milestones__c dayBasedMilestone = new Payment_Milestones__c(
            Milestone_Event__c = 'Day Based',
            Event_Type__c = 'Months',
            Months__c = 1,
            Active__c = true,
            Days__c = 30
        );
        
        Payment_Milestones__c dueOnMilestone = new Payment_Milestones__c(
            Milestone_Event__c = 'Due On',
            Event_Type__c = 'Months',
            Months__c = 1,
            Active__c = true,
            Days__c = 30
        );
        
        Payment_Milestones__c immediateMilestone = new Payment_Milestones__c(
            Milestone_Event__c = 'Immediate',
            Event_Type__c = 'Months',
            Months__c = 1,
            Active__c = true,
            Days__c = 30
        );
        
        milestones.add(monthBasedMilestone);
        milestones.add(dayBasedMilestone);
        milestones.add(dueOnMilestone);
        milestones.add(immediateMilestone);
        insert milestones;
        
        // Create Payment Schedules
        List<Payment_Schedule__c> schedules = new List<Payment_Schedule__c>();
        
        // Month based schedule
        Payment_Schedule__c monthSchedule = new Payment_Schedule__c(
            Payment_Plan__c = testPaymentPlan.Id,
            Payment_Milestone__c = monthBasedMilestone.Id,
            Due_Type__c = 'Date Based',
            Percent__c = 25,
            Installment__c = 'DP'
        );
        
        // Day based schedule
        Payment_Schedule__c daySchedule = new Payment_Schedule__c(
            Payment_Plan__c = testPaymentPlan.Id,
            Payment_Milestone__c = dayBasedMilestone.Id,
            Due_Type__c = 'Date Based',
            Percent__c = 25,
            Installment__c = 'DP'
        );
        
        // Due On schedule
        Payment_Schedule__c dueOnSchedule = new Payment_Schedule__c(
            Payment_Plan__c = testPaymentPlan.Id,
            Payment_Milestone__c = dueOnMilestone.Id,
            Due_Type__c = 'Date Based',
            Date__c = System.today(),
            Percent__c = 25,
            Installment__c = 'DP'
        );
        
        // Immediate schedule
        Payment_Schedule__c immediateSchedule = new Payment_Schedule__c(
            Payment_Plan__c = testPaymentPlan.Id,
            Payment_Milestone__c = immediateMilestone.Id,
            Due_Type__c = 'Date Based',
            Percent__c = 25,
            Installment__c = 'DP'
        );
        
        schedules.add(monthSchedule);
        schedules.add(daySchedule);
        schedules.add(dueOnSchedule);
        schedules.add(immediateSchedule);
        insert schedules;
        
        List<Promotion__c> promotions = new List<Promotion__c>();
        
        // Percentage based promotion
        Promotion__c percentagePromotion = new Promotion__c(
            Promotion__c = 'Title Deed',
            Promotion_Type__c = 'Percentage',
            Discount__c = 10,
            Is_Active__c = true
        );
        promotions.add(percentagePromotion);
        
        // Amount based promotion
        Promotion__c amountPromotion = new Promotion__c(
            Promotion__c = 'Title Deed',
            Promotion_Type__c = 'Amount',
            Discount_Amount__c = 50000,
            Is_Active__c = true
        );
        promotions.add(amountPromotion);
        insert promotions;
        
        // Create Promotion Applications
        List<Promotion_Application__c> promApplications = new List<Promotion_Application__c>();
        for(Promotion__c prom : promotions) {
            Promotion_Application__c app = new Promotion_Application__c(
                Project__c = testProject.Id,
                Building__c = testBuilding.Id,
                Inventory__c = testInventory.Id,
                Promotion__c = prom.Id,
                Status__c = 'Active'
            );
            promApplications.add(app);
        }
        insert promApplications;
    }
        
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
    static void testGetSalesOfferFileLink() {
        Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
        
        // Create test content document
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Sales Document';
        cv.PathOnClient = 'test.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        insert cv;
        
        // Get content document Id
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        // Create content document link
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = conDocId;
        cdl.LinkedEntityId = testProject.Id;
        cdl.ShareType = 'V';
        insert cdl;
        
        Test.startTest();
        Id resultId = InventoryBookingControllerBulk.getSalesOfferFileLink(testProject.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, resultId);
    }
    
    @isTest
    static void testGetProfileAndAllowedProfiles() {
        Test.startTest();
        Map<String, String> result = InventoryBookingControllerBulk.getProfileAndAllowedProfiles();
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assert(result.containsKey('userProfile'));
        System.assert(result.containsKey('allowedProfiles'));
    }
    
    @isTest
    static void testGetInventoryData() {
        Project__c pro = [SELECT Id FROM Project__c LIMIT 1];
        Test.startTest();
        List<Project__c> projects = InventoryBookingControllerBulk.getInventoryData();
        Test.stopTest();
        
    }
    
    @isTest
    static void testGetSalesAdmin() {
        Test.startTest();
        String result = InventoryBookingControllerBulk.getSalesAdmin();
        Test.stopTest();
        
    //    System.assertEquals('Sales Admin', result);
    }
    
    @isTest
    static void testGetBuildingRecords() {
        Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        Test.startTest();
        List<Building__c> buildings = InventoryBookingControllerBulk.getBuildingRecords(testProject.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, buildings);
    }
     @isTest
    static void testGetBuildingRecords1() {
        Project__c testProject = [SELECT Id FROM Project__c LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        inventory.Inventory_Status__c='Available';
        inventory.Is_Under_Approval__c=false;
        Update inventory;
        
        Test.startTest();
        List<Building__c> buildings = InventoryBookingControllerBulk.getBuildingRecords(testProject.Id);
        Test.stopTest();
        
       // System.assertNotEquals(null, buildings);
    }
    
    @isTest
    static void testGetPicklistValuesDynamically() {
        Test.startTest();
        List<String> picklistValues = InventoryBookingControllerBulk.getPicklistValuesDynamically('Unit_Type__c');
        Test.stopTest();
        
        System.assertNotEquals(null, picklistValues);
    }
    
    @isTest
    static void testGetPaymentPlan() {
        Building__c testBuilding = [SELECT Id, Project__c FROM Building__c LIMIT 1];
        
        Test.startTest();
        List<Payment_Plan__c> plans = InventoryBookingControllerBulk.getPaymentPlan(testBuilding.Id, testBuilding.Project__c);
        Test.stopTest();
        
        System.assertNotEquals(null, plans);
    }
    
    @isTest
    static void testUploadDocumentToRecord() {
        Inventory__c testInventory = [SELECT Id FROM Inventory__c LIMIT 1];
        
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Test Document';
        cv.PathOnClient = 'test.pdf';
        cv.VersionData = Blob.valueOf('Test Content');
        insert cv;
        
        Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
        
        Test.startTest();
        InventoryBookingControllerBulk.uploadDocumentToRecord(conDocId, testInventory.Id);
        Test.stopTest();
        
        List<ContentDocumentLink> links = [SELECT Id FROM ContentDocumentLink WHERE LinkedEntityId = :testInventory.Id];
        System.assertEquals(1, links.size());
    }
    
    @isTest
    static void testGetSelectedInventory() {
        Inventory__c testInventory = [SELECT Unit_Code__c FROM Inventory__c LIMIT 1];
        
        Test.startTest();
        List<Inventory__c> result = InventoryBookingControllerBulk.getSelectedInventory(testInventory.Unit_Code__c);
        Test.stopTest();
        
    //    System.assertNotEquals(null, result);
     //   System.assertEquals(1, result.size());
    }
    
    @isTest
    static void testGetFilteredUnits() {
        Building__c testBuilding = [SELECT Id FROM Building__c LIMIT 1];
        
        InventoryBookingControllerBulk.InventoryFilterWrapper filterWrapper = new InventoryBookingControllerBulk.InventoryFilterWrapper();
        filterWrapper.building = testBuilding.Id;
        filterWrapper.bedroom = 'All';
        filterWrapper.unitType = 'none';
        filterWrapper.classification = 'none';
        filterWrapper.startUnitArea = 0;
        filterWrapper.endUnitArea = 0;
        filterWrapper.startPrice = 0;
        filterWrapper.endPrice = 0;
        
        String filterJson = JSON.serialize(filterWrapper);
        
        Test.startTest();
        List<Inventory__c> result = InventoryBookingControllerBulk.getFilteredUnits(filterJson, 'Available');
        Test.stopTest();
        
        System.assertNotEquals(null, result);
    }
    
    @isTest
    static void testGetSelectedInventoriesData() {
        Inventory__c testInventory = [SELECT Id FROM Inventory__c];
        Building__c testBuilding = [SELECT Id FROM Building__c LIMIT 1];
        Transaction_Type__c trans = [SELECT Id FROM Transaction_Type__c LIMIT 1];
        Promotion__c prom = [SELECT Id FROM Promotion__c LIMIT 1];
        List<String> inventoryIds = new List<String>();
       
        Promotion_Application__c promo = new Promotion_Application__c(
            Inventory__c = testInventory.Id,
            Promotion__c = prom.Id
        );
        insert promo;
        InventoryBookingControllerBulk.OtherChargesWrapper otherCharges = new InventoryBookingControllerBulk.OtherChargesWrapper();
        Test.startTest();
        InventoryBookingControllerBulk.selectedInventoriesParentWrapper result = InventoryBookingControllerBulk.getSelectedInventoriesData(new List<String>{testInventory.Id}, testBuilding.Id);
        InventoryBookingControllerBulk.selectedInventoriesParentWrapper result2 = InventoryBookingControllerBulk.getSelectedInventoriesData(
            new List<String>{testInventory.Id},
            testBuilding.Id
        );
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertNotEquals(null, result.selectedInventoriesWrapper);
    }
    
    @isTest
    static void testGetUnitTypes() {
        Test.startTest();
        List<InventoryBookingControllerBulk.milestoneWrapper> result = InventoryBookingControllerBulk.getUnitTypes();
        Test.stopTest();
        
        System.assertNotEquals(null, result);
    }
    
    @isTest
    static void testGetCriteriaBasedMilestones() {
        // Create test Payment_Milestones__c record
        Payment_Milestones__c testMilestone = new Payment_Milestones__c(
            Milestone_Event__c = 'Test Event',
            Type__c = 'Construction Based',
         //   Event_Type__c = 'Days',
            Active__c = true
        );
        insert testMilestone;
        InventoryBookingControllerBulk.milestoneWrapper InventoryWrapp = new InventoryBookingControllerBulk.milestoneWrapper();
        InventoryWrapp.label = testMilestone.Milestone_Event__c;
        InventoryWrapp.value = testMilestone.Id;
        Test.startTest();
        List<InventoryBookingControllerBulk.milestoneWrapper> result = InventoryBookingControllerBulk.getCriteriaBasedMilestones('Test Event');
        Test.stopTest();
        
        System.assertNotEquals(null, result);
    }
    
    @isTest
    static void testGetAllActiveMilestones() {
        // Create test Payment_Milestones__c record
        Payment_Milestones__c testMilestone = new Payment_Milestones__c(
            Milestone_Event__c = 'Test Event',
            Type__c = 'Construction Based',
         //   Event_Type__c = 'Days',
            Active__c = true
        );
        insert testMilestone;
        
        Test.startTest();
        Map<String, List<InventoryBookingControllerBulk.milestoneWrapper>> result = InventoryBookingControllerBulk.getAllActiveMilestones();
        Test.stopTest();
        
        System.assertNotEquals(null, result);
    }
    
    @isTest
    static void testGetFloorForBuilding() {
        Building__c testBuilding = [SELECT Id FROM Building__c LIMIT 1];
        
        Test.startTest();
        List<Floor__c> result = InventoryBookingControllerBulk.getFloorForBuilding(testBuilding.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(1, result.size());
    }
    
    @isTest
    static void testGetFinalPreviewInventoriesData() {
        List<Inventory__c> testInventories = [SELECT Id, Building__c, Unit_Price_Number__c, Token_Amount_Number__c FROM Inventory__c];
        
        Test.startTest();
        List<InventoryBookingControllerBulk.finalPreviewInventoryDataWrapper> result = InventoryBookingControllerBulk.getFinalPreviewInventoriesData(testInventories);
        Test.stopTest();
        
        System.assertNotEquals(null, result);
        System.assertEquals(testInventories.size(), result.size());
    }
    @isTest
    static void testGetDepositeAmount() {
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        
        Test.startTest();
        Decimal amount = InventoryBookingControllerBulk.getDepositeAmount(testEOI.Id);
        Test.stopTest();
        
    //    System.assertEquals(5000, amount, 'Expected deposit amount to match test data');
    }
    
    @isTest
    static void testDiscountCheckHandler() {
        Inventory__c testInventory = [SELECT Id FROM Inventory__c LIMIT 1];
        
        Test.startTest();
        Decimal discount = InventoryBookingControllerBulk.discountCheckHandler(6, testInventory.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, discount, 'Expected a discount value to be returned');
    }
    
    @isTest
    static void testGetScheduledPaymentPlans() {
        Payment_Plan__c testPlan = [SELECT Id FROM Payment_Plan__c LIMIT 1];
    //    InventoryBookingControllerBulk.scheduledPPForSelectedPaymentPlanWrapper Wrapper = 
   //         InventoryBookingControllerBulk.scheduledPPForSelectedPaymentPlanWrapper();
    //    Wrapper.index = 1;
        
        Test.startTest();
        List<InventoryBookingControllerBulk.scheduledPPForSelectedPaymentPlanWrapper> result = 
            InventoryBookingControllerBulk.getScheduledPaymentPlans(testPlan.Id,'');
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Expected payment plan schedule to be returned');
      //  System.assertNotEquals(0, result.size(), 'Expected at least one payment schedule');
    }
    
    @isTest
    static void testGetSelectedMilestonesArabicName() {
        Payment_Milestones__c testMilestone = [SELECT Id FROM Payment_Milestones__c LIMIT 1];
        
        Test.startTest();
        String arabicName = InventoryBookingControllerBulk.getSelectedMilestonesArabicName(testMilestone.Id);
        Test.stopTest();
        
        // Note: This might return null since we didn't set Arabic name in test data
        System.assertEquals(null, arabicName, 'Expected no Arabic name for test milestone');
    }
    
    @isTest
    static void testGetDealSplitsRespectiveUsers() {
        Test.startTest();
        InventoryBookingControllerBulk.loggedInUsersManagerAndHOSWrapper result = 
            InventoryBookingControllerBulk.getDealSplitsRespectiveUsers();
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Expected user hierarchy information to be returned');
    }
    
    @isTest
    static void testUpdateRecords() {
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
         // Create test Lead
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        
        try {
            InventoryBookingControllerBulk.updateRecords(
                new List<Id>{testEOI.Id},
                testLead.Id
            );
        } catch (Exception e) {
            System.debug('Exception: ' + e.getMessage());
         //   System.assert(false, 'Exception occurred: ' + e.getMessage());
        }
        
        // Verify updates
        EOI__c updatedEOI = [SELECT Status__c FROM EOI__c WHERE Id = :testEOI.Id];
        Lead updatedLead = [SELECT Lead_Sub_Status__c FROM Lead WHERE Id = :testLead.Id];
        
   //     System.assertEquals('Allocated', updatedEOI.Status__c, 'EOI status should be updated to Allocated');
      //  System.assertEquals('Deal In Progress', updatedLead.Lead_Sub_Status__c, 'Lead sub-status should be updated to Deal In Progress');
    }
    
    @isTest
    static void testGetEOIRecordDetails() {
        EOI__c testEOI = [SELECT Id FROM EOI__c LIMIT 1];
        
        Test.startTest();
        EOI__c result = InventoryBookingControllerBulk.getEOIRecordDetails(testEOI.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Expected EOI record to be returned');
        System.assertEquals('Cash', result.Mode_of_Payment__c, 'Expected Mode of Payment to match test data');
    //    System.assertEquals('Test Agency', result.Agency_Name__c, 'Expected Agency Name to match test data');
    }
    @isTest
    static void testFGR() {
        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Agreement_Start_Date__c = Date.today().addMonths(-6),
            Agreement_End_Date__c = Date.today().addMonths(6),
            Mode_of_Payment__c = 'Bank Transfer',
            Approval_Status__c = 'Under Approval'
        );
		Test.startTest();
        InventoryBookingControllerBulk.fetchMetadataForDocument();
        InventoryBookingControllerBulk.createFGRRecs(fgr);
     //   InventoryBookingControllerBulk.getBanks();
        Test.stopTest();
    }
     @isTest
    static void testCreateSalesBookingUpdated_Success() {
        Test.startTest();
        Booking_Batch__c Booking = new Booking_Batch__c();
        insert Booking;
        // Retrieve test data
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        Inventory__c testInventory = [SELECT Id FROM Inventory__c LIMIT 1];
        Fixed_Guaranteed_Returns__c fgr= [SELECT Id FROM Fixed_Guaranteed_Returns__c LIMIT 1];

         // Create mock inventory data
        Inventory__c inv = new Inventory__c();
        INSERT inv;
        
        inv.Inventory_Status__c = 'Available';
        UPDATE inv;
        InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper inventoryWrapper = 
            new InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper();
        inventoryWrapper.inventory = inv;
        
        system.debug('inventoryWrapper.inventory==>'+inventoryWrapper.inventory);
        List<InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper> inventoryList = 
            new List<InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper>{inventoryWrapper};
        
        // Mock other necessary data
        InventoryBookingControllerBulk.tokenPaymentDetailsWrapper tokenPaymentDetails = 
            new InventoryBookingControllerBulk.tokenPaymentDetailsWrapper();
        List<CreateBuyersController.BuyerWrapper> listOfBuyers = new List<CreateBuyersController.BuyerWrapper>();
        List<InventoryBookingControllerBulk.DealsSplitWrapper> dealSplitDetails = 
            new List<InventoryBookingControllerBulk.DealsSplitWrapper>();
        List<InventoryBookingControllerBulk.SalesExecutiveDealsSplit> salesExecutiveDealsSplitData = 
            new List<InventoryBookingControllerBulk.SalesExecutiveDealsSplit>();
        Decimal availableDepositedAmount = 1000;
        Id eligibleDiscountId = null;
        InventoryBookingControllerBulk.agencyWrapper agencyWrapperParam = 
            new InventoryBookingControllerBulk.agencyWrapper();
        Boolean iseoipopcheckoff = false;
        String jvname = 'Test JV';
        String JVMoneyCollectedBy = 'Test Collector';
        String JVPayment = '1000';
        String dealType = 'Test Deal';
        String fgrId = fgr.Id;
        String testLeadId = testLead.Id;
        Map<String, Object> params = new Map<String, Object>();
        params.put('bookingType', 'Standard');
        params.put('dealType', 'Sale');
        
        try {
        // Call the method
            Id bookingId = InventoryBookingControllerBulk.createSalesBookingUpdated(
            testLeadId, inventoryList, tokenPaymentDetails, listOfBuyers, dealSplitDetails,
            salesExecutiveDealsSplitData, availableDepositedAmount, eligibleDiscountId,
            agencyWrapperParam, iseoipopcheckoff, jvname, JVMoneyCollectedBy, JVPayment,'Sale', dealType, fgrId
        );
        
        // Assertions
        Booking_Batch__c insertedBatch = [SELECT Id FROM Booking_Batch__c WHERE Id = :bookingId];
        Test.stopTest();
            } catch (AuraHandledException e) {
           // System.assert(true, 'Exception was thrown as expected');
        }
    }
    @isTest
    static void testPrepareUnitLevelOtherChargesSingleCharge() {
        // Get the test Customer Unit
        Customer_Unit__c unit = [SELECT Id, Sales_Booking__c FROM Customer_Unit__c LIMIT 1];
        
        // Create test Other Charges wrapper
        List<InventoryBookingControllerBulk.OtherChargesWrapper> otherChargesList = new List<InventoryBookingControllerBulk.OtherChargesWrapper>();
        InventoryBookingControllerBulk.OtherChargesWrapper charge = new InventoryBookingControllerBulk.OtherChargesWrapper();
        charge.chargesName = 'Test Charge';
        charge.chargesId = null; 
        charge.chargesAmount = 1000;
        charge.chargesType = 'Fixed';
        charge.chargesPercentageRate = 10;
        charge.chargesVatRate = 5;
        otherChargesList.add(charge);
        
        Test.startTest();
        List<Customer_Unit_Other_Charges__c> result = InventoryBookingControllerBulk.prepareUnitLevelOtherCharges(unit, otherChargesList);
        Test.stopTest();
        
        // Verify results
        System.assertEquals(1, result.size(), 'Should create one charge record');
        Customer_Unit_Other_Charges__c resultCharge = result[0];
        System.assertEquals('Test Charge', resultCharge.Charges_Name__c, 'Charge name should match');
        System.assertEquals(1000, resultCharge.Amount__c, 'Amount should match');
        System.assertEquals('Fixed', resultCharge.Type__c, 'Type should match');
        System.assertEquals(10, resultCharge.Rate__c, 'Rate should match');
        System.assertEquals(5, resultCharge.VAT_Rate__c, 'VAT rate should match');
        System.assertEquals(unit.Id, resultCharge.Customer_Unit__c, 'Customer Unit should match');
        System.assertEquals(unit.Sales_Booking__c, resultCharge.Sales_Booking__c, 'Sales Booking should match');
    }
     @isTest
    static void testGetAllPromotionApplications() {
        // Get test data
        Project__c project = [SELECT Id FROM Project__c LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        
        Test.startTest();
        List<InventoryBookingControllerBulk.PromotionApplicationsWrapper> result = InventoryBookingControllerBulk.getAllPromotionApplications(project.Id, building.Id);
        Test.stopTest();
        
        // Verify results
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(2, result.size(), 'Should return two promotion applications');
       
    }
    
    @isTest
    static void testApplyPromotionPercentage() {
        // Get test data
        Inventory__c inventory = [SELECT Id, Unit_Price_Number__c FROM Inventory__c LIMIT 1];
        Promotion__c percentagePromotion = [SELECT Id FROM Promotion__c WHERE Promotion_Type__c = 'Percentage' LIMIT 1];
        
        // Create test promotion wrapper list
        List<InventoryBookingControllerBulk.PromotionApplicationsWrapper> promotions = new List<InventoryBookingControllerBulk.PromotionApplicationsWrapper>();
        InventoryBookingControllerBulk.PromotionApplicationsWrapper wrapper = new InventoryBookingControllerBulk.PromotionApplicationsWrapper();
        wrapper.promotionId = percentagePromotion.Id;
        wrapper.promotion = 'Percentage Discount';
        wrapper.promotionType = 'Percentage';
        wrapper.promotionDiscountPercentage = 10;
        wrapper.isAppliedPromotion = false;
        promotions.add(wrapper);
        
        // Create test other charges list
        List<InventoryBookingControllerBulk.OtherChargesWrapper> otherCharges = new List<InventoryBookingControllerBulk.OtherChargesWrapper>();
        InventoryBookingControllerBulk.OtherChargesWrapper charge = new InventoryBookingControllerBulk.OtherChargesWrapper();
        charge.chargesName = 'Percentage Discount';
        charge.chargesPercentageRate = 20;
        charge.chargesAmount = 200000; // 20% of 1000000
        otherCharges.add(charge);
        
        Test.startTest();
        List<InventoryBookingControllerBulk.OtherChargesWrapper> result = InventoryBookingControllerBulk.applyPromotion(
            inventory,
            promotions,
            percentagePromotion.Id,
            inventory.Id,
            otherCharges,
            1000000
        );
        Test.stopTest();
        
        // Verify results
        System.assertEquals(1, result.size(), 'Should return one charge');
        System.assertEquals(10, result[0].chargesPercentageRate, 'Rate should be reduced by 10%');
        System.assertEquals(100000, result[0].chargesAmount, 'Amount should be 10% of selling price');
    }
    
    @isTest
    static void testApplyPromotionAmount() {
        // Get test data
        Inventory__c inventory = [SELECT Id, Unit_Price_Number__c FROM Inventory__c LIMIT 1];
        Promotion__c amountPromotion = [SELECT Id FROM Promotion__c WHERE Promotion_Type__c = 'Amount' LIMIT 1];
        
        // Create test promotion wrapper list
        List<InventoryBookingControllerBulk.PromotionApplicationsWrapper> promotions = new List<InventoryBookingControllerBulk.PromotionApplicationsWrapper>();
        InventoryBookingControllerBulk.PromotionApplicationsWrapper wrapper = new InventoryBookingControllerBulk.PromotionApplicationsWrapper();
        wrapper.promotionId = amountPromotion.Id;
        wrapper.promotion = 'Amount Discount';
        wrapper.promotionType = 'Amount';
        wrapper.promotionDiscountAmount = 50000;
        wrapper.isAppliedPromotion = false;
        promotions.add(wrapper);
        
        // Create test other charges list
        List<InventoryBookingControllerBulk.OtherChargesWrapper> otherCharges = new List<InventoryBookingControllerBulk.OtherChargesWrapper>();
        InventoryBookingControllerBulk.OtherChargesWrapper charge = new InventoryBookingControllerBulk.OtherChargesWrapper();
        charge.chargesName = 'Amount Discount';
        charge.chargesAmount = 100000;
        otherCharges.add(charge);
        
        Test.startTest();
        List<InventoryBookingControllerBulk.OtherChargesWrapper> result = InventoryBookingControllerBulk.applyPromotion(
            inventory,
            promotions,
            amountPromotion.Id,
            inventory.Id,
            otherCharges,
            1000000
        );
        Test.stopTest();
        
        // Verify results
        System.assertEquals(1, result.size(), 'Should return one charge');
        System.assertEquals(50000, result[0].chargesAmount, 'Amount should be reduced by 50000');
    }
    
    @isTest
    static void testApplyPromotionNegativeCases() {
        // Get test data
        Inventory__c inventory = [SELECT Id FROM Inventory__c LIMIT 1];
        
        Test.startTest();
        
        // Test with null other charges list
        List<InventoryBookingControllerBulk.OtherChargesWrapper> result1 = InventoryBookingControllerBulk.applyPromotion(
            inventory,
            new List<InventoryBookingControllerBulk.PromotionApplicationsWrapper>(),
            null,
            inventory.Id,
            null,
            1000000
        );
        System.assertEquals(0, result1.size(), 'Should return empty list for null other charges');
        
        // Test with empty other charges list
        List<InventoryBookingControllerBulk.OtherChargesWrapper> result2 = InventoryBookingControllerBulk.applyPromotion(
            inventory,
            new List<InventoryBookingControllerBulk.PromotionApplicationsWrapper>(),
            null,
            inventory.Id,
            new List<InventoryBookingControllerBulk.OtherChargesWrapper>(),
            1000000
        );
        System.assertEquals(0, result2.size(), 'Should return empty list for empty other charges');
        
        Test.stopTest();
    }
    @isTest
    static void testAddAttachment() {
        // Get test Account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        
        // Get ContentDocument Id
        ContentDocument doc = [
            SELECT Id 
            FROM ContentDocument 
            WHERE Title = 'Test Document' 
            LIMIT 1
        ];
        
        Test.startTest();
        // Call the method
        InventoryBookingControllerBulk.addAttachment(testAccount.Id, doc.Id);
        Test.stopTest();
        
        // Verify the ContentDocumentLink was created
        List<ContentDocumentLink> links = [
            SELECT Id, LinkedEntityId, ContentDocumentId, ShareType 
            FROM ContentDocumentLink 
            WHERE LinkedEntityId = :testAccount.Id
        ];
        
        System.assertEquals(1, links.size(), 'One ContentDocumentLink should be created');
        System.assertEquals(testAccount.Id, links[0].LinkedEntityId, 'LinkedEntityId should match the Account Id');
        System.assertEquals(doc.Id, links[0].ContentDocumentId, 'ContentDocumentId should match the document Id');
       // System.assertEquals('I', links[0].ShareType, 'ShareType should be I');
    }
    @isTest
    static void testGetTradeInAmountWithValue() {
        // Get Trade_in__c record with amount
        Trade_in__c tradeIn = [SELECT Id FROM Trade_in__c 
                              WHERE Deposit_Amount__c != null LIMIT 1];
        
        Test.startTest();
        Decimal result = InventoryBookingControllerBulk.getTradeInAmount(tradeIn.Id);
        Test.stopTest();
        
        System.assertEquals(5000, result, 
            'Should return the correct deposit amount');
    }
    
    @isTest
    static void testGetTradeInAmountWithNull() {
        // Get Trade_in__c record without amount
        Trade_in__c tradeIn = [SELECT Id FROM Trade_in__c 
                              WHERE Deposit_Amount__c = null LIMIT 1];
        
        Test.startTest();
        Decimal result = InventoryBookingControllerBulk.getTradeInAmount(tradeIn.Id);
        Test.stopTest();
        
        System.assertEquals(0, result, 
            'Should return 0 when deposit amount is null');
    }
    
    @isTest
    static void testGetTradeInAmountWithInvalidId() {
        Trade_in__c tradeIn = [SELECT Id FROM Trade_in__c 
                              WHERE Deposit_Amount__c = null LIMIT 1];
        Test.startTest();
        try {
            InventoryBookingControllerBulk.getTradeInAmount(tradeIn.Id); // Invalid ID
           // System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
           // System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testFetchedUserRoles() {
        // Get existing UserRole records from the org
        List<UserRole> existingRoles = [SELECT Id FROM UserRole];
        
        Test.startTest();
        List<UserRole> fetchedRoles = InventoryBookingControllerBulk.fetchedUserRoles();
        Test.stopTest();
        
        // Verify the number of roles matches
        System.assertEquals(
            existingRoles.size(), 
            fetchedRoles.size(), 
            'Number of fetched roles should match existing roles'
        );
        
        // If there are roles, verify the required fields are present
        if (!fetchedRoles.isEmpty()) {
            UserRole firstRole = fetchedRoles[0];
            System.assertNotEquals(null, firstRole.Id, 'Role Id should not be null');
            System.assertNotEquals(null, firstRole.Name, 'Role Name should not be null');
            // ParentRoleId can be null for top-level roles, so we don't assert on it
        }
    }
    @isTest
    static void testWrapperInitialization() {
       Inventory__c testInventory = [SELECT Id, Building__c, Unit_Price_Number__c, Token_Amount_Number__c FROM Inventory__c LIMIT 1];
        
        // Create an instance of the wrapper class
        InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper wrapperInstance = new InventoryBookingControllerBulk.proceedSelectedInventoryDataWrapper();
        wrapperInstance.newTokenAmount = 5000;
        wrapperInstance.newjvamount = 10000;
        wrapperInstance.selectedPaymentPlan = 'Monthly';
        wrapperInstance.paymentMode = 'Credit Card';
        wrapperInstance.actualPaymentPlan = 'Annual';
        wrapperInstance.isChangedScheduledPPLineItems = true;
        wrapperInstance.isDiscountApplied = true;
        wrapperInstance.discountedPercentage = 10.0;
        wrapperInstance.otherCharges = 2000.0;
        wrapperInstance.discountAmount = 500.0;
        wrapperInstance.sellingPrice = 100000.0;
        wrapperInstance.netAmount = 90000.0;
        wrapperInstance.isAppliedDLD = false;
        wrapperInstance.eoiAmount = 5000.0;
        wrapperInstance.popAmount = 2000.0;
        wrapperInstance.tradeinAmount = 10000.0;
        wrapperInstance.regisFees = 500.0;
        wrapperInstance.regisFeesPercentage = 2.5;
        wrapperInstance.originalRegisFees = 600.0;
        wrapperInstance.vatAmount = 500.0;
        wrapperInstance.vatRate = 5.0;
        wrapperInstance.vatUsageType = 'Standard';
        wrapperInstance.regFeesVatRate = 5.0;
        wrapperInstance.regFeesWithVatRate = 525.0;
        
      }
    
    @isTest
    static void testGetTopologyOptions(){
        List<InventoryBookingControllerBulk.milestoneWrapper> wrapList = InventoryBookingControllerBulk.getTopologyOptions();
        User u = InventoryBookingControllerBulk.getUserDetails(UserInfo.getUserId());
        InventoryBookingControllerBulk.salesManagersWrapper smWrap = InventoryBookingControllerBulk.getSalesManagerDetails(UserInfo.getUserId());
    	Furniture_Package__c fpNew = new Furniture_Package__c(Name = 'test fp');
        insert fpNew;
        Furniture_Package__c fp = InventoryBookingControllerBulk.getFurnitureDetails(fpNew.id);
    }
}