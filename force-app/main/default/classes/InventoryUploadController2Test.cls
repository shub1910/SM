@isTest
public class InventoryUploadController2Test {
   @TestSetup
    static void setupTestData() {
        // Create test Project
        Project__c project = new Project__c(
            Name = 'Test Project'
        );
        insert project;
        
        // Create test Building
        Building__c building = new Building__c(
            Name = 'Test Building',
            Project__c = project.Id
        );
        insert building;
        
        // Create test Floor
        Floor__c floor = new Floor__c(
            Name = 'Test Floor',
            Building__c = building.Id,
            Floor_Code__c = 'F001'
            
        );
        insert floor;
        
        // Create test Agency
        Agency__c agency = new Agency__c(
            Name = 'Test Agency'
        );
        insert agency;
        
        // Create test User
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User'];
        User testUser = new User(
            LastName = 'Test User',
            Email = 'test@test.com',
            Alias = 'tuser',
            Username = 'test@test.com' + System.currentTimeMillis(),
            ProfileId = p.Id,
            TimeZoneSidKey = 'GMT',
            LanguageLocaleKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LocaleSidKey = 'en_US'
        );
        insert testUser;
          Inventory__c inv = new Inventory__c(
           Project__c = project.Id,
            Inventory_Status__c = 'Available'
        );
        insert inv;
    }
    
