@isTest
public class TASAllocationControllerTest {

    @testSetup
    static void setupData() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        Project__c testProject = new Project__c(Name = 'Test Project');
        insert testProject;

        Sales_Booking__c sb = new Sales_Booking__c(); 
        insert sb;
        
        Building__c testBuilding = new Building__c(
            Name = 'Test Building',
            Project__c = testProject.Id
        );
        insert testBuilding;
        
        Inventory__c testInventory = new Inventory__c(
            Project__c = testProject.Id,
            Building__c = testBuilding.Id,
            Unit_Name__c = 'Test Unit',
            Unit_Price_Number__c = 1000000,
            Usage_Type__c = 'Residential',
            Unit_Code__c = 'TEST-001',
            Token_Amount_Number__c = 10000, 
            Generic_Inventory__c = true,
            Inventory_Status__c = 'Pre-Reserved'
        );
        insert testInventory;

        Customer_Unit__c testCustomerUnit = new Customer_Unit__c(
            Name = 'Test Customer Unit',
            Sales_Booking__c = sb.Id,
            Inventory__c = testInventory.Id,
            Account__c = testAccount.Id,
            Project__c = testProject.Id
        );
        insert testCustomerUnit;

        Receipt__c receipt = new Receipt__c(
            Payment_ReferenceId__c = 'REF-12345',
            Customer_Unit__c = testCustomerUnit.Id
        );
        insert receipt;
    }

    @isTest
    static void testInsertTASRecordsSuccess() {
        Customer_Unit__c unit = [SELECT Name FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c sb = [SELECT Name FROM Sales_Booking__c LIMIT 1];
        Receipt__c rec = [SELECT Payment_ReferenceId__c FROM Receipt__c LIMIT 1];

        List<Map<String, Object>> dataList = new List<Map<String, Object>>();
        Map<String, Object> row1 = new Map<String, Object>{
            'BuildingName' => 'Test Building',
            'UnitNumber' => unit.Name,
            'SBNumber' => sb.Name,
            'PropertyType' => 'Unit',
            'Amount' => '1500.50',
            'Currency' => 'AED',
            'Date' => '2026-03-04',
            'PaymentType' => 'INFLOW',
            'SubType' => 'Unit Registration',
            'PaymentRef' => rec.Payment_ReferenceId__c
        };
        dataList.add(row1);
        
        String jsonString = JSON.serialize(dataList);

        Test.startTest();
        TASAllocationController.FileUpsertResponse response = TASAllocationController.insertTASRecords(jsonString, false);
        Test.stopTest();

        System.assertEquals(true, response.isSuccess, 'Should succeed since all data matches');
        System.assertEquals(1, response.noOfSuccessRecords);
    }

    @isTest
    static void testValidationAndFailurePaths() {
        Customer_Unit__c unit = [SELECT Name FROM Customer_Unit__c LIMIT 1];
        Receipt__c rec = [SELECT Payment_ReferenceId__c FROM Receipt__c LIMIT 1];

        List<Map<String, Object>> dataList = new List<Map<String, Object>>();
        
        // Blank row that will fail amount, payment ref, and unit checks
        Map<String, Object> badRow = new Map<String, Object>{
            'UnitNumber' => '',
            'Amount' => '',
            'PaymentRef' => ''
        };
        dataList.add(badRow);

        // Row that will fail SB Match validation
        Map<String, Object> mismatchRow = new Map<String, Object>{
            'UnitNumber' => unit.Name,
            'SBNumber' => 'FakeSBNumber',
            'PaymentRef' => rec.Payment_ReferenceId__c,
            'Amount' => '1500'
        };
        dataList.add(mismatchRow);

        Test.startTest();
        TASAllocationController.FileUpsertResponse response = TASAllocationController.insertTASRecords(JSON.serialize(dataList), false);
        Test.stopTest();

        System.assertEquals(2, response.noOfFailedRecords);
        System.assertEquals(false, response.isSuccess);
    }

    @isTest
    static void testValidationOnly() {
        Customer_Unit__c unit = [SELECT Name FROM Customer_Unit__c LIMIT 1];
        Sales_Booking__c sb = [SELECT Name FROM Sales_Booking__c LIMIT 1];
        Receipt__c rec = [SELECT Payment_ReferenceId__c FROM Receipt__c LIMIT 1];

        List<Map<String, Object>> dataList = new List<Map<String, Object>>();
        Map<String, Object> row1 = new Map<String, Object>{
            'BuildingName' => 'Test Building',
            'UnitNumber' => unit.Name,
            'SBNumber' => sb.Name,
            'PropertyType' => 'Unit',
            'Amount' => '1500.50',
            'Currency' => 'AED',
            'Date' => '2026-03-04',
            'PaymentType' => 'INFLOW',
            'SubType' => 'Unit Registration',
            'PaymentRef' => rec.Payment_ReferenceId__c
        };
        dataList.add(row1);
        
        Test.startTest();
        TASAllocationController.FileUpsertResponse response = TASAllocationController.insertTASRecords(JSON.serialize(dataList), true);
        Test.stopTest();

        // The controller explicitly sets isSuccess = false if isValidateOnly = true.
        // So we assert no failed records, and isSuccess = false.
        System.assertEquals(0, response.noOfFailedRecords, 'There should be no validation errors');
        System.assertEquals(0, response.noOfSuccessRecords, 'Should have 0 successful validation records since it did not insert');
        System.assertEquals(false, response.isSuccess, 'isSuccess is false in validate only mode');
    }
}