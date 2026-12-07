@IsTest
private class ParkingHandoverControllerTest {

    @TestSetup
    static void setupTestData() {
        // Create Account
        Account acc = new Account(Name = 'Handover Test Account');
        insert acc;

        // Create Projects
        Project__c proj1 = new Project__c(Name = 'Project Alpha');
        Project__c proj2 = new Project__c(Name = 'Project Beta');
        insert new List<Project__c>{ proj1, proj2 };

        // Create Buildings
        Building__c bld1 = new Building__c(Name = 'Building Alpha', Project__c = proj1.Id);
        Building__c bld2 = new Building__c(Name = 'Building Beta', Project__c = proj2.Id);
        insert new List<Building__c>{ bld1, bld2 };

        // Create Car Parking records under Project Alpha
        Car_Parking__c cp1 = new Car_Parking__c(
            Project__c = proj1.Id,
            Car_Parking_Name__c = 'CP-H1',
            Parking_Status__c = 'Allocated'
        );
        Car_Parking__c cp2 = new Car_Parking__c(
            Project__c = proj1.Id,
            Car_Parking_Name__c = 'CP-H2',
            Parking_Status__c = 'Allocated'
        );
        // Create Car Parking record under Project Beta
        Car_Parking__c cpBeta = new Car_Parking__c(
            Project__c = proj2.Id,
            Car_Parking_Name__c = 'CP-BETA',
            Parking_Status__c = 'Allocated'
        );
        insert new List<Car_Parking__c>{ cp1, cp2, cpBeta };
    }

    private static String getActivePicklistValue(Schema.SObjectField field, String fallback) {
        for (Schema.PicklistEntry pe : field.getDescribe().getPicklistValues()) {
            if (pe.isActive()) return pe.getValue();
        }
        return fallback;
    }

    @IsTest
    static void testWrappersAndConstructors() {
        Test.startTest();
        ParkingHandoverController controller = new ParkingHandoverController();
        System.assertNotEquals(null, controller);

        ParkingHandoverController.HandoverPayloadWrapper payload = new ParkingHandoverController.HandoverPayloadWrapper();
        payload.parkingList = new List<ParkingHandoverController.HandoverRowWrapper>();
        payload.inventories = new List<ParkingHandoverController.HandoverRowWrapper>();
        System.assertNotEquals(null, payload.parkingList);

        ParkingHandoverController.HandoverRowWrapper row = new ParkingHandoverController.HandoverRowWrapper();
        row.carParkingName = 'CP-H1';
        row.carParkingCode = 'CP-H1';
        row.name = 'CP-H1';
        row.parkingType = 'Single';
        row.type = 'Single';
        row.parkingCategory = 'Regular';
        row.category = 'Regular';
        row.parkingFloor = 'B1';
        row.floor = 'B1';
        System.assertEquals('CP-H1', row.carParkingName);

        ParkingHandoverController.ParkingUpsertResponse resp = new ParkingHandoverController.ParkingUpsertResponse();
        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(0, resp.noOfSuccessfulRecords);
        System.assertEquals(0, resp.noOfFailedRecords);
        System.assertNotEquals(null, resp.failedRecords);

        ParkingHandoverController.FailedRecordsWrapper failWrapper = new ParkingHandoverController.FailedRecordsWrapper();
        failWrapper.recordCode = 'REC-1';
        failWrapper.unitCode = 'U-1';
        failWrapper.errorMessage = 'Some error';
        failWrapper.errorFields.add('Car Parking Name');
        System.assertEquals('REC-1', failWrapper.recordCode);
        Test.stopTest();
    }

    @IsTest
    static void testUpsertValidation_EntryValidations() {
        Project__c proj = [SELECT Id FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];

        Test.startTest();
        // 1. Malformed JSON payload throws AuraHandledException
        try {
            ParkingHandoverController.upsertHandoverParkingInventories('{malformed_json:', proj.Id, true, true);
            System.assert(false, 'Expected AuraHandledException for malformed JSON');
        } catch (AuraHandledException ex) {
            System.assert(ex.getMessage().contains('Error parsing JSON payload') || String.isNotBlank(ex.getMessage()));
        }

        // 2. Non-existent Project ID throws AuraHandledException
        try {
            ParkingHandoverController.upsertHandoverParkingInventories('{"parkingList":[{"carParkingName":"CP-H1"}]}', 'a0U000000000000AAA', true, true);
            System.assert(false, 'Expected AuraHandledException for non-existent project');
        } catch (AuraHandledException ex) {
            System.assert(ex.getMessage().contains('Project record not found') || String.isNotBlank(ex.getMessage()));
        }

        // 3. Empty rows list
        ParkingHandoverController.ParkingUpsertResponse respEmpty = ParkingHandoverController.upsertHandoverParkingInventories('{"parkingList":[]}', proj.Id, true, true);
        System.assertEquals(false, respEmpty.isSuccess);

        Test.stopTest();
    }