   /*   private static InventoryUploadController2.InventoryWrapper createFullWrapper() {
        InventoryUploadController2.InventoryWrapper wrapper = new InventoryUploadController2.InventoryWrapper();
        
        // Populate all wrapper fields with test data
        wrapper.salespersonid = UserInfo.getUserId();
        wrapper.BrokerName = 'Test Broker';
        wrapper.salesperson = 'Test Sales Person';
        wrapper.Brokerid = 'a0B1y000003oasd';
        wrapper.projectId = 'a0A1y000002Xasd';
        wrapper.buildingId = 'a0C1y000001Xasd';
        wrapper.floorName = 'Test Floor';
        wrapper.floorId = 'a0D1y000004Xasd';
        wrapper.tokenAmount = '1000';
        wrapper.endDateYYYYMMDD = '2024-12-31';
        wrapper.startDateYYYYMMDD = '2024-01-01';
        wrapper.priceSQM = '500';
        wrapper.areasqft = '1000';
        wrapper.areasqmt = '92.9';
        wrapper.builtUpAreasqmt = '100';
        wrapper.builtUpAreasqft = '1076';
        wrapper.commonAreasqft = '200';
        wrapper.commonAreasqmt = '18.58';
        wrapper.extraSaleableArea = '50';
        wrapper.grossAreasqft = '1200';
        wrapper.grossFloorArea = '1300';
        wrapper.grossFloorAreaSqft = '1400';
        wrapper.grossFloorAreaSqmt = '130.06';
        wrapper.maxPermisableAreaInSquareMeter = '150';
        wrapper.minimumSellingPrice = '500000';
        wrapper.oldMinimumSellingPrice = '450000';
        wrapper.oldUnitPrice = '400000';
        wrapper.plotAreaInSquareFeet = '2000';
        wrapper.plotAreaInSquareMeter = '185.8';
        wrapper.rERALocationArea = 'Test Location';
        wrapper.storeAreasqft = '300';
        wrapper.storeAreasqmt = '27.87';
        wrapper.balconyAreaSqft = '100';
        wrapper.balconyAreaSqmt = '9.29';
        wrapper.totalBuiltUpAreaSqft = '1500';
        wrapper.totalBuiltUpAreaSqm = '139.35';
        wrapper.unitPriceAED = '600000';
        wrapper.inventoryPrice = '650000';
        wrapper.fARAreaInSquareFeet = '1600';
        wrapper.fARAreaInSquareMeter = '148.64';
        wrapper.maxPermisableAreaInSquareFeet = '1700';
        wrapper.maxSaleableAreaInSquareFeet = '1800';
        wrapper.maxSaleableAreaInSquareMeter = '167.22';
        wrapper.noofBathrooms = '2';
        wrapper.parkingAllocation = '2';
        wrapper.unitSellingPrice = '700000';
        wrapper.recordID = '';  // Will be populated during update tests
        wrapper.applicableDiscount = '5';
        wrapper.headOfSalesDiscount = '3';
        wrapper.salesExecutiveDiscount = '2';
        wrapper.salesManagerDiscount = '4';
        wrapper.rOI = '15';
        wrapper.classification = 'Premium';
        wrapper.currencyType = 'AED';
        wrapper.inventoryStatus = 'Available';
        wrapper.noOfBedrooms = '3';
        wrapper.genericInventory = 'false';
        wrapper.isJV = 'false';
        wrapper.typology = 'Apartment';
        wrapper.type = 'Residential';
        wrapper.unitType = 'Standard';
        wrapper.permittedUsage = 'Residential';
        wrapper.wingClassification = 'A';
        wrapper.bankName = 'Test Bank';
        wrapper.dEWANumber = 'DEWA123';
        wrapper.parkingNumber = 'P123';
        wrapper.roadSize = '12';
        wrapper.unitName = 'Test Unit';
        wrapper.odooId = 'ODO123';
        wrapper.storeNumber = 'S123';
        wrapper.marketingName = 'Luxury Apartment';
        wrapper.furnished = 'Yes';
        wrapper.storage = 'Yes';
        wrapper.businessType = 'Residential';
        wrapper.unitCategory = 'Premium';
        wrapper.doorPosition = 'East';
        wrapper.unitCode = 'UNIT123';
        wrapper.bankAccountName = 'Test Account';
        wrapper.bankBranch = 'Main Branch';
        wrapper.floorPlan1Size = '100';
        wrapper.floorPlan2Size = '200';
        wrapper.floorPlan3Size = '300';
        wrapper.floorPlan4Size = '400';
        wrapper.guestRoom = 'Yes';
        wrapper.laundryRoom = 'Yes';
        wrapper.leaseHoldProperty = 'No';
        wrapper.maidSRoom = 'Yes';
        wrapper.plotPlanSize = '2000';
        wrapper.plotSharingArea = '1000';
        wrapper.dEWAPremiseNumber = 'PREM123';
        wrapper.saleType = 'Direct';
        wrapper.salesExecutiveText = 'Test Executive';
        wrapper.shellAndCore = 'No';
        wrapper.studyRoom = 'Yes';
        wrapper.unitPlanName = 'Plan A';
        wrapper.unitPlanSize = '1000';
        wrapper.doorView = 'Garden';
        wrapper.oracleRefId = 'ORA123';
        wrapper.apartmentType = 'Luxury';
        wrapper.accountIBAN = 'AE123456789';
        wrapper.bankAccountNumber = 'ACC123456';
        wrapper.swiftCode = 'SWIFT123';
        wrapper.floorPlan = 'Plan1';
        wrapper.floorPlan1URL = 'http://example.com/plan1';
        wrapper.floorPlan2URL = 'http://example.com/plan2';
        wrapper.floorPlan3URL = 'http://example.com/plan3';
        wrapper.floorPlan4URL = 'http://example.com/plan4';
        wrapper.imageURL = 'http://example.com/image';
        wrapper.plotPlan = 'PlotPlan1';
        wrapper.plotPlanURL = 'http://example.com/plot';
        wrapper.unitPlan = 'UnitPlan1';
        wrapper.unitPlanURL = 'http://example.com/unit';
        
        return wrapper;
    }
    
    @isTest
    static void testUpsertInventoriesWithFullData() {
        Building__c building = [SELECT Id, Project__c FROM Building__c LIMIT 1];
        Floor__c floor = [SELECT Id, Name FROM Floor__c LIMIT 1];
        Agency__c broker = [SELECT Id, Name FROM Agency__c LIMIT 1];
        User salesUser = [SELECT Id, Name FROM User WHERE Email = 'test@test.com' LIMIT 1];
        
        // Create wrapper with all fields populated
        InventoryUploadController2.InventoryWrapper wrapper = createFullWrapper();
        wrapper.floorName = floor.Name;
        wrapper.BrokerName = broker.Name;
        wrapper.salesperson = salesUser.Name;
        
        InventoryUploadController2.InventoriesWrapper inventoriesWrapper = new InventoryUploadController2.InventoriesWrapper();
        inventoriesWrapper.inventories = new List<InventoryUploadController2.InventoryWrapper>{wrapper};
        
        String jsonData = JSON.serialize(inventoriesWrapper);
        
        Test.startTest();
        // Test Insert
        InventoryUploadController2.InventoryUpsertResponse insertResponse = 
            InventoryUploadController2.upsertInventories(jsonData, building.Id, 'Insert');
        
        // Verify the inserted record
        List<Inventory__c> insertedInventories = [
            SELECT Id, Unit_Code__c, Unit_Name__c, Inventory_Status__c, Area_sqft__c, 
                   Built_Up_area__c, Classification__c, No_of_Bedrooms__c, Type__c,
                   Unit_Type__c, Token_Amount__c, Floor_Plan_1_URL__c, Floor_Plan_2_URL__c,
                   Floor_Plan_3_URL__c, Floor_Plan_4_URL__c, Image_URL__c, Plot_Plan__c,
                   Unit_Plan__c, Unit_Plan_URL__c, Guest_Room__c, Laundry_Room__c,
                   Study_Room__c, Unit_Position__c
            FROM Inventory__c 
            WHERE Unit_Code__c = 'UNIT123'
        ];
        
        System.assertEquals(1, insertedInventories.size(), 'One inventory record should be inserted');
        Inventory__c insertedInv = insertedInventories[0];
        
        // Verify some key fields
        System.assertEquals('UNIT123', insertedInv.Unit_Code__c, 'Unit code should match');
        System.assertEquals('Test Unit', insertedInv.Unit_Name__c, 'Unit name should match');
        System.assertEquals('Available', insertedInv.Inventory_Status__c, 'Status should match');
        System.assertEquals(1000, insertedInv.Area_sqft__c, 'Area should match');
        System.assertEquals('Premium', insertedInv.Classification__c, 'Classification should match');
        System.assertEquals('3', insertedInv.No_of_Bedrooms__c, 'Number of bedrooms should match');
        System.assertEquals('Residential', insertedInv.Type__c, 'Type should match');
        System.assertEquals('Standard', insertedInv.Unit_Type__c, 'Unit type should match');
        System.assertEquals(1000, insertedInv.Token_Amount__c, 'Token amount should match');
        System.assertEquals('Yes', insertedInv.Guest_Room__c, 'Guest room should match');
        System.assertEquals('Yes', insertedInv.Laundry_Room__c, 'Laundry room should match');
        System.assertEquals('Yes', insertedInv.Study_Room__c, 'Study room should match');
        System.assertEquals('East', insertedInv.Unit_Position__c, 'Unit position should match');
        
        // Now test Update with the same data but modified values
        wrapper.recordID = insertedInv.Id;
        wrapper.unitName = 'Updated Unit Name';
        wrapper.inventoryStatus = 'Reserved';
        
        inventoriesWrapper.inventories = new List<InventoryUploadController2.InventoryWrapper>{wrapper};
        jsonData = JSON.serialize(inventoriesWrapper);
        
        InventoryUploadController2.InventoryUpsertResponse updateResponse = 
            InventoryUploadController2.upsertInventories(jsonData, building.Id, 'Update');
        
        // Verify the update
        Inventory__c updatedInv = [
            SELECT Unit_Name__c, Inventory_Status__c 
            FROM Inventory__c 
            WHERE Id = :insertedInv.Id
        ];
        
        System.assertEquals('Updated Unit Name', updatedInv.Unit_Name__c, 'Unit name should be updated');
        System.assertEquals('Reserved', updatedInv.Inventory_Status__c, 'Status should be updated');
        
        Test.stopTest();
    }*/
    
