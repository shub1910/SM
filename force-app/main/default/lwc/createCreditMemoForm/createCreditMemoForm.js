import { LightningElement, track, wire, api } from 'lwc';
import getTransactionTypes from '@salesforce/apex/CreditMemoController.getTransactionTypes';
import getTransactionTypeDetails from '@salesforce/apex/CreditMemoController.getTransactionTypeDetails';
// import getCustomerUnits from '@salesforce/apex/CreditMemoController.getCustomerUnits';
import getCustomerUnitsData from '@salesforce/apex/CreditMemoController.getCustomerUnitsData';
import createCreditMemo from '@salesforce/apex/CreditMemoController.createCreditMemo';
import getCustomerUnit from '@salesforce/apex/CreditMemoController.getCustomerUnit';
import FINANCIAL_MSG from '@salesforce/label/c.Financial_Transaction_Restriction_Msg';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
// import checkIfCurrentPeriod from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.checkIfCurrentPeriod';

export default class NewCreditMemo extends NavigationMixin(LightningElement) {
    @track transactionTypeOptions = [];
    @track selectedTransactionType;
    @track creditMemoName = '';
    @track vatCode = '';
    @track creditAmount = '';
    @track creditMemoAmount = 0;
    @track selectedCurrency = '';
    // @track currencyOptions = [
    //     { label: '--None--', value: '' },
    //     { label: 'AED', value: 'AED' },
    //     { label: 'GBP', value: 'GBP' },
    //     { label: 'SAR', value: 'SAR' },
    //     { label: 'OMR', value: 'OMR' },
    //     { label: 'EUR', value: 'EUR' }

    // ];
    @track customerUnit = '';
    @track vat = 0;
    @track creditMemoDate = this.billingDate;
    @track memoDescription = '';
    @track glDate = this.billingDate;
    @track creditMemoId = '';
    @track customerUnitOptions = [];
    @api selectedCustomerUnit = '';
    @track salesBookingName = '';
    @track transactionTypeDisabled = true;
    showSpinner = false;

    get isVatDisabled() {
        return this.CreditMemoType !== 'Property Price Adjustment';
    }

    @track strRecordId;
    @track financialErrorMsg = FINANCIAL_MSG;
    ouValue;
    showClosedError = false;
    disableSaveButton = false;
    @track showFinancialError = false;
    displayInfoForInventory = {
        primaryField: "Name",
        additionalFields: ["Sales_Booking__r.Name", "Account__r.Name"],
    };

    matchingInfo = {
        primaryField: { fieldPath: "Name" },
        additionalFields: [{ fieldPath: "Sales_Booking__r.Name" }]
    };

    // @wire(getCustomerUnits)
    // wiredCustomerUnits({ error, data }) {
    //     if (data) {
    //         this.customerUnitOptions = data.map(unit => {
    //             return {
    //                 label: `${unit.Name} - (${unit.SalesBookingName})`,
    //                 value: unit.Id,
    //                 salesBookingName: unit.SalesBookingName,
    //                 opId: unit.ouId
    //             };
    //         });
    //         this.getIdFromUrl();
    //     } else if (error) {
    //         console.error('Error fetching customer units', error);
    //     }
    // }

    connectedCallback() {
        this.getIdFromUrl();
    }

    checkIfPeriodIsOpen(currentDate, opId) {
        checkIfCurrentPeriod({ curDate: currentDate, ouId: opId }).then(result => {
            if (result == false) {
                this.showClosedError = true;
                this.disableSaveButton = true;
            } else {
                this.showClosedError = false;
                this.disableSaveButton = false;
            }
            console.log('this.showClosedError ==> ', JSON.stringify(this.showClosedError));
        }).catch(error => {
            console.log('currentPeriod Error ==> ', JSON.stringify(error));
        })
    }

    get billingDate() {
        let today = new Date();
        let y = today.getFullYear();
        let d = String(today.getDate()).padStart(2, '0');
        let m = String(today.getMonth() + 1).padStart(2, '0');

        return y + '-' + m + '-' + d;
    }

    getIdFromUrl() {
        const param = 'strRecordId';
        this.strRecordId = this.getUrlParamValue(window.location.href, param);
        console.log('strRecordId ' + this.strRecordId);
        if (this.strRecordId) {
            this.selectedCustomerUnit = this.strRecordId;
            this.fetchRelatedData(this.strRecordId);
            console.log('ouValue ', this.ouValue);
            if (this.glDate && this.ouValue) {
                this.checkIfPeriodIsOpen(this.glDate, this.ouValue);
            }
        }
    }

