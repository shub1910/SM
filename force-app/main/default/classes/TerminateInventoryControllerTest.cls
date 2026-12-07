@isTest
public class TerminateInventoryControllerTest {
	 @isTest
    static void testCloneInventorySuccess() {
        Project__c project = new Project__c();
        
        insert project;
             
        // Setup test data
        Inventory__c oldInventory = new Inventory__c(
            Start_Date__c = Date.today().addDays(-10),
            End_Date__c = Date.today().addDays(10),
            Inventory_Status__c = 'Available',
            Project__c = project.id
        );
        insert oldInventory;

        Inventory__c newInventory = new Inventory__c(
            Start_Date__c = Date.today().addDays(11),
            Inventory_Status__c = 'Available',
            Project__c = project.id
        );

        String newInventoryJson = JSON.serialize(newInventory);

        Test.startTest();
        TerminateInventoryController.Result result = TerminateInventoryController.cloneInventory(oldInventory.Id, newInventoryJson);
        Test.stopTest();

        System.assertEquals('success', result.responseMsg, 'The response message should be success.');
        System.assertNotEquals(null, result.IdOrErrorMsg, 'The new Inventory ID should not be null.');

        Inventory__c updatedOldInventory = [SELECT End_Date__c, Inventory_Status__c FROM Inventory__c WHERE Id = :oldInventory.Id];
        System.assertEquals(newInventory.Start_Date__c.addDays(-1), updatedOldInventory.End_Date__c, 'The old inventory End Date should be updated correctly.');
        System.assertEquals('End Dated', updatedOldInventory.Inventory_Status__c, 'The old inventory status should be updated to End Dated.');

        Inventory__c createdNewInventory = [SELECT Id, Name, Start_Date__c, Inventory_Status__c FROM Inventory__c WHERE Id = :result.IdOrErrorMsg];
        System.assertEquals(newInventory.Start_Date__c, createdNewInventory.Start_Date__c, 'The new inventory Start Date should match the input.');
    }

    @isTest
    static void testCloneInventoryErrorHandling() {
        Test.startTest();
        TerminateInventoryController.Result result = TerminateInventoryController.cloneInventory(null, null);
        Test.stopTest();

        System.assertEquals('error', result.responseMsg, 'The response message should indicate an error.');
        System.assertNotEquals(null, result.IdOrErrorMsg, 'The error message should not be null.');
    }
}