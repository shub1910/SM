@IsTest
private class APInvoiceItemHelperTest {

    @IsTest
    static void splitPercentCreatesFivePercentChunks() {
        System.assertEquals(
            new List<Decimal>{ 5, 5, 2 },
            APInvoiceItemHelper.splitPercent(12),
            'External commission should be split into 5 percent chunks with the remainder last.'
        );
        System.assertEquals(
            new List<Decimal>{ 5 },
            APInvoiceItemHelper.splitPercent(5),
            'A value equal to the split size should stay as one chunk.'
        );
        System.assertEquals(
            new List<Decimal>{ null },
            APInvoiceItemHelper.splitPercent(null),
            'Null percentages should be preserved for downstream validation.'
        );
        System.assertEquals(
            new List<Decimal>{ 0 },
            APInvoiceItemHelper.splitPercent(0),
            'Zero percentages should not create extra chunks.'
        );
    }

    @IsTest
    static void createItemsSplitsExternalCommissionInvoice() {
        AP_Invoice__c invoice = new AP_Invoice__c(
            Commission_Percent__c = 12,
            VAT_Percent__c = 5
        );
        insert invoice;

        Test.startTest();
        APInvoiceItemHelper.createItems(new List<APInvoiceItemHelper.InvoiceRequest>{
            new APInvoiceItemHelper.InvoiceRequest(invoice, 'External Commission')
        });
        Test.stopTest();

        List<AP_Invoice_Item__c> items = [
            SELECT AP_Invoice__c, Commission_Percent__c, VAT_Percent__c
            FROM AP_Invoice_Item__c
            WHERE AP_Invoice__c = :invoice.Id
            ORDER BY CreatedDate ASC, Name ASC
        ];

        System.assertEquals(3, items.size(), 'Twelve percent should create three invoice items.');
        System.assertEquals(5, items[0].Commission_Percent__c);
        System.assertEquals(5, items[1].Commission_Percent__c);
        System.assertEquals(2, items[2].Commission_Percent__c);
        for (AP_Invoice_Item__c item : items) {
            System.assertEquals(invoice.Id, item.AP_Invoice__c);
            System.assertEquals(5, item.VAT_Percent__c);
        }
    }

    @IsTest
    static void createItemsCreatesSingleItemForNonExternalAndSkipsInvalidRequests() {
        AP_Invoice__c invoice = new AP_Invoice__c(
            Commission_Percent__c = 7.5,
            VAT_Percent__c = 5
        );
        insert invoice;

        Test.startTest();
        APInvoiceItemHelper.createItems(new List<APInvoiceItemHelper.InvoiceRequest>{
            new APInvoiceItemHelper.InvoiceRequest(null, 'External Commission'),
            new APInvoiceItemHelper.InvoiceRequest(new AP_Invoice__c(Commission_Percent__c = 10), 'External Commission'),
            new APInvoiceItemHelper.InvoiceRequest(invoice, 'Internal Commission')
        });
        Test.stopTest();

        List<AP_Invoice_Item__c> items = [
            SELECT AP_Invoice__c, Commission_Percent__c, VAT_Percent__c
            FROM AP_Invoice_Item__c
            WHERE AP_Invoice__c = :invoice.Id
        ];

        System.assertEquals(1, items.size(), 'Only the valid non-external invoice should create an item.');
        System.assertEquals(invoice.Id, items[0].AP_Invoice__c);
        System.assertEquals(7.5, items[0].Commission_Percent__c);
        System.assertEquals(5, items[0].VAT_Percent__c);
    }
}
