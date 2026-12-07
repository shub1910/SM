@isTest
public class ConstructionUpdateToCustomersBatchTest {
    @isTest
    static void testConstructionUpdateToCustomersBatch() {
        Test.startTest();
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;
        
        Booking_Batch__c batch1 = new Booking_Batch__c(
            
        );
        insert batch1;
        
        // Create Sales Bookings
        List<Sales_Booking__c> salesBookings = new List<Sales_Booking__c>{
            new Sales_Booking__c(Booking_Batch__c = batch1.Id,Deal_Status__c = 'Sold',Project__c = proj.Id)
                };
                    insert salesBookings;
        
        // Create Buyers
        List<Buyer__c> buyers = new List<Buyer__c>{
            new Buyer__c(
                Sales_Booking__c = salesBookings[0].Id,
                Email__c = 'test1@example.com',
                Status__c = 'Active'
            )
                };
                    insert buyers;
        
        proj.Construction_Update_to_Customers__c = true;
        proj.Construction_Update_Email_Template__c = 'Waves_Construction_Update';
        
        update proj;
        
        Id jobId = Database.executeBatch(new ConstructionUpdateToCustomersBatch(new set<Id>{proj.Id}), 50);
        Test.stopTest();
    }
    
}