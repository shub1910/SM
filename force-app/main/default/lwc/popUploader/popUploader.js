import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from "lightning/actions";
import getUploadedFilesSize from '@salesforce/apex/POPUploaderController.getUploadedFilesSize';
import savePOPDetails from '@salesforce/apex/POPUploaderController.savePOPDetails';
import getTokenAmount from '@salesforce/apex/POPUploaderController.getTokenAmount';
import getModeOfPayment from '@salesforce/apex/POPUploaderController.getPicklistValuesModeOfPayment';
import getMopFromSB from '@salesforce/apex/POPUploaderController.getMopFromSB';
import getObjectName from '@salesforce/apex/POPUploaderController.getObjectName';
import getInitValues from '@salesforce/apex/POPUploaderController.getInitValues';

export default class PopUploader extends LightningElement {
    @api recordId; // Sales_Booking__c record Id
    @track selectedPaymentMode;
    @track fileData = [];
    @track isPOPUploaded = false;
    @track popTokenAmount;
    @track inventoryTokenAmount;
    @track isSubmitDisabled = true;
    @track isLoading = true;

    paymentMode = [
        { label: 'Cash', value: 'Cash' },
        { label: 'Bank Transfer', value: 'Bank Transfer' },
        { label: 'Cheque', value: 'Cheque' },
        { label: 'POS', value: 'POS' },
        { label: 'Wire Transfer', value: 'Wire Transfer' },
        { label: 'Direct Deposit', value: 'Direct Deposit' },
        { label: 'Crypto', value: 'Crypto' },
    ];

    connectedCallback() {

        setTimeout(() => {
            this.loadTokenAmount();
        }, 200);
    }


    @track SFObjectName;
    @track showAmountSection = false;
    @track isChequeSectionEnabled = false;
    async loadTokenAmount() {
        try {
            console.log('loadTokenAmount');
            this.isLoading = true;
            this.SFObjectName = await getObjectName({recordId: this.recordId});
            this.paymentMode = await getModeOfPayment({recordId: this.recordId});
            this.selectedPaymentMode = await getMopFromSB({ recordId: this.recordId })
            if(this.SFObjectName  == 'case' || this.SFObjectName  == 'Case' ){
                this.showAmountSection = false;
                let result = await getInitValues({ recordId: this.recordId });
                this.chequeNumber = result.chequeNumber;
                this.chequeDate = result.chequeDate;
                this.isChequeSectionEnabled = true;
            }else{
                this.showAmountSection = true;
                this.inventoryTokenAmount = await getTokenAmount({ salesBookingId: this.recordId });
                console.log("paymentMode ==>", this.paymentMode);
                console.log('inventoryTokenAmount: ' + this.inventoryTokenAmount);
                console.log('selectedPaymentMode: ' + this.selectedPaymentMode);
                this.popTokenAmount = this.inventoryTokenAmount; // Set default value
            }
            this.isLoading = false;
            this.processPaymentModeChange();
            this.validateSubmitButton();
        } catch (error) {
            this.showToast('Error', 'Error loading token amount', 'error');
            this.isLoading = false;
        }
    }

    handleAmountChange(event) {
        this.popTokenAmount = event.target.value;
        if (this.popTokenAmount < this.inventoryTokenAmount) {
            event.target.setCustomValidity('Amount cannot be less than inventory token amount');
        } else {
            event.target.setCustomValidity('');
        }
        event.target.reportValidity();
        this.validateSubmitButton();
    }

    handlePaymentMode(event) {
        this.selectedPaymentMode = event.target.value;
        this.processPaymentModeChange();
        this.validateSubmitButton();
    }

    processPaymentModeChange(){
        if(this.selectedPaymentMode === 'Cheque' && this.isChequeSectionEnabled){
            this.showChequeSection = true;
        }else{
            this.showChequeSection = false;
        }
    }

    async openfileUpload(event) {
        const uploadedFiles = event.detail.files;
        const cvIds = uploadedFiles.map(file => file.contentVersionId);

        try {
            let resultSizes = await getUploadedFilesSize({ contentVersionIds: cvIds });

            uploadedFiles.forEach((upfile) => {
                let result = resultSizes[upfile.contentVersionId];
                const size = parseFloat(result.split(' ')[0]);

                if (result.includes('MB') && size > 6) {
                    this.showToast('Error', 'Cannot accept file with size more than 6MB', 'error');
                    return;
                }

                this.fileData.push({
                    filename: upfile.name,
                    fileType: upfile.mimeType,
                    contentVersionId: upfile.contentVersionId,
                });
            });

            this.isPOPUploaded = this.fileData.length > 0;
            this.validateSubmitButton();

        } catch (error) {
            console.error('Error uploading files:', error);
            this.showToast('Error', 'Error uploading files', 'error');
        }
    }

    popDeleteHandler() {
        this.fileData = [];
        this.isPOPUploaded = false;
        this.validateSubmitButton();
    }

    @track showChequeSection = false;
    handleChequeNumberChange(event){
        this.chequeNumber = event.target.value;
        this.validateSubmitButton();
    }
    handleChequeDateChange(event){
        this.chequeDate = event.target.value;
        console.log('chequeDate: ', this.chequeDate);
        this.validateSubmitButton();
    }

    validateSubmitButton() {
        this.isSubmitDisabled = false;
        if(this.showAmountSection){
            this.isSubmitDisabled = !(
                this.popTokenAmount &&
                this.popTokenAmount >= this.inventoryTokenAmount &&
                this.selectedPaymentMode &&
                this.isPOPUploaded
            );
        }
        if(this.showChequeSection && !this.isSubmitDisabled){
            this.isSubmitDisabled = !(
                this.selectedPaymentMode && this.isPOPUploaded && this.chequeNumber && this.chequeDate
            );
        }
        if(!this.showAmountSection && !this.showChequeSection){
            this.isSubmitDisabled = !(
                this.selectedPaymentMode && this.isPOPUploaded
            );
        }
    }

    @track isLoading = false;
    async handleSubmit() {
        try {
            this.isLoading = true;
            if(this.selectedPaymentMode === 'Cheque'){
            }else{
                this.chequeNumber = null;
                this.chequeDate = null;
            }

            const result = await savePOPDetails({
                recordId: this.recordId,
                popAmount: this.popTokenAmount,
                chequeNumber: this.chequeNumber,
                chequeDate: this.chequeDate,
                paymentMode: this.selectedPaymentMode,
                fileData: this.fileData
            });

            this.isLoading = false;

            this.showToast('Success', 'POP details saved successfully', 'success');
            this.dispatchEvent(new CloseActionScreenEvent());
            // Optionally refresh the page or navigate away
        } catch (error) {
            this.isLoading = false;
            this.showToast('Error', 'Error saving POP details', 'error');
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }
}