import { api, LightningElement } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import sendFGRNOCViaDocusign from '@salesforce/apex/Send_Document_Via_Docusign_Controller.sendFGRNOCViaDocusign';

export default class SendFGRNOCViaDocusign extends NavigationMixin(LightningElement) {
    @api recordId;
    loading = false;

    async connectedCallback(){
        this.showSpinner();
        this.iterativeCallTillRecordIdPopulated();
    }

    iterativeCallTillRecordIdPopulated(){
        setTimeout(() => {
            if(this.recordId) this.sendFGRNOC();
            else this.iterativeCallTillRecordIdPopulated();
        }, 1000);
    }

    sendFGRNOC(){
        sendFGRNOCViaDocusign({ "bookingId": this.recordId, "documentType" : "Generated FGR NOC" })
        .then(result => {
            if(result == 'success') this.showSuccessMessage('FGR NOC sent successfully!');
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