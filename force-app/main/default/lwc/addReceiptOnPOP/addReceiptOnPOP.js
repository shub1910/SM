import { LightningElement, wire,api, track } from 'lwc';
import getUnidentifiedReceipts from '@salesforce/apex/AddReceiptOnPopController.getUnidentifiedReceipts';
import storeReceiptOnCase from '@salesforce/apex/AddReceiptOnPopController.storeReceiptOnCase';
import getMetadataFieldValues from '@salesforce/apex/NewReceiptPageController.getMetadataValue';
import isWithinCCAutoPolicy from '@salesforce/apex/AddReceiptOnPopController.isWithinCCAutoPolicyDate';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';

export default class AddReceiptOnPOP extends LightningElement {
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
    @track chargesBornValue = ''; 
    @track isChargesDisabled = false;
    @track serviceChargePercent;
    policyDate;
    isWithinCCAutoPolicyDate = false;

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

    /*@wire(getCaseValues, { recordId: this._recordId })
    wiredMetadata({ error, data }) {
        this.isWithinCCAutoPolicyDate = false;
        if (data) {
            //this.policyDate = new Date(data.TextValue__c);
            const dealSubmissionDateValue = data.Customer_Unit__r?.Sales_Booking__r?.Deal_Submission_Date__c;
            if (dealSubmissionDateValue && this.policyDate) {
                const dealSubmissionDate = new Date(dealSubmissionDateValue);
                if (dealSubmissionDate < this.policyDate) {
                    this.isWithinCCAutoPolicyDate = true;
                }
            }
        } else if (error) {
            console.error('Error loading metadata:', error);
        }
    }*/

    @wire(getMetadataFieldValues, { developerName: 'CCAutoChargesPolicyDate' })
    wiredMetadata({ error, data }) {
        if (data) {
            this.policyDate = new Date(data.TextValue__c);
        } else if (error) {
            console.error('Error loading metadata:', error);
        }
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

    
    async applyFilters() {
        try {
            this.isWithinCCAutoPolicyDate = false;
            this.isWithinCCAutoPolicyDate = await isWithinCCAutoPolicy({
                recordId: this._recordId
            });

            console.log(
                'isWithinCCAutoPolicyDate:',
                this.isWithinCCAutoPolicyDate
            );

            const result = await getUnidentifiedReceipts({
                recNumber: this.receiptNumberFilter,
                fundTransfer: this.fundTransferFilter,
                btPaymentRef: this.paymentReferenceFilter,
                recordId: this._recordId
            });

            this.receipts = result.map(receipt => ({
                ...receipt,
                BankTransactionName: receipt.Bank_Transaction__r
                    ? receipt.Bank_Transaction__r.Name
                    : ''
            }));

            this.filteredReceipts = [...this.receipts];

            console.log(
                'Filtered Records:',
                JSON.stringify(this.filteredReceipts)
            );

            if (this.filteredReceipts.length > 0) {
                this.showTable = true;
            }

        } catch (error) {
            console.error('Error fetching data:', error);
        }
    }

    get chargesOptions() {
    return [
        { label: 'Yes', value: 'Yes' },
        { label: 'No', value: 'No' },
        ];
    }

    get isChargesYes() {
        return this.chargesBornValue === 'Yes';
    }

    handleRowSelection(event) {
        const selectedRows = event.detail.selectedRows;
        //this.isWithinCCAutoPolicyDate = false;

        if (selectedRows.length > 0) {
            this.selectedRowData = selectedRows[0];
            this.selectedReceiptId = this.selectedRowData.Id;  
            console.log('✅ Selected Receipt ID:', this.selectedReceiptId);
            /*const dealSubmissionDateValue = this.selectedRowData.Customer_Unit__r?.Sales_Booking__r?.Deal_Submission_Date__c;
            if (dealSubmissionDateValue && this.policyDate) {
                const dealSubmissionDate = new Date(dealSubmissionDateValue);
                if (dealSubmissionDate < this.policyDate) {
                    this.isWithinCCAutoPolicyDate = true;
                }
            }*/

            if (this.selectedRowData.Mode_of_Payment__c === 'Credit Card' || this.selectedRowData.Mode_of_Payment__c === 'E-Portal') {
                this.isCreditCard = true;
                const backendValue = this.selectedRowData.Charges_Born_By_Customer__c;
                this.chargesBornValue = backendValue ? backendValue : '';
                this.isChargesDisabled = (this.chargesBornValue === 'Yes');
                this.calculateCCCharges();
            }
        } else {
            this.selectedReceiptId = null;
            this.isCreditCard = false;
        }
        
    }

    handleChargesChange(event) {
        this.chargesBornValue = event.detail.value;
        this.calculateCCCharges();
    }

    calculateCCCharges() {
        const originalUnapplied = this.selectedRowData.Unapplied_Amount__c || 0;
        const backendPercent = this.selectedRowData.Service_Charge_Percent__c;
        
    if (backendPercent != null && backendPercent !== undefined) {
        this.serviceChargePercent = backendPercent;
    } else {
        this.serviceChargePercent = 2.5; 
    }
        if (this.chargesBornValue === 'Yes') {
            if (this.selectedRowData.Credit_Card_Service_Charge_Amount__c > 0) {
                this.creditCardAmt = this.selectedRowData.Credit_Card_Service_Charge_Amount__c;
            } else {
            this.creditCardAmt = parseFloat((originalUnapplied * (this.serviceChargePercent / 100)).toFixed(2));            
            }
            this.effectiveUnappliedAmt = (originalUnapplied - this.creditCardAmt).toFixed(2);
        } else {
            this.creditCardAmt = 0;
            this.effectiveUnappliedAmt = originalUnapplied;
        }
    }

    handleStoreReceipt() {
        if (this.isCreditCard && this.isWithinCCAutoPolicyDate && !this.chargesBornValue) {
        this.showToast('Error', 'Please select "Charges Born By Customer" (Yes/No).', 'error');
        return;
         }
        if (!this.selectedReceiptId || !this.recordId) {
            this.showToast('Error', 'Please select a receipt and ensure you are on a case record.', 'error');
            return;
        }
        console.log('### Selected Receipt ID:', this.selectedReceiptId);
        console.log('### Case ID:', this.recordId);

        storeReceiptOnCase({ caseId: this.recordId, receiptId: this.selectedReceiptId, chargesBorn: this.chargesBornValue })
            .then(() => {
                this.showToast('Success', 'Receipt has been stored on the case.', 'success');
                if (this.recordId) {
                    getRecordNotifyChange([{ recordId: this.recordId }]);
                }
                this.dispatchEvent(new CloseActionScreenEvent());
                this.selectedReceiptId = null;
                this.showTable = false; 
            })
            .catch(error => {
                console.error('Error storing receipt:', error);
                if(error?.body?.message) {
                    this.showToast('Error', error.body.message, 'error');
                } else {
                    this.showToast('Error', 'Failed to store the receipt on the case.', 'error');
                }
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