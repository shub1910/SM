public class APInvoiceItemHelper {

    private static final Decimal EXTERNAL_SPLIT_PERCENT = 5;
    private static final String CATEGORY_EXTERNAL = 'External Commission';

    public class InvoiceRequest {
        public AP_Invoice__c invoice;
        public String commissionCategory;

        public InvoiceRequest(AP_Invoice__c invoice, String commissionCategory) {
            this.invoice = invoice;
            this.commissionCategory = commissionCategory;
        }
    }
    
    public static void createItems(List<InvoiceRequest> requests) {
        List<AP_Invoice_Item__c> itemsToInsert = new List<AP_Invoice_Item__c>();

        for (InvoiceRequest req : requests) {
            if (req.invoice == null || req.invoice.Id == null) continue;

            Decimal totalPercent = req.invoice.Commission_Percent__c;

            if (req.commissionCategory == CATEGORY_EXTERNAL) {
                for (Decimal pct : splitPercent(totalPercent)) {
                    itemsToInsert.add(buildItem(req.invoice, pct));
                }
            } else {
                itemsToInsert.add(buildItem(req.invoice, totalPercent));
            }
        }

        if (!itemsToInsert.isEmpty()) {
            List<Database.SaveResult> results = Database.insert(itemsToInsert, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    System.debug('AP Invoice Item insert failed for invoice '
                        + itemsToInsert[i].AP_Invoice__c + ': ' + results[i].getErrors()[0].getMessage());
                }
            }
        }
    }

    private static AP_Invoice_Item__c buildItem(AP_Invoice__c inv, Decimal commissionPercent) {
        AP_Invoice_Item__c item = new AP_Invoice_Item__c();
        item.AP_Invoice__c         = inv.Id;
        item.VAT_Percent__c        = inv.VAT_Percent__c;
        item.Commission_Percent__c = commissionPercent;
        return item;
    }
    
    @TestVisible
    private static List<Decimal> splitPercent(Decimal totalPercent) {
        List<Decimal> parts = new List<Decimal>();
        if (totalPercent == null || totalPercent <= 0) {
            parts.add(totalPercent);
            return parts;
        }
        Decimal remaining = totalPercent;
        while (remaining > 0) {
            Decimal chunk = remaining > EXTERNAL_SPLIT_PERCENT ? EXTERNAL_SPLIT_PERCENT : remaining;
            parts.add(chunk);
            remaining -= chunk;
        }
        return parts;
    }
}