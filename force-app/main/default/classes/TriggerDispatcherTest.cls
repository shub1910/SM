@IsTest
public class TriggerDispatcherTest {

    @TestSetup
    static void setupTestData() {
        // Create test Booking Batch
        Booking_Batch__c batch1 = new Booking_Batch__c();
        insert batch1;

        // Create Sales Bookings
        List<Sales_Booking__c> salesBookings = new List<Sales_Booking__c>{
            new Sales_Booking__c(Booking_Batch__c = batch1.Id),
            new Sales_Booking__c(Booking_Batch__c = batch1.Id)
        };
        insert salesBookings;

        // Create Buyers
        List<Buyer__c> buyers = new List<Buyer__c>{
            new Buyer__c(
                Sales_Booking__c = salesBookings[0].Id,
                Email__c = 'test1@example.com'
            ),
            new Buyer__c(
                Sales_Booking__c = salesBookings[0].Id,
                Email__c = 'test2@example.com'
            ),
            new Buyer__c(
                Sales_Booking__c = salesBookings[1].Id,
                Email__c = 'test3@example.com'
            )
        };
        insert buyers;

        // Insert custom settings for Buyer
        Trigger_Execution_Settings__c tes = new Trigger_Execution_Settings__c(
            Name = 'Buyer__c',
            BypassTrigger__c = false,
            Add_FieldTracking_After_Insert__c = true,
            Add_FieldTracking_After_Update__c = true
        );
        insert tes;

        // Insert "All" object custom setting
        Trigger_Execution_Settings__c tesAll = new Trigger_Execution_Settings__c(
            Name = 'All',
            BypassTrigger__c = false
        );
        insert tesAll;
    }

    @IsTest
    static void testInsertBuyerTrigger() {
        Buyer__c b = new Buyer__c(
            Sales_Booking__c = [SELECT Id FROM Sales_Booking__c LIMIT 1].Id,
            Email__c = 'insert@example.com'
        );

        Test.startTest();
        insert b; 
        Test.stopTest();
    }

    public class LegacyBuyerTriggerHandler implements TriggerDispatcherInterface.DispatcherEvents {

        public void BeforeInsertEvent() {}
        public void BeforeUpdateEvent() {}
        public void BeforeDeleteEvent() {}

        public void AfterInsertEvent() {}
        public void AfterUpdateEvent() {}
        public void AfterDeleteEvent() {}
        public void AfterUndeleteEvent() {}
    }




    @IsTest
    static void testUpdateBuyerTrigger() {
        Buyer__c b = [SELECT Id, KYC_Approval_Status__c FROM Buyer__c LIMIT 1];

        Test.startTest();
        update b; 
        Test.stopTest();
        TriggerDispatcher.BYPASS_OBJECT('Buyer__c');
        TriggerDispatcher.REMOVE_BYPASS_OBJECT('Buyer__c');

        try {
            TriggerDispatcher.run(new TriggerDispatcherTest.LegacyBuyerTriggerHandler());
        } catch (exception e) {
            
        }

        try {
            TriggerDispatcher.executeHandler(new TriggerDispatcherTest.LegacyBuyerTriggerHandler());
        } catch (exception e) {
            
        }
    }

    @IsTest
    static void testDeleteBuyerTrigger() {
        Buyer__c b = [SELECT Id FROM Buyer__c LIMIT 1];

        Test.startTest();
        delete b;
        Test.stopTest();
    }

    @IsTest
    static void testGlobalBypassBuyer() {
        TriggerDispatcher.SET_BYPASS_TRIGGER();

        Buyer__c b = new Buyer__c(
            Sales_Booking__c = [SELECT Id FROM Sales_Booking__c LIMIT 1].Id,
            Email__c = 'bypass@example.com'
        );

        Test.startTest();
        insert b; // trigger will run but skipped due to global bypass
        Test.stopTest();

        TriggerDispatcher.RESET_BYPASS_TRIGGER();
    }

    @IsTest
    static void testObjectActionBypassBuyer() {
        TriggerDispatcher.BYPASS_OBJECT('Buyer__c', new List<String>{'INSERT'});

        Buyer__c b = new Buyer__c(
            Sales_Booking__c = [SELECT Id FROM Sales_Booking__c LIMIT 1].Id,
            Email__c = 'actionbypass@example.com'
        );

        Test.startTest();
        insert b; 
        Test.stopTest();

        TriggerDispatcher.REMOVE_BYPASS_OBJECT('Buyer__c', new List<String>{'INSERT'});
    }

    @IsTest
    static void testFieldTrackingBuyer() {
        Buyer__c b = [SELECT Id, KYC_Approval_Status__c FROM Buyer__c LIMIT 1];

        Test.startTest();
        update b; 
        Test.stopTest();
    }
}