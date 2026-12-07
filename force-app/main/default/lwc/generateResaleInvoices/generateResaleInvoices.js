import { LightningElement, api } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import generateInvoices from '@salesforce/apex/GenerateResaleInvoicesController.generateInvoices';

export default class GenerateResaleInvoices extends LightningElement {
    _recordId;
    @api set recordId(value) {
        this._recordId = value;
        if (value) {
            this.processInvoices();
        }
    }
    get recordId() {
        return this._recordId;
    }
    
    isLoading = true;
    statusMessage = 'Initializing...';

    connectedCallback() {
        // Initialization if needed
    }

    processInvoices() {
        this.isLoading = true;
        this.statusMessage = 'Processing Invoices and Applying Payments...';
        
        generateInvoices({ caseId: this.recordId })
            .then(result => {
                this.isLoading = false;
                if (result === 'Success') {
                    this.statusMessage = 'Invoices generated and payments applied successfully.';
                    this.showToast('Success', 'Invoices generated and payments applied successfully.', 'success');
                } else {
                    this.statusMessage = result;
                    this.showToast('Error', result, 'error');
                }
            })
            .catch(error => {
                this.isLoading = false;
                let errorMessage = 'Unknown error';
                if (error && error.body && error.body.message) {
                    errorMessage = error.body.message;
                } else if (error && error.message) {
                    errorMessage = error.message;
                }
                this.statusMessage = 'Error: ' + errorMessage;
                this.showToast('Error', errorMessage, 'error');
            });
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(event);
    }
}