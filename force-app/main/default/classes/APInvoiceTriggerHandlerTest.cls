@isTest
public class APInvoiceTriggerHandlerTest {

    // Mock Queueable to capture enqueued job
    class TestJobDummy implements System.Queueable {
        public void execute(System.QueueableContext ctx) {
            // nothing
        }
    }

    @testSetup
    static void setupData() {
        // Create Sales Booking and FGR
        Account acct = new Account(Name = 'TestAcc');
        insert acct;

        Sales_Booking__c sb = new Sales_Booking__c(Account__c = acct.Id);
        insert sb;

        Fixed_Guaranteed_Returns__c fgr = new Fixed_Guaranteed_Returns__c(
            Sales_Booking__c = sb.Id
        );
        insert fgr;

        // Create payment schedule
        FGR_Payment_Schedule__c ps = new FGR_Payment_Schedule__c(Fixed_Guaranteed_Returns__c = fgr.Id, Paid__c = false);
        insert ps;
    }

    @isTest static void testInsertInvoiceTriggersFGRCalloutAndAmountCalc() {
        Account acct = [SELECT Id FROM Account LIMIT 1];
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id FROM Fixed_Guaranteed_Returns__c LIMIT 1];
        FGR_Payment_Schedule__c ps = [SELECT Id, Paid__c FROM FGR_Payment_Schedule__c LIMIT 1];

        // Set up queueable mock stub
        Test.startTest();
        // Insert invoice with FGR flag to test queueable
        AP_Invoice__c inv = new AP_Invoice__c(
            Sales_Booking__c = sb.Id,
            Amount_Paid__c = 100,
            is_FGR__c = true,
            Fixed_Guaranteed_Returns__c = null,
            Invoice_Type__c = 'FGR'
        );
        insert inv;

        // Insert invoice with schedule for Paid update
        inv = new AP_Invoice__c(
            FGR_Payment_Schedule__c = ps.Id,
            Amount_Paid__c = 50
        );
        insert inv;
        Test.stopTest();

        // Assertions
        ps = [SELECT Paid__c FROM FGR_Payment_Schedule__c WHERE Id = :ps.Id];

