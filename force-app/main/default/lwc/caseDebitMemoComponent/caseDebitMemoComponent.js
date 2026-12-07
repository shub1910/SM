import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getCaseDebitMemoData from '@salesforce/apex/PenaltyWaiverController.getCaseDebitMemoData';
import updateCaseDebitMemos from '@salesforce/apex/PenaltyWaiverController.updateCaseDebitMemos';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class CaseDebitMemoManager extends LightningElement {
    @api recordId; // Automatically populated on Case record page

    @track isLoading = false;
    @track penaltyInvoices = [];
    @track penaltyAmount = 0;
    @track isAllInvoicesChecked = false;
    @track showErr = false;
    @track errMsg = '';

    _wiredResult;

    @wire(getCaseDebitMemoData, { caseId: '$recordId' })
    wiredData(result) {
        this._wiredResult = result;
        const { data, error } = result;
        if (data) {
            // Pre-populate invoices; tagged ones come back with isChecked = true from Apex
            this.penaltyInvoices = data.invoices ? data.invoices.map(inv => ({ ...inv })) : [];
            this._recalcTotals();
        } else if (error) {
            this.showErrorMessage(error.body?.message || 'Error loading debit memo data.');
        }
    }

    get hasInvoices() {
        return this.penaltyInvoices && this.penaltyInvoices.length > 0;
    }

    handleSelectionChange(event) {
        this.penaltyInvoices      = event.detail.invoices;
        this.penaltyAmount        = event.detail.totalAmount;
        this.isAllInvoicesChecked = event.detail.isAllChecked;
        this.resetError();
    }

    async handleSave() {
        this.isLoading = true;
        this.resetError();

        const selectedIds = this.penaltyInvoices
            .filter(inv => inv.isChecked)
            .map(inv => inv.Id);

        try {
            await updateCaseDebitMemos({ caseId: this.recordId, selectedDebitMemoIds: selectedIds,penaltyAmount:this.penaltyAmount});
            this.showSuccessMessage('Debit Memos updated successfully!');
            //await refreshApex(this._wiredResult); // Refresh to reflect saved state
            await notifyRecordUpdateAvailable([{ recordId: this.recordId }]);
            this.dispatchEvent(new CloseActionScreenEvent());
        } catch (error) {
            console.log('error>>'+JSON.stringify(error));
            this.showErrorMessage(error.body?.message || 'Error saving Debit Memos.');
        } finally {
            this.isLoading = false;
        }
    }

    /*handleCancel() {
         // Refresh the Case record on the page
        notifyRecordUpdateAvailable([{ recordId: this.recordId }]);
        // Close the quick action / screen window
        this.dispatchEvent(new CloseActionScreenEvent());
    }*/

    _recalcTotals() {
        let total = 0;
        let allChecked = this.penaltyInvoices.length > 0;
        this.penaltyInvoices.forEach(inv => {
            if (inv.isChecked) {
                total += inv.penaltyAmount ? inv.penaltyAmount : 0;
            } else {
                allChecked = false;
            }
        });
        this.penaltyAmount        = total;
        this.isAllInvoicesChecked = allChecked;
    }

    resetError() {
        this.showErr = false;
        this.errMsg  = '';
    }

    showSuccessMessage(message) {
        this.dispatchEvent(new ShowToastEvent({
            title: 'Success', message, variant: 'success', mode: 'dismissable'
        }));
    }

    showErrorMessage(message) {
        this.showErr = true;
        this.errMsg  = message;
        this.dispatchEvent(new ShowToastEvent({
            title: 'Error', message, variant: 'error', mode: 'dismissable'
        }));
    }
}