import { LightningElement, wire, track } from 'lwc';
import getFilteredReceiptRecords from '@salesforce/apex/CreateFTHomePageController.getFilteredReceiptRecords';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import CASE_OBJECT from '@salesforce/schema/Case';
import { createRecord } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';
import staticResourceURL from '@salesforce/resourceUrl/DG_CRF_Form_ENG';
import LightningConfirm from 'lightning/confirm';
import createFundTransferCase from '@salesforce/apex/CreateFTHomePageController.createFundTransferCase';
import checkForActiveCases from '@salesforce/apex/CreateFTHomePageController.checkForActiveCases';
import checkHeadOfSales from '@salesforce/apex/CreateFTHomePageController.checkHeadOfSales';
import getDocuments from '@salesforce/apex/CreateFTHomePageController.getDocuments';
import getUnitActiveStatus from '@salesforce/apex/CreateFTHomePageController.getUnitActiveStatus';
import getCustomerUnit from '@salesforce/apex/CreateFTHomePageController.getCustomerUnit';
import terminationRestrictionMsg from '@salesforce/label/c.Financial_Transaction_Restriction_Msg';
export default class CreateFundTransferHomePageComponent extends NavigationMixin(LightningElement) {
    @track pdcList = [];
    @track receiptList = [];
    @track originalReceiptList = [];
    @track selectedPdcIds = [];
    @track rows = [];
    isLoading = false;
    requestType = '';
    @track filterObj = {};
    resetRecPick = true;
    targetCUPick = false
    showBounceReason = false;
    selectedReason4Bounce = '';
    OthershowBounceReason = false;
    OtherReason4BounceValue = '';
    selectedChequeStatus = '';
    @track isAllSelected = false;
    isRequestypeSelected = false;
    targetCustomerUnit = '';
    amountToTransfer = 0;
    SourceSBSelected = false;
    transferedAmount = 0;
    disableSubmit = true;
    disableButtons = false;
    comment;

    poaDoc = [{
        "docName": "Customer POA  - Document",
        "required": true
    }]
    originaldocumentList = [
        {
            "docName": "Email Copy",
            "required": false
        }, {
            "docName": "CRF Copy",
            "required": true
        }, {
            "docName": "Passport Copy",
            "required": false
        }, {
            "docName": "Others",
            "required": false
        }
    ];
    @track documentList = [];
    @track fgrDocumentList = [];
    finaldocuments = [];
    @track documentmap = new Map();
    @track mapSafeToSubmit = new Map();
    @track setDlt = new Set();
    @track showNoReceipts = false;


    columns = [
        {
            label: 'Name', fieldName: 'recordLink', type: 'url',
            typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' }
        },

        { label: 'Unapplied Amount', fieldName: 'Unapplied_Amount__c', type: 'number', sortable: true, typeAttributes: { minimumFractionDigits: 1, maximumFractionDigits: 1 } },
        { label: 'Applied Amount', fieldName: 'Applied_Amount_Number__c', type: 'number', sortable: true, typeAttributes: { minimumFractionDigits: 1, maximumFractionDigits: 1 } },
        { label: 'Receipt Amount', fieldName: 'Receipt_Amount_Number__c', type: 'number', sortable: true, typeAttributes: { minimumFractionDigits: 1, maximumFractionDigits: 1 } },
        { label: 'Customer Unit', fieldName: 'customerUnitLink', type: 'url', typeAttributes: { label: { fieldName: 'customerUnitName' }, target: '_blank' } },
        { label: 'Amount to Transfer', fieldName: 'amountToTransfer', type: 'number', sortable: true, typeAttributes: { minimumFractionDigits: 1, maximumFractionDigits: 1 } },

        { label: 'Receipt Date', fieldName: 'Receipt_Date__c', type: 'text', sortable: true },


    ];

    displayInfo = {
        primaryField: 'Name',
        additionalFields: ['Deal_Status__c'],
    };

    matchingInfo = {
        primaryField: { fieldPath: 'Name', mode: 'startsWith' },
        additionalFields: [{ fieldPath: 'Deal_Status__c' }],
    };

    // displayInfoRecMethod = {
    //     primaryField: 'Name',
    //     additionalFields: ['Receipt_Method_ID__c'],
    // };

    // matchingInfoRecMethod = {
    //     primaryField: { fieldPath: 'Name', mode: 'startsWith' },
    //     additionalFields: [{ fieldPath: 'Receipt_Method_ID__c' }],
    // };

    defaultSortDirection = 'asc';
    @track sortBy;
    @track sortDirection;
    @track selectedCU;
    @track selectedRecMethod;

    @track selectedOptionType = null;

    @track pickListOptions = [
        { label: 'Fund Transfer', value: 'Fund Transfer' }
    ];

    @track fgrpickListOptions = [
        { label: 'FGR Fund Transfer', value: 'FGR Fund Transfer' }
    ];


    get optionsType() {
        return [
            { label: 'Fund Transfer', value: 'FUND_TRANSFER' },
            { label: 'Receipt Multiple Allocation', value: 'RECEIPT_MULTI' },
            { label: 'FGR Fund Transfer', value: 'FGR_FUND_TRANSFER' }
        ];
    }

    get showRMA() {
        return this.selectedOptionType === 'RECEIPT_MULTI';
    }

    get showFundTransfer() {
        return this.selectedOptionType === 'FUND_TRANSFER';
    }

    get showFGRFundTransfer() {
        return this.selectedOptionType === 'FGR_FUND_TRANSFER';
    }

    handleChangeForMainType(event) {
        this.selectedOptionType = event.detail.value;
    }
    connectedCallback() {
        // this.getStatusOptions();
        // this.getFilteredRecs();
        this.handleStatusFilterChange2('Fund Transfer')
        getDocuments().then(result => {
            this.originaldocumentList = result.filter(doc => 
                doc.supportProcess === 'Fund Transfer'
            );

            this.documentList = result.filter(doc => 
                doc.supportProcess === 'Fund Transfer'
            );
            this.fgrDocumentList = result.filter(doc => 
                doc.supportProcess === 'FGR Fund Transfer'
            );

            this.originaldocumentList = result.filter(doc => 
                doc.supportProcess === 'FGR Fund Transfer'
            );
        }).catch(error => {
            console.log('getDocuments==>', error)
        })
    }

