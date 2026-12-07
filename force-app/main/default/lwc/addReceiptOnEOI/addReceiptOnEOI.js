import { LightningElement, wire,api, track } from 'lwc';
import getUnidentifiedReceipts from '@salesforce/apex/AddReceiptOnPopController.getReceiptsForEOI';
import storeReceiptOnEOI from '@salesforce/apex/AddReceiptOnPopController.storeReceiptOnEOI';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class AddReceiptOnEOI extends LightningElement {
    _recordId;
    
    @api set recordId(value) {
        this._recordId = value;
        console.log('id is here'+ this._recordId);
    }
    
    get recordId() {
        return this._recordId;
    }

    @track receipts = [];
    @track filteredReceipts = [];
    @track showTable = false;
    @track showInput = true;
    @track selectedReceiptId;

    fundTransferFilter = '';
    paymentReferenceFilter = '';
    receiptNumberFilter = '';

    columns = [
        { label: 'REC #', fieldName: 'Name', type: 'text' },
        { label: 'Bank Transaction', fieldName: 'BankTransactionName', type: 'text' },
        { label: 'Payment Reference', fieldName: 'Payment_Reference__c', type: 'text' },
        {label:  'UnidentifiedReceipt', fieldName: 'Unidentified__c', type: 'boolean'},
        { label: 'Date', fieldName: 'Receipt_Date__c', type: 'date' },
        { label: 'Amount', fieldName: 'Receipt_Amount_Number__c', type: 'currency' },
        { label: 'Bank TRN#', fieldName: 'Bank_Trxn__c', type: 'text' },
        { label: 'Fund Transaction', fieldName: 'Transaction_Number__c', type: 'text' },
        { label: 'Receipt Status', fieldName: 'Receipt_Status__c', type: 'text' }
       
    ];


    connectedCallback(){
        
        this.showInput = true;
    }
    handleFilterChange(event) {
        const field = event.target.dataset.field;  
        const value = event.target.value.trim().toLowerCase();

        console.log(`Filtering by: ${field} = ${value}`);

        if (field === 'fundTransfer') {
            this.fundTransferFilter = value;
        } else if (field === 'paymentReference') {
            this.paymentReferenceFilter = value;
        }
        else if(field == 'receiptNumber'){
            this.receiptNumberFilter = value;
        }
        console.log('this.fundTransferFilter',this.fundTransferFilter);
        console.log('this.paymentReferenceFilter',this.paymentReferenceFilter);
        console.log('this.receiptNumberFilter',this.receiptNumberFilter);
        /*if(!this.fundTransferFilter && !this.paymentReferenceFilter && !this.receiptNumberFilter){
                   this.showTable = false;
        }
        else{
            this.applyFilters();
        }*/
    }

    
    applyFilters() {

        getUnidentifiedReceipts({
            'recNumber' : this.receiptNumberFilter,
            'fundTransfer': this.fundTransferFilter,
            'btPaymentRef' : this.paymentReferenceFilter,
            'recordId' : this._recordId
        })
        .then(result => {
            this.receipts = result.map(receipt => ({
                ...receipt,
                BankTransactionName: receipt.Bank_Transaction__r ? receipt.Bank_Transaction__r.Name : ''
            }));
            this.filteredReceipts = [...this.receipts];
            console.log('Filtered Records:', JSON.stringify(this.filteredReceipts));
            if(this.filteredReceipts.length>0){
                this.showTable = true;
            }
        })
        .catch(error => {
            console.error('Error fetching receipts:', error);
            //this.showToast('Error', 'Failed to fetch receipts.', 'error');
        });
        /*this.filteredReceipts = this.receipts.filter(receipt => {
            return (
                (!this.fundTransferFilter || receipt.Transaction_Number__c?.toLowerCase().includes(this.fundTransferFilter)) &&
                (!this.paymentReferenceFilter || receipt.Payment_Reference__c?.toLowerCase().includes(this.paymentReferenceFilter)) && 
                (!this.receiptNumberFilter || (receipt.Receipt_Number__c?.toLowerCase().includes(this.receiptNumberFilter) || receipt.Name?.toLowerCase().includes(this.receiptNumberFilter)))
            );
        });
        console.log('OUTPUT : ', this.filteredReceipts);
        */
    }
    handleRowSelection(event) {
        const selectedRows = event.detail.selectedRows;

        if (selectedRows.length > 0) {
            this.selectedReceiptId = selectedRows[0].Id;  
            console.log('✅ Selected Receipt ID:', this.selectedReceiptId);
        } else {
            this.selectedReceiptId = null;
        }
    }

    handleStoreReceipt() {
        if (!this.selectedReceiptId || !this.recordId) {
            this.showToast('Error', 'Please select a receipt', 'error');
            return;
        }
        console.log('### Selected Receipt ID:', this.selectedReceiptId);
        console.log('### Case ID:', this.recordId);

        storeReceiptOnEOI({ EOI: this.recordId, receiptId: this.selectedReceiptId })
            .then(() => {
                this.showToast('Success', 'EOI has been stored on the Receipt.', 'success');
                this.dispatchEvent(new CloseActionScreenEvent());
                this.selectedReceiptId = null;
                this.showTable = false; 
            })
            .catch(error => {
                console.error('Error storing receipt:', error);
                this.showToast('Error', 'Failed to store the EOI on the receipt.', 'error');
            });
    }
    get isAddDisabled() {
        return !this.selectedReceiptId; 
    }
        
    handleCancel() {
        this.selectedReceiptId = null; 
        this.showTable = false; 
        this.dispatchEvent(new CloseActionScreenEvent());
    }
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}