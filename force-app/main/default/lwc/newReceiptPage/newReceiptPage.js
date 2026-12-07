import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { NavigationMixin } from 'lightning/navigation';
import createReceipt from '@salesforce/apex/NewReceiptPageController.createReceipt';
import RECEIPT_OBJECT from '@salesforce/schema/Receipt__c';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import CUSTOMER_BANK_NAME_FIELD from '@salesforce/schema/Receipt__c.Customer_Bank_Name__c';
import getReceiptMethod from '@salesforce/apex/NewReceiptPageController.getReceiptMethod';
import getReceiptMethodNew from '@salesforce/apex/NewReceiptPageController.getReceiptMethodNew';
import getReceiptMethodByUnitId from '@salesforce/apex/NewReceiptPageController.getReceiptMethodByUnitId';
import getReceiptMethodForOperatingUnit from '@salesforce/apex/NewReceiptPageController.getReceiptMethodForOperatingUnit';
import getReceiptMethodByCustomerUnit from '@salesforce/apex/NewReceiptPageController.getReceiptMethodByCustomerUnit';
import customerUnitDetails from '@salesforce/apex/NewReceiptPageController.getCustomerUnitDetails';
import getBankMaster from '@salesforce/apex/NewReceiptPageController.getBankMaster';
import getPrimaryBuyerNameByUnitId from '@salesforce/apex/NewReceiptPageController.getPrimaryBuyerNameByUnitId';
import selectedCustomerUnitRecordDetails from '@salesforce/apex/NewReceiptPageController.getSalesBookingDetails';
import getReceiptCategory from '@salesforce/apex/NewReceiptPageController.getReceiptCategory';
import getCustomerUnitById from '@salesforce/apex/NewReceiptPageController.getCustomerUnitById';
import getPaymentPurpose from '@salesforce/apex/NewReceiptPageController.getPaymentPurpose';
import getReceiptMethodName from '@salesforce/apex/NewReceiptPageController.getReceiptMethodName';
import getReceiptMethodName2 from '@salesforce/apex/NewReceiptPageController.getReceiptMethodName2';
import getCustomerUnitDetails from '@salesforce/apex/NewReceiptPageController.getCustomerUnitDetails';
import ValidateGLDate from '@salesforce/apex/NewReceiptPageController.ValidateGLDate';
import getPaymentPlanDetailsByCustomerUnitId from '@salesforce/apex/NewReceiptPageController.getPaymentPlanDetailsByCustomerUnitId';
// import createPDCRecords from '@salesforce/apex/NewReceiptPageController.createPDCRecords';
import getUnitName from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.getUnitName';
import getInitValuesFomCase from '@salesforce/apex/NewReceiptPageController.getInitValuesFomCase';
import getCustomerUnit from '@salesforce/apex/NewReceiptPageController.getCustomerUnit';
import FINANCIAL_MSG from '@salesforce/label/c.Financial_Transaction_Restriction_Msg';
import getSalesBookingDetail from '@salesforce/apex/NewReceiptPageController.getSalesBookingDetail';
import High_Risk_Customer_Warning from '@salesforce/label/c.High_Risk_Customer_Warning';
import getComplianceWarnings from '@salesforce/apex/CrmCreatePopSrController.getComplianceWarnings';
import getServiceChargePercent from '@salesforce/apex/NewReceiptPageController.getServiceChargePercent';// Added by Vikas
import getMetadataFieldValues from '@salesforce/apex/NewReceiptPageController.getMetadataValue';


export default class NewReceiptPage extends NavigationMixin(LightningElement) {
    @api recordId;
    @api fieldString;
    accountSyncDate = null;
    unIdentifiedValue = false;
    NOTUnidentified = true;
    newReceiptId;
    bookingId = '';
    caseId = '';
    showChequeFields = false;
    showBankTransferFields = false;
    showCreditCardFields = false;
    showCreditDetails = false;
    showEPortalDetails = false;
    customerUnitList = [];
    @track cuVal = '';
    modeOfPayment = '';
    disableOracleSync = true;
    oracleSyncValue = 'Manual';
    opValue = '';
    eoiValue = '';
    LeadValue = '';
    LeadId;
    projectValue = '';
    disableSalesBookingInput = true;
    bankMasterList = [{ label: '--None--', value: '' }];
    receiptMethodValue = '';
    receiptMethodName = '';
    bankMasterId = '';
    paymentPurposeList = [{ label: '--None--', value: '' }];
    paymentPurposeValue = '';
    paymentPurposeName = '';
    depositorName = '';
    recCurrency = 'AED';
    paymentPurposeExist = false;
    disableReceiptCategoryAndCustomerUnitInput = false;
    receiptCategoryValue = '';
    receiptCategoryList = [];
    showError = false;
    showUnidentified = true;
    disableCustUnit = false;
    stepDecimal = "0.01";
    @track salesBookingId = ""
    buyerName = '';
    receiptDate;
    glDate;
    @track wallet;
    @track usdtRate;
    @track usdtCurrency;
    @track usdtAmount;
    @track bankTrxn;
    @track bankTransferDate;
    @track remarks;
    showGLClosedError = false;
    @track disableSaveButton = false;
    @track receiptMethodList = [];
    @track currencyList;
    @track remittanceBankAccountNumber;
    hideRM = true;
    @track isSalesBookingIdPresent = false;
    @track isReceiptMethodSelected = false;
    @track displayAddItem = false;
    @track isPDC = false;
    @track isCDC = false;
    @track isRequired = true;
    @track isDisabled;
    @track selectedCustomerId;
    @track paymentPlanDetails;
    @track installmentOptions = [];
    @track customerBankNameOptions = [];
    @track customerBankName;
    @track receiptAmount;
    @track chequeData = {}; // Object to store cheque data
    @track selectedInstallment;
    @track disableSubmit = false;
    @track unitId;
    @track customerUnitSelected;
    showExchangeRate = false;
    ShowExchangeRateType = false;
    @track receiptRecordTypeId = '';
    @track disableAddAll = true;
    @track financialErrorMsg = FINANCIAL_MSG;
    @track showFinancialError = false;
    @track isRunningFromCase = false;
    @track bulkOptions = [
        { label: "Yes", value: "Yes" },
        { label: "No", value: "No" }
    ]
    //K1
    @track serviceChargePercent;
    storedServiceCharge;
    @track chargesBornByCustomer = false;  
    Only_UAE_based_Bank_Transfer_Cheque = false;
    High_Risk_Customer_Warning
    policyDate;
    isWithinCCAutoPolicyDate = false;

    /****************************Getter Method**************************************************/
    get showHighRiskCustomerWarning() {
        if (this.Only_UAE_based_Bank_Transfer_Cheque) {
            const modOfPaymentList = ['Credit Card', 'Direct Deposit', 'Bank Transfer', 'Cheque',];
            if (modOfPaymentList.includes(this.modeOfPayment)) {
                this.High_Risk_Customer_Warning = this.getComplianceError('Error');
                return true;
            }
        }
        return false;
    }

    get isPaymentRefRequired() {
    return this.modeOfPayment === 'Bank Transfer' || this.modeOfPayment === 'Wire Transfer';        
    }

    getComplianceError(type) {
        if (!this.complianceWarnings || !this.modeOfPayment) {
            return this.High_Risk_Customer_Warning;
        }
        const Record = this.complianceWarnings.find(
            rec => rec.Mode_of_Payment__c === this.modeOfPayment
        );
        if (type === 'Error')
            return Record ? Record.Error__c ? Record.Error__c : High_Risk_Customer_Warning : High_Risk_Customer_Warning;
        if (type === 'Warning')
            return Record ? Record.Warnings__c ? Record.Warnings__c : High_Risk_Customer_Warning : High_Risk_Customer_Warning;
    }

    @track complianceWarnings = [];

    @wire(getComplianceWarnings)
    wiredCompliance({ error, data }) {
        if (data) {
            this.complianceWarnings = data;
        } else if (error) {
            console.error('Error fetching compliance warnings', error);
        }
    }

    @wire(getServiceChargePercent)
    wiredServiceCharge({ error, data }) {
        if (data !== undefined) {
            this.serviceChargePercent = data;
            this.storedServiceCharge = data;
            console.log('Service Charge Loaded from Apex:', data);
        } else if (error) {
            console.error('Error loading service charge metadata:', error);
        }
    } 

    @wire(getMetadataFieldValues, { developerName: 'CCAutoChargesPolicyDate' })
    wiredMetadata({ error, data }) {
        if (data) {
            this.policyDate = new Date(data.TextValue__c);
        } else if (error) {
            console.error('Error loading metadata:', error);
        }
    }

    //K1
    /******************************************************************************/