    getUrlParamValue(url, key) {
        return new URL(url).searchParams.get(key);
    }

    /*@wire(getTransactionTypes)
    wiredTransactionTypes({ error, data }) {
        if (data) {
            this.transactionTypeOptions = data.map(type => {
                return { label: type.Name, value: type.Id };
            });
        } else if (error) {
            console.error('Error fetching transaction types', error);
        }
    }*/
    stepDecimal = "0.001";
    @track CreditMemoType=''
    handleTransactionTypeChange(event) {
        this.selectedTransactionType = event.detail.value;
        console.log('event.detail===>',JSON.stringify(event.detail));
        if (this.selectedTransactionType) {
            getTransactionTypeDetails({ transactionTypeId: this.selectedTransactionType })
                .then(data => {
                    this.vatCode = data?.VAT_Code__c;
                    this.vat = data?.VAT_Rate__c;
                    this.selectedCurrency = data?.Project__r?.Project_Currency__c;
                    // if (this.selectedCurrency.includes('OMR')) {
                    //     this.stepDecimal = "0.001";
                    // } else {
                    //     this.stepDecimal = "0.01";
                    // }
                    this.TransactionType = data?.AR_Transaction_Type_Name__c;
                    this.CreditMemoType = data?.SF_Transaction_Type_Name__c;
                })
                .catch(error => {
                    console.error('Error fetching transaction type details', error);
                });
        } else {
            this.vatCode = '';
            this.vat = '';
        }

    }

    handleInputChange(event) {
        const field = event.target.name;

        if (field === 'creditMemoName') {
            this.creditMemoName = event.target.value;
        } else if (field === 'vatCode') {
            this.vatCode = event.target.value;
        } else if (field === 'creditAmount') {
            this.creditAmount = event.target.value;
        } else if (field === 'currency') {
            this.selectedCurrency = event.target.value;
        } /*else if (field === 'customerUnit') {
            this.selectedCustomerUnit = event.target.value;
        }*/ else if (field === 'vat') {
            this.vat = event.target.value;
        } else if (field === 'creditMemoDate') {
            this.creditMemoDate = event.target.value;
        } else if (field === 'memoDescription') {
            this.memoDescription = event.target.value;
        } else if (field === 'glDate') {
            this.glDate = event.target.value;
            if (this.glDate && this.ouValue) {
                this.checkIfPeriodIsOpen(this.glDate, this.ouValue);
            }
        }
    }

    validateCreditFields() {
        const isInputsCorrect = [...this.template.querySelectorAll('.validate')]
            .reduce((validSoFar, inputField) => {
                inputField.reportValidity();
                return validSoFar && inputField.checkValidity();
            }, true);
        console.log(isInputsCorrect);
        return isInputsCorrect;
    }

