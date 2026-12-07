@isTest
public class DDSTriggerHelperTest {
    
    @isTest
    static void testDdsCancellationUpdatesPli() {
        // 1. Create Account
        Account acc = new Account(Name = 'Test Account for DDS Trigger');
        insert acc;
        
        // 2. Create Project & Inventory
        Project__c proj = new Project__c(Name = 'Test Project DDS Trigger');
        insert proj;
        
        Inventory__c inv = new Inventory__c(Project__c = proj.Id);
        insert inv;

        // 3. Create Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = acc.Id,
            Inventory__c = inv.Id
        );
        insert sb;
        
        // 4. Create Payment Plan
        Payment_Plan__c pp = new Payment_Plan__c(Name = 'Test PP DDS Trigger');
        insert pp;
        
        // 5. Create Customer Unit
        Customer_Unit__c cu = new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Inventory__c = inv.Id
        );
        insert cu;
        
        // 6. Create Selected Payment Plan
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(
            Customer_Unit__c = cu.Id,
            Payment_Plan__c = pp.Id
        );
        insert spp;
        
        // 7. Create Payment Line Item with DDS_Created__c = true
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Payment_Date__c = Date.today().addDays(30),
            DDS_Created__c = true
        );
        insert pli;
        
        // 8. Create DDS record
        DDS__c dds = new DDS__c(
            Sales_Booking__c = sb.Id,
            Payment_Line_Item__c = pli.Id,
            DDS_Status__c = 'Pending'
        );
        insert dds;
        
        // 9. Update DDS Status to Cancelled
        Test.startTest();
        dds.DDS_Status__c = 'Cancelled';
        update dds;
        Test.stopTest();
        
        // 10. Verify that PLI's DDS_Created__c was set to false
        Payment_Line_Item__c updatedPli = [SELECT Id, DDS_Created__c FROM Payment_Line_Item__c WHERE Id = :pli.Id];
        Assert.areEqual(false, updatedPli.DDS_Created__c, 'DDS_Created__c should be false after DDS is cancelled.');
    }
}