    @isTest
    static void testGetFloorIds() {
        Floor__c floor = [SELECT Id, Name FROM Floor__c LIMIT 1];
        Building__c building = [SELECT Id FROM Building__c LIMIT 1];
        
        List<String> floorNames = new List<String>{floor.Name};
        
        Test.startTest();
        Map<String, String> result = InventoryUploadController2.getFloorIds(floorNames, building.Id);
        Test.stopTest();
        
        System.assertEquals(floor.Id, result.get(floor.Name), 'Floor Id mapping should match');
    }
    
    @isTest
    static void testGetSalesUserIds() {
        User testUser = [SELECT Id, Name FROM User WHERE Email = 'test@test.com' LIMIT 1];
        List<String> userNames = new List<String>{testUser.Name};
        
        Test.startTest();
        Map<String, String> result = InventoryUploadController2.getsalesuserIds(userNames);
        Test.stopTest();
        
        System.assertEquals(testUser.Id, result.get(testUser.Name), 'User Id mapping should match');
    }
    
    @isTest
    static void testGetBrokerIds() {
        Agency__c agency = [SELECT Id, Name FROM Agency__c LIMIT 1];
        List<String> brokerNames = new List<String>{agency.Name};
        
        Test.startTest();
        Map<String, String> result = InventoryUploadController2.getbrokerIds(brokerNames);
        Test.stopTest();
        
        System.assertEquals(agency.Id, result.get(agency.Name), 'Broker Id mapping should match');
    }
    
