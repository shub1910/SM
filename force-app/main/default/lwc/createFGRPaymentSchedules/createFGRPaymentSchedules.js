import { LightningElement, api, track } from 'lwc';
import createPS from '@salesforce/apex/createFGRPaymentSchedulesController.createPaymentSchedules';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
export default class CreateFGRPaymentSchedules extends NavigationMixin(LightningElement) {
    @api recordId;
    loading = false;

    async connectedCallback(){
        this.showSpinner();
        this.iterativeCallTillRecordIdPopulated();
    }

    iterativeCallTillRecordIdPopulated(){
        setTimeout(() => {
            if(this.recordId) this.createPaymentSchedules();
            else this.iterativeCallTillRecordIdPopulated();
        }, 1000);
    }

    createPaymentSchedules() {
        createPS({ recordId: this.recordId })
            .then((result) => {
                if (result == 'Success') {
                    this.showSuccessMessage('FGR Payment Schedules generated successfully!');
                } else {
                    this.showErrorMessage('Please check all the details on FGR and try again.');
                }
                this.hideSpinner();
    
                // Delay closing the screen to allow toast to show
                setTimeout(() => this.closeAction(), 300);
            })
            .catch(error => {
                console.log('error occurred', JSON.stringify(error));
                this.showErrorMessage(error?.body?.message || 'An unexpected error occurred.');
                this.hideSpinner();
    
                // Delay closing the screen to allow toast to show
                setTimeout(() => this.closeAction(), 300);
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