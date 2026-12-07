import { LightningElement, wire, track, api } from 'lwc';
import getPicklistValueSet from '@salesforce/apex/BuyerDetailsLwcController.getPicklistValueSet';
import getPopCases from '@salesforce/apex/BuyerDetailsLwcController.getPopCases';
import getPaymentLineItems from '@salesforce/apex/BuyerDetailsLwcController.getPaymentLineItems';
import getDocumentsToUpload from '@salesforce/apex/BuyerDetailsLwcController.getDocumentsToUpload';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import createBuyer from '@salesforce/apex/BuyerDetailsLwcController.createBuyer';
import saveDraft from '@salesforce/apex/BuyerDetailsLwcController.saveDraft';
import getExistingBuyers from '@salesforce/apex/BuyerDetailsLwcController.getExistingBuyers';
import getDraftBuyersDetails from '@salesforce/apex/BuyerDetailsLwcController.getDraftBuyersDetails';
import getDependantValuesOfRequestSubType from '@salesforce/apex/BuyerDetailsLwcController.getDependantValuesOfRequestSubType';
import getDependantValuesOfPlatformSource from '@salesforce/apex/BuyerDetailsLwcController.getDependantValuesOfPlatformSource';
import getDependantValuesOfChannel from '@salesforce/apex/BuyerDetailsLwcController.getDependantValuesOfChannel';
import deleteFileFromApex from '@salesforce/apex/BuyerDetailsLwcController.deleteFileBK';
import createBuyers from '@salesforce/apex/BuyerDetailsLwcController.createBuyers';
import uploadFile from '@salesforce/apex/BuyerDetailsLwcController.uploadFile';
import fetchMetadataFldMapping from '@salesforce/apex/BuyerDetailsLwcController.fetchMetadataFldMapping';
import deleteCaseIfNew from '@salesforce/apex/BuyerDetailsLwcController.deleteCaseIfNew';

import createCase from '@salesforce/apex/BuyerDetailsLwcController.createCase';
import LightningConfirm from 'lightning/confirm';


import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';

