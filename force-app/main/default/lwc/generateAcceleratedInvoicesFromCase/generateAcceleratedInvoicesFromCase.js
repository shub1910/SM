import { LightningElement, api, wire, track } from 'lwc';
import getUninvoicedPaymentLines from '@salesforce/apex/BuyerDetailsLwcController.getUninvoicedPaymentLines';
import submitInvoices from '@salesforce/apex/BuyerDetailsLwcController.submitInvoices';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class GenerateAcceleratedInvoicesFromCase extends LightningElement {
    @api recordId; // this is the Case Id
    @track lineItems = [];
    selectedIds = [];
    isLoading = true;
    hasNoRecords = false;

    columns = [
        { label: 'Name', fieldName: 'Name' },
        { label: 'Payment Date', fieldName: 'Payment_Date__c', type: 'date' },
        { label: 'Amount', fieldName: 'Amount__c', type: 'currency' },
        { label: 'Installment', fieldName: 'Installment__c', type: 'string' },
        { label: 'Final Amount', fieldName: 'Final_Amount__c', type: 'currency' },
        { label: 'Invoice Generated', fieldName: 'Invoice_Generated__c', type: 'checkbox'},
        { label: 'Percent', fieldName: 'Percent__c', type: 'Decimal' },

    ];

    connectedCallback() {
        setTimeout(() => {
            if (this.recordId) {
                this.fetchLineItems();
            }
        }, 2000);
    }

    fetchLineItems() {
        this.isLoading = true;
        getUninvoicedPaymentLines({ caseId: this.recordId })
            .then(data => {
                if (data && data.length > 0) {
                    this.lineItems = data;
                    this.hasNoRecords = false;
                } else {
                    this.hasNoRecords = true;
                }
            })
            .catch(error => {
                this.showToast('Error loading data', error.body.message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleRowSelection(event) {
        const selectedRows = event.detail.selectedRows;
        this.selectedIds = selectedRows.map(row => row.Id);
    }

    handleSubmit() {
        if (this.selectedIds.length === 0) {
            this.showToast('No Items Selected', 'Please select at least one item.', 'warning');
            return;
        }

        this.isLoading = true;

        submitInvoices({ paymentLineItemIds: this.selectedIds,
                                caseId : this.recordId })
            .then(() => {
                this.showToast('Success', 'Invoices created successfully!', 'success');
                this.fetchLineItems(); // Refresh after submission
                this.selectedIds = [];
                this.dispatchEvent(new CloseActionScreenEvent());

                setTimeout(() => {
                    window.location.reload();
                }, 1000);
            })
            .catch(error => {
                this.showToast('Error', error.body.message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });

    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}