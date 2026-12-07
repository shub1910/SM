public class ReceiptCustomSort implements Comparable  {
	public Receipt__c rec;

    public ReceiptCustomSort(Receipt__c r) {
        this.rec = r;
    }

    public Integer compareTo(Object o) {
        ReceiptCustomSort other = (ReceiptCustomSort) o;
        if (this.rec.Receipt_Date__c > other.rec.Receipt_Date__c) return 1;
        if (this.rec.Receipt_Date__c < other.rec.Receipt_Date__c) return -1;
        return 0;
    }
}