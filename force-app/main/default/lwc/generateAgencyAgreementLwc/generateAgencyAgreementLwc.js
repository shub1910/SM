import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';

import generateAgencyAgreement from '@salesforce/apex/GenerateAgencyAgreementController.generateAgreement';
import saveAgencyAgreementDocument from '@salesforce/apex/GenerateAgencyAgreementController.saveAgreementDocument'; 

export default class GenerateAgencyAgreementLwc extends LightningElement {
    @api recordId;
    @track pdfUrl;                    
    @track agencyAgreementId;        
    @track vfPageName;                
    @track isLoading = false;         

    stopSpinner = false;             
    hasGenerated = false;

    connectedCallback() {
        console.log('LWC loaded, waiting for recordId...');
        this.waitForRecordId();
    }

    waitForRecordId(){
        const interval = setInterval(() => {
            console.log('Checking recordId:', this.recordId);
            if (this.recordId && !this.hasGenerated) {
                clearInterval(interval);
                this.hasGenerated = true;
                this.generateAgreement();
            }
        }, 200);
    }

    async generateAgreement() {
        try {
            this.isLoading = true;

            const result = await generateAgencyAgreement({ agencyId: this.recordId });
            console.log('generateAgencyAgreement result:', result);

            if (result) {
                this.agencyAgreementId = result.agreementId;
                this.vfPageName = result.isCorporate ? 'AgencyAgreement_Corporate' : 'AgencyAgreement_Individual'; 
                this.pdfUrl = `/apex/${this.vfPageName}?id=${this.recordId}`; 

                this.showToastAlert('success', 'PDF generated. Preview it below.'); 
            } else {
                this.showToastAlert('error', 'Unable to generate agency agreement.');
                this.closeAction();
            }
        } catch (error) {
            console.error('Error generating agreement:', error);
            this.showToastAlert('error', 'Error: ' + (error.body?.message || error.message));
            this.closeAction();
        } finally {
            this.isLoading = false;
        }
    }

    async saveDocument() {
        try {
            this.isLoading = true;

            const result = await saveAgencyAgreementDocument({
                 agencyId: this.recordId, 
                vfPageName: this.vfPageName
            });

            console.log('Agreement saved:', result);
            this.showToastAlert('success', 'Agreement saved to Documents.');
            this.closeAction();
        } catch (error) {
            console.error('Error saving agreement:', error);
            this.showToastAlert('error', 'Error saving: ' + (error.body?.message || error.message));
        } finally {
            this.isLoading = false;
        }
    }

    showToastAlert(variant, message) {
    this.dispatchEvent(
        new ShowToastEvent({
            title: variant === 'success' ? 'Success' : 'Error',
            message: message,
            variant: variant
        })
    );
}


    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}