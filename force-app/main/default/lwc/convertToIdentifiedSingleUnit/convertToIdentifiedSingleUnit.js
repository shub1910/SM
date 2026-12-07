import { LightningElement, api, track, wire} from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import getCustomerUnit from '@salesforce/apex/ConvertReceiptToIdentified.getCustomerUnit';
import updateReceiptToIdentified from '@salesforce/apex/ConvertReceiptToIdentified.updateReceiptToIdentified';
import validateSR_Exists from '@salesforce/apex/ConvertReceiptToIdentified.validateSR_Exists';
import highRiskError from '@salesforce/label/c.High_Risk_Customer_Warning';
import terminationRestrictionMsg from '@salesforce/label/c.Financial_Transaction_Restriction_Msg';
import RECEIPT_OBJECT from '@salesforce/schema/Receipt__c';
import MODE_OF_PAYMENT_FIELD from '@salesforce/schema/Receipt__c.Mode_of_Payment__c';
import CROSSED_UNIDENTIFIED_LIMIT_FIELD from '@salesforce/schema/Receipt__c.Crossed_Unidentified_Limit__c';
import CHARGES_FIELD from '@salesforce/schema/Receipt__c.Charges_Born_By_Customer__c';
import getServiceChargePercent from '@salesforce/apex/NewReceiptPageController.getServiceChargePercent';
import getMetadataFieldValues from '@salesforce/apex/NewReceiptPageController.getMetadataValue';
import getThirdPartyMOP from '@salesforce/apex/NewReceiptPageController.getThirdPartyMOP';

export default class ConvertToIdentifiedSingleUnit extends LightningElement {
    @api recordId;
    customerName = '';
    showCustomerName = false;
    customerUnitId = '';
    inventoryId = '';
    customerUnit;
    showError = false;
    errorMessage = '';
    disableSave = false;
    @track onlyUAEBasedCheck = false;
    onlyUAEBasedError = highRiskError;
    @track isLoading = false;
   @track isChargesBornByCustomer = '';
    @track serviceChargePercent = '';
    @track modeOfPayment = ''; 
    @track crossedUnidentifiedLimit = false;
    @track chargesOptions = []; 
    @track receiptRecordTypeId = '';
    // Added By Akshay - START
    @track isThirdParty = '';
    @track thirdPartyCustomerName = '';
    @track thirdPartyOptions = [
        { label: 'Yes', value: 'Yes' },
        { label: 'No', value: 'No' }
    ];
    
    // Added By Akshay - END
    policyDate;
    isWithinCCAutoPolicyDate = false;
    thirdPartyMops = [];

    @wire(getRecord, { recordId: '$recordId', fields: [MODE_OF_PAYMENT_FIELD, CROSSED_UNIDENTIFIED_LIMIT_FIELD] })
    wiredReceipt({ error, data }) {
        if (data) {
            this.modeOfPayment = getFieldValue(data, MODE_OF_PAYMENT_FIELD);
            this.crossedUnidentifiedLimit = getFieldValue(data, CROSSED_UNIDENTIFIED_LIMIT_FIELD) === true;
        }
    }

    @wire(getObjectInfo, { objectApiName: RECEIPT_OBJECT })
    wiredObjectInfo({ data }) {
        if (data) this.receiptRecordTypeId = data.defaultRecordTypeId;
    }