    handleSave() {
        if (!this.validateCreditFields()) return;

        let isValid = false;
        // check required fields
        if (!this.selectedCustomerUnit) {
            isValid = false;
        } else {
            isValid = true;
        }

        if (!isValid) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Required fields missing',
                    variant: 'error'
                })
            );
        }

        if (isValid) {
            this.showSpinner = true;
            const creditMemo = {
                Name: this.creditMemoName,
                VAT_Code__c: this.vatCode,
                Project_Currency__c: this.selectedCurrency,
                Credit_Amount_Number__c: this.creditAmount,
                Currency__c: this.selectedCurrency,
                Customer_Unit__c: this.selectedCustomerUnit,
                VAT__c: this.vat,
                Sales_Booking__c: this.salesBookingId,
                Credit_Memo_Date__c: this.creditMemoDate,
                Memo_Description__c: this.memoDescription,
                GL_Date__c: this.glDate,
                Transaction_Type1__c: this.TransactionType,
                Credit_Memo_Type__c: this.CreditMemoType,
                Transaction_Type__c: this.selectedTransactionType
            };

            console.log('data++++', JSON.stringify(creditMemo));
            createCreditMemo({ creditMemoStr: JSON.stringify(creditMemo) })
                .then(result => {
                    this.showSpinner = false;
                    this.creditMemoId = result;
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Success',
                            message: 'Credit Memo created successfully',
                            variant: 'success'
                        })
                    );
                    this[NavigationMixin.Navigate]({
                        type: 'standard__recordPage',
                        attributes: {
                            recordId: this.creditMemoId,
                            actionName: 'view'
                        }
                    });
                })
                .catch(error => {
                    this.showSpinner = false;
                    this.dispatchEvent(
                        new ShowToastEvent({
                            title: 'Error creating Credit Memo',
                            message: error.body.message,
                            variant: 'error'
                        })
                    );
                });
        }
    }

    @track transactionTypesData = [];
    fetchTransactionTypeRecs() {
        this.transactionTypesData = [];
        getTransactionTypes({ customerUnitId: this.selectedCustomerUnit })
            .then(data => {
                this.transactionTypesData = data;
                this.transactionTypeOptions = data.map(type => {
                    return { label: type.SF_Transaction_Type_Name__c, value: type.Id };
                });
            })
            .catch(error => {
                console.error('Error fetching transaction type details', error);
            });
    }

    handleCustomerUnit(event) {
        console.log('event.detail>>' + event);
        console.log('event.detail>>' + event.detail.recordId);
        this.selectedCustomerUnit = event.detail.recordId;
        this.showFinancialError = false;
        this.disableSaveButton = false;
          if (this.selectedCustomerUnit) {
            getCustomerUnit({ cuId: this.selectedCustomerUnit })
                .then(result => {
                    if (result.Block_Financial_Transactions__c === true) {
                        this.showFinancialError = true;
                        this.disableSaveButton = true;

                        // Show error visually
                        this.ShowToastEvent('Error', this.financialErrorMsg, 'error');
                    } else {
                        this.showFinancialError = false;
                        this.disableSaveButton = false;
                    }
                })
                .catch(error => {
                    console.error('Error fetching CU:', error);
                });
        }




        console.log('selectedCustomerUnit>>' + this.selectedCustomerUnit);
        this.fetchRelatedData(this.selectedCustomerUnit);
        // if(this.glDate && this.ouValue){
        //     this.checkIfPeriodIsOpen(this.glDate, this.ouValue);
        // }
    }
    @track uniDetails = []
    @track unitName = ''
    @track salesBookingId = '';

    fetchRelatedData(id) {
        console.log(id);
        // const selectedUnit = this.customerUnitOptions.find((unit1) => unit1.value === this.selectedCustomerUnit);
        // console.log('1selectedUnit==>' + selectedUnit);
        if (id) {
            getCustomerUnitsData({ unitId: id })
                .then(result => {
                    this.uniDetails = result
                    if (this.uniDetails) {
                        this.salesBookingName = result?.Sales_Booking__r?.Name;
                        this.ouValue = result?.Project__r?.Operating_Unit__c ? result?.Project__r?.Operating_Unit__c : '';
                        this.salesBookingId = result.Sales_Booking__c ? result.Sales_Booking__c : '';
                        this.unitName = result?.Name;
                        this.fetchTransactionTypeRecs();
                        this.transactionTypeDisabled = false;
                    } else {
                        this.salesBookingName = '';
                        this.ouValue = '';
                        this.salesBookingId = '';
                        this.unitName = '';
                        this.transactionTypeDisabled = true;
                        this.transactionTypeOptions = [];
                    }
                }).catch(error => {
                    console.log('error===>', JSON.stringify(error));
                })
        } else {
            this.salesBookingName = '';
            this.ouValue = '';
            this.salesBookingId = '';
            this.unitName = '';
            this.transactionTypeDisabled = true;
            this.transactionTypeOptions = [];
        }
    }

    // fetchRelatedData() {
    //     console.log(this.selectedCustomerUnit);
    //     console.log('customerUnitOptions==>' + JSON.stringify(this.customerUnitOptions));
    //     const selectedUnit = this.customerUnitOptions.find((unit1) => unit1.value === this.selectedCustomerUnit);
    //     console.log('1selectedUnit==>' + selectedUnit);


    //     if (selectedUnit) {
    //         console.log('2selectedUnit==>' + JSON.stringify(selectedUnit));
    //         this.salesBookingName = selectedUnit.salesBookingName;
    //         this.ouValue = selectedUnit.opId;
    //         //    this.fetchTransactionTypeRecs();
    //         this.transactionTypeDisabled = false;
    //     } else {
    //         this.salesBookingName = '';
    //         this.transactionTypeDisabled = true;
    //         this.transactionTypeOptions = [];
    //     }


    // }

    handleCancel() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Credit_Memo__c',
                actionName: 'list'
            },
            state: {
                filterName: 'Recent'
            }
        });
    }
}