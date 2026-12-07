import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import sendEmail from '@salesforce/apex/ProceedPaymentInvoiceController.sendEmail';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class PaymentInvoiceRedirect extends LightningElement {
    @api recordId;
    @track dueAmount;
    @track isProceedClicked = false;
    handleAmountChange(event) {
        this.dueAmount = event.target.value;
    }

    handleProceedClick() {
        sendEmail({ recordId: this.recordId, dueAmount: this.dueAmount})
            .then(() => {
                this.showToast('Success', 'Email sent and record updated successfully', 'success');
                this.isProceedClicked = true;
                this.dispatchEvent(new CloseActionScreenEvent());
            })
            .catch(error => {
                this.showToast('Error', 'Failed to send email or update record', 'error');
        });    
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title,
            message,
            variant
        });
        this.dispatchEvent(event);
    }
}