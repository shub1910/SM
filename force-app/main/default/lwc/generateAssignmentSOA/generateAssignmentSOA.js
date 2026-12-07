import { api, wire, LightningElement } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateSOA from '@salesforce/apex/assignmentNOCHandler.generateSOA';

export default class GenerateAssignmentSOA extends LightningElement {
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
        generateSOA({ caseId: this.recordId })
            .then(result => {
                console.log('data :::::' + result);
                if (result) {

                    if (result == 'Success') {
                        this.stopSpinner = true;
                        this.showToastAlert('Success', 'SOA Generation is in process. Please check document section after a while.', 'Success');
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
                this.showToastAlert('Error', 'SOA Generation failed.', 'Error');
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