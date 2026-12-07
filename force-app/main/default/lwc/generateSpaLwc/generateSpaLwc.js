import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateSPA from '@salesforce/apex/GenerateSPALWCController.getCustomerUnitsAndGenerateSPA';

// MS - KYC  | 05-11-2025  | Added KYC Validation for SPA Generation.
export default class GenerateSpaLwc extends LightningElement {
    @api recordId;
    isLoading = true;
    initialized = false;

    renderedCallback() {
        if (!this.initialized) {
            this.initialized = true;
            // Delay to ensure recordId is set
            setTimeout(() => {
                if (this.recordId) {
                    console.log('recordId is:', this.recordId);
                    this.generateSPAImperative();
                } else {
                    console.error('recordId still undefined in setTimeout.');
                    this.showToastAlert('Error', 'Missing record Id. Cannot generate SPA.', 'error');
                    this.isLoading = false;
                    this.closeAction();
                }
            }, 300); // You can increase this to 200-300ms if needed
        }
    }

    generateSPAImperative() {
        console.log('Calling Apex generateSPA with Id:', this.recordId);

        generateSPA({ salesBookingId: this.recordId })
            .then(result => {
                console.log('SPA result from Apex:', result);
                if (result === 'registrationError') {
                    this.showToastAlert('Error', 'Please register the Agency before generating the SPA.', 'error');
                } else if (result === 'escrowValidation') {
                    this.showToastAlert('Error', 'SPA cannot be generated until the Escrow Account is linked to the Project.', 'error');
                } else if (result === 'kycNotCompleted') { // MS - KYC
                    this.showToastAlert('Error', 'SPA cannot be generated until KYC is completed for all buyers.', 'error');
                } else if (result === 'success') {
                    this.showToastAlert('Success', 'SPA Generation is in process. Please check the document section after 2 mins.', 'success');
                } else if (result === 'reraRegistrationValidation') { //Added by Adarsh | 23-10-2025 | RERA Registration Validation
                    this.showToastAlert('Error', 'SPA cannot be generated until the RERA Registration is completed.', 'error');
                } else {
                    this.showToastAlert('Error', 'Unexpected response: ' + result, 'error');
                }
            })
            .catch(error => {
                console.error('SPA generation failed:', error);
                this.showToastAlert('Error', 'Operation failed: ' + (error.body?.message || error.message), 'error');
            })
            .finally(() => {
                this.isLoading = false;
                this.closeAction();
            });
    }

    showToastAlert(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant
        }));
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}