    @isTest
    static void testUpsertInventoriesInsert() {
        Building__c building = [SELECT Id, Project__c FROM Building__c LIMIT 1];
        Floor__c floor = [SELECT Id, Name FROM Floor__c LIMIT 1];
        Agency__c broker = [SELECT Id, Name FROM Agency__c LIMIT 1];
        User salesUser = [SELECT Id, Name FROM User WHERE Email = 'test@test.com' LIMIT 1];
        Inventory__c inv = [Select id from Inventory__c limit 1];
        
        InventoryUploadController2.InventoryWrapper wrapper = new InventoryUploadController2.InventoryWrapper();
        wrapper.floorName = floor.Name;
        wrapper.BrokerName = broker.Name;
        wrapper.salesperson = salesUser.Name;
        // wrapper.recordID = inv.Id;  
        wrapper.unitCode = 'TEST-001';
        wrapper.unitName = 'Test Unit';
        wrapper.inventoryStatus = 'Available';
        wrapper.areasqft = '1000';
        wrapper.unitSellingPrice = '500000';
         wrapper.tokenAmount = '5000';
         wrapper.endDateYYYYMMDD = '2028-12-12';
         wrapper.startDateYYYYMMDD = '2024-12-12';
         wrapper.priceSQM = '500';
         wrapper.areasqft = '1000';
        wrapper.areasqmt = '92.9';
        wrapper.builtUpAreasqmt = '100';
        wrapper.builtUpAreasqft = '1076';
        wrapper.commonAreasqft = '200';
        wrapper.commonAreasqmt = '18.58';
        wrapper.extraSaleableArea = '50';
      //    wrapper.salespersonid = UserInfo.getUserId();
      //  wrapper.BrokerName = 'Test Broker';
      //  wrapper.salesperson = 'Test Sales Person';
      wrapper.Brokerid = broker.Id;
        wrapper.projectId = building.Project__c;
        wrapper.buildingId = building.Id;
        wrapper.floorName = 'Test Floor';
        wrapper.floorId = floor.Id;
     /*     wrapper.tokenAmount = '1000';
        wrapper.endDateYYYYMMDD = '2024-12-31';
        wrapper.startDateYYYYMMDD = '2024-01-01';
        wrapper.priceSQM = '500';
        wrapper.areasqft = '1000';
        wrapper.areasqmt = '92.9';
        wrapper.builtUpAreasqmt = '100';
        wrapper.builtUpAreasqft = '1076';
        wrapper.commonAreasqft = '200';
        wrapper.commonAreasqmt = '18.58';
        wrapper.extraSaleableArea = '50';*/
        wrapper.grossAreasqft = '1200';
        wrapper.grossFloorArea = '1300';
        wrapper.grossFloorAreaSqft = '1400';
        wrapper.grossFloorAreaSqmt = '130.06';
        wrapper.maxPermisableAreaInSquareMeter = '150';
        wrapper.minimumSellingPrice = '500000';
        wrapper.oldMinimumSellingPrice = '450000';
        wrapper.oldUnitPrice = '400000';
        wrapper.plotAreaInSquareFeet = '2000';
        wrapper.plotAreaInSquareMeter = '185.8';
        wrapper.rERALocationArea = 'Test Location';
        wrapper.storeAreasqft = '300';
        wrapper.storeAreasqmt = '27.87';
        wrapper.balconyAreaSqft = '100';
        wrapper.balconyAreaSqmt = '9.29';
        wrapper.totalBuiltUpAreaSqft = '1500';
        wrapper.totalBuiltUpAreaSqm = '139.35';
        wrapper.unitPriceAED = '600000';
        wrapper.inventoryPrice = '650000';
        wrapper.fARAreaInSquareFeet = '1600';
        wrapper.fARAreaInSquareMeter = '148.64';
        wrapper.maxPermisableAreaInSquareFeet = '1700';
        wrapper.maxSaleableAreaInSquareFeet = '1800';
        wrapper.maxSaleableAreaInSquareMeter = '167.22';
        wrapper.noofBathrooms = '2';
        wrapper.parkingAllocation = '2';
        wrapper.unitSellingPrice = '700000';
       
        wrapper.applicableDiscount = '5';
        wrapper.headOfSalesDiscount = '3';
        wrapper.salesExecutiveDiscount = '2';
        wrapper.salesManagerDiscount = '4';
        wrapper.rOI = '15';
        wrapper.classification = 'Floor Booking Only';
        wrapper.currencyType = 'AED';
        wrapper.inventoryStatus = 'Available';
        wrapper.noOfBedrooms = '3';
        wrapper.genericInventory = 'false';
        wrapper.isJV = 'false';
        wrapper.typology = '1 Bedroom';
        wrapper.type = 'Inventory';
        wrapper.unitType = 'Apartment';
        wrapper.permittedUsage = 'Residential';
        wrapper.wingClassification = 'Half Wing - 1';
        wrapper.bankName = 'Test Bank';
        wrapper.dEWANumber = 'DEWA123';
        wrapper.parkingNumber = 'P123';
        wrapper.roadSize = '12';
        wrapper.unitName = 'Test Unit';
        wrapper.odooId = 'ODO123';
        wrapper.storeNumber = 'S123';
        wrapper.marketingName = 'Luxury Apartment';
        wrapper.furnished = 'Yes';
        wrapper.storage = 'Yes';
        wrapper.businessType = 'Residential';
        wrapper.unitCategory = 'Premium';
        wrapper.doorPosition = 'East';
        wrapper.unitCode = 'UNIT123';
        wrapper.bankAccountName = 'Test Account';
        wrapper.bankBranch = 'Main Branch';
        wrapper.floorPlan1Size = '100';
        wrapper.floorPlan2Size = '200';
        wrapper.floorPlan3Size = '300';
        wrapper.floorPlan4Size = '400';
        wrapper.guestRoom = 'Yes';
        wrapper.laundryRoom = 'Yes';
        wrapper.leaseHoldProperty = 'No';
        wrapper.maidSRoom = 'Yes';
        wrapper.plotPlanSize = '2000';
        wrapper.plotSharingArea = '1000';
        wrapper.dEWAPremiseNumber = 'PREM123';
        wrapper.saleType = 'Direct';
        wrapper.salesExecutiveText = 'Test Executive';
        wrapper.shellAndCore = 'No';
        wrapper.studyRoom = 'Yes';
        wrapper.unitPlanName = 'Plan A';
        wrapper.unitPlanSize = '1000';
        wrapper.doorView = 'Garden';
        wrapper.oracleRefId = 'ORA123';
        wrapper.apartmentType = 'Luxury';
        wrapper.accountIBAN = 'AE123456789';
        wrapper.bankAccountNumber = 'ACC123456';
        wrapper.swiftCode = 'SWIFT123';
        wrapper.floorPlan = 'Plan1';
        wrapper.floorPlan1URL = 'http://example.com/plan1';
        wrapper.floorPlan2URL = 'http://example.com/plan2';
        wrapper.floorPlan3URL = 'http://example.com/plan3';
        wrapper.floorPlan4URL = 'http://example.com/plan4';
        wrapper.imageURL = 'http://example.com/image';
        wrapper.plotPlan = 'PlotPlan1';
        wrapper.plotPlanURL = 'http://example.com/plot';
        wrapper.unitPlan = 'UnitPlan1';
        wrapper.unitPlanURL = 'http://example.com/unit';
        
      
        InventoryUploadController2.InventoriesWrapper inventoriesWrapper = new InventoryUploadController2.InventoriesWrapper();
        inventoriesWrapper.inventories = new List<InventoryUploadController2.InventoryWrapper>{wrapper};
        
        String jsonData = JSON.serialize(inventoriesWrapper);
        
        Test.startTest();
        InventoryUploadController2.InventoryUpsertResponse response = 
            InventoryUploadController2.upsertInventories(jsonData, building.Id, 'Insert');
        Test.stopTest();
        
        System.assertEquals(true, response.isSuccess, 'Insert operation should be successful');
        System.assertEquals(1, response.noOfSuccessfulRecords, 'One record should be inserted successfully');
    }
    