    @wire(getPicklistValues, { recordTypeId: '$receiptRecordTypeId', fieldApiName: CHARGES_FIELD })
    wiredPicklist({ data }) {
        if (data) {
            this.chargesOptions = data.values.map(opt => ({ label: opt.label, value: opt.value }));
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

    @wire(getThirdPartyMOP, { developerName: 'Third_Party_MOP' })
    wiredMops({ data, error }) {
        if (data) {
            this.thirdPartyMops = data.map((v) => v.toLowerCase());
        } else if (error) {
            console.error('AppSetting load failed', error);
            this.thirdPartyMops = [];
        }
    }

    /*get isCreditCard() {
        return this.modeOfPayment === 'Credit Card';
    }*/
    get isCreditCardOrEPortal() {
        return this.modeOfPayment === 'Credit Card' || this.modeOfPayment === 'E-Portal';
    }

    get isThirdPartyMop() {
        if (!this.modeOfPayment) {
            return false;
        }
        return this.thirdPartyMops.includes(this.modeOfPayment.trim().toLowerCase());
    }

    get showThirdPartySelection() {
        return this.isThirdPartyMop && !this.crossedUnidentifiedLimit;
    }

    get showThirdPartyNameInput() {
        return this.showThirdPartySelection && this.isThirdParty === 'Yes';
    }

    handlePicklistChange(event) {
        this.isChargesBornByCustomer = event.detail.value;
    }

     //Changes till here

    @wire(getServiceChargePercent)
    wiredServiceCharge({ error, data }) {
        if (data) {
            this.serviceChargePercent = data;
        } else if (error) {
            console.error('Error fetching metadata:', error);
        }
    }

    displayInfoForInventory = {
        primaryField: "Unit_Code__c",
        additionalFields: ["Unit_Type__c"],
    };

    matchingInfo = {
        primaryField: { fieldPath: "Unit_Code__c" },
        additionalFields: [{ fieldPath: "Unit_Type__c" }]
    };

    displayInfoForCustomerUnit = {
        primaryField: "Name",
        additionalFields: ["Sales_Booking__r.Name", "Unit_Type__c", "Customer_Unit_Code__c"],
    };

    filter = {
        criteria: [{
            fieldPath: 'Unit_Active__c',
            operator: 'eq',
            value: 'Yes',
        }]
    };

    handleCustomerUnitChange(event) {
        debugger;
        this.customerUnitId = event.detail.recordId;
        //this.customerName = event.target.value;
        console.log('this.customerUnitId ::::: ' + this.customerUnitId);
        if (!!this.customerUnitId) {
            this.fetchCustomerUnit();
        } else {
            this.customerName = '';
            this.errorMessage = '';
        }
    }

    handleUnitNumberChange(event) {
        this.inventoryId = event.detail.recordId;
        //this.unitNumber = event.target.value;
        console.log('this.inventoryId ::::: ' + this.inventoryId);
        this.fetchCustomerUnit();
    }

    fetchCustomerUnit() {
        //debugger;
        //if(this.accountId != ''){
        getCustomerUnit({ 'customerUnitId': this.customerUnitId })
            .then((result) => {
                console.log('check result ==>', result);
                console.log(result.Sales_Booking__r.Deal_Submission_Date__c);
                console.log(this.policyDate);
                const dealSubmissionDate = new Date(result.Sales_Booking__r.Deal_Submission_Date__c);
                if(dealSubmissionDate < this.policyDate) {
                    this.isWithinCCAutoPolicyDate = true;
                    console.log(this.isWithinCCAutoPolicyDate);
                }
                if(result.Block_Financial_Transactions__c) {
                    this.customerName = '';
                    this.showCustomerName = false;
                    this.showError = true;
                    this.errorMessage = terminationRestrictionMsg;
                    this.disableSave = true;
                    this.onlyUAEBasedCheck = result?.Sales_Booking__r?.Only_UAE_based_Bank_Transfer_Cheque__c;
                    console.log('@78', this.onlyUAEBasedCheck);
                }
                else if (!!result.Account__c) {
                    this.customerName = result.Account__r.Name;
                    this.showCustomerName = true;
                    this.customerUnit = result;
                    this.showError = false;
                    this.errorMessage = '';
                    this.disableSave = false;
                    this.onlyUAEBasedCheck = result?.Sales_Booking__r?.Only_UAE_based_Bank_Transfer_Cheque__c;
                    console.log('@77', this.onlyUAEBasedCheck);
                } else {
                    this.customerName = '';
                    this.showCustomerName = false;
                    this.showError = true;
                    this.errorMessage = 'Customer is not present on this unit.';
                    this.disableSave = true;
                    this.onlyUAEBasedCheck = result?.Sales_Booking__r?.Only_UAE_based_Bank_Transfer_Cheque__c;
                    console.log('@85', this.onlyUAEBasedCheck);
                }
            }
            ).catch((error) => {
                console.log('error from ', error);
                this.customerName = '';
                this.showCustomerName = false;
                this.showError = true;
                this.errorMessage = error;
                this.disableSave = true;
            });
        //}
    }


    @api
    handleSubmit() {
        if (this.showThirdPartySelection && !this.isThirdParty) {
            this.showToastAlert('error', 'Please select Third Party option');
            return;
        }
        if (this.showThirdPartySelection && this.isThirdParty === 'Yes' && !this.thirdPartyCustomerName?.trim()) {
            this.showToastAlert('error', 'Please enter Third Party Name');
            return;
        }
        if (this.isCreditCardOrEPortal && !this.isChargesBornByCustomer && this.isWithinCCAutoPolicyDate == true) {
            this.showToastAlert('error', 'Please select Charges Born By Customer');
            return;
        }
        this.SRCount = validateSR_Exists({ receiptId: this.recordId });
        if(this.SRCount.length > 0)
        {
            this.errormsg = 'You can\'t create SR because active SR(Receipt under Due Diligence) already exist';
            return;
        }
        this.isLoading = true;
        const thirdPartyStatus = this.showThirdPartySelection ? this.isThirdParty : 'No';
        const thirdPartyCustomerName = thirdPartyStatus === 'Yes' ? this.thirdPartyCustomerName?.trim() : null;
        if (this.customerUnit) {
            updateReceiptToIdentified({ 'receiptId': this.recordId, 'customerUnitRec': this.customerUnit, 
            'serviceChargePercent': this.serviceChargePercent, 'isChargesBornByCustomer': this.isChargesBornByCustomer, 'thirdPartyStatus': thirdPartyStatus,
            'thirdPartyCustomerName': thirdPartyCustomerName})
                .then((result) => {
                    console.log('check result on submit', result);
                    this.isLoading = false;
                    if (result.responseMsg == 'success') {
                        console.log('result :::::' + result);
                        //this.errorMessage = result.successOrErrorMsg;
                        this.showToastAlert('success', result.successOrErrorMsg);
                        this.dispatchEvent(new CustomEvent('colsemodal', {
                            detail: true
                        }));
                        //this.dispatchEvent(new CloseActionScreenEvent());
                        //this.navigateToRecordPage();
                    } else {
                        this.isLoading = false;
                        console.log('error > ', result);
                        let errorMessage ='';
                        if(result.successOrErrorMsg.includes('FIELD_CUSTOM_VALIDATION_EXCEPTION')){
                           let index =result.successOrErrorMsg.indexOf('FIELD_CUSTOM_VALIDATION_EXCEPTION');
                           let e1 =result.successOrErrorMsg.substring(index+35);
                           let e2 =e1.replace('.: []','').replace('[]','');
                           errorMessage =e2;
                        }else{
                           errorMessage=result.successOrErrorMsg;
                        }
                        this.showToastAlert('error', errorMessage);
                    }
                }
                ).catch((error) => {
                    this.isLoading = false;
                    this.showToastAlert('error', 'Receipt record could not be updated. Please contact system administrator.');
                });
        } else {
            this.isLoading = false;
            this.showToastAlert('error', 'Customer is not present on this unit.');
        }
    }

    navigateToRecordPage() {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'Receipt__c',
                actionName: 'view'
            }
        });
    }

    showToastAlert(type, msg) {
        const evt = new ShowToastEvent({
            message: msg,
            variant: type,
        });
        this.dispatchEvent(evt);
        setTimeout(() => {window.location.reload()},2000)
    }
    handleCheckboxChange(event) {
        this.isChargesBornByCustomer = event.target.checked;
    }

    // Added By Akshay - START
    handleThirdPartyChange(event) {
        this.isThirdParty = event.detail.value;
        if (this.isThirdParty !== 'Yes') {
            this.thirdPartyCustomerName = '';
        }
    }

    handleThirdPartyNameChange(event) {
        this.thirdPartyCustomerName = event.detail.value;
    }
    // Added By Akshay - END

}
