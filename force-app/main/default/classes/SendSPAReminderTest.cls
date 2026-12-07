@isTest
public class SendSPAReminderTest {
  @testSetup
    static void setupTestData() {
    
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
       
        Sales_Booking__c salesBooking = new Sales_Booking__c(
        
         
        );
        insert salesBooking;
        
      
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Sales_Booking__c = salesBooking.Id
           
        );
        insert customerUnit;
        
      
        dfsle__EnvelopeStatus__c envelopeStatus = new dfsle__EnvelopeStatus__c(
            dfsle__DocuSignId__c = '12345678-1234-1234-1234-123456789012',
            Customer_Unit__c = customerUnit.Id
          
        );
        insert envelopeStatus;
    }
    
    @isTest
    static void testSendSPAReminderSuccess() {
     
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c  LIMIT 1];
        
       
        Test.startTest();
    
        List<Id> salesBookingIds = new List<Id>{salesBooking.Id};
        SendSPAReminder.sendSPAReminderFromSb(salesBookingIds);
        
        Test.stopTest();
        
    }
    
    @isTest
    static void testSendSPAReminderNoEnvelopes() {
        // Create a new Sales Booking with no associated envelopes
        Sales_Booking__c newSalesBooking = new Sales_Booking__c(
        );
        insert newSalesBooking;
        
        Test.startTest();
        
       
        List<Id> salesBookingIds = new List<Id>{newSalesBooking.Id};
        SendSPAReminder.sendSPAReminderFromSb(salesBookingIds);
        
        Test.stopTest();
        
      
    }
    
    @isTest
    static void testSendSPAReminderException() {
        // Get the Sales Booking ID
        Sales_Booking__c salesBooking = [SELECT Id FROM Sales_Booking__c  LIMIT 1];
        
        Test.startTest();
        
   
        List<Id> salesBookingIds = new List<Id>{salesBooking.Id};
        
        // This should not throw an exception due to catch block in the main class
        SendSPAReminder.sendSPAReminderFromSb(salesBookingIds);
        
        Test.stopTest();
      }
    
 
}