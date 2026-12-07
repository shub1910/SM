import { api, wire, LightningElement } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generatePaymentClearance from '@salesforce/apex/assignmentNOCHandler.generatePaymentClearance';

export default class GeneratePaymentClearanceCert extends LightningElement {
    @api recordId;
    @api stopSpinner = false;

    connectedCallback() {
        setTimeout(() => {
            if (this.recordId) {
                this.generateDocument();
            } else {
                console.error('recordId is not available');
                this.stopSpinner = true;
            }
        }, 200);
    }
    generateDocument() {
        generatePaymentClearance({ caseId: this.recordId })
            .then(result => {
                console.log('data :::::' + result);
                if (result) {

                    if (result == 'Success') {
                        this.stopSpinner = true;
                        this.showToastAlert('Success', 'Payment Clearance Certificate Generation is in process. Please check document section after a 2 mins.', 'Success');
                    }
                    else {
                        this.stopSpinner = true;
                        this.showToastAlert('Error', result, 'Error');
                        this.closeAction();
                    }

                }
                this.closeAction();
            })
            .catch(error => {
                this.stopSpinner = true;
                this.showToastAlert('Error', 'Payment Clearance Certificate Generation failed.', 'Error');
                this.closeAction();

            })
    }
    
    showToastAlert(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}