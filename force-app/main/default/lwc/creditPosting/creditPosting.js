import createCreditPosting from '@salesforce/apex/CreditPostingController.createCreditPosting';
import { api, LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';

export default class CreditPosting extends NavigationMixin(LightningElement) {
    @api recordId;
    @track isLoading = true;
    async connectedCallback() {
        const urlParams = new URL(window.location.href).searchParams;
        this.recordId = urlParams.get('strRecordId');

        if(this.recordId){
            let result = await createCreditPosting({recordId: this.recordId});
            if(result.success){
                this.navigateToRecordPage();
            }else{
                this.showToast(
                    'Error',
                    result.message,
                    'error'
                );
            }
        }else{
            this.showToast(
                'Error',
                'No recordId found, please make sure to pass the record Id on strRecordId parameter.',
                'error'
            );
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant,
            mode: 'dismissable'
        }));
    }
    navigateToRecordPage() {
        const baseUrl = window.location.origin;
        window.location.assign(`${baseUrl}/${this.recordId}`);
    }
}