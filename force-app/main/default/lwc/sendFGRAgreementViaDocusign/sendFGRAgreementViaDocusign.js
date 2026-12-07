import { api, LightningElement } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';

import sendAgencyAgreementViaDocusign from '@salesforce/apex/Send_Document_Via_Docusign_Controller.sendAgencyAgreementViaDocusign';
//--Added by Suresh
import sendFGRAgreementROIViaDocusign from '@salesforce/apex/Send_Document_Via_Docusign_Controller.sendFGRAgreementROIViaDocusign';
//--Added by Suresh
import getAccountType from '@salesforce/apex/Send_Document_Via_Docusign_Helper.getBuyerType';

export default class SendAgencyAgreementViaDocusign extends NavigationMixin(LightningElement) {

    @api recordId; 
    loading = false;
    //--Added by Suresh
    accountType;

    //--Updated by Suresh to wait until we fetch recordId
    async connectedCallback() {
        this.showSpinner();
        this.waitForRecordId();
    }

    //--Added by Suresh
    waitForRecordId() {
        let timer = setInterval(async () => {
            if (this.recordId) {
                clearInterval(timer);
                await this.fetchAccountType();
                this.sendAgencyAgreement();
            }
        }, 300);
    }

    //--Added by Suresh
    async fetchAccountType() {
        try {
            this.accountType = await getAccountType({ bookingId: this.recordId });
        } catch (e) {
            console.error(e);
        }
    }

    iterativeCallTillRecordIdPopulated(){
        setTimeout(() => {
            if(this.recordId) this.sendAgencyAgreement();
            else this.iterativeCallTillRecordIdPopulated();
        }, 300);
    }

    //--Updated by Suresh to call sendFGRAgreementROIViaDocusign only when Buyer is 'Corporate'
    async sendAgencyAgreement() {
        this.showSpinner();

        try {
            let result;

            if (this.accountType === 'Corporate' || this.accountType === 'Individual') { //Added 'Individual' as well - Pruthvi Raj

                // For corporate → ROI route
                result = await sendFGRAgreementROIViaDocusign({
                    bookingId: this.recordId,
                    documentType: 'Generated FGR Agreement'
                });

            } else {
                // Normal route → Agency agreement
                result = await sendAgencyAgreementViaDocusign({
                    agencyId: this.recordId,
                    documentType: 'Broker Agreement'
                });
            }

            if (result === 'success') {
                this.showSuccessMessage('Agreement sent successfully!');
            } else {
                this.showErrorMessage(result);
            }

        } catch (error) {
            this.showErrorMessage(error.body?.message || error.message);
        } finally {
            this.hideSpinner();
            this.closeAction();
        }
    }

    closeAction(){
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showSuccessMessage(message){
        this.dispatchEvent(new ShowToastEvent({
            title: 'Success',
            message,
            variant: 'success'
        }));
    }

    showErrorMessage(message){
        this.dispatchEvent(new ShowToastEvent({
            title: 'Error',
            message,
            variant: 'error'
        }));
    }

    showSpinner(){ 
        this.loading = true; 
        }
    hideSpinner(){ 
        this.loading = false; 
        }
}