@IsTest
private class ParkingUploadControllerTest {

    @TestSetup
    static void setupTestData() {
        // Create Projects
        Project__c proj1 = new Project__c(Name = 'Project Alpha');
        Project__c proj2 = new Project__c(Name = 'Project Beta');
        insert new List<Project__c>{ proj1, proj2 };

        // Create Inventory under Project Alpha
        Inventory__c invAlpha1 = new Inventory__c(
            Project__c = proj1.Id,
            Unit_Code__c = 'INV-A1'
        );
        insert invAlpha1;

        // Create Inventories under Project Beta for parking count verification
        Inventory__c invBeta1 = new Inventory__c(Project__c = proj2.Id, Unit_Code__c = 'INV-B1');
        Inventory__c invBeta2 = new Inventory__c(Project__c = proj2.Id, Unit_Code__c = 'INV-B2');
        Inventory__c invBeta3 = new Inventory__c(Project__c = proj2.Id, Unit_Code__c = 'INV-B3');
        Inventory__c invBeta4 = new Inventory__c(Project__c = proj2.Id, Unit_Code__c = 'INV-B4');
        insert new List<Inventory__c>{ invBeta1, invBeta2, invBeta3, invBeta4 };
    }

    @IsTest
    static void testWrappersAndConstructors() {
        Test.startTest();
        ParkingUploadController controller = new ParkingUploadController();
        System.assertNotEquals(null, controller);

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.parkingList = new List<ParkingUploadController.ParkingRowWrapper>();
        payload.inventories = new List<ParkingUploadController.ParkingRowWrapper>();
        System.assertNotEquals(null, payload.parkingList);

        ParkingUploadController.ParkingRowWrapper row = new ParkingUploadController.ParkingRowWrapper();
        row.project = 'Project Alpha';
        row.unitName = 'U-101';
        row.unitCode = 'U-001';
        row.carParkingStatus = 'Available';
        row.parkingStatus = 'Available';
        row.carParkingName = 'CP Name';
        row.carParkingCode = 'CP-001';
        row.listPrice = '40000';
        row.minimumSellingPrice = '30000';
        System.assertEquals('Project Alpha', row.project);
        System.assertEquals('U-101', row.unitName);

        ParkingUploadController.ParkingUpsertResponse resp = new ParkingUploadController.ParkingUpsertResponse();
        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(0, resp.noOfSuccessfulRecords);
        System.assertEquals(0, resp.noOfFailedRecords);
        System.assertNotEquals(null, resp.failedRecords);

        ParkingUploadController.FailedRecordsWrapper failWrapper = new ParkingUploadController.FailedRecordsWrapper();
        failWrapper.recordCode = 'REC-1';
        failWrapper.unitCode = 'U-1';
        failWrapper.errorMessage = 'Some error';
        failWrapper.errorFields.add('Project');
        System.assertEquals('REC-1', failWrapper.recordCode);

        Decimal defaultPrice = ParkingUploadController.getDefaultMinPrice();
        System.assert(defaultPrice > 0, 'Default min price should be greater than zero');
        Test.stopTest();
    }

    @IsTest
    static void testUpsertValidation_EntryValidations() {
        Project__c proj = [SELECT Id FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];

        Test.startTest();
        // 1. Invalid JSON payload throws AuraHandledException
        try {
            ParkingUploadController.upsertParkingInventories('{malformed_json:', proj.Id, 'Upload Parking Inventory');
            System.assert(false, 'Expected AuraHandledException for malformed JSON');
        } catch (AuraHandledException ex) {
            System.assert(ex.getMessage().contains('Error parsing JSON payload') || String.isNotBlank(ex.getMessage()));
        }

        // 2. Empty rows list
        ParkingUploadController.ParkingUpsertResponse resp4 = ParkingUploadController.upsertParkingInventories('{"parkingList":[]}', proj.Id, 'Upload Parking Inventory');
        System.assertNotEquals(null, resp4);
        System.assertEquals(0, resp4.noOfSuccessfulRecords);

        // 3. Unknown operation defaults to Extra Car Parking upload
        ParkingUploadController.ParkingRowWrapper rExtra = new ParkingUploadController.ParkingRowWrapper();
        rExtra.carParkingStatus = 'Unreleased';
        ParkingUploadController.ParkingPayloadWrapper pUnknown = new ParkingUploadController.ParkingPayloadWrapper();
        pUnknown.parkingList = new List<ParkingUploadController.ParkingRowWrapper>{ rExtra };
        ParkingUploadController.ParkingUpsertResponse respUnknown = ParkingUploadController.upsertParkingInventories(JSON.serialize(pUnknown), proj.Id, 'Unknown Operation');
        System.assertEquals(true, respUnknown.isSuccess);

        Test.stopTest();
    }

