import { LightningElement, api, track } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import convertTransaction from '@salesforce/apex/BankTransactionConvertController.convertTransaction';
import checkMatchingPdc from '@salesforce/apex/BankTransactionConvertController.checkMatchingPdc';
import createPdcFromBankTransaction from '@salesforce/apex/BankTransactionConvertController.createPdcFromBankTransaction';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';

export default class BankTransactionConvert extends LightningElement {
    @api recordId;

    @track selectedTrxType = '';
    @track isDdsChecked = false;
    @track isLoading = false;
    @track isCheckingPdc = false;
    @track showPdcFallback = false;
    @track selectedPdcId = null;
    @track pdcMessage = '';
    @track isCreatePdcCompleted = false;
    @track showChequeNumberInput = false;
    @track chequeNumber = '';

    get isChk() { return this.selectedTrxType === 'CHK'; }
    get isEft() { return this.selectedTrxType === 'EFT'; }
    get showSpinner() { return this.isLoading || this.isCheckingPdc; }
    get disablePdcLookup() { return this.isLoading || this.isCheckingPdc; }
    get showPdcLookup() { return this.showPdcFallback && !this.showChequeNumberInput; }
    get showConvertButton() { return !this.isCreatePdcCompleted && !this.showChequeNumberInput; }
    get createReceiptButtonLabel() {
        return this.showChequeNumberInput ? 'Confirm Create Receipt' : 'Create Receipt';
    }

    handleChkClick() {
        this.selectedTrxType = 'CHK';
        this.selectedPdcId = null;
        this.showPdcFallback = false;
        this.pdcMessage = '';
        this.isCreatePdcCompleted = false;
        this.showChequeNumberInput = false;
        this.checkPdcAvailability();
    }

    handleEftClick() {
        this.selectedTrxType = 'EFT';
        this.selectedPdcId = null;
        this.showPdcFallback = false;
        this.pdcMessage = '';
        this.isCreatePdcCompleted = false;
        this.showChequeNumberInput = false;
        this.chequeNumber = '';
    }

    handleDdsClick(event) {
        // Prevent double toggle if the user clicks exactly on the checkbox input
        if (event.target.tagName !== 'INPUT') {
            this.isDdsChecked = !this.isDdsChecked;
        }
    }

    handleDdsCheckboxChange(event) {
        this.isDdsChecked = event.target.checked;
    }

    handleDdsChange(event) {
        this.isDdsChecked = event.target.checked;
    }

    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    checkPdcAvailability() {
        this.isCheckingPdc = true;

        checkMatchingPdc({ recordId: this.recordId })
            .then(result => {
                this.showPdcFallback = !result.pdcExists;
                this.selectedPdcId = null;
                this.chequeNumber = result.chequeNumber || '';
                this.pdcMessage = result.message;
            })
            .catch(error => {
                this.showPdcFallback = true;
                this.pdcMessage = this.getErrorMessage(error);
                this.showToast('Error Checking PDC', this.pdcMessage, 'error');
            })
            .finally(() => {
                this.isCheckingPdc = false;
            });
    }

    handlePdcSelection(event) {
        this.selectedPdcId = event.detail.recordId;
        this.pdcMessage = this.selectedPdcId
            ? 'Selected PDC will be linked when you click Convert.'
            : 'No matching PDC found. Select an existing PDC or create a new PDC.';
    }

    handleChequeNumberChange(event) {
        this.chequeNumber = event.target.value;
    }

    handleCreatePdc() {
        if (!this.showChequeNumberInput) {
            this.showChequeNumberInput = true;
            this.pdcMessage = this.chequeNumber
                ? 'Review or edit the cheque number, then confirm Create Receipt.'
                : 'Enter cheque number, then confirm Create Receipt.';
            return;
        }

        if (!this.chequeNumber || !this.chequeNumber.trim()) {
            this.showToast('Error Creating Receipt', 'Cheque number is required to create receipt.', 'error');
            return;
        }

        this.isLoading = true;

        // PDC creation
        createPdcFromBankTransaction({
            recordId: this.recordId,
            chequeNumber: this.chequeNumber.trim()
        })
            .then(result => {
             // this.selectedPdcId = result.pdcId;
                this.selectedPdcId = null;
                this.pdcMessage = result.message;
                this.showPdcFallback = false;
                this.isCreatePdcCompleted = true;
             // this.showToast('PDC Created', result.message, 'success');
                this.showToast('Receipt Created', result.message, 'success');
                getRecordNotifyChange([{ recordId: this.recordId }]);
                this.dispatchEvent(new CloseActionScreenEvent());
                setTimeout(() => {
                    window.location.reload();
                }, 1000);
            })
            .catch(error => {
             // this.showToast('Error Creating PDC', this.getErrorMessage(error), 'error');
                this.showToast('Error Creating Receipt', this.getErrorMessage(error), 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleConvert() {
        if (!this.selectedTrxType) {
            this.showToast('Error', 'Please select a Transaction Type (CHK or EFT).', 'error');
            return;
        }

        if (this.selectedTrxType === 'CHK' && this.showPdcFallback && !this.selectedPdcId) {
            this.showToast('Error', 'Please select a PDC or create a new PDC.', 'error');
            return;
        }

        this.isLoading = true;

        convertTransaction({
            recordId: this.recordId,
            trxType: this.selectedTrxType,
            isDdsChecked: this.isDdsChecked,
            selectedPdcId: this.showPdcFallback ? this.selectedPdcId : null
        })
        .then(() => {
            this.isLoading = false;
            this.showToast('Success', 'Bank Transaction successfully converted and processed!', 'success');
            getRecordNotifyChange([{ recordId: this.recordId }]);
            this.dispatchEvent(new CloseActionScreenEvent());
            setTimeout(() => {
                window.location.reload();
            }, 1000);
        })
        .catch(error => {
            this.isLoading = false;
            this.showToast('Error Processing Conversion', this.getErrorMessage(error), 'error');
        });
    }

    getErrorMessage(error) {
        return error?.body?.message || error?.message || 'Something went wrong.';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}
