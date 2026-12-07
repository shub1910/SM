import { api, LightningElement } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import sendHandoverLetterViaDocusing from '@salesforce/apex/Send_Document_Via_Docusign_Controller.sendHandoverLetterViaDocusing';

export default class SendHandoverLetterViaDocusign extends NavigationMixin(LightningElement) {

    @api recordId;
    loading = false;
    hasSent = false;

    async connectedCallback(){
        this.showSpinner();
        this.iterativeCallTillRecordIdPopulated();
    }

    iterativeCallTillRecordIdPopulated(){
        setTimeout(() => {
            if(this.recordId && !this.hasSent) {
                this.hasSent = true;
               this.sendHandoverLetter();
            }  
            else{
                this.iterativeCallTillRecordIdPopulated();
            }    
        }, 1000);
    }

    sendHandoverLetter(){
        sendHandoverLetterViaDocusing({ "salesBookingId": this.recordId,"documentType" : "Handover Letter" })
        .then(result=>{
            if(result == 'success') this.showSuccessMessage('Handover Letter sent !!');
            else this.showErrorMessage(result);
            this.hideSpinner();
            this.closeAction();
        })
        .catch(err =>{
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