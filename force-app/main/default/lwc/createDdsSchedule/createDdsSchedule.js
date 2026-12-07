import { LightningElement, api, track } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getMatchingPLIs from '@salesforce/apex/CreateDdsScheduleController.getMatchingPLIs';
import createDDSForPLIs from '@salesforce/apex/CreateDdsScheduleController.createDDSForPLIs';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';

const COLUMNS = [
    { label: 'PLI Name', fieldName: 'Name' },
    { label: 'Payment Date', fieldName: 'Payment_Date__c', type: 'date' },
    { label: 'Amount (Incl. VAT)', fieldName: 'Total_Amount_Incl_VAT__c', type: 'currency' },
    { label: 'Installment', fieldName: 'Installment__c' }
];

export default class CreateDdsSchedule extends LightningElement {
    _recordId;
    @api set recordId(value) {
        this._recordId = value;
        if (value) {
            this.fetchData();
        }
    }
    
    get recordId() {
        return this._recordId;
    }

    @track plis = [];
    @track columns = COLUMNS;
    @track preSelectedRows = [];
    @track selectedPliIds = [];
    @track isLoading = true;

    get hasData() {
        return this.plis.length > 0;
    }

    get isCreateDisabled() {
        return this.selectedPliIds.length === 0 || this.isLoading;
    }

    fetchData() {
        this.isLoading = true;
        getMatchingPLIs({ mandateId: this.recordId })
            .then(result => {
                this.plis = result;
                // Pre-select all matching PLIs
                this.preSelectedRows = result.map(pli => pli.Id);
                this.selectedPliIds = [...this.preSelectedRows];
                this.isLoading = false;
            })
            .catch(error => {
                this.isLoading = false;
                this.showError(error);
            });
    }

    handleRowSelection(event) {
        const selectedRows = event.detail.selectedRows;
        this.selectedPliIds = selectedRows.map(row => row.Id);
    }

    handleCreate() {
        if (this.selectedPliIds.length === 0) return;
        
        this.isLoading = true;
        createDDSForPLIs({ mandateId: this.recordId, pliIds: this.selectedPliIds })
            .then(() => {
                this.isLoading = false;
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'DDS Records created successfully',
                        variant: 'success'
                    })
                );
                getRecordNotifyChange([{ recordId: this.recordId }]);
                this.dispatchEvent(new CloseActionScreenEvent());
            })
            .catch(error => {
                this.isLoading = false;
                this.showError(error);
            });
    }

    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showError(error) {
        let msg = error.body && error.body.message ? error.body.message : error.message;
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message: msg,
                variant: 'error'
            })
        );
    }
}