    @isTest
    static void testUpsertInventoriesUpdate() {
        // First create an inventory record
        Building__c building = [SELECT Id, Project__c FROM Building__c LIMIT 1];
        
        Inventory__c inv = new Inventory__c(
            Building__c = building.Id,
            Project__c = building.Project__c,
            Unit_Code__c = 'TEST-001',
            Unit_Name__c = 'Test Unit',
            Inventory_Status__c = 'Available'
        );
        insert inv;
        
        // Now prepare update wrapper
        InventoryUploadController2.InventoryWrapper wrapper = new InventoryUploadController2.InventoryWrapper();
        wrapper.recordID = inv.Id;
        wrapper.unitCode = 'TEST-001';
        wrapper.unitName = 'Updated Unit Name';
        wrapper.inventoryStatus = 'Reserved';
        
        InventoryUploadController2.InventoriesWrapper inventoriesWrapper = new InventoryUploadController2.InventoriesWrapper();
        inventoriesWrapper.inventories = new List<InventoryUploadController2.InventoryWrapper>{wrapper};
        
        String jsonData = JSON.serialize(inventoriesWrapper);
        
        Test.startTest();
        InventoryUploadController2.InventoryUpsertResponse response = 
            InventoryUploadController2.upsertInventories(jsonData, building.Id, 'Update');
        Test.stopTest();
        
        System.assertEquals(true, response.isSuccess, 'Update operation should be successful');
        System.assertEquals(1, response.noOfSuccessfulRecords, 'One record should be updated successfully');
        
        // Verify the update
        Inventory__c updatedInv = [SELECT Unit_Name__c, Inventory_Status__c FROM Inventory__c WHERE Id = :inv.Id];
        System.assertEquals('Updated Unit Name', updatedInv.Unit_Name__c, 'Unit name should be updated');
        System.assertEquals('Reserved', updatedInv.Inventory_Status__c, 'Status should be updated');
    }
    
