import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateHandoverUndertaking from '@salesforce/apex/handoverUndertakingController.getCaseNGenerateUndertaking';

export default class GenerateHandoverUndertaking extends LightningElement {

    @api recordId;
    @api stopSpinner = false;
    isLoading = false;
    hasRendered = false;

    connectedCallback() {
        // Initialize component or fetch necessary data if needed
        console.log('Record ID:', this.recordId);
    }

    renderedCallback() {
        console.log('Record ID:1 ', this.recordId);
        if (this.recordId && !this.hasRendered) {
            this.hasRendered = true;
            console.log('Record ID:', this.recordId);
            this.handleGenerateUndertaking();
        }
    }

    // Handle button click
    handleGenerateUndertaking() {
        this.isLoading = true;
        
        generateHandoverUndertaking({ caseId: this.recordId })
            .then(result => {
                console.log('data :::::' + result);
                if (result === 'success') {
                    this.showToastAlert('success', 'Notice Generation is in process. Please check document section after a while.');
                } else {
                    this.showToastAlert('error', 'Notice Generation failed.');
                }
                this.closeAction();
            })
            .catch(error => {
                console.error('Error generating handover undertaking:', error);
                this.showToastAlert('error', 'Notice Generation failed: ' + error.body?.message || error.message);
                this.closeAction();
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    showToastAlert(type, msg) {
        const evt = new ShowToastEvent({
            message: msg,
            variant: type,
        });
        this.dispatchEvent(evt);
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}