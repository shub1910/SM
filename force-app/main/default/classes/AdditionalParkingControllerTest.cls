@IsTest
private class AdditionalParkingControllerTest {

    @TestSetup
    static void setupTestData() {
        // Create Account
        Account acc = new Account(Name = 'Test Car Parking Account');
        insert acc;

        // Create Projects
        Project__c proj = new Project__c(Name = 'Main Project');
        Project__c otherProj = new Project__c(Name = 'Other Project');
        insert new List<Project__c>{ proj, otherProj };

        // Create Building
        Building__c bld = new Building__c(
            Name = 'Tower Alpha',
            Project__c = proj.Id
        );
        insert bld;

        // Create Eligible Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = acc.Id,
            Project__c = proj.Id,
            Deal_Status__c = 'Under Verification',
            AML_Checked__c = true
        );
        insert sb;

        // Create Customer Unit linked to Booking and Building
        Customer_Unit__c cu = new Customer_Unit__c(
            Name = 'Unit 101',
            Account__c = acc.Id,
            Project__c = proj.Id,
            Building__c = bld.Id,
            Sales_Booking__c = sb.Id
        );
        insert cu;

        // Create Car Parking slots
        Car_Parking__c availableSlot = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Available',
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        Car_Parking__c availableEvSlot = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'EV',
            Parking_Status__c = 'Available',
            List_Price__c = 40000,
            Minimum_Selling_Price__c = 35000
        );
        Car_Parking__c otherProjSlot = new Car_Parking__c(
            Project__c = otherProj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Available',
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        Car_Parking__c reservedSlot = new Car_Parking__c(
            Project__c = proj.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Reserved',
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        insert new List<Car_Parking__c>{ availableSlot, availableEvSlot, otherProjSlot, reservedSlot };
    }

    /**
     * Helper to insert mandatory S3 DocLink__c records for a Sales Booking
     */
    private static void createMandatoryDocuments(Id salesBookingId, Boolean includeCustomerEmail, Boolean includeApproval) {
        List<Document_Repo__c> reposToInsert = new List<Document_Repo__c>();

        if (includeCustomerEmail) {
            reposToInsert.add(new Document_Repo__c(
                File_Name__c = 'Customer_Request_Email.pdf',
                Document_Type__c = 'Customer Request Email',
                isDeleted__c = false
            ));
        }
        if (includeApproval) {
            reposToInsert.add(new Document_Repo__c(
                File_Name__c = 'Approval_Document.pdf',
                Document_Type__c = 'Approval',
                isDeleted__c = false
            ));
        }

        if (!reposToInsert.isEmpty()) {
            insert reposToInsert;
            List<DocLink__c> linksToInsert = new List<DocLink__c>();
            for (Document_Repo__c r : reposToInsert) {
                linksToInsert.add(new DocLink__c(
                    Document__c = r.Id,
                    Parent_Record__c = String.valueOf(salesBookingId),
                    Deleted__c = false
                ));
            }
            insert linksToInsert;
        }
    }

    @IsTest
    static void testWrappersAndConfigHelpers() {
        Test.startTest();
        // Test InitialDataWrapper defaults and property accessors
        AdditionalParkingController.InitialDataWrapper initWrapper = new AdditionalParkingController.InitialDataWrapper();
        System.assertNotEquals(null, initWrapper.currentlyAssignedParking, 'Assigned list should be initialized');
        System.assertNotEquals(null, initWrapper.availableParking, 'Available list should be initialized');
        System.assertEquals(true, initWrapper.isEligible, 'Default eligibility should be true');
        initWrapper.buildingName = 'Test Building';
        initWrapper.ineligibilityReason = 'None';
        System.assertEquals('Test Building', initWrapper.buildingName);
        System.assertEquals('None', initWrapper.ineligibilityReason);

        // Test SaveResultWrapper constructor and properties
        AdditionalParkingController.SaveResultWrapper saveWrapper = new AdditionalParkingController.SaveResultWrapper(true, 'Success');
        System.assertEquals(true, saveWrapper.isSuccess);
        System.assertEquals('Success', saveWrapper.message);
        System.assertEquals(0, saveWrapper.assignedSlotsCount);

        // Test Config getters
        Decimal vatRate = AdditionalParkingController.getVatRate();
        System.assert(vatRate >= 0, 'VAT rate should be non-negative');
        Test.stopTest();
    }

    @IsTest
    static void testGetInitialData_NullAndNotFound() {
        Test.startTest();
        // Null Id check
        AdditionalParkingController.InitialDataWrapper resultNull = AdditionalParkingController.getInitialData(null);
        System.assertEquals(false, resultNull.isEligible, 'Should be ineligible for null ID');
        System.assert(resultNull.ineligibilityReason.contains('required'), 'Reason should mention ID required');

        // Non-existent Id check
        Id fakeId = 'a0e000000000000AAA';
        AdditionalParkingController.InitialDataWrapper resultFake = AdditionalParkingController.getInitialData(fakeId);
        System.assertEquals(false, resultFake.isEligible, 'Should be ineligible for non-existent ID');
        System.assert(resultFake.ineligibilityReason.contains('not found'), 'Reason should mention record not found');
        Test.stopTest();
    }

    @IsTest
    static void testGetInitialData_SuccessWithAvailableSlots() {
        Sales_Booking__c sb = [SELECT Id, Project__c FROM Sales_Booking__c WHERE Deal_Status__c = 'Under Verification' LIMIT 1];

        // Assign one slot to this SB as existing assigned slot
        Car_Parking__c assignedSlot = new Car_Parking__c(
            Project__c = sb.Project__c,
            Sales_Booking__c = sb.Id,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Sold',
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        insert assignedSlot;

        Test.startTest();
        AdditionalParkingController.InitialDataWrapper res = AdditionalParkingController.getInitialData(sb.Id);
        Test.stopTest();

        System.assertEquals(true, res.isEligible, 'Booking should be eligible');
        System.assertEquals('Tower Alpha', res.buildingName, 'Building name should resolve through Customer Unit');
        System.assertEquals(1, res.currentlyAssignedParking.size(), 'Should have 1 currently assigned parking slot');
        System.assertEquals(assignedSlot.Id, res.currentlyAssignedParking[0].Id);

        // Verify available parking contains available slots
        System.assert(res.availableParking.size() >= 2, 'Should have at least 2 available slots');
        for (Car_Parking__c cp : res.availableParking) {
            System.assertEquals('Available', cp.Parking_Status__c);
        }
    }

    @IsTest
    static void testGetInitialData_NoCustomerUnit() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Project__c proj = [SELECT Id FROM Project__c WHERE Name = 'Main Project' LIMIT 1];

        // Booking with no Customer Unit attached
        Sales_Booking__c sbNoUnit = new Sales_Booking__c(
            Account__c = acc.Id,
            Project__c = proj.Id,
            Deal_Status__c = 'Under Verification'
        );
        insert sbNoUnit;

        Test.startTest();
        AdditionalParkingController.InitialDataWrapper res = AdditionalParkingController.getInitialData(sbNoUnit.Id);
        Test.stopTest();

        System.assertEquals(true, res.isEligible);
        System.assertEquals('', res.buildingName, 'Building name should be blank when no customer unit exists');
    }

    @IsTest
    static void testSaveAdditionalParking_ValidationErrors() {
        Sales_Booking__c sb = [SELECT Id, Project__c FROM Sales_Booking__c WHERE Deal_Status__c = 'Under Verification' LIMIT 1];
        Car_Parking__c availableSlot = [SELECT Id FROM Car_Parking__c WHERE Parking_Status__c = 'Available' AND Parking_Category__c = 'Regular' LIMIT 1];
        Car_Parking__c otherProjSlot = [SELECT Id, Project__c FROM Car_Parking__c WHERE Project__r.Name = 'Other Project' LIMIT 1];
        Car_Parking__c reservedSlot = [SELECT Id FROM Car_Parking__c WHERE Parking_Status__c = 'Reserved' LIMIT 1];

        Test.startTest();

        // 1. Null Sales Booking ID
        try {
            AdditionalParkingController.saveAdditionalParking(null, new List<Id>{ availableSlot.Id }, 35000, 'Test', null, '1');
            System.assert(false, 'Expected exception on null salesBookingId');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('required'), 'Exception message: ' + e.getMessage());
        }

        // 2. Missing both mandatory documents
        try {
            AdditionalParkingController.saveAdditionalParking(sb.Id, new List<Id>{ availableSlot.Id }, 35000, 'Test', null, '1');
            System.assert(false, 'Expected exception on missing documents');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Mandatory attachments missing'), 'Exception message: ' + e.getMessage());
        }

        // 3. Upload only Customer Request Email (missing Approval)
        createMandatoryDocuments(sb.Id, true, false);
        try {
            AdditionalParkingController.saveAdditionalParking(sb.Id, new List<Id>{ availableSlot.Id }, 35000, 'Test', null, '1');
            System.assert(false, 'Expected exception on missing Approval');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Approval'), 'Exception message: ' + e.getMessage());
        }

        // Add Approval document so document validation passes
        createMandatoryDocuments(sb.Id, false, true);

        // 4. Slot belonging to a different Project
        try {
            AdditionalParkingController.saveAdditionalParking(sb.Id, new List<Id>{ otherProjSlot.Id }, 35000, 'Test', null, '1');
            System.assert(false, 'Expected exception on different project slot');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('does not belong to the booking\'s project'), 'Exception message: ' + e.getMessage());
        }

        // 5. Reserved (non-Available) slot
        try {
            AdditionalParkingController.saveAdditionalParking(sb.Id, new List<Id>{ reservedSlot.Id }, 35000, 'Test', null, '1');
            System.assert(false, 'Expected exception on non-available slot');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('no longer available'), 'Exception message: ' + e.getMessage());
        }

        Test.stopTest();
    }

    @IsTest
    static void testSaveAdditionalParking_MissingCustomerRequestEmailOnly() {
        Sales_Booking__c sb = [SELECT Id, Project__c FROM Sales_Booking__c WHERE Deal_Status__c = 'Under Verification' LIMIT 1];
        Car_Parking__c availableSlot = [SELECT Id FROM Car_Parking__c WHERE Parking_Status__c = 'Available' AND Parking_Category__c = 'Regular' LIMIT 1];

        // Upload only Approval document (missing Customer Request Email)
        createMandatoryDocuments(sb.Id, false, true);

        Test.startTest();
        try {
            AdditionalParkingController.saveAdditionalParking(sb.Id, new List<Id>{ availableSlot.Id }, 35000, 'Test', null, '1');
            System.assert(false, 'Expected exception for missing Customer Request Email');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Customer Request Email'), 'Exception message: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testSaveAdditionalParking_SuccessWithSlotSelection() {
        Sales_Booking__c sb = [SELECT Id, Project__c FROM Sales_Booking__c WHERE Deal_Status__c = 'Under Verification' LIMIT 1];
        Car_Parking__c availableSlot = [SELECT Id FROM Car_Parking__c WHERE Parking_Status__c = 'Available' AND Parking_Category__c = 'Regular' LIMIT 1];
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c WHERE Sales_Booking__c = :sb.Id LIMIT 1];

        // Attach mandatory documents
        createMandatoryDocuments(sb.Id, true, true);

        Test.startTest();
        AdditionalParkingController.SaveResultWrapper result = AdditionalParkingController.saveAdditionalParking(
            sb.Id,
            new List<Id>{ availableSlot.Id },
            35000,
            'Customer purchased slot A1',
            null,
            '1'
        );
        Test.stopTest();

        System.assertEquals(true, result.isSuccess, 'Save should succeed');
        System.assertEquals(1, result.assignedSlotsCount, 'Should have 1 assigned slot');

        // Verify Car_Parking__c was updated
        Car_Parking__c updatedSlot = [SELECT Id, Sales_Booking__c, Customer_Unit__c, Parking_Status__c FROM Car_Parking__c WHERE Id = :availableSlot.Id];
        System.assertEquals('Sold', updatedSlot.Parking_Status__c);
        System.assertEquals(sb.Id, updatedSlot.Sales_Booking__c);
        System.assertEquals(cu.Id, updatedSlot.Customer_Unit__c);

        // Verify Sales_Booking__c was updated
        Sales_Booking__c updatedSb = [
            SELECT Id, Additional_Car_Parking_No__c, Additional_Car_Parking_Amount__c, Additional_Car_Parking_Remarks__c 
            FROM Sales_Booking__c 
            WHERE Id = :sb.Id
        ];
        System.assertEquals('1', updatedSb.Additional_Car_Parking_No__c);
        System.assertEquals(35000, updatedSb.Additional_Car_Parking_Amount__c);
        System.assertEquals('Customer purchased slot A1', updatedSb.Additional_Car_Parking_Remarks__c);
    }

    @IsTest
    static void testSaveAdditionalParking_WithContentVersionDocuments() {
        Sales_Booking__c sb = [SELECT Id, Project__c FROM Sales_Booking__c WHERE Deal_Status__c = 'Under Verification' LIMIT 1];
        Car_Parking__c availableSlot = [SELECT Id FROM Car_Parking__c WHERE Parking_Status__c = 'Available' AND Parking_Category__c = 'Regular' LIMIT 1];

        // Create standard Salesforce ContentVersion files instead of S3 DocLink
        ContentVersion cv1 = new ContentVersion(
            Title = 'Customer Request Email',
            PathOnClient = 'Customer_Request_Email.pdf',
            VersionData = Blob.valueOf('Customer request email body'),
            Document_Type__c = 'Customer Request Email'
        );
        ContentVersion cv2 = new ContentVersion(
            Title = 'Approval Document',
            PathOnClient = 'Approval.pdf',
            VersionData = Blob.valueOf('Approval document body'),
            Document_Type__c = 'Approval'
        );
        insert new List<ContentVersion>{ cv1, cv2 };

        List<ContentVersion> insertedCvs = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id IN :new List<Id>{ cv1.Id, cv2.Id }];
        List<ContentDocumentLink> cdls = new List<ContentDocumentLink>();
        for (ContentVersion cv : insertedCvs) {
            cdls.add(new ContentDocumentLink(
                ContentDocumentId = cv.ContentDocumentId,
                LinkedEntityId = sb.Id,
                ShareType = 'V'
            ));
        }
        insert cdls;

        Test.startTest();
        AdditionalParkingController.SaveResultWrapper result = AdditionalParkingController.saveAdditionalParking(
            sb.Id,
            new List<Id>{ availableSlot.Id },
            35000,
            'Slot via ContentVersion docs',
            null,
            '1'
        );
        Test.stopTest();

        System.assertEquals(true, result.isSuccess);
        System.assertEquals(1, result.assignedSlotsCount);
    }

    @IsTest
    static void testSaveAdditionalParking_ExistingSlotAndRemoveAll() {
        Sales_Booking__c sb = [SELECT Id, Project__c FROM Sales_Booking__c WHERE Deal_Status__c = 'Under Verification' LIMIT 1];
        Customer_Unit__c cu = [SELECT Id FROM Customer_Unit__c WHERE Sales_Booking__c = :sb.Id LIMIT 1];

        // Pre-create an assigned slot for this booking where Customer_Unit__c is initially null
        Car_Parking__c assignedSlot = new Car_Parking__c(
            Project__c = sb.Project__c,
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = null,
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Sold',
            List_Price__c = 35000,
            Minimum_Selling_Price__c = 30000
        );
        insert assignedSlot;

        // Attach mandatory documents
        createMandatoryDocuments(sb.Id, true, true);

        Test.startTest();
        // Call save with no newly selected slots to test Customer_Unit mapping on existing slots and fallback count
        AdditionalParkingController.SaveResultWrapper result1 = AdditionalParkingController.saveAdditionalParking(
            sb.Id,
            new List<Id>(),
            35000,
            'Maintaining existing slot',
            null,
            '1'
        );

        // Verify Customer_Unit was populated on existing slot
        Car_Parking__c refreshedSlot = [SELECT Customer_Unit__c FROM Car_Parking__c WHERE Id = :assignedSlot.Id];
        System.assertEquals(cu.Id, refreshedSlot.Customer_Unit__c, 'Customer Unit should be mapped on existing slot');

        // Delete the assigned slot from the DB so booking has 0 slots
        delete assignedSlot;

        // Now test removing all parking (effective count 0, remarks null)
        AdditionalParkingController.SaveResultWrapper result2 = AdditionalParkingController.saveAdditionalParking(
            sb.Id,
            new List<Id>(),
            0,
            '',
            null,
            '0'
        );
        Test.stopTest();

        System.assertEquals(true, result2.isSuccess);
        Sales_Booking__c clearedSb = [
            SELECT Additional_Car_Parking_No__c, Additional_Car_Parking_Amount__c, Additional_Car_Parking_Remarks__c 
            FROM Sales_Booking__c 
            WHERE Id = :sb.Id
        ];
        System.assertEquals(null, clearedSb.Additional_Car_Parking_No__c);
        System.assertEquals(0, clearedSb.Additional_Car_Parking_Amount__c);
        System.assertEquals(null, clearedSb.Additional_Car_Parking_Remarks__c);
    }

    @IsTest
    static void testSaveAdditionalParking_FallbackBranches() {
        Sales_Booking__c sb = [SELECT Id, Project__c FROM Sales_Booking__c WHERE Deal_Status__c = 'Under Verification' LIMIT 1];

        Test.startTest();
        // 1. Test invalid integer string in additionalParkingNo with 0 slots -> triggers TypeException catch block and restricted picklist DmlException
        try {
            AdditionalParkingController.saveAdditionalParking(
                sb.Id,
                new List<Id>(),
                0,
                null,
                null,
                'INVALID_NUMBER'
            );
            System.assert(false, 'Expected AuraHandledException for invalid picklist');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e.getMessage());
        }

        // 2. Pre-set Additional_Car_Parking_No__c on Sales Booking, then call save with no slots and non-zero count
        sb.Additional_Car_Parking_No__c = '2';
        update sb;

        AdditionalParkingController.SaveResultWrapper resExistingCount = AdditionalParkingController.saveAdditionalParking(
            sb.Id,
            new List<Id>(),
            35000,
            'Updated price only',
            null,
            null
        );
        System.assertEquals(true, resExistingCount.isSuccess);
        Test.stopTest();

        Sales_Booking__c updatedSb = [SELECT Additional_Car_Parking_Amount__c FROM Sales_Booking__c WHERE Id = :sb.Id];
        System.assertEquals(35000, updatedSb.Additional_Car_Parking_Amount__c);
    }

    @IsTest
    static void testSaveAdditionalParking_DmlRollbackException() {
        Sales_Booking__c sb = [SELECT Id, Project__c FROM Sales_Booking__c WHERE Deal_Status__c = 'Under Verification' LIMIT 1];
        createMandatoryDocuments(sb.Id, true, true);

        Test.startTest();
        try {
            // Passing an invalid picklist value for Additional_Car_Parking_No__c triggers restricted picklist DmlException
            AdditionalParkingController.saveAdditionalParking(
                sb.Id,
                new List<Id>(),
                35000,
                'Testing Rollback',
                null,
                '999999_Invalid_Picklist_Value'
            );
            System.assert(false, 'Expected DmlException when setting invalid restricted picklist');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e.getMessage(), 'Exception message should be populated');
        }
        Test.stopTest();
    }
}