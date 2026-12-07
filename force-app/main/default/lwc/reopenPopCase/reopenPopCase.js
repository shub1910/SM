import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';
import reopenCase from '@salesforce/apex/ReopenPopCaseController.reopenCase';

export default class ReopenPopCase extends LightningElement {
    @api recordId;
    isLoading = false;

    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    handleConfirm() {
        this.isLoading = true;
        reopenCase({ caseId: this.recordId })
            .then(() => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Success',
                    message: 'Case reopened. The receipt has been untagged and status updated.',
                    variant: 'success'
                }));
                getRecordNotifyChange([{ recordId: this.recordId }]);
                this.dispatchEvent(new CloseActionScreenEvent());
            })
            .catch(error => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: error?.body?.message || 'An error occurred while reopening the case.',
                    variant: 'error',
                    mode: 'sticky'
                }));
            })
            .finally(() => {
                this.isLoading = false;
            });
    }
}