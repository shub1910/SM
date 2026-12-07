import { LightningElement,track,wire } from 'lwc';
import getSalesBookingDetails from '@salesforce/apex/MultipleAllocationController.getCustomerUnitDetails';
import getReceiptDetails from '@salesforce/apex/MultipleAllocationController.getReceiptDetails';
import createCase from '@salesforce/apex/MultipleAllocationController.createCase';
import getDocuments from '@salesforce/apex/MultipleAllocationController.getDocuments';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import CASE_OBJECT from '@salesforce/schema/Case';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
export default class ReceiptMultiAllocationComponent extends NavigationMixin(LightningElement) {   
    @track selectedReceipt;
    @track rows = [
        { id: 1, salesBookingId: null, salesBookingName: '', outstandingAmount: '', 
        amountToTransfer: 0, accountName : '',selectedSB : '',disableAmount:true,customerUnitId:null,customerUnitName:''}
    ];
    unappliedAmount=0;
    transferedAmount = 0;
    mainReceiptSB = '';
    mainReceiptCU = '';
    mainReceiptSBId = null;
    mainReceiptOutstandingAmt = 0;
    mainReceiptAccName = '';
    mainReceiptAccId = '';
    mainReceiptName;
    mainUnitRemainingAmt = 0;
    disableSubmit = true;
    rowIndex = 1;
    searchResults = [];
    activeRowIndex = null;
    displayInfo = {
        primaryField: 'Name'
    };
    matchingInfo = {
        primaryField: { fieldPath: 'Name', mode: 'startsWith' }
    }; 
    isLoading = false;
    @track documentList = [];
    originaldocumentList = [];
    finaldocuments = [];
    @track documentmap = new Map();
    @track mapSafeToSubmit = new Map();
    showError = false;
    errorMessage = '';

    connectedCallback() {
        //window.location.reload();
        window.sessionStorage.clear();
        getDocuments().then(result => {
            this.originaldocumentList = result;
            this.documentList = result;
        }).catch(error => {
            console.log('getDocuments==>', error)
        })
    }

    validateDocuments() {
        this.finaldocuments = [];
        let hasDocument = false;
        for (let [key, value] of this.documentmap) {
            hasDocument = true;
            console.log('Key----Value----', key, JSON.stringify(value));
            console.log('Key----Value----', key, value.cvId);
            this.finaldocuments.push(value.cvId);
        }
        let missingrequireddocs = false;
        if (!missingrequireddocs) {
            this.originaldocumentList.forEach((rec) => {
                if (rec.required) {
                    console.log('Map doc name ', this.mapSafeToSubmit.get(rec.docName))
                    missingrequireddocs = (this.mapSafeToSubmit.get(rec.docName) == undefined && this.mapSafeToSubmit.get('_' + rec.docName) == undefined) || (this.mapSafeToSubmit.get(rec.docName) == null && this.mapSafeToSubmit.get('_' + rec.docName) == null);
                }
            });
        }

        return missingrequireddocs;
    }

    handleAddToMap(event) {
        console.log('add to map in action', JSON.stringify(event.detail));

        this.mapSafeToSubmit.set(event.detail.docUniqueName, event.detail.cdId);
        console.log('this.mapSafeToSubmit===>', this.mapSafeToSubmit)

        this.documentmap.set(event.detail.cdId, event.detail);
        console.log('process done on updation ');
    }

