import { LightningElement, api, track } from 'lwc';
import reverseFundTransfer from '@salesforce/apex/ReverseFundTransferController.reverseFundTransfer';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class ReverseFundTransfer extends LightningElement {
    @api recordId;
    @api objectApiName;
    @track ftReversalReason = '';
    @track isShowModal = true;
    @track isLoading = false;
    @track isFormValid = false;

    @track isButtonDisabled = true;
    maxCharLimit = 240;

    get charCount() {
        return this.ftReversalReason ? this.ftReversalReason.length : 0;
    }

    get isLimitExceeded() {
        return this.charCount > this.maxCharLimit;
    }

    get disableButton() {
        return this.isButtonDisabled || this.isLoading;
    }

    // 🔹 textarea input handler
    handleReversalReasonChange(event) {
        this.ftReversalReason = event.target.value.trim();
        const length = this.charCount;

        // Disable button if empty or exceeds limit
        if (length === 0 || length > this.maxCharLimit) {
            this.isButtonDisabled = true;
        } else {
            this.isButtonDisabled = false;
        }

        this.isFormValid = !this.isButtonDisabled;
        console.log('Textarea value:', this.ftReversalReason);
    }

    // 🔹 main logic
    reverseFundTransfer() {
        if (!this.isFormValid) {
            const textarea = this.template.querySelector('lightning-textarea');
            textarea.reportValidity();
            return;
        } else {
            this.isLoading = true;
            console.log('Inside reverseFundTransfer');

            if (this.recordId && this.objectApiName) {
                reverseFundTransfer({
                    fundTransferCaseId: this.recordId,
                    ftReversalReason: this.ftReversalReason
                })
                .then(result => {
                    this.handleToastMessage('Success', result);
                    this.isShowModal = false;
                    this.isLoading = false;
                })
                .catch(error => {
                    this.handleToastMessage('Error', 'Unexpected error: ' + JSON.stringify(error));
                    this.isLoading = false;
                });
            }
        }
    }

    handleToastMessage(toastType, message){
        var variant;
        toastType == "Success" ? variant = "success" : (toastType == "Error" ? variant = "error": variant = "");
        const event = new ShowToastEvent({
            title: toastType,
            message: message,
            variant: variant,
            mode: "dismissable"
          });
        this.dispatchEvent(event);
        setTimeout(() => {window.location.reload()},2000)
    }
}