    @IsTest
    static void testHandleParkingInventoryUpload_ProjectNotFound() {
        Id nonExistentId = 'a0t000000000000AAA';
        String jsonPayload = '{"parkingList":[{"unitName":"INV-A1", "carParkingStatus":"Allocated"}]}';

        Test.startTest();
        try {
            ParkingUploadController.upsertParkingInventories(
                jsonPayload, 
                nonExistentId, 
                'Upload Parking Inventory');
            System.assert(false, 'Expected AuraHandledException for non-existent project');
        } catch (AuraHandledException ex) {
            System.assert(ex.getMessage().contains('Project record not found') || String.isNotBlank(ex.getMessage()));
        }
        Test.stopTest();
    }

    @IsTest
    static void testHandleParkingInventoryUpload_ValidationErrors() {
        Project__c proj = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];

        List<ParkingUploadController.ParkingRowWrapper> rows = new List<ParkingUploadController.ParkingRowWrapper>();

        // Row 1: Blank Unit Name & Blank Car Parking Status
        ParkingUploadController.ParkingRowWrapper r1 = new ParkingUploadController.ParkingRowWrapper();
        rows.add(r1);

        // Row 2: Invalid Car Parking Status (e.g. Unreleased)
        ParkingUploadController.ParkingRowWrapper r2 = new ParkingUploadController.ParkingRowWrapper();
        r2.unitName = 'INV-A1';
        r2.carParkingStatus = 'Unreleased';
        rows.add(r2);

        // Row 3: Another invalid status (e.g. Available)
        ParkingUploadController.ParkingRowWrapper r3 = new ParkingUploadController.ParkingRowWrapper();
        r3.unitName = 'INV-A1';
        r3.carParkingStatus = 'Available';
        rows.add(r3);

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.parkingList = rows;
        String jsonData = JSON.serialize(payload);

