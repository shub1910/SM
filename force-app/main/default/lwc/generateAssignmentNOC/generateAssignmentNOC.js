import { api, wire, LightningElement } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateNOC from '@salesforce/apex/assignmentNOCHandler.generateNOC';

export default class GenerateAssignmentNOC extends LightningElement {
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
        generateNOC({ caseId: this.recordId })
            .then(result => {
                console.log('data :::::' + result);
                if (result) {

                    if (result == 'Success') {
                        this.stopSpinner = true;
                        this.showToastAlert('Success', 'NOC Generation is in process. Please check document section after a while.', 'Success');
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
                this.showToastAlert('Error', 'NOC Generation failed.', 'Error');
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