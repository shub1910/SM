@isTest
public class CreateDdsScheduleControllerTest {
    
    @TestSetup
    static void setupData() {
        Sales_Booking__c sb = new Sales_Booking__c(DDS_Secure_Type__c='Fully Secured DDS');
        insert sb;

        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert cu;
        
        Selected_Payment_Plan__c spp = new Selected_Payment_Plan__c(Customer_Unit__c = cu.Id);
        insert spp;
        
        Payment_Line_Item__c pli = new Payment_Line_Item__c(
            Selected_Payment_Plan__c = spp.Id,
            Payment_Date__c = Date.today(),
            Installment__c = 'I01',
            DDS_Created__c = false
        );
        insert pli;

        DDS_Mandate__c mandate = new DDS_Mandate__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id,
            Start_Date__c = Date.today().addDays(-1),
            End_Date__c = Date.today().addDays(1),
            Type__c = 'Installment'
        );
        insert mandate;
    }
    
    @isTest
    static void testGetMatchingPLIs() {
        DDS_Mandate__c mandate = [SELECT Id FROM DDS_Mandate__c LIMIT 1];
        
        Test.startTest();
        List<Payment_Line_Item__c> plis = CreateDdsScheduleController.getMatchingPLIs(mandate.Id);
        Test.stopTest();
        
        System.assertEquals(1, plis.size());
    }

    @isTest
    static void testGetMatchingPLIs_Exceptions() {
        DDS_Mandate__c mandate = [SELECT Id FROM DDS_Mandate__c LIMIT 1];
        
        // Clear dates
        mandate.Start_Date__c = null;
        update mandate;
        
        try {
            CreateDdsScheduleController.getMatchingPLIs(mandate.Id);
            System.assert(false);
        } catch (Exception e) {
            System.assert(e.getTypeName() == 'System.AuraHandledException');
        }
        
        // Fix dates, clear secure type on SB
        mandate.Start_Date__c = Date.today().addDays(-1);
        update mandate;
        
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        sb.DDS_Secure_Type__c = null;
        update sb;
        
        try {
            CreateDdsScheduleController.getMatchingPLIs(mandate.Id);
            System.assert(false);
        } catch (Exception e) {
            System.assert(e.getTypeName() == 'System.AuraHandledException');
        }
    }

    @isTest
    static void testCreateDDSForPLIs() {
        DDS_Mandate__c mandate = [SELECT Id FROM DDS_Mandate__c LIMIT 1];
        Payment_Line_Item__c pli = [SELECT Id FROM Payment_Line_Item__c LIMIT 1];
        
        Test.startTest();
        CreateDdsScheduleController.createDDSForPLIs(mandate.Id, new List<Id>{pli.Id});
        Test.stopTest();
        
        List<DDS__c> ddsRecords = [SELECT Id, DDS_Mandate__c, Payment_Line_Item__c FROM DDS__c];
        System.assertEquals(1, ddsRecords.size());
        
        Payment_Line_Item__c updatedPli = [SELECT DDS_Created__c FROM Payment_Line_Item__c LIMIT 1];
        System.assertEquals(true, updatedPli.DDS_Created__c);
    }
}