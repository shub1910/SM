@isTest
public class BuyerTriggerTest {
   @TestSetup
    static void setupTestData() {
        // Create test Booking Batches
        Booking_Batch__c batch1 = new Booking_Batch__c(
        
        );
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
                Email__c = 'test1@example.com',
                KYC_Approval_Status__c = 'KYC Approved'
            ),
            new Buyer__c(
                Sales_Booking__c = salesBookings[0].Id,
                Email__c = 'test2@example.com',
                KYC_Approval_Status__c = 'KYC Approved'
            ),
            new Buyer__c(
                Sales_Booking__c = salesBookings[1].Id,
                Email__c = 'test1@example.com',
                KYC_Approval_Status__c = 'KYC Approved'
            )
        };
        insert buyers;
    }
    
    @isTest
    static void testKYCRejectedStatus() {
        // Get test data
        Buyer__c buyer = [SELECT Id, KYC_Approval_Status__c, Email__c 
                         FROM Buyer__c 
                         WHERE Email__c = 'test1@example.com' 
                         LIMIT 1];
        
        Test.startTest();
        // Update buyer status to KYC Rejected
        buyer.KYC_Approval_Status__c = 'KYC Rejected';
        update buyer;
        Test.stopTest();
        
        // Verify that all buyers with same email are updated
        List<Buyer__c> updatedBuyers = [SELECT Id, KYC_Approval_Status__c 
                                       FROM Buyer__c 
                                       WHERE Email__c = 'test1@example.com'];
        
        for(Buyer__c updatedBuyer : updatedBuyers) {
            System.assertEquals('KYC Rejected', updatedBuyer.KYC_Approval_Status__c, 
                'All buyers with same email should be KYC Rejected');
        }
        
        // Verify that other buyers are not affected
        List<Buyer__c> unaffectedBuyers = [SELECT Id, KYC_Approval_Status__c 
                                          FROM Buyer__c 
                                          WHERE Email__c = 'test2@example.com'];
        
        for(Buyer__c unaffectedBuyer : unaffectedBuyers) {
            System.assertEquals('KYC Approved', unaffectedBuyer.KYC_Approval_Status__c, 
                'Unrelated buyers should remain unchanged');
        }
    }
    
    @isTest
    static void testKYCOnHoldStatus() {
        // Get test data
        Buyer__c buyer = [SELECT Id, KYC_Approval_Status__c, Email__c 
                         FROM Buyer__c 
                         WHERE Email__c = 'test1@example.com' 
                         LIMIT 1];
        
        Test.startTest();
        // Update buyer status to KYC On Hold
        buyer.KYC_Approval_Status__c = 'KYC On Hold';
        update buyer;
        Test.stopTest();
        
        // Verify that all buyers with same email are updated
        List<Buyer__c> updatedBuyers = [SELECT Id, KYC_Approval_Status__c 
                                       FROM Buyer__c 
                                       WHERE Email__c = 'test1@example.com'];
        
        for(Buyer__c updatedBuyer : updatedBuyers) {
            System.assertEquals('KYC On Hold', updatedBuyer.KYC_Approval_Status__c, 
                'All buyers with same email should be KYC On Hold');
        }
    }
    
    @isTest
    static void testNoStatusChange() {
        // Get test data
        Buyer__c buyer = [SELECT Id, KYC_Approval_Status__c, Email__c 
                         FROM Buyer__c 
                         WHERE Email__c = 'test1@example.com' 
                         LIMIT 1];
        
        Test.startTest();
        // Update buyer with same status
        buyer.KYC_Approval_Status__c = 'KYC Approved';
        update buyer;
        Test.stopTest();
        
        // Verify that no buyers are updated
        List<Buyer__c> allBuyers = [SELECT Id, KYC_Approval_Status__c 
                                   FROM Buyer__c];
        
        for(Buyer__c checkBuyer : allBuyers) {
            System.assertEquals('KYC Approved', checkBuyer.KYC_Approval_Status__c, 
                'Buyers should remain unchanged when status is not changed');
        }
    }
    
    @isTest
    static void testBuyerWithoutSalesBooking() {
        // Create a buyer without Sales Booking
        Buyer__c buyerNoBooking = new Buyer__c(
            Email__c = 'nobooking@example.com',
            KYC_Approval_Status__c = 'KYC Approved'
        );
        insert buyerNoBooking;
        
        Test.startTest();
        buyerNoBooking.KYC_Approval_Status__c = 'KYC Rejected';
        update buyerNoBooking;
        Test.stopTest();
        
        // Verify the update doesn't cause any errors
        Buyer__c updatedBuyer = [SELECT Id, KYC_Approval_Status__c 
                                FROM Buyer__c 
                                WHERE Email__c = 'nobooking@example.com'];
        System.assertEquals('KYC Rejected', updatedBuyer.KYC_Approval_Status__c, 
            'Buyer without Sales Booking should be updated');
    }
}