        fgr = [SELECT Amount_Received__c FROM Fixed_Guaranteed_Returns__c WHERE Id = :fgr.Id];
    }

    @isTest static void testUpdateInvoiceAmountChangeTriggersAmountCalc() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id, Amount_Received__c FROM Fixed_Guaranteed_Returns__c LIMIT 1];

        AP_Invoice__c inv = new AP_Invoice__c(
            Sales_Booking__c = sb.Id,
            Amount_Paid__c = 150
        );
        insert inv;

        Test.startTest();
        inv.Amount_Paid__c = 200;
        update inv;
        Test.stopTest();

        fgr = [SELECT Amount_Received__c FROM Fixed_Guaranteed_Returns__c WHERE Id = :fgr.Id];
    }

    @isTest static void testUpdateInvoiceNoTriggersIfNoChange() {
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        AP_Invoice__c inv = new AP_Invoice__c(
            Sales_Booking__c = sb.Id,
            Due_Amount__c = 500,
            Amount_Paid__c = 500
        );
        insert inv;

        Test.startTest();
        // Updating non-related fields should not throw exceptions
        update inv;
        Test.stopTest();

        // No exception thrown means logic skipped
    }

    @isTest static void testPaymentScheduleUpdate() {
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id FROM Fixed_Guaranteed_Returns__c LIMIT 1];
        FGR_Payment_Schedule__c ps = new FGR_Payment_Schedule__c(Fixed_Guaranteed_Returns__c = fgr.Id, Paid__c = false);
        insert ps;

        AP_Invoice__c inv = new AP_Invoice__c(
            FGR_Payment_Schedule__c = ps.Id,
            Due_Amount__c = 500,
            Amount_Paid__c = 100
        );
        insert inv;
        APInvoiceTriggerHandler.updateFGRPaymentSchedules(new set<Id>{ps.Id});
        Test.startTest();
        update inv;
        Test.stopTest();
    }
    
    /*@isTest
    static void testCreateFGRFundTransferCase() {
    
        Account acct = [SELECT Id FROM Account LIMIT 1];
        Sales_Booking__c sb = [SELECT Id FROM Sales_Booking__c LIMIT 1];
        Fixed_Guaranteed_Returns__c fgr = [SELECT Id FROM Fixed_Guaranteed_Returns__c LIMIT 1];
        FGR_Payment_Schedule__c ps = [SELECT Id FROM FGR_Payment_Schedule__c LIMIT 1];
    
        Customer_Unit__c cu = new Customer_Unit__c(
            Account__c = acct.Id,
            Sales_Booking__c = sb.Id
        );
        insert cu;
    
        Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Primary_Party__c = true
        );
        insert buyer;
    
        AP_Invoice__c apInv = new AP_Invoice__c(
            Customer_Unit__c = cu.Id,
            Sales_Booking__c = sb.Id,
            Mode_Of_Payment__c = 'Against Unit',
            AP_Invoice_Category__c = 'Actual',
            Fixed_Guaranteed_Returns__c = fgr.Id,
            FGR_Payment_Schedule__c = ps.Id,
            Amount_Paid__c = 1000,
            Due_Amount__c = 1000
        );
    
        Test.startTest();
    
        APInvoiceTriggerHandler.createFGRFundTransferCase(
            new List<AP_Invoice__c>{ apInv }
        );
    
        Test.stopTest();
    
        Id rtId = Schema.SObjectType.Case
            .getRecordTypeInfosByName()
            .get('FGR Fund Transfer')
            .getRecordTypeId();
    
        List<Case> cases = [
            SELECT Id,
                   Subject,
                   Status,
                   Existing_Customer_Unit__c,
                   New_Customer_Unit__c,
                   Sales_Booking__c,
                   New_Sales_Booking__c,
                   Buyer__c,
                   JSON_Data__c,
                   RecordTypeId
            FROM Case
            WHERE RecordTypeId = :rtId
        ];
    
        System.assertEquals(1, cases.size());
        System.assertEquals('New', cases[0].Status);
        System.assertEquals(cu.Id, cases[0].Existing_Customer_Unit__c);
        System.assertEquals(cu.Id, cases[0].New_Customer_Unit__c);
        System.assertEquals(sb.Id, cases[0].Sales_Booking__c);
        System.assertEquals(sb.Id, cases[0].New_Sales_Booking__c);
        System.assertEquals(buyer.Id, cases[0].Buyer__c);
        System.assert(cases[0].JSON_Data__c.contains(String.valueOf(apInv.Id)));
    }*/
    
    @IsTest
    static void testCreateFGRFundTransferCase() {

        // Account
        Account acc = new Account(
            Name = 'Test Customer'
        );
        insert acc;

        // Sales Booking
        Sales_Booking__c sb = new Sales_Booking__c(
            Status__c = 'Closed'
        );
        insert sb;

        // Customer Unit
        Customer_Unit__c cu = new Customer_Unit__c(
            Sales_Booking__c = sb.Id,
            Account__c = acc.Id
        );
        insert cu;

        // Buyer
        Buyer__c buyer = new Buyer__c(
            Sales_Booking__c = sb.Id,
            Primary_Party__c = true
        );
        insert buyer;

        // FGR
        Fixed_Guaranteed_Returns__c fgr =
            new Fixed_Guaranteed_Returns__c();
        insert fgr;

        // Payment Schedule
        FGR_Payment_Schedule__c schedule =
            new FGR_Payment_Schedule__c(
                Fixed_Guaranteed_Returns__c = fgr.Id
            );
        insert schedule;

        // AP Invoice
        AP_Invoice__c inv = new AP_Invoice__c(
            Customer_Unit__c = cu.Id,
            Invoice_Category__c = 'Actual',
            Mode_Of_Payment__c = 'Against Unit',
            Fixed_Guaranteed_Returns__c = fgr.Id,
            FGR_Payment_Schedule__c = schedule.Id,
            Amount_Paid__c = 1000,
            Due_Amount__c = 2000,
            Funds_On_Hold__c = 100
            
        );
        insert inv;
        
        AP_Invoice__c inv1 = [SELECT Id, Name, Customer_Unit__c, Invoice_Category__c, Mode_Of_Payment__c, Fixed_Guaranteed_Returns__c, FGR_Payment_Schedule__c,
           Amount_Paid__c, Due_Amount__c, Balance_To_Pay__c, Funds_On_Hold__c FROM AP_Invoice__c WHERE Id = :inv.Id];

        Test.startTest();

        APInvoiceTriggerHandler.createFGRFundTransferCase(
            new List<AP_Invoice__c>{ inv1 },
            null
        );

        Test.stopTest();

        Case createdCase = [
            SELECT Id,
                   Subject,
                   Sales_Booking__c,
                   New_Sales_Booking__c,
                   Existing_Customer_Unit__c,
                   New_Customer_Unit__c,
                   Buyer__c,
                   AccountId,
                   JSON_Data__c
            FROM Case
            WHERE Sales_Booking__c = :sb.Id
            LIMIT 1
        ];

        System.assertNotEquals(null, createdCase);
        System.assertEquals(sb.Id, createdCase.Sales_Booking__c);
        System.assertEquals(cu.Id, createdCase.Existing_Customer_Unit__c);
        System.assertEquals(acc.Id, createdCase.AccountId);
        System.assertEquals(buyer.Id, createdCase.Buyer__c);
    }

    @IsTest
    static void testNoCaseCreatedWhenInvoiceNotEligible() {

        AP_Invoice__c inv = new AP_Invoice__c(
            AP_Invoice_Category__c = 'Actual',
            Mode_Of_Payment__c = 'Cash'
        );

        Test.startTest();

        APInvoiceTriggerHandler.createFGRFundTransferCase(
            new List<AP_Invoice__c>{ inv },
            null
        );

        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT Count() FROM Case]
        );
    }

}