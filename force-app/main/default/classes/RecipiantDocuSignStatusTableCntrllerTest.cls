@isTest
public class RecipiantDocuSignStatusTableCntrllerTest {

    @isTest
    static void testGetRecipantList() {
        
        List<Project__c> projList = TestDataFactoryClass.createProjectRecord(1, true);
        
        // Create test Lead
        Lead testLead = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            MobilePhone = '348274717474710',
            Email = 'testlead@test.com'
            
        );
        insert testLead;
        
        // Create test Sales Booking
        Sales_Booking__c testBooking = new Sales_Booking__c(
            Project__c = projList[0].Id,
            Lead__c = testLead.Id,
            Mode_of_Payment__c = 'Cash',
            Booking_Type__c = 'Resale'
        );
        insert testBooking;
        
        // Create test Inventory
        Inventory__c testInventory = new Inventory__c(
            Project__c = projList[0].Id,
            Unit_Code__c = 'TEST-001',
            Unit_Name__c = 'Test Unit',
            Unit_Price_Number__c = 1000000,
            Token_Amount_Number__c = 50000,
            Usage_Type__c = 'Residential',
            Topology__c = '1 Bedroom'
        );
        insert testInventory;
        
        // Create test Customer Unit
        Customer_Unit__c customerUnit = new Customer_Unit__c(
            Project__c = projList[0].Id,
            Inventory__c = testInventory.Id,
            Sales_Booking__c = testBooking.Id,
            Token_Amount_Number__c = 50000,
            Unit_Price_Number__c = 1000000,
            Discount__c = 10,
            Discount_Amount_Number__c = 100000,
            Other_Charges_Number__c = 10000,
            Selling_Price_Number__c = 910000,
            Registration_Fees_Number__c = 5000,
            Registration_Percent__c = 0.5,
            VAT_Amount__c = 45500,
            VAT_Rate__c = 5,
            VAT_Usages_Type__c = 'Residential',
            Net_Amount_Number__c = 960500
        );
        insert customerUnit;

        // Create EnvelopeStatus record
        dfsle__EnvelopeStatus__c envStatus = new dfsle__EnvelopeStatus__c(
            dfsle__EmailSubject__c = 'Test Subject',
            Customer_Unit__c = customerUnit.Id
        );
        insert envStatus;

        // Create RecipientStatus records
        dfsle__RecipientStatus__c recStatus1 = new dfsle__RecipientStatus__c(
            dfsle__Status__c = 'Sent',
            //dfsle__Completed__c = System.now(),
            //dfsle__Sent__c = true,
            dfsle__Email__c = 'test1@example.com',
            dfsle__EnvelopeStatus__c = envStatus.Id,
            dfsle__RoutingOrder__c = 1
        );
        
        dfsle__RecipientStatus__c recStatus2 = new dfsle__RecipientStatus__c(
            dfsle__Status__c = 'Completed',
            //dfsle__Completed__c = true,
            //dfsle__Sent__c = true,
            dfsle__Email__c = 'test2@example.com',
            dfsle__EnvelopeStatus__c = envStatus.Id,
            dfsle__RoutingOrder__c = 2
        );

        insert new List<dfsle__RecipientStatus__c>{recStatus1, recStatus2};

        Test.startTest();
        List<dfsle__RecipientStatus__c> result = RecipiantDocuSignStatusTableCntrller.getRecipantList(testBooking.Id, 'Test Subject');
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'Expected recipient records to be returned');
        System.assertEquals(2, result.size(), 'Should return both recipient status records');
    }
}