import { getObjectInfo, getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import CASE_OBJ from '@salesforce/schema/Case';
import BUYER_OBJ from '@salesforce/schema/Buyer__c';
import CITY_FIELD from '@salesforce/schema/Buyer__c.AllCities__c';
import MB_COUNTRY_CODE from '@salesforce/schema/Buyer__c.Mobile_Country_Code__c';
import REQ_SUB_TYPE from '@salesforce/schema/Case.Request_Sub_Type__c';
import HANDOWER from '@salesforce/schema/Case.HandoverStatus__c';

import COMP_REG_TYPE from '@salesforce/schema/Buyer__c.Company_Trade_License_Registration_Type__c';
import CORP_COUNTRY_REGISTRATION from '@salesforce/schema/Buyer__c.Country_of_Registration__c';
import fetchAraNatioanlity from '@salesforce/apex/CreateBuyersController.getArabicNationalities';



const columns = [
    {
        label: '',
        fieldName: 'disabled',
        type: 'checkbox',
        initialWidth: 30,
        typeAttributes: {
            checked: { fieldName: 'disabled' },
            disabled: { fieldName: 'disabled' }
        }
    },
    { label: 'Name', fieldName: 'Name', _disabled: false },
        { label: 'Installment', fieldName: 'Installment__c' },
        { label: 'Percentage', fieldName: 'Percent__c' },
        { label: 'Due Amount', fieldName: 'Due_Amount__c' },
        { label: 'Paid', fieldName: 'Paid__c' }
    ];



export default class BuyerDetailsLwc extends NavigationMixin(LightningElement) {

    @api accountId;
    @api recTypeId;
    @api customerUnitId;
    @api caseRecordType;
    @api cuDetails = {};

    activeSections = ['CaseDetails'];
    showSpinner = false;
    showDetails = false;
    selectedBuyerType;
    selectedBuyerCountry;
    selectedBuyerNationality;
    selectedJbCount;
    disablePrimaryFormfields = false;
    @track isCorporate = false
    isCountryResidenceIsUAE = false;
    makeBuyerDobMandatory = false;
    mapBuyerAndDocs = new Map();
    nationalityMap = new Map();
    setDlt = new Set();
    trigger = 0;
    assignmentRecTypeId;
    UJ;

    paymentLineItems = [];
    columns = columns;
    paymentLineItemIds = [];
    disabledPaymentLineItems = [];
    
    @track isFirst = true;
    @track isAssignment = false;
    @track valid = true;
    @track buyerCountryValueSet;
    @track buyerTypeValueSet;
    @track companyRegTypeValueSet;
    @track countryRegOptions;
    @track buyerNationalityValueSet;
    @track realtionTypeValueSet;
    @track jbCountValueSet;
    @track mobileCountryCodeValueSet;
    @track requestTypeValueSet = [];
    @track requestSubTypeValueSet = [];
    @track requestTypeOptions = [];
    @track reqSubTypeOptions = [];
    @track reqSubTypeContl = [];
    @track handowerValues = [];


    @track channelValueSetForPrimaryBuyer = [];
    @track platformSourceValueSetForPrimaryBuyer = [];
    @track mediumValueSetForPrimaryBuyer = [];
    @track channelValueSetForJointBuyer = [];
    @track platformSourceValueSetForJointBuyer = [];
    @track mediumValueSetForJointBuyer = [];
    @track lstJointBuyers = new Array();
    @track primaryBuyer = {};
    @track showIndivFields = false;
    @track showCorpField = false;
    @track titleValueSet = [];
    @track docList = [];
    @track docListIndividual = [];
    @track docListCorporate = [];
    @track docListAdditional = [];
    @track uploadedDocList = [];
    @track mapDoc = new Map();
    @track reqSubTypeAction = { 'showReqSubType': false };
    @track buyerPrimaryData = { 'Buyer_Type__c': 'Individual' };
    @track mapSafeToSubmit = new Map();
    @track isUnregestriedAgency = false;
    @track isregestriedAgency = false
    @track agencyDetails = {};
    @track POADetail = {};
    @track lstBuyerPOA = [{ 'docName': 'Buyer POA Certificate', 'required': true }, { 'docName': 'Buyer POA Passport', 'required': true }];
    @track lstSellerPOA = [{ 'docName': 'Seller POA Certificate', 'required': true }, { 'docName': 'Seller POA Passport', 'required': true }];
    @track showButtons = false;
    @track buyerDobValue;
    @track cseObj = {};
    @track mode;
    @track isDraftMode = false;
    allCitiesOptions = [];
    citiesController = [];
    @track pbCityOptions = [];
    @track pbMobileCC = [];
    @track caseRecord;

    @track recordPickerfilters = {};

    @track popCaseRecordTypeId = '';

    popCaseId;

    displayInfo = {
        primaryField: 'CaseNumber',
        additionalFields: ['Subject'],
    }

    matchingInfo = {
        primaryField: { fieldPath: 'CaseNumber', mode: 'contains' },
        additionalFields: [{ fieldPath: 'Subject' }],
    };

    handleCheckboxChange() { }

    // Added By Akshay - NOC Details validation message
    @track nocDetailsError = '';

    get checkboxFields() {
        const fields = [
            /*   { label: 'Remove agency available', apiName: 'RemoveAgencyAvailable__c' },
              { label: 'Remove Lead Form and CRF', apiName: 'RemoveLeadFormAndCRF__c' }, */
            /*   { label: 'No commissions internal and external', apiName: 'NoComnInternAndExtern__c' },
              { label: "PDC customer for withdraw PDC's", apiName: 'PDCCustomerForWithdrw__c' }, */
            { label: 'Accelerated payment plan?', apiName: 'Is_Accelerated_Payment_Plan_Created__c' },
            { label: 'Resale Balance Due Collection (Property)', apiName: 'Resale_Balance_Due_Collection_Property__c' },
            { label: 'Resale Balance Due Collection (Others)', apiName: 'Resale_Balance_Due_Collection_Others__c' },
            { label: 'Management Unit/JV Unit?', apiName: 'Management_Unit_JV_Unit__c' },
            { label: 'Project Handed over?', apiName: 'Project_Handed_Over__c' },
            { label: 'Unit Handed over?', apiName: 'UnitHandedOver__c' },
            { label: 'Unit Fully Paid?', apiName: 'Unit_Fully_Paid__c' },
            { label: 'Mortgage Unit', apiName: 'Mortgage_Unit__c' },
            { label: 'is PDC Booking ?', apiName: 'Is_PDC_Booking__c' },
            { label: 'Withhold PDC', apiName: 'Withhold_PDC__c' }
        ];

        return fields.map(f => ({
            ...f,
            checked: this.caseRecord?.[f.apiName] || false
        }));
    }

    // Added By Akshay - NOC Details checkbox fields
    get nocDetailFields() {
        const fields = [
            { label: 'NOC Pre-Title Deed', apiName: 'NOC_Pre_Title_Deed__c' },
            { label: 'NOC Title Deed', apiName: 'NOC_Title_Deed__c' },
            { label: 'NOC - Offplan', apiName: 'NOC_Offplan__c' },
            { label: 'NOC - Handover', apiName: 'NOC_Handover__c' }
        ];

        return fields.map(f => ({
            ...f,
            checked: this.caseRecord?.[f.apiName] || false
        }));
    }

    get hasSelectedNocDetail() {
        return this.nocDetailFields.some(field => this.caseRecord?.[field.apiName]);
    }


    get dateType() {
        if (this.buyerPrimaryData.Buyer_Type__c == 'Individual') {
            return 'Date Of Birth';
        }
        if (this.buyerPrimaryData.Buyer_Type__c == 'Corporate') {
            return 'Trade License Issue Date';
        }
    }

    get countryType() {
        if (this.buyerPrimaryData.Buyer_Type__c == 'Individual') {
            return 'Country of Residence';
        }
        if (this.buyerPrimaryData.Buyer_Type__c == 'Corporate') {
            return 'Country of Registration';
        }
    }

    get individualBuyer() {
        this.trigger = 0;
        console.log('test individualBuyer');
        if (this.buyerPrimaryData.Buyer_Type__c == 'Individual') {
            this.showIndivFields = true;
            this.showCorpField = false;
        } else {
            this.showIndivFields = false;
        }
        if (this.buyerPrimaryData.Buyer_Type__c == 'Individual' && this.disablePrimaryFormfields) {
            return true;
        } else {
            return false;
        }
    }

    get corporateBuyer() {
        this.trigger = 0;
        console.log('coportate  individualBuyer');
        if (this.buyerPrimaryData.Buyer_Type__c == 'Corporate') {
            this.showIndivFields = false;
            this.showCorpField = true;
        } else {
            this.showCorpField = false;
        }
        if (this.buyerPrimaryData.Buyer_Type__c == 'Corporate' && this.disablePrimaryFormfields) {
            return true;
        } else {
            return false;
        }
    }

    get disableAddJB() {
        console.log('no of byrs ', this.buyerPrimaryData.noOfJointBuyer);
        console.log('current  ', this.lstJointBuyers.length);
        if (this.buyerPrimaryData.noOfJointBuyer > this.lstJointBuyers.length) {
            return false;
        }
        return true;
    }

    get maxDate() {
        const today = new Date();
        let year, targetMonth, targetYear;
        if (this.dateType == 'Date Of Birth') {
            year = today.getFullYear() - 20;
            targetMonth = today.getMonth() - 4;
            if (targetMonth < 0) {
                targetMonth += 12;
                targetYear -= 1;
            }
        } else if (this.dateType == 'Trade License Issue Date') {
            year = today.getFullYear();
        }
        const month = this.dateType == 'Date Of Birth' ? String(targetMonth + 1).padStart(2, '0') : String(today.getMonth() + 1).padStart(2, '0');
        const day = String(today.getDate()).padStart(2, '0');
        let maxDate = `${year}-${month}-${day}`;
        return maxDate;
    }

    get futureExpiryDate() {
        const today = new Date();
        const futureDate = new Date(today);
        futureDate.setDate(today.getDate() + 1);
        const year = futureDate.getFullYear();
        const month = String(futureDate.getMonth() + 1).padStart(2, '0');
        const day = String(futureDate.getDate()).padStart(2, '0');
        let expiryDate = `${year}-${month}-${day}`;
        return expiryDate;
    }

    get showCourtOrders() {
        if (this.buyerPrimaryData.Request_Type__c == 'Successor') {
            return true;
        }
        return false;
    }

    get assignmentFees() {
        if (this.buyerPrimaryData.Request_Type__c == 'Normal') {
            return this.cuDetails.Project__r.Assignment_Fee_Off_Plan__c;
        } else if (this.buyerPrimaryData.Request_Type__c == 'Successor') {
            return 0;
        } else {
            return '';
        }
    }

    @api set draftedCase(obj) {
        this.cseObj = obj;
        console.log('Check case setting ', JSON.stringify(obj));
        if (obj.Id != undefined) {
            this.mode = 'draft';
        } else {
            this.mode = 'normal';
        }
    }

    get draftedCase() {
        return this.obj;
    }

    get disableOwnershipPercentage() {
        if (Number(this.buyerPrimaryData.noOfJointBuyer) == 0) {
            this.primaryBuyer.Ownership_Percentage__c = 100;
            return true;
        } else {
            return false;
        }
    }

    get showPOASection() {
        if (this.buyerPrimaryData.Buyer_POA || this.buyerPrimaryData.Seller_POA) {
            return true;
        }
        return false;
    }

    get showArabicNames() {
        if (this.cuDetails.Project__r != undefined && this.cuDetails.Project__r != null && this.cuDetails.Project__r != '') {
            if (this.cuDetails.Project__r.Country__c == 'United Arab Emirates' || this.cuDetails.Project__r.Country__c == 'Qatar' || this.cuDetails.Project__r.Country__c == 'Oman' || this.cuDetails.Project__r.Country__c == 'Saudi Arabia') {
                return true;
            } else {
                return false;
            }
        }
        return false;
    }

    @wire(getObjectInfo, { objectApiName: CASE_OBJ })
    caseObjInfo({ data, error }) {
        if (data) {
            const rtInfos = data.recordTypeInfos;
            console.log('rtInfos', rtInfos);
            this.assignmentRecTypeId = Object.keys(rtInfos).find(rtId =>
                rtInfos[rtId].name === 'Assignment(Resale)'
            );
            this.popCaseRecordTypeId = Object.keys(rtInfos).find(rtId =>
                rtInfos[rtId].developerName === 'POP'  // 'POP' is the developer name for the desired RecordType
            );
            console.log('this.accountId', this.accountId);
            this.recordPickerfilters = {
                criteria: [
                    /*{
                      //  fieldPath: 'RecordTypeId',
                        //operator: 'eq',
                        //value: this.popCaseRecordTypeId,
                    },*/
                    {
                        fieldPath: 'Subject',
                        operator: 'like',
                        value: '%POP%',
                    },
                    {
                        fieldPath: 'AccountId',
                        operator: 'eq',
                        value: this.accountId
                    },
                ],
                //filterLogic: '(1 OR 2) AND 3',
                filterLogic: '1 AND 2',
            };
        this.testrec = JSON.stringify(this.recordPickerfilters);
        console.log('testrec', this.testrec);
        } else if (error) {
            console.log("get data error ==>", error);
        }
    }

    @wire(getPicklistValuesByRecordType, { objectApiName: CASE_OBJ, recordTypeId: '$assignmentRecTypeId' })
    picklistValuesHandler1({ data, error }) {
        if (data) {
            console.log('data.picklistFieldValues = ' + JSON.stringify(data.picklistFieldValues));
            this.reqSubTypeOptions = data.picklistFieldValues[REQ_SUB_TYPE.fieldApiName].values;
            this.reqSubTypeContl = data.picklistFieldValues[REQ_SUB_TYPE.fieldApiName].controllerValues;
            this.handowerValues = data.picklistFieldValues[HANDOWER.fieldApiName].values;

            const controllerKey = this.reqSubTypeContl['Assignment'];
            console.log('controllerKey = ' + controllerKey);

            this.requestSubTypeValueSet = this.reqSubTypeOptions.filter(element => element?.validFor?.includes(controllerKey));
            console.log('this.requestSubTypeValueSet = ' + JSON.stringify(this.requestSubTypeValueSet));

            this.requestSubTypeValueSet = [{ label: "--None--", value: "--None--" }, ...this.requestSubTypeValueSet];
            this.buyerPrimaryData.Request_Sub_Type__c = '';
            this.reqSubTypeAction['showReqSubType'] = true;
            this.reqSubTypeAction['showResaleField'] = true;
        } else if (error) {
            console.error('Error fetching picklist values', error);
        }
    }

    @wire(getObjectInfo, { objectApiName: BUYER_OBJ })
    objectInfo;

    @wire(getPicklistValuesByRecordType, { objectApiName: BUYER_OBJ, recordTypeId: '$objectInfo.data.defaultRecordTypeId' })
    picklistValuesHandler({ data, error }) {
        if (data) {
            this.allCitiesOptions = data.picklistFieldValues[CITY_FIELD.fieldApiName].values;
            this.citiesController = data.picklistFieldValues[CITY_FIELD.fieldApiName].controllerValues;
            let mobileCountryCode = data.picklistFieldValues[MB_COUNTRY_CODE.fieldApiName].values;
            this.pbMobileCC = mobileCountryCode.map(element => {
                return { "label": element.label, "value": element.value }
            });
            let companyRegisType = data.picklistFieldValues[COMP_REG_TYPE.fieldApiName].values;
            this.companyRegTypeValueSet = companyRegisType.map(element => {
                return { "label": element.label, "value": element.value }
            });
            let corpCountryOfRegistration = data.picklistFieldValues[CORP_COUNTRY_REGISTRATION.fieldApiName].values;
            this.countryRegOptions = corpCountryOfRegistration.map(element => {
                return { "label": element.label, "value": element.value }
            });
        } else if (error) {
            console.error('Error fetching picklist values', error);
        }
    }

    docRecords = [];

    @wire(fetchMetadataFldMapping)
    wiredMetadata({ error, data }) {
        if (data) {
            this.docRecords = data;
        } else if (error) {
            console.log("error ==>", error);
            this.docRecords = [];
        }
    }

    @wire(fetchAraNatioanlity)
    arabicNationality({ error, data }) {
        if (data) {
            console.log("data ==>", JSON.stringify(data));
            for (let x in data) {
                this.nationalityMap.set(x, data[x]);
            }
        } else if (error) {
            console.log("error ==>", error);
        }
    }

    connectedCallback() {

        if (!this.caseRecord) {
            this.caseRecord = {};
        }
        this.caseRecord.Request_Type__c = 'Assignment';

        this.initializeComponent();


        if (!this.lstAssJointBuyers || this.lstAssJointBuyers.length === 0) {
            this.addJointBuyer();
        }

    }

    handleSectionToggle(event) {
        const openSections = event.detail.openSections;
        console.log('openSections ==>', openSections);
    }

    async initializeComponent() {
        if (this.caseRecordType == "Assignment(Resale)") {
            this.isAssignment = true;
            this.requestTypeValueSet = [{ "label": "Assignment(Resale)", "value": "Assignment" }];
        } else {
            this.requestTypeValueSet = [{ "label": "Normal", "value": "Normal" }];
        }
        getPicklistValueSet()
            .then((data) => {
                if (data) {
                    console.log('check data ', data);
                    data.forEach((item) => {
                        if (item.fieldLabel == 'buyerType') {
                            this.buyerTypeValueSet = item.picklistValueSet;
                        }
                        if (item.fieldLabel == 'nationality') {
                            this.buyerNationalityValueSet = item.picklistValueSet;
                        }
                        if (item.fieldLabel == 'country') {
                            this.buyerCountryValueSet = item.picklistValueSet;
                        }
                        if (item.fieldLabel == 'jbCount') {
                            this.jbCountValueSet = item.picklistValueSet;
                        }
                        if (item.fieldLabel == 'mobileCodes') {
                            this.mobileCountryCodeValueSet = item.picklistValueSet;
                        }
                        if (item.fieldLabel == 'relationType') {
                            this.realtionTypeValueSet = item.picklistValueSet;
                        }
                        if (item.fieldLabel == 'title') {
                            this.titleValueSet = item.picklistValueSet;
                        }
                        if (item.fieldLabel == 'channel') {
                            this.channelValueSetForPrimaryBuyer = item.picklistValueSet;
                            this.channelValueSetForJointBuyer = item.picklistValueSet;
                        }
                    });
                }
            })
            .catch((error) => {
                console.log('Error ', error);
            });
        console.log('Constructor execution finished');
        if (this.mode == 'draft') {
            this.loadDraftedDetails();
        }

        // get PopCases
        getPopCases({ 'accId': this.accountId })
            .then((data) => {
                this.popCaseOption = [];
                if (data) {
                    console.log('getPopCases data ', data);
                    (data || []).forEach((item) => {
                        this.popCaseOption.push({ label: item.Subject, value: item.Id });
                    });
                }
            })
            .catch((error) => {
                console.log('Error ', error);
            });

        // get PaymentLineItems
        getPaymentLineItems({ 'accId': this.accountId })
            .then((data) => {
                this.paymentLineItems = [];
                if (data) {
                console.log('getPaymentLineItems data ', data);
                this.paymentLineItems = data.map(item => {
                        return {
                            ...item,
                            disabled: item.Paid__c === 'Yes' // disable checkbox if Paid__c is Yes
                        };
                    });
                        
                }
            })
            .catch((error) => {
                console.log('Error ', error);
            });
    }

    handleRowSelection(event) {
        const selectedRows = event.detail.selectedRows;
        console.log('selectedRows = ' + JSON.stringify(selectedRows));
        console.log('selectedRows = ' + selectedRows.length);


        this.paymentLineItemIds = (selectedRows || []).map((item) => { return item.Id; });;
        console.log('this.paymentLineItemIds = ' + JSON.stringify(this.paymentLineItemIds));
    }

    buyerDetailChangedOld(event) {
        let eventName = event.target.name;
        let eventValue = event.detail.value;
        let eventType = event.target.type;
        event.currentTarget.setCustomValidity("");
        event.currentTarget.reportValidity();
        console.log("eventName ==>", eventName, " eventValue ==>", eventValue);
        if (eventType == 'checkbox') {
            this.buyerPrimaryData[event.target.name] = event.detail.checked;
            console.log(' for check box ', event.detail.checked);
            if (event.target.name == 'Buyer_POA' && !event.detail.checked) {
                this.lstBuyerPOA.forEach((rec) => {
                    if (rec.document__c) {
                        this.setDlt.add(rec.document__c);
                        rec.document__c = null;
                        rec.view = false;
                        rec.uploaded = false;
                        rec.docFileName = null;
                    }
                });
            }
            if (event.target.name == 'Seller_POA' && !event.detail.checked) {
                this.lstSellerPOA.forEach((rec) => {
                    if (rec.document__c != null && rec.document__c != undefined) {
                        this.setDlt.add(rec.document__c);
                        rec.document__c = null;
                        rec.view = false;
                        rec.uploaded = false;
                        rec.docFileName = null;
                    }
                });
            }
        }

        if (eventName == 'Request_Type__c') {
            this.reqSubTypeAction = { 'showReqSubType': true };
            this.reqSubTypeAction['showResaleField'] = true;
            console.log('this.reqSubTypeAction :::::' + this.reqSubTypeAction);
            if (this.caseRecordType == "Assignment(Resale)") {
                const controllerKey = this.reqSubTypeContl[eventValue];
                this.requestSubTypeValueSet = this.reqSubTypeOptions.filter(element => element.validFor.includes(controllerKey));
                console.log("requestSubTypeValueSet ==>", JSON.stringify(this.requestSubTypeValueSet));
                this.buyerPrimaryData.Request_Sub_Type__c = '';
                this.reqSubTypeAction['showResaleField'] = true;
            } else {
                this.requestSubTypeValueSet = [];
                this.handleRequestTypeChange(event);
                this.buyerPrimaryData.Request_Sub_Type__c = '';
            }

            if (event.detail.value == 'Normal') {
                this.buyerPrimaryData.Request_Sub_Type__c = 'Resale';
                this.handleSubTypeChange();
                this.isCorporate = this.buyerPrimaryData.Document_Type__c == 'Individual' ? true : false
            } else if (event.detail.value == 'Successor') {
                this.buyerPrimaryData.Request_Sub_Type__c = 'Deceased';
                this.handleSubTypeChange();
            }
        }

        if (eventName == 'Request_Sub_Type__c') {
            this.reqSubTypeAction = { 'showReqSubType': true };
            this.reqSubTypeAction['showResaleField'] = true;
            if (event.detail.value == 'Resale') {
                this.reqSubTypeAction['showResaleField'] = true;
            } else if (event.detail.value == 'Deceased') {
                this.reqSubTypeAction['showResaleField'] = true;
            } else if (this.caseRecordType == "Assignment") {
                this.reqSubTypeAction['showResaleField'] = true;
            }
            this.primaryBuyer = {};
            this.lstJointBuyers = new Array();
        }

        if (eventName == 'Buyer_Type__c') {
            if (this.primaryBuyer.Id != undefined && this.primaryBuyer.Id != null) {
                this.setDlt.add(this.primaryBuyer.Id);
                if (this.primaryBuyer.docList) {
                    this.primaryBuyer.docList.forEach((rec) => {
                        if (rec.document__c != null && rec.document__c != undefined) {
                            this.setDlt.add(rec.document__c);
                        }
                    });
                }
            }

            this.lstJointBuyers.forEach((byr) => {
                if (byr.Id != undefined && byr.Id != null) {
                    this.setDlt.add(byr.Id);
                    if (byr.docList) {
                        byr.docList.forEach((rec) => {
                            if (rec.document__c != null && rec.document__c != undefined) {
                                this.setDlt.add(rec.document__c);
                            }
                        });
                    }
                }
            });
            this.primaryBuyer = {};
            this.lstJointBuyers = new Array();
            if (event.detail.value == 'Individual') {
                this.isCorporate = false
                this.docList = this.docListIndividual;
                this.primaryBuyer['docList'] = JSON.parse(JSON.stringify(this.docList));
            }
            if (event.detail.value == 'Corporate') {
                this.isCorporate = true
                this.docList = this.docListCorporate;
                this.primaryBuyer['docList'] = JSON.parse(JSON.stringify(this.docList));
            }



        }

        if (eventName == 'Date_of_Birth__c') {
            this.makeBuyerDobMandatory = true;
            let enteredDate = event.target.value;
            const today = new Date().getFullYear();
            const moonLanding = new Date(enteredDate).getFullYear();
            this.buyerDobValue = today - moonLanding;
        }

        if (eventName == "Nationality__c") {
            console.log("selected Nationlaity", eventValue);
            let arabicNationality = this.nationalityMap.get(eventValue);
            console.log("selected arabicNationality", arabicNationality);
            this.buyerPrimaryData['Arabic_Nationality__c'] = arabicNationality;
        }

        if (eventName == "Country_of_Residence__c") {
            const cntrlKey = this.citiesController[eventValue];
            console.log('allCitiesOptions ==>', JSON.stringify(this.allCitiesOptions));
            this.pbCityOptions = this.allCitiesOptions.filter(opt => opt.validFor.includes(cntrlKey));
        }

        this.buyerPrimaryData[eventName] = eventValue;
        this.reqSubTypeAction['showReqSubType'] = true;
        this.reqSubTypeAction['showResaleField'] = true;
        console.log('Buyer primary data ', JSON.stringify(this.buyerPrimaryData));


        // Added By Shafeen  22 Jul 2025
        if (this.isCorporate) {
            this.lstAssJointBuyers = [this.lstAssJointBuyers[0]];
        }

        if (!this.caseRecord) {
            this.caseRecord = {};
        }

        if (eventName === 'Buyer_Type__c') {
            this.buyertype = eventValue;
            this.caseRecord.Buyer_Type__c = eventValue;
        }
    }

    @track percentage = 0;

    get progressStyle() {
        return `width: ${this.percentage}%;`;
    }
    handlePercentageChange(event) {
        console.log('handlePercentageChange event', event.target.value);
        const value = parseInt(event.target.value, 10);
        this.percentage = isNaN(value) ? 0 : Math.min(Math.max(value, 0), 100);
        this.caseRecord["Accelerated_Percentage__c"] = this.percentage;
    }


    handleCaseChange(event) {


        let eventName = event.target.name;
        let eventValue = event.detail.value;
        let eventType = event.target.type;
        var ev = event;
        event.currentTarget.setCustomValidity("");
        event.currentTarget.reportValidity();
        if (!this.caseRecord) {
            this.caseRecord = {};
        }
        // Added By Akshay - Store checkbox values as true/false on the Case payload
        if (eventValue != '--None') {
            this.caseRecord[eventName] = eventType == 'checkbox'
                ? event.target.checked
                : event.target.value && event.target.value != "null" ? event.target.value : null;
        }
        if (eventName == 'Request_Type__c') {
            this.reqSubTypeAction = { 'showReqSubType': true };
            this.reqSubTypeAction['showResaleField'] = true;
            console.log('this.reqSubTypeAction :::::' + this.reqSubTypeAction);
            if (this.caseRecordType == "Assignment(Resale)") {
                const controllerKey = this.reqSubTypeContl[eventValue];
                this.requestSubTypeValueSet = this.reqSubTypeOptions.filter(element => element.validFor.includes(controllerKey));
                console.log("requestSubTypeValueSet ==>", JSON.stringify(this.requestSubTypeValueSet));
                this.buyerPrimaryData.Request_Sub_Type__c = '';
                this.reqSubTypeAction['showResaleField'] = true;
            } else {
                this.requestSubTypeValueSet = [];
                this.handleRequestTypeChange(event);
                this.buyerPrimaryData.Request_Sub_Type__c = '';
            }

            if (event.detail.value == 'Normal') {
                this.buyerPrimaryData.Request_Sub_Type__c = 'Resale';
                this.handleSubTypeChange();
                this.isCorporate = this.buyerPrimaryData.Document_Type__c == 'Individual' ? true : false
            } else if (event.detail.value == 'Successor') {
                this.buyerPrimaryData.Request_Sub_Type__c = 'Deceased';
                this.handleSubTypeChange();
            }
        }

        //added by Adarsh | 27-10-2025 | For Resetting the percentage and look up field
        if(eventName == 'Is_Accelerated_Payment_Plan_Created__c' && !event.target.checked){
            this.percentage = 0;
            this.caseRecord["Accelerated_Percentage__c"] = this.percentage;
            this.caseRecord["Parent_Case__c"] = null;
        }

        if (eventName == 'Accelerated_Percentage__c') {
            const value = parseInt(event.target.value, 10);
            this.percentage = isNaN(value) ? 0 : Math.min(Math.max(value, 0), 100);
            this.caseRecord["Accelerated_Percentage__c"] = this.percentage;
        }

        if (eventName == 'Request_Sub_Type__c') {
            this.reqSubTypeAction = { 'showReqSubType': true };
            this.reqSubTypeAction['showResaleField'] = true;

            if (event.detail.value == 'Resale') {
                this.reqSubTypeAction['showResaleField'] = true;
            } else if (event.detail.value == 'Deceased') {
                this.reqSubTypeAction['showResaleField'] = true;
            } else if (this.caseRecordType == "Assignment(Resale)") {
                this.reqSubTypeAction['showResaleField'] = true;
            }
            this.primaryBuyer = {};
            this.lstJointBuyers = new Array();
        }
        // Added By Akshay - Clear NOC Details validation when any NOC checkbox is selected
        if (this.nocDetailFields.some(field => field.apiName === eventName)) {
            this.nocDetailsError = this.hasSelectedNocDetail ? '' : this.nocDetailsError;
        }
        console.log('this.caseRecord====>', this.caseRecord)
        this.UJ.handleErrors(ev);

    }

    handleRecordPickerChange(event) {
        //this.caseRecord.Parent_Case__c = event.detail.recordId != undefined ? event.detail.recordId : null;
        this.popCaseId = event.detail.recordId != undefined ? event.detail.recordId : null;
        console.log('this.popCaseId = ' + this.popCaseId);
    }


    updateDocumentRequirements() {
        //console.log('this.lstAssJointBuyers = ' + JSON.stringify(this.lstAssJointBuyers));

        this.lstAssJointBuyers.forEach(buyer => {
            const nationality = buyer.Nationality__c ? buyer.Nationality__c.trim().toUpperCase() : '';
            const documents = buyer.documents || [];

            documents.forEach(doc => {
                const type = doc.docName ? doc.docName.trim().toLowerCase() : '';

                if (nationality !== 'United Arab Emirates') {
                    // Non-UAE nationals: Passport required
                    doc.required = (type == 'passport');
                } else {
                    // UAE nationals: Emirates ID & Visa required
                    doc.required = (type == 'emirates id' || type == 'visa');
                }
               //K1
                if (type === 'emirates id' || type === 'passport') {
                    if (buyer.Country_of_Residence__c === 'United Arab Emirates' || nationality === 'United Arab Emirates') {
                        doc.required = true;
                    } else if( type == 'passport'){
                    doc.required = true;
                }
                }
                //K1
            });
        });

    }


    @track buyertype;


    // Added By Akshay - Require at least one NOC Details checkbox before case submission
    validateNocDetails() {
        if (this.hasSelectedNocDetail) {
            this.nocDetailsError = '';
            return true;
        }

        this.nocDetailsError = 'Please select at least one NOC detail before submitting the case.';
        this.activeSections = ['CaseDetail', 'NOCDetails'];
        return false;
    }

    async saveRecord() {


        const requiredFields = this.template.querySelectorAll(".ReqField,.ReqDataField,.slds-has-error");

        let isValid = true;
        requiredFields.forEach(field => {
            if (!field.value || field.classList.contains('slds-has-error')) {
                field.classList.add('slds-has-error');
                isValid = false;
                field.setCustomValidity("This field is required.");
                field.focus();
                field.reportValidity();

                this.activeSections = ['CaseDetail'];
            } else {
                field.classList.remove('slds-has-error');
                field.setCustomValidity("");
                field.reportValidity();
            }
        });


        if (!this.validateMortgageFiles()) {
            this.activeSections = ['CaseDetail'];
            return;
        }

        // Added By Akshay - Validate NOC Details before submitting the case
        if (!this.validateNocDetails()) {
            return;
        }

        if (!isValid) {
            return;
        }
        if (this.caseRecord.Is_Accelerated_Payment_Plan_Created__c) {
            this.caseRecord.Accelerated_Percentage__c = this.percentage;
        }

        const result = await LightningConfirm.open({
            message: 'Please confirm case submission. This action is final and cannot be reversed.',
            variant: 'headerless',
            label: 'this is the aria-label value',
        });

        if (!result) {
            return;
        }

        this.caseRecord.Buyer_Type__c = this.buyertype;
        this.showSpinner = true;
        createCase({ record: this.caseRecord, popCaseId: this.popCaseId, paymentLineItemIds: this.paymentLineItemIds })
            .then(result => {
                this.caseRecord = result;
                this.navigateToRecord(result.Id, 'Case');
                this.showSpinner = false;

            })
            .catch(error => {
                console.error('Error creating account:', error);
                this.showSpinner = false;
                this.showToast('Error', error.body.message ? error.body.message : 'Unknown error', 'error');
            })
            .finally(() => {
                this.showSpinner = false;
            });
    }


    navigateToRecord(recordId, objectApiName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: objectApiName,
                actionName: 'view'
            }
        });
    }

    // Added By Shafeen  22 Jul 2025
    buyerDetailChanged(event) {
        const fieldName = event.target.name;
        const fieldValue = event.detail.value;
        const recordId = event.currentTarget.dataset.id;
        event.currentTarget.setCustomValidity("");
        event.currentTarget.reportValidity();
        event.currentTarget.classList.remove('slds-has-error');

       

        var ev = event;


        // Prepare a new list with updated joint buyer
        this.lstAssJointBuyers = this.lstAssJointBuyers.map(jb => {
            if (jb.Id === recordId) {
                const updatedBuyer = {
                    ...jb,
                    [fieldName]: fieldValue
                };

                // Handle special field logic
                if (fieldName === 'Date_of_Birth__c') {
                    const enteredDate = event.target.value;
                    const today = new Date().getFullYear();
                    const birthYear = new Date(enteredDate).getFullYear();
                    const age = today - birthYear;

                    updatedBuyer.Age__c = age; // Or store in your custom field if needed

                }

                if (fieldName === 'Nationality__c') {
                    console.log("selected Nationality:", fieldValue);
                    const arabicNationality = this.nationalityMap.get(fieldValue);
                    console.log("Arabic Nationality:", arabicNationality);
                    updatedBuyer.Arabic_Nationality__c = arabicNationality;
                }

                if (fieldName === 'Country_of_Residence__c') {
                    const cntrlKey = this.citiesController[fieldValue];
                    console.log('Filtered cities:', this.allCitiesOptions);
                    updatedBuyer.pbCityOptions = this.allCitiesOptions.filter(opt => opt.validFor.includes(cntrlKey));
                    updatedBuyer.AllCities__c = '';

                    updatedBuyer.passReqField = 'ReqDataField';
                    updatedBuyer.uaeReqField = '';

                    updatedBuyer.passportcheck = true;
                    updatedBuyer.uaeResidence = false;
                    if (fieldValue === 'United Arab Emirates') {
                        updatedBuyer.passportcheck = false;
                        updatedBuyer.uaeResidence = true;

                        updatedBuyer.uaeReqField = 'ReqDataField';
                        updatedBuyer.passReqField = '';

                        console.log('documents ' + JSON.stringify(jb.documents));
                    }
                }

                if (fieldName === 'First_Name__c' || fieldName === 'Middle_Name__c' || fieldName === 'Last_Name__c' || fieldName === 'Company__c') {
                    this.updateBuyerLabel(updatedBuyer);
                }
                if (fieldName === 'Company_Trade_License_Registration_Type__c' || fieldName === 'Country_of_Registration__c') {
                    this.buyerPrimaryData[fieldName] = fieldValue;
                }
                //K1
                if (updatedBuyer.Country_of_Residence__c === 'United Arab Emirates'
                    || updatedBuyer.Nationality__c == 'United Arab Emirates') {
                    updatedBuyer.uaeResidence = true;
                } else {
                    updatedBuyer.uaeResidence = false;
                }
                //K1

                return updatedBuyer;
            }

            return jb;
        });


        if (!this.caseRecord) {
            this.caseRecord = {};
        }

        if (fieldName === 'Buyer_Type__c') {
            this.buyertype = fieldValue;
            this.caseRecord.Buyer_Type__c = fieldValue;

            if (event.detail.value == 'Individual') {
                this.isCorporate = false;
            } else {
                this.isCorporate = true;
            }

            if (this.lstAssJointBuyers && this.lstAssJointBuyers.length > 0) {
                let primaryBuyer = { ...this.lstAssJointBuyers[0] };
                Object.keys(primaryBuyer).forEach(key => {
                    if (!['Id', 'buyId', 'kycId', 'label', 'candelete', 'pbCityOptions'].includes(key)) {
                        primaryBuyer[key] = (Array.isArray(primaryBuyer[key])) ? [] : '';
                    }
                });
                primaryBuyer.Primary_Party__c = true;
                this.lstAssJointBuyers = [primaryBuyer];
            }
            this.lstAssJointBuyers = [...this.lstAssJointBuyers].map((buyer, index) => {
                const updatedBuyer = {
                    ...buyer,
                    Count: index
                };
                this.updateBuyerLabel(updatedBuyer);
                return updatedBuyer;
            });

            setTimeout(() => {
                this.activeSections = ['CaseDetails', this.lstAssJointBuyers[0].buyId, this.lstAssJointBuyers[0].kycId];
                const el = this.template.querySelector(`[data-id="${this.lstAssJointBuyers[0].Id}"]`);
                if (el) {
                    el.scrollIntoView({ behavior: 'smooth', block: 'start' });
                }
            }, 0);


        }


        

        this.lstAssJointBuyers = [...this.lstAssJointBuyers];
        this.UJ.handleErrors(ev);


    }

   

    updateBuyerLabel(updatedBuyer) {
        const firstName = updatedBuyer.First_Name__c || '';
        const middleName = updatedBuyer.Middle_Name__c ? updatedBuyer.Middle_Name__c + ' ' : '';
        const lastName = updatedBuyer.Last_Name__c || '';
        const companyName = updatedBuyer.Company__c || '';
        let fullName = '';

        if (this.isCorporate) {
            fullName = companyName;
        } else {
            fullName = `${firstName} ${middleName}${lastName}`.trim();
        }

        updatedBuyer.label = updatedBuyer.Primary_Party__c
            ? `Primary Buyer - ${fullName}`
            : `${updatedBuyer.Count}) Joint Buyer - ${fullName}`;
    }

    handleRequestTypeChange(event) {
        getDependantValuesOfRequestSubType({ requestTypeValue: event.target.value })
            .then(result => {
                if (result != null) {
                    console.log('result ', JSON.stringify(result));
                    let values = [];
                    result.forEach(ele => {
                        console.log(ele);
                        values.push({ label: ele, value: ele });

                    })
                    this.requestSubTypeValueSet = [...this.requestSubTypeValueSet, ...values];
                    this.isLoading = false;
                }
                else {
                    this.isLoading = false;
                }
            })
            .catch(error => {
                this.isLoading = false;
                console.log('error => ', error);
                this.showToast('', 'Error while fetching Request Sub Type values', 'error');
            });
    }

    handleSubTypeChange() {
        this.docListIndividual = [];
        this.docListCorporate = [];
        this.docListAdditional = [];
        console.log('this.docListIndividual ONE ::::: ' + this.docListIndividual);
        console.log('this.docListCorporate ONE ::::: ' + this.docListCorporate);
        console.log('this.docListAdditional ONE ::::: ' + this.docListAdditional);
        console.log('this.buyerPrimaryData.Request_Sub_Type__c ::::: ' + JSON.stringify(this.buyerPrimaryData.Request_Sub_Type__c));

        //getDocumentsToUpload({ supportProcess : this.buyerPrimaryData.Request_Sub_Type__c })
        getDocumentsToUpload({ supportProcess: 'Resale' })
            .then(data => {
                console.log('data ::::: ' + JSON.stringify(data));
                if (data != null) {
                    data.lstIndividual.forEach((rec) => {
                        let temp = {};
                        temp['docName'] = rec.Document_Type__c;
                        temp['required'] = rec.Is_Required__c;
                        this.docListIndividual.push(temp);
                        console.log('this.docListIndividual TWO ::::: ' + JSON.stringify(this.docListIndividual));
                    });

                    data.lstCorporate.forEach((rec) => {
                        let temp = {};
                        temp['docName'] = rec.Document_Type__c;
                        temp['required'] = rec.Is_Required__c;
                        this.docListCorporate.push(temp);
                        console.log('this.docListCorporate TWO ::::: ' + JSON.stringify(this.docListCorporate));
                    });

                    if (this.docListAdditional.length == 0) {
                        data.lstAdditionalDocs.forEach((rec) => {
                            let temp = {};
                            temp['docName'] = rec.Document_Type__c;
                            temp['required'] = rec.Is_Required__c;
                            console.log('check additional docs ', rec);
                            this.docListAdditional.push(temp);
                            console.log('this.docListAdditional TWO ::::: ' + JSON.stringify(this.docListAdditional));
                        });
                    }

                    if (this.buyerPrimaryData.Request_Sub_Type__c == 'Deceased') {
                        let temp = {};
                        temp['docName'] = 'Death Certificate';
                        temp['required'] = true;
                        this.docListAdditional.push(temp);
                    }

                    this.isCorporate = this.buyerPrimaryData.Document_Type__c == 'Individual' ? true : false

                }
            })
            .catch(error => {
                console.log('Error ', error);
            });
    }

    handleChannelChangeForPrimaryBuyer(event) {
        this.primaryBuyer[event.target.name] = event.detail.value;
        this.platformSourceValueSetForPrimaryBuyer = [];
        let cValue = event.detail.value
        this.getDependantValuesOfChannelFun(cValue)
    }

    getDependantValuesOfChannelFun(cValue) {
        getDependantValuesOfChannel({ channelValue: cValue })
            .then(result => {
                //this.dependentMediumValues = [];
                if (result != null) {
                    console.log('result ', JSON.stringify(result));
                    let values = [];
                    result.forEach(ele => {
                        console.log(ele);
                        values.push({ label: ele, value: ele });

                    })
                    this.platformSourceValueSetForPrimaryBuyer = [...this.platformSourceValueSetForPrimaryBuyer, ...values];
                    this.isLoading = false;
                }
                else {
                    this.isLoading = false;
                }

            }).catch(error => {
                this.isLoading = false;
                console.log('error => ', error);
                this.showToast('', 'Error while fetching Platform Source values from Buyer', 'error');
            });
    }

    handleChannelChangeForJointBuyer(event) {
        let index = event.target.dataset.index;
        this.lstJointBuyers[index][event.target.name] = event.detail.value;
        this.platformSourceValueSet = [];
        let pVAalue = event.detail.value;
        this.handleChannelChangeForJointBuyerFun(pVAalue);

    }

    handleChannelChangeForJointBuyerFun(pValue) {
        getDependantValuesOfChannel({ channelValue: pValue })
            .then(result => {
                //this.dependentMediumValues = [];
                if (result != null) {
                    console.log('result ', JSON.stringify(result));
                    let values = [];
                    result.forEach(ele => {
                        console.log(ele);
                        values.push({ label: ele, value: ele });

                    })
                    this.platformSourceValueSetForJointBuyer = [...this.platformSourceValueSetForJointBuyer, ...values];
                    this.isLoading = false;
                }
                else {
                    this.isLoading = false;
                }

            }).catch(error => {
                this.isLoading = false;
                console.log('error => ', error);
                this.showToast('', 'Error while fetching Platform Source values from Buyer', 'error');
            });

    }

    handlePlatformSourceChangeForPrimaryBuyer(event) {
        this.primaryBuyer[event.target.name] = event.detail.value;
        this.mediumValueSetForPrimaryBuyer = [];
        let pValue = event.detail.value
        this.handlePlatformSourceChangeForPrimaryBuyerFun(pValue)

    }

    handlePlatformSourceChangeForPrimaryBuyerFun(pValue) {
        getDependantValuesOfPlatformSource({ sourceValue: pValue })
            .then(result => {
                //this.dependentMediumValues = [];
                if (result != null) {
                    console.log('result ', JSON.stringify(result));
                    let values = [];
                    result.forEach(ele => {
                        console.log(ele);
                        values.push({ label: ele, value: ele });

                    })
                    this.mediumValueSetForPrimaryBuyer = [...this.mediumValueSetForPrimaryBuyer, ...values];
                    this.isLoading = false;
                }
                else {
                    this.isLoading = false;
                }

            }).catch(error => {
                this.isLoading = false;
                console.log('error => ', error);
                this.showToast('', 'Error while fetching Medium values from Buyer', 'error');
            });
    }

    handlePlatformSourceChangeForJointBuyer(event) {
        let index = event.target.dataset.index;
        this.lstJointBuyers[index][event.target.name] = event.detail.value;
        this.mediumValueSetForJointBuyer = [];
        let pValue = event.detail.value
        this.handlePlatformSourceChangeForJointBuyerFun(pValue);
    }

    handlePlatformSourceChangeForJointBuyerFun(pValue) {
        getDependantValuesOfPlatformSource({ sourceValue: pValue })
            .then(result => {
                //this.dependentMediumValues = [];
                if (result != null) {
                    console.log('result ', JSON.stringify(result));
                    let values = [];
                    result.forEach(ele => {
                        console.log(ele);
                        values.push({ label: ele, value: ele });

                    })
                    this.mediumValueSetForJointBuyer = [...this.mediumValueSetForJointBuyer, ...values];
                    this.isLoading = false;
                }
                else {
                    this.isLoading = false;
                }

            }).catch(error => {
                this.isLoading = false;
                console.log('error => ', error);
                this.showToast('', 'Error while fetching Medium values from Buyer', 'error');
            });
    }

    handlePreviewFile(event) {
        // Naviagation Service to the show preview
        this[NavigationMixin.Navigate]({
            type: 'standard__namedPage',
            attributes: {
                pageName: 'filePreview'
            },
            state: {
                // assigning ContentDocumentId to show the preview of file
                selectedRecordId: event.currentTarget.dataset.contentdocumentid
            }
        })
    }

    convertToBase64(file, docName) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => {
                let base64 = 'base64,';
                let base64Index = reader.result.indexOf(base64) + base64.length;
                let base64Data = reader.result.substring(base64Index);
                resolve({
                    Title: file.name,
                    PathOnClient: file.name,
                    VersionData: base64Data,
                    docName: docName ? docName : '',
                });
            };
            reader.onerror = () => reject(reader.error);
            reader.readAsDataURL(file);
        });
    }

    isUploading = false;

    @track fileList = [];
    @track filesUploaded = [];
    @track POPfilesUploaded = [];
    @track popFileError = false;

    @track mortgageFileError = false;

    validateMortgageFiles() {
        if (this.caseRecord.Mortgage_Unit__c && this.filesUploaded.length === 0) {
            this.mortgageFileError = true;
            return false;
        }
        this.mortgageFileError = false;
        return true;
    }
    validatePOPFiles() {
        if (this.caseRecord.Is_Accelerated_Payment_Plan_Created__c && this.POPfilesUploaded.length === 0) {
            this.popFileError = true;
            return false;
        }
        this.popFileError = false;
        return true;
    }
    
    handleFileChange(event) {
        this.isUploading = true;
        const files = Array.from(event.target.files);
        const maxSize = 3 * 1024 * 1024;
        const docName = event.target.dataset.docName; // get data-doc-name

        for (let file of files) {
            if (file.size > maxSize) {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: 'File size must be less than 3MB',
                    variant: 'error'
                }));
                return;
            }
        }

        const filePromises = files.map(file => this.convertToBase64(file, docName));

        Promise.all(filePromises)
            .then(filesUploaded => {
                // Send to Apex to store files

                uploadFile({ recordId: this.caseRecord.Id, filelist: JSON.stringify(filesUploaded) })
                    .then((savedFiles) => {
                        if (docName == 'Proof Of Payment') {
                            this.POPfilesUploaded.push(...savedFiles); // docId and Title
                            this.popFileError = false;
                        } else {
                            this.filesUploaded.push(...savedFiles); // docId and Title
                            this.mortgageFileError = false;
                        }
                        this.isUploading = false;
                    })
                    .catch(error => {
                        console.error('Upload failed:', error);
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Error uploading files',
                            message: error.body?.message || 'Unknown error',
                            variant: 'error'
                        }));
                        this.isUploading = false;
                    });
            })
            .catch(error => {
                console.error('File reading failed:', error);
                this.isUploading = false;

            });
    }

    handleFileChangeold(event) {
        const files = Array.from(event.target.files || []);
        const docName = event.target.dataset.docName;
        // Validate size before converting
        for (let file of files) {
            if (file.size > 3 * 1024 * 1024) {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: 'File size should be less than 3MB.',
                        variant: 'error',
                    })
                );
                return;
            }
        }

        // Convert all to base64 using existing method
        Promise.all(files.map(file => this.convertToBase64(file, docName)))
            .then((convertedFiles) => {
                // ✅ Correct way to push multiple items into an array
                this.filesUploaded.push(...convertedFiles);

                console.log('All files converted:', this.filesUploaded);
            })
            .catch(error => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'File Conversion Error',
                        message: error.message,
                        variant: 'error',
                    })
                );
            });
    }



    handleFileUpload(event) {
        this.isUploading = true;

        const jbId = event.target.dataset.key;
        const docName = event.target.dataset.docName;
        const doc = this.findDocObject(jbId, docName);

        if (!doc) {
            console.error('Document not found for jbId:', jbId, 'docName:', docName);
            this.isUploading = false;
            return;
        }

        const files = Array.from(event.target.files);
        const maxSize = 3 * 1024 * 1024;

        for (let file of files) {
            if (file.size > maxSize) {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: 'File size must be less than 3MB',
                    variant: 'error'
                }));
                this.isUploading = false;
                return;
            }
        }

        const filePromises = files.map(file => this.convertToBase64(file, docName));

        Promise.all(filePromises)
            .then(fileList => {
                uploadFile({ recordId: jbId, filelist: JSON.stringify(fileList) })
                    .then((savedFiles) => {
                        if (!doc.fileList) doc.fileList = [];
                        doc.fileList.push(...savedFiles);
                        doc.hasError = false;
                        this.isUploading = false;
                    })
                    .catch(error => {
                        console.error('Upload failed:', error);
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Error uploading files',
                            message: error.body?.message || 'Unknown error',
                            variant: 'error'
                        }));
                        this.isUploading = false;
                    });
            })
            .catch(error => {
                console.error('File reading failed:', error);
                this.isUploading = false;
            });
    }

    handleDeleteFile(event) {
        const fileTitle = event.currentTarget.dataset.fileid;
        const docName = event.target.dataset.docname;
        const index = docName == 'Mortgage' ? this.filesUploaded.findIndex(file => file.Title === fileTitle) : this.POPfilesUploaded.findIndex(file => file.Title === fileTitle);

        if (index !== -1) {
            this.isUploading = true;

            const file = docName == 'Mortgage' ? this.filesUploaded[index] : this.POPfilesUploaded[index];

            if (file.docId) {
                deleteFileFromApex({ contentdocid: file.docId, recordid: this.recordId })
                    .then(() => {
                        if (docName == 'Mortgage') {
                            this.filesUploaded.splice(index, 1);
                        } else {
                            this.POPfilesUploaded.splice(index, 1);
                        }
                        this.isUploading = false;

                    })
                    .catch(error => {
                        console.error('Apex delete error:', error);
                        this.dispatchEvent(new ShowToastEvent({
                            title: 'Error deleting file',
                            message: error.body?.message || 'Unknown error',
                            variant: 'error'
                        }));
                        this.isUploading = false;

                    });
            } else {
                // Not yet saved to server — just remove
                if (docName == 'Mortgage') {
                    this.filesUploaded.splice(index, 1);
                } else {
                    this.POPfilesUploaded.splice(index, 1);
                }
                this.isUploading = false;

            }
        }
    }


    handleFileDelete(event) {
        const jbId = event.currentTarget.dataset.key;
        const docName = event.currentTarget.dataset.docName;
        const fileTitle = event.currentTarget.dataset.fileTitle;

        const doc = this.findDocObject(jbId, docName);
        if (!doc || !doc.fileList) return;

        const index = doc.fileList.findIndex(file => file.Title === fileTitle);
        if (index === -1) return;

        const file = doc.fileList[index];
        this.isUploading = true;

        if (file.docId) {
            deleteFileFromApex({ contentdocid: file.docId, recordid: jbId })
                .then(() => {
                    doc.fileList.splice(index, 1);
                    this.isUploading = false;
                })
                .catch(error => {
                    console.error('Delete failed:', error);
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Error deleting file',
                        message: error.body?.message || 'Unknown error',
                        variant: 'error'
                    }));
                    this.isUploading = false;
                });
        } else {
            doc.fileList.splice(index, 1);
            this.isUploading = false;
        }
    }

    findDocObject(jbId, docName) {
        const jb = this.lstAssJointBuyers.find(j => j.Id === jbId);
        if (!jb) return null;
        return jb.documents.find(d => d.docName === docName);
    }

    validateOwnershipTotal() {
        let total = 0;
        this.lstAssJointBuyers.forEach(buyer => {
            total += parseFloat(buyer.Ownership_Percentage__c || 0);
        });

        total = Math.round(total * 100) / 100;

        if (total !== 100) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Invalid Ownership Allocation',
                message: 'Total Ownership Allocation should be exactly 100%.',
                variant: 'error',
                mode: 'dismissable',
            }));
            return false;
        }
        return true;
    }

    validatePassportDates() {
        const today = new Date();

        // Validate lstAssJointBuyers
        for (const buyer of this.lstAssJointBuyers) {
            const issueDate = buyer.Passport_Issue_Date__c ? new Date(buyer.Passport_Issue_Date__c) : null;
            const expiryDate = buyer.Passport_Expiry_Date__c ? new Date(buyer.Passport_Expiry_Date__c) : null;
            const passportNumber = buyer.Passport_Number__c || '';

            if (issueDate && issueDate >= today) {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Invalid Passport Issue Date',
                    message: `Passport Issue Date must be in the past. Passport Number: ${passportNumber}`,
                    variant: 'error',
                    mode: 'dismissable',
                }));
                return false;
            }

            if (expiryDate && expiryDate <= today) {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Invalid Passport Expiry Date',
                    message: `Passport Expiry Date must be in the future. Passport Number: ${passportNumber}`,
                    variant: 'error',
                    mode: 'dismissable',
                }));
                return false;
            }
        }

        // Validate lstJointBuyers
        for (const buyer of this.lstJointBuyers) {
            const issueDate = buyer.Passport_Issue_Date__c ? new Date(buyer.Passport_Issue_Date__c) : null;
            const expiryDate = buyer.Passport_Expiry_Date__c ? new Date(buyer.Passport_Expiry_Date__c) : null;
            const passportNumber = buyer.Passport_Number__c || '';

            if (issueDate && issueDate >= today) {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Invalid Passport Issue Date',
                    message: `Passport Issue Date must be in the past. Passport Number: ${passportNumber}`,
                    variant: 'error',
                    mode: 'dismissable',
                }));
                return false;
            }

            if (expiryDate && expiryDate <= today) {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Invalid Passport Expiry Date',
                    message: `Passport Expiry Date must be in the future. Passport Number: ${passportNumber}`,
                    variant: 'error',
                    mode: 'dismissable',
                }));
                return false;
            }
        }

        return true;
    }

    // validateAllDates() {
    //     const dateFields = this.template.querySelectorAll('lightning-input[type="date"]');
    //     const today = new Date();

    //     for (let field of dateFields) {
    //         const value = field.value;
    //         if (!value) continue; // Skip empty date fields

    //         const dateValue = new Date(value);
    //         const fieldName = field.name?.toLowerCase() || '';
    //         const label = field.label || 'Date';

    //         // Validate only meaningful fields
    //         if (fieldName.includes('expiry') && dateValue <= today) {
    //             field.classList.add('slds-has-error');
    //             field.setCustomValidity(`${label} should be a future date.`);
    //             field.reportValidity();
    //             return `${label} should be a future date.`;
    //         }

    //         if ((fieldName.includes('issue') || fieldName.includes('registration')) && dateValue > today) {
    //             field.classList.add('slds-has-error');
    //             field.setCustomValidity(`${label} cannot be a future date.`);
    //             field.reportValidity();
    //             return `${label} cannot be a future date.`;
    //         }

    //         // Clear error if previously invalid
    //         field.classList.remove('slds-has-error');
    //         field.setCustomValidity('');
    //         field.reportValidity();
    //     }

    //     return null; // All valid
    // }

    validateBuyerData() {
        const today = new Date();

        // Date fields validation config
        const dateFieldsToCheck = [
            { field: 'Company_Registration_Date__c', rule: 'past', label: 'Company Registration Date' },
            { field: 'Trade_License_Expiry_Date__c', rule: 'future', label: 'Trade License Expiry Date' },
            { field: 'Passport_Issue_Date__c', rule: 'past', label: 'Passport Issue Date' },
            { field: 'Passport_Expiry_Date__c', rule: 'future', label: 'Passport Expiry Date' },
            { field: 'ID_Issue_Date__c', rule: 'past', label: 'ID Issue Date' },
            { field: 'National_Expiry_Date__c', rule: 'future', label: 'National Expiry Date' },
            { field: 'Visa_Expiry_Date__c', rule: 'future', label: 'Visa Expiry Date' },
        ];

        // Regex for email validation
        const validEmailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,10}$/;
        const invalidComAfterSpecificDomainRegex = /@([a-zA-Z0-9.-]+)\.com(?!$)/;
        const multipleComRegex = /\.com.*\.com/;

        for (const buyer of this.lstAssJointBuyers) {
            // ----------- DATE VALIDATION -----------
            for (const fieldInfo of dateFieldsToCheck) {
                const rawValue = buyer[fieldInfo.field];
                if (rawValue) {
                    const dateValue = new Date(rawValue);
                    const formattedDate = dateValue.toLocaleDateString('en-GB'); // DD/MM/YYYY

                    if (fieldInfo.rule === 'past' && dateValue >= today) {
                        this.dispatchEvent(new ShowToastEvent({
                            title: `Invalid ${fieldInfo.label}`,
                            message: `${fieldInfo.label} must be in the past. Value: ${formattedDate}`,
                            variant: 'error',
                            mode: 'dismissable',
                        }));
                        return false;
                    }

                    if (fieldInfo.rule === 'future' && dateValue <= today) {
                        this.dispatchEvent(new ShowToastEvent({
                            title: `Invalid ${fieldInfo.label}`,
                            message: `${fieldInfo.label} must be in the future. Value: ${formattedDate}`,
                            variant: 'error',
                            mode: 'dismissable',
                        }));
                        return false;
                    }
                }
            }

            // ----------- EMAIL VALIDATION -----------
            const email = buyer.Email__c;
            if (email) {
                if (!validEmailRegex.test(email)) {
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Invalid Email',
                        message: `Please provide a valid Email ID: ${email}`,
                        variant: 'error',
                        mode: 'dismissable',
                    }));
                    return false;
                }
                if (
                    invalidComAfterSpecificDomainRegex.test(email) ||
                    multipleComRegex.test(email)
                ) {
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Invalid Email Format',
                        message: `Email contains invalid ".com" usage: ${email}`,
                        variant: 'error',
                        mode: 'dismissable',
                    }));
                    return false;
                }
            }

            // ----------- MOBILE VALIDATION -----------
            const mobile = buyer.Mobile__c;
            if (mobile) {
                if (mobile.startsWith('0')) {
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Invalid Mobile Number',
                        message: `Mobile number cannot start with 0: ${mobile}`,
                        variant: 'error',
                        mode: 'dismissable',
                    }));
                    return false;
                }
                if (mobile.length < 8) {
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Invalid Mobile Number',
                        message: `Mobile number must be at least 8 digits: ${mobile}`,
                        variant: 'error',
                        mode: 'dismissable',
                    }));
                    return false;
                }
            }
        }

        return true;
    }




    @track iscreated = false;
    // Added By Shafeen  22 Jul 2025
    async handleBuyerCreation(event) {

        const requiredFields = this.template.querySelectorAll(".ReqField,.ReqDataField,.slds-has-error");

        let isValid = true;
        requiredFields.forEach(field => {
            if (!field.value || field.classList.contains('slds-has-error')) {
                field.classList.add('slds-has-error');
                isValid = false;
                field.setCustomValidity("This field is required.");
                field.focus();
                field.reportValidity();

                if (field.dataset.id) {
                    this.activeSections = ['CaseDetails', 'buy' + field.dataset.id, 'kyc' + field.dataset.id];
                }

            } else {
                field.classList.remove('slds-has-error');
                field.setCustomValidity("");
                field.reportValidity();
            }
        });

        if (!isValid) {
            return;
        }

        const isDatesValid = this.validateBuyerData();
        if (!isDatesValid) {
            return;
        }


        if (!this.validateOwnershipTotal()) {
            return;
        }
        if (!this.validatePassportDates()) {
            return;
        }

        const result = await LightningConfirm.open({
            message: 'Are you sure you want to create buyers? This action cannot be undone. You will not be able to add new joint owners afterward.',
            variant: 'headerless',
            label: 'this is the aria-label value',
        });

        if (!result) {
            return;
        }



        this.lstAssJointBuyers = this.lstAssJointBuyers.map(record => {
            if (record.Id && record.Id.startsWith('temp_')) {
                return { ...record, Id: null, Buyer_Type__c: this.buyertype, Name: record.First_Name__c + ' ' + record.Last_Name__c };
            }
            return record;
        });

        this.caseRecord.AccountId = this.accountId;
        this.caseRecord.Existing_Customer_Unit__c = this.customerUnitId;
        this.caseRecord.Request_Sub_Type__c = this.caseRecord?.Request_Sub_Type__c == '--None--' ? null : this.caseRecord?.Request_Sub_Type__c;
        this.showSpinner = true;
        createBuyers({ buyers: this.lstAssJointBuyers, caseRecord: this.caseRecord })
            .then((result) => {

                this.caseRecord = result.caseRecord;
                this.lstAssJointBuyers = this.setdocuments(result.buyers, this.docRecords);
                this.updateAllBuyerLabels();
                this.activeSections = ['docDetails'];
                console.log('Buyers created successfully:', result);
                this.showSpinner = false;
                this.iscreated = true;
                this.updateDocumentRequirements();
                this.showToast('Success', 'Buyers saved successfully.', 'success');

            })
            .catch(error => {
                this.showSpinner = false;
                console.error('Error saving buyers:', error);
                this.showToast('Error', error.body?.message || 'Error saving buyers.', 'error');
            });
    }


    updateAllBuyerLabels() {
        this.lstAssJointBuyers = this.lstAssJointBuyers.map(buyer => {
            this.updateBuyerLabel(buyer);
            return buyer;
        });
    }
    // Added By Shafeen  22 Jul 2025

    setdocuments(lstAssJointBuyers, docRecords) {
        return lstAssJointBuyers.map(jb => {

            var matchedByerTypeDocs = docRecords.filter(doc =>
                (doc.Type_of_Customer__c || '').toLowerCase() === (jb.Buyer_Type__c || '').toLowerCase()
            );

            var matchedCountryOthers = matchedByerTypeDocs.filter(doc => (doc.Country_of_Residence__c == 'Others' && jb.Country_of_Residence__c != 'United Arab Emirates'));


            var matchedCountryDocs = matchedByerTypeDocs.filter(doc =>
                (doc.Country_of_Residence__c || '').toLowerCase() === (jb.Country_of_Residence__c || '').toLowerCase()
            );

            var notmatchedDoc = matchedByerTypeDocs.filter(doc =>
                (doc.Country_of_Residence__c || '').trim() === ''
            );

            const matchedDocs = [...matchedCountryOthers, ...matchedCountryDocs, ...notmatchedDoc];

            jb.documents = matchedDocs.map(doc => ({
                docName: doc.Document_Type__c,
                required: doc.Required__c
            }));

            return jb;
        });
    }




    // Added By Shafeen  22 Jul 2025
    addJointBuyer() {
        const newId = 'temp_' + Date.now(); // Temporary unique ID for UI use

        const count = this.lstAssJointBuyers.length;

        let label = '';
        let candelete = true;
        let primary = false;

        if (count === 0) {
            label = 'Primary Buyer';
            candelete = false;
            primary = true;
        } else {
            label = 'Joint Buyer ';
            candelete = true;
            primary = false;
        }

        const newJointBuyer = {
            Id: newId,
            kycId: 'kyc' + newId,
            buyId: 'buy' + newId,
            label: label,
            candelete: candelete,
            Primary_Party__c: primary,

        };

        this.lstAssJointBuyers = [...this.lstAssJointBuyers, newJointBuyer].map((buyer, index) => {
            const updatedBuyer = {
                ...buyer,
                Count: index
            };
            this.updateBuyerLabel(updatedBuyer);
            return updatedBuyer;
        });

        // Scroll after next render
        setTimeout(() => {
            const el = this.template.querySelector(`[data-id="${newId}"]`);
            if (el) {
                el.scrollIntoView({ behavior: 'smooth', block: 'start' });
            }
            this.activeSections = ['CaseDetails', newJointBuyer.buyId];

        }, 0);
        

    }

       renderedCallback() {
            if (!this.UJ) {
                    this.UJ = this.template.querySelector('c-utils-j-s');
                }
        }
    // Added By Shafeen  22 Jul 2025
    handleDelete(event) {
        const idToDelete = event.currentTarget.dataset.id;
        this.lstAssJointBuyers = this.lstAssJointBuyers.filter(jb => jb.Id !== idToDelete);
    }



    handlePreview(event) {
        const index = event.currentTarget.dataset.index;
        const file = this.filesUploaded[index];

        // Basic MIME type detection (based on filename)
        let mimeType = 'application/octet-stream';
        if (file.Title.endsWith('.pdf')) mimeType = 'application/pdf';
        else if (file.Title.endsWith('.jpg') || file.Title.endsWith('.jpeg')) mimeType = 'image/jpeg';
        else if (file.Title.endsWith('.png')) mimeType = 'image/png';

        const blob = this.base64ToBlob(file.VersionData, mimeType);
        const url = URL.createObjectURL(blob);
        window.open(url, '_blank');
    }

    base64ToBlob(base64, mimeType) {
        const byteChars = atob(base64);
        const byteNumbers = new Array(byteChars.length);
        for (let i = 0; i < byteChars.length; i++) {
            byteNumbers[i] = byteChars.charCodeAt(i);
        }
        const byteArray = new Uint8Array(byteNumbers);
        return new Blob([byteArray], { type: mimeType });
    }

    @track showCaseDetails = false;
    handleNext() {
        this.activeSections = [];
        // this.updateDocumentRequirements();
        if (!this.validateRequiredDocuments()) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Missing Required Documents',
                message: 'Please upload required documents before submitting.',
                variant: 'error',
                mode: 'dismissible' // auto-closes after a few seconds (~3–5 sec)
            }));

            this.activeSections = ['CaseDetails', 'docDetails'];


            return;
        }
        this.showCaseDetails = true;

        setTimeout(() => {
            this.activeSections = ['CaseDetail'];
        }, 0);


    }



    validateRequiredDocuments() {
        let hasError = false;

        this.lstAssJointBuyers = this.lstAssJointBuyers.map(jb => {
            jb.documents = jb.documents.map(doc => {
                if (doc.required && (!doc.fileList || doc.fileList.length === 0)) {
                    doc.hasError = true;
                    hasError = true;
                } else {
                    doc.hasError = false;
                }
                return doc;
            });
            return jb;
        });

        return !hasError; // true = valid, false = has errors
    }

    @track lstAssJointBuyers = [];

    handleProceed() {
        //debugger
        const requiredFields = this.template.querySelectorAll('.ReqField');

        let isValid = true;
        requiredFields.forEach(field => {
            if (!field.value || !field.checkValidity()) {
                field.classList.add('slds-has-error');
                isValid = false;
            } else {
                field.classList.remove('slds-has-error');
            }
        });

        if (isValid) {
            if (this.makeBuyerDobMandatory == true) {
                if (!this.buyerDobValue || this.buyerDobValue <= 0) {
                    this.showToast('Error', 'The buyers Age should be greater than or equal to 1 year', 'Error');
                    let element = this.template.querySelector('lightning-input[data-name="dateOfBirth"]');
                    console.log('Date of Birth element:', element);
                    if (element) {
                        element.reportValidity();
                    }
                    if (!element) {
                        console.error('Date of Birth field not found in the DOM. Ensure it exists.');
                        return;
                    }
                    this.isLoading = false;
                    return;
                }
                if (!isValid) {
                    console.log('Validation failed. Stopping navigation.');
                    return;
                }
            }
            console.log('All the fields are validated');
            this.showDetails = true;

            this.disablePrimaryFormfields = true;
            this.showButtons = true;

            console.log('chek buyr dtail ', this.buyerPrimaryData.Request_Sub_Type__c);
            if (this.buyerPrimaryData.Case_type == 'Add Joint Buyers') {
                this.configureFor_Add_Joint_Buyer();
            }
            if (this.buyerPrimaryData.Request_Sub_Type__c == 'Deceased') {
                //this.docList = this.buyerPrimaryData.Buyer_Type__c == 'Individual' ? this.docListIndividual : this.docListCorporate;
                this.primaryBuyer['docList'] = JSON.parse(JSON.stringify(this.docList));
                this.primaryBuyer['RequestSubType'] = this.buyerPrimaryData.Request_Sub_Type__c
                this.primaryBuyer['BuyerType'] = this.buyerPrimaryData.Buyer_Type__c
                if (this.buyerPrimaryData.Buyer_Type__c == 'Individual') {
                    this.primaryBuyer['isCountryResidenceIsUAE'] = this.buyerPrimaryData.Country == 'United Arab Emirates' ? true : false;
                    this.primaryBuyer['Date_of_Birth__c'] = this.buyerPrimaryData.Date_of_Birth__c;
                    this.primaryBuyer['Country_of_Residence__c'] = this.buyerPrimaryData.Country;
                    this.primaryBuyer['Nationality__c'] = this.buyerPrimaryData.Nationality;
                    this.primaryBuyer['Channel__c'] = 'CRM'
                    this.getDependantValuesOfChannelFun('CRM');
                    this.primaryBuyer['Platform_Source__c'] = 'CRM/UAE'
                    this.handlePlatformSourceChangeForPrimaryBuyerFun('CRM/UAE')
                    this.primaryBuyer['Medium__c'] = 'Call'
                    this.disablePrimaryBuyerFields();

                    if (!this.isDraftMode || this.primaryBuyer['docList'].length == 0) {
                        console.log('setting list');
                        this.docList = this.docListIndividual;
                        let docs = JSON.parse(JSON.stringify(this.docList))
                        docs.forEach(doc => {
                            if (doc.docName === 'National ID') {
                                doc.required = this.primaryBuyer.isCountryResidenceIsUAE;
                            }
                        });
                        this.primaryBuyer['docList'] = docs
                        console.log('doc list from parent up-->', docs)

                    }
                } else if (this.buyerPrimaryData.Buyer_Type__c == 'Corporate') {
                    this.primaryBuyer['Company_Registration_Date__c'] = this.buyerPrimaryData.Date_of_Birth__c;
                    this.primaryBuyer['Country_of_Registration__c'] = this.buyerPrimaryData.Country;
                    this.primaryBuyer['Nationality__c'] = this.buyerPrimaryData.Nationality;
                    this.primaryBuyer['Channel__c'] = 'CRM'
                    this.getDependantValuesOfChannelFun('CRM');
                    this.primaryBuyer['Platform_Source__c'] = 'CRM/UAE'
                    this.handlePlatformSourceChangeForPrimaryBuyerFun('CRM/UAE')
                    this.primaryBuyer['Medium__c'] = 'Call'

                    this.disablePrimaryBuyerFields();

                    if (!this.isDraftMode || this.primaryBuyer['docList'].length == 0) {
                        this.docList = this.docListCorporate;
                        let docs = JSON.parse(JSON.stringify(this.docList))
                        docs.forEach(doc => {
                            if (doc.docName === 'Authorized Signatory National ID Copy') {
                                doc.required = this.primaryBuyer.Country_of_Registration__c == 'United Arab Emirates' ? true : false
                            }
                        });
                        this.primaryBuyer['docList'] = docs;
                    }


                }
            } else if (this.buyerPrimaryData.Request_Sub_Type__c == 'Resale') {
                this.primaryBuyer['RequestSubType'] = this.buyerPrimaryData.Request_Sub_Type__c
                this.primaryBuyer['BuyerType'] = this.buyerPrimaryData.Buyer_Type__c
                // this.configureFor_Add_Joint_Buyer();
                if (this.buyerPrimaryData.Buyer_Type__c == 'Individual') {

                    /* this.primaryBuyer = {
                                          'Date_of_Birth__c' : this.buyerPrimaryData.Date_of_Birth__c,
                                          'Country_of_Residence__c' : this.buyerPrimaryData.Country,
                                          'Nationality__c' : this.buyerPrimaryData.Nationality
                                         
                                         }; */
                    //this.isCountryResidenceIsUAE = this.buyerPrimaryData.Country == 'United Arab Emirates' ? true : false
                    this.primaryBuyer['isCountryResidenceIsUAE'] = this.buyerPrimaryData.Country == 'United Arab Emirates' ? true : false;
                    this.primaryBuyer['Date_of_Birth__c'] = this.buyerPrimaryData.Date_of_Birth__c;
                    this.primaryBuyer['Country_of_Residence__c'] = this.buyerPrimaryData.Country;
                    this.primaryBuyer['Nationality__c'] = this.buyerPrimaryData.Nationality;
                    this.primaryBuyer['Channel__c'] = 'CRM'
                    this.getDependantValuesOfChannelFun('CRM');
                    this.primaryBuyer['Platform_Source__c'] = 'CRM/UAE'
                    this.handlePlatformSourceChangeForPrimaryBuyerFun('CRM/UAE')
                    this.primaryBuyer['Medium__c'] = 'Call'
                    this.disablePrimaryBuyerFields();


                    if (!this.isDraftMode || this.primaryBuyer['docList'].length == 0) {
                        console.log('setting list');
                        this.docList = this.docListIndividual;
                        let docs = JSON.parse(JSON.stringify(this.docList))
                        docs.forEach(doc => {
                            if (doc.docName === 'National ID') {
                                doc.required = this.primaryBuyer.isCountryResidenceIsUAE;
                            }
                        });
                        this.primaryBuyer['docList'] = docs
                        console.log('doc list from parent up-->', docs)

                    }

                } else if (this.buyerPrimaryData.Buyer_Type__c == 'Corporate') {

                    /* this.primaryBuyer = {'Company_Registration_Date__c' : this.buyerPrimaryData.Date_of_Birth__c,
                                          'Country_of_Registration__c' : this.buyerPrimaryData.Country,
                                          'Nationality__c' : this.buyerPrimaryData.Nationality
                                         }; */
                    this.primaryBuyer['Company_Registration_Date__c'] = this.buyerPrimaryData.Date_of_Birth__c;
                    this.primaryBuyer['Country_of_Registration__c'] = this.buyerPrimaryData.Country;
                    this.primaryBuyer['Nationality__c'] = this.buyerPrimaryData.Nationality;
                    this.primaryBuyer['Channel__c'] = 'CRM'
                    this.getDependantValuesOfChannelFun('CRM');
                    this.primaryBuyer['Platform_Source__c'] = 'CRM/UAE'
                    this.handlePlatformSourceChangeForPrimaryBuyerFun('CRM/UAE')
                    this.primaryBuyer['Medium__c'] = 'Call'

                    this.disablePrimaryBuyerFields();

                    if (!this.isDraftMode || this.primaryBuyer['docList'].length == 0) {
                        this.docList = this.docListCorporate;
                        let docs = JSON.parse(JSON.stringify(this.docList))
                        docs.forEach(doc => {
                            if (doc.docName === 'Authorized Signatory National ID Copy') {
                                doc.required = this.primaryBuyer.Country_of_Registration__c == 'United Arab Emirates' ? true : false
                            }
                        });
                        this.primaryBuyer['docList'] = docs;
                    }


                }
                console.log('check Indiv >> ', this.primaryBuyer);
            }
            console.log('check test cool');
            if (this.disableOwnershipPercentage) {
                this.primaryBuyer.Ownership_Percentage__c = 100;
            }
            console.log('check test cool');

            console.log('Check Buyer Cool');
            if (this.buyerPrimaryData.noOfJointBuyer < this.lstJointBuyers.length) {
                this.handleBuyerSubtracted(this.buyerPrimaryData.noOfJointBuyer);
            }
            console.log('this.primaryBuyer ', JSON.stringify(this.primaryBuyer));
        } else {
            console.error('Please fill in all required fields.');
        }
        this.isFirst = false;


    }

    handleBuyerSubtracted(currentNo) {
        console.log('Buyer subtracted >>', currentNo);
        let noOfElmnts = Number(this.lstJointBuyers.length) - Number(currentNo);
        console.log('check Number of element ', noOfElmnts);
        let indxToDlt = this.lstJointBuyers.length - noOfElmnts;
        let dltdBuyers = this.lstJointBuyers.splice(indxToDlt, noOfElmnts);
        this.lstJointBuyers = JSON.parse(JSON.stringify(this.lstJointBuyers));

        dltdBuyers.forEach((byr) => {
            if (byr.Id != undefined && byr.Id != null && byr.Id != '') {
                this.setDlt.add(byr.Id);
                if (byr.docList) {
                    byr.docList.forEach((rec) => {
                        if (rec.document__c != null && rec.document__c != undefined) {
                            this.setDlt.add(rec.document__c);
                        }
                    });
                }
            }
        });
    }

    disablePrimaryBuyerFields() {
        console.log('disablePrimaryBuyerFields in action >', this.buyerPrimaryData.Country);
        if (this.buyerPrimaryData.Country != null && this.buyerPrimaryData.Country != '' && this.buyerPrimaryData.Country != undefined) {
            this.primaryBuyer['disableCountry'] = true;
        }
        if (this.buyerPrimaryData.Nationality != null && this.buyerPrimaryData.Nationality != '' && this.buyerPrimaryData.Nationality != undefined) {
            this.primaryBuyer['disableNationality'] = true;
        }
        if (this.buyerPrimaryData.Date_of_Birth__c != null && this.buyerPrimaryData.Date_of_Birth__c != '' && this.buyerPrimaryData.Date_of_Birth__c != undefined) {
            this.primaryBuyer['disableDOB_R'] = true;
        }
        console.log(JSON.stringify(this.primaryBuyer));
    }

    handleEdit() {
        this.disablePrimaryFormfields = false;
        //this.lstJointBuyers = new Array();
        //this.primaryBuyer = {};
        this.showDetails = false;
        this.showButtons = false;
    }

    handleAddBuyer(event) {
        this.addIndividualBuyer();
    }

    addIndividualBuyer() {

        let temp = {
            'docList': JSON.parse(JSON.stringify(this.docListIndividual)),
            'Channel__c': 'CRM',
            'Platform_Source__c': 'CRM/UAE',
            'Medium__c': 'Call',
            'RequestSubType': this.buyerPrimaryData.Request_Sub_Type__c,
            'BuyerType': this.buyerPrimaryData.Buyer_Type__c,
            'parentType': 'JointBuyer'

        };
        this.handleChannelChangeForJointBuyerFun('CRM')
        this.handlePlatformSourceChangeForJointBuyerFun('CRM/UAE')
        console.log('Adding data');
        this.lstJointBuyers.push(temp);
        this.lstJointBuyers = this.lstJointBuyers.map((buyer, index) => {
            return {
                ...buyer,
                Count: index + 1
            };
        });
        console.log(' this.lstJointBuyers-->', JSON.stringify(this.lstJointBuyers));
    }

    deleteJointBuyer(event) {
        console.log('Deleting jb');
        let indexToDelete = event.target.dataset.index;
        console.log('Index ', indexToDelete);
        if (this.lstJointBuyers[indexToDelete].Id != undefined && this.lstJointBuyers[indexToDelete].Id != null) {
            this.setDlt.add(this.lstJointBuyers[indexToDelete].Id);
        }

        let newArray = [...this.lstJointBuyers];

        newArray.splice(indexToDelete, 1);

        this.lstJointBuyers = newArray;
    }
    //K1
    formatEmiratesId(event) {
        let value = (event.target.value);
        let attrValue = value.replaceAll('-', '');
        let isPrimary = event.currentTarget.dataset.isprimary;

        if (isPrimary = 'primary') {
            if (attrValue.length <= 3) {
                this.primaryBuyer['National_ID__c'] = attrValue;
            } else if (attrValue.length > 3 && attrValue.length <= 7) {
                this.primaryBuyer['National_ID__c'] = attrValue.slice(0, 3) + '-' + attrValue.slice(3);
            } else if (attrValue.length > 7 && attrValue.length <= 14) {
                this.primaryBuyer['National_ID__c'] = attrValue.slice(0, 3) + '-' + attrValue.slice(3, 7) + '-' + attrValue.slice(7, 14);
            } else if (attrValue.length > 14) {
                this.primaryBuyer['National_ID__c'] = attrValue.slice(0, 3) + '-' + attrValue.slice(3, 7) + '-' + attrValue.slice(7, 14) + '-' + attrValue.slice(14);
            }
            event.target.value = this.primaryBuyer['National_ID__c'];
        } else if (isPrimary = 'secondary') {
            let index = event.target.dataset.index;
            if (attrValue.length <= 3) {
                this.lstJointBuyers[index]['National_ID__c'] = attrValue;
            } else if (attrValue.length > 3 && attrValue.length <= 7) {
                this.lstJointBuyers[index]['National_ID__c'] = attrValue.slice(0, 3) + '-' + attrValue.slice(3);
            } else if (attrValue.length > 7 && attrValue.length <= 14) {
                this.lstJointBuyers[index]['National_ID__c'] = attrValue.slice(0, 3) + '-' + attrValue.slice(3, 7) + '-' + attrValue.slice(7, 14);
            } else if (attrValue.length > 14) {
                this.lstJointBuyers[index]['National_ID__c'] = attrValue.slice(0, 3) + '-' + attrValue.slice(3, 7) + '-' + attrValue.slice(7, 14) + '-' + attrValue.slice(14);
            }
            event.target.value = this.lstJointBuyers[index]['National_ID__c'];
        } else {
            const fieldName = event.target.name;
            const fieldValue = event.detail.value;
            const recordId = event.currentTarget.dataset.id;
            this.lstAssJointBuyers = this.lstAssJointBuyers.map(jb => {
                if (jb.Id === recordId) {
                    const updatedBuyer = {
                        ...jb,
                        [fieldName]: fieldValue
                    };
                    if (attrValue.length <= 3) {
                        updatedBuyer['National_ID__c'] = attrValue;
                    } else if (attrValue.length > 3 && attrValue.length <= 7) {
                        updatedBuyer['National_ID__c'] = attrValue.slice(0, 3) + '-' + attrValue.slice(3);
                    } else if (attrValue.length > 7 && attrValue.length <= 14) {
                        updatedBuyer['National_ID__c'] = attrValue.slice(0, 3) + '-' + attrValue.slice(3, 7) + '-' + attrValue.slice(7, 14);
                    } else if (attrValue.length > 14) {
                        updatedBuyer['National_ID__c'] = attrValue.slice(0, 3) + '-' + attrValue.slice(3, 7) + '-' + attrValue.slice(7, 14) + '-' + attrValue.slice(14);
                    }
                    event.target.value = updatedBuyer['National_ID__c'];
                    return updatedBuyer;
                }
            });
        }
    }//K1

    handledPrimaryBuyerDetailChanged(event) {
        console.log('check inp ', event.target.name);
        const fieldName = event.target.name;
        const fieldValue = event.detail.value;

        if (fieldName === 'Mobile__c') {
            const isValid = /^[1-9][0-9]{7,}$/.test(fieldValue);

            if (!isValid) {
                event.target.setCustomValidity('Mobile number must not start with 0 and should have a minimum of 8 digits.');
            } else {
                event.target.setCustomValidity('');
            }

            event.target.reportValidity();
        }

        if (event.target.checkValidity()) {
            this.primaryBuyer[fieldName] = fieldValue;
        }
        //K1
        if (this.primaryBuyer['Nationality__c'] === 'United Arab Emirates' ||
            this.primaryBuyer['Country_of_Residence__c'] === 'United Arab Emirates') {
            this.primaryBuyer.isCountryResidenceIsUAE = true;
        } else {
            this.primaryBuyer.isCountryResidenceIsUAE = false;
        }   //Passport was already required as True in UI
        //K1
    }

    handledSecondaryBuyerDetailChanged(event) {
        console.log('check inp ', event.target.name);

        let index = event.target.dataset.index;

        this.lstJointBuyers[index][event.target.name] = event.detail.value;

        console.log('>>>> ', JSON.stringify(this.lstJointBuyers));
        if (event.target.name == 'Country_of_Residence__c') {
            this.lstJointBuyers[index]['isCountryResidenceIsUAE'] = event.detail.value == 'United Arab Emirates' ? true : false;
            // let docs = JSON.parse(JSON.stringify(this.docList))
            // docs.forEach(doc => {
            //     if (doc.docName === 'National ID') {
            //         doc.required = this.lstJointBuyers[index].isCountryResidenceIsUAE;
            //     }
            // });
            // this.lstJointBuyers[index].docList = docs
        }
        // else  if(event.target.name=='Visa_Number__c'){
        //     let val = event.detail.value !=''?true:false
        //     let docs = JSON.parse(JSON.stringify(this.docListIndividual))
        //     docs.forEach(doc => {
        //         if (doc.docName === 'Visa') {
        //             doc.required = val
        //         }
        //     });
        //     this.lstJointBuyers[index].docList = docs
        // }
        //K1
        if (this.lstJointBuyers[index]['Nationality__c'] === 'United Arab Emirates' ||
            this.lstJointBuyers[index]['Country_of_Residence__c'] == 'United Arab Emirates') {
            this.lstJointBuyers[index].isCountryResidenceIsUAE = true;
        } else {
            this.lstJointBuyers[index].isCountryResidenceIsUAE = false;
        }   //Passport was already required as True in UI
        //K1
    }

    handleSaveBuyer(event) {
        console.log('check button ', event.target.name);
        let isValid = true;

        this.mapSafeToSubmit.forEach((rec) => {
            if (isValid) {
                if (!rec.safe) {
                    isValid = false;
                }
            }
        });
        if (this.lstJointBuyers) {
            this.validateJointBuyers(this.lstJointBuyers);
            isValid = this.valid;
            if (!isValid) {
                return;
            }
        }
        if (this.primaryBuyer) {
            this.validatePrimaryBuyer(this.primaryBuyer);
            isValid = this.valid;
            if (!isValid) {
                return;
            }
        }


        if (!isValid) {
            this.showToast('Wait ', 'Document upload in progress', 'error');
            return;
        }

        console.log('check joint buyers count ', this.buyerPrimaryData.noOfJointBuyer, ' >> ', this.lstJointBuyers.length);
        if (Number(this.buyerPrimaryData.noOfJointBuyer) > this.lstJointBuyers.length) {
            this.showToast('Error ', 'Please add joint buyers', 'error');
            return;
        }

        const requiredFields = this.template.querySelectorAll('.ReqDataField');
        //   let isValid = true;
        console.log('check data fields length ', requiredFields.length);
        requiredFields.forEach(field => {
            console.log('check filed validity >>>> ', field.checkValidity());
            if (!field.value || !field.checkValidity()) {
                field.classList.add('slds-has-error');
                isValid = false;
                this.showToast('Invalid Data inputs', 'Please check your provided inputs', 'error');
                return;

            } else {
                field.classList.remove('slds-has-error');
            }
        });


        // return;
        if (this.buyerPrimaryData.Agency_Available == true && isValid) {
            isValid = this.validateAgencyDetails();
            console.log('>>>>>>>  check agency Details  ', isValid);
            if (!isValid) {
                this.showToast('Agency Input needed', 'Please enter agency information', 'error');
                return;
            }
        }

        console.log('poa validation');

        if (this.buyerPrimaryData.Buyer_POA == true && isValid) {
            console.log('poa validation');
            let status = this.validateDOCByClass('.BuyerPOA');

            isValid = status.allRequiredUploaded;

            if (status.allRequiredUploaded) {
                this.POADetail['buyerPOA'] = [];
                //this.POADetail['buyerPOA'] = status['docList'][0].document__c;
                status['docList'].forEach((rec1) => {
                    this.POADetail['buyerPOA'].push(rec1.document__c);
                });
            }
            console.log(' chack status ', JSON.stringify(status));
            if (!isValid) {

                this.showToast('Buyer POA error', 'Please Upload buyer POA', 'error');
                return;
            }
        }

        if (this.buyerPrimaryData.Seller_POA == true && isValid) {
            let status = this.validateDOCByClass('.SellerPOA');

            isValid = status.allRequiredUploaded;
            console.log(' chack status ', JSON.stringify(status));
            if (status.allRequiredUploaded) {
                //this.POADetail['sellerPOA'] = status['docList'][0].document__c;
                this.POADetail['sellerPOA'] = [];
                status['docList'].forEach((rec1) => {
                    this.POADetail['sellerPOA'].push(rec1.document__c);
                });
            }

            if (!isValid) {
                this.showToast('Seller POA error', 'Please Upload Seller POA', 'error');
                return;
            }
        }


        // to check ownership percentage is 100
        console.log('check ownership ');
        if (!isValid) {
            this.showToast('Invalid Data inputs', 'Please check your provided inputs', 'error');

        } else if (!this.checkOwnershipPercent()) {
            isValid = false;
            this.showToast('Ownership Percentage Error', 'Ownership percentage should be 100 exactly', 'error');
        } else if (!this.validateDocUploads()) {
            isValid = false;
            this.showToast('Required Document missing', 'Please upload the mandatory documents', 'error');
        } else if (!isValid) {
            isValid = false;
            this.showToast('Invalid Input', 'Please check for the required field ', 'error');
        } else if (isValid) {
            //this.showSpinner =true;

            this.primaryBuyer['Buyer_Type__c'] = this.buyerPrimaryData.Buyer_Type__c;

            this.lstJointBuyers.forEach((byr) => {
                byr['Buyer_Type__c'] = this.buyerPrimaryData.Buyer_Type__c;
            });

            console.log('Check case record type creating buyers ', this.caseRecordType);
            console.log('check buyer map ', JSON.stringify(this.mapBuyerAndDocs));

            this.mapBuyerAndDocs.forEach((zz, k) => {
                console.log('zz ', JSON.stringify(zz));
                console.log('check k ', k);
            });

            console.log('cehck primary Data ', JSON.stringify(this.buyerPrimaryData.Buyer_POA));

            let srInfo = {
                'cseId': this.cseObj.Id,
                'buyerType': this.buyerPrimaryData.Buyer_Type__c,
                'requestType': this.buyerPrimaryData.Request_Type__c,
                'suRequestType': this.buyerPrimaryData.Request_Sub_Type__c,
                'relation': this.buyerPrimaryData.RelationType,
                'customerUnitId': this.customerUnitId,
                'caseRecordType': this.caseRecordType,
                'untrackedAgency': this.agencyDetails.untrackedAgency,
                'agencyId': this.agencyDetails.existingAgency,
                'caseStatus': 'Submitted',
                'jointBuyersCount': Number(this.buyerPrimaryData.noOfJointBuyer),
                'isBuyerPOA': this.buyerPrimaryData.Buyer_POA == undefined ? false : this.buyerPrimaryData.Buyer_POA,
                'isSellerPOA': this.buyerPrimaryData.Seller_POA == undefined ? false : this.buyerPrimaryData.Seller_POA,
                'agencyAvailable': this.buyerPrimaryData.Agency_Available == undefined ? false : this.buyerPrimaryData.Agency_Available,
                'courtOrders': this.buyerPrimaryData.Court_Orders__c == undefined ? false : this.buyerPrimaryData.Court_Orders__c,
                'assignmentFee': Number(this.assignmentFees),
                'balanceToPay': Number(this.cuDetails.Outstanding_Amont__c),
                'assignmentFeeWaveOff': this.buyerPrimaryData.Assignment_Fee_Wave_Off__c ? true : false,
                'buyerTypeCountryOfResidence': this.buyerPrimaryData.Country == 'United Arab Emirates' ? true : false
            };

            console.log('Check the byr POA >> ', JSON.stringify(this.buyerPrimaryData.Buyer_POA));
            if (this.buyerPrimaryData.Buyer_POA == true) {
                srInfo['buyerPOA'] = this.POADetail.buyerPOA;
                console.log('Buyer POA Id ', JSON.stringify(this.POADetail.buyerPOA));
                console.log('Buyer POA Id 2 >> ', JSON.stringify(srInfo['buyerPOA']));
            }
            console.log('Buyer POA Id ', JSON.stringify(this.POADetail.buyerPOA));
            if (this.buyerPrimaryData.Seller_POA == true) {
                srInfo['sellerPOA'] = this.POADetail.sellerPOA;
                console.log('Seller POA Id ', JSON.stringify(this.POADetail.sellerPOA));
            }
            console.log('Seller POA Id ', JSON.stringify(this.POADetail.sellerPOA));
            let additionalDoc = this.template.querySelector('.AdditionalDocs');

            let docStatus = additionalDoc.getStatus();
            console.log('Check doc status for additinal ', JSON.stringify(docStatus));
            let caseRelatedDocs = [];
            if (docStatus.allRequiredUploaded) {
                docStatus.docList.forEach((doc) => {
                    caseRelatedDocs.push(doc.document__c);
                });
            }

            srInfo['additinalDocs'] = caseRelatedDocs;

            let primaryBuyerObj = {
                'buyer': this.primaryBuyer,
                'docList': this.mapBuyerAndDocs.get('primaryBuyer')
            };
            console.log('check primary buyr ', primaryBuyerObj);
            console.log('check primary buyr ', JSON.stringify(primaryBuyerObj));

            let jointBuyers = [];

            this.lstJointBuyers.forEach((byr, indx) => {
                let temp = {
                    'buyer': byr,
                    'docList': this.mapBuyerAndDocs.get(indx)
                };

                jointBuyers.push(temp);
            });

            console.log('srInfo ::::: ' + JSON.stringify(srInfo));
            console.log('primaryBuyerObj ::::: ' + JSON.stringify(primaryBuyerObj));
            this.showSpinner = true;

            const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
            console.log('uploadDocComp.getStatus() :::: ' + JSON.stringify(uploadDocComp.getStatus()));
            const isValid = true;
            let cvids = [];
            this.mapSafeToSubmit.forEach((rec) => {
                if (isValid) {
                    if (rec.cvId && !cvids.includes(rec.cvId))
                        cvids.push(rec.cvId);
                    if (!rec.safe) {
                        isValid = false;
                    }
                }
            });

            if (!isValid) {
                this.isLoading = false;
                this.showToast('Wait', 'Document upload in progress.', 'error');
                return;
            }

            if (uploadDocComp && isValid) {
                let obj = uploadDocComp.getStatus();
                console.log('uploadDocComp.getStatus() :::: ' + uploadDocComp.getStatus());
                obj.docList.forEach(obj => {
                    obj.documentId = obj.document__c;
                });
                createBuyer({
                    'primaryBuyer': primaryBuyerObj,
                    'lstJointBuyers': jointBuyers,
                    'srInfoObj': srInfo,
                    'lstDlt': Array.from(this.setDlt)
                }).then((data) => {
                    console.log(JSON.stringify(data));
                    console.log('Data ', data);
                    if (data.success == 'success') {
                        let caseId = data.caseId
                        if (cvids && cvids.length) {
                            associateCaseNContentVersions({ caseId: caseId, documents: cvids })
                                .then((result) => {
                                    console.log('Everything done');
                                    this.showSpinner = false;
                                    this.showToast('Success', 'Case created Succesfully', 'success');
                                    this.navigateToCase(caseId);

                                })
                                .catch((error) => {

                                });
                        }


                    } else if (data.success == 'error') {
                        console.log('Error Occured');
                        this.showSpinner = false;
                        this.showToast('Error', 'Error Occured in Transaction', 'error');
                    }
                }).catch((error) => {
                    this.showSpinner = false;
                    console.log('Error >> ', error);
                });
            } else {
                console.log('obj.allRequiredUploaded---' + obj.allRequiredUploaded);
                if (!obj.allRequiredUploaded) {
                    //this.showToast('Error', 'Required Documents not Uploaded','error');
                    this.showToast('Error', 'all required files not uploaded.', 'error');
                }
                this.showSpinner = false;
                console.log('all required files not uploaded');
            }
        }
    }

    validatePrimaryBuyer(obj) {
        this.valid = true;
        if (obj != undefined && obj != {}) {
            for (const field in obj) {
                if (field.toLowerCase().includes('email') && obj[field] != undefined && obj[field] != "") {

                    let email = obj[field];
                    const validEmailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,10}$/;

                    const invalidComAfterSpecificDomainRegex = /@([a-zA-Z0-9.-]+)\.com(?!$)/;
                    const multipleComRegex = /\.com.*\.com/;

                    if (email != undefined && email != "") {
                        if (validEmailRegex.test(email)) {
                            if (
                                invalidComAfterSpecificDomainRegex.test(email) ||
                                multipleComRegex.test(email)
                            ) {
                                this.showToast(
                                    'Error',
                                    'Invalid: Extra characters found after ".com" for specific domain or multiple ".com" found',
                                    'error'
                                );
                                this.valid = false;
                                this.showSpinner = false;
                                return;
                            }
                        } else {
                            this.showToast('Error', 'Please provide a valid email Id', 'error');
                            this.valid = false;
                            this.showSpinner = false;
                            return;
                        }
                    }
                }
                if ((field.toLowerCase().includes('mobile') || field.toLowerCase().includes('phone') && !field.toLowerCase().includes('code')) && obj[field] != undefined && obj[field] != "") {
                    let mobileNumber = obj[field]
                    if (mobileNumber != undefined && mobileNumber != "") {
                        if (mobileNumber.startsWith('0')) {
                            this.showToast('Error', 'Mobile number cannot start with 0', 'error');
                            this.valid = false;
                            this.showSpinner = false;
                            // window.alert('Mobile number cannot start with 0')
                            return;
                        }
                        if (mobileNumber.length < 8) {
                            this.showToast('Error', 'Please enter at least 8 digits for Mobile Number', 'error');
                            this.valid = false;
                            this.showSpinner = false;
                            // window.alert('Please enter at least 8 digits for Mobile Number')
                            return;
                        }
                    }
                }
            }
        }
    }

    validateJointBuyers(objList) {
        this.valid = true;
        if (objList != undefined && objList != {}) {
            objList.forEach((obj) => {
                for (const field in obj) {
                    if (field.toLowerCase().includes('email') && obj[field] != undefined && obj[field] != "") {

                        let email = obj[field];
                        const validEmailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,10}$/;

                        const invalidComAfterSpecificDomainRegex = /@([a-zA-Z0-9.-]+)\.com(?!$)/;
                        const multipleComRegex = /\.com.*\.com/;

                        if (email != undefined && email != "") {
                            if (validEmailRegex.test(email)) {
                                if (
                                    invalidComAfterSpecificDomainRegex.test(email) ||
                                    multipleComRegex.test(email)
                                ) {
                                    this.showToast(
                                        'Error',
                                        'Invalid: Extra characters found after ".com" for specific domain or multiple ".com" found',
                                        'error'
                                    );
                                    this.valid = false;
                                    this.showSpinner = false;
                                    break;
                                }
                            } else {
                                this.showToast('Error', 'Please provide a valid email Id', 'error');
                                this.valid = false;
                                this.showSpinner = false;
                                break;
                            }
                        }
                    }
                    if ((field.toLowerCase().includes('mobile') || field.toLowerCase().includes('phone') && !field.toLowerCase().includes('code')) && obj[field] != undefined && obj[field] != "") {
                        let mobileNumber = obj[field]
                        if (mobileNumber != undefined && mobileNumber != "") {
                            if (mobileNumber.startsWith('0')) {
                                this.showToast('Error', 'Mobile number cannot start with 0', 'error');
                                this.valid = false;
                                this.showSpinner = false;
                                // window.alert('Mobile number cannot start with 0')
                                break;
                            }
                            if (mobileNumber.length < 8) {
                                this.showToast('Error', 'Please enter at least 8 digits for Mobile Number', 'error');
                                this.valid = false;
                                this.showSpinner = false;
                                // window.alert('Please enter at least 8 digits for Mobile Number')
                                break;
                            }
                        }
                    }
                }
            })
        }
    }

    validateDOCByClass(cls) {
        this.template.querySelector(cls).validateInputs();
        console.log('this.template.querySelector(cls).getStatus() ::::: ' + this.template.querySelector(cls).getStatus());
        return this.template.querySelector(cls).getStatus();
    }

    validateAgencyDetails() {
        if ((this.agencyDetails.untrackedAgency != null && this.agencyDetails.untrackedAgency != undefined && this.agencyDetails.untrackedAgency != '')
            ||
            (this.agencyDetails.existingAgency != null && this.agencyDetails.existingAgency != undefined && this.agencyDetails.existingAgency != '')
        ) {
            return true;
        }
        return false;

    }

    validateDocUploads(m) {
        console.log('validate docs in action');
        let isValid = true;

        const uploadDocsElements = this.template.querySelectorAll('c-crm_-upload-docs');
        console.log('check length ', uploadDocsElements.length);
        for (let i = 0; i < uploadDocsElements.length; i++) {
            let status = uploadDocsElements[i].getStatus();
            console.log('this first loop  and length ', JSON.stringify(status.docList));

            for (let j = 0; j < status.docList.length; j++) {

                if (this.mapBuyerAndDocs.has(status.docList[j].parent)) {
                    console.log('check j ', j);
                    this.mapBuyerAndDocs.get(status.docList[j].parent).push(
                        {
                            'docId': status.docList[j].docId,
                            'docFileName': status.docList[j].docFileName,
                            'docName': status.docList[j].docName,
                            'documentId': status.docList[j].document__c
                        }
                    );
                } else {
                    console.log('check else j ', j);

                    let temp = {
                        'docId': status.docList[j].docId,
                        'docFileName': status.docList[j].docFileName,
                        'docName': status.docList[j].docName,
                        'documentId': status.docList[j].document__c
                    };
                    let lst = [];
                    lst.push(temp);
                    this.mapBuyerAndDocs.set(status.docList[j].parent, lst);
                }
            }
            console.log('check doc validdity ', isValid);
            console.log('this first loop 2 ', status.allRequiredUploaded);

            if (!status.allRequiredUploaded && m != 'draft') {
                console.log('inside if');
                isValid = false;
                this.mapBuyerAndDocs = new Map();
                console.log('Validating inputs by child from parent>>>>>>');
                uploadDocsElements[i].validateInputs();
                // this.showToast('Error', 'Check '+uploadDocsElements[i].parent+' Documents', 'error');
                break;
            }
        }


        console.log('check return value ', isValid);
        return isValid;
    }

    validateFileInputs() {
        const requiredFields = this.template.querySelectorAll('.ReqDocument');

        let isValid = true;
        requiredFields.forEach(field => {
            console.log('Check val ', field.value, ' >>> ', field.required);
            if (!field.value && field.required) {
                field.classList.add('slds-has-error');
                isValid = false;
            } else {
                field.classList.remove('slds-has-error');
            }
        });

        if (isValid) {
            console.log('All the documents are validated');
        } else {
            console.error('Please fill in all required fields.');
        }
        return isValid;
    }

    getDocumentList() {
        console.log('getting document in action');
        this.uploadedDocList = [];

        const docFields = this.template.querySelectorAll('.BuyerDoc');
        console.log('got the list');
        docFields.forEach((fld) => {
            console.log('check length ', fld.files.length);
            console.log('check buyer  >> >> ', fld.dataset.buyer);

            if (fld.files.length > 0) {
                console.log('array added');
                Array.from(fld.files).forEach((fle) => {
                    const reader = new FileReader();

                    reader.onload = (event) => {
                        const fileContent = event.target.result;
                        const base64 = reader.result.split(',')[1];
                        console.log('fine till obj ');
                        let temp = {
                            'fileName': fle.name,
                            'fileContents': base64,
                            'contentType': fle.type
                        };
                        console.log('fine after obj ');
                        let obj = { 'Id': 11, 'fileInfo': temp };
                        console.log('fine on last line');
                        // this.uploadedDocList.push(obj);

                    };

                    reader.readAsText(fle);

                    console.log('Will read t ');
                });
            }
        });
    }

    checkOwnershipPercent() {
        let ownrPercentage = Number(this.primaryBuyer['Ownership_Percentage__c']);

        this.lstJointBuyers.forEach((byr) => {
            console.log('Numbered');
            ownrPercentage = Number(ownrPercentage) + Number(byr['Ownership_Percentage__c']);
        });

        console.log('check percentage ', ownrPercentage);
        if (ownrPercentage == 100) {
            return true;
        }
        return false;
    }

    configureFor_Add_Joint_Buyer() {
        console.log('Config for joint buyers addition');
        console.log('check existing ', this.existingBuyers);

        getExistingBuyers({ 'recId': this.customerUnitId }).then((data) => {
            console.log('check buyer data ', data);
            if (data) {

                this.buyerPrimaryData.Buyer_Type__c = data.primaryBuyer.Buyer_Type__c;

                this.primaryBuyer = JSON.parse(JSON.stringify(data.primaryBuyer));

                this.primaryBuyer.disableFields = true;

            }
        }).catch((error) => {
            console.log('Error ', error);
        });
    }

    showToast(title, msg, variant) {
        const evt = new ShowToastEvent({
            'title': title,
            'message': msg,
            'variant': variant
        });
        this.dispatchEvent(evt);
    }

    handleDocUploadFinished(event) {
        console.log('Doc Upload Done');
        console.log('check name', event.detail.files[0].name);
        console.log('check Id ', event.detail.files[0].documentId);
        console.log('check input buyer  ', event.target.dataset.buyer);
    }

    handleCancel() {

        this.showSpinner = true;
        if (this.caseRecord?.Id) {
            deleteCaseIfNew({ caseId: this.caseRecord.Id })
                .then(() => {
                    this.navigateToRecord(this.accountId, 'Account');
                })
                .catch(error => {
                    console.error('Error in handleCancel:', error);
                    this.dispatchEvent(new ShowToastEvent({
                        title: 'Error',
                        message: error.body?.message || 'Unable to cancel the case.',
                        variant: 'error'
                    }));
                })
                .finally(() => {
                    this.showSpinner = false;
                });
        } else {
            this.navigateToRecord(this.accountId, 'Account');
            this.showSpinner = false;
        }
    }

    disconnectedCallback() {
        console.log('disconnectedCallBack==>', this.caseRecord);
        if (this.caseRecord?.Id) {
            deleteCaseIfNew({ caseId: this.caseRecord.Id })
                .then(() => {
                    console.log('Case and related buyers deleted (if status = New)');
                })
                .catch(error => {
                    console.error('Error during cleanup in disconnectedCallback:', error);
                });
        }
    }

    navigateToCase(caseId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: caseId,
                objectApiName: 'Case',
                actionName: 'view'
            },
        });
    }

    agencyDetailChanged(event) {
        let value = event.detail.value;
        this.agencyDetails[event.target.name] = value
        this.isregestriedAgency = value != '' ? true : false
        console.log('this.isregestriedAgency-->', this.isregestriedAgency)
    }

    handleAgencyValueChanged(event) {
        console.log('custom lookup value >> ', JSON.stringify(event.detail.selectedRecord));
        if (event.detail.selectedRecord != null && event.detail.selectedRecord != undefined) {
            this.agencyDetails['existingAgency'] = event.detail.selectedRecord.Id;
            this.isUnregestriedAgency = true
        } else {
            this.agencyDetails['existingAgency'] = null;
            this.isUnregestriedAgency = false
        }

        console.log('check agency details ', JSON.stringify(this.agencyDetails));
    }

    handleSaveAsDraft(event) {
        console.log('check buyer primary Data new >', JSON.stringify(this.buyerPrimaryData));
        console.log('check caseId  ', JSON.stringify(this.cseObj.Id));
        let isValid = true;
        this.mapSafeToSubmit.forEach((rec) => {
            if (isValid) {
                if (!rec.safe) {
                    isValid = false;
                }
            }
        });

        if (!isValid) {
            this.showToast('Wait ', 'Document upload in progress', 'error');
            return;
        }


        this.showSpinner = true;
        let srInfo = {
            'cseId': this.cseObj.Id,
            'buyerType': this.buyerPrimaryData.Buyer_Type__c,
            'requestType': this.buyerPrimaryData.Request_Type__c,
            'suRequestType': this.buyerPrimaryData.Request_Sub_Type__c,
            'relation': this.buyerPrimaryData.RelationType,
            'customerUnitId': this.customerUnitId,
            'caseRecordType': this.caseRecordType,
            'untrackedAgency': this.agencyDetails.untrackedAgency,
            'agencyId': this.agencyDetails.existingAgency,
            'caseStatus': 'Draft',
            'jointBuyersCount': Number(this.buyerPrimaryData.noOfJointBuyer),
            'isBuyerPOA': this.buyerPrimaryData.Buyer_POA == undefined ? false : this.buyerPrimaryData.Buyer_POA,
            'isSellerPOA': this.buyerPrimaryData.Seller_POA == undefined ? false : this.buyerPrimaryData.Seller_POA,
            'agencyAvailable': this.buyerPrimaryData.Agency_Available == undefined ? false : this.buyerPrimaryData.Agency_Available,
            'courtOrders': this.buyerPrimaryData.Court_Orders__c == undefined ? false : this.buyerPrimaryData.Court_Orders__c,
            'assignmentFee': Number(this.assignmentFees),
            'balanceToPay': Number(this.cuDetails.Outstanding_Amont__c),
            'assignmentFeeWaveOff': this.buyerPrimaryData.Assignment_Fee_Wave_Off__c ? true : false,
            'buyerTypeCountryOfResidence': this.buyerPrimaryData.Country == 'United Arab Emirates' ? true : false
        };

        this.validateDocUploads('draft');

        let primaryBuyerObj = {
            'buyer': this.primaryBuyer,
            'docList': this.mapBuyerAndDocs.get('primaryBuyer')
        };

        let jointBuyers = [];

        this.lstJointBuyers.forEach((byr, indx) => {
            let temp = {
                'buyer': byr,
                'docList': this.mapBuyerAndDocs.get(indx)
            };

            jointBuyers.push(temp);
        });

        let additionalDoc = this.template.querySelector('.AdditionalDocs');

        let docStatus = additionalDoc.getStatus();
        console.log('Check doc status for additinal ', JSON.stringify(docStatus));
        let caseRelatedDocs = [];

        docStatus.docList.forEach((doc) => {
            if (doc.document__c != null && doc.document__c != undefined) {
                caseRelatedDocs.push(doc.document__c);
            }

        });


        srInfo['additinalDocs'] = caseRelatedDocs;


        if (this.buyerPrimaryData.Buyer_POA == true) {
            console.log('poa validation');
            let status = this.validateDOCByClass('.BuyerPOA');
            if (status.allRequiredUploaded) {
                this.POADetail['buyerPOA'] = status['docList'][0].document__c;
            }
        }

        if (this.buyerPrimaryData.Seller_POA == true) {
            let status = this.validateDOCByClass('.SellerPOA');
            console.log(' chack status ', JSON.stringify(status));
            if (status.allRequiredUploaded) {
                this.POADetail['sellerPOA'] = status['docList'][0].document__c;
            }
        }

        if (this.buyerPrimaryData.Buyer_POA == true) {
            srInfo['buyerPOA'] = this.POADetail.buyerPOA;
            console.log('Buyer POA Id ', JSON.stringify(this.POADetail.buyerPOA));
            console.log('Buyer POA Id 2 >> ', JSON.stringify(srInfo['buyerPOA']));
        }
        console.log('Buyer POA Id ', JSON.stringify(this.POADetail.buyerPOA));
        if (this.buyerPrimaryData.Seller_POA == true) {
            srInfo['sellerPOA'] = this.POADetail.sellerPOA;
            console.log('Seller POA Id ', JSON.stringify(this.POADetail.sellerPOA));
        }


        console.log('check delatable before draft ', JSON.stringify(Array.from(this.setDlt)));
        saveDraft({
            'primaryBuyer': primaryBuyerObj,
            'lstJointBuyers': jointBuyers,
            'srInfoObj': srInfo,
            'lstDlt': Array.from(this.setDlt)
        }).then((data) => {
            console.log('Data ', data);
            if (data.success == 'success') {

                console.log('Draf done');
                this.showSpinner = false;
                this.showToast('Success', 'Drafted Succesfully', 'success');
                this.navigateToCase(data.caseId);
                this.showSpinner = false;

            } else if (data.success == 'success') {
                this.showSpinner = false;
                this.showToast('Error', 'Error in transaction', 'error');
            }
        }).catch((error) => {
            console.log('Error >> ', error);
            this.showSpinner = false;

        });
        this.mapBuyerAndDocs = new Map();
    }

    handleAddToMap(event) {
        // console.log('add to map in action', JSON.stringify(event.detail));

        // this.mapSafeToSubmit.set(event.detail.docUniqueName, event.detail.cdId);
        // console.log('process done on updation ');
        console.log('in handleAddToMap' + event.detail);
        this.mapSafeToSubmit.set(event.detail.cdId, event.detail);
        console.log('in handleAddTomap Process clean ended', event.detail.parent);
    }

    handleUpdateToMap(event) {
        // console.log('check update to map clean end ', JSON.stringify(event.detail));
        // this.mapSafeToSubmit.set(event.detail.docUniqueName, event.detail);
        // console.log('process clean ended');

        let olddata = this.mapSafeToSubmit.get(event.detail.cdId);
        let newdata = event.detail;
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.mapSafeToSubmit.set(event.detail.cdId, newdata);
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if (obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.docList = uploadDocComp.getStatus().docList

    }

    async loadDraftedDetails() {
        this.showSpinner = true;
        this.isDraftMode = true;
        console.log('check draft details');
        let temp = {};
        temp.Request_Type__c = this.cseObj.Request_Type__c;

        if (temp.Request_Type__c != undefined || temp.Request_Type__c != null || temp.Request_Type__c != '') {
            //  this.reqSubTypeAction.showReqSubType = true;

            let event = {};
            event.detail = { 'value': this.cseObj.Request_Type__c },
                event.target = { 'name': 'Request_Type__c' };
            console.log('triggering the event ');

            this.buyerDetailChanged(event);
            temp.Request_Type__c = this.cseObj.Request_Type__c;


            event.detail = { 'value': this.cseObj.Request_Sub_Type__c },
                event.target = { 'name': 'Request_Sub_Type__c' };
            console.log('triggering the event 2');

            this.buyerDetailChanged(event);
            temp.Request_Sub_Type__c = this.cseObj.Request_Sub_Type__c;

            temp.Buyer_Type__c = this.cseObj.Buyer_Type__c;

            temp.RelationType = this.cseObj.Relation_Type__c;
            temp.Court_Orders__c = this.cseObj.Court_Orders__c;
            temp.Buyer_POA = this.cseObj.Is_Buyer_POA__c;
            temp.Seller_POA = this.cseObj.Is_Seller_POA__c;
            temp.Assignment_Fee_Wave_Off__c = this.cseObj.Assignment_Fee_Wave_Off__c;

            // Setting Agency
            temp.Agency_Available = (this.cseObj.Agency__c != null && this.cseObj.Agency__c != undefined) || (this.cseObj.Unregistered_Agency_Name__c != null && this.cseObj.Unregistered_Agency_Name__c != undefined) ? true : false;

            temp.noOfJointBuyer = this.cseObj.No_of_Joint_Buyers__c.toString();
            console.log('check joint buyers ', typeof this.cseObj.No_of_Joint_Buyers__c);
            console.log('check joint buyers stringified ', JSON.stringify(this.jbCountValueSet));

            this.buyerPrimaryData = temp;

            this.agencyDetails = {};
            this.agencyDetails.untrackedAgency = this.cseObj.Unregistered_Agency_Name__c;
            this.agencyDetails.existingAgency = this.cseObj.Agency__c;
            console.log('Check Agency ', this.cseObj.Agency__c);




            // Done loading the primar data

            let buyersData = await getDraftBuyersDetails({ 'cseId': this.cseObj.Id });
            console.log('fine till here new cool');
            console.log('prim byr ', JSON.stringify(buyersData.primaryBuyer));
            this.primaryBuyer = JSON.parse(JSON.stringify(buyersData.primaryBuyer));
            console.log('Got the buyer data ', this.primaryBuyer);
            if (temp.Buyer_Type__c == 'Individual') {
                if (this.primaryBuyer.Nationality__c != undefined || this.primaryBuyer.Nationality__c != null) {
                    temp['Nationality'] = this.primaryBuyer.Nationality__c;
                }
                if (this.primaryBuyer.Nationality__c != undefined || this.primaryBuyer.Nationality__c != null) {
                    temp['Country'] = this.primaryBuyer.Country_of_Residence__c;
                }
                temp.Date_of_Birth__c = this.primaryBuyer.Date_of_Birth__c;

            }

            if (temp.Buyer_Type__c == 'Corporate') {
                console.log('Company ', this.primaryBuyer.Company_Registration_Date__c);
                if (this.primaryBuyer.Company_Registration_Date__c != undefined || this.primaryBuyer.Company_Registration_Date__c != null) {
                    temp['Date_of_Birth__c'] = this.primaryBuyer.Company_Registration_Date__c;
                    console.log('DOne ');
                }
                if (this.primaryBuyer.Nationality__c != undefined || this.primaryBuyer.Nationality__c != null) {
                    temp['Country'] = this.primaryBuyer.Country_of_Registration__c;
                }
            }
            this.getDependantValuesOfChannelFun(this.primaryBuyer.Channel__c);
            this.handlePlatformSourceChangeForPrimaryBuyerFun(this.primaryBuyer.Platform_Source__c);
            console.log('check for document >>> ', JSON.stringify(buyersData.caseDocuments));
            console.log('check additional document list ', JSON.stringify(this.docListAdditional));
            if (buyersData.caseDocuments != null && buyersData.caseDocuments.length > 0) {
                let tempAdditionalDoc = JSON.parse(JSON.stringify(this.docListAdditional));
                console.log('Insode if >>> ');
                tempAdditionalDoc.forEach((doc) => {
                    console.log('Looping good');
                    for (let i = 0; i < buyersData.caseDocuments.length; i++) {
                        if (doc.docName == buyersData.caseDocuments[i]['Document_Type__c']) {
                            doc.uploaded = true;
                            doc.document__c = buyersData.caseDocuments[i]['Id'];
                            doc.rec = buyersData.caseDocuments[i];
                            console.log('Done upload work >>', JSON.stringify(doc.rec));
                        }
                    }

                });
                console.log('check additional doc list ', JSON.stringify(tempAdditionalDoc));

                this.docListAdditional = tempAdditionalDoc;

            }
            console.log('loop clean ended');

            if (buyersData.buyerPOA != null && buyersData.buyerPOA != undefined) {
                this.lstBuyerPOA.forEach((rec1) => {
                    rec1.document__c = buyersData.buyerPOA.Id;
                    rec1.uploaded = true;
                    rec1.rec = buyersData.buyerPOA;
                });
                /* this.lstBuyerPOA[0].document__c = buyersData.buyerPOA.Id;
                this.lstBuyerPOA[0].uploaded =true;
                this.lstBuyerPOA[0].rec =buyersData.buyerPOA; */
            }
            if (buyersData.sellerPOA != null && buyersData.sellerPOA != undefined) {
                this.lstSellerPOA.forEach((rec1) => {
                    rec1.document__c = buyersData.sellerPOA.Id;
                    rec1.uploaded = true;
                    rec1.rec = buyersData.sellerPOA;
                });
                /* this.lstSellerPOA[0].document__c = buyersData.sellerPOA.Id;
                this.lstSellerPOA[0].uploaded =true;
                this.lstSellerPOA[0].rec = buyersData.sellerPOA; */
            }


            this.lstJointBuyers = JSON.parse(JSON.stringify(buyersData.jointBuyers));
            this.lstJointBuyers.forEach(element => {
                this.handleChannelChangeForJointBuyerFun(element.Channel__c);
                this.handlePlatformSourceChangeForJointBuyerFun(element.Platform_Source__c);
            });

            this.disablePrimaryFormfields = true;
            this.showButtons = true;
            this.showDetails = true;

            this.docList = this.buyerPrimaryData.Buyer_Type__c == 'Individual' ? this.docListIndividual : this.docListCorporate;

            this.primaryBuyer.docList = JSON.parse(JSON.stringify(this.docList));

            if (this.primaryBuyer.Documents__r != undefined && this.primaryBuyer.Documents__r != null && this.primaryBuyer.Documents__r.length > 0) {
                this.markUploadForDoc(this.primaryBuyer.docList, this.primaryBuyer.Documents__r);
            }


            if (this.lstJointBuyers.length > 0) {
                for (let i = 0; i < this.lstJointBuyers.length; i++) {
                    this.lstJointBuyers[i].docList = JSON.parse(JSON.stringify(this.docList));
                    if (this.lstJointBuyers[i].Documents__r != undefined && this.lstJointBuyers[i].Documents__r != null && this.lstJointBuyers[i].Documents__r.length > 0) {
                        this.markUploadForDoc(this.lstJointBuyers[i].docList, this.lstJointBuyers[i].Documents__r);
                    }

                }
            }


            this.disablePrimaryBuyerFields();

            console.log('Button clicked ', this.docListIndividual.length);


            this.showSpinner = false;

        }
    }

    markUploadForDoc(allDoc, insertedList) {

        allDoc.forEach((doc) => {
            insertedList.forEach((rec) => {
                if (doc.docName == rec.Document_Type__c) {
                    doc.uploaded = true;
                    doc.document__c = rec['Id'];
                    doc.rec = rec;
                }
            });
        });
    }

    addToDeleteList(event) {
        console.log('check delete event ', JSON.stringify(event.detail));
        this.setDlt.add(event.detail.Id);
        console.log('added for deltion ', JSON.stringify(this.setDlt));
        this.setDlt.forEach((id) => {
            console.log('check Id action >> ', id);
        });
    }

    updateListReference(event) {
        console.log('in updateListReference' + event.detail);
        console.log('check ref ', JSON.stringify(event.detail));

        console.log('Check refs includes ', JSON.stringify(event.detail.parent));
        console.log('cool >> >', Number(event.detail.parent));

        if (isNaN(Number(event.detail.parent))) {
            console.log('Inside If');
            if (event.detail.ref.includes('.')) {
                let refs = event.detail.ref.split('.');
                console.log('check refrence ', JSON.stringify(refs));
                let byr = refs[0];
                let docList = refs[1];
                let tempBYR = this[byr];
                console.log('Check cool >', JSON.stringify(this[byr]));
                let documents = tempBYR[docList];
                console.log('check documents ', documents);
                documents[event.detail.index] = event.detail.val;
                console.log('check after process ', JSON.stringify(this.primaryBuyer.docList));
                //this[byr][docList] = event.detail.val;
            } else {
                this[event.detail.ref][event.detail.index] = event.detail.val;
            }
        } else if (!isNaN(Number(event.detail.parent))) {
            console.log('Insode else if >>', Number(event.detail.parent));
            let indx = Number(event.detail.parent)
            let jb = this.lstJointBuyers[indx];
            let documents = jb.docList;
            documents[event.detail.index] = event.detail.val;

        }

        console.log('Process clean ended', event.detail.parent);
        console.log('check if num ', !Number.isNaN(event.detail.parent));


    }
}