    @track BounceReasonOptions = [];
    recordTypeId;

    handleCRFFormClick() {
        const link = document.createElement('a');
        link.href = staticResourceURL;
        link.target = '_blank';
        link.download = 'CRF_Form.pdf';
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
    }

    /*
    get disableButtons() {
        return (this.requestType != '' && this.requestType != null && this.requestType != undefined) ? false : true;
    }*/

    @track isCustomerPOA = false;

    handleCustomerPOAChange(event) {
        this.isCustomerPOA = event.detail.checked;
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();

        obj.docList.forEach(doc => {
            if (doc.docName == 'Customer POA') {
                doc.required = this.isCustomerPOA;
            }
        });

        this.doclistCOCD = [...obj.docList];
        console.log('this.doclistCOCD ::::: ' + JSON.stringify(this.doclistCOCD));
    }
    handleCancel() {
        this.clearFilter();
        window.location.reload()
    }

    @track caseObjectInfo;
    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseObjectInfo;
    getCaseRecordTypeId(recordTypeName) {
        // Returns a map of record type Ids
        const rtis = this.caseObjectInfo.data.recordTypeInfos;
        return Object.keys(rtis).find((rti) => rtis[rti].name === recordTypeName);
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

    showSpinner() {
        this.isLoading = true; // Set loading state to true
    }

    hideSpinner() {
        this.isLoading = false; // Set loading state to false
    }

    callCustomEvent() {
        const evet = new CustomEvent('showspinner', {
            detail: { isLoading: this.message }
        })

        this.dispatchEvent(evet);
    }

    validateAmount() {
        let isValid = true;
        const inputs = this.template.querySelectorAll('lightning-input[data-id]');
        try {
            inputs.forEach(input => {
                const recordId = input.dataset.id;
                const pdc = this.receiptList.find(item => item.Id === recordId);
                const enteredValue = parseFloat(input.value);
                const unappliedAmount = parseFloat(pdc.Unapplied_Amount__c || 0);

                if (isNaN(enteredValue) || enteredValue <= 0) {
                    input.setCustomValidity('Amount must be greater than 0.');
                    isValid = false;
                } else if (enteredValue > unappliedAmount) {
                    input.setCustomValidity(`Amount cannot exceed Unapplied Amount (${unappliedAmount}).`);
                    isValid = false;
                } else {
                    input.setCustomValidity('');
                    isValid = true;
                }

                input.reportValidity();
            });
        } catch (error) {
            console.error('validateAmount =>', error)
        }

        return isValid;
    }



    showValidationMessage(receiptId, message) {
        const inputField = this.template.querySelector(`lightning-input[data-id="${receiptId}"]`);
        if (inputField) {
            inputField.setCustomValidity(message);
            inputField.reportValidity();
        }
    }

    clearValidationMessage(receiptId) {
        const inputField = this.template.querySelector(`lightning-input[data-id="${receiptId}"]`);
        if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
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

    /*  getStatusOptions() {
            getPDCStatusOptions({customObjInfo:'PDC__C', selectPicklistApi:'Inventory_cheque_status__c'})
            .then((result) => {
                console.log('getStatusOptions result:', result);
                let options = [];
                if (result) {
                result.forEach(r => {
                    options.push({
                    label: r.custFldlabel,
                    value: r.custFldvalue,
                    });
                });
                }
                this.pickListOptions = options;
            })
            .catch((error) => {
                console.log('getStatusOptions error:', error);
            });
        }*/

    // getFilteredRecs() {
    //     this.selectedPdcIds = [];
    //     this.isLoading = true;
    //     getFilteredReceiptRecords({ 'obj': this.filterObj })
    //         .then(data => {
    //             this.wrapperData = data;
    //             console.log('getFilteredRecs data ==>', JSON.stringify(data));
    //             this.receiptList = [];
    //             data.forEach(rec => {
    //                 this.receiptList.push(rec.receipt);
    //             });
    //             this.receiptList = this.receiptList.map((rec) => {
    //                 return {
    //                     ...rec,
    //                     recordLink: `/lightning/r/Receipt__c/${rec.Id}/view`,
    //                     customerUnitLink: rec.Customer_Unit__c ? `/lightning/r/Customer_Unit__c/${rec.Customer_Unit__c}/view` : null,
    //                     customerUnitName: rec.Customer_Unit__r?.Name || '',
    //                     amountToTransfer: parseFloat(rec.Unapplied_Amount__c || 0),
    //                     isSelected: false,
    //                     isDisabled: true
    //                 };
    //             });
    //             this.originalReceiptList = [...this.receiptList];
    //             this.transferedAmount = 0;
    //             this.showNoReceipts = this.receiptList.length === 0;
    //         })
    //         .catch(error => {
    //             this.showToast('Error', 'Error fetching Receipts', 'error');
    //             console.error('Error fetching PDCs: ', error);
    //         })
    //         .finally(() => {
    //             this.isLoading = false;
    //         });
    // }

    // getFilteredRecs() {
    //     this.selectedPdcIds = [];
    //     this.isLoading = true;

    //     getFilteredReceiptRecords({ 'obj': this.filterObj })
    //         .then(data => {
    //             console.log('getFilteredRecs data ==>', JSON.stringify(data));

    //             // Initialize wrapperData with isError/message
    //             this.wrapperData = data.map(rec => ({
    //                 ...rec,

    //                 isError: false,
    //                 message: '',
    //                 disabled: false
    //             }));

    //             this.receiptList = this.wrapperData.map(wrap => ({
    //                 ...wrap.receipt,
    //                 recordLink: `/lightning/r/Receipt__c/${wrap.receipt.Id}/view`,
    //                 customerUnitLink: wrap.receipt.Customer_Unit__c
    //                     ? `/lightning/r/Customer_Unit__c/${wrap.receipt.Customer_Unit__c}/view`
    //                     : null,
    //                 customerUnitName: wrap.receipt.Customer_Unit__r?.Name || '',
    //                 amountToTransfer: parseFloat(wrap.receipt.Unapplied_Amount__c || 0),
    //                 isSelected: false,
    //                 isDisabled: true,
    //                 isReadOnly: wrap.receipt.Unapplied_Amount__c == wrap.totalCaseUnitAmount
    //             }));
    //             this.originalReceiptList = [...this.receiptList];
    //             this.transferedAmount = 0;
    //             this.showNoReceipts = this.receiptList.length === 0;
    //         })
    //         .catch(error => {
    //             this.showToast('Error', 'Error fetching Receipts', 'error');
    //             console.error('Error fetching PDCs: ', error);
    //         })
    //         .finally(() => {
    //             this.isLoading = false;
    //         });
    // }
    // handleRowSelection(event) {
    //     const receiptId = event.target.dataset.id;
    //     const isChecked = event.target.checked;

    //     this.selectedPdcIds = [];

    //     this.receiptList = this.receiptList.map(r => {
    //         if (r.Id === receiptId) {
    //             r.isSelected = isChecked;
    //             r.isDisabled = !isChecked;

    //             const wrapperItem = this.wrapperData.find(w => w.receipt?.Id === receiptId || w.receiptId === receiptId);
    //             const unapplied = parseFloat(r.Unapplied_Amount__c || 0);
    //             let allowed = unapplied;

    //             if (isChecked) {
    //                 if (wrapperItem && wrapperItem.totalCaseUnitAmount > 0) {
    //                     allowed = unapplied - parseFloat(wrapperItem.totalCaseUnitAmount || 0);
    //                     r.amountToTransfer = allowed > 0 ? allowed : 0;

    //                     wrapperItem.isError = allowed <= 0;
    //                     wrapperItem.message = allowed <= 0
    //                         ? 'You cannot raise a request for the selected receipt as it has open fund transfer requests.'
    //                         : '';
    //                 } else {
    //                     r.amountToTransfer = unapplied;
    //                     if (wrapperItem) {
    //                         wrapperItem.isError = false;
    //                         wrapperItem.message = '';
    //                     }
    //                 }
    //             } else {
    //                 r.amountToTransfer = 0;
    //                 if (wrapperItem) {
    //                     wrapperItem.isError = false;
    //                     wrapperItem.message = '';
    //                 }
    //             }
    //         }

    //         if (r.isSelected) this.selectedPdcIds.push(r.Id);
    //         return r;
    //     });

    //     this.transferedAmount = this.receiptList
    //         .filter(r => r.isSelected)
    //         .reduce((sum, r) => sum + (parseFloat(r.amountToTransfer || 0)), 0);

    //     this.disableSubmit = this.selectedPdcIds.length === 0;
    // }


    // handleAmountTransfer(event) {
    //     const recordId = event.target.dataset.id;
    //     const enteredValue = parseFloat(event.detail.value || 0);
    //     const pdc = this.receiptList.find(item => item.Id === recordId);
    //     if (!pdc) return;

    //     const wrapperItem = this.wrapperData.find(w => w.receipt?.Id === recordId || w.receiptId === recordId);
    //     const unapplied = parseFloat(pdc.Unapplied_Amount__c || 0);
    //     let allowed = unapplied;
    //     let errorMessage = '';

    //     if (wrapperItem && wrapperItem.totalCaseUnitAmount > 0) {
    //         allowed = unapplied - parseFloat(wrapperItem.totalCaseUnitAmount || 0);

    //         if (allowed <= 0) {
    //             errorMessage = 'You cannot raise a request for the selected receipt as it has open fund transfer requests.';
    //         } else if (enteredValue > allowed) {
    //             errorMessage = `This receipt has open cases. You can only request up to ${allowed}.`;
    //         } else if (enteredValue <= 0 || isNaN(enteredValue)) {
    //             errorMessage = 'Amount must be greater than 0.';
    //         }
    //     } else {
    //         if (enteredValue <= 0 || isNaN(enteredValue)) {
    //             errorMessage = 'Amount must be greater than 0.';
    //         } else if (enteredValue > unapplied) {
    //             errorMessage = `Amount cannot be more than ${unapplied}.`;
    //         }
    //     }

    //     // Set error or clear
    //     if (wrapperItem) {
    //         wrapperItem.isError = !!errorMessage;
    //         wrapperItem.message = errorMessage;
    //     }

    //     if (!errorMessage) {
    //         pdc.amountToTransfer = enteredValue;
    //     }

    //     this.transferedAmount = this.receiptList
    //         .filter(r => r.isSelected)
    //         .reduce((sum, r) => sum + (parseFloat(r.amountToTransfer || 0)), 0);
    // }

    @track apInvoiceList = [];
    getFilteredRecs(type) {
        this.selectedPdcIds = [];
        this.isLoading = true;
        console.log('Filter ', JSON.stringify(this.filterObj));
        getFilteredReceiptRecords({ obj: this.filterObj })
            .then(data => {
                console.log('getFilteredRecs data ==>', JSON.stringify(data));

                this.wrapperData = data.map(rec => ({
                    ...rec,
                    isError: false,
                    message: '',
                    disabled: false
                }));

                if(type === 'FUND_TRANSFER') {
                    this.receiptList = this.wrapperData.filter(wrap => wrap.receipt != null || wrap.creditMemo != null)
                    .map(wrap => {
                        const receipt = wrap.receipt ? wrap.receipt : wrap.creditMemo;
                        const isCredit = wrap.receipt ? false :true;
                        const unapplied = parseFloat(receipt?.Fund_available_for_FT_Refund__c || 0);
                        const caseUnitAmount = parseFloat(wrap.totalCaseUnitAmount || 0);
                        // 👇 same logic from row selection, pre-calculate allowed amount
                        const allowed = unapplied;
                        const amountToTransfer = allowed > 0 ? allowed : 0;

                        return {
                            ...receipt,
                            recordLink: `/lightning/r/${receipt?.Id}/view`,
                            customerUnitLink: receipt?.Customer_Unit__c
                                ? `/lightning/r/Customer_Unit__c/${receipt?.Customer_Unit__c}/view`
                                : null,
                            customerUnitName: receipt?.Customer_Unit__r?.Name || '',
                            amountToTransfer: amountToTransfer, // ✅ updated here
                            isSelected: false,
                            isDisabled: true,
                            isCredit: isCredit,
                            isReadOnly: unapplied === caseUnitAmount,
                            isError: false,
                            message: ''
                        };
                    });
                }

                if(type === 'FGR_FUND_TRANSFER') {
                    this.apInvoiceList = this.wrapperData
                    .filter(wrap => wrap.apInvoice != null).map(wrap => {

                        const apInvoice = wrap.apInvoice;
                        const unapplied = parseFloat(apInvoice?.Amount_Paid__c || 0);
                        const caseUnitAmount = parseFloat(wrap.totalCaseUnitAmount || 0);
 
                        const allowed = unapplied;
                        const amountToTransfer = allowed > 0 ? allowed : 0;
                        const calculatedAvailableFund = apInvoice.Balance_To_Pay__c - (apInvoice.Funds_On_Hold__c != null ? apInvoice.Funds_On_Hold__c : 0);
                        return {
                            ...apInvoice,
                            recordLink: `/lightning/r/${apInvoice?.Id}/view`,

                            customerUnitLink: apInvoice?.Customer_Unit__c
                                ? `/lightning/r/Customer_Unit__c/${apInvoice?.Customer_Unit__c}/view`
                                : null,

                            customerUnitName: apInvoice?.Customer_Unit__r?.Name || '',

                            amountToTransfer: amountToTransfer,
                            fgrPSName: apInvoice?.FGR_Payment_Schedule__r?.Name || '',
                            availableFund: calculatedAvailableFund,
                            isSelected: false,
                            isDisabled: true,
                            isReadOnly: unapplied === caseUnitAmount,
                            isError: false,
                            message: ''
                        };
                    });
                }
                console.log('apInvoiceList ==> ', JSON.stringify(this.apInvoiceList));
                console.log('receiptList ==>', JSON.stringify(this.receiptList));
                this.transferedAmount = 0;
                this.showNoReceipts = this.receiptList.length === 0;
            })
            .catch(error => {
                this.showToast('Error', 'Error fetching Receipts', 'error');
                console.error('Error fetching PDCs: ', error);
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleRowSelection(event) {
        const receiptId = event.target.dataset.id;
        const isChecked = event.target.checked;

        this.selectedPdcIds = [];
        try {
            this.receiptList = this.receiptList.map(r => {
                if (r.Id === receiptId) {
                    r.isSelected = isChecked;
                    r.isDisabled = !isChecked;

                    const wrapperItem = this.wrapperData.find(w => w.receipt?.Id === receiptId || w.receiptId === receiptId || w.creditMemo?.Id === receiptId);
                    const unapplied = parseFloat(r.Fund_available_for_FT_Refund__c || 0);
                    let allowed = unapplied;

                    if (isChecked) {
                        if (wrapperItem && unapplied > 0) {
                            allowed = unapplied;
                            r.amountToTransfer = allowed > 0 ? allowed : 0;

                            wrapperItem.isError = allowed <= 0;
                            wrapperItem.message = allowed <= 0
                                ? 'You cannot raise a request for the selected receipt as it has open fund transfer requests.'
                                : '';
                        } else {
                            r.amountToTransfer = unapplied;
                            wrapperItem.isError = false;
                            wrapperItem.message = '';
                        }
                    } else {
                        r.amountToTransfer = 0;
                        wrapperItem.isError = false;
                        wrapperItem.message = '';
                    }
                }

                if (r.isSelected) this.selectedPdcIds.push(r.Id);
                return r;
            });

            this.updateReceiptErrorStates();

            this.transferedAmount = this.receiptList
                .filter(r => r.isSelected)
                .reduce((sum, r) => sum + (parseFloat(r.amountToTransfer || 0)), 0);

            this.disableSubmit = this.selectedPdcIds.length === 0;
        } catch (error) {
            console.error('Error in handleRowSelection:', error);
        }
    }

    /*handleAmountTransfer(event) {
        const recordId = event.target.dataset.id;
        let enteredValue = event.detail.value;
        enteredValue = enteredValue === '' || isNaN(enteredValue) ? 0 : parseFloat(enteredValue);

        const pdc = this.receiptList.find(item => item.Id === recordId);
        if (!pdc) return;

        const wrapperItemReceipt = this.wrapperData.find(w => w.receipt?.Id === recordId || w.receiptId === recordId);
        const wrapperItemCM = this.wrapperData.find(w => w.creditMemo?.Id === recordId || w.receiptId === recordId);
        let wrapperItem;
        if (wrapperItemReceipt) {
            wrapperItem = wrapperItemReceipt;
        } else if (wrapperItemCM) {
            wrapperItem = wrapperItemCM;
        }
        const unapplied = parseFloat(pdc.Fund_available_for_FT_Refund__c || 0);
        let allowed = unapplied;
        let errorMessage = '';

        if (wrapperItem && unapplied) {
            allowed = unapplied;

            if (allowed <= 0) {
                errorMessage = 'You cannot raise a request for the selected receipt as it has open fund transfer requests.';
            } else if (enteredValue > allowed) {
                errorMessage = `This receipt has open cases. You can only request up to ${allowed}.`;
            } else if (enteredValue <= 0) {
                errorMessage = 'Amount must be greater than 0.';
            }
        } else {
            if (enteredValue <= 0) {
                errorMessage = 'Amount must be greater than 0.';
            } else if (enteredValue > unapplied) {
                errorMessage = `Amount cannot be more than ${unapplied}.`;
            }
        }
        pdc.amountToTransfer = enteredValue;

        if (wrapperItem) {
            wrapperItem.isError = !!errorMessage;
            wrapperItem.message = errorMessage;
        }

        // if(errorMessage) {
        //     this.disableSubmit = true;
        // }else {
        //     this.disableSubmit = false;
        // }

        this.updateReceiptErrorStates();

        this.transferedAmount = this.receiptList
            .filter(r => r.isSelected)
            .reduce((sum, r) => sum + (parseFloat(r.amountToTransfer || 0)), 0);
    }*/


    updateReceiptErrorStates(type) {
        let hasError = false;

        if(type === 'FUND_TRANSFER') {
            this.receiptList = this.receiptList.map(r => {
                const wrapperItem = this.wrapperData.find(
                    w => w.receipt?.Id === r.Id || w.creditMemo?.Id === r.Id || w.receiptId === r.Id
                );

                const isError = wrapperItem?.isError || false;
                if (isError) {
                    hasError = true;
                }

                return {
                    ...r,
                    isError,
                    message: wrapperItem?.message || ''
                };
            });
        } 

        if(type === 'FGR_FUND_TRANSFER') {
            this.apInvoiceList = this.apInvoiceList.map(r => {
                const wrapperItem = this.wrapperData.find(
                    w => w.apInvoice?.Id === r.Id
                );

                const isError = wrapperItem?.isError || false;
                if (isError) {
                    hasError = true;
                }

                return {
                    ...r,
                    isError,
                    message: wrapperItem?.message || ''
                };
            });
        }

        this.disableSubmit = hasError; // true if any error, false if none
    }


    async handleSubmit() {
        // Logic for submit action, e.g., validate and save data
        //chnages added by Arundhati on 7-Nov-2024 for document upload
        // this.isLoading = true;
        const confirmed = await LightningConfirm.open({
            message: `Do you want to continue?`,
            label: 'Confirm on case creation',
            variant: 'warning',
            theme: 'default',
        });
        if (confirmed) {
            this.isLoading = true;
            this.disableSubmit = true;
            let checkValidFields = true
            let isValid = true;
            let cvids = [];
            this.mapSafeToSubmit.forEach((rec) => {
                if (isValid) {
                    if (rec.cvId && !cvids.includes(rec.cvId))

                        cvids.push(rec.cvId);
                    if (!rec.safe) {
                        isValid = false;
                        this.isLoading = false;
                        this.disableSubmit = false;
                    }
                }
            });
            if (this.targetCustomerUnit == '' || this.targetCustomerUnit == null || this.targetCustomerUnit == undefined) {
                this.showToast('Error', 'Please select target booking for Fund Transfer', 'error');
                this.isLoading = false;
                this.disableSubmit = false;
                return
            }
            if (this.selectedCU == '' || this.selectedCU == null || this.selectedCU == undefined) {
                this.showToast('Error', 'Please select source booking for Fund Transfer', 'error');
                this.isLoading = false;
                this.disableSubmit = false;
                return
            }
            //   if(this.otherChargesId == null || this.otherChargesId == '' || this.otherChargesId == undefined){

            //     this.showToast('Error', 'Please Fill Other Charges.', 'error');
            //     this.hideSpinner();

            //   }

            console.log('cvIdss===>', cvids)
            let recordTypeId = this.getCaseRecordTypeId("Fund_Transfer");
            recordTypeId = !recordTypeId ? this.getCaseRecordTypeId("Fund Transfer") : recordTypeId;

            let fgrRecordTypeId = this.getCaseRecordTypeId("FGR_Fund_Transfer");
            fgrRecordTypeId = !fgrRecordTypeId ? this.getCaseRecordTypeId("FGR Fund Transfer") : fgrRecordTypeId;

            let selectedRecordsJSON;
            let selectedRecords = [];
            if(this.showFGRFundTransfer) {
                selectedRecords = this.apInvoiceList
                .filter(obj => obj.isSelected)
                .map(obj => {
                    return {
                        Id: obj.Id, // AP Invoice ID
                        Name: obj.Name,
                        Customer_Unit__c: obj.Customer_Unit__c,
                        Sales_Booking__c: obj.Sales_Booking__c,
                        amountToTransfer: obj.amountToTransfer,
                        Amount_Paid__c: obj.Amount_Paid__c, 
                        Due_Amount__c: obj.Due_Amount__c,
                        Balance_To_Pay__c: obj.Balance_To_Pay__c,
                        FGR_Payment_Schedule__c: obj.FGR_Payment_Schedule__c,
                        FGR_Payment_Schedule_Name: obj.fgrPSName,
                        isAPInvoice: true
                    };
                });
            } else {
                // Logic for standard Fund Transfer (Receipts/Credit Memos)
                selectedRecords = this.receiptList
                    .filter(obj => obj.isSelected)
                    .map(obj => {
                        const base = {
                            Customer_Unit__c: obj.Customer_Unit__c,
                            Sales_Booking__c: obj.Sales_Booking__c,
                            amountToTransfer: obj.amountToTransfer,
                            Unapplied_Amount__c: obj.Unapplied_Amount__c,
                            Receipt_Amount_Number__c: obj.Receipt_Amount_Number__c,
                            Credit_Amount_Number__c: obj.Credit_Amount_Number__c,
                            Applied_Amount_Number__c: obj.Applied_Amount_Number__c,
                            Name: obj.Name
                        };

                        return obj.isCredit
                            ? { ...base, CreditMemoId: obj.Id }
                            : { ...base, Id: obj.Id };
                    });
            }
            selectedRecordsJSON = JSON.stringify(selectedRecords);

            console.log('Prepared JSON:', selectedRecordsJSON);

            const recordInsertInput = {
                "Origin": "Salesforce",
                "Status": 'Submitted',
                "Is_Customer_POA__c": this.isCustomerPOA,
                "New_Sales_Booking__c": this.targetCustomerUnit,
                "Sales_Booking__c": this.selectedCU,
                "Amount__c": this.transferedAmount,
                "Fund_To_Allocate__c": this.transferedAmount,
                "JSON_Data__c": selectedRecordsJSON,
                "Comments__c": this.comment
            };

            console.log('recordInsertInput ===>', recordInsertInput);
            if(this.showFGRFundTransfer) {
                recordInsertInput.RecordTypeId = fgrRecordTypeId;
            } else {
                recordInsertInput.RecordTypeId = recordTypeId;
            }
            let missingrequireddocs = this.validateDocuments();
            if (missingrequireddocs) {
                this.showToast('Error', 'Please Upload mandatory Documents.', 'error');
                this.hideSpinner();
                this.disableSubmit = false;
                return;
            }
            const hasValidationError = this.wrapperData.some(wrap => {
                const isSelected = this.receiptList.find(r => r.Id === wrap.receipt?.Id)?.isSelected;
                return isSelected && wrap.isError;
            });

            if (hasValidationError) {
                this.showToast('Error', 'Please correct the validation errors in the selected receipts before submitting.', 'error');
                this.isLoading = false;
                this.disableSubmit = false;
                return;
            }

            try {
                //this.showSpinner();
                // this.callCustomEvent()
                // if (!this.validateAmount()) {
                //     this.showToast('Error', 'Please correct invalid transfer amounts.', 'error');
                //     return;
                // }
                // else {
                console.log('recordInsertInput: ', recordInsertInput);
                createFundTransferCase({
                    jsonData: recordInsertInput,
                    isCustomerPOA: this.isCustomerPOA,
                    targetCustomerUnit: this.targetCustomerUnit,
                    selectedCU: this.selectedCU
                })
                    .then(caseresult => {
                        let caseId = caseresult.Id;
                        console.log('caseResult: ', caseresult);
                        if (caseId) {
                            //changes added by Arundhati on 7-Nov-2024 for Document upload
                            // let docsaveresult = await saveCaseNDocument({"documents": this.finaldocuments, "caseId": caseId})
                            // console.log(docsaveresult)
                            if (cvids && cvids.length) {
                                associateCaseNContentVersions({ caseId: caseId, documents: cvids })
                                    .then((result) => {
                                        console.log('result: ', result);
                                        this.showToast('Success', 'Fund Transfer created successfully.', 'success');
                                        this.hideSpinner();
                                        this.navigateToRecordPage(caseId, 'Case');
                                        this.clearFilter();
                                        this.message = false
                                    }).catch(error => {
                                        console.log('error: ', error);
                                        this.isLoading = false;
                                        this.hideSpinner();
                                        this.disableSubmit = false;
                                    }).finally(() => {
                                        this.disableSubmit = false;
                                    })

                            } else {
                                if(this.showFGRFundTransfer) {
                                    this.showToast('Success', 'FGR Fund Transfer case created successfully.', 'success');
                                    this.hideSpinner();
                                    this.navigateToRecordPage(caseId, 'Case');
                                    this.clearFilter();
                                    this.message = false;
                                }
                            }
                        }
                    }).catch(error => {
                        this.disableSubmit = false;
                        this.showToast('Error', 'Error while creating the case', 'error')
                        this.isLoading = false;
                    })
                // }
            } catch (error) {
                this.hideSpinner();
                this.disableSubmit = false;
                console.log('Erorr ==> ', JSON.stringify(error));
                //console.log(error.body.message)
            }
        } else {
            this.isLoading = false;
        }
    }

    handleStatusFilterChange(event) {
        console.log('Status:', event.detail.value);
        console.log('requestType', this.requestType);
        this.requestType = event.detail.value
        if (this.requestType == 'Fund Transfer' || this.requestType == 'FGR Fund Transfer') {
            this.isRequestypeSelected = true;
            this.targetCUPick = true;
        }

        // this.statusValue = event.detail.value;
        //  this.filterObj[event.target.name] = event.detail.value;
    }
    handleStatusFilterChange2(event) {
        this.requestType = event
        if (this.requestType == 'Fund Transfer') {
            this.isRequestypeSelected = true;
            this.targetCUPick = true;
        }
        // this.statusValue = event.detail.value;
        //  this.filterObj[event.target.name] = event.detail.value;
    }

    @track showUpdateSelectedModal = false;
    handleUpdateSelected(event) {
        console.log('In handleUpdateSelected......');
        this.showUpdateSelectedModal = true;
        //this.handleSave();
        console.log('Out handleUpdateSelected......');

    }


    // handleSelectedInventoryStatusChange(event){
    //     this.selectedChequeStatus = event.detail.value;

    //     console.log('selectedChequeStatus......>'+this.selectedChequeStatus);
    //     if(this.selectedChequeStatus == 'Cleared and Bounced' || this.selectedChequeStatus == 'Bounced'){
    //         this.showBounceReason=true;
    //     }else{
    //         this.showBounceReason=false;
    //     }
    // }


    get totalAmount() {

        this.originalReceiptList.forEach(r => {
            if (rowId == r.Id) {
                total += r.amountToTransfer;
            }
        })
        return total;
    }
    // handleSelectedRemarkChange(event){
    //     this.selectedRemarks = event.detail.value;
    // }
    // handleselectedReason4BounceChange(event){
    //     this.selectedReason4Bounce = event.detail.value;
    //     console.log('this.selectedReason4Bounce>>'+this.selectedReason4Bounce);
    //     if(this.selectedReason4Bounce=='Others'){
    //         this.OthershowBounceReason=true;
    //     }else{
    //         this.OthershowBounceReason=false;
    //         this.OtherReason4BounceValue='';
    //     }

    // }
    // handleOtherReason4BounceChange(event){
    //     this.OtherReason4BounceValue = event.detail.value;
    // }


    handleUpdateSelectedCancel(event) {
        this.showUpdateSelectedModal = false;
    }
    get isUpdateSelectedDisabled() {
        this.pdcList.forEach(r => {
            if (r.isSelected) {
                return false;
            }
        });
        return true;
    }



    handleSelectAll(event) {
        const isChecked = event.target.checked;
        this.isAllSelected = isChecked;
        this.disableSubmit = !isChecked;
        this.selectedPdcIds = [];

        this.receiptList = this.receiptList.map(r => {
            r.isSelected = isChecked;
            r.isDisabled = !isChecked;
            if (isChecked) {
                r.amountToTransfer = parseFloat(r.Fund_available_for_FT_Refund__c || 0);
                this.selectedPdcIds.push(r.Id);
            }
            return r;
        });

        this.transferedAmount = this.receiptList
            .filter(r => r.isSelected)
            .reduce((sum, r) => sum + (parseFloat(r.amountToTransfer || 0)), 0);
    }


    handleRowInventoryStatusChange(event) {
        console.log('handleRowInventoryStatusChange event.detail.value:', event.detail.value);
        console.log('handleRowInventoryStatusChange event.target.dataset.id:', event.target.dataset.id);
        console.log('Before handleRowInventoryStatusChange this.pdcList:', this.pdcList);
        let dataId = event.target.dataset.id;
        this.pdcList.forEach(r => {
            if (dataId == r.Id) {
                console.log('Row r:', r);
                r.Inventory_cheque_status__c = event.detail.value;
            }
        });
        console.log('After handleRowInventoryStatusChange this.pdcList:', this.pdcList);
    }

    handleRowRemarkChange(event) {
        console.log('handleRowRemarkChange event.detail.value:', event.detail.value);
        console.log('handleRowRemarkChange event.target.dataset.id:', event.target.dataset.id);
        console.log('Before handleRowRemarkChange this.pdcList:', this.pdcList);
        let dataId = event.target.dataset.id;
        this.pdcList.forEach(r => {
            if (dataId == r.Id) {
                console.log('Row r:', r);
                r.Remarks__c = event.detail.value;
            }
        });
        console.log('After handleRowRemarkChange this.pdcList:', this.pdcList);
    }

    doSorting(event) {
        this.sortBy = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;
        this.sortData(this.sortBy, this.sortDirection);
    }

    sortData(fieldname, direction) {
        let parseData = JSON.parse(JSON.stringify(this.pdcList));
        // Return the value stored in the field
        let keyValue = (a) => {
            return a[fieldname];
        };
        // cheking reverse direction
        let isReverse = direction === 'asc' ? 1 : -1;
        console.log('Check field Name ', fieldname);
        if (fieldname == 'chequeDate') {
            parseData.sort((x, y) => {
                if (keyValue(x)) {
                    let [day, month, year] = keyValue(x).split('-');
                    x = new Date(year, month - 1, day);
                } else {
                    x = '';
                }

                if (keyValue(y)) {
                    let [day, month, year] = keyValue(y).split('-');
                    y = new Date(year, month - 1, day);
                } else {
                    y = '';
                }
                //  x = keyValue(x) ? keyValue(x) : ''; // handling null values
                //  y = keyValue(y) ? keyValue(y) : '';
                // sorting values based on direction
                return isReverse * ((x > y) - (y > x));
            });
            this.pdcList = parseData;
        } else {
            // sorting data
            parseData.sort((x, y) => {
                x = keyValue(x) ? keyValue(x) : ''; // handling null values
                y = keyValue(y) ? keyValue(y) : '';
                // sorting values based on direction
                return isReverse * ((x > y) - (y > x));
            });
            this.pdcList = parseData;
        }
    }

    handleFilterChanged(event) {
        const name = event.target.name;
        const recordId = event.detail?.recordId || '';

        if (name === 'cuId') {
            this.selectedCU = recordId;
            getCustomerUnit({ 'salesBookingId': this.selectedCU})
            .then((result) => {
                console.log('check result', JSON.stringify(result));
                if(result.Block_Financial_Transactions__c) {
                    this.showToast('Error',terminationRestrictionMsg, 'error');
                    this.disableButtons = true;
                }
                else {
                    this.disableButtons = false;
                }
            }
            ).catch((error) => {
                this.showToast('Error',error, 'error');
                this.disableButtons = true;
            });
        } else if (name === 'targetcuId') {
            this.targetCustomerUnit = recordId;
            this.activeUnitCheck(recordId);
            getCustomerUnit({ 'salesBookingId': this.targetCustomerUnit})
            .then((result) => {
                console.log('check result', JSON.stringify(result));
                if(result.Block_Financial_Transactions__c) {
                    this.showToast('Error',terminationRestrictionMsg, 'error');
                    this.disableButtons = true;
                }
                else {
                    this.disableButtons = false;
                }
            } ).catch((error) => {
               this.showToast('Error',error, 'error');
               this.disableButtons = true;
            });
        }

        this.filterObj[name] = recordId;

        // Prevent same source and target
        if (
            this.selectedCU &&
            this.targetCustomerUnit &&
            this.selectedCU === this.targetCustomerUnit && 
            this.selectedOptionType != 'FGR_FUND_TRANSFER'
        ) {
            this.showToast('Error', 'Source and Target cannot be the same' + this.selectedOptionType, 'error');
            this.disableButtons = true;
        } else {
            this.disableButtons = false;
        }

        console.log('Selected Source:', this.selectedCU);
        console.log('Selected Target:', this.targetCustomerUnit);
    }

    activeUnitCheck(recordId){
        getUnitActiveStatus({salesBookingId : recordId})
        .then(result=>{
            if(result == true){
                const event = new ShowToastEvent({
                    title: 'Warning!',
                    message: 'The selected booking is inactive',
                    variant: 'warning', // can be 'success', 'error', 'warning', 'info'
                    mode: 'dismissable' // other options: 'pester', 'sticky'
                });
                this.dispatchEvent(event);
            }
        })
        .catch(error=>{

        })
    }


    applyFilter() {
        console.log(this.selectedCU + ' Hi2');
        if (!this.selectedCU) {
            this.showToast('Error', 'Please Select Source Booking', 'error');
            return;
        }

        if (!this.targetCustomerUnit) {
            this.showToast('Error', 'Please Select Target Booking', 'error');
            return;
        }

        if (this.selectedCU === this.targetCustomerUnit && this.selectedOptionType != 'FGR_FUND_TRANSFER') {
            this.showToast('Error', 'Source and Target cannot be the same', 'error');
            return;
        }
console.log('Hi '+ this.selectedCU + ' '+ this.targetCustomerUnit);
        checkForActiveCases({ salesBookingId: this.selectedCU, targetSB: this.targetCustomerUnit })
            .then(result => {
                // if (result === 'hjnj') {
                //     this.showToast(
                //         'Error',
                //         'An active case (SR) has been detected on this Unit. Please close the existing SR before proceeding.',
                //         'error'
                //     );
                //     this.SourceSBSelected = false;
                //     this.receiptList = [];
                // } else {
                /*checkHeadOfSales({ bookiId: this.selectedCU })
                    .then(hosResult => {
                        if (hosResult === false) {
                            this.showToast(
                                'Error',
                                'Please populate the "Head Of Sales" on Booking level for the selected unit to continue',
                                'error'
                            );
                            this.SourceSBSelected = false;
                            this.receiptList = [];
                        } else {
                            this.getFilteredRecs();
                            this.documentList = this.documentList.map(doc => {
                                if (doc.docName === 'Customer POA') {
                                    return { ...doc, required: false };
                                }
                                return doc;
                            });
                            this.SourceSBSelected = true;
                        }
                    })
                    .catch(() => {
                        this.showToast('Error', 'Unknown Error! please contact system admin', 'error');
                    });*/
                // }
                console.log('Hi3');
                this.getFilteredRecs(this.selectedOptionType);
                this.documentList = this.documentList.map(doc => {
                    if (doc.docName === 'Customer POA') {
                        return { ...doc, required: false };
                    }
                    return doc;
                });
                this.SourceSBSelected = true;
            })
            .catch(error => {
                console.error('checkForActiveCases error ===>', error);
            });
    }

    getRecordPickerValue() {
        const sourcePicker = this.template.querySelector('lightning-record-picker[name="cuId"]');
        const targetPicker = this.template.querySelector('lightning-record-picker[name="targetcuId"]');

        this.selectedCU = sourcePicker?.value || null;
        this.targetCustomerUnit = targetPicker?.value || null;
    }

    clearFilter() {
        this.selectedCU = null;
        this.targetCustomerUnit = null;
        this.selectedRecMethod = '';
        this.filterObj = {};
        this.isAllSelected = false;
        this.SourceSBSelected = false;
        this.disableButtons = true;

        // Clear pickers
        const sourcePicker = this.template.querySelector('lightning-record-picker[name="cuId"]');
        const targetPicker = this.template.querySelector('lightning-record-picker[name="targetcuId"]');

        if (sourcePicker) {
            sourcePicker.value = null;
        }
        if (targetPicker) {
            targetPicker.value = null;
        }

        // Clear documents
        this.documentList = this.documentList.map(doc => {
            if (doc.docName === 'Customer POA') {
                return { ...doc, required: false };
            }
            return doc;
        });
    }

    getSelectedRows(event) {
        const selectedRows = event.detail.selectedRows;
        this.selectedPdcIds = selectedRows.map(row => row.Id);
        console.log('selectedRows: ', selectedRows);
    }

    get isSaveDisabled() {
        return this.selectedPdcIds.length === 0;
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

    //mo change for adding comment
    handleCommentChange(event) {
        this.comment = event.detail.value;
        console.log(this.comment);
    }
    handleKeyPress(event) {
        const charCode = event.which ? event.which : event.keyCode;

        // Block 'e', 'E', '+', '-'
        if (['t', 'T', 'b', 'B', 'k', 'K', ',', 'm', 'M', 'e', 'E', '+', '-'].includes(event.key)) {
            event.preventDefault();
        }

        // Optional: Allow only one decimal point
        if (event.key === '.' && event.target.value.includes('.')) {
            event.preventDefault();
        }
    }

    handleAPInvoiceRowSelection(event) {
        const apInvoiceId = event.target.dataset.id;
        const isChecked = event.target.checked;

        this.selectedPdcIds = [];
        try {
            this.apInvoiceList = this.apInvoiceList.map(r => {
            if (r.Id === apInvoiceId) {
                r.isSelected = isChecked;
                r.isDisabled = !isChecked;

                const wrapperItem = this.wrapperData.find(w => w.apInvoice?.Id === apInvoiceId);
                const unapplied = parseFloat(r.Amount_Paid__c || 0);
                let allowed = unapplied;

                if (isChecked) {
                    if (wrapperItem && unapplied > 0) {
                        allowed = unapplied;
                        r.amountToTransfer = allowed > 0 ? allowed : 0;

                        wrapperItem.isError = allowed <= 0;
                        wrapperItem.message = allowed <= 0
                            ? 'You cannot raise a request for the selected invoice as it has open FGR fund transfer requests.'
                            : '';
                    } else {
                        r.amountToTransfer = unapplied;
                        wrapperItem.isError = false;
                        wrapperItem.message = '';
                    }
                } else {
                    r.amountToTransfer = 0;
                    wrapperItem.isError = false;
                    wrapperItem.message = '';
                }
            }

            if (r.isSelected) this.selectedPdcIds.push(r.Id);
                return r;
            });

            this.updateReceiptErrorStates(this.selectedOptionType);

            this.transferedAmount = this.apInvoiceList
                .filter(r => r.isSelected)
                .reduce((sum, r) => sum + (parseFloat(r.amountToTransfer || 0)), 0);

            this.disableSubmit = this.selectedPdcIds.length === 0;
        } catch (error) {
            console.error('Error in handleRowSelection:', error);
        }
    }

    handleAmountTransfer(event) {
        const recordId = event.target.dataset.id;
        let enteredValue = event.detail.value;
        enteredValue = enteredValue === '' || isNaN(enteredValue) ? 0 : parseFloat(enteredValue);

        let errorMessage = '';
        let itemToUpdate;

        if (this.showFGRFundTransfer) {
            console.log('Hie');
            itemToUpdate = this.apInvoiceList.find(item => item.Id === recordId);
            if (!itemToUpdate) return;

            const wrapperItem = this.wrapperData.find(w => w.apInvoice?.Id === recordId);
            const available = parseFloat(itemToUpdate.availableFund || 0);

            if (enteredValue <= 0) {
                errorMessage = 'Amount must be greater than 0.';
            } else if (enteredValue > available) {
                errorMessage = `Amount cannot exceed available fund (${available}).`;
            }

            if (wrapperItem) {
                wrapperItem.isError = !!errorMessage;
                wrapperItem.message = errorMessage;
            }

        } else {
            itemToUpdate = this.receiptList.find(item => item.Id === recordId);
            if (!itemToUpdate) return;

            let wrapperItem = this.wrapperData.find(w => 
                w.receipt?.Id === recordId || w.creditMemo?.Id === recordId || w.receiptId === recordId
            );
            const unapplied = parseFloat(itemToUpdate.Fund_available_for_FT_Refund__c || 0);
            let allowed = unapplied;

            if (wrapperItem && unapplied) {
                allowed = unapplied;

                if (allowed <= 0) {
                    errorMessage = 'You cannot raise a request for the selected receipt as it has open fund transfer requests.';
                } else if (enteredValue > allowed) {
                    errorMessage = `This receipt has open cases. You can only request up to ${allowed}.`;
                } else if (enteredValue <= 0) {
                    errorMessage = 'Amount must be greater than 0.';
                }
            } else {
                if (enteredValue <= 0) {
                    errorMessage = 'Amount must be greater than 0.';
                } else if (enteredValue > unapplied) {
                    errorMessage = `Amount cannot be more than ${unapplied}.`;
                }
            }

            if (wrapperItem) {
                wrapperItem.isError = !!errorMessage;
                wrapperItem.message = errorMessage;
            }
        }

        itemToUpdate.amountToTransfer = enteredValue;
        itemToUpdate.isError = !!errorMessage;
        itemToUpdate.message = errorMessage;

        this.updateReceiptErrorStates();
        this.calculateGrandTotal();
    }

    calculateGrandTotal() {
        const currentList = this.showFGRFundTransfer ? this.apInvoiceList : this.receiptList;
        this.transferedAmount = currentList
            .filter(item => item.isSelected)
            .reduce((sum, item) => sum + (parseFloat(item.amountToTransfer || 0)), 0);
        
        const hasErrors = currentList.some(item => item.isSelected && item.isError);
        this.disableSubmit = hasErrors || this.transferedAmount <= 0;
    }

}