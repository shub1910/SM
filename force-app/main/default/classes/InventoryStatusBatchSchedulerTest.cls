@isTest
public class InventoryStatusBatchSchedulerTest {


    @isTest
    static void testBatchExecution() {
        List<Inventory__c> inventories = new List<Inventory__c>();// Create test Project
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

        for (Integer i = 0; i < 10; i++) {
            Inventory__c testInventory = new Inventory__c(
                Project__c = testProject.Id,
                Unit_Name__c = 'Test Unit',
                Unit_Code__c = 'TESTUNIT0'+i,
                Unit_Price_Number__c = 1000000,
                Token_Amount_Number__c = 50000,
                No_of_Bedrooms__c = '2',
                Building__c = building.ID,
                Usage_Type__c = 'Residential',
                Topology__c = '1 Bedroom',
                Applicable_Discoount__c = 2,
                Inventory_Status__c = 'Assigned',
                Allocate_end_date_time__c = System.now().addHours(-1),
                auto_release__c = true,
                Bypass_Approval__c = true
            );
            
            inventories.add(testInventory);
        }
        insert inventories;
        inventories = [SELECT Id, Allocate_end_date_time__c, Inventory_Status__c FROM Inventory__c];
        for(Inventory__c itr : inventories){
            itr.Inventory_Status__c = 'Assigned';
        }
        update inventories;
        System.debug('inventories: '+inventories);
        System.debug([SELECT Id, Allocate_end_date_time__c, Inventory_Status__c FROM Inventory__c]);
        Test.startTest();
        InventoryStatusBatchScheduler batch = new InventoryStatusBatchScheduler();
        Database.executeBatch(batch, 50); // Assuming batch size of 5
        Test.stopTest();

    }

    @isTest
    static void testBatchWithNoData() {

        Test.startTest();
        InventoryStatusBatchScheduler batch = new InventoryStatusBatchScheduler();
        Database.executeBatch(batch, 5);
        Test.stopTest();

    }
}