    @isTest
    static void testGetFieldName() {
        String columns = '["Unit Name","Floor","Building"]';
        
        Test.startTest();
        Map<String, String> result = InventoryUploadController2.getFieldName(columns);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Field mapping should not be null');
        System.assert(!result.containsKey('Error'), 'Should not contain error message');
    }
    
    @isTest
    static void testPendingInventoryList() {
        Building__c building = [SELECT Id, Project__c FROM Building__c LIMIT 1];
        
        // Create test inventory record with pending status
        Inventory__c inv = new Inventory__c(
            Building__c = building.Id,
            Project__c = building.Project__c,
            Unit_Code__c = 'TEST-001',
            Unit_Name__c = 'Test Unit',
            Approval_Status__c = 'Pending for Approval'
        );
        insert inv;
        
        Test.startTest();
        List<Inventory__c> pendingList = InventoryUploadController2.Pending_inventoryList();
        Test.stopTest();
        
        System.assertNotEquals(0, pendingList.size(), 'Should return pending inventory records');
    }
    
    @isTest
    static void testApprovalAction() {
        Building__c building = [SELECT Id, Project__c FROM Building__c LIMIT 1];
        
        // Create test inventory records
        List<Inventory__c> inventories = new List<Inventory__c>();
        for(Integer i = 0; i < 2; i++) {
            inventories.add(new Inventory__c(
                Building__c = building.Id,
                Project__c = building.Project__c,
                Unit_Code__c = 'TEST-00' + i,
                Unit_Name__c = 'Test Unit ' + i,
                Approval_Status__c = 'Pending for Approval'
            ));
        }
        insert inventories;
        
        Test.startTest();
        // Test approve action
        InventoryUploadController2.approval_action(new List<Inventory__c>{inventories[0]}, 'approve');
        
        // Test reject action
        InventoryUploadController2.approval_action(new List<Inventory__c>{inventories[1]}, 'reject');
        Test.stopTest();
        
        // Verify results
        Inventory__c approvedInv = [SELECT Approval_Status__c FROM Inventory__c WHERE Id = :inventories[0].Id];
        System.assertEquals('Approved', approvedInv.Approval_Status__c, 'Status should be Approved');
        
        Inventory__c rejectedInv = [SELECT Approval_Status__c FROM Inventory__c WHERE Id = :inventories[1].Id];
        System.assertEquals('Rejected', rejectedInv.Approval_Status__c, 'Status should be Rejected');
    }
    
