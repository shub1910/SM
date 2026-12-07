@isTest
private class InventoryFileUploadControllerTest {
    
    @testSetup
    static void setupTestData() {
        // Create Project
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;

        // Create Building
        Building__c building = new Building__c(Name = 'Test Building', Project__c = project.Id);
        insert building;

        // Create Floors
        List<Floor__c> floors = new List<Floor__c>{
            new Floor__c(Name = 'First Floor', Alias__c = 'Test-001', Floor_Code__c = '01', Building__c = building.Id),
            new Floor__c(Name = 'Second Floor', Alias__c = 'Test-002', Floor_Code__c = '02', Building__c = building.Id)
        };
        insert floors;
        
        
         InventoryFileUploadController.FailedRecordsWrapper failedRecord = new InventoryFileUploadController.FailedRecordsWrapper();
        failedRecord.unitCode = 'UNIT-123';
        failedRecord.errorFields = new List<String>{'Floor__c', 'Salesperson__c'};
        failedRecord.errorMessage = 'Missing required fields';

        // Create and populate InventoryUpsertResponse
        InventoryFileUploadController.InventoryUpsertResponse response = new InventoryFileUploadController.InventoryUpsertResponse();
        response.isSuccess = false;
        response.noOfSuccessRecords = 0;
        response.noOfFailedRecords = 1;
        response.noOfSuccessfulRecords = 0;
        response.apexError = 'Some Apex error';
        response.failedRecords = new List<InventoryFileUploadController.FailedRecordsWrapper>{failedRecord};

    }

    @isTest
    static void testUpsertInventories() {
        // Get a test building
        Building__c bldg = [SELECT Id FROM Building__c LIMIT 1];

        String jsonStr = '{"inventories": [' +
            '{"Floor": "First Floor", "Area (Sqft)": "1200", "Token Amount":"25000", "Unit Code":"Test-Class-01"},' +
            '{"Floor": "Second Floor", "Area (Sqft)": "1350", "Token Amount":"25000", "Unit Code":"Test-Class-02"}' +
        ']}';

        Test.startTest();
        InventoryFileUploadController.InventoryUpsertResponse response = 
            InventoryFileUploadController.upsertInventories(jsonStr, bldg.Id, 'Insert');
        Test.stopTest();

        System.assertEquals(true, response.isSuccess);
        System.assertEquals(2, response.noOfSuccessfulRecords);
        System.assertEquals(0, response.noOfFailedRecords);
    }
    @isTest
    static void testCastValueAllTypes() {
        // Decimal types
        Object currencyVal = InventoryFileUploadController.castValue('1234.56', Schema.DisplayType.CURRENCY);
        System.assertEquals(Decimal.valueOf('1234.56'), currencyVal);

        Object doubleVal = InventoryFileUploadController.castValue('9876.54', Schema.DisplayType.DOUBLE);
        System.assertEquals(Decimal.valueOf('9876.54'), doubleVal);

        Object percentVal = InventoryFileUploadController.castValue('12.34', Schema.DisplayType.PERCENT);
        System.assertEquals(Decimal.valueOf('12.34'), percentVal);

        // Integer
        Object intVal = InventoryFileUploadController.castValue('42', Schema.DisplayType.INTEGER);
        System.assertEquals(42, intVal);

        // Date (use Date.today().format() to ensure correct locale format)
        Date today = Date.today();
        String todayStr = today.format();  // formatted as per current user's locale
        Object dateVal = InventoryFileUploadController.castValue(todayStr, Schema.DisplayType.DATE);
        System.assertEquals(today, dateVal);

        // Datetime (use Datetime.now().format())
        Datetime now = Datetime.now();
        String nowStr = now.format('yyyy-MM-dd HH:mm:ss');  // format compatible with valueOfGmt
        Object dateTimeVal = InventoryFileUploadController.castValue(nowStr, Schema.DisplayType.DATETIME);
        System.assertEquals(Datetime.valueOfGmt(nowStr), dateTimeVal);

        // Boolean
        Object boolTrue = InventoryFileUploadController.castValue('true', Schema.DisplayType.BOOLEAN);
        System.assertEquals(true, boolTrue);

        Object boolFalse = InventoryFileUploadController.castValue('false', Schema.DisplayType.BOOLEAN);
        System.assertEquals(false, boolFalse);

        // Unknown type (String fallback)
        Object stringVal = InventoryFileUploadController.castValue('Test String', Schema.DisplayType.STRING);
        System.assertEquals('Test String', stringVal);

        // Null input
        Object nullVal = InventoryFileUploadController.castValue(null, Schema.DisplayType.STRING);
        System.assertEquals(null, nullVal);
    }
}