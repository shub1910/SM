import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import deactivateAndCancelInvoices from '@salesforce/apex/PaymentPlanTermsDeactivateCtrl.deactivateAndCancelInvoices';

export default class PaymentPlanTermsDeactivate extends LightningElement {
    @api recordId;
    isLoading = false;

    handleConfirm() {
        this.isLoading = true;
        deactivateAndCancelInvoices({ recordId: this.recordId })
            .then(result => {
                if (result.responseMsg === 'success') {
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Success',
                            message: result.IdOrErrorMsg,
                            variant: 'success'
                        })
                    );
                    this.closeAction();
                    // Refresh the view to reflect the field updates
                    eval("$A.get('e.force:refreshView').fire();");
                } else {
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error',
                            message: result.IdOrErrorMsg,
                            variant: 'error'
                        })
                    );
                }
            })
            .catch(error => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error processing request',
                        message: error.body ? error.body.message : error.message,
                        variant: 'error'
                    })
                );
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}