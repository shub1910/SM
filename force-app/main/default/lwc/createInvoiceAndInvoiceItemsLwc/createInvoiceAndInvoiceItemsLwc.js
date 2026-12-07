import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getItemTypesList from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.getItemTypePicklistValues';
import createInvoiceItems from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.createInvoiceItems';
import getCustomerUnitDetails from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.getCustomerUnitDetails';
import getConfigurationForAdvance from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.getConfigurationForAdvance';
import getVatMemoLineMap from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.getVatMemoLineMap';
import getConfigurationForReceipt from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.getConfigurationForReceipt';
import getBankMasterCustomerUnits from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.getBankMasterCustomerUnits';
import getSelectedBookingsCustomerUnits from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.getSelectedBookingsCustomerUnits';
import getSelectedUnitsInstallmentDetails from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.getSelectedUnitsInstallmentDetails';
import ValidateGLDate from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.ValidateGLDate';
import getEligiblePaymentLineItemsWithDetails from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.getEligiblePaymentLineItemsWithDetails';
import getTransactionTypeValuesForProject from '@salesforce/apex/CreateInvoiceAndInvoiceItemsController.getTransactionTypeValuesForProject';
import invoiceCreationForOtherCharges from '@salesforce/apex/CreateInvoiceController.invoiceCreationForOtherCharges'; // Added by vikas
import invoiceCreationFromPlan from '@salesforce/apex/CreateInvoiceController.invoiceCreationFromPlan'; // Added by vikas
import getLatestCustomerUnit from '@salesforce/apex/CreateInvoiceController.getLatestCustomerUnit';

export default class CreateInvoiceAndInvoiceItemsLwc extends NavigationMixin(LightningElement) {
    @track installmentOptions = [];
    selectedPliId;
    @api recordId = '';
    salesBookingId = '';
    loading = false;
    isMonthlyBill = true;
    @track invItemsList = [];
    @track customerUnitList = [];
    @track itemTypeList;
    strRecordId = '';
    bookingId = '';
    dueDateDisabled = false;
    dueDate = new Date();
    glDate;
    applyDate;
    lineItemDisable;
    mode = 'generic';
    // advance related variables
    advanceId;
    receiptId;
    advanceMode = false;
    salesBookingMode = false;
    receiptMode = false;
    @track paymentLineItemsValueSet = [];
    pliMap = new Map();
    advVATRate = 0.0;
    amountInProjectCurrency;
    selectedPaymentTerm;
    advanceDueAmount;
    unallocatedAmount;
    showBank = false
    projCurrency;
    //sales booking realted variable
    salesBookingId;
    mapMemolineToVat;
    mapOtherChargesAmount;
    @track bankMasterList = [{ label: '--None--', value: '', description: '' }];
    bankValue;
    customerUnitValue;
    invoiceCategoryValue;
    currencyValue;
    disableVATField;
    disableCustomerUnitField;
    instalmentSelected = false;
    disableInvoiceCategory = false;
    disableSaveButton = false;
    currencyDisabled = true;
    isProformaCategory = false;
    showDueAmount = false;
    advInstalmentSelected = false;
    sbInstalmentSelected = false;
    @track isActual = false;
    BDateValue = this.billingDate;
    glDateValue = this.billingDate;

