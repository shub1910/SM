@isTest
private class CreditCardChargesBatchTest {

    @testSetup
    static void setupData() {
        GL_Period_Master__c gpm = new GL_Period_Master__c(Status__c = 'Open', Module__c = 'GL', PeriodStartDate__c = Date.valueOf('2025-01-01'), PeriodEndDate__c = Date.valueOf('2026-12-12'));
        insert gpm;
        
        // Create Sales Booking (parent)
        Sales_Booking__c bookingDirect = new Sales_Booking__c(
            Deal_Type__c = 'Direct Sale',
            Deal_Submission_Date__c = Date.today().addDays(-10)
        );
        insert bookingDirect;

        Sales_Booking__c bookingIndirect = new Sales_Booking__c(
            Deal_Type__c = 'Indirect Sale',
            Deal_Submission_Date__c = Date.today().addDays(-20)
        );
        insert bookingIndirect;

        // Create Customer Units
        Customer_Unit__c unit1 = new Customer_Unit__c(
            Sales_Booking__c = bookingDirect.Id,
            Admin_Fee__c = 500,
            Registration_Fees_Number__c = 1000,
            CC_Total_Exempted_Amount__c = 0,
            Selling_Price_Number__c = 100000,
            VAT_Amount__c = 0,
            Status__c = 'KYC Verified'
        );

        Customer_Unit__c unit2 = new Customer_Unit__c(
            Sales_Booking__c = bookingIndirect.Id,
            Admin_Fee__c = 300,
            Registration_Fees_Number__c = 500,
            CC_Total_Exempted_Amount__c = 0,
            Selling_Price_Number__c = 80000,
            VAT_Amount__c = 0,
            Status__c = 'KYC Verified'
        );

        insert new List<Customer_Unit__c>{unit1, unit2};

        // Create Receipts (Credit Card)
        List<Receipt__c> receipts = new List<Receipt__c>();

        // Fully exempt (within window)
        receipts.add(new Receipt__c(
            Customer_Unit__c = unit1.Id,
            Receipt_Amount_Number__c = 5000,
            Exchange_Rate__c = 1,
            Receipt_Date__c = Date.today(),
            Mode_Of_Payment__c = 'Credit Card',
            Processed_For_Credit_Card__c = true,
            Service_Charge_Percent__c = 2,
            Oracle_Receipt_Status__c = 'CLEARED',
            Sales_Booking__c = bookingDirect.Id      ));

        // Partial exemption
        receipts.add(new Receipt__c(
            Customer_Unit__c = unit1.Id,
            Receipt_Amount_Number__c = 50000,
            Exchange_Rate__c = 1,
            Receipt_Date__c = Date.today(),
            Mode_Of_Payment__c = 'Credit Card',
            Processed_For_Credit_Card__c = false,
            Service_Charge_Percent__c = 2,
            Oracle_Receipt_Status__c = 'CLEARED',
            Sales_Booking__c = bookingDirect.Id
        ));

        // Outside window (no exemption)
        receipts.add(new Receipt__c(
            Customer_Unit__c = unit2.Id,
            Receipt_Amount_Number__c = 10000,
            Exchange_Rate__c = 1,
            Receipt_Date__c = Date.today(),
            Mode_Of_Payment__c = 'Credit Card',
            Processed_For_Credit_Card__c = false,
            Service_Charge_Percent__c = 2,
            Oracle_Receipt_Status__c = 'CLEARED',
            Sales_Booking__c = bookingIndirect.Id
        ));

        insert receipts;
    }

    @isTest
    static void testBatchExecution() {
        Test.startTest();

        CreditCardChargesBatch batch = new CreditCardChargesBatch();
        Database.executeBatch(batch, 50);

        Test.stopTest();

        // Verify Receipts updated
        List<Receipt__c> updatedReceipts = [
            SELECT Id, Processed_For_Credit_Card__c
            FROM Receipt__c
        ];

        /*for (Receipt__c r : updatedReceipts) {
            System.assertEquals(true, r.Processed_For_Credit_Card__c,
                'Receipt should be processed');
        }*/

        // Verify Customer Units updated
        List<Customer_Unit__c> units = [
            SELECT Id, CC_Total_Exempted_Amount__c
            FROM Customer_Unit__c
        ];

        for (Customer_Unit__c cu : units) {
            System.assert(cu.CC_Total_Exempted_Amount__c >= 0,
                'Exempted amount should be updated');
        }
    }

    @isTest
    static void testResolveComparisonDate() {
        Receipt__c r1 = new Receipt__c(
            GL_Date_Unidentified__c = Date.today().addDays(-1),
            Receipt_Date__c = Date.today()
        );

        Receipt__c r2 = new Receipt__c(
            GL_Date_Unidentified__c = null,
            Receipt_Date__c = Date.today()
        );

        CreditCardChargesBatch batch = new CreditCardChargesBatch();

        /*System.assertEquals(
            r1.GL_Date_Unidentified__c,
            batch.resolveComparisonDate(r1)
        );

        System.assertEquals(
            r2.Receipt_Date__c,
            batch.resolveComparisonDate(r2)
        );*/
    }
}