        Test.startTest();
        ParkingUploadController.ParkingUpsertResponse resp = ParkingUploadController.upsertParkingInventories(
            jsonData, 
            proj.Id, 
            'Upload Parking Inventory');
        Test.stopTest();

        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(0, resp.noOfSuccessfulRecords);
        System.assertEquals(3, resp.noOfFailedRecords);
        System.assertEquals(3, resp.failedRecords.size());
    }

    @IsTest
    static void testHandleParkingInventoryUpload_AlreadyAssignedInDb() {
        Project__c proj = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];
        Inventory__c inv = [SELECT Id FROM Inventory__c WHERE Project__c = :proj.Id LIMIT 1];

        // Insert existing parking in DB for this inventory
        Car_Parking__c cp = new Car_Parking__c(
            Project__c = proj.Id,
            Inventory__c = inv.Id,
            Parking_Status__c = 'Allocated',
            Minimum_Selling_Price__c = 30000
        );
        insert cp;

        // Try to upload parking inventory for same inventory unit again
        ParkingUploadController.ParkingRowWrapper r = new ParkingUploadController.ParkingRowWrapper();
        r.unitName = 'INV-A1';
        r.carParkingStatus = 'Allocated';

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.parkingList = new List<ParkingUploadController.ParkingRowWrapper>{ r };
        String jsonData = JSON.serialize(payload);

        Test.startTest();
        ParkingUploadController.ParkingUpsertResponse resp = ParkingUploadController.upsertParkingInventories(
            jsonData, 
            proj.Id, 
            'Upload Parking Inventory');
        Test.stopTest();

        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(1, resp.noOfFailedRecords);
        System.assert(resp.failedRecords[0].errorMessage.contains('already assigned to an existing Car Parking record'));
    }

    @IsTest
    static void testHandleParkingInventoryUpload_SuccessScenarios() {
        Project__c projBeta = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Beta' LIMIT 1];

        List<ParkingUploadController.ParkingRowWrapper> rows = new List<ParkingUploadController.ParkingRowWrapper>();

        ParkingUploadController.ParkingRowWrapper r1 = new ParkingUploadController.ParkingRowWrapper();
        r1.unitName = 'INV-B1';
        r1.carParkingStatus = 'Allocated';
        rows.add(r1);

        ParkingUploadController.ParkingRowWrapper r2 = new ParkingUploadController.ParkingRowWrapper();
        r2.unitName = 'INV-B2';
        r2.carParkingStatus = 'Allocated';
        rows.add(r2);

        ParkingUploadController.ParkingRowWrapper r3 = new ParkingUploadController.ParkingRowWrapper();
        r3.unitName = 'INV-B3';
        r3.carParkingStatus = 'Allocated';
        rows.add(r3);

        ParkingUploadController.ParkingRowWrapper r4 = new ParkingUploadController.ParkingRowWrapper();
        r4.unitName = 'INV-B4';
        r4.carParkingStatus = 'Allocated';
        rows.add(r4);

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.inventories = rows;
        String jsonData = JSON.serialize(payload);

        Test.startTest();
        ParkingUploadController.ParkingUpsertResponse resp = ParkingUploadController.upsertParkingInventories(
            jsonData, 
            projBeta.Id, 
            'Upload Parking Inventory');
        Test.stopTest();

        System.assertEquals(true, resp.isSuccess, 'Upload should succeed');
        System.assertEquals(4, resp.noOfSuccessfulRecords);
        System.assertEquals(0, resp.noOfFailedRecords);

        // Verify records in DB
        List<Car_Parking__c> createdSlots = [
            SELECT Id, Parking_Status__c, Inventory__c 
            FROM Car_Parking__c 
            WHERE Project__c = :projBeta.Id 
        ];
        System.assertEquals(4, createdSlots.size());

        for (Car_Parking__c slot : createdSlots) {
            System.assertEquals('Allocated', slot.Parking_Status__c);
            System.assertNotEquals(null, slot.Inventory__c, 'Car Parking should be linked to Inventory');
        }

        // Verify Inventory Parking_slot__c is updated with the allocated count (1 per unit)
        Inventory__c updatedInv = [SELECT Parking_slot__c FROM Inventory__c WHERE Project__c = :projBeta.Id LIMIT 1];
        System.assertEquals(1, updatedInv.Parking_slot__c, 'Each inventory should have 1 allocated parking slot');
    }

    @IsTest
    static void testHandleParkingInventoryUpload_AlternativeFields() {
        Project__c projGamma = new Project__c(Name = 'Project Gamma');
        insert projGamma;

        Inventory__c invG1 = new Inventory__c(Project__c = projGamma.Id, Unit_Code__c = 'INV-G1');
        insert invG1;

        // Use unitCode instead of unitName, and parkingStatus instead of carParkingStatus
        ParkingUploadController.ParkingRowWrapper r = new ParkingUploadController.ParkingRowWrapper();
        r.unitCode = 'INV-G1';
        r.parkingStatus = 'Allocated';

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.parkingList = new List<ParkingUploadController.ParkingRowWrapper>{ r };

        Test.startTest();
        ParkingUploadController.ParkingUpsertResponse resp = ParkingUploadController.upsertParkingInventories(
            JSON.serialize(payload), 
            projGamma.Id, 
            'Upload Parking Inventory'
        );
        Test.stopTest();

        System.assertEquals(true, resp.isSuccess);
        System.assertEquals(1, resp.noOfSuccessfulRecords);
    }

    @IsTest
    static void testHandleParkingInventoryUpload_InventoryValidations() {
        Project__c projBeta = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Beta' LIMIT 1];
        Project__c projAlpha = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];

        // 1. Missing Unit Name
        ParkingUploadController.ParkingRowWrapper rMissing = new ParkingUploadController.ParkingRowWrapper();
        rMissing.carParkingStatus = 'Allocated';

        // 2. Duplicate Unit Name in same file
        ParkingUploadController.ParkingRowWrapper rDup1 = new ParkingUploadController.ParkingRowWrapper();
        rDup1.unitName = 'INV-B1';
        rDup1.carParkingStatus = 'Allocated';

        ParkingUploadController.ParkingRowWrapper rDup2 = new ParkingUploadController.ParkingRowWrapper();
        rDup2.unitName = 'INV-B1';
        rDup2.carParkingStatus = 'Allocated';

        // 3. Unit belonging to different Project (INV-A1 belongs to Project Alpha)
        ParkingUploadController.ParkingRowWrapper rOtherProj = new ParkingUploadController.ParkingRowWrapper();
        rOtherProj.unitName = 'INV-A1';
        rOtherProj.carParkingStatus = 'Allocated';

        // 4. Unit not found at all
        ParkingUploadController.ParkingRowWrapper rNotFound = new ParkingUploadController.ParkingRowWrapper();
        rNotFound.unitName = 'NON_EXISTENT_UNIT';
        rNotFound.carParkingStatus = 'Allocated';

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.parkingList = new List<ParkingUploadController.ParkingRowWrapper>{ rMissing, rDup1, rDup2, rOtherProj, rNotFound };
        String jsonData = JSON.serialize(payload);

        Test.startTest();
        ParkingUploadController.ParkingUpsertResponse resp = ParkingUploadController.upsertParkingInventories(
            jsonData, 
            projBeta.Id, 
            'Upload Parking Inventory');
        Test.stopTest();

        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(5, resp.noOfFailedRecords);

        // Verify specific validation error messages
        Boolean foundMissingErr = false;
        Boolean foundDupErr = false;
        Boolean foundOtherProjErr = false;
        Boolean foundNotFoundErr = false;

        for (ParkingUploadController.FailedRecordsWrapper fr : resp.failedRecords) {
            if (fr.errorMessage.contains('Enter the required field value')) foundMissingErr = true;
            if (fr.errorMessage.contains('Duplicate Unit Name')) foundDupErr = true;
            if (fr.errorMessage.contains('belongs to Project Project Alpha')) foundOtherProjErr = true;
            if (fr.errorMessage.contains('not found under Project Project Beta')) foundNotFoundErr = true;
        }

        System.assert(foundMissingErr, 'Expected required validation error for missing unit name');
        System.assert(foundDupErr, 'Expected duplicate validation error for duplicate unit name in file');
        System.assert(foundOtherProjErr, 'Expected project mismatch error for unit belonging to different project');
        System.assert(foundNotFoundErr, 'Expected not found error for non-existent unit');
    }

    @IsTest
    static void testHandleExtraCarParkingUpload_ProjectNotFound() {
        Id fakeProjectId = 'a0U000000000000AAA';
        String jsonPayload = '{"parkingList":[{"carParkingStatus":"Unreleased"}]}';

        Test.startTest();
        try {
            ParkingUploadController.upsertParkingInventories(
                jsonPayload, 
                fakeProjectId, 
                'Upload Extra Car Parking');
            System.assert(false, 'Expected AuraHandledException for non-existent project');
        } catch (AuraHandledException ex) {
            System.assert(ex.getMessage().contains('Project record not found') || String.isNotBlank(ex.getMessage()));
        }
        Test.stopTest();
    }

    @IsTest
    static void testHandleExtraCarParkingUpload_ValidationErrors() {
        Project__c proj = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];

        List<ParkingUploadController.ParkingRowWrapper> rows = new List<ParkingUploadController.ParkingRowWrapper>();

        // Row 1: Missing Car Parking Status
        ParkingUploadController.ParkingRowWrapper r1 = new ParkingUploadController.ParkingRowWrapper();
        rows.add(r1);

        // Row 2: Status is 'Allocated' (not allowed for Option 2)
        ParkingUploadController.ParkingRowWrapper r2 = new ParkingUploadController.ParkingRowWrapper();
        r2.carParkingStatus = 'Allocated';
        rows.add(r2);

        // Row 3: Status is 'Available' (not allowed for Option 2)
        ParkingUploadController.ParkingRowWrapper r3 = new ParkingUploadController.ParkingRowWrapper();
        r3.carParkingStatus = 'Available';
        rows.add(r3);

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.parkingList = rows;
        String jsonData = JSON.serialize(payload);

        Test.startTest();
        ParkingUploadController.ParkingUpsertResponse resp = ParkingUploadController.upsertParkingInventories(
            jsonData, 
            proj.Id, 
            'Upload Extra Car Parking');
        Test.stopTest();

        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(0, resp.noOfSuccessfulRecords);
        System.assertEquals(3, resp.noOfFailedRecords);
        System.assertEquals(3, resp.failedRecords.size());

        Boolean foundMissingErr = false;
        Boolean foundAllocatedErr = false;
        Boolean foundAvailableErr = false;

        for (ParkingUploadController.FailedRecordsWrapper fr : resp.failedRecords) {
            if (fr.errorMessage.contains('Enter the required field value')) foundMissingErr = true;
            if (fr.errorMessage.contains('Status must be "Unreleased"') && fr.recordCode == 'Allocated') foundAllocatedErr = true;
            if (fr.errorMessage.contains('Status must be "Unreleased"') && fr.recordCode == 'Available') foundAvailableErr = true;
        }

        System.assert(foundMissingErr, 'Expected missing status validation error');
        System.assert(foundAllocatedErr, 'Expected status must be Unreleased error for Allocated');
        System.assert(foundAvailableErr, 'Expected status must be Unreleased error for Available');
    }

    @IsTest
    static void testHandleExtraCarParkingUpload_Success() {
        Project__c proj = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];

        List<ParkingUploadController.ParkingRowWrapper> rows = new List<ParkingUploadController.ParkingRowWrapper>();

        ParkingUploadController.ParkingRowWrapper r1 = new ParkingUploadController.ParkingRowWrapper();
        r1.carParkingStatus = 'Unreleased';
        rows.add(r1);

        ParkingUploadController.ParkingRowWrapper r2 = new ParkingUploadController.ParkingRowWrapper();
        r2.parkingStatus = 'Unreleased';
        rows.add(r2);

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.parkingList = rows;
        String jsonData = JSON.serialize(payload);

        Test.startTest();
        ParkingUploadController.ParkingUpsertResponse resp = ParkingUploadController.upsertParkingInventories(
            jsonData, 
            proj.Id, 
            'Upload Extra Car Parking');
        Test.stopTest();

        System.assertEquals(true, resp.isSuccess, 'Extra car parking upload should succeed');
        System.assertEquals(2, resp.noOfSuccessfulRecords);
        System.assertEquals(0, resp.noOfFailedRecords);

        // Verify records created in DB
        List<Car_Parking__c> createdSlots = [
            SELECT Id, Parking_Status__c, Inventory__c, Project__c, List_Price__c, Minimum_Selling_Price__c
            FROM Car_Parking__c 
            WHERE Project__c = :proj.Id AND Inventory__c = null
        ];
        System.assertEquals(2, createdSlots.size());
        for (Car_Parking__c slot : createdSlots) {
            System.assertEquals('Unreleased', slot.Parking_Status__c);
            System.assertEquals(null, slot.Inventory__c, 'Extra car parking must not have Inventory tagged');
            System.assertEquals(null, slot.List_Price__c, 'List price must be blank');
            System.assertEquals(null, slot.Minimum_Selling_Price__c, 'Min price must be blank');
        }
    }

    @IsTest
    static void testHandleParkingPricingUpload_ProjectNotFound() {
        Id fakeProjectId = 'a0U000000000000AAA';
        String jsonPayload = '{"parkingList":[{"carParkingName":"CP-101", "listPrice":"50000", "minimumSellingPrice":"30000"}]}';

        Test.startTest();
        try {
            ParkingUploadController.upsertParkingInventories(
                jsonPayload, 
                fakeProjectId, 
                'Upload Car Parking Pricing Update');
            System.assert(false, 'Expected AuraHandledException for non-existent project');
        } catch (AuraHandledException ex) {
            System.assert(ex.getMessage().contains('Project record not found') || String.isNotBlank(ex.getMessage()));
        }
        Test.stopTest();
    }

    @IsTest
    static void testHandleParkingPricingUpload_Success() {
        Project__c proj = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];

        Car_Parking__c cp = new Car_Parking__c(
            Project__c = proj.Id,
            Car_Parking_Name__c = 'CP-P1',
            Parking_Category__c = 'Regular',
            Parking_Status__c = 'Unreleased',
            Minimum_Selling_Price__c = 30000,
            List_Price__c = 50000
        );
        insert cp;

        ParkingUploadController.ParkingRowWrapper row = new ParkingUploadController.ParkingRowWrapper();
        row.carParkingName = 'CP-P1';
        row.listPrice = '60000';
        row.minimumSellingPrice = '35000';

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.parkingList = new List<ParkingUploadController.ParkingRowWrapper>{ row };

        Test.startTest();
        ParkingUploadController.ParkingUpsertResponse resp = ParkingUploadController.upsertParkingInventories(
            JSON.serialize(payload),
            proj.Id,
            'Upload Car Parking Pricing Update');
        Test.stopTest();

        System.assertEquals(true, resp.isSuccess, 'Pricing update should succeed');
        System.assertEquals(1, resp.noOfSuccessfulRecords);
        System.assertEquals(0, resp.noOfFailedRecords);

        Car_Parking__c updatedCp = [SELECT List_Price__c, Minimum_Selling_Price__c, Old_List_Price__c, Old_Minimum_Selling_Price__c, Under_Approval__c, Approval_Process_For__c FROM Car_Parking__c WHERE Id = :cp.Id];
        System.assertEquals(50000, updatedCp.Old_List_Price__c);
        System.assertEquals(30000, updatedCp.Old_Minimum_Selling_Price__c);
        System.assertEquals(60000, updatedCp.List_Price__c);
        System.assertEquals(35000, updatedCp.Minimum_Selling_Price__c);
        System.assertEquals(true, updatedCp.Under_Approval__c);
        System.assertEquals('Car Parking Pricing Upload', updatedCp.Approval_Process_For__c);
    }

    @IsTest
    static void testHandleParkingPricingUpload_LookupByIdAndCode() {
        Project__c proj = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];

        Car_Parking__c cp1 = new Car_Parking__c(
            Project__c = proj.Id,
            Car_Parking_Name__c = 'CP-LOOKUP-1',
            Parking_Status__c = 'Unreleased',
            Minimum_Selling_Price__c = 30000,
            List_Price__c = 50000
        );
        Car_Parking__c cp2 = new Car_Parking__c(
            Project__c = proj.Id,
            Car_Parking_Name__c = 'CP-LOOKUP-2',
            Parking_Status__c = 'Unreleased',
            Minimum_Selling_Price__c = 30000,
            List_Price__c = 50000
        );
        insert new List<Car_Parking__c>{ cp1, cp2 };

        // Reload to get Name auto-number
        cp1 = [SELECT Id, Name, Car_Parking_Name__c FROM Car_Parking__c WHERE Id = :cp1.Id];
        cp2 = [SELECT Id, Name, Car_Parking_Name__c FROM Car_Parking__c WHERE Id = :cp2.Id];

        // 1. Match using exact 18-character Id in carParkingCode
        ParkingUploadController.ParkingRowWrapper row1 = new ParkingUploadController.ParkingRowWrapper();
        row1.carParkingCode = String.valueOf(cp1.Id);
        row1.listPrice = '55000';
        row1.minimumSellingPrice = '32000';

        // 2. Match using AutoNumber Name in carParkingCode
        ParkingUploadController.ParkingRowWrapper row2 = new ParkingUploadController.ParkingRowWrapper();
        row2.carParkingCode = cp2.Name;
        row2.listPrice = '58000';
        row2.minimumSellingPrice = '33000';

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.parkingList = new List<ParkingUploadController.ParkingRowWrapper>{ row1, row2 };

        Test.startTest();
        ParkingUploadController.ParkingUpsertResponse resp = ParkingUploadController.upsertParkingInventories(
            JSON.serialize(payload),
            proj.Id,
            'Upload Car Parking Pricing Update'
        );
        Test.stopTest();

        System.assertEquals(true, resp.isSuccess);
        System.assertEquals(2, resp.noOfSuccessfulRecords);
    }

    @IsTest
    static void testHandleParkingPricingUpload_Validations() {
        Project__c proj = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];
        Project__c projBeta = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Beta' LIMIT 1];

        // Create a parking under Project Beta to test project mismatch
        Car_Parking__c cpOther = new Car_Parking__c(
            Project__c = projBeta.Id,
            Car_Parking_Name__c = 'CP-BETA-99',
            Parking_Status__c = 'Unreleased'
        );
        // Create a parking currently pending approval to test pending approval validation
        Car_Parking__c cpPending = new Car_Parking__c(
            Project__c = proj.Id,
            Car_Parking_Name__c = 'CP-PENDING-1',
            Parking_Status__c = 'Unreleased',
            Approval_Status__c = 'Pending Approval',
            Minimum_Selling_Price__c = 30000,
            List_Price__c = 50000
        );
        // Create a parking with Under_Approval__c = true to test active approval process validation
        Car_Parking__c cpUnderApproval = new Car_Parking__c(
            Project__c = proj.Id,
            Car_Parking_Name__c = 'CP-UNDER-APP-1',
            Parking_Status__c = 'Unreleased',
            Under_Approval__c = true,
            Minimum_Selling_Price__c = 30000,
            List_Price__c = 50000
        );
        insert new List<Car_Parking__c>{ cpOther, cpPending, cpUnderApproval };

        // 1. Missing identifier
        ParkingUploadController.ParkingRowWrapper r1 = new ParkingUploadController.ParkingRowWrapper();
        r1.listPrice = '50000';
        r1.minimumSellingPrice = '30000';

        // 2. Parking not found
        ParkingUploadController.ParkingRowWrapper r2 = new ParkingUploadController.ParkingRowWrapper();
        r2.carParkingName = 'NON_EXISTENT_CP';
        r2.listPrice = '50000';
        r2.minimumSellingPrice = '30000';

        // 3. Min price < 30000
        ParkingUploadController.ParkingRowWrapper r3 = new ParkingUploadController.ParkingRowWrapper();
        r3.carParkingName = 'CP-P2';
        r3.listPrice = '50000';
        r3.minimumSellingPrice = '20000';

        // 4. Min price > List price
        ParkingUploadController.ParkingRowWrapper r4 = new ParkingUploadController.ParkingRowWrapper();
        r4.carParkingName = 'CP-P3';
        r4.listPrice = '35000';
        r4.minimumSellingPrice = '40000';

        // 5. Duplicate in file
        ParkingUploadController.ParkingRowWrapper r5a = new ParkingUploadController.ParkingRowWrapper();
        r5a.carParkingName = 'CP-DUP-1';
        r5a.listPrice = '50000';
        r5a.minimumSellingPrice = '35000';

        ParkingUploadController.ParkingRowWrapper r5b = new ParkingUploadController.ParkingRowWrapper();
        r5b.carParkingName = 'CP-DUP-1';
        r5b.listPrice = '50000';
        r5b.minimumSellingPrice = '35000';

        // 6. Belongs to another project
        ParkingUploadController.ParkingRowWrapper r6 = new ParkingUploadController.ParkingRowWrapper();
        r6.carParkingName = 'CP-BETA-99';
        r6.listPrice = '50000';
        r6.minimumSellingPrice = '35000';

        // 7. Currently pending approval for another process
        ParkingUploadController.ParkingRowWrapper r7 = new ParkingUploadController.ParkingRowWrapper();
        r7.carParkingName = 'CP-PENDING-1';
        r7.listPrice = '55000';
        r7.minimumSellingPrice = '35000';

        // 8. Currently under approval
        ParkingUploadController.ParkingRowWrapper r8 = new ParkingUploadController.ParkingRowWrapper();
        r8.carParkingName = 'CP-UNDER-APP-1';
        r8.listPrice = '55000';
        r8.minimumSellingPrice = '35000';

        // 9. Invalid decimal formats and negative list price
        ParkingUploadController.ParkingRowWrapper r9 = new ParkingUploadController.ParkingRowWrapper();
        r9.carParkingName = 'CP-P4';
        r9.listPrice = 'NOT_A_NUMBER';
        r9.minimumSellingPrice = 'NOT_A_NUMBER';

        ParkingUploadController.ParkingRowWrapper r10 = new ParkingUploadController.ParkingRowWrapper();
        r10.carParkingName = 'CP-P5';
        r10.listPrice = '-1000';
        r10.minimumSellingPrice = '35000';

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.parkingList = new List<ParkingUploadController.ParkingRowWrapper>{ r1, r2, r3, r4, r5a, r5b, r6, r7, r8, r9, r10 };

        Test.startTest();
        ParkingUploadController.ParkingUpsertResponse resp = ParkingUploadController.upsertParkingInventories(
            JSON.serialize(payload),
            proj.Id,
            'Upload Car Parking Pricing Update');
        Test.stopTest();

        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(0, resp.noOfSuccessfulRecords);
        System.assertEquals(11, resp.noOfFailedRecords);

        Boolean foundDup = false;
        Boolean foundOtherProj = false;
        Boolean foundUnder30k = false;
        Boolean foundPendingApproval = false;
        Boolean foundUnderApproval = false;
        Boolean foundInvalidNumber = false;
        Boolean foundNegativePrice = false;

        for (ParkingUploadController.FailedRecordsWrapper fr : resp.failedRecords) {
            if (fr.errorMessage.contains('Duplicate Car Parking Name')) foundDup = true;
            if (fr.errorMessage.contains('belongs to Project Project Beta')) foundOtherProj = true;
            if (fr.errorMessage.contains('cannot be less than 30000')) foundUnder30k = true;
            if (fr.errorMessage.contains('currently pending approval for Upload Extra Car Parking')) foundPendingApproval = true;
            if (fr.errorMessage.contains('currently in an active approval process')) foundUnderApproval = true;
            if (fr.errorMessage.contains('must be a valid number')) foundInvalidNumber = true;
            if (fr.errorMessage.contains('must be greater than zero')) foundNegativePrice = true;
        }

        System.assert(foundDup, 'Expected duplicate car parking name error');
        System.assert(foundOtherProj, 'Expected project mismatch error for car parking');
        System.assert(foundUnder30k, 'Expected under 30k error');
        System.assert(foundPendingApproval, 'Expected pending approval error for car parking');
        System.assert(foundUnderApproval, 'Expected under approval error');
        System.assert(foundInvalidNumber, 'Expected valid number error');
        System.assert(foundNegativePrice, 'Expected greater than zero error');
    }

    @IsTest
    static void testAllOrNothing_BatchRollbackOnSingleError() {
        Project__c proj = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];

        // Prepare 2 rows: 1 valid unreleased slot, 1 invalid slot (invalid status)
        ParkingUploadController.ParkingRowWrapper rowValid = new ParkingUploadController.ParkingRowWrapper();
        rowValid.carParkingStatus = 'Unreleased';

        ParkingUploadController.ParkingRowWrapper rowInvalid = new ParkingUploadController.ParkingRowWrapper();
        rowInvalid.carParkingStatus = 'Invalid_Status';

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.parkingList = new List<ParkingUploadController.ParkingRowWrapper>{ rowValid, rowInvalid };

        Integer initialCount = [SELECT COUNT() FROM Car_Parking__c WHERE Project__c = :proj.Id];

        Test.startTest();
        ParkingUploadController.ParkingUpsertResponse resp = ParkingUploadController.upsertParkingInventories(
            JSON.serialize(payload),
            proj.Id,
            'Upload Extra Car Parking'
        );
        Test.stopTest();

        // Verify all-or-nothing: 0 records inserted, 1 failed reported
        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(0, resp.noOfSuccessfulRecords);
        System.assertEquals(1, resp.noOfFailedRecords);

        Integer finalCount = [SELECT COUNT() FROM Car_Parking__c WHERE Project__c = :proj.Id];
        System.assertEquals(initialCount, finalCount, 'Zero records should be inserted when any row in batch fails');
    }

    @IsTest
    static void testHandleParkingPricingUpload_AmbiguousCarParking() {
        Project__c proj = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];

        // Create two Car Parking records with the exact same Car_Parking_Name__c
        Car_Parking__c cpDup1 = new Car_Parking__c(
            Project__c = proj.Id,
            Car_Parking_Name__c = 'CP-PRICE-AMBIGUOUS',
            Parking_Status__c = 'Unreleased',
            List_Price__c = 40000,
            Minimum_Selling_Price__c = 30000
        );
        Car_Parking__c cpDup2 = new Car_Parking__c(
            Project__c = proj.Id,
            Car_Parking_Name__c = 'CP-PRICE-AMBIGUOUS',
            Parking_Status__c = 'Unreleased',
            List_Price__c = 40000,
            Minimum_Selling_Price__c = 30000
        );
        insert new List<Car_Parking__c>{ cpDup1, cpDup2 };

        ParkingUploadController.ParkingRowWrapper row = new ParkingUploadController.ParkingRowWrapper();
        row.carParkingName = 'CP-PRICE-AMBIGUOUS';
        row.listPrice = '50000';
        row.minimumSellingPrice = '35000';

        ParkingUploadController.ParkingPayloadWrapper payload = new ParkingUploadController.ParkingPayloadWrapper();
        payload.parkingList = new List<ParkingUploadController.ParkingRowWrapper>{ row };

        Test.startTest();
        ParkingUploadController.ParkingUpsertResponse resp = ParkingUploadController.upsertParkingInventories(
            JSON.serialize(payload),
            proj.Id,
            'Upload Car Parking Pricing Update'
        );
        Test.stopTest();

        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(1, resp.noOfFailedRecords);
        System.assert(resp.failedRecords[0].errorMessage.contains('Ambiguous Car Parking'), 'Expected Ambiguous Car Parking error');
    }
}