    StepDecimal = "0.001";
    //added by Rushdaon 4-09-2024
    customerUnitOtherChargesMap = new Map();
    customerOtherChargesLinesMap = new Map();
    chargesIdOtherChargesLineMap = new Map();
    @track paymentForList = [];
    otherChargeLineItemId; //added by Rushdaon 4-09-2024
    showFullInvError = false; //added by RushdaOn 09-09-2024
    itemDesDisable = false;
    showClosedError = false;
    @track otherChargeItemsExist = false; // Added by Vikas
    @track isOqoodORAdmin = false; // Added by Vikas
    @track isPaymentPlan = false;
    @track paymentPlanData = [];
    @track columns = [
        {
            label: 'Name',
            fieldName: 'recordUrl',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'Name' },
                target: '_self'
            }
        },
        { label: 'Due Amount', fieldName: 'dueAmount', type: 'currency' },
        { label: 'Invoice Status', fieldName: 'invoiceStatus', type: 'text' },
        { label: 'Payment Date', fieldName: 'paymentDate', type: 'date' }
    ];
    @track isCancel = true; // Added by Vikas
    @track caseId;
    oUnitId;
    // Added by vikash
    selectedIds = [];
    //showAddItem = false;

    disableAddILineItem = false;

    installmentsById = {}; //added for displaying payment terms field next to item type - amar mishra
    @track selectedRecordsCount = 0;
    @track selectedAmountTotal = 0;
    get totalRecords() {
        return this.paymentPlanData.length;
    }

    connectedCallback() {
        //debugger;
        let today = new Date();
        let day = String(today.getDate()).padStart(2, '0');
        let month = String(today.getMonth() + 1).padStart(2, '0'); // Months are zero-based
        let year = today.getFullYear();
        this.glDate = `${year}-${month}-${day}`;
        this.applyDate = `${year}-${month}-${day}`;
        const param = 'salesBookingId';
        console.log('window.location.href ::::: ' + window.location.href);
        this.strRecordId = this.getUrlParamValue(window.location.href, param);
        this.advanceId = this.getUrlParamValue(window.location.href, 'advanceId');
        this.salesBookingId = this.getUrlParamValue(window.location.href, 'salesBookingId');
        this.receiptId = this.getUrlParamValue(window.location.href, 'receiptId');
        this.caseId = this.getUrlParamValue(window.location.href, 'caseId');
        console.log('check advance id', this.advanceId);
        console.log('strRecordId ' + this.strRecordId);
        console.log('this.caseId---', this.caseId);

        if (this.advanceId != null && this.advanceId != undefined && this.advanceId != '') {
            console.log('For Advance mode');
            this.loading = true;
            this.mode = 'advance';
            this.advanceMode = true;
            this.disableInvoiceCategory = true;
            this.isProformaCategory = false;
            this.configureForAdvance();
            console.log('test advance mode :::::');
        }

        if (this.receiptId != null && this.receiptId != undefined && this.receiptId != '') {
            console.log('For receipt mode');
            this.loading = true;
            this.mode = 'receipt';
            this.receiptMode = true;
            //this.disableInvoiceCategory = true;
            console.log('receiptMode in connected callback ::::: ' + this.receiptMode);
            this.isProformaCategory = false;
            this.configureForReceipt();
        }

        if (this.salesBookingId != null && this.salesBookingId != undefined && this.salesBookingId != '' && this.advanceMode == false && this.receiptMode == false) {
            console.log('For SalesBooking mode');
            this.mode = 'salesBooking';
            this.salesBookingMode = true;
            // this.invoiceCategoryValue = 'Proforma';
            this.currencyDisabled = false;
            this.isProformaCategory = true;
            this.showDueAmount = true;
            if (this.salesBookingMode) {
                this.getCustomerUnits();
            }
            console.log('BDate', this.BDateValue);
            console.log('glDate', this.glDateValue);
            console.log('glDateBlDateEqualityCheck', this.glBlEqual);
        }
    }
    paymentid;
    //changes for displaying the payment terms on the add invoice item-section
    handleInstallmentChange(event) {
        //this.selectedPliId = event.detail.value;
        const indx = Number(event.target.dataset.id);
        const selectedValue = event.detail.value;
        this.paymentid = event.detail.value;
        const pliId = event.detail.value;
        const term = this.installmentsById?.[pliId];

        console.log('Term found:', term);


        const row = { ...this.invItemsList[indx] };
        const updatedRow = { ...this.invItemsList[indx] };
        updatedRow.Selected_PLI__c = selectedValue;
        row.Selected_PLI__c = pliId;

        if (term) {
            updatedRow.Due_Amount_Number__c = term.dueAmount ?? null;
            const rate = term.vatRate;
            updatedRow.VAT__c = rate == null ? updatedRow.VAT__c : (rate <= 1 ? rate * 100 : rate);
            console.log('New VAT rate:', updatedRow.VAT__c);

        } else {
            console.log('Term not found for pliId:', pliId);
        }
        const updatedList = [...this.invItemsList];
        updatedList[indx] = updatedRow;
        this.invItemsList = updatedList;
        this.dispatchEvent(new CustomEvent('refresh'));

    }
    handleSaveInvoiceItem() {
        let selectedPaymentTermId = null;
        if (this.invItemsList && this.invItemsList.length > 0) {
            selectedPaymentTermId = this.invItemsList[0].Selected_PLI__c;
        }

    }
    handleCurrencyChange(event) {
        this.currencyValue = event.detail.value;
    }
    handleBillingDateChange(event) {
        this.BDateValue = event.detail.value;
        console.log('BDate', this.BDateValue);
        console.log('Today', this.billingDate);
        console.log('glDateBlDateEqualityCheck', this.glBlEqual);
        console.log('Currency ', this.currencyValue);

        if (!this.glBlEqual || !this.ksaEqual) {
            this.disableSaveButton = true;
        } else {
            this.disableSaveButton = false;
        }
    }
    handleGLDateChange(event) {
        this.glDateValue = event.detail.value;
        console.log('glDate', this.glDateValue);
        console.log('Todaygg', this.billingDate);
        console.log('glDateBlDateEqualityCheck', this.glBlEqual);
        if (!this.glBlEqual || !this.ksaEqual) {
            this.disableSaveButton = true;
        } else {
            this.disableSaveButton = false;
        }
        console.log('ouId ', this.oUnitId);
        if (this.glDateValue) {
            this.ValidateGLDateChk();
        }
    }

    ValidateGLDateChk() {
        if (this.glDateValue != null) {
            ValidateGLDate({ 'glDate': this.glDateValue })
                .then((result) => {
                    console.log('result>>' + result);
                    this.GLDateValid = result;
                    console.log('this.GLDateValid>>' + this.GLDateValid);
                    if (this.GLDateValid == false) {
                        //   this.showToastAlert('error', 'GL Date is Closed');
                        this.showClosedError = true;
                    } else {
                        this.showClosedError = false;
                    }
                }
                ).catch((error) => {
                    console.log('error from ', error);
                });
        }
        console.log('3>>' + this.glDateValue);
    }

    @api
    get isProformaCategoryAndCustUnitSelected() {
        console.log('this.isProformaCategory>>' + this.isProformaCategory);
        console.log('this.customerUnitValue>>' + this.customerUnitValue);
        console.log('isProformaCategoryAndCustUnitSelected>>', this.isProformaCategory && this.customerUnitValue != '' && this.customerUnitValue != null && this.customerUnitValue != undefined);
        return (this.isProformaCategory || this.isActual) && this.customerUnitValue != '' && this.customerUnitValue != null && this.customerUnitValue != undefined;
    }


    invoiceCategoryChangeHandler(event) {
        console.log('invoiceCategoryChangeHandler ==> selected category ==> ', event.target.value);
        if (event.target.value == 'Proforma' || event.target.value == 'Actual') {
            this.disableAddILineItem = false;

            this.invoiceCategoryValue = event.target.value;
            this.currencyDisabled = false;
            this.isProformaCategory = event.target.value === 'Proforma' ? true : false;
            this.showDueAmount = true;
            this.lineItemDisable = false;
            this.bankValue = '';
            this.invItemsList = [];
            this.dueDateDisabled = false;
            this.dueDate = null;
            this.configureForSalesBooking();
            this.isActual = event.target.value === 'Actual' ? true : false;
        } else if (event.target.value == 'Advance') {
            this.invoiceCategoryValue = event.target.value;
            this.lineItemDisable = false;
            if (this.projCurrency != '' && this.projCurrency != undefined && this.projCurrency != null) {
                this.currencyValue = this.projCurrency;
                this.currencyDisabled = true;
            }
            this.isProformaCategory = false;
            this.bankValue = '';
            this.invItemsList = [];
            this.dueDateDisabled = false;
            this.dueDate = null;
            this.isActual = false;
            console.log('advance payment for values', JSON.stringify(this.paymentForList));
            console.log('advance paymentItemValues', JSON.stringify(this.paymentLineItemsValueSet));
            let filteredNumbers = [];
            const hasOtherCharges = this.paymentLineItemsValueSet.some(obj => obj.label === 'Other Charges');
            console.log('Check otc ', hasOtherCharges);
            if (hasOtherCharges) {
                filteredNumbers = this.paymentLineItemsValueSet.filter(number => number.label != 'Other Charges');
            }

            console.log('advance filteredNumbers', JSON.stringify(filteredNumbers));
            if (this.paymentForList.length == 0 && filteredNumbers && filteredNumbers.length > 0) {
                this.paymentLineItemsValueSet = [];
                this.paymentLineItemsValueSet.push(...filteredNumbers);
            }
            if (this.paymentForList.length > 0 && filteredNumbers && filteredNumbers.length > 0) {//added by Rushda on 4-09-2024
                this.paymentLineItemsValueSet = [];
                this.paymentLineItemsValueSet.push(...filteredNumbers, ...this.paymentForList);
            }
            console.log('final advance paymentItemValues', JSON.stringify(this.paymentLineItemsValueSet));

        } else if (event.target.value == 'Actual') {
            this.invoiceCategoryValue = event.target.value;
            this.isActual = true
            console.log('isActual', this.isActual)
            this.lineItemDisable = false;
            if (this.projCurrency != '' && this.projCurrency != undefined && this.projCurrency != null) {
                this.currencyValue = this.projCurrency;
                this.currencyDisabled = true;
            }
            this.bankValue = '';
            this.isProformaCategory = false;
            this.invItemsList = [];
            this.dueDateDisabled = false;
            this.dueDate = null;
            console.log('actual payment for length', this.paymentForList.length);
            console.log('actual payment for values', JSON.stringify(this.paymentForList));
            console.log('actual paymentItemValues', JSON.stringify(this.paymentLineItemsValueSet));
            let filteredNumbers = [];
            const hasOtherCharges = this.paymentLineItemsValueSet.some(obj => obj.label === 'Other Charges');
            if (hasOtherCharges) {
                filteredNumbers = this.paymentLineItemsValueSet.filter(number => number.label != 'Other Charges');
            }
            console.log('actual filteredNumbers', JSON.stringify(filteredNumbers));
            if (this.paymentForList.length == 0 && filteredNumbers && filteredNumbers.length > 0) {
                this.paymentLineItemsValueSet = [];
                this.paymentLineItemsValueSet.push(...filteredNumbers);
            }
            if (this.paymentForList.length > 0 && filteredNumbers && filteredNumbers.length > 0) {//added by Rushda on 4-09-2024
                this.paymentLineItemsValueSet = [];
                this.paymentLineItemsValueSet.push(...filteredNumbers, ...this.paymentForList);
            }
            console.log('final actual paymentItemValues', JSON.stringify(this.paymentLineItemsValueSet));
        }
    }
    showCustomer = false;
    getCustomerUnits() {
        getSelectedBookingsCustomerUnits({ bookingId: this.salesBookingId }).then(result => {
            console.log('result ==> ', JSON.stringify(result));
            if (result != null) {
                result.forEach((pl) => {
                    this.customerUnitList.push({ 'label': pl.Name, 'value': pl.Id });
                });
                if (this.customerUnitList != null && this.customerUnitList.length > 0) {
                    this.showCustomer = true;
                } else {
                    this.showCustomer = false;
                }
                this.customerUnitValue = (this.customerUnitList.length > 0 && this.customerUnitList.length > 1) ? null : this.customerUnitList[0].value;
                this.disableCustomerUnitField = this.customerUnitList.length > 1 ? false : true;
                console.log('Cool cu >> ', this.customerUnitValue);
                if (this.customerUnitValue != null && this.customerUnitValue != undefined) {
                    this.configureForSalesBooking();
                    console.log('calling to the get instalment >>>');
                    this.getInstallments();
                    console.log('Call  ==> getBankMaterBasedonCU ');
                    this.getBankMaterBasedonCU(this.customerUnitValue);
                }
                console.log('this.customerUnitList ==> ', JSON.stringify(this.customerUnitList));
            }
        }).catch(error => {
            console.log('error ==> getCustomerUnits ==> ', error);
        })
    }
    getInstallments() {

        console.log('GetInstallment Apex callilng');
        getSelectedUnitsInstallmentDetails({ unitId: this.customerUnitValue }).then(result => {
            if (result != null) {
                this.customerUnitValue = result.customerUnit;
                this.salesBookingId = result.salesBooking;
                this.currencyValue = result.currencyVal;
                console.log('Good before If ');
                console.log('checking on the if condition ', JSON.stringify(result.currencyVal));


                if (result.currencyVal != null && result.currencyVal != undefined && result.currencyVal.includes('OMR')) {
                    this.StepDecimal = "0.001";
                    console.log('Inside If ');
                } else {
                    this.StepDecimal = "0.01";
                    console.log('Inside else ');
                    if (result.currencyVal != null && result.currencyVal != undefined && result.currencyVal.includes('SAR')) {
                        this.itemDesDisable = true;
                    } else {
                        this.itemDesDisable = false;
                    }
                    console.log('Exiting conditions');
                }
                this.paymentLineItemsValueSet = [];
                this.advVATRate = result.vatRate;
                this.oUnitId = result.operatingUnitId;
                console.log('Getting the map filled ....');
                this.customerUnitOtherChargesMap = result.customerUnitOtherCharges ? new Map(Object.entries(result.customerUnitOtherCharges)) : new Map();//added by Rushda on 04/09/2024
                this.customerOtherChargesLinesMap = result.customerOtherChargesLines ? new Map(Object.entries(result.customerOtherChargesLines)) : new Map();//added by Rushda on 04/09/2024
                console.log('other charges map', this.customerUnitOtherChargesMap);
                console.log('other charges line map', this.customerOtherChargesLinesMap);
                console.log('customerUnitOtherChargesMap keys:', [...this.customerUnitOtherChargesMap.keys()]);
                console.log('customerUnitOtherChargesMap values:', JSON.stringify([...this.customerUnitOtherChargesMap.values()]));
                /*this.unallocatedAmount = data.unallocatedAmount;
                this.amountInProjectCurrency = data.amountInProjectCurrency; */
                console.log('Check for payment line items arrival >>> ', result.lstPaymentLineItems.length);
                if (result.lstPaymentLineItems.length > 0) {
                    result.lstPaymentLineItems.forEach((pl) => {
                        this.paymentLineItemsValueSet.push({ 'label': pl.Installment__c, 'value': pl.Id });
                        this.pliMap.set(pl.Id, pl);
                    });
                }
                console.log('ouId ', this.oUnitId);
                if (this.oUnitId) {
                    this.checkIfPeriodIsOpen(this.glDateValue, this.oUnitId);
                }
            } else if (result == null) {

            }
            if (this.customerUnitOtherChargesMap.size > 0) {//added by Rushda on 4-09-2024
                for (let value of this.customerUnitOtherChargesMap.values()) {
                    if (value && value.Charges_Name__c && value.Id) {
                        this.paymentForList.push({ label: value.Charges_Name__c, value: value.Id });
                    }
                }
                console.log('payment For Length outside loop', this.paymentForList.length);
                console.log('payment For List getInstallments', JSON.stringify(this.paymentForList));
            }
            if (this.customerOtherChargesLinesMap.size > 0) {//added by Rushda on 4-09-2024
                for (let value of this.customerOtherChargesLinesMap.values()) {
                    console.log(value);
                    if (value.Additional_Charges__c && this.chargesIdOtherChargesLineMap.size > 0 && this.chargesIdOtherChargesLineMap.has(value.Additional_Charges__c)) {
                        this.chargesIdOtherChargesLineMap.get(value.Additional_Charges__c).add(value.Id);
                    } else {
                        this.chargesIdOtherChargesLineMap.set(value.Additional_Charges__c, new Set([value.Id]));
                    }
                }
                console.log('other charges id line item map', this.chargesIdOtherChargesLineMap);
            }
            if (this.isProformaCategory) {//added by Rushda on 4-09-2024
                this.paymentLineItemsValueSet.push({ 'label': 'Other Charges', 'value': 'Other Charges' });
                console.log('get Installments other Charges Added');
            }
            if (this.paymentForList.length > 0 && !this.isProformaCategory) {//added by Rushda on 4-09-2024
                this.paymentLineItemsValueSet.push(...this.paymentForList);
            }
            console.log('getInstallment paymentItemValues', JSON.stringify(this.paymentLineItemsValueSet));
            this.loading = false;
        }).catch(error => {
            //console.log('result ==> ' , JSON.stringify(result));
            console.log('result ==> ', JSON.stringify(result));
        })
        //getEligiblePaymentLineItems({customerUnitId: this.customerUnitValue})
        /*.then(result => {
            if(result) {
                this.installmentOptions = result;
                console.log('display installment Options>>>',this.installmentOptions);
            }
        })
        .catch(error => {
            console.error('Error fetching installments:', error);
        });*/
        /*.then(list => {
            const byId = {};
            const opts = (list || []).map(row => {
                byId[row.Id] = row; // keep full row for lookups
                return { label: row.Name, value: row.Id };
            });
            this.installmentsById = byId;
            this.installmentOptions = opts;
        })
        .catch(err =>{
            console.error('getInstallments error', err);
            this.installmentOptions = [];
            this.installmentsById = {};
        });*/
        getEligiblePaymentLineItemsWithDetails({ customerUnitId: this.customerUnitValue })
            .then(list => {
                this.paymentPlanData = list.map(r => ({
                    ...r,
                    recordUrl: '/' + r.Id,
                    paymentDate: r.paymentDate,
                    dueAmount: r.dueAmount,
                    invoiceStatus: r.invoiceStatus
                }));

                const byId = {};
                this.installmentOptions = list.map(row => {
                    byId[row.Id] = row;
                    return { label: row.Name, value: row.Id };
                });
                this.installmentsById = byId;
            })
            .catch(error => {
                console.log('getEligiblePaymentLineItemsWithDetails error', error);
                this.installmentOptions = [];
                this.paymentPlanData = [];
                this.installmentsById = {};
            });

    }
    handleOnLoad(event) {
        /*if(this.salesBookingMode == true){
            this.template.querySelector('.invoiceCategory').value = 'Proforma';
            this.disableInvoiceCategory = true;
        } else*/
        //if(this.receiptMode == true){
        //this.template.querySelector('.invoiceCategory').value = 'Actual';
        //this.disableInvoiceCategory = true;
        //}
    }

    @track resultFromApex;
    getCustomerUnitDetails(bookingId) {
        console.log('salesBookingId :::::' + bookingId);
        getCustomerUnitDetails({ salesBookingId: bookingId })
            .then(result => {
                console.log('::::result::::' + JSON.stringify(result));
                if (result != null) {
                    this.resultFromApex = result;
                }
            })
            .catch(err => {
                console.log('::Error:::' + JSON.stringify(err));
            });
    }

    checkIfInstallmentisFullyInvoiced(selectedId) {

        this.showFullInvError = false;
        this.disableSaveButton = false;
    }

    checkIfPeriodIsOpen(currentDate, opId) {
        // checkIfCurrentPeriod({curDate : currentDate, ouId: opId}).then(result => {
        //     if(result == false){
        //         this.showClosedError = true;
        //         this.disableSaveButton = true;
        //     }else{
        //         this.showClosedError = false;
        //         this.disableSaveButton = false;
        //     }
        // }).catch(error =>{
        //     console.log('currentPeriod Error ==> ' , JSON.stringify(error));
        // })
        this.showClosedError = true;
        this.disableSaveButton = false;
    }

    getUrlParamValue(url, key) {
        return new URL(url).searchParams.get(key);
    }

    get billingDate() {
        let today = new Date();
        let y = today.getFullYear();
        let d = String(today.getDate()).padStart(2, '0');
        let m = String(today.getMonth() + 1).padStart(2, '0');

        return y + '-' + m + '-' + d;
    }

    get glBlEqual() {
        if (this.BDateValue && this.glDateValue && this.BDateValue != this.glDateValue && this.currencyValue && !(this.currencyValue.includes('SAR'))) {
            return false;
        } else {
            return true;
        }
    }

    get ksaEqual() {
        if (this.BDateValue && this.glDateValue && ((this.BDateValue != this.glDateValue) || (this.BDateValue != this.billingDate) || (this.glDateValue != this.billingDate)) && this.currencyValue && this.currencyValue.includes('SAR')) {
            return false;
        } else {
            return true;
        }
    }


    /*get dueDate(){
        let today = new Date();
        let nextWeek = new Date(today);
        nextWeek.setDate(today.getDate() + 7);
        let y = nextWeek.getFullYear();
        let d = String(nextWeek.getDate()).padStart(2, '0');
        let m = String(nextWeek.getMonth() + 1).padStart(2, '0');
        return y+'-'+m+'-'+d;
    }*/

    dueInvoiceDate(invoicedate) {
        let invoiceDueDate = new Date(invoicedate);
        let y = invoiceDueDate.getFullYear();
        let d = String(invoiceDueDate.getDate()).padStart(2, '0');
        let m = String(invoiceDueDate.getMonth() + 1).padStart(2, '0');

        return y + '-' + m + '-' + d;
    }

    @api invoke() {
        var compDefinition = {
            componentDef: "c:createInvoiceAndInvoiceItemsLwc",
            attributes: {
                recordId: this.recordId
            }
        };

        var encodedCompDef = btoa(JSON.stringify(compDefinition));
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: '/one/one.app#' + encodedCompDef
            }
        });
    }

    @wire(getItemTypesList)
    getValueSets({ error, data }) {
        console.log('Data ::::: ', data);
        if (data && (this.mode == 'generic' || this.mode == 'receipt' || this.mode == 'salesBooking')) {
            console.log('Data ::::: ', data);
            this.itemTypeList = data;
            this.showSpinner = false;
        } else if (error) {
            console.log('Error ::::: ', error);
        }
    }

    customerUnitChanged(event) {
        console.log('sales:', event.detail.value);
        if (event.detail.value != null && event.detail.value != '' && event.detail.value != undefined) {
            if (this.salesBookingMode) {
                this.customerUnitValue = event.detail.value;
                this.getBankMaterBasedonCU(event.detail.value);
                this.configureForSalesBooking();
                this.getInstallments();
                //this.getTransactionTypesBasedOnCU(event.detail.value);
            } else {
                this.customerUnitValue = event.detail.value[0];
                this.getBankMaterBasedonCU(event.detail.value[0]);
                this.configureForSalesBooking();
                this.getInstallments();
                //this.getTransactionTypesBasedOnCU(event.detail.value[0]);
            }
        } else {
            this.customerUnitValue = null;
            this.invItemsList = [];
        }
    }

    getTransactionTypesBasedOnCU(cusUnitId) {
        console.log('>> In getTransactionTypesBasedOnCU cusUnitId>>' + cusUnitId);
        getTransactionTypeValuesForProject({ 'customerUnitValue': cusUnitId })
            .then((result) => {
                console.log('result>>' + JSON.stringify(result));
                const unique = [];  //Added by vikas for populating unique values
                const seen = new Set();
                result.forEach(item => {
                    if (!seen.has(item.value)) {
                        seen.add(item.value);
                        unique.push(item);
                    }
                });
                this.itemTypeList = unique;
                if (result.length == 0) {
                    console.log('No transaction type found for customer unit>>');
                }

            }).catch((error) => {
                console.log('error getTransactionTypeValuesForProject ', JSON.stringify(error));
            });
        console.log('>> Out getTransactionTypesBasedOnCU');
    }


    getBankMaterBasedonCU(cusUnitId) {
        console.log('>> In getBankMaterBasedonCU cusUnitId>>' + cusUnitId);
        getBankMasterCustomerUnits({ 'cusId': cusUnitId }).then((result) => {
            console.log('result.responseMsg>>' + JSON.stringify(result.responseMsg));
            console.log('result.bankMasterList.length>>' + JSON.stringify(result.bankMasterList.length));
            // console.log('result.bankMasterList>>'+JSON.stringify(result.bankMasterList));
            if (result.responseMsg == 'success') {
                if (result.bankMasterList.length > 0) {
                    this.showBank = true;
                    result.bankMasterList.forEach((ban) => {
                        // ban.Account__c = (ban.Account__c != null && ban.Account__c != undefined) ? ban.Account__c : '';
                        // ban.Project__r.Name = (ban.Project__r.Name !=null && ban.Project__r.Name != undefined) ? ban.Project__r.Name:'';
                        // ban.Project__r.Project_Currency__c =(ban.Project__r.Project_Currency__c !=null && ban.Project__r.Project_Currency__c !=undefined)?ban.Project__r.Project_Currency__c:'';
                        //    this.bankMasterList.push({'label' : ban.Name+'-'+ban.Account__c, 'value' : ban.Id, 'description':ban.Project__r.Name+'-'+ban.Project__r.Project_Currency__c});
                        let accountType = (ban.Account_Type__c).replace("Account", "");
                        this.bankMasterList.push({ 'label': ban.Name + '-' + accountType + '-' + ban.Account__c, 'value': ban.Id });
                    });
                    console.log('this.bankMasterList>>' + JSON.stringify(this.bankMasterList));
                }
                if (result.projectCurrency != null && result.projectCurrency != '') {
                    this.projCurrency = result.projectCurrency;
                }

            } else {
                console.log('error getting bankMaster', JSON.stringify(result));
                this.showBank = false;
            }
            // if(bankMasterLength > 1){
            //     this.showBank = true;
            // }else{
            //     this.showBank = false;
            // }

        }).catch((error) => {
            console.log('error from bank ', JSON.stringify(error));
        });
        console.log('>> Out getBankMaterBasedonCU');

    }

    handleBankMasterChange(event) {
        this.bankValue = event.detail.value;
    }
    porformaValidated = true;
    handleSubmit(event) {
        debugger;
        event.preventDefault();
        let isInvalidAmount = false; //Change Start

    if (this.isPaymentPlan) {
        isInvalidAmount = this.paymentPlanData.some(item => 
            this.selectedIds.includes(item.Id) && (item.dueAmount <= 0 || item.dueAmount == null)
        );
    } else {
        isInvalidAmount = this.invItemsList.some(item => {
            if (item.Item_Type__c === 'Oqood Invoice' || item.Item_Type__c === 'Admin fee Invoice' || item.Item_Type__c === 'DLD Term Invoice' || item.Item_Type__c === 'Notary Invoice' || item.Item_Type__c === 'Service Charges' || item.Item_Type__c === 'Hand Over Invoice') {
        return false; 
        }
            const dueAmt = parseFloat(item.Due_Amount_Number__c);
            const paidAmt = parseFloat(item.Paid_Amount__c);
            return (isNaN(dueAmt) || dueAmt <= 0) && (isNaN(paidAmt) || paidAmt <= 0);
        });
    }

    if (isInvalidAmount) {
        this.showToastNotification('Error', 'Amount must be greater than 0 to create an invoice.', 'error');
        return; 
    } //Changes End 16-03
    
        let validated = true;
        //let porformaValidated = true;
        let reqFields = this.template.querySelectorAll('.ReqField');
        reqFields.forEach((fld) => {
            if (validated) {
                console.log(fld.checkValidity());
                validated = fld.checkValidity();
            }
        });

        console.log('check validity ', validated);
        if (validated && this.porformaValidated) {

            this.loading = true;
            console.log('Handle submit in action');
            var fields = event.detail.fields;
            if (this.invItemsList && this.invItemsList.length > 0) {
            fields['Invoice_Item_type__c'] = this.invItemsList[0].Item_Type__c;
        }
            fields['Advance__c'] = this.advanceId;
            fields['Sales_Booking__c'] = this.salesBookingId;
            fields['Payment_Term__c'] = this.paymentid;
            fields['Synched__c'] = true;
            fields['Invoice_Category__c'] = this.invoiceCategoryValue;
            fields['Invoice_Type__c'] = "Invoice";

            console.log('check payment term >> ', this.selectedPaymentTerm);
            if (this.selectedPaymentTerm != 'Other Charges' && this.pliMap.has(this.selectedPaymentTerm)) {
                fields['Payment_Term__c'] = this.selectedPaymentTerm;
            }
            if (this.otherChargeLineItemId != null && this.otherChargeLineItemId != '' && this.otherChargeLineItemId != undefined && this.customerOtherChargesLinesMap.has(this.otherChargeLineItemId)) {
                fields['Additional_Charge_Line_Item__c'] = this.otherChargeLineItemId;
            }
            if (this.selectedPaymentTerm && this.customerUnitOtherChargesMap.has(this.selectedPaymentTerm)) {
                fields['Transaction_Type_Id__c'] = this.customerUnitOtherChargesMap.get(this.selectedPaymentTerm).Transaction_Type_Id__c;
                fields['Memo_Line_Name__c'] = this.customerUnitOtherChargesMap.get(this.selectedPaymentTerm).Charges_Name__c;
            }
            if (this.bankValue != null && this.bankValue != '' && this.bankValue != undefined) {
                fields['Bank_Master__c'] = this.bankValue;
            }
            fields['Payment_Term_List__c'] = 'Immediate';
            var date = new Date();
            if (this.dueDate) {
                fields['Invoice_Due_Date__c'] = this.dueDate;
            } else {
                fields['Invoice_Due_Date__c'] = date.toISOString().split('T')[0];
            }
            if (this.customerUnitValue != null && this.customerUnitValue != '' && this.customerUnitValue != undefined) {
                fields['Customer_Unit__c'] = this.customerUnitValue;
            }
            console.log('Payment line item saved ');
            console.log(fields);

            // Added by Vikas Start
            this.invItemsList.forEach((item) => {
                console.log('check discount ', item.Discount_Number__c);
                //item.Due_Amount_Number__c = this.advVATRate > 0.00 ? (100*this.amountInProjectCurrency)/(100+this.advVATRate) : this.amountInProjectCurrency;
                if (item.Discount_Number__c == null || item.Discount_Number__c == undefined || item.Discount_Number__c == '') {
                    item.Discount_Number__c = 0;
                }
                if (item.Paid_Amount__c == null || item.Paid_Amount__c == undefined || item.Paid_Amount__c == '') {
                    item.Paid_Amount__c = 0;
                }
                if (item.Item_Type__c === 'Oqood Invoice' || item.Item_Type__c === 'Admin fee Invoice' || item.Item_Type__c === 'DLD Term Invoice' || item.Item_Type__c === 'Notary Invoice' || item.Item_Type__c === 'Service Charges' || item.Item_Type__c === 'Hand Over Invoice') {
                    this.otherChargeItemsExist = true;
                    console.log('item.Item_Type__c  @@ ', item.Item_Type__c);
                }
            });

            console.log('this.otherChargeItemsExist@@111 ', this.otherChargeItemsExist);
            if (this.otherChargeItemsExist) {
                this.createInvoiceForOtherCharges(); // Added by Vikas End
                console.log('H2');
            }
            else if (this.selectedIds && this.invItemsList.some(i => i.Item_Type__c === 'Payment plan Invoices')) {
                invoiceCreationFromPlan({
                    paymentLineItemIdLst: this.selectedIds,
                    isActual: this.isProformaCategory ? false : true,
                    caseId: this.caseId,
                    customerUnit: this.customerUnitValue
                }).then((result) => {
                    if (result.responseMsg === 'success') {
                        this.showToastNotification('Success', result.IdOrErrorMsg, 'success');
                        this.loading = false;
                        this[NavigationMixin.Navigate]({
                            type: 'standard__recordPage',
                            attributes: {
                                recordId: result.recId,
                                objectApiName: result.objectApiName,
                                actionName: 'view'
                            }
                        });

                    } else {
                        this.loading = false;
                        this.showToastNotification('Error', result.IdOrErrorMsg, 'error');
                    }
                }).catch((error) => {
                    console.error('Error calling invoiceCreationFromPlan: ', error);
                    this.loading = false;
                    this.showToastNotification('Error', 'An error occurred while creating the invoice', 'error');
                });
            }
            else {
                this.template.querySelector('lightning-record-edit-form').submit(fields);
            }

        } else {
            this.showToastNotification('Required Fields', 'Please fill all inputs marked as mandatory', 'error');
        }
    }

    handleSuccess(event) {
        this.recordId = event.detail.id;
        this.isCancel = false;
        console.log('Invoice created with Id ', event.detail.id);
        console.log('otherChargeItemsExist@@ -- ', this.otherChargeItemsExist);
        if (this.otherChargeItemsExist) { // Added by Vikas
            this.loading = false;
            return;
        }

        this.invItemsList.forEach((invoiceItem) => {
            invoiceItem.Invoice__c = this.recordId;
        });
        this.invItemsList.forEach((item) => {
            console.log('check discount ', item.Discount_Number__c);
            //item.Due_Amount_Number__c = this.advVATRate > 0.00 ? (100*this.amountInProjectCurrency)/(100+this.advVATRate) : this.amountInProjectCurrency;
            if (item.Discount_Number__c == null || item.Discount_Number__c == undefined || item.Discount_Number__c == '') {
                item.Discount_Number__c = 0;
            }
            if (item.Paid_Amount__c == null || item.Paid_Amount__c == undefined || item.Paid_Amount__c == '') {
                item.Paid_Amount__c = 0;
            }
        });
        console.log('createInvoiceItems @@ method Run');
        createInvoiceItems({
            'lstInvoiceItems': this.invItemsList,
            'createTransaction': (this.advanceMode == true || this.receiptMode == true) ? true : false,
            'receiptId': this.receiptId,
            'glDate': this.glDate,
            'applyDate': this.applyDate,
            'paymentTermId': this.paymentid
        }).then((result) => {
            console.log('Invoice items created ', result);
            this.loading = true;
            if (this.mode != 'generic') {
                this.handleCancel();
            } else {
                this.goToRecordView();
            }
        }).catch((error) => {
            this.loading = false;
            console.log('error ', error);
        });
        this.loading = false;

    }

    handleItemSubmit(event) {
        event.preventDefault();
        console.log('Invoice item got submitted', event.detail.fields);
    }

    addInvoiceLineItem() {
        this._rowSeq = (this._rowSeq || 0) + 1;
        let invoiceItem = {
            'Item_Type__c': null,
            'Paid_Amount__c': null,
            'VAT__c': this.mode == 'generic' ? 0 : this.advVATRate,
            'Discount_Number__c': null,
            'Due_Amount_Number__c': null,
            'Description__c': null,
            'Invoice__c': null,
            index: this._rowSeq,
            'index': this.invItemsList.push.length,
            showPli: false,
            Selected_PLI__c: null
        };
        this.invItemsList = [...this.invItemsList, invoiceItem];
        //this.invItemsList.push(invoiceItem);
        if (this.invItemsList.length == 1) {
            this.disableAddILineItem = true;
        }
        else if (this.invItemsList.length == 0) {
            this.disableAddILineItem = false;
        }
        // Added by Rohit As per Discussion with Jay to fetch Transaction types based upon customer unit project
        this.getTransactionTypesBasedOnCU(this.customerUnitValue);
    }
    handleInvoiceItemChange(event) {

        const field = event.target.name;
        const value = event.detail?.value ?? event.target.value;
        const specialTypes = ['Oqood Invoice', 'Admin fee Invoice', 'DLD Term Invoice', 'Notary Invoice', 'Service Charges', 'Hand Over Invoice'];
        const rowIdx = Number(event.target.dataset.index || event.target.dataset.id);

        // 🔒 Always handle Item_Type__c first
        if (field === 'Item_Type__c') {
            this.isOqoodORAdmin = specialTypes.includes(value);
            if (this.isOqoodORAdmin) {
                this.isPaymentPlan = false;
            } else if (value === 'Payment plan Invoices') {
                this.isPaymentPlan = true;
            }
        }

        console.log(`Field: ${field}, Value: ${value}, Row Index: ${rowIdx}`);

        // Create a deep copy of the current invItemsList to avoid reference issues
        const newInvItemsList = JSON.parse(JSON.stringify(this.invItemsList));

        // Get the current row and create an updated version
        const oldRow = newInvItemsList[rowIdx] || {};
        const updated = { ...oldRow };

        // Store the previous item type before updating
        const previousItemType = oldRow.Item_Type__c;

        // Update the field value
        updated[field] = value;

        // Special handling for Item_Type__c field
        if (field === 'Item_Type__c') {
            const selectedItemType = value;
            console.log('Selected Item Type:', selectedItemType);
            console.log('Previous Item Type:', previousItemType);

            // Define special types that need special handling
            const specialTypes = ['Oqood Invoice', 'Admin fee Invoice', 'DLD Term Invoice', 'Notary Invoice', 'Service Charges', 'Hand Over Invoice'];

            this.isFieldDisabled = specialTypes.includes(selectedItemType);


            // Check if this is a payment plan invoice
            const isPaymentPlanInvoice = selectedItemType === 'Payment plan Invoices';

            // Handle payment plan display logic
            updated.showPli = isPaymentPlanInvoice;

            // Reset Due Amount when changing from special types to other types
            if (specialTypes.includes(previousItemType) && !specialTypes.includes(selectedItemType)) {
                console.log('Changing from special type to regular type - resetting due amount');
                updated.Due_Amount_Number__c = 0;
            }

            if (isPaymentPlanInvoice) {
                // For Payment plan Invoices, clear due amount and set VAT based on mode
                updated.Due_Amount_Number__c = null;
                updated.VAT__c = (this.mode === 'generic' ? 0 : this.advVATRate);

                // Load installments if needed
                if (this.customerUnitValue && (!this.installmentOptions || this.installmentOptions.length === 0)) {
                    this.getInstallments();
                }
            } else {
                // For non-payment plan invoices, clear the Selected_PLI__c
                updated.Selected_PLI__c = null;

                // Map Item_Type__c to the corresponding Charges_Name__c
                const chargeNameMap = {
                    'Oqood Invoice': 'Oqood Transaction Fee',
                    'Admin fee Invoice': 'Administration Fees',
                    'DLD Term Invoice': 'DLD Term Invoice',
                    'Notary Invoice': 'Notary Invoice',
                    'Service Charges': 'Service Charges',
                    'Hand Over Invoice': 'Hand Over Invoice'
                };

                const chargeName = chargeNameMap[selectedItemType];
                console.log('Mapped Charge Name:', chargeName);
                console.log('customerUnitOtherChargesMap keys:', [...this.customerUnitOtherChargesMap.keys()]);

                // Check if we have a matching charge in the map
                if (chargeName && this.customerUnitOtherChargesMap.has(chargeName)) {
                    const chargeDetails = this.customerUnitOtherChargesMap.get(chargeName);
                    console.log('Charge Details found:', JSON.stringify(chargeDetails));

                    // Set the due amount
                    updated.Due_Amount_Number__c = chargeDetails.Amount__c || 0;
                    console.log('Setting Due_Amount_Number__c to:', updated.Due_Amount_Number__c);
                } else {
                    // Try a case-insensitive search as a fallback
                    let foundKey = null;
                    for (const key of this.customerUnitOtherChargesMap.keys()) {
                        if (selectedItemType.toLowerCase().includes('admin') && key.toLowerCase().includes('admin')) {
                            foundKey = key;
                            break;
                        } else if (selectedItemType.toLowerCase().includes('oqood') && key.toLowerCase().includes('oqood')) {
                            foundKey = key;
                            break;
                        }
                    }

                    if (foundKey) {
                        const chargeDetails = this.customerUnitOtherChargesMap.get(foundKey);
                        console.log('Charge Details found with fuzzy search:', JSON.stringify(chargeDetails));
                        updated.Due_Amount_Number__c = chargeDetails.Amount__c || 0;
                    } else if (!specialTypes.includes(selectedItemType)) {
                        // For non-special types, explicitly set the due amount to 0
                        updated.Due_Amount_Number__c = 0;
                        console.log('Setting Due_Amount_Number__c to 0 for non-special type');
                    }
                }

                // VAT handling for non-payment plan invoices
                updated.VAT__c = this.vatFromMap(this.getLabelForValue(this.itemTypeList, value));
                console.log('Setting VAT from map for non-payment plan:', updated.VAT__c);

                // Handle other item type specific logic
                if (this.salesBookingMode && this.isProformaCategory && value == 'Installment') {
                    this.isActual = false;
                    updated.Due_Amount_Number__c = null;
                    updated.VAT__c = this.advVATRate;
                }

                if (this.mapMemolineToVat != null &&
                    this.mapMemolineToVat != undefined &&
                    this.mapMemolineToVat.size > 0 &&
                    this.mapMemolineToVat.has(value) &&
                    value != 'Installment') {
                    updated.VAT__c = this.mapMemolineToVat.get(value) != null ? this.mapMemolineToVat.get(value) : 0;
                    console.log('Setting VAT from mapMemolineToVat:', updated.VAT__c);
                }

                if (value != 'Installment' &&
                    this.mapOtherChargesAmount != null &&
                    this.mapOtherChargesAmount != undefined &&
                    this.mapOtherChargesAmount.size > 0 &&
                    this.mapOtherChargesAmount.has(value)) {
                    this.isActual = this.mapOtherChargesAmount.get(value) == 0 ? false : true;
                    if (this.mapOtherChargesAmount.has(value)) {
                        updated.Due_Amount_Number__c = this.mapOtherChargesAmount.get(value);
                    } else {
                        updated.Due_Amount_Number__c = value;
                    }
                }

                if (this.customerOtherChargesLinesMap.has(value)) {
                    this.isActual = this.deriveCharegeDueAmountNumber(value) == 0 ? false : true;
                    console.log('inside item type other charges');
                    this.otherChargeLineItemId = value;
                    let chVat = this.customerOtherChargesLinesMap.get(value).Additional_Charges__r.VAT_Rate__c != null ?
                        this.customerOtherChargesLinesMap.get(value).Additional_Charges__r.VAT_Rate__c : 0;
                    updated.Due_Amount_Number__c = (this.StepDecimal == "0.001") ?
                        (this.deriveCharegeDueAmountNumber(value)).toFixed(3) :
                        (this.deriveCharegeDueAmountNumber(value)).toFixed(2);
                    let chAmt = (this.StepDecimal == "0.001") ?
                        (this.customerOtherChargesLinesMap.get(value).Amount__c +
                            ((this.customerOtherChargesLinesMap.get(value).Amount__c) *
                                (this.customerOtherChargesLinesMap.get(value).Additional_Charges__r.VAT_Rate__c / 100))).toFixed(3) :
                        (this.customerOtherChargesLinesMap.get(value).Amount__c +
                            ((this.customerOtherChargesLinesMap.get(value).Amount__c) *
                                (this.customerOtherChargesLinesMap.get(value).Additional_Charges__r.VAT_Rate__c / 100))).toFixed(2);
                    updated.Paid_Amount__c = (chAmt < this.unallocatedAmount) ? chAmt : this.unallocatedAmount;
                    updated.VAT__c = chVat;
                    console.log('Setting VAT from customerOtherChargesLinesMap:', updated.VAT__c);

                    if (this.customerOtherChargesLinesMap.get(value).Payment_Date__c) {
                        this.dueDate = this.dueInvoiceDate(this.customerOtherChargesLinesMap.get(value).Payment_Date__c);
                        this.dueDateDisabled = true;
                    } else {
                        this.dueDateDisabled = false;
                        this.dueDate = null;
                    }
                }
            }
        }

        // Handle special case for advance or receipt mode
        if ((this.mode == 'advance' || this.mode == 'receipt') &&
            updated.Item_Type__c == 'Installment' &&
            field == 'Due_Amount_Number__c') {
            updated.Due_Amount_Number__c = ((100 * updated.Paid_Amount__c) / (100 + updated.VAT__c)).toFixed(3);
        }

        // Handle GL Date and Apply Date fields
        if (field == 'GLDate') {
            this.glDate = value;
        }
        if (field == 'ApplyDate') {
            this.applyDate = value;
        }

        // Update the array with the modified row
        newInvItemsList[rowIdx] = updated;

        // Update the component's property to trigger reactivity
        this.invItemsList = [...newInvItemsList];

        // Log the updated row for debugging
        console.log('Updated row:', JSON.stringify(this.invItemsList[rowIdx]));
    }


    // Added by vikas -- New method to call Apex method for creating invoices for other charges
    createInvoiceForOtherCharges() {
        console.log('invItemsList---@-', JSON.stringify(this.invItemsList));
        let otherChargeWrapperList = this.invItemsList.map(item => {
            console.log('Processing item:', item); // Debug log to show each item being processed
            console.log('item.Item_Type__c @@ :', item.Item_Type__c);

            if (item.Item_Type__c === 'Oqood Invoice' || item.Item_Type__c === 'Admin fee Invoice' || item.Item_Type__c === 'DLD Term Invoice' || item.Item_Type__c === 'Notary Invoice' || item.Item_Type__c === 'Service Charges' || item.Item_Type__c === 'Hand Over Invoice') {
                let chargeTypeValue = '';

                if (item.Item_Type__c === 'Admin fee Invoice') {
                    chargeTypeValue = 'Administration Fees';
                    console.log('Assigned chargeTypeValue: Administration Fees');
                } else if (item.Item_Type__c === 'Oqood Invoice') {
                    chargeTypeValue = 'Oqood Transaction Fee';
                    console.log('Assigned chargeTypeValue: Oqood Transaction Fee');
                } else if (item.Item_Type__c === 'DLD Term Invoice') {
                    chargeTypeValue = 'DLD Term Invoice';
                    console.log('Assigned chargeTypeValue: DLD Term Invoice');
                } else if (item.Item_Type__c === 'Notary Invoice') {
                    chargeTypeValue = 'Notary Invoice';
                    console.log('Assigned chargeTypeValue: Notary Invoice');
                } else if (item.Item_Type__c === 'Service Charges') {
                    chargeTypeValue = 'Service Charges';
                    console.log('Assigned chargeTypeValue: Service Charges');
                } else if (item.Item_Type__c === 'Hand Over Invoice') {
                    chargeTypeValue = 'Hand Over Invoice';
                    console.log('Assigned chargeTypeValue: Hand Over Invoice');
                } 

                const result = {
                    customerUnitId: this.customerUnitValue,
                    chargeType: chargeTypeValue,
                    category: this.invoiceCategoryValue,
                    description: item.Description__c
                };

                console.log('Mapped result:', result);
                return result; // Ensure the result is returned here
            }
            return null; // Return null if the condition doesn't match
        }).filter(item => item !== null); // Filter out any null/undefined values

        // Now that otherChargeWrapperList is populated, call the server-side method
        console.log('otherChargeWrapperList @@-- ', otherChargeWrapperList.length);
        console.log('otherChargeWrapperList---@-', JSON.stringify(otherChargeWrapperList));
        invoiceCreationForOtherCharges({ otherChargeWrapperList })
            .then(result => {
                if (result.responseMsg === 'success') {
                    this.recordId = result.recId;
                    this.showToastNotification('Success', result.IdOrErrorMsg, 'success');
                    this.loading = false;
                    this.goToRecordView();

                } else {
                    this.loading = false;
                    this.showToastNotification('Error', result.IdOrErrorMsg, 'error');
                }
            })
            .catch(error => {
                console.error('Error calling invoiceCreationForOtherCharges: ', error);
                this.loading = false;
                this.showToastNotification('Error', 'An error occurred while creating the invoice', 'error');
            });
    }



    deleteRow(event) {
        let indx = event.target.dataset.id;
        this.invItemsList.splice(indx, 1);
        if (this.isProformaCategory = true) {
            this.disableAddILineItem = false;
        }
    }

    handleError(event) {
        this.loading = false;
        console.log('error' + JSON.stringify(event.detail));
        this.showToastNotification('error', event.detail.detail, 'error');
    }

    handleCancel() {
        if (this.mode == 'generic') {
            this[NavigationMixin.Navigate]({
                type: 'standard__objectPage',
                attributes: {
                    objectApiName: 'Invoice__c',
                    actionName: 'list'
                },
                state: {
                    filterName: 'Recent'
                },
            });
        } else if (this.mode == 'advance') {
            console.log('check Id', this.advanceId);
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.advanceId,
                    actionName: 'view'
                }
            });
        } else if (this.mode == 'salesBooking') {
            console.log('check SB Id', this.salesBookingId);
            let navigateId = this.isCancel ? this.salesBookingId : this.recordId;
            let objName = this.isCancel ? 'Sales_Booking__c' : 'Invoice__c';
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: navigateId,
                    objectApiName: objName,
                    actionName: 'view'
                }
            });
        } else if (this.mode == 'receipt') {
            console.log('check Id', this.receiptId);
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.receiptId,
                    objectApiName: 'Invoice__c',
                    actionName: 'view'
                }
            });
        }
    }

    goToRecordView() {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'Invoice__c',
                actionName: 'view'
            },
        });
        this.loading = false;
    }

    checkDiscountEligiblity(event) {
        if (event.target.name == 'Discount_Number__c') {
            let indx = event.target.dataset.id;
            if (this.invItemsList[indx].Due_Amount_Number__c == null) {
                this.showToastNotification('Invalid Discount', 'There should be some Due Amount for Discount', 'error');
                this.invItemsList[indx].Discount_Number__c = null;
            } else if (Number(this.invItemsList[indx].Due_Amount_Number__c) < Number(this.invItemsList[indx].Discount_Number__c)) {
                console.log('Check due1', Number(this.invItemsList[indx].Due_Amount_Number__c) < Number(this.invItemsList[indx].Discount_Number__c));
                this.showToastNotification('Invalid Discount', 'Discount cant be higher than the Due Amount', 'error');
                this.invItemsList[indx].Discount_Number__c = null;
            }
        } else if (event.target.name == 'Due_Amount_Number__c') {
            let indx = event.target.dataset.id;
            console.log('check due2 ', this.invItemsList[indx].Due_Amount_Number__c);
            if (this.invItemsList[indx].Due_Amount_Number__c == '' && Number(this.invItemsList[indx].Discount_Number__c) > 0) {
                this.showToastNotification('Invalid Discount', 'Discount cant be higher than the Due Amount', 'error');
                this.invItemsList[indx].Discount_Number__c = null;
            } else if (Number(this.invItemsList[indx].Discount_Number__c) > Number(this.invItemsList[indx].Due_Amount_Number__c)) {
                this.showToastNotification('Invalid Discount', 'Discount cant be higher than the Due Amount', 'error');
                this.invItemsList[indx].Discount_Number__c = null;
            }
        }
    }

    showToastNotification(title, msg, variant) {
        const evt = new ShowToastEvent({
            'title': title,
            'message': msg,
            'variant': variant,
            mode: 'sticky',
        });
        this.dispatchEvent(evt);
    }

    // added by Amay
    configureForAdvance() {
        this.advanceMode = true;
        this.disableCustomerUnitField = true;
        getConfigurationForAdvance({ 'advId': this.advanceId }).then((data) => {
            console.log('check data', data);
            if (data != null) {
                this.customerUnitValue = data.customerUnit;
                this.salesBookingId = data.salesBooking;
                this.oUnitId = data.operatingUnitId;
                this.invoiceCategoryValue = 'Advance';
                console.log('check data ', data.currencyVal);
                this.currencyValue = data.currencyVal;
                if (data.currencyVal.includes('OMR')) {
                    this.StepDecimal = "0.001";
                } else {
                    this.StepDecimal = "0.01";
                    if (data.currencyVal.includes('SAR')) {
                        this.itemDesDisable = true;
                    } else {
                        this.itemDesDisable = false;
                    }
                }
                this.paymentLineItemsValueSet = [];
                this.advVATRate = data.vatRate;
                this.unallocatedAmount = data.unallocatedAmount;
                this.amountInProjectCurrency = data.amountInProjectCurrency;
                console.log('Check paymentLineItemsValueSet populateing >>> ', data.lstPaymentLineItems.lenght);
                if (data.lstPaymentLineItems.lenght > 0) {
                    data.lstPaymentLineItems.forEach((pl) => {
                        this.paymentLineItemsValueSet.push({ 'label': pl.Installment__c, 'value': pl.Id });
                        this.pliMap.set(pl.Id, pl);
                    });
                }
                //this.paymentLineItemsValueSet.push({'label' : 'Other Charges', 'value' : 'Other Charges'});
                console.log('data.amountInProjectCurrency ::::: ' + JSON.stringify(data.amountInProjectCurrency));
                console.log('pliMap ::::: ' + JSON.stringify(this.pliMap));
                if (this.customerUnitValue != null && this.customerUnitValue != undefined) {
                    this.getInstallments();
                }
                console.log('ouId ', this.oUnitId);
                if (this.oUnitId) {
                    this.checkIfPeriodIsOpen(this.glDateValue, this.oUnitId);
                }
            } else if (data == null) {

            }
            this.loading = false;
        }).catch((error) => {
            console.log('Error ', error);
        });
    }

    //added by Jhilik
    configureForReceipt() {
        this.disableCustomerUnitField = true;
        getConfigurationForReceipt({ 'receiptId': this.receiptId }).then((data) => {
            console.log('check data', data);
            if (data != null) {
                this.customerUnitValue = data.customerUnit;
                this.salesBookingId = data.salesBooking;
                this.oUnitId = data.operatingUnitId;
                this.invoiceCategoryValue = 'Actual';
                console.log('check data ', data.currencyVal);
                this.currencyValue = data.currencyVal;
                if (data.currencyVal.includes('OMR')) {
                    this.StepDecimal = "0.001";
                } else {
                    this.StepDecimal = "0.01";
                    if (data.currencyVal.includes('SAR')) {
                        this.itemDesDisable = true;
                    } else {
                        this.itemDesDisable = false;
                    }
                }
                this.paymentLineItemsValueSet = [];
                this.advVATRate = data.vatRate;
                this.unallocatedAmount = data.unallocatedAmount;
                this.amountInProjectCurrency = data.amountInProjectCurrency;
                if (data.lstPaymentLineItems.length > 0) {
                    data.lstPaymentLineItems.forEach((pl) => {
                        this.paymentLineItemsValueSet.push({ 'label': pl.Installment__c, 'value': pl.Id });
                        this.pliMap.set(pl.Id, pl);
                    });
                }
                //this.paymentLineItemsValueSet.push({'label' : 'Other Charges', 'value' : 'Other Charges'});
                if (this.customerUnitValue != null && this.customerUnitValue != undefined) {
                    this.getInstallments();
                }
                console.log('ouId ', this.oUnitId);
                if (this.oUnitId) {
                    this.checkIfPeriodIsOpen(this.glDateValue, this.oUnitId);
                }
            } else if (data == null) {

            }
            this.loading = false;
        }).catch((error) => {
            console.log('Error ', error);
        });
        //this.configureForSalesBooking();
    }

    handlePaymentLineItemChangedForAdvance(event) {
        console.log('Event value', event.detail.value);
        this.selectedPaymentTerm = event.detail.value;
        let selectVal = event.detail.value;
        console.log('select:', selectVal);
        if (selectVal === 'Other Charges') {
            this.configureForSalesBooking();
            if (this.mapOtherChargesAmount.size > 0 && !this.isProformaCategory) {//added by Rushdaon 4-09-2024
                this.mapOtherChargesAmount.forEach((val, k) => {
                    console.log('Filling item type ', k);
                    this.itemTypeList.push({ 'label': k, 'value': k });
                });
            }

            this.invItemsList = [];
            let invoiceItem = {
                'Item_Type__c': null,
                'Paid_Amount__c': null,
                'VAT__c': this.mode == 'generic' ? 5 : null,
                'Discount_Number__c': null,
                'Due_Amount_Number__c': null,
                'Description__c': null,
                'Invoice__c': null,
                'index': this.invItemsList.push.length
            };
            this.invItemsList.push(invoiceItem);
            this.lineItemDisable = false;
            this.advInstalmentSelected = false;
            this.showDueAmount = true;
        } else if (this.pliMap.has(selectVal)) {
            if (this.advanceMode == true || this.mode == 'advance') {
                this.advInstalmentSelected = true;
            }
            this.itemTypeList = [{ label: 'Installment', value: 'Installment' }];
            this.addInvoiceItemsByPaymentTerm(this.pliMap.get(event.detail.value));
            if (this.invItemsList.length > 0) {
                this.lineItemDisable = true;
            }
            if (this.pliMap.get(event.detail.value).Payment_Date__c) {
                this.dueDate = this.dueInvoiceDate(this.pliMap.get(event.detail.value).Payment_Date__c);
                this.dueDateDisabled = true;
            } else {
                this.dueDateDisabled = false;
                this.dueDate = null;
            }
            this.showDueAmount = false;
            this.checkIfInstallmentisFullyInvoiced(selectVal);
        } else if (this.customerUnitOtherChargesMap.has(selectVal)) {//added by Rushda on 04/09/2024
            console.log('inside other charge else if');
            this.invItemsList = [];
            let invoiceItem = {
                'Item_Type__c': null,
                'Paid_Amount__c': null,
                'VAT__c': null,
                'Discount_Number__c': null,
                'Due_Amount_Number__c': null,
                'Description__c': null,
                'Invoice__c': null,
                'index': this.invItemsList.push.length
            };
            this.invItemsList.push(invoiceItem);
            this.advInstalmentSelected = false;
            this.lineItemDisable = false;
            this.showDueAmount = false;
            this.itemTypeList = [];
            if (this.chargesIdOtherChargesLineMap.size > 0 && this.chargesIdOtherChargesLineMap.has(selectVal)) {
                let chargeLineItemSet = this.chargesIdOtherChargesLineMap.get(selectVal);
                for (let chargeLineItem of chargeLineItemSet) {
                    if (this.customerOtherChargesLinesMap.size > 0 && this.customerOtherChargesLinesMap.has(chargeLineItem)) {
                        this.itemTypeList.push({ 'label': this.customerOtherChargesLinesMap.get(chargeLineItem).Payment_Milestone_Name__c, 'value': chargeLineItem });
                    }
                }
            }
            console.log('advance item type list', JSON.stringify(this.itemTypeList));
        }

    }

    handlePaymentLineItemChangedForReceipt(event) {
        this.selectedPaymentTerm = event.detail.value;
        let selectVal = event.detail.value;
        console.log('select:', selectVal);
        if (selectVal === 'Other Charges') {
            this.configureForSalesBooking();
            if (this.mapOtherChargesAmount.size > 0 && !this.isProformaCategory) {//added by Rushdaon 4-09-2024
                this.mapOtherChargesAmount.forEach((val, k) => {
                    console.log('Filling item type ', k);
                    this.itemTypeList.push({ 'label': k, 'value': k });
                });
            }
            this.invItemsList = [];
            let invoiceItem = {
                'Item_Type__c': null,
                'Paid_Amount__c': null,
                'VAT__c': this.mode == 'generic' ? 5 : null,
                'Discount_Number__c': null,
                'Due_Amount_Number__c': null,
                'Description__c': null,
                'Invoice__c': null,
                'index': this.invItemsList.push.length
            };
            this.invItemsList.push(invoiceItem);
            this.lineItemDisable = false;
            this.instalmentSelected = false;
            this.showDueAmount = true;
        } else if (this.pliMap.has(selectVal)) {
            if (this.receiptMode == true || this.mode == 'receipt') {
                this.instalmentSelected = true;
            }
            this.itemTypeList = [{ label: 'Installment', value: 'Installment' }];
            this.addInvoiceItemsByPaymentTerm(this.pliMap.get(event.detail.value));
            if (this.invItemsList.length > 0) {
                this.lineItemDisable = true;
            }
            console.log('instalmentSelected ::::: ' + this.instalmentSelected);
            if (this.pliMap.get(event.detail.value).Payment_Date__c) {
                this.dueDate = this.dueInvoiceDate(this.pliMap.get(event.detail.value).Payment_Date__c);
                this.dueDateDisabled = true;
            } else {
                this.dueDateDisabled = false;
                this.dueDate = null;
            }
            this.showDueAmount = false;
            this.checkIfInstallmentisFullyInvoiced(selectVal);
        } else if (this.customerUnitOtherChargesMap.has(selectVal)) {//added by Rushda on 04/09/2024
            console.log('inside other charge else if');
            this.invItemsList = [];
            let invoiceItem = {
                'Item_Type__c': null,
                'Paid_Amount__c': null,
                'VAT__c': null,
                'Discount_Number__c': null,
                'Due_Amount_Number__c': null,
                'Description__c': null,
                'Invoice__c': null,
                'index': this.invItemsList.push.length
            };
            this.invItemsList.push(invoiceItem);
            this.instalmentSelected = false;
            this.lineItemDisable = false;
            this.showDueAmount = false;
            this.itemTypeList = [];
            if (this.chargesIdOtherChargesLineMap.size > 0 && this.chargesIdOtherChargesLineMap.has(selectVal)) {
                let chargeLineItemSet = this.chargesIdOtherChargesLineMap.get(selectVal);
                for (let chargeLineItem of chargeLineItemSet) {
                    if (this.customerOtherChargesLinesMap.size > 0 && this.customerOtherChargesLinesMap.has(chargeLineItem)) {
                        this.itemTypeList.push({ 'label': this.customerOtherChargesLinesMap.get(chargeLineItem).Payment_Milestone_Name__c, 'value': chargeLineItem });
                    }
                }
            }
        }
    }


    handlePaymentLineItemChangedForBooking(event) {
        this.selectedPaymentTerm = event.detail.value;
        let selectVal = event.detail.value;
        console.log('select:', selectVal);
        if (selectVal === 'Other Charges') {
            console.log('inside the other charges');
            this.configureForSalesBooking();
            if (this.mapOtherChargesAmount.size > 0 && !this.isProformaCategory) {//added by Rushdaon 4-09-2024
                this.mapOtherChargesAmount.forEach((val, k) => {
                    console.log('Filling item type ', k);
                    this.itemTypeList.push({ 'label': k, 'value': k });
                });
            }
            this.invItemsList = [];
            let invoiceItem = {
                'Item_Type__c': null,
                'Paid_Amount__c': null,
                'VAT__c': this.mode == 'generic' ? 5 : null,
                'Discount_Number__c': null,
                'Due_Amount_Number__c': null,
                'Description__c': null,
                'Invoice__c': null,
                'index': this.invItemsList.push.length
            };
            this.invItemsList.push(invoiceItem);
            this.sbInstalmentSelected = false;
            this.lineItemDisable = false;
            this.showDueAmount = true;
        } else if (this.pliMap.has(selectVal)) {
            if (this.salesBookingMode == true || this.mode == 'salesBooking') {
                this.sbInstalmentSelected = true;
            }
            this.itemTypeList = [{ label: 'Installment', value: 'Installment' }];
            console.log('inside else');
            console.log('invoiceListBefore', JSON.stringify(this.invItemsList));
            this.addInvoiceItemsByPaymentTerm(this.pliMap.get(event.detail.value));
            console.log('invoiceListAfter', JSON.stringify(this.invItemsList));
            if (this.invItemsList.length > 0) {
                this.lineItemDisable = true;
            }
            if (this.pliMap.get(event.detail.value).Payment_Date__c != null && this.pliMap.get(event.detail.value).Payment_Date__c != undefined && this.pliMap.get(event.detail.value).Payment_Date__c != '') {
                this.dueDate = this.dueInvoiceDate(this.pliMap.get(event.detail.value).Payment_Date__c);
                this.dueDateDisabled = true;
            } else {
                this.dueDate = null;
                this.dueDateDisabled = false;
            }
            this.showDueAmount = true;
            this.checkIfInstallmentisFullyInvoiced(selectVal);
        } else if (this.customerUnitOtherChargesMap.has(selectVal)) {//added by Rushda on 04/09/2024
            console.log('inside other charge else if');
            this.invItemsList = [];
            let invoiceItem = {
                'Item_Type__c': null,
                'Paid_Amount__c': null,
                'VAT__c': null,
                'Discount_Number__c': null,
                'Due_Amount_Number__c': null,
                'Description__c': null,
                'Invoice__c': null,
                'index': this.invItemsList.push.length
            };
            this.invItemsList.push(invoiceItem);
            this.sbInstalmentSelected = false;
            this.lineItemDisable = false;
            this.showDueAmount = true;
            this.itemTypeList = [];
            console.log('reached chargeIdMap');
            console.log('chargesIdOtherChargesLineMap ', this.chargesIdOtherChargesLineMap);
            if (this.chargesIdOtherChargesLineMap.size > 0 && this.chargesIdOtherChargesLineMap.has(selectVal)) {
                console.log('inside chargesIdOtherChargesLineMap');
                let chargeLineItemSet = this.chargesIdOtherChargesLineMap.get(selectVal);
                for (let chargeLineItem of chargeLineItemSet) {
                    if (this.customerOtherChargesLinesMap.size > 0 && this.customerOtherChargesLinesMap.has(chargeLineItem)) {
                        this.itemTypeList.push({ 'label': this.customerOtherChargesLinesMap.get(chargeLineItem).Payment_Milestone_Name__c, 'value': chargeLineItem });
                    }
                }
            }
        }
        //this.advanceMode = true;
        //this.addInvoiceItemsByPaymentTerm(this.pliMap.get(event.detail.value));


        /*if(!(this.pliMap.get(event.detail.value).Payment_Date__c)){
            this.dueDateDisabled = false;
            let today = new Date();
            let y = today.getFullYear();
            let d = String(today.getDate()).padStart(2, '0');
            let m = String(today.getMonth() + 1).padStart(2, '0');
            this.dueDate = y+'-'+m+'-'+d;
        }*/
    }

    handleChangeOnDueDate(event) {
        this.dueDate = event.detail.value;
    }
    deriveDueAmountNumber(pli) {
        if (!this.salesBookingMode && !this.isProformaCategory) {
            if (this.advVATRate > 0.00) {
                if (pli.Balance_to_Pay__c < this.unallocatedAmount) {
                    return (100 * pli.Balance_to_Pay__c) / (100 + this.advVATRate);
                } else if (pli.Balance_to_Pay__c >= this.unallocatedAmount) {
                    return (100 * this.unallocatedAmount) / (100 + this.advVATRate);
                }
            } else {
                if (pli.Balance_to_Pay__c < this.unallocatedAmount) {
                    return pli.Balance_to_Pay__c;
                } else {
                    return this.unallocatedAmount;
                }
            }
        }
        if (this.salesBookingMode && !this.isProformaCategory) {
            if (this.advVATRate > 0.00) {
                return (100 * pli.Balance_to_Pay__c) / (100 + this.advVATRate);
                /* if(pli.Balance_to_Pay__c < pli.Due_Amount_Number__c){
                     return (100*pli.Balance_to_Pay__c)/(100+this.advVATRate);
                }else if(pli.Balance_to_Pay__c >= pli.Due_Amount_Number__c){
                     return (100*pli.Due_Amount_Number__c)/(100+this.advVATRate);
                } */
            } else {
                return pli.Balance_to_Pay__c;
                /*  if(pli.Balance_to_Pay__c < pli.Due_Amount_Number__c){
                     return pli.Balance_to_Pay__c;
                 }else{
                     return pli.Due_Amount_Number__c;
                 } */
            }
        }
    }

    deriveCharegeDueAmountNumber(val) {
        if (!this.salesBookingMode && !this.isProformaCategory) {
            if (this.customerOtherChargesLinesMap.has(val) && this.customerOtherChargesLinesMap.get(val).Additional_Charges__r.VAT_Rate__c != null && this.customerOtherChargesLinesMap.get(val).Additional_Charges__r.VAT_Rate__c > 0.00) {
                let amt = this.customerOtherChargesLinesMap.get(val).Amount__c + ((this.customerOtherChargesLinesMap.get(val).Amount__c) * (this.customerOtherChargesLinesMap.get(val).Additional_Charges__r.VAT_Rate__c / 100));
                if (amt < this.unallocatedAmount) {
                    return this.customerOtherChargesLinesMap.get(val).Amount__c;
                } else if (amt >= this.unallocatedAmount) {
                    return (100 * this.unallocatedAmount) / (100 + this.customerOtherChargesLinesMap.get(val).Additional_Charges__r.VAT_Rate__c);
                }
            } else {
                if (this.customerOtherChargesLinesMap.get(val).Amount__c < this.unallocatedAmount) {
                    return this.customerOtherChargesLinesMap.get(val).Amount__c;
                } else {
                    return this.unallocatedAmount;
                }
            }
        }
        if (this.salesBookingMode && !this.isProformaCategory) {
            return this.customerOtherChargesLinesMap.get(val).Amount__c;
        }
    }

    addInvoiceItemsByPaymentTerm(pli) {
        this.invItemsList = [];
        console.log('test ', pli.Balance_to_Pay__c);
        console.log('due amount ', this.deriveDueAmountNumber(pli));
        console.log('vat amount ', this.advVATRate);
        console.log('unallocatedAmount  ', this.unallocatedAmount);
        let invoiceItem = {
            'Item_Type__c': 'Installment',
            'Paid_Amount__c': (pli.Balance_to_Pay__c < this.unallocatedAmount) ? pli.Balance_to_Pay__c : this.unallocatedAmount,
            'Due_Amount_Number__c': (this.StepDecimal == "0.001") ? (this.deriveDueAmountNumber(pli)).toFixed(3) : (this.deriveDueAmountNumber(pli)).toFixed(2),
            'VAT__c': this.advVATRate,
            'Discount_Number__c': 0,
            'Description__c': '',
            'Invoice__c': null,
            'index': this.invItemsList.push.length,
            'installmentDueAmount': pli.Balance_to_Pay__c//Due_Amount_Number__c//this.amountInProjectCurrency 
        };
        console.log('itemType11:', invoiceItem.Item_Type__c);
        this.invItemsList.push(invoiceItem);
        if ((this.mode == 'advance' || this.mode == 'receipt') && invoiceItem.Paid_Amount__c == 0) {
            this.showToastNotification('Error', 'Invoice is already created for full amount paid against this receipt/advance.', 'error');
            this.disableSaveButton = true;
        }
        console.log('itemType11array:', JSON.stringify(this.invItemsList[0].Item_Type__c));
    }

    configureForSalesBooking() {
        console.log('Sale bookin config start');
        //this.salesBookingMode = true;
        this.disableVATField = true;
        console.log('this.customerUnitValue ::::: ' + this.customerUnitValue);
        getVatMemoLineMap({
            'salesBookingId': this.salesBookingId,
            'customerUnitId': this.customerUnitValue
        }).then((data) => {
            if (data) {
                console.log('got the map', data);
                //this.mapMemolineToVat = new Map(Object.entries(data.mapMemolineToVat));
                this.mapMemolineToVat = new Map(Object.entries(data.mapMemolineToVat || {}));
                console.log('Initialized mapMemolineToVat with', this.mapMemolineToVat.size, 'entries');
                console.log('Map keys:', [...this.mapMemolineToVat.keys()]);
                console.log('Map values:', [...this.mapMemolineToVat.values()]);
                console.log('got the map mapMemolineToVat>>', JSON.stringify(this.mapMemolineToVat));
                this.mapOtherChargesAmount = new Map(Object.entries(data.mapOtherCharges));
                this.itemTypeList = [];
                if (this.isProformaCategory == true || this.isActual == true) {
                    //this.itemTypeList.push({'label' : 'Installment','value': 0});
                    //added by rushda - proforma case - other charges created from other charge record only
                    // if(this.mapOtherChargesAmount.size() > 0){
                    this.mapOtherChargesAmount.forEach((val, k) => {
                        console.log('1Filling item type ', k);
                        this.itemTypeList.push({ 'label': k, 'value': k });
                    });
                    // }

                    //JAy addedd
                    //  if(this.mapMemolineToVat.size() > 0){
                    this.mapMemolineToVat.forEach((val, k) => {
                        console.log('2Filling item type ', k);
                        this.itemTypeList.push({ 'label': k, 'value': k });
                    });
                    // }
                }
                // if(this.mapMemolineToVat.size() > 0){
                //commented by Rushda
                //   this.mapOtherChargesAmount.forEach((val, k)=>{
                //       console.log('Filling item type ', k);
                //       this.itemTypeList.push({'label' : k,'value': k});
                //      });//commented by Rushda
                //     }//else{
                //      this.itemTypeList = [];
                //  }


                this.lstCustomerUnits = data.lstCustomerUnits;

                if (this.lstCustomerUnits != null && this.lstCustomerUnits.length == 1) {
                    this.customerUnitValue = this.lstCustomerUnits[0].Id;
                    this.disableCustomerUnitField = true;
                    //this.configureForSalesBooking();
                }
                console.log('vat map', this.mapMemolineToVat);
                console.log('charges map', this.mapOtherChargesAmount);
            }
        }).catch((error) => {
            console.log('Error while retrriving map ', error);
        });
    }
    isPaymentPlan(label) {
        return (label || '').toLowerCase().includes('installment') ||
            (label || '').toLowerCase().includes('payment plan');
    }

    getLabelForValue(list, value) {
        const opt = (list || []).find(o => o.value === value);
        return opt?.label ?? value;
    }

    vatFromMap(label) {
        if (!label) return 0;
        const key = label.trim();
        return this.mapMemolineToVat?.get(key) ?? 0;
    }

    handleRowSelection(event) {
        const selectedRows = event.detail.selectedRows;
        this.selectedIds = selectedRows.map(row => row.Id);
        console.log('Selected Record Ids @@@: ', this.selectedIds);
        this.selectedRecordsCount = selectedRows.length;
        this.selectedAmountTotal = selectedRows.reduce(
            (sum, row) => sum + (parseFloat(row.dueAmount) || 0),
            0
        ).toFixed(2);
    }

    handleSalesBookingChange(event) {
        this.salesBookingId = event.target.value;
        console.log('Selected Sales Booking Id:', this.salesBookingId);

        if (this.salesBookingId) {
            this.fetchLatestCustomerUnit();
        } else {
            this.customerUnitValue = null;
        }
    }

    fetchLatestCustomerUnit() {
        getLatestCustomerUnit({ salesBookingId: this.salesBookingId })
            .then(result => {
                if (result) {
                    this.customerUnitValue = result.Id;
                    console.log('Latest Customer Unit:', JSON.stringify(this.customerUnitValue));
                } else {
                    this.customerUnitValue = null;
                    console.log('No Customer Unit found for this Sales Booking');
                }
            })
            .catch(error => {
                console.error('Error fetching Customer Unit:', error);
            });
    }
}