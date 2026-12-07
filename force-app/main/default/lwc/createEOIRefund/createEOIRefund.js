import { LightningElement, api, track, wire } from 'lwc';
import getEOIDetails from '@salesforce/apex/eoiRefundController.getEOIDetails';
import getReceiptDetails from '@salesforce/apex/eoiRefundController.getReceiptDetails';
import { NavigationMixin } from 'lightning/navigation';
import { createRecord } from 'lightning/uiRecordApi';
import { updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import CASE_OBJECT from '@salesforce/schema/Case';
import updateDocumentsWithCase from '@salesforce/apex/LWCUtilController.saveCaseNDocument';

export default class CreateEOIRefund extends NavigationMixin(LightningElement) {
    @api accountId;
    @track eoiValueSet = [];
    @track eoiDetailsList = [];
    @track eoiDetailsMap = new Map();
    selectedEOI;
    @track documentList = [];
    showEoiField = false;
    showNoEoiFound = false;
    loading = false;
    @track receiptList = [];
    refundAmount;
    depositAmount;
    @track receiptValueSet = [{
        label: '--None--',
        value: ''
    }];
    @track bankDetails = {};
    @track mapSafeToSubmit = new Map();
    @track setDlt = new Set();
    selectedReceipt;
    makeSubmitEnable = false;
    showReceiptField = false;

    
    bankProps = {
        "bankName": "bankName",
        "bankAccountName": "bankAccountName",
        "bankAccountNo": "bankAccountNo",
        "accIBAN": "accIBAN",
        "swiftCode": "swiftCode",
        "bankBranch": "bankBranch"
    };

    onsubmitCaseStatus = 'Pending for CRM Validation';

    @track caseObjectInfo;

    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseObjectInfo;

    getCaseRecordTypeId(recordTypeName) {
        // Returns a map of record type Ids
        const rtis = this.caseObjectInfo.data.recordTypeInfos;
        return Object.keys(rtis).find((rti) => rtis[rti].name === recordTypeName);
    }

    connectedCallback() {
        if (this.accountId) {
            console.log('inside connected callback');
            this.getAllEoiDetails();
            /* console.log(this.getCaseRecordTypeId("EOI Refund"));
            console.log(this.getCaseRecordTypeId("POP")); */
        }
    }

    getAllEoiDetails() {
        console.log('inside eoiDetails method');
        this.loading = true;
        getEOIDetails({
            accId: this.accountId
        }).then((result) => {
            console.log('eoiDetails:', JSON.stringify(result));
            if (result.docList && result.docList.length > 0) {
                console.log('inside doc');
                this.documentList = result.docList;
            }
            if (result.eoiList && result.eoiList.length > 0) {
                console.log('inside eoi');
                this.eoiDetailsList = result.eoiList;
                this.eoiDetailsList.forEach(item => {
                    console.log('item:', item);
                    this.eoiValueSet.push({
                        label: item.Name,
                        value: item.Id
                    });
                    this.eoiDetailsMap.set(item.Id, item);
                });
                this.loading = false;
                this.showEoiField = true;
                this.showNoEoiFound = false;
            }else {
                console.log('inside else');
                this.loading = false;
                this.showEoiField = false;
                this.showNoEoiFound = true;
            }
        }).catch((error) => {
            console.log('eoi error occurred', JSON.stringify(error));
        });
    }

    handleEoiChange(event) {
        this.selectedEOI = event.target.value;
        // this.depositAmount = this.eoiDetailsMap.get(this.selectedEOI).Deposit_Amount__c;
        console.log('selectedEOI:', this.selectedEOI);
        if (this.selectedEOI) {
            this.getRelatedReceipts();
        }
    }

    getRelatedReceipts() {
        this.loading = true;
        getReceiptDetails({
            eoiId: this.selectedEOI
        }).then((result) => {
            console.log('receiptDetails:', JSON.stringify(result));
            if (result.isSuccess === true) {
                this.loading = false;
                this.receiptList = result.receiptDetails;
                this.receiptList.forEach(rec => {
                    this.receiptValueSet.push({
                        label: rec.Name,
                        value: rec.Id
                    });
                });
                if(this.receiptValueSet.length > 0){
                    this.showReceiptField = true;
                }else{
                    this.showReceiptField = false;
                }
            }else{
                this.loading = false;
            }
        }).catch(error => {
            console.log('receipt error occurred', JSON.stringify(error));
        });
    }
    @track showForm = false;
    handleReceiptChange(event) {
        this.selectedReceipt = event.target.value;
        if(!this.selectedReceipt){
            this.showErrorMessage('Please Select a Receipt to proceed');
            this.makeSubmitEnable = false;
            this.showForm = false;
        }else{
            this.makeSubmitEnable = true;
            this.showForm = true;
        }
        this.receiptList.forEach(itr =>{
            if(itr.Id == this.selectedReceipt){
                this.depositAmount = itr.Receipt_Amount_Project_Currency__c;
            }
        })
    }

    handleRefundAmount(event) {
        this.refundAmount = event.target.value;
    }

    handleBankDetails(event) {
        let propName = event.target.dataset.propName;
        this.bankDetails[propName] = event.target.value;
        console.log('propName:', propName);
        console.log('Value', event.target.value);
    }

    validateEOIFormFields(){
        const isInputsCorrect = [...this.template.querySelectorAll('lightning-input')]
            .reduce((validSoFar, inputField) => {
                inputField.reportValidity();
                return validSoFar && inputField.checkValidity();
            }, true);
        console.log(isInputsCorrect);
        return isInputsCorrect;
    }

    submitEOI(event){
        if(!this.makeSubmitEnable)   return;
        if(!this.validateEOIFormFields())   return;
        this.showSpinner();

        const recordInsertInput = {
            "apiName": "Case",
            "fields": {
                "AccountId": this.accountId,
                "Origin": "Salesforce",
                "Status": this.onsubmitCaseStatus,
                "RecordTypeId": this.getCaseRecordTypeId("EOI Refund"),
                "Refund_Amount__c": this.refundAmount,
                "Bank_Name__c": this.bankDetails[this.bankProps.bankName],
                "Bank_Account_Name__c": this.bankDetails[this.bankProps.bankAccountName],
                "Bank_Account_Number__c": this.bankDetails[this.bankProps.bankAccountNo],
                "Account_IBAN__c": this.bankDetails[this.bankProps.accIBAN],
                "Swift_Code__c": this.bankDetails[this.bankProps.swiftCode],
                "Bank_Branch__c": this.bankDetails[this.bankProps.bankBranch],
                "EOI__c": this.selectedEOI,
                "Receipt__c": this.selectedReceipt
            }
        };
        console.log(recordInsertInput);
        createRecord(recordInsertInput)
        .then(caseresult => {
            let caseId = caseresult.id;

            let finaldocuments = [];
            for (let [key, value] of this.mapSafeToSubmit) {
                console.log(key, value);
                finaldocuments.push(value);
            }

            this.showSuccessMessage('Case Record Created successfully.');

            if(finaldocuments && finaldocuments.length > 0){
                updateDocumentsWithCase({
                    "documents": finaldocuments,
                    "caseId": caseId
                })
                .then(result => {
                    this.hideSpinner();
                    if(result.status && result.status === 'success'){
                        // this.showSuccessMessage(result.payload);
                        this.navigateToRecordPage(caseId, 'Case');
                    }else
                        this.showErrorMessage(result.payload);
    
                })
                .catch(error => {
                    this.hideSpinner();
                    this.showErrorMessage(error.body.message);
                });
            }else{
                this.hideSpinner();
                this.navigateToRecordPage(caseId, 'Case');
            }
        })
        .catch(error => {
            this.hideSpinner();
            this.showErrorMessage(error.body.message);
        });

        
    }

    showSuccessMessage(message){
        const event = new ShowToastEvent({
            title: 'Success',
            message: message,
            variant: 'success',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }
    showErrorMessage(message){
        const event = new ShowToastEvent({
            title: 'Error',
            message: message,
            variant: 'error',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }

    handleCancel() {
        this.navigateToRecordPage(this.accountId, 'Account');
    }

    handleAddToMap(event){
        console.log('add to map in action', JSON.stringify(event.detail));

        this.mapSafeToSubmit.set(event.detail.docUniqueName, event.detail.cdId );
        console.log('process done on updation ');
    }

    handleUpdateToMap(event){
        console.log('check update to map clean end ', JSON.stringify(event.detail));
        this.mapSafeToSubmit.set(event.detail.docUniqueName, event.detail.document__c );
        console.log('process clean ended');
    }

    addToDeleteList(event){
        console.log('check delete event ',JSON.stringify(event.detail));
        this.setDlt.add(event.detail.Id);
        console.log('added for deltion ', JSON.stringify(this.setDlt));
        this.setDlt.forEach((id)=>{
            console.log('check Id action >> ', id);
        });
    }

    handleSubmit() {
        console.log('refundAmount:', this.refundAmount);
        console.log('bankDetails:', this.bankDetails);
        console.log('selectedEOI:', this.selectedEOI);
        console.log('selectedReceipt', this.selectedReceipt);
    }

    isValid = true;

    validateFields() {
        this.template.querySelectorAll('.validate').forEach(element => {
            if (!element.checkValidity()) {
                element.reportValidity();
                this.isValid = false;
            }
        });
        return this.isValid;
    }

    showSpinner(event){
        this.loading = true;
    }
    hideSpinner(event){
        this.loading = false;
    }
    navigateToRecordPage(recordId, objectAPIName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: objectAPIName,
                actionName: 'view'
            }
        });
    }
}