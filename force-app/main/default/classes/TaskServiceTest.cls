@IsTest
public class TaskServiceTest {
	@TestSetup
	static void setupTestData(){
		 // Create a test group record
        Group testGroup = new Group();
        testGroup.Name = 'Test Group';
        testGroup.DeveloperName = 'Test_Group_DeveloperName';
        testGroup.Type = 'Regular'; 
        insert testGroup;
        
         Project__c project = new Project__c();
            project.Name = 'Test Project ';
            project.Project_Code__c = 'XYLnml';
            project.Master_Developer__c = 'Business Bay LLC';
            project.Project_Code__c = 'OM_AIDAA';
            project.Country__c = 'Oman';
        insert project;
        Account acc = new Account();
        acc.Name = 'Test';
        insert acc;
        
        Lead testLead = TestDataFactoryClass.createLead('Test', 'new', 'test@gmail.com', '85236977');
        List<Sales_Booking__c> bookingList = TestDataFactoryClass.createSalesBookingRecord(testLead.Id, acc.id, project.Id, 2, true);
	}
    @IsTest	
    static void testGetGroupId(){
        Group testGroup = [SELECT Id, Name FROM Group WHERE Name = 'Test Group' LIMIT 1];
        
        Id resultGroupId = TaskService.getGroupId('Regular', 'Test Group');
    }
    @isTest
    static void testRetriveBookingDetails(){
        Set<Id> salesBookingIdSet = new Set<Id>();
        for (Sales_Booking__c booking : [SELECT Id FROM Sales_Booking__c]) {
            salesBookingIdSet.add(booking.Id);
        }
        Test.startTest();
        Map<Id, Sales_Booking__c> bookingMap = TaskService.retriveBookingDetails(salesBookingIdSet);
        System.assertEquals(salesBookingIdSet.size(), bookingMap.size(), 'The size of the retrieved map should match the size of the salesBookingIdSet');
        Test.stopTest();
        
         for (Id bookingId : salesBookingIdSet) {
            System.assert(bookingMap.containsKey(bookingId), 'The map should contain the Id of each Sales_Booking__c record');
            System.assertNotEquals(null, bookingMap.get(bookingId).Name, 'Each Sales_Booking__c record in the map should have a non-null Name');
        }
    }
}