@isTest
public class InventoryVFControllerTest {
	@isTest
    static void testConstructorWithValidId() {
        Project__c proj =new PRoject__c(
        Name = 'Test Project');
        insert proj;
        // Create a sample record to use in the test
        Inventory__c testRecord = new Inventory__c(
        Project__c = proj.Id
        );
        insert testRecord;
		
        Test.startTest();
        // Set the URL parameters with the recordId
        Test.setCurrentPage(Page.InventoryApprovePage); 
        ApexPages.currentPage().getParameters().put('id', testRecord.Id);

        // Instantiate the controller
        InventoryVFController controller = new InventoryVFController();

        // Assert that the recordId is correctly set from the URL parameter
        System.assertEquals(testRecord.Id, controller.recordId, 'The recordId should be set correctly from the URL.');
        Test.stopTest();
    }

    @isTest
    static void testConstructorWithNullId() {
        // Set the URL parameters without the 'id'
        Test.setCurrentPage(Page.InventoryApprovePage); // Replace with your actual Visualforce page name

        // Instantiate the controller
        InventoryVFController controller = new InventoryVFController();

        // Assert that the recordId is null when no 'id' is passed
        System.assertEquals(null, controller.recordId, 'The recordId should be null when no "id" parameter is passed.');
    }
}