    @IsTest
    static void testHandleHandoverUpload_Success() {
        Project__c proj = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];
        Car_Parking__c cp1 = [SELECT Id, Name, Car_Parking_Name__c FROM Car_Parking__c WHERE Car_Parking_Name__c = 'CP-H1' LIMIT 1];

        String validType = getActivePicklistValue(Car_Parking__c.Parking_Type__c, 'Single');
        String validCategory = getActivePicklistValue(Car_Parking__c.Parking_Category__c, 'Regular');

        // Test matching by Car_Parking_Name__c
        ParkingHandoverController.HandoverRowWrapper row1 = new ParkingHandoverController.HandoverRowWrapper();
        row1.carParkingName = cp1.Car_Parking_Name__c;
        row1.parkingType = validType;
        row1.parkingCategory = validCategory;
        row1.parkingFloor = 'Ground Floor';

        ParkingHandoverController.HandoverPayloadWrapper payload = new ParkingHandoverController.HandoverPayloadWrapper();
        payload.parkingList = new List<ParkingHandoverController.HandoverRowWrapper>{ row1 };

        Test.startTest();
        ParkingHandoverController.ParkingUpsertResponse resp = ParkingHandoverController.upsertHandoverParkingInventories(
            JSON.serialize(payload),
            proj.Id,
            true,
            true
        );
        Test.stopTest();

        System.assertEquals(true, resp.isSuccess, 'Handover update should succeed');
        System.assertEquals(1, resp.noOfSuccessfulRecords);
        System.assertEquals(0, resp.noOfFailedRecords);

