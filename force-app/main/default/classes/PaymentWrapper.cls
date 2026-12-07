public class PaymentWrapper implements Comparable {
    public SObject payment;
    public Date customDate;

    public PaymentWrapper(SObject payment, Date customDate) {
        this.payment = payment;
        this.customDate = customDate;
    }

    public Integer compareTo(Object obj) {
        PaymentWrapper other = (PaymentWrapper)obj;
        if (this.customDate == other.customDate) {
			return 0;
		} else if (this.customDate < other.customDate) {
			return -1;
		} else {
			return 1;
		}
    }
}