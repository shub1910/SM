@isTest
public class DataImportExportControlerTest {

    @isTest
    static void testHandleDMLOperationInsert() {
        Account acc = new Account(Name = 'Test Account Insert');
        List<SObject> records = new List<SObject>{ acc };
        Test.startTest();
        DataImportExportControler.handleDMLOperation(records, 'Insert', 'Account');
        Test.stopTest();
    }

    @isTest
    static void testHandleDMLOperationUpdate() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        acc.Name = 'Updated Account';
        List<SObject> records = new List<SObject>{ acc };
        Test.startTest();
        DataImportExportControler.handleDMLOperation(records, 'Update', 'Account');
        Test.stopTest();
    }

    @isTest
    static void testHandleDMLOperationUpsert() {
        Account acc = new Account(Name = 'Test Account Upsert');
        List<SObject> records = new List<SObject>{ acc };
        Test.startTest();
        DataImportExportControler.handleDMLOperation(records, 'Upsert', 'Account');
        Test.stopTest();
    }

    @isTest
    static void testGetOptions() {
        // Insert sample metadata records if necessary or mock them
        // Simulating a metadata record (assuming you have such permission or mocks enabled)
        // Otherwise, this just runs the logic without error
        Test.startTest();
        DataImportExportControler.getOptions();
        Test.stopTest();
    }

    @isTest
    static void testGetFieldData() {
        Account acc = new Account(Name = 'Query Test');
        insert acc;
        String query = 'SELECT Id, Name FROM Account WHERE Id = \'' + acc.Id + '\'';
        Test.startTest();
        DataImportExportControler.getFieldData(query);
        Test.stopTest();
    }
}