     handleUpdateToMap(event) {
        //changes done By Arundhati On 7-Nov-2024 for Document Upload
        console.log('check update to map clean end ', JSON.stringify(event.detail));
        this.mapSafeToSubmit.set(event.detail.docUniqueName, event.detail);
        console.log('Map while update doc', this.mapSafeToSubmit)

        console.log('process clean ended');
        let olddata = this.documentmap.get(event.detail.cdId);
        console.log('Old Data doc===>', olddata)
        let newdata = event.detail;
        console.log('New Data====>', newdata)
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.documentmap.set(event.detail.cdId, newdata);
        console.log('documentmap===>', this.documentmap)
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if (obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.fundtransferDoc = uploadDocComp.getStatus().docList;
        console.log('Fund transfer Doc', JSON.stringify(this.fundtransferDoc))
    }

    addToDeleteList(event) {
        console.log('check delete event ', JSON.stringify(event.detail));
        this.setDlt.add(event.detail.Id);
        console.log('added for deltion ', JSON.stringify(this.setDlt));
        this.setDlt.forEach((id) => {
            console.log('check Id action >> ', id);
        });
    }

    handleFilterChanged(event) {
        const name = event.target.name;
        
        if (name === 'receiptId') {
            this.selectedReceipt = event.detail.recordId;
            console.log('this.selectedReceipt>>'+this.selectedReceipt);
            const recordId = event.detail.recordId;
            getReceiptDetails({recordId})
            .then(data => {
                let receipt = data;
                if(receipt.Is_Receipt_Reversed__c == false &&
                    receipt.Oracle_Receipt_Status__c == 'CLEARED' &&
                    receipt.Receipt_Status__c != 'Cancelled' &&
                    receipt.Unapplied_Amount__c > 0 &&
                    receipt.Unidentified__c == false
                ) {
                    this.showError = false;
                    console.log('receipt>>'+JSON.stringify(receipt));
                    this.unappliedAmount = receipt.Fund_available_for_FT_Refund__c;
                    this.mainReceiptOutstandingAmt = receipt.Customer_Unit__r.Total_Outstanding_Amount__c;
                    this.mainReceiptAccName = receipt.Customer_Unit__r.Account__r.Name;
                    this.mainReceiptAccId = receipt.Customer_Unit__r.Account__c;
                    this.mainReceiptSB = receipt.Sales_Booking__r.Name;
                    this.mainReceiptSBId = receipt.Sales_Booking__c;
                    this.mainReceiptCU = receipt.Customer_Unit__c;
                    this.mainReceiptName = receipt.Name;
                    this.mainUnitRemainingAmt = this.unappliedAmount
                    console.log('this.mainReceiptSB>>'+this.mainReceiptSB);
                    console.log('receipt.Customer_Unit__r.Account__r.Name>>'+receipt.Customer_Unit__r.Account__r.Name);
                    this.calculateTransferredAmount();

                }
                else {
                    this.selectedReceipt = '';
                    this.showError = true;
                    this.errorMessage = 'Selected receipt is not eligible for multiple allocation';
                }               
            });
        }
        else if(name === 'salesBookingId') {
            let row = this.rows.find(r => r.id == event.target.dataset.index);
            row.selectedSB = event.detail.recordId;
            console.log('row.selectedSB>>'+row.selectedSB);
            const recordId = event.detail.recordId;
            row.disableAmount = !row.selectedSB;
            getSalesBookingDetails({recordId})
            .then(data => {
                let customerUnit = data;
                console.log('customerUnit>>'+customerUnit);
                console.log('data>>'+JSON.stringify(data));
                row.outstandingAmount = customerUnit.Total_Outstanding_Amount__c;
                row.accountName = customerUnit?.Account__r?.Name ?? '';
                row.customerUnitId = customerUnit.Id;
                row.customerUnitName = customerUnit.Name
                row.salesBookingName = customerUnit?.Sales_Booking__r?.Name??'';
                if(customerUnit.Unit_Active__c != 'Yes') {
                    this.showToast('Warning!', 'The selected booking is inactive', 'warning');
                }
            });
        }
    }

    // AMOUNT CHANGE
    handleAmountChange(event) {
        console.log('handleAmountChange>>>');
        let row = this.rows.find(r => r.id == event.target.dataset.index);
        row.amountToTransfer = event.target.value;
        console.log('this.rows>>>'+JSON.stringify(this.rows));
        this.calculateTransferredAmount();
    }

    // ADD ROW
    addRow() {
        this.rowIndex++;
        this.rows = [...this.rows, {
            id: this.rowIndex,
            salesBookingId: null,
            salesBookingName: '',
            outstandingAmount: '',
            amountToTransfer: null, 
            accountName : '',
            selectedSB : '',
            disableAmount:true,
            customerUnitId:null,
            customerUnitName:''
        }];
    }

    // DELETE ROW
    deleteRow(event) {
        const index = event.target.dataset.index;
        if (this.rows.length === 1) {
             //this.rows = [ this.createEmptyRow() ];
             setTimeout(() => {
                this.rows = [this.createEmptyRow()];
            });

        }
        else if (this.rows.length > 1) {
            this.rows = this.rows.filter(r => r.id != index);
        }
        this.calculateTransferredAmount();
    }

    calculateTransferredAmount() {
        this.transferedAmount = this.rows
        .reduce((sum, r) => sum + (parseFloat(r.amountToTransfer || 0)), 0);
        this.disableSubmit = false;
        this.mainUnitRemainingAmt = this.unappliedAmount - this.transferedAmount;
        if(this.transferedAmount > this.unappliedAmount) {
            this.disableSubmit = true;
             this.showToast('Error', 'Amount to transfer is greater than amount available for transfer.', 'error');
        }
        else {
           this.disableSubmit = false; 
        }
    }

    @track caseObjectInfo;
    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseObjectInfo;
    getCaseRecordTypeId(recordTypeName) {
        // Returns a map of record type Ids
        const rtis = this.caseObjectInfo.data.recordTypeInfos;
        return Object.keys(rtis).find((rti) => rtis[rti].name === recordTypeName);
    }

    handleSubmit() {
        this.isLoading = true;
        let isValid = true;
        let cvids = [];
        this.mapSafeToSubmit.forEach((rec) => {
            if (isValid) {
                if (rec.cvId && !cvids.includes(rec.cvId))
                    this.disableSubmit = false;
                    cvids.push(rec.cvId);
                if (!rec.safe) {
                    isValid = false;
                    this.isLoading = false;
                    this.disableSubmit = true;
                }
            }
        });
        console.log('Rows → ', JSON.stringify(this.rows));
        let missingrequireddocs = this.validateDocuments();
        if (missingrequireddocs) {
            this.showToast('Error', 'Please Upload mandatory Documents.', 'error');
            this.hideSpinner();
            this.disableSubmit = false;
            return;
        }
        // Build JSON array
        const selectedReceipts = this.rows.map(r => ({
            Sales_Booking__c: r.selectedSB,
            SalesBookingName: r.salesBookingName,
            Customer_Unit__c: r.customerUnitId,
            Unapplied_Amount__c : this.unappliedAmount,
            amountToTransfer: r.amountToTransfer,
            Id: this.selectedReceipt,
            Name: this.mainReceiptName
        }));

        // Stringify once only
        const selectedReceiptsJSON = JSON.stringify(selectedReceipts);
        console.log('Prepared JSON → ', selectedReceiptsJSON);

        // Find Record Type
        let recordTypeId = this.getCaseRecordTypeId("Receipt_Multi_Allocation");
        recordTypeId = !recordTypeId ? this.getCaseRecordTypeId("Receipt Multi Allocation") : recordTypeId;

        // Prepare Case fields
        const recordInsertInput = {
            Origin: "Salesforce",
            Status: "Pending for HOD Sales Approval",
            Receipt__c: this.selectedReceipt,
            Amount__c: this.transferedAmount,
            JSON_Data__c: selectedReceiptsJSON,
            Existing_Customer_Unit__c : this.mainReceiptCU,
            Sales_Booking__c : this.mainReceiptSBId,
            RecordTypeId: recordTypeId,
            AccountId : this.mainReceiptAccId
        };

        console.log('Case Payload → ', JSON.stringify(recordInsertInput));

        // Call Apex
        createCase({ jsonData: recordInsertInput })
            .then(result => {
                console.log('Case Created → ', JSON.stringify(result));
                //this.isLoading = false;
                if (result?.Id) {
                    //this.showToast('Success', 'Receipt Multi Allocation created successfully.', 'success');
                    //this.navigateToRecordPage(result.Id, 'Case');
                     if (result.Id) {
                            if (cvids && cvids.length) {
                                associateCaseNContentVersions({ caseId: result.Id, documents: cvids })
                                    .then((docResult) => {
                                        console.log('result: ', docResult);
                                        this.showToast('Success', 'Receipt Multi Allocation created successfully.', 'success');
                                        this.navigateToRecordPage(result.Id, 'Case');
                                        this.isLoading = false;
                                    }).catch(error => {
                                        console.log('error: ', error);
                                        this.isLoading = false;
                                        this.disableSubmit = false;
                                    }).finally(() => {
                                        this.disableSubmit = false;
                                    })
                            }
                            else {
                                this.isLoading = false;
                                this.navigateToRecordPage(result.Id, 'Case');
                            }
                        }
                }
            })
            .catch(error => {
                console.error('Error → ', JSON.stringify(error));
                this.disableSubmit = false;
                this.isLoading = false;
                this.showToast('Error', 'Error while creating the case', 'error');
            });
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

    createEmptyRow() {
        let rowIdCounter = 0;
        return {
            id: rowIdCounter++,
            selectedSB: null, 
            outstandingAmount: null,
            accountName: null,
            amountToTransfer: null,
            disableAmount: true
        };
    }

     hideSpinner() {
        this.isLoading = false; // Set loading state to false
    }
}