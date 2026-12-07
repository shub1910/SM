import { api, LightningElement } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import sendAgencyAgreementViaDocusign from '@salesforce/apex/Send_Document_Via_Docusign_Controller.sendAgencyAgreementViaDocusign';

export default class SendAgencyAgreementViaDocusign extends NavigationMixin(LightningElement) {
    @api recordId;
    loading = false;

    async connectedCallback(){
        this.showSpinner();
        this.iterativeCallTillRecordIdPopulated();
    }

    iterativeCallTillRecordIdPopulated(){
        setTimeout(() => {
            if(this.recordId) this.sendAgencyAgreement();
            else this.iterativeCallTillRecordIdPopulated();
        }, 1000);
    }

    sendAgencyAgreement(){
        sendAgencyAgreementViaDocusign({ "agencyId": this.recordId, "documentType" : "Agency Agreement" })
        .then(result => {
            if(result == 'success') this.showSuccessMessage('Agency Agreement sent successfully!');
            else this.showErrorMessage(result);
            this.hideSpinner();
            this.closeAction();
        })
        .catch(error => {
            console.log('error occurred', JSON.stringify(error));
            this.showErrorMessage(error.body.message);
            this.hideSpinner();
            this.closeAction();
        });
    }

    closeAction(){
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showSuccessMessage(message){
        const event = new ShowToastEvent({
            title: 'Success',
            message: message,
            variant: 'success',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }
    
    showErrorMessage(message){
        const event = new ShowToastEvent({
            title: 'Error',
            message: message,
            variant: 'error',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }

    showSpinner(event){
        this.loading = true;
    }
    
    hideSpinner(event){
        this.loading = false;
    }
}