    @wire(getObjectInfo, { objectApiName: RECEIPT_OBJECT })
    results({ error, data }) {
        if (data) {
            this.receiptRecordTypeId = data.defaultRecordTypeId;
        }
        else if (error) {
            console.error('error', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: "$receiptRecordTypeId", fieldApiName: CUSTOMER_BANK_NAME_FIELD })
    wiredCustomerBankNameOptions({ error, data }) {
        if (data) {
            this.customerBankNameOptions = data.values.map(option => ({
                label: option.label,
                value: option.value
            }));
            console.log('this.customerBankNameOptions', this.customerBankNameOptions);
        } else if (error) {
            console.error('error', error);
        }
    }
    @track fromCasePage = false;
    @track fromBookingPage = false;
    async connectedCallback() {
        const param = 'salesBookingId';
        this.bookingId = this.getUrlParamValue(window.location.href, param);
        const caseIdparam = 'caseId';
        this.caseId = this.getUrlParamValue(window.location.href, caseIdparam);
        console.log('bookingId ' + this.bookingId);
        console.log('caseId: ' + this.caseId);
        this.fromBookingPage = (this.bookingId != undefined && this.bookingId != null && this.bookingId != '') ? true : false;
        this.fromCasePage = (this.caseId != undefined && this.caseId != null && this.caseId != '') ? true : false;
        if (this.bookingId != null && this.bookingId != '' && this.bookingId != undefined) {
            this.showUnidentified = false;
            this.disableCustUnit = true;
            this.salesBookingId = this.bookingId;
            this.isSalesBookingIdPresent = true;
            console.log('this.bookingId==' + this.bookingId);
            this.getUnitName(this.bookingId);
            this.getSalesBookingDetail(this.bookingId);  //K1
        } else if (this.caseId) {
            this.isRunningFromCase = true;
            this.showUnidentified = false;
            this.disableCustUnit = true;
            let result = await getInitValuesFomCase({ caseId: this.caseId });
            if (result) {
                this.isSalesBookingIdPresent = true;
                this.unitId = result.customerUnitId;
                this.cuVal = result.customerUnitId;
                this.showFinancialError = false;
                this.disableSaveButton = false;
                if (this.cuVal) {
                    getCustomerUnit({ cuId: this.cuVal })
                        .then(cuRecord => {
                            console.log(cuRecord.Sales_Booking__r.Deal_Submission_Date__c);
                            console.log(this.policyDate);
                            const dealSubmissionDate = new Date(cuRecord.Sales_Booking__r.Deal_Submission_Date__c);
                            if(dealSubmissionDate < this.policyDate) {
                                this.isWithinCCAutoPolicyDate = true;
                                console.log(this.isWithinCCAutoPolicyDate);
                            }
                            if (cuRecord.Block_Financial_Transactions__c === true) {
                                this.showFinancialError = true;
                                this.disableSaveButton = true;
                                this.showToastAlert('Error', this.financialErrorMsg, 'error');
                            }
                        })
                        .catch(err => {
                            console.error('Error loading CU on init: ', err);
                        });
                }
                this.salesBookingId = result.salesBookingId;
                this.recAmount = result.amount;
                this.modeOfPayment = '';
                this.showAmountAndDate = true;
                this.getInstallmentOptions();
                this.getPrimaryBuyerName();
                this.processCustomerUnitChange(this.unitId);
                const caseRecord = result.caseObj;
                console.log('caseRecord---', JSON.stringify(caseRecord));
                this.wallet = caseRecord.Wallet_Network__c;
                this.usdtRate = caseRecord.USDT_Rate__c;
                this.usdtCurrency = caseRecord.Currency_Crypto__c;
                this.usdtAmount = caseRecord.USDT_Amount__c;
                this.bankTrxn = caseRecord.Transaction_Hash__c;
                //this.bankTransferDate = caseRecord.Date_of_Transfer__c;
                // Handle DateTime coming from Case
                if (caseRecord.Date_of_Transfer__c.includes('T')) {
                    this.bankTransferDate = caseRecord.Date_of_Transfer__c.split('T')[0];
                } else {
                    this.bankTransferDate = caseRecord.Date_of_Transfer__c;
                }

                this.remarks = caseRecord.Remarks__c;
                // this.handleCustomerUnitChange(this.unitId);
            }
        } else {
            //  this.getCustomerUnitList(null);
            this.showUnidentified = true;
            this.disableCustUnit = false;
            this.isSalesBookingIdPresent = false;
        }
        console.log('showUnidentified ' + this.showUnidentified);


        getReceiptCategory()
            .then((result) => {
                console.log('result ::::: ' + result);
                this.receiptCategoryList = [{ label: '--None--', value: '' }];
                result.forEach((category) => {
                    this.receiptCategoryList.push({
                        label: category,
                        value: category
                    });
                })
            })
            .catch((error) => {
                console.log('error from ', error);
            });

        if (this.bookingId != null && this.bookingId != '' && this.bookingId != undefined) {
            //this.getCustomerUnitList(this.bookingId);
        }
    }


    getUrlParamValue(url, key) {
        return new URL(url).searchParams.get(key);
    }

    get isSalesBookingDisabled() {
        return this.disableReceiptCategoryAndCustomerUnitInput || this.isRunningFromCase;
    }

    getUnitName(bookingId) {
        getUnitName({ salesBookingId: bookingId })
            .then(result => {
                console.log('::::result::::' + JSON.stringify(result));
                if (result != null) {
                    this.unitId = result;
                    this.cuVal = result;
                    // this.cuVal = result.customerUnitId;
                    this.showFinancialError = false;
                    this.disableSaveButton = false;
                    if (this.cuVal) {
                        getCustomerUnit({ cuId: this.cuVal })
                            .then(cuRecord => {
                                console.log(cuRecord.Sales_Booking__r.Deal_Submission_Date__c);
                                console.log(this.policyDate);
                                const dealSubmissionDate = new Date(cuRecord.Sales_Booking__r.Deal_Submission_Date__c);
                                if(dealSubmissionDate < this.policyDate) {
                                    this.isWithinCCAutoPolicyDate = true;
                                    console.log(this.isWithinCCAutoPolicyDate);
                                }
                                if (cuRecord.Block_Financial_Transactions__c === true) {
                                    this.showFinancialError = true;
                                    this.disableSaveButton = true;
                                    this.showToastAlert('Error', this.financialErrorMsg, 'error');
                                }
                            })
                            .catch(err => {
                                console.error('Error loading CU on init: ', err);
                            });
                    }
                    this.getInstallmentOptions();
                    this.customerUnitSelected = this.unitId;
                    this.customerUnitVal = result;
                    this.selectedCustomerId = result;
                    this.getPrimaryBuyerName();
                    // this.handleCustomerUnitChange(this.unitId);
                    this.processCustomerUnitChange(this.unitId);
                    this.getReceiptMethodNewCall();
                }
            })
            .catch(err => {
                console.log('::Error:::' + JSON.stringify(err));
            });
    }
    handleWalletChange(event) {
        this.wallet = event.target.value;
    } 
    getSalesBookingDetail(bookingId) {  //K1
        getSalesBookingDetail({ salesBookingId: bookingId })
            .then(result => {
                console.log('::::result:::: getSalesBookingDetail' + JSON.stringify(result));
                if (result != null) {
                    this.Only_UAE_based_Bank_Transfer_Cheque = result.Only_UAE_based_Bank_Transfer_Cheque__c;
                }
            }).catch(err => {
                console.log('::Error in getSalesBookingDetail :::' + JSON.stringify(err));
            });
    }  //K1


    getInstallmentOptions() {
        if (this.cuVal != '' && this.cuVal != null && this.cuVal != undefined) {
            this.showError = false;
            //this.getReceiptMethodDetailsForCU(); // commented by Jay
            // this.getReceiptMethodName();
            this.getPrimaryBuyerName();
            getPaymentPlanDetailsByCustomerUnitId({ customerUnitId: this.cuVal })
                .then(result => {
                    if (result && result.length > 0) {
                        this.isInstallment = true;
                        this.paymentPlanDetails = result;
                        console.log('paymentPlanDetails', JSON.stringify(this.paymentPlanDetails));
                        this.installmentOptions = this.paymentPlanDetails.map(detail => ({
                            label: detail.Installment__c,
                            value: detail.Id //Installment_No__c
                        }));
                    } else {
                        this.isInstallment = false;
                    }
                })
                .catch(error => {
                    console.error('Error fetching payment plan details:', error);
                });
        }
    }
    @track selectedBankName = '';
    handleBankChange(event) {
        this.selectedBankName = event.target.value;
        this.pdcReceiptList = this.pdcReceiptList.map(item => {
            item.Customer_Bank_Name__c = this.selectedBankName;
            return item;
        });

    }
    @track chequeType;
    @track chequeDate;
    @track showBulkOptions = false;
    handleChequeTypeChange(event) {
        this.chequeType = event.target.value;
        this.pdcReceiptList = []
        if (this.chequeType === 'PDC') {
            this.showBulkOptions = true;
            this.isPDC = true;
            this.isCDC = false;
            // if (this.cuVal != undefined && this.cuVal != '') {
            //     this.disableAddAll = false;
            //     this.displayAddItem = true;
            //     console.log('displayAddItem ' + this.displayAddItem);
            // }
            //this.isDisabled = true;
            this.isRequired = false;
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            console.log('Cheque Date:', this.chequeDate);
            if (this.chequeDate != undefined) {
                this.chequeDate.setHours(0, 0, 0, 0);
                if (this.chequeDate < today) {
                    // this.template.querySelector('c-custom-notification').showToast('error', 'For PDC, the Cheque Date cannot be a past date.');
                    this.showToastAlert('error', 'For PDC, the Cheque Date cannot be a past date.');
                    this.chequeType = '';
                }
            }
        } else {
            this.showBulkOptions = false;
            this.disableAddAll = true;
            this.displayAddItem = false;
        }
        console.log('Cheque Type:', this.chequeType);
    }
    handleBulkCreationChange(event) {
        this.bulkReceiptCreation = event.target.value;
        if (event.target.value == "Yes") {
            this.disableAddAll = false;
            this.displayAddItem = true;
        } else {
            this.disableAddAll = true;
            this.displayAddItem = false;
        }
    }

    handleChequeDateChange(event) {
        const chequeDate = new Date(event.target.value);
        this.chequeDate = chequeDate;
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        chequeDate.setHours(0, 0, 0, 0);

        if (this.chequeType === 'CDC') {

            if (chequeDate > today) {
                // this.template.querySelector('c-custom-notification').showToast('error', 'For CDC, the Cheque Date cannot be a future date.');
                this.showToastAlert('error', 'For CDC, the Cheque Date cannot be a future date.');
                // event.target.value = '';
            }
        } else if (this.chequeType === 'PDC') {
            if (chequeDate < today) {
                // this.template.querySelector('c-custom-notification').showToast('error', 'For PDC, the Cheque Date cannot be a past date.');
                this.showToastAlert('error', 'For PDC, the Cheque Date cannot be a past date.');
                // event.target.value = ''; 
            }
        }
    }
    handleFieldChange(event) {
        const fieldName = event.target.fieldName;
        if (fieldName === 'Customer_Bank_Name__c') {
            this.customerBankName = value;
        }
        if (fieldName === 'Receipt_Amount__c') {
            this.receiptAmount = value;
        }
        // Store cheque field values in the chequeData object
        if (fieldName === 'Customer_Bank_Name__c' || fieldName === 'Cheque__c' || fieldName === 'Cheque_Date__c' || fieldName === 'Cheque_Type__c' || fieldName === 'Receipt_Amount__c') {
            this.chequeData[fieldName] = value;
        }
        if (fieldName === 'Bank_Master__c') {
            this.chequeData[fieldName] = Array.isArray(value) ? value.join(',') : value;
        }
        if (fieldName === 'installmentNo') {
            this.selectedInstallment = value;
            this.chequeData[fieldName] = value;
            console.log('this.selectedInstallment', this.selectedInstallment);
        }
        if (fieldName === 'Cheque_Date__c') {
            const chequeDate = new Date(value);
            const today = new Date();
            this.chequeData[fieldName] = value;

            if (this.isPDC && chequeDate < today) {
                this.showToast('Error', 'PDC should not accept past dates.', 'error');
                this.disableSubmit = true;
            } else if (this.isCDC && chequeDate > today) {
                this.disableSubmit = true;
                this.showToast('Error', 'CDC should not accept future dates.', 'error');
            } else {
                this.disableSubmit = false;
            }
        }
        if (fieldName === 'Cheque_Type__c' && value === 'CDC') {
            this.isCDC = true;
            this.isPDC = false;
            this.displayAddItem = false;
            this.disableAddAll = true;
            this.showBulkOptions = false;
        }
        else if (fieldName === 'Cheque_Type__c' && value === 'PDC') {
            this.isPDC = true;
            this.isCDC = false;
            // this.displayAddItem = true;
            // this.disableAddAll = false;
            //this.isDisabled = true;
            this.isRequired = false;
        }

    }
    @track pdcReceiptList = [];

    addPdcReceipt(event) {
        this.isDisabled = true;
        this.isRequired = false;
        if (this.installmentOptions?.length > 0 && (this.installmentOptions?.length <= this.pdcReceiptList?.length)) {
            this.showToastAlert('error', 'Only ' + this.installmentOptions?.length + ' Installments are there for selected Customer unit');
            return;
        } else {
            let pdcReceipt = {
                'Payment_Line_Item__c': null,
                'Mode_of_Payment__c': null,
                'Cheque__c': null,
                'Customer_Bank_Name__c': this.customerBankName,
                'Cheque_Date__c': null,
                'Customer_Unit__c': this.unitId,
                'Receipt_Amount_Number__c': null,
                'Sales_Booking__c': this.bookingId,
                'index': this.pdcReceiptList.push.length
            };

            this.pdcReceiptList.push(pdcReceipt);
        }
        this.showAmountAndDate = false;
    }

    handlePdcFieldChange(event) {
        let val = event.detail.value;
        let indx = event.target.dataset.id;
        let fieldName = event.target.name;
        this.showBulkOptions = false;
        if (fieldName == 'Mode_of_Payment__c' && value === 'Cheque') {
            this.disableAddAll = true;
            this.displayAddItem = false;
        }
        console.log('fieldName', fieldName);
        console.log('check val', val, '  >', event.target.dataset.id, 'name of filed>', event.target.name);
        if (fieldName = 'Receipt_Amount__c') {
            const amount = event.target.value;
            const parsedAmount = parseFloat(amount);
            if (!isNaN(parsedAmount)) {
                this.pdcReceiptList[indx][event.target.name] = parsedAmount;
            }
        }
        this.pdcReceiptList[indx][event.target.name] = val;
        if (this.customerUnitVal) {
            this.pdcReceiptList[indx]['Customer_Unit__c'] = this.customerUnitVal;
        }
        this.pdcReceiptList[indx]['Mode_of_Payment__c'] = 'Cheque';
        console.log('this.pdcReceiptLis>>>', JSON.stringify(this.pdcReceiptList));
    }
    deletePdcRow(event) {
        let id = event.target.dataset.id;
        this.pdcReceiptList = this.pdcReceiptList.filter(item => item.installmentId != id);
        this.bulkCreation = this.pdcReceiptList.length > 0 ? true : false;
        this.showAmountAndDate = this.pdcReceiptList.length > 0 ? true : false;
    }
    @track chequeNumber = 0;
    handleChequeNUmber(event) {
        this.chequeNumber = event.target.value;
        if (this.chequeNumber >= 0) {
            let count = this.chequeNumber
            this.pdcReceiptList = this.pdcReceiptList.map(item => {
                item.Cheque__c = count;
                count++;
                return item;
            });
        }
    }
    @track showAmountAndDate = true;
    addAllInstallments() {
        const { isValid, errorMessage } = this.validatePdcFields();

        if (!isValid) {
            this.showToastAlert('error', 'Please fill all required Receipt fields');
        } else {
            console.log('Add All: All fields are valid!');
            if (this.cuVal == undefined || this.cuVal == '') {
                this.showToastAlert('error', 'Please select customer unit');
                return;
            } else if (!this.installmentOptions || this.installmentOptions.length === 0) {
                console.error('No installment options available!');
                this.showToastAlert('error', 'No installment options available!');
                return;
            }
            // Get the last installment's index and Cheque__c value dynamically
            let lastIndex = this.pdcReceiptList.length - 1;
            console.log('>>>this.pdcReceiptList[lastIndex].Cheque__c>>' + this.pdcReceiptList[lastIndex].Cheque__c);
            let lastChequeValue = lastIndex >= 0 ? this.pdcReceiptList[lastIndex].Cheque__c != null ? parseInt(this.pdcReceiptList[lastIndex].Cheque__c) : 123 : 123; // Default if empty

            // Get existing installments, but subtract 1 to adjust for the manually added row
            let existingInstallments = new Set(this.pdcReceiptList.map(item => item.installmentId));
            let existingCount = existingInstallments.size > 0 ? 0 : existingInstallments.size - 1;
            console.log('existingCount', existingCount);
            let baseDate = new Date();

            console.log('>>>>paymentPlanDetails>>>' + JSON.stringify(this.paymentPlanDetails));
            let count = this.chequeNumber != 0 ? parseInt(this.chequeNumber) - 1 : 0;
            let newReceipts = this.paymentPlanDetails
                .filter(detail => !existingInstallments.has(detail.Id)) // Exclude already added installments
                .map((detail, index) => {
                    let adjustedIndex = index + existingCount; // Start from the correct index

                    let installmentDate = new Date(baseDate);
                    installmentDate.setMonth(baseDate.getMonth() + adjustedIndex + 1); // Adjust months sequentially

                    // Increment the Cheque number from the last recorded value
                    console.log('>>last chequevalue>>' + lastChequeValue);
                    let chequeValue = (parseInt(count) + 1).toString();
                    count++;
                    return {
                        id: Date.now() + Math.random(),
                        installmentId: detail.Id,
                        installmentNo: detail.Installment_No__c,
                        dueDate: detail.Payment_Date__c,
                        disableDueDate: detail.Payment_Date__c ? true : false,
                        Mode_of_Payment__c: 'Cheque',
                        Sales_Booking__c: this.bookingId,
                        Customer_Unit__c: this.unitId,
                        Cheque__c: chequeValue,
                        Customer_Bank_Name__c: this.selectedBankName,
                        Cheque_Date__c: detail.Payment_Date__c,
                        dueDate: detail.Payment_Date__c,
                        //Cheque_Date__c: installmentDate.toISOString().split('T')[0],
                        Receipt_Amount__c: detail.Due_Amount_Number__c
                    };
                });

            console.log('newReceipts:', JSON.stringify(newReceipts));

            if (newReceipts.length === 0) {
                console.warn('All installments already added!');
                return;
            }

            // Add new receipts to the list
            //this.pdcReceiptList = [...this.pdcReceiptList, ...newReceipts];
            this.pdcReceiptList = newReceipts;
            this.disableAddAll = true;
            this.showBulkOptions = false;
            this.displayAddItem = false;
            this.bulkCreation = true;
            this.showAmountAndDate = this.pdcReceiptList.length > 0 ? true : false;
            console.log('Updated pdcReceiptList:', JSON.stringify(this.pdcReceiptList));
        }
    }

    validatePdcFields() {
        const pdcFields = this.template.querySelectorAll('.pdc'); // Get all elements with class "pdc"
        let isValid = true;
        let errorMessage = '';

        pdcFields.forEach(field => {
            // Check if the field is required and if it has a value
            if (!field.value || field.value == "" || field.value == null) {
                isValid = false;
                errorMessage = 'Required fields are missing';
            }
        });

        return { isValid, errorMessage };
    }

    handleOnLoad() {
        console.log('new Date() ::::: ' + new Date());
        var date = new Date();
        if (this.accountSyncDate == null) {
            this.template.querySelector('.receiptDate').value = date.toISOString().split('T')[0];
            this.template.querySelector('.GLDate').value = date.toISOString().split('T')[0];
            //this.glDate = date;
            //this.receiptDate = date;
        }
        else {
            const formattedDate = `${this.accountSyncDate.getFullYear()}-${String(this.accountSyncDate.getMonth() + 1).padStart(2, '0')}-${String(this.accountSyncDate.getDate()).padStart(2, '0')}`;
            this.template.querySelector('.receiptDate').value = formattedDate;//date.toISOString().split('T')[0];
            this.template.querySelector('.GLDate').value = formattedDate//date.toISOString().split('T')[0];
            //this.glDate = this.accountSyncDate;
            //this.receiptDate = this.accountSyncDate;
        }
        // this.template.querySelector('.mode').value = 'Auto';
        if (this.bookingId) {
            // this.bookingId = this.template.querySelector('.salesBookingRec')?.value ? this.template.querySelector('.salesBookingRec')?.value : '';
            this.disableSalesBookingInput = true;
            // this.showUnidentified = false;
        }
    }

    handleReceiptCategoryChange(event) {
        this.receiptCategoryValue = event.target.value;
        if (this.receiptCategoryValue != '' && this.receiptCategoryValue != null && this.receiptCategoryValue != undefined) {
            this.showError = false;
        }
        if (this.receiptCategoryValue == 'Token Amount') {
            this.getTokenAmount();
        }
    }


    getTokenAmount() {
        console.log('this.bookingId===' + this.bookingId);
        getCustomerUnitDetails({ 'salesBookingId': this.bookingId })
            .then((result) => {
                console.log('getTokenAmount result ===' + result);
                if (result.responseMsg == 'success') {
                    const unit = result.unitRecordList.find(unit => unit.Id === this.cuVal);
                    if (unit && unit.Token_Amount_Number__c) {
                        //this.recAmount = unit.Token_Amount_Number__c;
                        this.recAmount = unit.Sales_Booking__r.Token_Amount__c;
                        this.modeOfPayment = unit.Sales_Booking__r.Mode_of_Payment__c;
                        const amountInput = this.template.querySelector('lightning-input[data-id="receiptAmount"]');
                        if (amountInput) {
                            amountInput.value = this.recAmount;
                        }
                    }
                }
            })
            .catch((error) => {
                console.error('Error fetching token amount:', error);
            });
    }


    handleUnidentifiedChange(event) {
        this.unIdentifiedValue = event.target.value;
        debugger;
        if (event.target.value == true) {
            this.NOTUnidentified = false;
            this.serviceChargePercent = 0;
            this.disableReceiptCategoryAndCustomerUnitInput = true;
            this.template.querySelector('.receiptCategory').value = '';
            this.receiptCategoryValue = '';
            this.salesbookingId = '';
            this.cuVal = '';
            this.opValue = '';
            this.modeOfPayment = '';
            this.buyerName = '';
            this.accountSyncDate = null;
            this.receiptMethodValue = '';
            this.projectValue = '';
            this.recAmount = '';
            this.template.querySelector('.salesBookingRec').value = '';
        }
        if (event.target.value == false) {
            this.NOTUnidentified = true;
            this.serviceChargePercent = this.storedServiceCharge; 
            this.cuVal = '';
            this.opValue = '';
            //this.modeOfPayment='';
            this.disableReceiptCategoryAndCustomerUnitInput = false;
             if (this.bookingId != null && this.bookingId != '' && this.bookingId != undefined) {

                // this.getCustomerUnitList(this.bookingId);

                this.template.querySelector('.salesBookingRec').value = this.bookingId;

            }
        
        }
        this.getReceiptMethodNewCall();
    }
    //Added by Vikas
   /* handleSalesBookingChange(event) {
        this.salesBookingId = event.target.value;
        this.bookingId = event.target.value;
        console.log('Selected Sales Booking Id:', this.salesBookingId);
        if (this.salesBookingId) {
            this.fetchCustomerUnitFromBooking();
        } else {
            this.cuVal = null;
            //this.unitId = null;
            this.processCustomerUnitChange(null);
        }
    }
    fetchCustomerUnitFromBooking() {
        getUnitName({ salesBookingId: this.salesBookingId })
            .then(result => {
                if (result) {
                    console.log('Fetched Unit ID:', result);
                    this.unitId = result;
                    this.cuVal = result;

                    this.showFinancialError = false;
                    this.disableSaveButton = false;


                    this.processCustomerUnitChange(this.unitId);
                    this.getSalesBookingDetail(this.salesBookingId);
                    if (this.cuVal) {
                        getCustomerUnit({ cuId: this.cuVal })
                            .then(cuRecord => {
                                if (cuRecord.Block_Financial_Transactions__c === true) {
                                    this.showFinancialError = true;
                                    this.disableSaveButton = true;
                                    this.showToastAlert(
                                        'Error',
                                        this.financialErrorMsg,
                                        'error'
                                    );
                                }
                            })
                            .catch(err => {
                                console.error('Error loading CU on init: ', err);
                            });
                    }
                } else {
                    this.cuVal = null;
                    console.log('No Customer Unit found for this Sales Booking');
                }
            })
            .catch(error => {
                console.error('Error fetching Customer Unit:', error);
                this.showToastAlert('error', 'Error fetching Customer Unit');
            });

    } */
    // Changes till here - Vikas 24-11-2025 to populate CU from SB
    handleCustomerUnitChange(event) {
        this.cuVal = event?.target?.value;
        this.showFinancialError = false;
        this.disableSaveButton = false;
        if (this.cuVal) {
            getCustomerUnit({ cuId: this.cuVal })
                .then(result => {
                    console.log('CU Data:', JSON.stringify(result));
                    console.log(result.Sales_Booking__r.Deal_Submission_Date__c);
                    console.log(this.policyDate);
                    const dealSubmissionDate = new Date (result.Sales_Booking__r.Deal_Submission_Date__c);
                    if(dealSubmissionDate < this.policyDate) {
                        this.isWithinCCAutoPolicyDate = true;
                        console.log(this.isWithinCCAutoPolicyDate);
                    }
                    if (result.Unit_Active__c !== 'Yes') {
                    this.showToastAlert('Error', 'This Customer Unit is not active.');
                    this.disableSaveButton = true;
                    this.cuVal = ''; 
                    } else if (result.Block_Financial_Transactions__c === true) {
                        this.showFinancialError = true;
                        this.disableSaveButton = true;
                        this.showToastAlert('Error', this.financialErrorMsg, 'error');
                    } else {
                        this.showFinancialError = false;
                        this.disableSaveButton = false;
                    }
                })
                .catch(error => {
                    console.error('Error fetching CU:', error);
                });
        }




        this.processCustomerUnitChange(this.cuVal);
    }
    processCustomerUnitChange(param) {
        if (!(this.modeOfPayment != undefined && this.modeOfPayment == 'Cheque' && this.chequeType != undefined && this.chequeType == 'PDC')) {
            this.disableAddAll = true;
            this.displayAddItem = false;
            this.showBulkOptions = false;
        }
        this.pdcReceiptList = [];
        if (this.cuVal == undefined || this.cuVal == '' || this.cuVal == null) {
            this.installmentOptions = [];
        }
        console.log('param>>' + param);
        this.customerUnitVal = this.cuVal;
        console.log('selectedCustomerId', JSON.stringify(this.cuVal));
        this.pdcReceiptList = [];
        if (this.cuVal != '' && this.cuVal != null && this.cuVal != undefined) {
            this.showError = false;
            //this.getReceiptMethodDetailsForCU(); // commented by Jay
            // this.getReceiptMethodName();
            this.getPrimaryBuyerName();
            getPaymentPlanDetailsByCustomerUnitId({ customerUnitId: this.cuVal })
                .then(result => {
                    if (result && result.length > 0) {
                        this.isInstallment = true;
                        this.paymentPlanDetails = result;
                        console.log('paymentPlanDetails', JSON.stringify(this.paymentPlanDetails));
                        this.installmentOptions = this.paymentPlanDetails.map(detail => ({
                            label: detail.Installment__c,
                            value: detail.Id //Installment_No__c
                        }));
                    } else {
                        this.isInstallment = false;
                    }
                })
                .catch(error => {
                    console.error('Error fetching payment plan details:', error);
                });
        }

        //this.getReceiptMethodDetailsByUnitId();
        this.getReceiptMethodNewCall();
    }

    getOperatingUnitRelateToCustomer() {
        console.log('opValueRelatedToCus Outer ');
        getCustomerUnitById({ 'cusId': this.cuVal }).then((result) => {
            console.log('opValueRelatedToCus ', result.unitRecordList[0].Project__r.Operating_Unit__c);
            if (result.responseMsg == 'success') {
                if (result.unitRecordList.length > 0 && result.unitRecordList.length == 1 && result.unitRecordList[0].Project__r.Operating_Unit__c != null) {
                    this.opValue = result.unitRecordList[0].Project__r.Operating_Unit__c;
                    this.projectValue = result.unitRecordList[0].Project__c;
                    console.log('OpValueAssigned ', this.opValue);
                    //this.getReceiptMethodDetails();
                    console.log('calledMethodComeBack ');
                }
                if (result.unitRecordList.length > 0 && result.unitRecordList.length == 1 && result.unitRecordList[0].Project__c != null) {
                    this.projectValue = result.unitRecordList[0].Project__c;
                    console.log('OpValueAssigned ', this.opValue);
                    //this.getBankAccountDetails();
                    console.log('calledMethodComeBack ');
                }
            }

        }).catch((error) => {
            console.log('error from ', error);
        });
        this.getPrimaryBuyerName();
    }

    handleOpValueChange(event) {
        this.opValue = event.target.value;
        if (this.opValue != '' && this.opValue != null && this.opValue != undefined) {
            //this.getBankAccountDetails();
            //this.getReceiptMethodDetailsForOP();
        } else {
            // this.getReceiptMethodDetails();
        }
        this.buyerName = '';
        this.getReceiptMethodNewCall();

    }

    handleEOIValueChange(event) {
        this.eoiValue = event.target.value;
    }

    handleLeadValueChange(event) {
        this.LeadValue = event.target.value;
        this.LeadId = event.target.value;

    }



    getReceiptMethodNewCall() {
        console.log('getReceiptMethodNewCall unIdentifiedValue>>  ', this.unIdentifiedValue);
        console.log('getReceiptMethodNewCall modeOfPayment>> ', this.modeOfPayment);
        console.log('getReceiptMethodNewCall cuVal>> ', this.cuVal);
        console.log('getReceiptMethodNewCall opValue>> ', this.opValue);

        this.receiptMethodList = [];
        getReceiptMethodNew({ 'isUnIdentified': this.unIdentifiedValue, 'modeOfPayment': this.modeOfPayment, 'customerUnitId': this.cuVal, 'operatingUnitId': this.opValue })
            .then((result) => {
                console.log('check result getReceiptMethodNewCall >> ', result);
                if (result.responseMsg == 'success') {
                    console.log('result :::::>>>' + JSON.stringify(result));
                    if (result.receiptMethods.length == 1) {
                        this.receiptMethodList.push({
                            label: result.receiptMethods[0].Name,
                            value: result.receiptMethods[0].Receipt_Method_ID__c
                        });
                        this.receiptMethodValue = result.receiptMethods[0].Receipt_Method_ID__c;
                        this.receiptMethodName = result.receiptMethods[0].Name;
                    } else {
                        this.receiptMethodList = [{ label: '--None--', value: '' }];
                        result.receiptMethods.forEach((method) => {
                            this.receiptMethodList.push({
                                label: method.Name,
                                value: method.Receipt_Method_ID__c
                            });
                        })
                    }

                    this.receiptMethodList = JSON.parse(JSON.stringify(this.receiptMethodList));

                } else {
                    console.log('1 error getReceiptMethodNewCall>> ', result);
                }
            }
            ).catch((error) => {
                console.log('2 error getReceiptMethodNewCall >> ', error);
            });
    }

    // createPDCRecord(receiptId, customerUnitId) {
    //     console.log('Creating PDC for receipt:', receiptId);
    //     console.log('customerUnitId:', JSON.stringify(customerUnitId));
    //     console.log('pdcReceiptList:', JSON.stringify(this.pdcReceiptList));
    //     const jsonData = JSON.stringify(this.pdcReceiptList);
    //     createPDCRecords({
    //         customerId: customerUnitId,
    //         chequeDataJsonList: jsonData,
    //         receiptId: receiptId
    //     })
    //         .then(result => {
    //             console.log('PDC record created successfully:', result);
    //         })
    //         .catch(error => {
    //             console.error('Error creating PDC record:', error);
    //         });
    // }

    getBankAccountDetails() {
        console.log('insideReceiptMethodOpValue ', this.opValue);
        this.bankMasterList = [];
        if (this.modeOfPayment != null && this.modeOfPayment != '' && this.modeOfPayment != undefined) {
            getBankMaster({ 'projectId': this.projectValue, 'modeOfPayment': this.modeOfPayment, 'opValue': this.opValue })
                .then((result) => {
                    console.log('check result', result);
                    if (result.responseMsg == 'success') {
                        console.log('result :::::' + JSON.stringify(result));
                        /* if(result.bankmasterRecords.length == 1){
                             this.bankMasterList.push({
                                 label : result.bankmasterRecords[0].Name + ' - '+ bankmasterRecords[0].Account_Type__c + ' - ' + bankmasterRecords[0].Account__c,
                                 value : result.bankmasterRecords[0].Id
                             });
                             this.bankMasterId =  result.bankmasterRecords[0].Id; //[{label : result.receiptMethods[0].Name, value : result.receiptMethods[0].Id} ];
                             //this.receiptMethodName = result.receiptMethods[0].Name__c;
                             //this.remittanceBankAccountNumber = result.receiptMethods[0].Remittance_Bank_Account_Number__c;
                         } else{*/
                        this.bankMasterList = [{ label: '--None--', value: '' }];
                        result?.bankmasterRecords?.forEach((method) => {
                            if (this.modeOfPayment == 'Credit Card (POS)' && method.Name == 'Clearing Bank') {
                                this.bankMasterId = method.Id;
                            }
                            this.bankMasterList.push({
                                label: method.Name + ' - ' + method.Account_Type__c + ' - ' + method.Account__c,
                                value: method.Id
                            });
                        })
                        // }
                    } else {
                        console.log('error > ', result);
                    }
                    //--   this.getReceiptMethodName();

                }
                ).catch((error) => {
                    console.log('error from ', error);
                });
        }
    }

    getReceiptMethodDetailsByUnitId() {
        console.log('In >> getReceiptMethodDetailsByUnitId()');
        console.log('getReceiptMethodByUnitId >> ', this.cuVal);
        this.receiptMethodList = [];
        getReceiptMethodByUnitId({ 'customerUnitId': this.cuVal })
            .then((result) => {
                console.log('check result >>> ', result);
                if (result.responseMsg == 'success') {
                    console.log('result >>>>' + JSON.stringify(result));
                    if (result.receiptMethods.length == 1) {
                        console.log('>>>>result In if ');
                        this.receiptMethodList.push({
                            //receiptMethodId : result.receiptMethods[0].id,
                            label: result.receiptMethods[0].Name,
                            value: result.receiptMethods[0].Receipt_Method_ID__c
                        });
                        this.receiptMethodValue = result.receiptMethods[0].Receipt_Method_ID__c; //[{label : result.receiptMethods[0].Name, value : result.receiptMethods[0].Id} ];
                        this.receiptMethodName = result.receiptMethods[0].Name;
                        this.remittanceBankAccountNumber = result.receiptMethods[0].BankAccountNumber__c;

                        console.log('Check reciept method populate action >>>>>> ', result.receiptMethods[0].Receipt_Method_ID__c);
                        console.log('Check reciept options >>>>>> ', JSON.stringify(this.receiptMethodList));

                    } else {
                        console.log('>>>>result In Else ');
                        this.receiptMethodList = [{ label: '--None--', value: '' }];
                        result.receiptMethods.forEach((method) => {
                            this.receiptMethodList.push({
                                label: method.Name,
                                value: method.Receipt_Method_ID__c
                            });
                        })
                    }
                } else {
                    console.log('error > ', result);
                }
                this.receiptMethodList = JSON.parse(JSON.stringify(this.receiptMethodList));
                console.log('Final receiptMethodList >>' + JSON.stringify(this.receiptMethodList));
            }
            ).catch((error) => {
                console.log('error from ', error);
            });

        console.log('Out >> getReceiptMethodDetailsByUnitId()');
    }

    getReceiptMethodDetails() {
        console.log('inside getReceiptMethodDetails bookingId >> ', this.bookingId);
        this.receiptMethodList = [];
        getReceiptMethod({ 'salesbookingId': this.bookingId })
            .then((result) => {
                console.log('check result getReceiptMethodDetails', result);
                if (result.responseMsg == 'success') {
                    console.log('result :::::' + JSON.stringify(result));
                    if (result.receiptMethods.length == 1) {
                        this.receiptMethodList.push({
                            // receiptMethodId : result.receiptMethods[0].id,
                            label: result.receiptMethods[0].Name,
                            value: result.receiptMethods[0].Receipt_Method_ID__c
                        });
                        this.receiptMethodValue = result.receiptMethods[0].Receipt_Method_ID__c; //[{label : result.receiptMethods[0].Name, value : result.receiptMethods[0].Id} ];
                        this.receiptMethodName = result.receiptMethods[0].Name;
                        this.remittanceBankAccountNumber = result.receiptMethods[0].BankAccountNumber__c;
                    } else {
                        this.receiptMethodList = [{ label: '--None--', value: '' }];
                        result.receiptMethods.forEach((method) => {
                            this.receiptMethodList.push({
                                label: method.Name,
                                value: method.Receipt_Method_ID__c
                            });
                        })
                    }

                    this.receiptMethodList = JSON.parse(JSON.stringify(this.receiptMethodList));

                } else {
                    console.log('error > ', result);
                }
            }
            ).catch((error) => {
                console.log('error from ', error);
            });
    }
    //Ghouse
    getReceiptMethodDetailsForOP() {
        console.log('inside getReceiptMethodDetailsForOP opValue>> Ghouse ', this.opValue);
        console.log('inside getReceiptMethodDetailsForOP this.modeOfPayment>>  ', this.modeOfPayment);
        this.receiptMethodList = [];
        getReceiptMethodForOperatingUnit({ 'operatingUnitId': this.opValue, 'modeOfPayment': this.modeOfPayment })
            .then((result) => {
                console.log('check result getReceiptMethodDetailsForOP', result);
                if (result.responseMsg == 'success') {
                    console.log('result :::::' + JSON.stringify(result));
                    if (result.receiptMethods.length == 1) {
                        this.receiptMethodList.push({
                            label: result.receiptMethods[0].Name,
                            value: result.receiptMethods[0].Receipt_Method_ID__c
                        });
                        this.receiptMethodValue = result.receiptMethods[0].Receipt_Method_ID__c;
                        this.receiptMethodName = result.receiptMethods[0].Name;
                    } else {
                        this.receiptMethodList = [{ label: '--None--', value: '' }];
                        result.receiptMethods.forEach((method) => {
                            this.receiptMethodList.push({
                                label: method.Name,
                                value: method.Receipt_Method_ID__c
                            });
                        })
                    }

                    this.receiptMethodList = JSON.parse(JSON.stringify(this.receiptMethodList));

                } else {
                    console.log('error > ', result);
                }
            }
            ).catch((error) => {
                console.log('error from ', error);
            });
    }
    getReceiptMethodDetailsForCU() {
        console.log('insideReceiptMethodOpValue >> Ghouse ', this.cuVal);
        this.receiptMethodList = [];
        getReceiptMethodByCustomerUnit({ 'customerUnitId': this.cuVal })
            .then((result) => {
                console.log('check result', result);
                if (result.responseMsg == 'success') {
                    console.log('result :::::' + JSON.stringify(result));
                    if (result.receiptMethods.length == 1) {
                        this.receiptMethodList.push({
                            label: result.receiptMethods[0].Name,
                            value: result.receiptMethods[0].Receipt_Method_ID__c
                        });
                        this.receiptMethodValue = result.receiptMethods[0].Receipt_Method_ID__c;
                        this.receiptMethodName = result.receiptMethods[0].Name;
                    } else {
                        this.receiptMethodList = [{ label: '--None--', value: '' }];
                        result.receiptMethods.forEach((method) => {
                            this.receiptMethodList.push({
                                label: method.Name,
                                value: method.Receipt_Method_ID__c
                            });
                        })
                    }
                    this.receiptMethodList = JSON.parse(JSON.stringify(this.receiptMethodList));
                } else {
                    console.log('error > ', result);
                }
            }
            ).catch((error) => {
                console.log('error from ', error);
            });
    }
    //Code End Ghouse

    handleReceiptMethodChange(event) {
        this.receiptMethodValue = event.currentTarget.value;
        console.log("this.receiptMethodValue ===>", this.receiptMethodValue);
        this.receiptMethodName = event.currentTarget.label;
        console.log("this.receiptMethodName ===>", this.receiptMethodName);
        if (this.receiptMethodValue == null || this.receiptMethodValue == '' || this.receiptMethodValue == undefined) {
            this.isReceiptMethodSelected = false;
            this.showError = false;
        } else {
            this.isReceiptMethodSelected = true;
        }
        console.log("this.isReceiptMethodSelected ===>", this.isReceiptMethodSelected);
    }

    handleBankMasterChange(event) {
        this.bankMasterId = event.target.value;
        //-- this.getReceiptMethodName();
        /*const selectedOption = this.receiptMethodList.find(option => option.value === this.receiptMethodValue);

        if (selectedOption) {
            // Split the label into two parts
            const [part1, part2] = selectedOption.label.split(' - ');

            // Assign to tracked properties
            this.receiptMethodName = part1;
            this.remittanceBankAccountNumber = part2;

            // Optional: Do something with part1 and part2
            console.log('receiptMethodName:', this.receiptMethodName);
            console.log('remittanceBankAccountNumber:', this.remittanceBankAccountNumber);
        }
        */
        if (this.bankMasterId != '' && this.bankMasterId != null && this.bankMasterId != undefined) {
            this.showError = false;
        }
    }

    recAmount = 0.0;
    handleAmountChange(event) {
        this.recAmount = parseFloat(event.target.value);
        console.log('recAmount >>', this.recAmount);
        if (this.recAmount != null && this.recAmount != undefined) {
            this.showError = false;
        }
        console.log('this.recAmount', this.recAmount);
    }
    restrictToNumbers(event) {
        let value = event.target.value;
        event.target.value = value.replace(/[^0-9.]/g, '');
    }
    handleCurrChange(event) {
        this.recCurrency = event.target.value;
        console.log('recCurrency', this.recCurrency);
        if (this.recCurrency != null && this.recCurrency != undefined && this.recCurrency != '') {
            this.showError = false;
        }
        if (this.recCurrency != 'AED') {
            this.ShowExchangeRateType = true;
        } else {
            this.ShowExchangeRateType = false;
        }
    }
    @track showWireTransferFields = false;
    handlePaymentMethodChange(event) {
        console.log('event.target.valuue :::: ' + event.target.value);
        // this.installmentOptions = []
        this.pdcReceiptList = []
        this.disableAddAll = true;
        this.displayAddItem = false;
        this.bulkReceiptCreation = '';
        if (event.target.value === 'Cash') {
            this.showWireTransferFields = false;
            this.showBankTransferFields = false;
            this.showChequeFields = false;
            this.showCreditCardFields = false;
            this.chargesBornByCustomer = false; 
            this.showEPortalDetails = false;
        } else if (event.target.value === 'Bank Transfer') {
            this.showWireTransferFields = false;
            this.showBankTransferFields = true;
            this.showChequeFields = false;
            this.showCreditCardFields = false;
            this.chargesBornByCustomer = false;
            this.showEPortalDetails = false; 
        } else if (event.target.value === 'Cheque') {
            this.showWireTransferFields = false;
            this.showBankTransferFields = false;
            this.showChequeFields = true;
            this.showCreditCardFields = false;
            this.chargesBornByCustomer = false; 
            this.showEPortalDetails = false;
        } else if (event.target.value === 'Credit Card') {
            this.showWireTransferFields = false;
            this.showBankTransferFields = false;
            this.showCreditDetails = true;
            this.showChequeFields = false;
            this.showCreditCardFields = true;
            this.showEPortalDetails = false;
        } else if (event.target.value === 'Wire Transfer') {
            this.showBankTransferFields = false;
            this.showWireTransferFields = true;
            this.showChequeFields = false;
            this.showCreditCardFields = false;
            this.chargesBornByCustomer = false; 
            this.showEPortalDetails = false;
        } else if (event.target.value === 'Cheque') {
            this.disableOracleSync = false;
            this.chargesBornByCustomer = false;
        } else if (event.target.value === 'E-Portal') {
            this.showBankTransferFields = false;
            this.showWireTransferFields = false;
            this.showChequeFields = false;
            this.showCreditCardFields = false;
            this.chargesBornByCustomer = false; 
            this.showEPortalDetails = true;
        } else {
            this.oracleSyncValue = 'Manual';
            this.disableOracleSync = true;
            this.chargesBornByCustomer = false;
            this.showEPortalDetails = false;
        }
        this.bankMasterId = '';
        this.modeOfPayment = event.target.value;
        console.log(' Mode Of Payment is not None ==>', this.isNotEmptyNullOrUndefined(this.modeOfPayment));
        //  this.getBankAccountDetails();
        if (this.isNotEmptyNullOrUndefined(this.modeOfPayment)) {  //&& this.isNotEmptyNullOrUndefined(this.cuVal)
            //this.getReceiptMethodName();
            //this.getReceiptMethodName2();
            this.hideRM = false;
        } else {
            this.hideRM = true;
            this.showBankTransferFields = false;
            this.showWireTransferFields = false;
            this.showChequeFields = false;
            this.showCreditCardFields = false;
        }
        this.getReceiptMethodNewCall();
    }

    isNotEmptyNullOrUndefined(str) {
        if (str == null) {
            return false;
        }
        return str.toString().trim() !== '';
    }

    handleExchangeRateTypeChange(event) {
        console.log('event.target.valuue :::: ' + event.target.value);
        if (event.target.value == 'Corporate') {
            this.showExchangeRate = false;
        } else {
            this.showExchangeRate = true;
        }
    }

    handlePaidByChange(event) {
        console.log('event.target.valuue :::: ' + event.target.value);
        if (event.target.value == 'Customer')
            this.depositorName = this.buyerName;
    }
    handleAuthCodeChange(event) {
        this.authCode = event.target.value;
        console.log('authCode >>', this.authCode);
        if (this.authCode != null && this.authCode != undefined || this.authCode < 6) {
            this.showError = false;
        }
    }
    get showAuthField() {
        return this.modeOfPayment === 'E-Portal' || this.modeOfPayment === 'Credit Card';
    }
    @track isLoading = false;
    handleSubmit(event) {
        console.log('::::: inside handleSubmit :::::');
        console.log('::::: on submit paymentPurposeValue', this.paymentPurposeValue);
        console.log('::::: this.showError::::: ', this.showError);
        event.preventDefault();

        // Wire Transfer validation
        if (this.modeOfPayment === 'Wire Transfer') {
            const isWireValid = this.validateWireTransferFields();
            if (!isWireValid) {
                this.showError = true;
                return;
            }
        }

        const inputFields = this.template.querySelectorAll('lightning-input-field');
        let fields = {};
        inputFields.forEach(field => {
            fields[field.fieldName] = field.value;
        });

        if (this.isPaymentRefRequired && !fields.Payment_ReferenceId__c) {
        this.showToastAlert('error', 'Payment Reference is required for Bank and Wire transfers.');
        this.showError = true;
        return; 
    }

    if ((this.modeOfPayment === 'Credit Card' || this.modeOfPayment === 'E-Portal') && this.NOTUnidentified == true && this.isWithinCCAutoPolicyDate == true) {
        const chargesField = this.template.querySelector('.chargesField');
        if (chargesField.value === null || chargesField.value === undefined || chargesField.value === '') {
            this.showToastAlert('error', 'Please select if Charges are Born By Customer?');
            this.showError = true;
            return; 
        }
    }

        if (this.modeOfPayment === 'Wire Transfer') {
            fields.Wallet__c = this.wallet;
            fields.USDT_Rate__c = this.usdtRate;
            fields.USDT_Currency__c = this.usdtCurrency;
            fields.USDT_Amount__c = this.usdtAmount;
            fields.Bank_Trxn__c = this.bankTrxn;
            fields.Bank_Transfer_Date__c = this.bankTransferDate;
        }

        if (this.authCode == null || this.authCode == undefined || this.authCode.length < 6) {
            let elm = this.template.querySelector('.recAuth');
            if (elm) {
                elm.setCustomValidity('Authorization Code is required and must be 6 digits.');
                elm.reportValidity();
                this.showError = true;
            }
        } else {
            let elm = this.template.querySelector('.recAuth');
            if (elm) {
                elm.setCustomValidity('');
                elm.reportValidity();
                this.showError = false;
            }
        }

        if (this.recAmount == null || this.recAmount == undefined || this.recAmount <= 0) {
            console.log('1 this.recAmount>>' + this.recAmount);
            let elm = this.template.querySelector('.recamt');
            if (elm) {
                elm.setCustomValidity('Please enter valid amount.');
                elm.reportValidity();
                this.showError = true;
            }
            console.log('2 this.recAmount>>' + this.recAmount);
        } else {
            let elm = this.template.querySelector('.recamt');
            if (elm) {
                elm.setCustomValidity('');
                elm.reportValidity();
                this.showError = false;
            }
        }

        console.log('::::: this.receiptMethodValue::::: ', this.receiptMethodValue);
        // UNCOMMENT THIS
        if (this.receiptMethodValue == null || this.receiptMethodValue == '' || this.receiptMethodValue == undefined) {
            let elm = this.template.querySelector('.recmethod');
            if (elm) {
                elm.setCustomValidity('Invalid Receipt Method selection chosen.');
                elm.reportValidity();
                this.showError = true;
            }
            this.showError = true;
        } else {
            let elm = this.template.querySelector('.recmethod');
            if (elm) {
                elm.setCustomValidity('');
                elm.reportValidity();
                this.showError = false;
            }
        }

        if (!this.validateRecFields()) return;
        console.log('::::: inside handleSubmit ::::: line no 14 ');
        this.showError = false;

        // Custom Validation for GL Date and Receipt Date
        if (this.accountSyncDate != null && (this.glDate < this.accountSyncDate || this.receiptDate < this.accountSyncDate)) {
            this.showToastAlert('error', 'GL or Receipt Date cannot be earlier than the customer sync date');
            this.showError = true;
            return false;
        }
        if (this.bulkCreation) {
            const pdcFields = this.template.querySelectorAll('.multiPDC'); // Get all elements with class "pdc"
            let validData = true;

            pdcFields.forEach(field => {
                if (!field.value || field.value == "" || field.value == null) {
                    validData = false;
                }
            });
            if (!validData) {
                this.showToastAlert('error', 'Please fill all required fields on PDC Receipts');
                this.showError = true;
                return;
            }
        }

        if (this.unIdentifiedValue == false && (this.cuVal == '' || this.cuVal == null || this.cuVal == undefined || this.receiptCategoryValue == '' || this.receiptCategoryValue == null || this.receiptCategoryValue == undefined)) {
            this.showError = true;
        } else if (this.bankMasterId == '' || this.bankMasterId == null || this.bankMasterId == undefined) {
            // Handle Bank Master Id error here if necessary
        }

        if (this.receiptCategoryValue != '' && this.receiptCategoryValue != null && this.receiptCategoryValue != undefined) {
            fields['Receipt_Category__c'] = this.receiptCategoryValue;
        }
        if (this.recAmount != null && this.recAmount != undefined) {
            fields['Receipt_Amount_Number__c'] = this.recAmount;
        }
        if (this.recCurrency != '' && this.recCurrency != null && this.recCurrency != undefined) {
            fields['Currency__c'] = this.recCurrency;
        }
        if (this.salesBookingId != "" && this.salesBookingId != null && this.salesBookingId != undefined) {
            fields['Sales_Booking__c'] = this.salesBookingId;
        }
        if (this.authCode != null && this.authCode != undefined) {
            fields['Authorization_Code__c'] = this.authCode;
        }
        console.log('Fields string ::::: ' + JSON.stringify(fields));
        this.fieldString = JSON.stringify(fields);
        console.log('::::: before create Receipt this.showError::::: ', this.showError);
        const combobox = this.template.querySelector('.methodValue');
        if (combobox) {
            this.isReceiptMethodSelected = (combobox.value != undefined && combobox.value != "" && combobox.value != null) ? true : false;
            console.log('Combobox Value:', combobox.value);
        }
        console.log('::::: before create Receipt this.isReceiptMethodSelected::::: ', this.isReceiptMethodSelected);

        if (this.showError == false && this.isReceiptMethodSelected == true) {
            let bulkCreation = this.pdcReceiptList.length > 0 ? true : false;
            let jsonData = this.pdcReceiptList.length > 0 ? JSON.stringify(this.pdcReceiptList) : '';
            console.log('bulk data ==>' + bulkCreation + '==>', JSON.stringify(jsonData));
            this.isLoading = true;
            this.disableSaveButton = true;
            console.log('::::: disableSaveButton :::::', this.disableSaveButton);
            createReceipt({
                'newReceiptString': this.fieldString, 'selectedCustomerUnit': this.cuVal, 'selectedReceiptMethodName': this.receiptMethodName,
                'selectedReceiptMethodId': this.receiptMethodValue, 'selectedPaymentPurposeName': this.paymentPurposeName, 'selectedremittanceBankAccountNumber': this.remittanceBankAccountNumber,
                'bankMasterId': this.bankMasterId, 'jsonData': jsonData, 'bulkCreation': bulkCreation, caseId: this.caseId
            })
                .then((result) => {
                    console.log('check result', result);
                    if (result.responseMsg == 'success') {
                        if (this.chequeType == 'PDC') {
                            // this.createPDCRecord(result.IdOrErrorMsg, this.cuVal);
                        }
                        console.log('result :::::' + result);
                        this.newReceiptId = result.navToRec == 'true' ? result.IdOrErrorMsg : '';
                        console.log('this.newReceiptId ::::: ' + this.newReceiptId);
                        this.showToastAlert('success', 'Receipt created.');
                        // if(result.navToRec && this.newReceiptId != undefined && this.newReceiptId != ''){
                        //     this.navigateToRecordPage()
                        // }
                        // else {
                        if (this.fromCasePage) {

                            setTimeout(() => {
                                this.isLoading = false;
                                this[NavigationMixin.Navigate]({
                                    type: 'standard__recordPage',
                                    attributes: {
                                        recordId: this.caseId,
                                        objectApiName: 'Case',
                                        actionName: 'view'
                                    }
                                });
                            }, 2000);

                             setTimeout(() => {
                                window.location.reload();
                            }, 3000);
                            
                        } else if (this.fromBookingPage) {
                            setTimeout(() => {
                                this.isLoading = false;
                                this[NavigationMixin.Navigate]({
                                    type: 'standard__recordPage',
                                    attributes: {
                                        recordId: this.bookingId,
                                        objectApiName: 'Sales_Booking__c',
                                        actionName: 'view'
                                    }
                                });
                            }, 2000);
                        } else {
                            setTimeout(() => {
                                this.isLoading = false;
                                if (result.navToRec == 'true' && this.newReceiptId != undefined && this.newReceiptId != '') {
                                    this[NavigationMixin.Navigate]({
                                        type: 'standard__recordPage',
                                        attributes: {
                                            recordId: this.newReceiptId,
                                            objectApiName: 'Receipt__c',
                                            actionName: 'view'
                                        }
                                    });
                                } else {
                                    this[NavigationMixin.Navigate]({
                                        type: 'standard__objectPage',
                                        attributes: {
                                            objectApiName: 'Receipt__c',
                                            actionName: 'list'
                                        }
                                    });
                                }
                            }, 2000);
                        }
                        // }
                    } else {
                        this.isLoading = false;
                        console.log('error > ', result);
                        this.disableSaveButton = false;  //K1
                        let errMessage = '';
                        if (result.IdOrErrorMsg.includes('FIELD_CUSTOM_VALIDATION_EXCEPTION')) {
                            errMessage = result.IdOrErrorMsg.replace(': FIELD_CUSTOM_VALIDATION_EXCEPTION, ', '');
                        } else {
                            errMessage = result.IdOrErrorMsg;
                        }
                        this.showToastAlert('error', errMessage);  //K1
                    }
                })
                .catch((error) => {
                    this.isLoading = false;
                    this.disableSaveButton = false;
                    console.log('error from ', error);
                    this.showToastAlert('error', 'Receipt creation failed');
                });
        }
    }


    validateRecFields() {
        const isInputsCorrect = [...this.template.querySelectorAll('.validate')]
            .reduce((validSoFar, inputField) => {
                console.log('validSoFar ', validSoFar);
                console.log('inputField ', inputField);
                inputField.reportValidity();
                return validSoFar && inputField.checkValidity();
            }, true);
        console.log(isInputsCorrect);
        return isInputsCorrect;
    }


    getCustomerUnitList(bookingRecordId) {
        this.customerUnitList = [];
        customerUnitDetails({ 'salesBookingId': bookingRecordId })
            .then((result) => {
                console.log('getCustomerUnitList check result', result);
                if (result.responseMsg == 'success') {
                    console.log('getCustomerUnitList result :::::' + JSON.stringify(result));
                    if (result.unitRecordList.length == 1) {
                        this.customerUnitList.push({
                            label: result.unitRecordList[0].Name,
                            value: result.unitRecordList[0].Id
                        });
                        this.cuVal = result.unitRecordList[0].Id; //[{label : result.unitRecordList[0].Name, value : result.unitRecordList[0].Id} ];
                        //this.template.querySelector('.currencyField').value = result.unitRecordList[0].Project__r.Project_Currency__c;
                        this.getInstallmentOptions();
                        this.getOperatingUnitRelateToCustomer();
                        this.getPaymentPurposeValues();
                        if (result.unitRecordList[0]?.Account__r?.Sync_Date__c?.includes('-')) {
                            const [year, month, day] = result.unitRecordList[0].Account__r.Sync_Date__c.split('-');
                            this.accountSyncDate = new Date(year, month - 1, day);
                        }
                        console.log(result.unitRecordList[0].Sales_Booking__r.Deal_Submission_Date__c);
                        console.log(this.policyDate);
                        const dealSubmissionDate = new Date(result.unitRecordList[0].Sales_Booking__r.Deal_Submission_Date__c);
                        if(dealSubmissionDate < this.policy) {
                                this.isWithinCCAutoPolicyDate = true;
                                console.log(this.isWithinCCAutoPolicyDate);
                        }
                    } else {
                        this.customerUnitList = [{ label: '--None--', value: '' }];
                        result.unitRecordList.forEach((unitId) => {
                            this.customerUnitList.push({
                                label: unitId.Name,
                                value: unitId.Id
                            });
                        })
                        //this.template.querySelector('.customerUnitRec').value = result.unitRecordList;
                    }

                    /*const country = result.unitRecordList[0].Project__r.Country__c;
                    console.log('Country',country);
                    if(country.includes('Oman')){
                        console.log('AIDA');
                        this.stepDecimal = "0.001";
                    }else{
                        console.log('UOT');
                        this.stepDecimal = "0.01";
                    }*/
                } else {
                    console.log('error > ', result);
                }
            }
            ).catch((error) => {
                console.log('error from ', error);
            });
    }

    cancelmethod(event) {
        //window.history.back();
        console.log('Navigate', this.bookingId);
        /*if (this.bookingId != null && this.bookingId != '' && this.bookingId != undefined) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.bookingId,
                    objectApiName: 'Sales_Booking__c',
                    actionName: 'view'
                }
            });
        } */

        if (this.isSalesBookingIdPresent) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.salesBookingId,
                    objectApiName: 'Sales_Booking__c',
                    actionName: 'view'
                }
            });
        } else {
            //console.log( 'LINK', JSON.Stringify(window.history.back()));
            //window.history.back();
            this.navigateToListView();

        }
    }

    navigateToRecordPage() {
        console.log('this.isSalesBookingIdPresent==', this.isSalesBookingIdPresent);
        console.log('this.salesBookingId==', this.salesBookingId);
        console.log('this.newReceiptId==', this.newReceiptId);
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.newReceiptId,
                objectApiName: 'Receipt__c',
                actionName: 'view'
            }
        });
    }

    navigateToListView() {
        // Navigate to the Contact object's Recent list view.
        this[NavigationMixin.Navigate]({
            type: "standard__objectPage",
            attributes: {
                objectApiName: "Receipt__c",
                actionName: "list",
            },
            state: {
                // 'filterName' is a property on the page 'state'
                // and identifies the target list view.
                // It may also be an 18 character list view id.
                filterName: "Recent", // or by 18 char '00BT0000002TONQMA4'
            },
        });
    }

    showToastAlert(type, msg) {
        const evt = new ShowToastEvent({
            message: msg,
            variant: type,
        });
        this.dispatchEvent(evt);
    }


    getPaymentPurposeValues() {
        console.log('inside getPaymentPurposeValues customer unit Id -->', this.cuVal);
        this.paymentPurposeList = [];
        getPaymentPurpose({ 'customerUnitId': this.cuVal })
            .then((result) => {
                console.log('payment purpose result ::', result);
                if (result.responseMsg == 'success') {
                    console.log('result :::::' + JSON.stringify(result));
                    if (result.paymentLineItems.length >= 1) {
                        this.paymentPurposeExist = true;
                    }
                    if (result.paymentLineItems.length == 1) {
                        var installment = result.paymentLineItems[0].Installment__c;
                        if (installment != undefined && installment != null && installment != '') {
                            this.paymentPurposeList.push({
                                label: result.paymentLineItems[0].Installment__c,
                                value: result.paymentLineItems[0].Id
                            });
                            this.paymentPurposeValue = result.paymentLineItems[0].Id;
                        }
                    } else {
                        this.paymentPurposeList = [{ label: '--None--', value: '' }];
                        result.paymentLineItems.forEach((method) => {
                            var paymentTermInstallment = method.Installment__c;
                            if (paymentTermInstallment != undefined && paymentTermInstallment != '' && paymentTermInstallment != null) {
                                this.paymentPurposeList.push({
                                    label: method.Installment__c,
                                    value: method.Installment__c
                                });
                            }
                        })
                    }
                } else {
                    console.log('error in Purpose of payment:: ', result);
                }
            }
            ).catch((error) => {
                console.log('error from ', error);
            });

    }


    getReceiptMethodName() {
        getReceiptMethodName({ 'modeOfPayment': this.modeOfPayment, 'customerUnit': this.cuVal, "isIdentified": true, "projectId": null })
            .then((result) => {
                console.log("getReceiptMethodName this.receiptMethodList  ==>", result);
                let receiptMethodsList = result;
                this.receiptMethodList = [{ label: '--None--', value: '' }];
                receiptMethodsList.forEach(element => {
                    this.receiptMethodList.push({
                        label: element.Name,
                        value: element.Id,
                        //value: element.Receipt_Method_ID__c,
                        // Id : element.Id
                    });
                })
                console.log("this.receiptMethodList ==>", JSON.stringify(this.receiptMethodList));

            }
            ).catch((error) => {
                console.log('error from ', error);
            });
    }

    getReceiptMethodName2() {
        getReceiptMethodName2({ 'modeOfPayment': this.modeOfPayment, 'customerUnit': this.cuVal, 'operatingUnit': this.opValue, "isIdentified": true, "projectId": null })
            .then((result) => {
                console.log("getReceiptMethodName2 this.receiptMethodList  ==>", result);
                let receiptMethodsList = result;
                this.receiptMethodList = [{ label: '--None--', value: '' }];
                receiptMethodsList.forEach(element => {
                    this.receiptMethodList.push({
                        label: element.Name,
                        value: element.Id,
                        //value: element.Receipt_Method_ID__c,
                        // Id : element.Id
                    });
                })
                console.log("this.receiptMethodList ==>", JSON.stringify(this.receiptMethodList));

            }
            ).catch((error) => {
                console.log('error from ', error);
            });
    }

    getPrimaryBuyerName() {
        console.log('In >> getPrimaryBuyerName this.cuVal>>' + this.cuVal);

        getPrimaryBuyerNameByUnitId({ 'cusId': this.cuVal })
            .then((result) => {
                console.log('getPrimaryBuyerName result >>', result);
                this.buyerName = result.Name;
                this.depositorName = this.buyerName;
                this.bookingId = result.Sales_Booking__c;
                if (this.caseId || this.cuVal) this.Only_UAE_based_Bank_Transfer_Cheque = result?.Sales_Booking__r?.Only_UAE_based_Bank_Transfer_Cheque__c;
                console.log('Only_UAE_based_Bank_Transfer_Cheque for case ==>', this.Only_UAE_based_Bank_Transfer_Cheque);
                if (result.Account__c != null && result.Account__r?.Sync_Date__c?.includes('-')) {
                    console.log(result.Account__r.Sync_Date__c);
                    const [year, month, day] = result.Account__r.Sync_Date__c.split('-');
                    this.accountSyncDate = new Date(year, month - 1, day);
                }
                else {
                    this.accountSyncDate = null;
                }
                this.handleOnLoad();
            }
            ).catch((error) => {
                console.log('error from >>', error);
            });
    }
    handleReceiptDateChange(event) {
        const selectedDate = new Date(event.target.value); // Date selected in lightning-input-field
        this.receiptDate = selectedDate;
        console.log('this.receiptDate>>' + this.receiptDate);

        var today = new Date();
        if (selectedDate > today) {
            this.showToastAlert('error', 'Receipt Date cannot be future date.');
            event.target.value = today;
        }

        /*  if (selectedDate < this.accountSyncDate) {
              this.showToastAlert('error', 'The receipt date cannot be earlier than the customer sync date.');
          }
              */

    }

    handlebankTranDateChange(event) {
        const selectedDate = new Date(event.target.value);
        this.bankTrandferDate = selectedDate;
        var today = new Date();
        if (selectedDate > today) {
            this.showToastAlert('error', 'Bank transfer date cannot be future date.');
            // event.target.value = '';
        }
    }

    handleGLDateChange(event) {

        const selectedDate = new Date(event.target.value); // Date selected in lightning-input-field
        this.glDate = selectedDate;

        console.log('1>>' + this.glDate + ' -- ' + this.cuVal + ' -- ' + this.opValue)
        /*
               // this.showToastAlert('error', 'GL Date Validation.');
                if (selectedDate < this.accountSyncDate) {
                    this.showToastAlert('error', 'The GL date cannot be earlier than the customer sync date.');
                }*/
        this.ValidateGLDateChk();
    }

    ValidateGLDateChk() {
        console.log('2>>' + this.glDate);
        if (this.glDate != null) {
            ValidateGLDate({ 'glDate': this.glDate })
                .then((result) => {
                    console.log('result>>' + result);
                    this.GLDateValid = result;
                    if (this.GLDateValid == false) {
                        //   this.showToastAlert('error', 'GL Date is Closed');
                        this.showGLClosedError = true;
                    } else {
                        this.showGLClosedError = false;
                    }
                }
                ).catch((error) => {
                    console.log('error from ', error);
                });
        }
        console.log('3>>' + this.glDate);
    }

    handleWireInputChange(event) {
        const field = event.target.dataset.field;
        this[field] = event.target.value;
    }

    validateWireTransferFields() {
        let isValid = true;
        let message = '';

        if (!this.wallet) {
            message = 'Wallet is required';
            isValid = false;
        } else if (!this.usdtRate) {
            message = 'USDT Rate is required';
            isValid = false;
        } else if (!this.usdtCurrency) {
            message = 'USDT Currency is required';
            isValid = false;
        } else if (!this.usdtAmount) {
            message = 'USDT Amount is required';
            isValid = false;
        } else if (!this.bankTransferDate) {
            message = 'Bank Transfer Date is required';
            isValid = false;
        }

        if (!isValid) {
            this.showToastAlert('error', message);
        }

        return isValid;
    }
}