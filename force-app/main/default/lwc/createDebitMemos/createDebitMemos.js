import { LightningElement, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getInvoicesByCustomerUnit from '@salesforce/apex/CreateDebitMemoFromInvoiceController.getInvoicesByCustomerUnit';

export default class CreateDebitMemos extends NavigationMixin(LightningElement) {

    @track customerUnit;
    @track debitMemoType;
    selectedInvoice = '';
    invoiceOptions = [];
    showfields = false;

    get showExtraFields() {
        return this.customerUnit && this.debitMemoType;
    }

    handleFieldChange(event) {
        const fieldName = event.target.fieldName;
        if (fieldName === 'Customer_Unit__c') {
            this.customerUnit = event.target.value;
            if (this.customerUnit) {
                getInvoicesByCustomerUnit({ customerUnitId: this.customerUnit })
                    .then(result => {
                        this.invoiceOptions = result;
                    })
                    .catch(error => {
                        console.error('Error fetching invoices:', error);
                    });
            } else {
                this.invoiceOptions = [];
            }
        } else if (fieldName === 'Debit_Memo_Type__c') {
            this.debitMemoType = event.target.value;
            this.showfields = (this.debitMemoType === 'Penalty On Late Payment') ? true : false;

        }
        

    }

    handleInvoiceChange(event) {
        this.selectedInvoice = event.detail.value;
    }


    handleSubmit(event) {
        event.preventDefault();
        var fields = event.detail.fields;
        const today = new Date().toISOString().split('T')[0];
        fields['Debit_Memo_Date__c'] = today;
        fields['GL_Date__c'] = today;
        fields['Debit_Memo_Category__c'] = 'Proforma';
        fields['Invoice__c'] = this.selectedInvoice;
        console.log('fields ==>', fields);
        this.template.querySelector('lightning-record-edit-form').submit(fields);
    }

    handleSuccess(event) {
        console.log('Check detail ', event.detail.id);
        const evt = new ShowToastEvent({
            title: 'Success',
            message: 'Debit Memo created',
            variant: 'success',
            mode: 'dismissable'
        });
        this.dispatchEvent(evt);

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: event.detail.id,
                objectApiName: 'Debit_Memo__c',
                actionName: 'view'
            },
        });
    }
}