    @isTest
    static void testErrorHandling() {
          Building__c building = [SELECT Id, Project__c FROM Building__c LIMIT 1];
        Floor__c floor = [SELECT Id, Name FROM Floor__c LIMIT 1];
        Agency__c broker = [SELECT Id, Name FROM Agency__c LIMIT 1];
        User salesUser = [SELECT Id, Name FROM User WHERE Email = 'test@test.com' LIMIT 1];
        Inventory__c inv = [Select id from Inventory__c limit 1];
        InventoryUploadController2.InventoryWrapper wrapper = new InventoryUploadController2.InventoryWrapper();
          wrapper.floorName = floor.Name;
        wrapper.BrokerName = broker.Name;
        wrapper.salesperson = salesUser.Name;
        // wrapper.recordID = inv.Id;  
        wrapper.unitCode = 'TEST-001';
        wrapper.unitName = 'Test Unit';
        wrapper.inventoryStatus = 'Available';
        wrapper.areasqft = '1000';
        wrapper.unitSellingPrice = '500000';
         wrapper.tokenAmount = '5000';
         wrapper.endDateYYYYMMDD = '2028-12-12';
         wrapper.startDateYYYYMMDD = '2024-12-12';
         wrapper.priceSQM = '500';
         wrapper.areasqft = '1000';
        wrapper.areasqmt = '92.9';
        wrapper.builtUpAreasqmt = '100';
        wrapper.builtUpAreasqft = '1076';
        wrapper.commonAreasqft = '200';
        wrapper.commonAreasqmt = '18.58';
        wrapper.extraSaleableArea = '50';
      //    wrapper.salespersonid = UserInfo.getUserId();
      //  wrapper.BrokerName = 'Test Broker';
      //  wrapper.salesperson = 'Test Sales Person';
      wrapper.Brokerid = broker.Id;
        wrapper.projectId = building.Project__c;
        wrapper.buildingId = building.Id;
        wrapper.floorName = 'Test Floor';
        wrapper.floorId = floor.Id;
     /*     wrapper.tokenAmount = '1000';
        wrapper.endDateYYYYMMDD = '2024-12-31';
        wrapper.startDateYYYYMMDD = '2024-01-01';
        wrapper.priceSQM = '500';
        wrapper.areasqft = '1000';
        wrapper.areasqmt = '92.9';
        wrapper.builtUpAreasqmt = '100';
        wrapper.builtUpAreasqft = '1076';
        wrapper.commonAreasqft = '200';
        wrapper.commonAreasqmt = '18.58';
        wrapper.extraSaleableArea = '50';*/
        wrapper.grossAreasqft = '1200';
        wrapper.grossFloorArea = '1300';
        wrapper.grossFloorAreaSqft = '1400';
        wrapper.grossFloorAreaSqmt = '130.06';
        wrapper.maxPermisableAreaInSquareMeter = '150';
        wrapper.minimumSellingPrice = '500000';
        wrapper.oldMinimumSellingPrice = '450000';
        wrapper.oldUnitPrice = '400000';
        wrapper.plotAreaInSquareFeet = '2000';
        wrapper.plotAreaInSquareMeter = '185.8';
        wrapper.rERALocationArea = 'Test Location';
        wrapper.storeAreasqft = '300';
        wrapper.storeAreasqmt = '27.87';
        wrapper.balconyAreaSqft = '100';
        wrapper.balconyAreaSqmt = '9.29';
        wrapper.totalBuiltUpAreaSqft = '1500';
        wrapper.totalBuiltUpAreaSqm = '139.35';
        wrapper.unitPriceAED = '600000';
        wrapper.inventoryPrice = '650000';
        wrapper.fARAreaInSquareFeet = '1600';
        wrapper.fARAreaInSquareMeter = '148.64';
        wrapper.maxPermisableAreaInSquareFeet = '1700';
        wrapper.maxSaleableAreaInSquareFeet = '1800';
        wrapper.maxSaleableAreaInSquareMeter = '167.22';
        wrapper.noofBathrooms = '2';
        wrapper.parkingAllocation = '2';
        wrapper.unitSellingPrice = '700000';
       
        wrapper.applicableDiscount = '5';
        wrapper.headOfSalesDiscount = '3';
        wrapper.salesExecutiveDiscount = '2';
        wrapper.salesManagerDiscount = '4';
        wrapper.rOI = '15';
        wrapper.classification = 'Floor Booking Only';
        wrapper.currencyType = 'AED';
        wrapper.inventoryStatus = 'Available';
        wrapper.noOfBedrooms = '3';
        wrapper.genericInventory = 'false';
        wrapper.isJV = 'false';
        wrapper.typology = '1 Bedroom';
        wrapper.type = 'Inventory';
        wrapper.unitType = 'Apartment';
        wrapper.permittedUsage = 'Residential';
        wrapper.wingClassification = 'Half Wing - 1';
        wrapper.bankName = 'Test Bank';
        wrapper.dEWANumber = 'DEWA123';
        wrapper.parkingNumber = 'P123';
        wrapper.roadSize = '12';
        wrapper.unitName = 'Test Unit';
        wrapper.odooId = 'ODO123';
        wrapper.storeNumber = 'S123';
        wrapper.marketingName = 'Luxury Apartment';
        wrapper.furnished = 'Yes';
        wrapper.storage = 'Yes';
        wrapper.businessType = 'Residential';
        wrapper.unitCategory = 'Premium';
        wrapper.doorPosition = 'East';
        wrapper.unitCode = 'UNIT123';
        wrapper.bankAccountName = 'Test Account';
        wrapper.bankBranch = 'Main Branch';
        wrapper.floorPlan1Size = '100';
        wrapper.floorPlan2Size = '200';
        wrapper.floorPlan3Size = '300';
        wrapper.floorPlan4Size = '400';
        wrapper.guestRoom = 'Yes';
        wrapper.laundryRoom = 'Yes';
        wrapper.leaseHoldProperty = 'No';
        wrapper.maidSRoom = 'Yes';
        wrapper.plotPlanSize = '2000';
        wrapper.plotSharingArea = '1000';
        wrapper.dEWAPremiseNumber = 'PREM123';
        wrapper.saleType = 'Direct';
        wrapper.salesExecutiveText = 'Test Executive';
        wrapper.shellAndCore = 'No';
        wrapper.studyRoom = 'Yes';
        wrapper.unitPlanName = 'Plan A';
        wrapper.unitPlanSize = '1000';
        wrapper.doorView = 'Garden';
        wrapper.oracleRefId = 'ORA123';
        wrapper.apartmentType = 'Luxury';
        wrapper.accountIBAN = 'AE123456789';
        wrapper.bankAccountNumber = 'ACC123456';
        wrapper.swiftCode = 'SWIFT123';
        wrapper.floorPlan = 'Plan1';
        wrapper.floorPlan1URL = 'http://example.com/plan1';
        wrapper.floorPlan2URL = 'http://example.com/plan2';
        wrapper.floorPlan3URL = 'http://example.com/plan3';
        wrapper.floorPlan4URL = 'http://example.com/plan4';
        wrapper.imageURL = 'http://example.com/image';
        wrapper.plotPlan = 'PlotPlan1';
        wrapper.plotPlanURL = 'http://example.com/plot';
        wrapper.unitPlan = 'UnitPlan1';
        wrapper.unitPlanURL = 'http://example.com/unit';
        
        
        InventoryUploadController2.InventoriesWrapper inventoriesWrapper = new InventoryUploadController2.InventoriesWrapper();
        inventoriesWrapper.inventories = new List<InventoryUploadController2.InventoryWrapper>{wrapper};
        
        String jsonData = JSON.serialize(inventoriesWrapper);
        
        Test.startTest();
        InventoryUploadController2.InventoryUpsertResponse response = 
            InventoryUploadController2.upsertInventories(jsonData, 'invalid_id', 'Insert');
        Test.stopTest();
        
        System.assertEquals(false, response.isSuccess, 'Should return error for invalid data');
        System.assertNotEquals(null, response.apexError, 'Should contain error message');
    }
}