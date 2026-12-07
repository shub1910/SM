import { LightningElement, api, track } from 'lwc';
import invokeNotaryNoticeBatch from '@salesforce/apex/CustomerUnitNotaryNoticeEmailInvoker.invokeNotaryNoticeBatch';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class SendNotaryNoticeButton extends LightningElement {
    @api recordId;
    @track isLoading = false;

    async confirmSend() {
        this.isLoading = true;
        try {
            const result = await invokeNotaryNoticeBatch({ recordId: this.recordId });
            this.dispatchEvent(
                new ShowToastEvent({
                    title: result.startsWith('Error') ? 'Error' : 'Success',
                    message: result,
                    variant: result.startsWith('Error') ? 'error' : 'success'
                })
            );
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error.body ? error.body.message : error.message,
                    variant: 'error'
                })
            );
        } finally {
            this.isLoading = false;
            this.dispatchEvent(new CloseActionScreenEvent());
        }
    }

    cancelSend() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}