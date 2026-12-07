/*@IsTest
private class InvoiceNotificationsPlatformEventTest {

    @IsTest
    static void testBatchExecution() {

        Date targetDate = Date.today().addDays(30);

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;

        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = acc.Id,
            Deal_Status__c = 'Sold',
            Project__c = proj.Id
        );
        insert sb;
        
        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert cu;

        Invoice__c inv1 = new Invoice__c(
            Invoice_Due_Date__c = targetDate,
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = cu.Id
        );

        Invoice__c inv2 = new Invoice__c(
            Invoice_Due_Date__c = targetDate.addDays(-5),
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = cu.Id
        );

        insert new List<Invoice__c>{inv1, inv2};

        System.Test.startTest();
        InvoiceNotificationsPlatformEventsBatch batch = new InvoiceNotificationsPlatformEventsBatch();
        Database.executeBatch(batch, 2);
        System.Test.stopTest();
    }

    @IsTest
    static void testBatchWithNoInvoices() {

        InvoiceNotificationsPlatformEventsBatch batch = new InvoiceNotificationsPlatformEventsBatch();

        System.Test.startTest();
        Database.executeBatch(batch, 2);
        System.Test.stopTest();
    }

    @IsTest
    static void testBatchWithDifferentDueDates() {

        Account acc = new Account(Name = 'Account2');
        insert acc;

        Project__c proj = new Project__c(Name = 'Proj2');
        insert proj;

        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = acc.Id,
            Deal_Status__c = 'Sold',
            Project__c = proj.Id
        );
        insert sb;
        
        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert cu;

        Date today = Date.today();

        Invoice__c inv = new Invoice__c(
            Invoice_Due_Date__c = today,
            Sales_Booking__c = sb.Id,
            Customer_Unit__c = cu.Id
        );
        insert inv;

        System.Test.startTest();
        InvoiceNotificationsPlatformEventsBatch batch = new InvoiceNotificationsPlatformEventsBatch();
        Database.executeBatch(batch, 1);
        System.Test.stopTest();
    }
}*/

@IsTest
private class InvoiceNotificationsPlatformEventTest {

    @IsTest
    static void testBatchExecutionWithLabelOffsets() {

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;

        Sales_Booking__c sb = new Sales_Booking__c(
            Account__c = acc.Id,
            Deal_Status__c = 'Sold',
            Project__c = proj.Id
        );
        insert sb;
        
        Customer_Unit__c cu = new Customer_Unit__c(Sales_Booking__c = sb.Id);
        insert cu;

        List<Invoice__c> invoices = new List<Invoice__c>();
        Integer[] offsets = new Integer[]{-20, -5, 0, 7, 14};

        for (Integer off : offsets) {
            invoices.add(new Invoice__c(
                Invoice_Due_Date__c = Date.today().addDays(off),
                Sales_Booking__c = sb.Id,
                Customer_Unit__c = cu.Id
            ));
        }

        insert invoices;

        // Create Invoice_Item__c records to populate BalanceToPay__c via roll-up
        List<Invoice_Item__c> items = new List<Invoice_Item__c>();
        for (Invoice__c inv : invoices) {
            items.add(new Invoice_Item__c(
                Invoice__c = inv.Id,
                Immediate_Registration_fees__c = 50,
                Due_Amount_Number__c = 30,
                VAT__c = 2,
                Paid_Amount__c = 0,
                Adjust_Amount__c = 0
            ));
        }
        insert items;

        invoices = [SELECT Id, BalanceToPay__c FROM Invoice__c WHERE Id IN :invoices];

        System.Test.startTest();
        InvoiceNotificationsPlatformEventsBatch batch = new InvoiceNotificationsPlatformEventsBatch();
        Database.executeBatch(batch);
        System.Test.stopTest();

        for (Invoice__c inv : invoices) {
            System.assert(inv.BalanceToPay__c > 0, 'BalanceToPay__c should be greater than 0');
        }
    }

    @IsTest
    static void testBatchWithNoInvoices() {
        InvoiceNotificationsPlatformEventsBatch batch = new InvoiceNotificationsPlatformEventsBatch();

        System.Test.startTest();
        Database.executeBatch(batch);
        System.Test.stopTest();
    }
}