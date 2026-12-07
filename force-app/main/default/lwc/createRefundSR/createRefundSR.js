import { LightningElement, api, track, wire } from 'lwc';
import getCustomerUnitDetails from '@salesforce/apex/createRefundSRController.getCustomerUnitDetails';
import getReceiptDetails from '@salesforce/apex/createRefundSRController.getReceiptDetails';
import createRefundCase from '@salesforce/apex/createRefundSRController.createRefundCase';
import getBanks from '@salesforce/apex/createRefundSRController.getBanks';
import { NavigationMixin } from 'lightning/navigation';
import { createRecord } from 'lightning/uiRecordApi';
import { updateRecord } from 'lightning/uiRecordApi';
import staticResourceURL from '@salesforce/resourceUrl/DG_CRF_Form_ENG';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import CASE_OBJECT from '@salesforce/schema/Case';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import MODE_OF_PAYMENT_FIELD from '@salesforce/schema/Case.Mode_of_payment__c';
import CHEQUE_TYPE_FIELD from '@salesforce/schema/Case.Cheque_Type__c';
import REFUND_TYPE_FIELD from '@salesforce/schema/Case.Refund_Type__c';
import REFUND_MOP_FIELD from '@salesforce/schema/Case.Refund_Mode_Of_Payment__c';
// import updateDocumentsWithCase from '@salesforce/apex/eoiRefundController.updateDocumentsWithCase';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';

export default class CreateRefundSR extends NavigationMixin(LightningElement) {
    @api accountId;
    @track customerUnitOptions = [];
    @track customerUnitList = [];
    @track customerUnitMap = new Map();
    @track eoiOptions = [];
    @track eoiList = [];
    @track eoiMap = new Map();
    @track showUnit = false;
    @track showEOI = false;
    @track showNoReceipt = false
    selectedUnit;
    @track documentList = [];
    @track showEoiField = false;
    @track showNoEoiFound = false;
    @track allRequiredUploaded = false
    @track loading = false;
    @track receiptList = [];
    @track modeOfPaymentValue = '';
    @track showBankDetails = false;
    @track isOthersMode = false; //Added by Namira
    @track selectedReceipt = {}
    @track selectedReceiptId = "";
    @track cashFields = false;
    @track showChequeDetails = false;
    @track showTrxnDetails = false;
    @track refundAmount = 0;
    forfeitureAmount = 0;
    @track depositAmount;
    @track urfSignedByBuyer;
    @track receiptValueSet = [{
        label: '--None--',
        value: ''
    }];
    @track bankDetails = {};
    @track mapSafeToSubmit = new Map();
    @track setDlt = new Set();
    makeSubmitEnable = false;
    showReceiptField = false;

    @track refundTypeOptions = [];
    @track refundType;
    @track isCustomerPOA = false;
    @track poaObj = {}
    @track isReadOnly = true;

    bankProps = {
        "bankName": "bankName",
        "bankAccountName": "bankAccountName",
        "bankAccountNo": "bankAccountNo",
        "accIBAN": "accIBAN",
        "swiftCode": "swiftCode",
        "bankBranch": "bankBranch",
        "modeOfPayment": "modeOfPayment"
    };
    @track receiptValueSetDummy = { label: '--None--', value: 'None' }

    onsubmitCaseStatus = 'Pending for CRM Validation';

    @track caseObjectInfo;

    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseObjectInfo;

    getCaseRecordTypeId(recordTypeName) {
        // Returns a map of record type Ids
        const rtis = this.caseObjectInfo.data.recordTypeInfos;
        return Object.keys(rtis).find((rti) => rtis[rti].name === recordTypeName);
    }

    @track modeOfPaymentValues = [];
    @track chequeTypeValues = [];
    @track refundMOPOptions = [];
    @track recordTypeId;
    @track error;

