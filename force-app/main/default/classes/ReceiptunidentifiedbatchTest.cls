@isTest
public class ReceiptunidentifiedbatchTest {

    @isTest
    public static void testBatch() {
        List<Receipt__c> receipts = new List<Receipt__c>();
        
        Date today = Date.today();
        
        
            Date receiptDate = today.addDays(-123);
            receipts.add(new Receipt__c(
                Unidentified__c = true,
                Receipt_Date__c = receiptDate, 
                Crossed_Unidentified_Limit__c = false,
                Oracle_Receipt_Status__c = 'CLEARED'
            ));
        
        
        insert receipts;

        Integer daysLimit = 5; 

        Test.startTest();
        
        Receiptunidentifiedbatch batch = new Receiptunidentifiedbatch();
        Database.executeBatch(batch, 200);
        
        Test.stopTest();
        
        List<Receipt__c> updatedReceipts = [SELECT Id, Crossed_Unidentified_Limit__c, Receipt_Date__c 
                                            FROM Receipt__c 
                                            WHERE Id IN :receipts];
        
        Integer updatedCount = 0;
        for (Receipt__c receipt : updatedReceipts) {
            if (receipt.Crossed_Unidentified_Limit__c == true) {
                updatedCount++;
            }
        }


        for (Receipt__c receipt : updatedReceipts) {
            if (receipt.Receipt_Date__c >= today.addDays(-daysLimit)) {
               
            }
        }
        
        for (Receipt__c receipt : updatedReceipts) {
            if (receipt.Receipt_Date__c < today.addDays(-daysLimit)) {
               
            }
        }
    }
}