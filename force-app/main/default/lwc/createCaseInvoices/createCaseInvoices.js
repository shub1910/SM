import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import LightningConfirm from "lightning/confirm";
import createInvoicesFromCase from '@salesforce/apex/CreateInvoiceController.createInvoicesFromCase';
export default class CreateCaseInvoices extends NavigationMixin(LightningElement) {
    _recordId; 
    isLoading = false;

    @api set recordId(value) {
        this._recordId = value;
        this.handleConfirmClick();
    }

    get recordId() {
        return this._recordId;
    }

    async handleConfirmClick() {
        const result = await LightningConfirm.open({
            message: "Are you sure you want to create invoices for all payment terms on this case?",
            variant: "header",
            theme: "warning",
            label: "Create Invoices"
        });
        if (result) {
            this.isLoading = true;
            createInvoicesFromCase({ caseId: this.recordId })
            .then((result) => {
                console.log('Invoice creation result', result);
                if (result.responseMsg === 'success') {
                    this.showToastAlert('Success', 'success', `invoices created successfully`);
                    if (result.recId) {
                        // Navigate to the first invoice if available
                        this.navigateToRecordPage(result.recId);
                    } else {
                        this.closeAction();
                    }
                } else {
                    this.showToastAlert('Error', 'error', result.IdOrErrorMsg || 'Failed to create invoices');
                    this.closeAction();
                }
            })
            .catch((error) => {
                console.error('Error creating invoices', error);
                this.showToastAlert('Error', 'error', 'Failed to create invoices');
                this.closeAction();
            })
            .finally(() => {
                this.isLoading = false;
            });
        } else {
            this.closeAction();
        }
    }
    navigateToRecordPage(recordId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: 'Invoice__c',
                actionName: 'view'
            }
        });
    }
    showToastAlert(title, type, msg) {
        const evt = new ShowToastEvent({
            title: title,
            message: msg,
            variant: type,
        });
        this.dispatchEvent(evt);
        setTimeout(() => {
            this.closeAction();
        }, 3000);
    }
    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}