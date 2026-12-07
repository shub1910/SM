@isTest
public class SalesBookingDealStatusBatchTest {
  @TestSetup
    static void setupTestData() {
        // Create test data
        Project__c proj =new Project__c(Name = 'Test Project');
        insert proj;
        Sales_Booking__c salesBooking1 = new Sales_Booking__c(
            Project__c =proj.Id,
            Deal_Status__c = 'Sold',
            Token_Acknowledgement__c = false,
            DP_OK__c = false,
            Downpayment_Due_Date__c = System.today().addDays(-1),
            Token_deposit_due_date__c = System.now().addHours(-1)
        );
        insert salesBooking1;
        
        Sales_Booking__c salesBooking2 = new Sales_Booking__c(
              Project__c =proj.Id,
            Deal_Status__c = 'Sold',
            Token_Acknowledgement__c = false,
            DP_OK__c = false,
            Downpayment_Due_Date__c = System.today().addDays(1),
            Token_deposit_due_date__c = System.now().addHours(1)
        );
        insert salesBooking2;
        
        // Create Inventory records
        Inventory__c inv = new Inventory__c(
              Project__c =proj.Id,
            Inventory_Status__c = 'Reserved'
        );
        insert inv;
        
        // Create Customer Units
        Customer_Unit__c cu1 = new Customer_Unit__c(
              Project__c =proj.Id,
            Sales_Booking__c = salesBooking1.Id,
            Status__c = 'Reserved',
            Inventory__c = inv.Id
        );
        insert cu1;
        
        Customer_Unit__c cu2 = new Customer_Unit__c(
            Sales_Booking__c = salesBooking2.Id,
            Status__c = 'Reserved'
        );
        insert cu2;
    }
    
    @isTest
    static void testBatchProcessExpiredBookings() {
        Test.startTest();
        SalesBookingDealStatusBatch batch = new SalesBookingDealStatusBatch();
        Database.executeBatch(batch);
        Test.stopTest();
        
        // Verify results
        List<Sales_Booking__c> updatedBookings = [
            SELECT Id, Deal_Status__c 
            FROM Sales_Booking__c 
            WHERE Deal_Status__c = 'Timed Out'
        ];
        System.assertEquals(1, updatedBookings.size(), 'Expected one booking to be timed out');
        
        List<Customer_Unit__c> updatedUnits = [
            SELECT Id, Status__c 
            FROM Customer_Unit__c 
            WHERE Status__c = 'Timed Out'
        ];
        System.assertEquals(1, updatedUnits.size(), 'Expected one customer unit to be timed out');
        
        List<Inventory__c> updatedInventory = [
            SELECT Id, Inventory_Status__c 
            FROM Inventory__c 
            WHERE Inventory_Status__c = 'Available'
        ];
        System.assertEquals(1, updatedInventory.size(), 'Expected one inventory to be available');
    }
    
    @isTest
    static void testBatchProcessActiveBookings() {
        // Update the dates to ensure bookings are still active
        List<Sales_Booking__c> bookings = [SELECT Id FROM Sales_Booking__c];
        for(Sales_Booking__c booking : bookings) {
            booking.Downpayment_Due_Date__c = System.today().addDays(5);
            booking.Token_deposit_due_date__c = System.now().addHours(5);
        }
        update bookings;
        
        Test.startTest();
        SalesBookingDealStatusBatch batch = new SalesBookingDealStatusBatch();
        Database.executeBatch(batch);
        Test.stopTest();
        
        // Verify results
        List<Sales_Booking__c> updatedBookings = [
            SELECT Id, Deal_Status__c 
            FROM Sales_Booking__c 
            WHERE Deal_Status__c = 'Timed Out'
        ];
        System.assertEquals(0, updatedBookings.size(), 'Expected no bookings to be timed out');
    }
    
    @isTest
    static void testSchedulableImplementation() {
        Test.startTest();
        String jobId = System.schedule(
            'Test Sales Booking Status Update',
            '0 0 23 * * ?',
            new SalesBookingDealStatusBatch()
        );
        Test.stopTest();
        
        // Verify scheduled job
        List<CronTrigger> cronTriggers = [
            SELECT Id, CronExpression, TimesTriggered 
            FROM CronTrigger 
            WHERE Id = :jobId
        ];
        System.assertEquals(1, cronTriggers.size(), 'Expected one scheduled job');
        System.assertEquals('0 0 23 * * ?', cronTriggers[0].CronExpression, 'Unexpected cron expression');
    }
    
    @isTest
    static void testBatchProcessWithNullDates() {
        // Create test data with null dates
        Project__c proj = [select id from Project__c];
        Sales_Booking__c salesBooking = new Sales_Booking__c(
            Project__c =proj.Id,
            Deal_Status__c = 'Sold',
            Token_Acknowledgement__c = false,
            DP_OK__c = false,
            Downpayment_Due_Date__c = null,
            Token_deposit_due_date__c = null
        );
        insert salesBooking;
        
        Test.startTest();
        SalesBookingDealStatusBatch batch = new SalesBookingDealStatusBatch();
        Database.executeBatch(batch);
        Test.stopTest();
        
        // Verify results
        Sales_Booking__c updatedBooking = [
            SELECT Id, Deal_Status__c 
            FROM Sales_Booking__c 
            WHERE Id = :salesBooking.Id
        ];
        System.assertNotEquals('Timed Out', updatedBooking.Deal_Status__c, 
            'Booking with null dates should not be timed out');
    }
}