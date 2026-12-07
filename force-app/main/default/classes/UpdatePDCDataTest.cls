@isTest
public class UpdatePDCDataTest {
    
    @isTest
    static void testProcessApprovedCases() {
        List<Case> newCases = new list<Case>();
        Map<Id, Case> oldMap = new Map<Id, Case> ();
        
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;
        
        // Create BatchCounterSettings__c custom setting
        BatchCounterSettings__c setting = new BatchCounterSettings__c(
            Name = 'PDC',
            Batch_Number__c = 1000
        );
        insert setting;
        
        Sales_Booking__c sb =new Sales_Booking__c();
        insert sb;
        Customer_Unit__c customerunits=new Customer_Unit__c(Sales_Booking__c =sb.Id);
        insert customerunits;
        // Create test Receipt
        Receipt__c testReceipt = new Receipt__c(
            Cheque_Type__c = 'PDC',
            Customer_Unit__c =customerunits.Id
        );
        insert testReceipt;
        
        // Create PDC records
        List<PDC__c> pdcsToInsert = new List<PDC__c>();
        
        // PDC due today
        PDC__c pdcDueToday = new PDC__c(
            Cheque_Date__c = Date.today(),
            Bank_Name__c = 'Test Bank',
            Cheque_Amount__c = 1000,
            Customer_Unit__c = customerunits.Id,
            Receipt__c = testReceipt.Id,
            Converted_to_CDC__c = false,
            Inventory_cheque_status__c = 'Collected'
        );
        pdcsToInsert.add(pdcDueToday);
        insert pdcsToInsert;
        String jsonData = '[{"Id":"' + pdcDueToday.Id +
            '","Name":"PDC-41483","AccountId":"' + testAccount.Id +
            '","Sales_Booking__c":"' + sb.Id +
            '","Sales_Booking_Name":"SB-27106","Cheque_Date__c":"2025-02-18","Inventory_cheque_status__c":"Replaced","Status":"Hold","Hold_till_date__c":"2025-08-27","Cheque_Amount__c":20000}]';
        
        Case caseRecord = new Case(
            Subject = 'Test Case',
            Receipt__c = null,
            PDC_Update_approved__c = true,
            JSON_data__c = jsonData
        );
        insert caseRecord;
        newCases.add(caseRecord);
        
        UpdatePDCData.processApprovedCases(newCases,oldMap );
        
    }
}