        Car_Parking__c updatedCp = [SELECT Parking_Type__c, Parking_Category__c, Parking_Floor__c FROM Car_Parking__c WHERE Id = :cp1.Id];
        System.assertEquals(validType, updatedCp.Parking_Type__c);
        System.assertEquals(validCategory, updatedCp.Parking_Category__c);
        System.assertEquals('Ground Floor', updatedCp.Parking_Floor__c);
    }

    @IsTest
    static void testHandleHandoverUpload_AlternativeFieldsAndMatchById() {
        Project__c proj = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];
        Car_Parking__c cp1 = [SELECT Id, Name, Car_Parking_Name__c FROM Car_Parking__c WHERE Car_Parking_Name__c = 'CP-H1' LIMIT 1];
        Car_Parking__c cp2 = [SELECT Id, Name, Car_Parking_Name__c FROM Car_Parking__c WHERE Car_Parking_Name__c = 'CP-H2' LIMIT 1];

        String validType = getActivePicklistValue(Car_Parking__c.Parking_Type__c, 'Single');
        String validCategory = getActivePicklistValue(Car_Parking__c.Parking_Category__c, 'Regular');

        // Row 1: Match by exact 18-digit Id using carParkingCode, and use alternative fields (type, category, floor)
        ParkingHandoverController.HandoverRowWrapper row1 = new ParkingHandoverController.HandoverRowWrapper();
        row1.carParkingCode = String.valueOf(cp1.Id);
        row1.type = validType;
        row1.category = validCategory;
        row1.floor = 'Basement 1';

        // Row 2: Match by AutoNumber Name using 'name', and use alternative fields
        ParkingHandoverController.HandoverRowWrapper row2 = new ParkingHandoverController.HandoverRowWrapper();
        row2.name = cp2.Name;
        row2.type = validType;
        row2.category = validCategory;
        row2.floor = 'Basement 2';

        // Use payload.inventories instead of payload.parkingList
        ParkingHandoverController.HandoverPayloadWrapper payload = new ParkingHandoverController.HandoverPayloadWrapper();
        payload.inventories = new List<ParkingHandoverController.HandoverRowWrapper>{ row1, row2 };

        Test.startTest();
        ParkingHandoverController.ParkingUpsertResponse resp = ParkingHandoverController.upsertHandoverParkingInventories(
            JSON.serialize(payload),
            proj.Id,
            true,
            true
        );
        Test.stopTest();

        System.assertEquals(true, resp.isSuccess);
        System.assertEquals(2, resp.noOfSuccessfulRecords);
        System.assertEquals(0, resp.noOfFailedRecords);

        Car_Parking__c updated1 = [SELECT Parking_Floor__c FROM Car_Parking__c WHERE Id = :cp1.Id];
        Car_Parking__c updated2 = [SELECT Parking_Floor__c FROM Car_Parking__c WHERE Id = :cp2.Id];
        System.assertEquals('Basement 1', updated1.Parking_Floor__c);
        System.assertEquals('Basement 2', updated2.Parking_Floor__c);
    }

    @IsTest
    static void testHandleHandoverUpload_MandatoryFieldsValidation() {
        Project__c proj = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];
        Car_Parking__c cp1 = [SELECT Id, Name, Car_Parking_Name__c FROM Car_Parking__c WHERE Car_Parking_Name__c = 'CP-H1' LIMIT 1];

        String validType = getActivePicklistValue(Car_Parking__c.Parking_Type__c, 'Single');
        String validCategory = getActivePicklistValue(Car_Parking__c.Parking_Category__c, 'Regular');

        List<ParkingHandoverController.HandoverRowWrapper> rows = new List<ParkingHandoverController.HandoverRowWrapper>();

        // Missing Parking Type
        ParkingHandoverController.HandoverRowWrapper rowNoType = new ParkingHandoverController.HandoverRowWrapper();
        rowNoType.carParkingName = cp1.Car_Parking_Name__c;
        rowNoType.parkingCategory = validCategory;
        rowNoType.parkingFloor = 'B1';
        rows.add(rowNoType);

        // Missing Parking Category
        ParkingHandoverController.HandoverRowWrapper rowNoCat = new ParkingHandoverController.HandoverRowWrapper();
        rowNoCat.carParkingName = cp1.Car_Parking_Name__c;
        rowNoCat.parkingType = validType;
        rowNoCat.parkingFloor = 'B1';
        rows.add(rowNoCat);

        // Missing Parking Floor
        ParkingHandoverController.HandoverRowWrapper rowNoFloor = new ParkingHandoverController.HandoverRowWrapper();
        rowNoFloor.carParkingName = cp1.Car_Parking_Name__c;
        rowNoFloor.parkingType = validType;
        rowNoFloor.parkingCategory = validCategory;
        rows.add(rowNoFloor);

        // Missing Car Parking Name
        ParkingHandoverController.HandoverRowWrapper rowNoName = new ParkingHandoverController.HandoverRowWrapper();
        rowNoName.parkingType = validType;
        rowNoName.parkingCategory = validCategory;
        rowNoName.parkingFloor = 'B1';
        rows.add(rowNoName);

        ParkingHandoverController.HandoverPayloadWrapper payload = new ParkingHandoverController.HandoverPayloadWrapper();
        payload.parkingList = rows;

        Test.startTest();
        ParkingHandoverController.ParkingUpsertResponse resp = ParkingHandoverController.upsertHandoverParkingInventories(
            JSON.serialize(payload),
            proj.Id,
            true,
            true
        );
        Test.stopTest();

        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(4, resp.noOfFailedRecords);

        Boolean foundTypeErr = false;
        Boolean foundCatErr = false;
        Boolean foundFloorErr = false;
        Boolean foundNameErr = false;

        for (ParkingHandoverController.FailedRecordsWrapper fr : resp.failedRecords) {
            if (fr.errorFields.contains('Parking Type')) foundTypeErr = true;
            if (fr.errorFields.contains('Parking Category')) foundCatErr = true;
            if (fr.errorFields.contains('Parking Floor')) foundFloorErr = true;
            if (fr.errorFields.contains('Car Parking Name')) foundNameErr = true;
        }

        System.assert(foundTypeErr, 'Expected Parking Type required error');
        System.assert(foundCatErr, 'Expected Parking Category required error');
        System.assert(foundFloorErr, 'Expected Parking Floor required error');
        System.assert(foundNameErr, 'Expected Car Parking Name required error');
    }

    @IsTest
    static void testHandleHandoverUpload_ValidationErrors() {
        Project__c projAlpha = [SELECT Id, Name FROM Project__c WHERE Name = 'Project Alpha' LIMIT 1];
        Car_Parking__c cp1 = [SELECT Id, Name, Car_Parking_Name__c FROM Car_Parking__c WHERE Car_Parking_Name__c = 'CP-H1' LIMIT 1];

        String validType = getActivePicklistValue(Car_Parking__c.Parking_Type__c, 'Single');
        String validCategory = getActivePicklistValue(Car_Parking__c.Parking_Category__c, 'Regular');

        List<ParkingHandoverController.HandoverRowWrapper> rows = new List<ParkingHandoverController.HandoverRowWrapper>();

        // Row 1: Invalid Parking Type
        ParkingHandoverController.HandoverRowWrapper rowInvalidType = new ParkingHandoverController.HandoverRowWrapper();
        rowInvalidType.carParkingName = cp1.Car_Parking_Name__c;
        rowInvalidType.parkingType = 'INVALID_TYPE_XYZ_123';
        rowInvalidType.parkingCategory = validCategory;
        rowInvalidType.parkingFloor = 'B1';
        rows.add(rowInvalidType);

        // Row 2: Invalid Parking Category
        ParkingHandoverController.HandoverRowWrapper rowInvalidCat = new ParkingHandoverController.HandoverRowWrapper();
        rowInvalidCat.carParkingName = cp1.Car_Parking_Name__c;
        rowInvalidCat.parkingType = validType;
        rowInvalidCat.parkingCategory = 'INVALID_CATEGORY_ABC_999';
        rowInvalidCat.parkingFloor = 'B1';
        rows.add(rowInvalidCat);

        // Row 3 & 4: Duplicate in file
        ParkingHandoverController.HandoverRowWrapper rowDup1 = new ParkingHandoverController.HandoverRowWrapper();
        rowDup1.carParkingName = 'CP-DUP';
        rowDup1.parkingType = validType;
        rowDup1.parkingCategory = validCategory;
        rowDup1.parkingFloor = 'B1';
        rows.add(rowDup1);

        ParkingHandoverController.HandoverRowWrapper rowDup2 = new ParkingHandoverController.HandoverRowWrapper();
        rowDup2.carParkingName = 'CP-DUP';
        rowDup2.parkingType = validType;
        rowDup2.parkingCategory = validCategory;
        rowDup2.parkingFloor = 'B1';
        rows.add(rowDup2);

        // Row 5: Belongs to Project Beta
        ParkingHandoverController.HandoverRowWrapper rowOtherProj = new ParkingHandoverController.HandoverRowWrapper();
        rowOtherProj.carParkingName = 'CP-BETA';
        rowOtherProj.parkingType = validType;
        rowOtherProj.parkingCategory = validCategory;
        rowOtherProj.parkingFloor = 'B1';
        rows.add(rowOtherProj);

        // Row 6: Non-existent Car Parking Name
        ParkingHandoverController.HandoverRowWrapper rowNonExistent = new ParkingHandoverController.HandoverRowWrapper();
        rowNonExistent.carParkingName = 'DOES_NOT_EXIST_SLOT';
        rowNonExistent.parkingType = validType;
        rowNonExistent.parkingCategory = validCategory;
        rowNonExistent.parkingFloor = 'B1';
        rows.add(rowNonExistent);

        ParkingHandoverController.HandoverPayloadWrapper payload = new ParkingHandoverController.HandoverPayloadWrapper();
        payload.parkingList = rows;

        Test.startTest();
        ParkingHandoverController.ParkingUpsertResponse resp = ParkingHandoverController.upsertHandoverParkingInventories(
            JSON.serialize(payload),
            projAlpha.Id,
            true,
            true
        );
        Test.stopTest();

        System.assertEquals(false, resp.isSuccess);
        System.assertEquals(0, resp.noOfSuccessfulRecords);
        System.assertEquals(6, resp.noOfFailedRecords);

        Boolean foundInvalidType = false;
        Boolean foundInvalidCat = false;
        Boolean foundDuplicate = false;
        Boolean foundOtherProj = false;
        Boolean foundNonExistent = false;

        for (ParkingHandoverController.FailedRecordsWrapper fr : resp.failedRecords) {
            if (fr.errorMessage.contains('Invalid Parking Type')) foundInvalidType = true;
            if (fr.errorMessage.contains('Invalid Parking Category')) foundInvalidCat = true;
            if (fr.errorMessage.contains('Duplicate Car Parking Name')) foundDuplicate = true;
            if (fr.errorMessage.contains('belongs to Project Project Beta')) foundOtherProj = true;
            if (fr.errorMessage.contains('not found under Project Project Alpha')) foundNonExistent = true;
        }

        System.assert(foundInvalidType, 'Expected Invalid Parking Type validation error');
        System.assert(foundInvalidCat, 'Expected Invalid Parking Category validation error');
        System.assert(foundDuplicate, 'Expected Duplicate Car Parking Name error');
        System.assert(foundOtherProj, 'Expected Project mismatch error');
        System.assert(foundNonExistent, 'Expected Not found under Project error');
    }
}