    // Fetch object information and determine the RecordTypeId for 'Refund'
    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    wiredObjectInfo({ error, data }) {
        if (data) {
            console.log('Object Info Data: ', data);

            // Convert recordTypeInfos object to an array
            const recordTypes = Object.values(data.recordTypeInfos);
            console.log('Record Types Array: ', recordTypes);

            // Use find() to locate the Refund record type
            recordTypes.forEach(recordType => {
                if (recordType.name == 'Refund') {
                    this.recordTypeId = recordType.recordTypeId;
                    console.log('Refund RecordTypeId: ', this.recordTypeId);
                }
            });
            console.log('Refund RecordTypeId: ', this.recordTypeId);
        }
    }
    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: MODE_OF_PAYMENT_FIELD
    })
    wiredPicklistValues({ error, data }) {
        if (data) {
            this.modeOfPaymentValues = data.values;
            console.log('Picklist Values:', JSON.stringify(this.modeOfPaymentValues));
        } else if (error) {
            console.error('Error fetching picklist values:', error);
            this.error = error;
        }
    }
    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: CHEQUE_TYPE_FIELD
    })
    wiredPicklistValues2({ error, data }) {
        if (data) {
            this.chequeTypeValues = data.values;
            console.log('Picklist Values:', JSON.stringify(this.chequeTypeValues));
        } else if (error) {
            console.error('Error fetching picklist values:', error);
            this.error = error;
        }
    }
    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: REFUND_TYPE_FIELD
    })
    wiredPicklistValues3({ error, data }) {
        if (data) {
            this.refundTypeOptions = data.values.map(item => {
                return { label: item.label, value: item.value };
            });
            console.log('Picklist Values:', JSON.stringify(this.refundTypeOptions));
        } else if (error) {
            console.error('Error fetching picklist values:', error);
            this.error = error;
        }
    }
    @wire(getPicklistValues, {
        recordTypeId: '$recordTypeId',
        fieldApiName: REFUND_MOP_FIELD
    })
    wiredPicklistValues4({ error, data }) {
        if (data) {
            this.refundMOPOptions = data.values.map(item => {
                return { label: item.label, value: item.value };
            });
            console.log('refundMOPOptions Picklist Values:', JSON.stringify(this.refundMOPOptions));
        } else if (error) {
            console.error('Error fetching picklist values:', error);
            this.error = error;
        }
    }
    @track bankNameOptions = [];
    @track BanksData = [];
    @track bankBranchOptions = [];
    connectedCallback() {
        if (this.accountId) {
            console.log('inside connected callback');
            getBanks()
                .then(result => {
                    this.BanksData = result;
                    this.bankNameOptions = result.map(item => {
                        return { label: item.BankName__c, value: item.Id };
                    });
                })
            // this.getInitValues();
            /* console.log(this.getCaseRecordTypeId("EOI Refund"));
            console.log(this.getCaseRecordTypeId("POP")); */
        }
    }
    handleCRFFormClick() {
        // Create a link element
        const link = document.createElement('a');
        link.href = staticResourceURL;
        link.target = '_blank';
        link.download = 'CRF_Form.pdf'; // Set the desired file name

        // Append the link to the body (necessary for Firefox)
        document.body.appendChild(link);

        // Programmatically click the link to trigger the download
        link.click();

        // Remove the link from the document
        document.body.removeChild(link);
    }

    handleEditClick() {
        this.isReadOnly = false;
    }

    getInitValues() {
        console.log('inside getInitValues method');
        this.loading = true;
        let refundType = this.refundType;
        getCustomerUnitDetails({
            accId: this.accountId,
            refundType: refundType
        }).then((result) => {
            console.log('eoiDetails:', JSON.stringify(result));
            this.eoiOptions = []
            this.customerUnitOptions = []
            // this.refundTypeOptions = result.refundTypeOptions;
            if (result.docList && result.docList.length > 0) {
                console.log('inside doc');
                this.documentList = result.docList;
                this.documentList = this.documentList.filter(doc => {
                    if (doc.docName === 'Customer POA') {
                        return { ...doc, required: this.isCustomerPOA };
                    }
                    if (['Customer Request form for refund', 'Others', 'ID Proof With Sign', 'Customer POA'].includes(doc.docName)) {
                        return true;
                    }
                })
                // this.docNames = ['Customer Request form for refund', 'Others', 'ID Proof With Sign']
                this.unfilteredDocs = result.docList;
            }
            if ((this.refundType != undefined && this.refundType == 'EOI Refund') && result.eoiList && result.eoiList.length > 0) {
                this.eoiList = result.eoiList;
                this.eoiList.forEach(item => {
                    console.log('item:', item);
                    this.eoiOptions.push({
                        label: item.Name,
                        value: item.Id
                    });
                    this.eoiMap.set(item.Id, item);
                });
                this.showUnit = false;
                this.showEOI = true;
                this.loading = false;
                this.showNoEoiFound = false;
            } else if ((this.refundType != undefined && this.refundType != 'EOI Refund') && result.unitList && result.unitList.length > 0) {
                console.log('inside eoi');
                this.customerUnitList = result.unitList;
                this.customerUnitList.forEach(item => {
                    console.log('item:', item);
                    this.customerUnitOptions.push({
                        label: item.Name,
                        value: item.Id
                    });
                    this.customerUnitMap.set(item.Id, item);
                });
                this.showUnit = true;
                this.showEOI = false;
                this.loading = false;
                this.showNoEoiFound = false;
            } else {
                console.log('inside else');
                this.showUnit = false;
                this.showEOI = false;
                this.loading = false;
                this.showEoiField = false;
                this.showNoEoiFound = true;
            }
        }).catch((error) => {
            console.log('eoi error occurred', JSON.stringify(error));
        });
    }

    handleUnitChange(event) {
        this.receiptList = []
        this.showNoReceipt = false;
        this.showReceiptField = false
        this.showEoiField = false;
        this.handleRendering('');
        this.urfSignedByBuyer = false;
        this.showBankDetails = false;
        this.isReadOnly = true;
        if (this.refundType != undefined && this.refundType != "") {
            this.selectedUnit = event.target.value;
        }
        // this.depositAmount = this.customerUnitMap.get(this.selectedUnit).Deposit_Amount__c;
        console.log('selectedUnit:', this.selectedUnit);
        if (this.selectedUnit) {
            this.selectedReceipt = {}
            this.showReceiptField = true;
            this.showEoiField = true;
            let inputs = this.template.querySelectorAll('.unitChange');
            inputs.forEach(ip => {
                ip.value = '';
            });
            this.getRelatedReceipts();
        }

    }
    refundTypeChange(event) {
        this.refundType = event.target.value;
        this.showNoReceipt = false
        this.showReceiptField = false;
        this.showEoiField = false;
        this.urfSignedByBuyer = false;
        this.isReadOnly = true;
        let inputs = this.template.querySelectorAll('.typeChange');
        inputs.forEach(ip => {
            ip.value = '';
        });
        const comboBoxes = this.template.querySelectorAll('.unitSelection');
        comboBoxes.forEach(comboBox => {
            comboBox.value = '';
        });
        this.receiptList = []
        this.receiptValueSet = []
        this.eoiOptions = []
        this.customerUnitOptions = []
        console.log('this.refundType:', this.refundType);
        this.getInitValues();
        if (this.refundType.includes('forfeitureAmount')) {

        }

    }

    get showForfeiture() {
        return this.refundType && this.refundType.toLowerCase().includes('Refund and Forfeiture'.toLowerCase());
    }
    @track count = 0

    handleSelectAll(event) {
        const isChecked = event.target.checked;
        this.receiptList = this.receiptList.map(receipt => ({
            ...receipt,
            isSelected: isChecked
        }));
        this.totalSelectedAmount();
    }
    handleReceiptSelect(event) {
        const receiptId = event.target.value;
        const isChecked = event.target.checked;

        // this.receiptList = this.receiptDetails.map(receipt => {
        //     const wrapper = this.wrapperData.find(w => w.receiptId === receipt.Id);
        //     const totalCaseUnitAmount = wrapper?.totalCaseUnitAmount || 0;
        //     const unapplied = parseFloat(receipt.Unapplied_Amount__c || 0);
        //     const allowedAmount = unapplied - totalCaseUnitAmount;

        //     let message = '';
        //     let isError = false;

        //     if (totalCaseUnitAmount >= unapplied) {
        //         message = 'You cannot request refund for this receipt as it has open fund transfer cases.';
        //         isError = true;
        //     } else if (totalCaseUnitAmount > 0 && allowedAmount > 0) {
        //         message = `This receipt has open cases. You can only request up to ${allowedAmount}.`;
        //         isError = false;
        //     }

        //     return {
        //         ...receipt,
        //         refundAmount: allowedAmount > 0 ? allowedAmount : 0,
        //         allowedAmount,
        //         isError,
        //         message,
        //         isSelected: false,
        //         disabled: false
        //     };
        // });
        this.receiptList = this.receiptList.map(receipt => {
            if (receipt?.Id === receiptId) {
                const wrapper = this.wrapperData.find(w => w.receiptId === receipt.Id);
                const totalCaseUnitAmount = wrapper?.totalCaseUnitAmount || 0;
                const unapplied = parseFloat(receipt.Unapplied_Amount__c || 0);
                const allowedAmount = unapplied - totalCaseUnitAmount;

                let message = '';
                let isError = false;
                let hasMSG = false;
                if (isChecked) {
                    if (totalCaseUnitAmount >= unapplied) {
                        message = 'You cannot request refund for this receipt as it has open fund transfer cases.';
                        isError = true;
                    } else if (totalCaseUnitAmount > 0 && allowedAmount > 0) {
                        message = `This receipt has open cases. You can only request up to ${allowedAmount}.`;
                        hasMSG = true;
                    }
                }

                return {
                    ...receipt,
                    refundAmount: allowedAmount > 0 ? allowedAmount : 0,
                    allowedAmount,
                    isError,
                    hasMSG,
                    message,
                    isSelected: isChecked,
                    disabled: !isChecked
                };
            }

            // 🛠 FIX: Return unchanged record for other receipts
            return receipt;
        });


        this.makeSubmitEnable = this.receiptList.some(r => r.isSelected);
        this.totalSelectedAmount();
    }

    handleRefundAmountChange(event) {
        const receiptId = event.target.dataset.id;
        let enteredValue = event.detail.value;
        enteredValue = enteredValue === '' || isNaN(enteredValue) ? 0 : parseFloat(enteredValue);

        const receipt = this.receiptList.find(r => r.Id === receiptId);
        if (!receipt) return;

        const wrapperItem = this.wrapperData.find(w => w.receipt?.Id === receiptId || w.receiptId === receiptId);
        const unapplied = parseFloat(receipt.Unapplied_Amount__c || 0);
        const totalCaseUnitAmount = wrapperItem?.totalCaseUnitAmount || 0;
        const allowed = unapplied - totalCaseUnitAmount;

        let errorMessage = '';

        if (totalCaseUnitAmount >= unapplied) {
            errorMessage = 'You cannot request refund for this receipt as it has open fund transfer cases.';
        } else if (enteredValue > allowed) {
            errorMessage = `This receipt has open cases. You can only request up to ${allowed}.`;
        } else if (enteredValue <= 0 || isNaN(enteredValue)) {
            errorMessage = 'Refund amount must be greater than 0.';
        }

        this.receiptList = this.receiptList.map(r => {
            if (r.Id === receiptId) {
                return {
                    ...r,
                    refundAmount: enteredValue,
                    isError: !!errorMessage,
                    message: errorMessage
                };
            }
            return r;
        });

        // Set validation message directly on the input field
        // event.target.setCustomValidity(errorMessage);
        // event.target.reportValidity();

        this.totalSelectedAmount();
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
    @track modes = []
    @track receiptIdsWithOpenCase = []
    @track wrapperData = []

    getRelatedReceipts() {
        // this.loading = true;
        this.receiptValueSet = []
        let receiptSet = [{
            label: '--None--',
            value: ''
        }];
        this.modes = []
        // this.handleDocuments(this.modes)
        try {
            getReceiptDetails({
                unitId: this.selectedUnit,
                refundType: this.refundType
            }).then((result) => {
                console.log('receiptDetails:', JSON.stringify(result));
                if (result.isSuccess === true) {
                    this.showNoReceipt = false;
                    // this.loading = false;
                    let responseData = [...result.receiptDetails, ...result.creditMemoDetails];
                    this.wrapperData = result.wrapperData;
                    console.log('responseData:', JSON.stringify(responseData));
                    console.log('result.wrapperData:', JSON.stringify(result.wrapperData));
                    console.log('wrapperData:', JSON.stringify(this.wrapperData));
                    this.receiptList = responseData.map(receipt => {
                        const wrapper = result.wrapperData.find(w => w.parentId === receipt.Id);
                        /*let isCredit;
                        if(wrapper && wrapper.receipt) {
                            isCredit = false;
                        }
                        else {
                            isCredit = true;
                        }*/
                        const totalCaseUnitAmount = wrapper?.totalCaseUnitAmount || 0;
                        //const isCredit = wrapper?.receipt ? false :true;
                        if (wrapper) {
                            console.log('wrapper>>>', wrapper);
                        }
                        const isCredit = wrapper && wrapper.receipt ? false : true;
                        const unapplied = parseFloat(receipt.Unapplied_Amount__c || 0);
                        const allowedAmount = unapplied - totalCaseUnitAmount;

                        return {
                            ...receipt,
                            recordLink: `/lightning/r/${receipt.Id}/view`,
                            refundAmount: allowedAmount > 0 ? allowedAmount : 0, // ✅ Only change refundAmount
                            //isMOP: typeof receipt.Id === 'string' && receipt.Id.toLowerCase().startsWith('a0z'), 
                            isMOP: isCredit,
                            disabled: true,
                            isSelected: false,
                            isError: false,
                            message: "",
                            isCredit: isCredit,
                            hasMSG: false
                        };
                    });

                    console.log('this.receiptList:', JSON.stringify(this.receiptList));
                    this.receiptIdsWithOpenCase = []
                    this.wrapperData?.forEach(wrap => {
                        if (wrap.receiptId) {
                            this.receiptIdsWithOpenCase.push(wrap.receiptId);
                        }
                    })
                    // this.receiptIdsWithOpenCases
                    this.receiptValueSet = receiptSet
                    if (this.receiptValueSet.length > 0) {
                        this.showReceiptField = true;
                        this.showEoiField = true;
                        this.showNoReceipt = false;
                        if (this.refundType == 'Token and DP Refund') {
                            this.urfSignedByBuyer = this.customerUnitMap.get(this.selectedUnit).Sales_Booking__r.URF_Signed_By_Buyer__c;
                            this.showEoiField = this.urfSignedByBuyer == true ? false : true;
                        } else {
                            this.showEoiField = true;
                            this.urfSignedByBuyer = false;
                        }
                    } else {
                        this.showReceiptField = false;
                        this.showNoReceipt = true;
                        this.showEoiField = false;
                    }
                } else {
                    // this.loading = false;
                    this.showEoiField = false;
                    this.showReceiptField = false;
                    this.showNoReceipt = true;
                }
            }).catch(error => {
                console.log('receipt error occurred', JSON.stringify(error));
            });
        } catch (error) {
            console.log('error occurred', JSON.stringify(error));
        }
    }
    @track docNames = []
    @track totalRefundAmount = 0;
    totalSelectedAmount() {
        let total = 0;
        this.receiptList.forEach(receipt => {
            if (receipt.isSelected && receipt.refundAmount) {
                total += parseFloat(receipt.refundAmount);
            }
        });
        console.log('totalSelectedAmount:', total);
        this.totalRefundAmount = total;
    }

    handleReceiptChange(event) {
        // this.refundType = 'Token and DP Refund';
        this.selectedReceiptId = event.target.value;
        this.makeSubmitEnable = true;
        this.isReadOnly = true;
        // this.docNames = ['Customer Request form for refund', 'Others', 'ID Proof With Sign', 'Customer POA']
        if (this.selectedReceiptId == "") {
            this.depositAmount = "";
            this.refundAmount = 0
            this.modeOfPaymentValue = "";
            this.showBankDetails = false;
            this.handleRendering('');
            this.documentList = this.unfilteredDocs.filter(doc => {
                if (doc.docName == 'Customer POA') {
                    return { ...doc, required: this.isCustomerPOA };
                }
                if (['Customer Request form for refund', 'Others', 'ID Proof With Sign', 'Customer POA'].includes(doc.docName)) {
                    return true;
                }
            })
            // this.documentList = [];

        } else {
            const inputFields = this.template.querySelectorAll('.resetValue');
            inputFields.forEach(input => {
                input.value = 0;
            });
            this.showReceiptField = true;
            this.refundAmount = 0
            this.receiptList.forEach(itr => {
                if (itr.Id == this.selectedReceiptId) {
                    // this.mapBankDetails(itr);
                    this.selectedReceipt = itr;
                    this.depositAmount = itr?.Unapplied_Amount__c;
                    this.modeOfPaymentValue = (itr.Mode_of_Payment__c != undefined || itr.Mode_of_Payment__c != Null) ? itr.Mode_of_Payment__c : ''
                    // this.handleRendering(itr.Mode_of_Payment__c);
                    // this.showBankDetails = this.modeOfPaymentValue == 'Bank Transfer';
                    this.docNames = []
                    console.log('this.selectedReceipt===>', JSON.stringify(this.selectedReceipt));
                    console.log('this.modeOfPaymentValue===>', JSON.stringify(this.modeOfPaymentValue));

                    // Filter the documents based on modeOfPaymentValue
                    // this.documentList = this.unfilteredDocs.filter(doc => {
                    //     if (doc.docName === 'Customer POA') {
                    //         return { ...doc, required: this.isCustomerPOA };
                    //     }
                    //     if (['Customer Request form for refund', 'Others', 'ID Proof With Sign', 'Customer POA'].includes(doc.docName)) {
                    //         return true;
                    //     }

                    //     // if (doc.docName == 'Customer POA') {
                    //     //     this.poaObj = doc;
                    //     // }

                    //     switch (this.modeOfPaymentValue) {
                    //         // case 'Cash':
                    //         //     // this.docNames.push('Proof Of Payment');
                    //         //     return doc.docName === 'Proof Of Payment';
                    //         case 'Cheque':
                    //             // this.docNames.push('Cheque Copy', 'POS Slip copy')
                    //             return ['Cheque Copy', 'POS Slip copy'].includes(doc.docName);
                    //         case 'Credit Card':
                    //             // this.docNames.push('Credit card copy(Front side)')
                    //             return doc.docName === 'Credit card copy(Front side)';
                    //         case 'Bank Transfer':
                    //             return false; // No additional docs for Bank Transfer
                    //         case 'Wire Transfer':
                    //             return false;
                    //         case 'Direct Deposit':
                    //             return false;
                    //         default:
                    //             return false; // Unexpected mode, only keep default 3
                    //     }


                    // });

                    // console.log('Filtered documentList===>', JSON.stringify(this.documentList));
                }
            });
        }
    }
    @track selectedBank = '';
    @track selectedBankID = '';
    @track selectedBranch = '';
    @track selectedBranchID = '';
    // mapBankDetails(itr) {
    //     this.selectedBank = itr.Bank_Name__c ? itr.Bank_Name__c : '';
    //     this.selectedBranch = itr.Bank_Branch__c ? itr.Bank_Branch__c : '';
    //     let bankRecord = this.BanksData.filter(item => item.BankName__c == this.selectedBank && item.Name == this.selectedBranch).map(item => item);
    //     this.bankDetails["bankName"] = bankRecord.length > 0 ? bankRecord[0].BankName__c : '';
    //     this.bankDetails["bankBranch"] = bankRecord.length > 0 ? bankRecord[0].Name : '';
    //     this.bankDetails["FusionBanknameID__c"] = bankRecord.length > 0 ? bankRecord[0].FusionBanknameID__c : '';
    //     this.bankDetails["FusionBranchID__c"] = bankRecord.length > 0 ? bankRecord[0].FusionBranchID__c : '';
    //     // this.selectedBankID = bankRecord.length > 0 ? bankRecord[0].Id : '';
    //     // this.selectedBranchID = bankRecord.length > 0 ? bankRecord[0].Id : '';
    // }

    handleRendering(mode) {
        this.showSpinner();
        this.cashFields = false;
        this.showBankDetails = false;
        this.isOthersMode = false; //Added by Namira
        this.showChequeDetails = false;
        this.showTrxnDetails = false;
        if (mode != undefined) {
            if (mode == 'Cash') {
                this.cashFields = true;
            } else if (mode == 'Cheque') {
                this.showChequeDetails = true;
            } else if (mode == 'Credit Card') {
                this.showTrxnDetails = true;
            } else if (mode == 'Bank Transfer') {
                this.showBankDetails = true;
            } else if (mode == 'Wire Transfer') {
                this.showTrxnDetails = true;
            } else if (mode == 'Direct Deposit') {
                this.showTrxnDetails = true;
            }
            this.hideSpinner();
        }
        console.log('this.showBankDetails ===>', this.showBankDetails)
    }
    @track comments = ''
    handleComments(event) {
        this.comments = event.target.value;
    }
    handleDocuments(mode) {
        console.log('this.isCustomerPOA===>' + this.isCustomerPOA)
        this.documentList = this.unfilteredDocs.filter(doc => {
            console.log('doc.docName===>' + doc.docName)
            if (doc.docName == 'Customer POA') {
                console.log('doc.required' + this.isCustomerPOA)
                return { ...doc, required: this.isCustomerPOA };

            }
            if (['Customer Request form for refund', 'Others', 'ID Proof With Sign'].includes(doc.docName)) {
                return true;
            }

            // if (doc.docName == 'Customer POA') {
            //     this.poaObj = doc;
            // }

            switch (mode) {
                // case 'Cash':
                //     // this.docNames.push('Proof Of Payment');
                //     return doc.docName === 'Proof Of Payment';
                case 'Cheque':
                    // this.docNames.push('Cheque Copy', 'POS Slip copy')
                    return ['Cheque Copy', 'POS Slip copy'].includes(doc.docName);
                case 'Credit Card':
                    // this.docNames.push('Credit card copy(Front side)')
                    return doc.docName === 'Credit card copy(Front side)';
                case 'Bank Transfer':
                    return false; // No additional docs for Bank Transfer
                case 'Wire Transfer':
                    return false;
                case 'Direct Deposit':
                    return false;
                default:
                    return false; // Unexpected mode, only keep default 3
            }
        });
        this.documentList = this.documentList.map(doc => {
            if (doc.docName === 'Customer POA') {
                return { ...doc, required: this.isCustomerPOA };
            }
            return doc;
        });


        console.log('Filtered documentList===>', JSON.stringify(this.documentList));
    }


    handleRefundAmount(event) {
        this.refundAmount = event.target.value;
    }
    handleForfeitureAmount(event) {
        this.forfeitureAmount = event.target.value;
    }

    @track unfilteredDocs = []
    handleBankDetails(event) {
        let propName = event.target.dataset.propName;
        let inputValue = event.target.value;
        let fieldName = event.target.name;
        if (event.target.label === 'Bank Account Number') {
            if (/^\d*$/.test(inputValue)) {
                this.bankDetails[propName] = inputValue;
                event.target.setCustomValidity('');
            } else {
                event.target.setCustomValidity('Only numbers are allowed.');
            }
            event.target.reportValidity();
        }
        if (propName == "refundModeOfPayment" || fieldName == "preferredModeOfPayment") {
            this.bankDetails["Refund_Mode_Of_Payment__c"] = inputValue;
            this.showBankDetails = (inputValue == 'Bank Transfer' || inputValue == 'Others') ? true : false; //Added by Namira
            this.isOthersMode = inputValue == 'Others' ? true : false; //Added by Namira
            this.handleDocuments(inputValue);
        }
        if (propName == "bankName") {
            this.selectedBankID = inputValue;
            const selectedBank = this.BanksData.find(item => item.Id == inputValue);
            console.log('selectedBank:', JSON.stringify(selectedBank));
            if (selectedBank) {
                this.bankDetails["FusionBanknameID__c"] = selectedBank.FusionBanknameID__c;
                this.bankDetails["Bank_Name__c"] = selectedBank.BankName__c;
            } else { //Added by Namira
                this.bankDetails["Bank_Name__c"] = inputValue;
                this.bankDetails["FusionBanknameID__c"] = null;
            } ///Added by Namira till here
            this.bankBranchOptions = this.BanksData.filter(item => item.BankName__c == this.bankDetails["Bank_Name__c"]).map(item => {
                return { label: item.Name, value: item.Id };
            })
        }
        if (propName == "bankBranch") {
            this.selectedBranchID = inputValue;
            const selectedBank = this.BanksData.find(item => item.Id == inputValue);
            if (selectedBank) {
                this.bankDetails["FusionBranchID__c"] = selectedBank.FusionBranchID__c;
                this.bankDetails["Bank_Branch__c"] = selectedBank.Name;
            } else { //Added by Namira
                this.bankDetails["Bank_Branch__c"] = inputValue;
                this.bankDetails["FusionBranchID__c"] = null;
            } //Added by Namira till here
        }
        else {
            if (propName != undefined) {
                this.bankDetails[propName] = inputValue;
            }
        }

        console.log('propName:', propName);
        console.log('Value:', inputValue);
        console.log('bankDetails:', JSON.stringify(this.bankDetails));
    }


    validateEOIFormFields() {
        const isInputsCorrect = [...this.template.querySelectorAll('lightning-input')]
            .reduce((validSoFar, inputField) => {
                inputField.reportValidity();
                return validSoFar && inputField.checkValidity();
            }, true);
        console.log(isInputsCorrect);
        return isInputsCorrect;
    }
    isCustomerPOAHandler(event) {
        debugger;
        this.isCustomerPOA = event.detail.checked;
        this.onsubmitCaseStatus = this.isCustomerPOA ? 'Pending For POA Validation' : 'Pending for CRM Validation';
        this.documentList = this.documentList.map(doc => {
            if (doc.docName === 'Customer POA') {
                return { ...doc, required: this.isCustomerPOA };
            }
            return doc;
        });
        // if(event.detail.checked){
        //     if(this.selectedReceipt == ""){
        //         this.docNames = ['Customer POA']
        //     } else {
        //         // this.docNames.push('Customer POA');
        //     }            
        //     this.documentList = this.unfilteredDocs.filter(doc => {
        //         if (this.docNames.includes(doc.docName)) {
        //             return true;
        //         }
        //     })
        //     // this.poaObj["required"] = event.detail.checked
        //     // const obj = this.poaObj
        //     // // this.documentList.push(this.poaObj)
        //     // this.documentList = this.documentList.map(doc => {
        //     //         return { ...doc, obj};
        //     // });
        // } else {
        //     this.documentList = this.documentList.filter(doc => {
        //             return doc.docName != 'Customer POA';
        //     })
        // }

        console.log('poa Handler)', JSON.stringify(this.documentList));
    }

    submitEOI(event) {

        if (!this.makeSubmitEnable) return;
        if (!this.validateEOIFormFields()) return;
        let refundMOP = this.bankDetails["Refund_Mode_Of_Payment__c"]
        if (refundMOP == undefined || refundMOP == null || refundMOP == "") {
            this.showErrorMessage(
                'Please select a preferred mode of payment.'
            );
            return;
        }
        if (!this.makeSubmitEnable) {
            this.showErrorMessage(
                'Please select a receipt to proceed'
            );
            return;
        }
        else {
            const missingDocs = this.documentList.filter(
                (doc) => doc.required && !doc.uploaded
            );

            if (missingDocs.length > 0) {
                // Show toast with missing document names
                this.showErrorMessage(
                    `Please upload the following required documents: ${missingDocs
                        .map((doc) => doc.docName)
                        .join(', ')}`
                );
            } else {
                this.showSpinner();
                const hasValidationError = this.wrapperData.some(wrap => {
                    const isSelected = this.receiptList.find(r => r.Id === wrap.receipt?.Id)?.isSelected;
                    return isSelected && wrap.isError;
                });

                if (hasValidationError) {
                    this.showErrorMessage('Please correct the validation errors in the selected receipts before submitting.');
                    this.hideSpinner();
                    // this.disableSubmit = false;
                    return;
                }
                let selectedReceipts = this.receiptList
                    .filter(obj => obj.isSelected)
                    .map(obj => {
                        //const isReceipt = typeof obj.Id === 'string' && obj.Id.toLowerCase().startsWith('a0z');
                        return {
                            // ...(isReceipt ? { Id: obj.Id } : { CreditMemoId: obj.Id }),
                            ...(obj.isCredit ? { CreditMemoId: obj.Id } : { Id: obj.Id }),
                            Name: obj.Name,
                            Customer_Unit__c: obj?.Customer_Unit__c ?? '',
                            Sales_Booking__c: obj?.Sales_Booking__c ?? '',
                            Applied_Amount_Number__c: obj.Applied_Amount_Number__c,
                            Receipt_Amount_Number__c: obj.Receipt_Amount_Number__c,
                            Credit_Amount_Number__c: obj.Credit_Amount_Number__c,
                            Receipt_Date__c: obj.Receipt_Date__c,
                            Unapplied_Amount__c: obj.Unapplied_Amount__c,
                            refundAmount: obj.refundAmount
                        };
                    });

                let selectedReceiptsJSON = JSON.stringify(selectedReceipts);
                const recordInsertInput = {
                    AccountId: this.accountId,
                    Origin: "Salesforce",
                    Status: this.onsubmitCaseStatus,
                    Subject: 'Request For Refund',
                    RecordTypeId: this.getCaseRecordTypeId("Refund"),
                    Refund_Type__c: this.refundType,
                    Refund_Amount__c: this.totalRefundAmount,
                    Forfeiture_Amount__c: this.showForfeiture ? this.forfeitureAmount : 0,
                    Bank_Name__c: this.bankDetails["Bank_Name__c"],
                    Bank_Account_Name__c: this.bankDetails[this.bankProps.bankAccountName],
                    Bank_Account_Number__c: this.bankDetails[this.bankProps.bankAccountNo],
                    Account_IBAN__c: this.bankDetails[this.bankProps.accIBAN],
                    Swift_Code__c: this.bankDetails[this.bankProps.swiftCode],
                    Bank_Branch__c: this.bankDetails["Bank_Branch__c"],
                    // Cheque_Type__c: this.bankDetails[this.bankProps.chequeType],
                    // Cheque_Number__c: this.bankDetails[this.bankProps.chequeNumber],
                    FusionBranchID__c: this.bankDetails["FusionBranchID__c"],
                    FusionBanknameID__c: this.bankDetails["FusionBanknameID__c"],
                    // Transaction_Number__c: this.bankDetails[this.bankProps.transactionNumber],
                    JSON_Data__c: selectedReceiptsJSON,
                    Comments__c: this.comments
                }
                // Add conditional fields
                if (this.refundType !== undefined && this.refundType === 'EOI Refund') {
                    recordInsertInput.EOI__c = this.selectedUnit;
                } else if (this.refundType !== undefined && this.refundType !== 'EOI Refund') {
                    recordInsertInput.Existing_Customer_Unit__c = this.selectedUnit;
                }
                if (this.selectedUnit !== undefined && this.selectedUnit != null && this.selectedUnit != "" && this.customerUnitMap.has(this.selectedUnit) &&
                    this.customerUnitMap.get(this.selectedUnit).Sales_Booking__c != null) {
                    recordInsertInput.Sales_Booking__c = this.customerUnitMap.get(this.selectedUnit).Sales_Booking__c;
                }
                if (this.modeOfPaymentValue == 'Cheque') {
                    const date = new Date(this.bankDetails[this.bankProps.chequeDate]);
                    if (!isNaN(date.getTime())) {
                        recordInsertInput.Cheque_Date__c = date.toISOString().split('T')[0];
                    }
                }
                let refundMOP = this.bankDetails["Refund_Mode_Of_Payment__c"]
                if (refundMOP !== undefined && refundMOP != null && refundMOP != "") {
                    recordInsertInput.Refund_Mode_Of_Payment__c = refundMOP;
                    recordInsertInput.Mode_of_payment__c = refundMOP
                }
                // if (this.modeOfPaymentValue !== undefined && this.modeOfPaymentValue != null && this.modeOfPaymentValue != "") {
                //     recordInsertInput.Mode_of_payment__c = this.modeOfPaymentValue
                // }

                console.log(recordInsertInput);
                createRefundCase({ caseRecord: recordInsertInput })
                    .then(caseresult => {
                        let caseId = caseresult;

                        let cvids = [];
                        const isValid = true;
                        this.mapSafeToSubmit.forEach((rec) => {
                            if (isValid) {
                                if (rec.cvId && !cvids.includes(rec.cvId))
                                    cvids.push(rec.cvId);
                                if (!rec.safe) {
                                    isValid = false;
                                }
                            }
                        });

                        this.showSuccessMessage('Case Record Created successfully.');

                        if (cvids && cvids.length) {
                            associateCaseNContentVersions({ caseId: caseresult, documents: cvids })
                                .then(result => {
                                    this.hideSpinner();
                                    console.log("associateCaseNContentVersions result ==>", result);
                                    this.navigateToRecordPage(caseId, 'Case');
                                })
                                .catch(error => {
                                    console.log("associateCaseNContentVersions error ==>", error);
                                    this.hideSpinner();
                                })
                            // .then(result => {
                            //     this.hideSpinner();
                            //     if(result.status && result.status === 'success'){
                            //         this.showSuccessMessage(result.payload);
                            //         this.navigateToRecordPage(caseId, 'Case');
                            //     }else
                            //         this.showErrorMessage(result.payload);

                            // })
                            // .catch(error => {
                            //     this.hideSpinner();
                            //     this.showErrorMessage(error.body.message);
                            // });
                        } else {
                            this.hideSpinner();
                            this.navigateToRecordPage(caseId, 'Case');
                        }
                    })
                    .catch(error => {
                        this.hideSpinner();
                        this.showErrorMessage(error);
                    });
            }
        }
    }

    showSuccessMessage(message) {
        const event = new ShowToastEvent({
            title: 'Success',
            message: message,
            variant: 'success',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }
    showErrorMessage(message) {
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

    handleAddToMap(event) {
        let cdId = event.detail.cdId;
        let datanew = JSON.parse(JSON.stringify(event.detail));
        console.log("datanew ==>", JSON.stringify(datanew));
        this.mapSafeToSubmit.set(cdId, datanew);
        console.log("mapSafeToSubmit ==>", this.mapSafeToSubmit);
    }

    handleUpdateToMap(event) {
        let olddata = this.mapSafeToSubmit.get(event.detail.cdId);
        let newdata = event.detail;
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.mapSafeToSubmit.set(event.detail.cdId, newdata);
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if (obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.documentList = uploadDocComp.getStatus().docList;
        console.log("documentList ==>", JSON.stringify(this.documentList));
    }

    addToDeleteList(event) {
        console.log('check delete event ', JSON.stringify(event.detail));
        this.setDlt.add(event.detail.Id);
        console.log('added for deltion ', JSON.stringify(this.setDlt));
        this.setDlt.forEach((id) => {
            console.log('check Id action >> ', id);
        });
    }

    handleSubmit() {
        console.log('refundAmount:', this.refundAmount);
        console.log('bankDetails:', this.bankDetails);
        console.log('selectedUnit:', this.selectedUnit);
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

    showSpinner(event) {
        this.loading = true;
    }
    hideSpinner(event) {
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