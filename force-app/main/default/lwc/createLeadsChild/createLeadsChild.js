import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import getFilteredUnits from '@salesforce/apex/InventoryBookingController.getFilteredUnits';
import getFinalPreviewInventoriesData from '@salesforce/apex/InventoryBookingController.getFinalPreviewInventoriesData';
import CreateLead from '@salesforce/apex/CreateBuyersController.CreateLead';
import getSelectedLead from '@salesforce/apex/CreateBuyersController.getSelectedLead';
import addAttachment from '@salesforce/apex/InventoryBookingController.addAttachment';
import getBuyersData from '@salesforce/apex/CreateBuyersController.insertBuyersData';
import removeSelectedBuyer from '@salesforce/apex/CreateBuyersController.removeSelectedBuyer';
import getDocumentsData from '@salesforce/apex/CreateBuyersController.fetchDocumentData';
import getDocumentMetaData from '@salesforce/apex/CreateBuyersController.fetchDocumentMetaData';
import Buyer_OBJECT from '@salesforce/schema/Buyer__c';
import Lead_OBJECT from '@salesforce/schema/Lead';
import CountryOfResidence_FIELD from '@salesforce/schema/Buyer__c.Country_of_Residence__c';
import CountryOfRegistration_FIELD from '@salesforce/schema/Buyer__c.Country_of_Registration__c';
import CompanyRegistrationType_FIELD from '@salesforce/schema/Buyer__c.Company_Trade_License_Registration_Type__c';
import MOBILE_COUNTRYCODES from '@salesforce/schema/Buyer__c.Mobile_Country_Code__c';
import Nationality_FIELD from '@salesforce/schema/Buyer__c.Nationality__c';
import Chanel_FIELD from '@salesforce/schema/Buyer__c.Channel__c';
import LEADSOURCE_FIELD from '@salesforce/schema/Lead.LeadSource';
import CITY_FIELD from '@salesforce/schema/Buyer__c.AllCities__c';
import loggedInUserId from "@salesforce/user/Id";
import getLeadIdFromEOI from '@salesforce/apex/CreateBuyersController.getLeadIdFromEOI';
import getLeadNameFromEOI from '@salesforce/apex/CreateBuyersController.getLeadNameFromEOI';
import getLeadFromEOI from '@salesforce/apex/CreateBuyersController.getLeadFromEOI';

import getLeadNameFromTradin from '@salesforce/apex/CreateBuyersController.getLeadNameFromTradin';
import getDocumentsWithContentVersions from '@salesforce/apex/CreateBuyersController.getDocumentsWithContentVersions';
import searchAccounts from '@salesforce/apex/CreateBuyersController.searchAccounts';
import fetchAraNatioanlity from '@salesforce/apex/CreateBuyersController.getArabicNationalities';
import AllCities_FIELD from '@salesforce/schema/Buyer__c.AllCities__c';
import Relationship_FIELD from '@salesforce/schema/Buyer__c.Relationship_with_Buyer__c';

import findDuplicateLead from '@salesforce/apex/CreateBuyersController.findDuplicateLead';
import getBuildingRecords from '@salesforce/apex/InventoryBookingController.getBuildingRecords';
import LeadSource from '@salesforce/schema/Contact.LeadSource';
import getDependantValuesOfLeadSource from '@salesforce/apex/CreateBuyersController.getDependantValuesOfLeadSource';
import getDependantValuesOfPlatformSource from '@salesforce/apex/CreateBuyersController.getDependantValuesOfPlatformSource';
import getPaymentPlan from '@salesforce/apex/InventoryBookingController.getPaymentPlan';
import uploadDocumentToRecord from '@salesforce/apex/InventoryBookingController.uploadDocumentToRecord';
import getDocumentListfromcontent from '@salesforce/apex/UploadFileswithStandardDocuController.getDocumentListfromcontent';
import fetchMetadataForDocument from '@salesforce/apex/CreateBuyersController.fetchMetadataForDocument';

export default class InventoryBookingPage extends LightningElement {
    activeSections = ['X', 'Y', 'Z'];
    @track activeSectionsBuyer = [];
    @api recordId;
    @api invokeLeadChangeForDefaultLead = false;
    @api disableLeadcreation = false;
    @track leadFilter = ''
    @track selectedLeadDetails = {}

    @track disableBuyerType = false;
    isLoading = false;
    showLeadLookup = true;
    showLeadForm = false;
    showInventoryData = false;
    isLeadCreated = false;
    disablePayment = true;
    disableBuilding = true;
    propertyName = 'none';
    buildingName = 'none';
    bedroomCount = 'All';
    leadRadioValue = 'existing';
    @track leadRecordId = '';
    paymentValue = 'none';
    selectedInventories = [];
    nationalityMap = new Map();
    @track inventoryData = [];
    @track propertyOptions = [];
    @track buildingOptions = [];
    showAdditonalUpload = true;
    @track searchResults = []; // Stores search results
    @track selectedAccount; // Selected account
    searchTerm = ''; // Current input value
    makeCompanyRequired = false;
    @track cityOptions = [];
    @track countryCodeOptions = [];
    @track companyRType = [];
    @track leadOptions = [
        { label: 'Choose Existing', value: 'existing' },
        { label: 'Create New', value: 'new' },
    ];
    @track finalCondition = " Status__c = 'EOI Confirmed' ";
    leadLookupFilter = ' (RecordType.DeveloperName = \'Person_Lead\' OR RecordType.DeveloperName = \'Business_Lead\') AND Status = \'Qualified\' ';

    tableHeaders = ['Name', 'No. of Bedrooms', 'Area (Sqft)', 'Unit Price', 'Token Amount', 'Unit Type', 'Project Name'];
    @track paymentPlanOptions = [{ label: 'None', value: 'none' }];
    @track searchData = { property: '', bedroom: 'All', startUnitArea: 0, endUnitArea: 0, startPrice: 0, endPrice: 0 };
    @track bedroomOptions = [{ label: 'All', value: 'All' },
    { label: '1', value: '1' },
    { label: '2', value: '2' },
    { label: '3', value: '3' },
    { label: '4', value: '4' },
    { label: '5', value: '5' }];

    ShowLeadCreationPage = true;
    ShowBuyerCreationpage = false;
    allDocumentData = [];
    @track cityData = {};
    handleOnLoad() {
        // this.showEOISearch = true;
    }
    get defaultEOICheck() {
        return false;
    }

    @track disableTradeInLkp = false;
    @track disableEOILkp = false;
    @track disableLeadLkp = false;

    handleSearch(event) {
        const searchKey = event.target.value;
        this.searchTerm = searchKey;

        if (searchKey.length >= 2) {
            // Call Apex method to get accounts
            searchAccounts({ searchTerm: searchKey })
                .then((result) => {
                    this.searchResults = result;
                })
                .catch((error) => {
                    console.error('Error searching accounts:', error);
                });
        } else {
            this.searchResults = [];
        }
    }

    @api fetchDataFromTokenPage(event) {
        console.log("fetchDataFromTokenPage ==>", event);
    }

    get urlRecordId() {
        const urlParams = new URL(window.location.href).searchParams;
        return urlParams.get('strRecordId');
    }

    get campaignRecordId() {
        const recordId = this.urlRecordId;
        if (recordId) {
            return recordId;
        }
        if (this.eoirecordId) {
            return this.eoirecordId;
        }
        return this.createdLeadObj?.Campaign__c || null;
    }





    // Handles account selection
    handleSelect(event) {
        const accountId = event.currentTarget.dataset.id;
        const accountName = event.currentTarget.dataset.name;

        this.selectedAccount = { id: accountId, name: accountName };
        this.searchResults = []; // Clear results
        this.template.querySelector('input').value = accountName; // Set selected account in the input
    }


    // handleEOIchange(event){
    //     // this.eoirecordId = event.detail.selectedRecord.Id;
    //     this.eoiRecordName = event.detail.selectedRecord.Name;
    //     console.log('EOI Name ', this.eoiRecordName);
    // }

    @track leadRecordName = '';
    @track eoiRecordName = '';
    selectedEOIDetails = {};

    //MS-V1.2
    async handleEOIReferenceNumber(event) {
        console.log('event.detail.selectedRecord', JSON.stringify(event.detail.selectedRecord));
    
        const selectedRecord = event.detail.selectedRecord;
    
        if (!selectedRecord || !selectedRecord.Id) {
            this.eoirecordId = '';
            this.eoiRecordName = '';
            this.disableTradeInLkp = false;
            this.tradeinId = '';
            this.tradeinName = '';
            return;
        }

        this.selectedEOIDetails = event.detail;
        this.eoirecordId = selectedRecord.Id;
        this.eoiRecordName = selectedRecord.Name;
        this.disableTradeInLkp = true;
        this.tradeinId = '';
        this.tradeinName = '';
        this.isLoading = true;
    
        try {
            const result = await getLeadFromEOI({ eoiId: this.eoirecordId });
    
            if (!result) {
                this.showToast('', 'No associated Lead found', 'error');
                this.leadRecordId = '';
                this.leadRecordName = '';
                this.showLeadForm = false;
                this.isLeadCreated = false;
                this.isLoading = false;
                return;
            }
    
            this.leadRecordId = result.Id;
            this.leadRecordName = result.Name;
            this.createdLeadObj = { ...result };
    
            this.createdLeadObj['LeadSource'] = result?.LeadSource || 'Self';
    
            this.isppRequired = !this.createdLeadObj.UAE_Resident__c;
            this.createdLeadObj['companyRegistrationType'] = this.objectHas(result, 'companyRegistrationType') ? result.companyRegistrationType  : '';
            this.LeadRecordType =  !this.createdLeadObj.Company || this.createdLeadObj.Company === null ? 'Individual' : 'Corporate';
    
            if (this.createdLeadObj.Country_of_Residence__c) {
                this.updateCityOptions(this.createdLeadObj.Country_of_Residence__c);
            }
            this.showLeadForm = false;
            this.isLeadCreated = true;
    
            console.log('this.createdLeadObj ==> ', JSON.stringify(this.createdLeadObj));
    
        } catch (error) {
            console.error('Error in handleEOIReferenceNumberNew:', error);
            this.showToast('', 'An error occurred while fetching EOI information', 'error');
        } finally {
            this.isLoading = false;
        }
    }
   // GT 
    GT;
    renderedCallback() {
        if (!this.GT) {
                this.GT = this.template.querySelector('c-google-translate');
            }
    }

    
    handleOutFocus(event){
        this.GT.handleTranslation(event,this.template);
    }


    async handleEOIReferenceNumberOld(event) {
        console.log('event.detail.selectedRecord', JSON.stringify(event.detail.selectedRecord));
        if (event.detail.selectedRecord && event.detail.selectedRecord.Id) {
            this.selectedEOIDetails = event.detail;
            this.eoirecordId = event.detail.selectedRecord.Id;
            this.eoiRecordName = event.detail.selectedRecord.Name;
            this.disableTradeInLkp = true;
            this.tradeinId = '';
            this.tradeinName = '';
            try {

                //Akshay
                getLeadNameFromEOI({ eoiId: this.eoirecordId })
                    .then((leadId) => {
                        if (leadId) {
                            this.leadRecordId = leadId.Id;
                            console.log('lead Id ', this.leadRecordId);
                            this.leadRecordName = leadId.Name;
                            this.leadRecordName = this.leadRecordName;
                            console.log('Auto Populated Lead 1', leadId.Name);
                            console.log('Auto Populated Lead 2 ', this.leadRecordName);
                        } else {
                            this.leadRecordId = '';
                            this.leadRecordName = '';
                            return null;
                        }
                    })
                this.leadRecordName = this.leadRecordName;
                let leadId = await getLeadIdFromEOI({ eoiId: this.eoirecordId });
                if (leadId) {
                    this.leadRecordId = leadId;
                    // this.leadFilter = leadId != "" && leadId != undefined ? "(Lead__c =: '"+leadId+"')" : '';
                    this.isLoading = true;
                    this.showLeadForm = false;
                    await this.getLeadInfo();
                    this.showLeadForm = false;
                    this.isLoading = true;
                    // this.LeadSaveAndProceed();
                    this.isLoading = false;
                } else this.showToast('', 'No associated Lead found', 'error');
            } catch (err) {
                console.log(err);
            }
        } else {
            this.eoiRecordId = '';
            this.eoiRecordName = '';
            this.disableTradeInLkp = false;
            return;
        }
    }

    // Akshay
    @track tradeinId = '';
    @track tradeinName = '';

    async handleTradeinLookupUpdate(event) {
        const selectedRecord = event.detail.selectedRecord;
        console.log("inside handleTradeinLookupUpdate ==>", JSON.stringify(selectedRecord));
        if (selectedRecord) {
            this.tradeinId = selectedRecord.Id;
            this.tradeinName = selectedRecord.Name;
            this.disableEOILkp = this.disableLeadLkp = true;
            this.eoiRecordId = '';
            this.eoiRecordName = '';
            console.log('Selected Trade-In Record:', JSON.stringify(event.detail.selectedRecord));

            try {
                const leadId = await getLeadNameFromTradin({ tradeinId: this.tradeinId });
                console.log("leadId ==>", JSON.stringify(leadId));
                if (leadId) {
                    this.leadRecordId = leadId.Id;
                    this.leadRecordName = leadId.Name;
                    await this.getLeadInfo();
                    this.showLeadForm = false;
                    console.log('Auto Populated Trade 1 Lead Id', leadId.Id);
                    console.log('Auto Populated Trade 1', leadId.Name);
                    console.log('Auto Populated Trade 2', this.leadRecordName);
                } else {
                    this.showToast('', 'No associated Lead found', 'error'); Nationality
                    this.leadRecordId = '';
                    this.leadRecordName = '';
                    console.log('No lead ID returned.');
                }
            } catch (error) {
                console.error('Error fetching lead data:', error);
            }
        } else {
            this.tradeinId = '';
            this.tradeinName = '';
            this.leadRecordId = '';
            this.leadRecordName = '';
            this.disableEOILkp = this.disableLeadLkp = false;
            console.log('Trade-In Selection Cleared');
        }
    }

    async connectedCallback() {
        this.isLoading = true;
        await this.retryEnabledInitData();
    }

    async retryEnabledInitData() {
        if (this.cityFieldData && this.cityFieldData.values) {
            this.initData();
            this.isLoading = false;
        } else {
            await this.delay(1000);
            await this.retryEnabledInitData();
        }
    }

    delay(ms) {
        return new Promise(resolve => setTimeout(resolve, ms));
    }

    /* Added by Kirti */
    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: CITY_FIELD })
    cityFieldInfo({ data, error }) {
        if (data) {
            this.cityFieldData = data;
            let key = this.cityFieldData.controllerValues[this.country];
            this.cityOptions = this.cityFieldData.values.filter(opt => opt.validFor.includes(key));
            console.log('cityOptions', JSON.stringify(data.values))
        } else if (error) {
            console.log(error)
        }
    }
    handleShowResult() {
        this.isLoading = true;
        if (this.searchData.property != '') {
            getFilteredUnits({ filterWrapper: this.searchData })
                .then(result => {
                    this.inventoryData = result;
                    this.showInventoryData = true;
                    this.isLoading = false;
                }).catch(error => {
                    console.error(error);
                    this.showInventoryData = false;
                    this.isLoading = false;
                })
        } else {
            this.showToast('', 'Please select a property', 'error');
            this.isLoading = false;
        }
    }
    @track selectedPaymentPlans = [];
    @track currentPaymentPlan = '';

    //this method is used to remove the procced items from the preview array
    removePreviewHandler(event) {
        this.finalPreviewInventories = this.removeSelectedObj(this.finalPreviewInventories, 'Id', event.currentTarget.dataset.id);
        console.log('this.finalPreviewInventories after remove ==> ', JSON.stringify(this.finalPreviewInventories));
    }

    removeSelectedObj(arr, attr, value) {
        var i = arr.length;
        while (i--) {
            if (arr[i]
                && arr[i].hasOwnProperty(attr)
                && (arguments.length > 2 && arr[i][attr] === value)) {

                arr.splice(i, 1);
            }
        }
        return arr;
    }

    handlePaymentChange(event) {
        this.paymentValue = event.target.value;
        console.log('this.paymentValue ==> ', this.paymentValue);
    }

    loadLeadComponent = false;
    @track eoiRecordId;
    async handleEOIChange(event) {
        this.eoiRecordId = event.target.value;
        console.log(this.eoiRecordId);
        let leadId = await getLeadIdFromEOI({ eoiId: this.eoiRecordId });
        console.log('leadId: ', leadId);
        if (leadId) {
            this.leadRecordId = leadId;
            this.isLoading = true;
            this.showLeadForm = false;
            await this.getLeadInfo();
            this.showLeadForm = false;
            this.isLoading = true;
            this.LeadSaveAndProceed();
            this.isLoading = false;

        }
    }

    disableFieldsForExistingLead = true;
    async handleLeadChange(event) {
        this.isLoading = true;
        console.log('event.detail.selectedRecord', JSON.stringify(event.detail.selectedRecord));
        if (event.detail.selectedRecord && event.detail.selectedRecord.Id) {
            this.selectedLeadDetails = event.detail;
            this.leadRecordId = event.detail.selectedRecord.Id;
            this.leadRecordName = event.detail.selectedRecord.Name; // Akshay
            await this.getLeadInfo();
            this.showLeadForm = false;
        } else {
            this.leadRecordId = '';
            this.leadRecordName = '';
        }
        this.isLoading = false;
    }

    async getLeadInfo() {
        console.log('this.leadRecordId > ', this.leadRecordId);
        console.log('disableFieldsForExistingLead ', this.disableFieldsForExistingLead);
        this.createdLeadObj = {};
        this.isLoading = true;
        try {

            if (this.leadRecordId) {
                let result = await getSelectedLead({ leadId: this.leadRecordId });
                this.createdLeadObj = JSON.parse(JSON.stringify(result));
                this.createdLeadObj['UAE_Resident__c'] = this.objectHas(result, 'UAE_Resident__c') ? result.UAE_Resident__c : false;
                this.createdLeadObj['LeadSource'] = result?.LeadSource ? result.LeadSource : 'Self';
                this.isppRequired = !this.createdLeadObj.UAE_Resident__c;
                this.createdLeadObj['companyRegistrationType'] = this.objectHas(result, 'companyRegistrationType') ? result.companyRegistrationType : '';
                this.LeadRecordType = result.Company == '' || result.Company == null || this.createdLeadObj.Company == undefined ? 'Individual' : 'Corporate';
                
                //adarsh start
                if(result.Company){
                    this.showCompanyRelatedMandate = true;
                }
                //adarsh end

                this.showLeadForm = true;
                this.isLeadCreated = true;
                this.isLoading = false;
                console.log('this.createdLeadObj ==> ', JSON.stringify(this.createdLeadObj));
                if (this.createdLeadObj.Country_of_Residence__c != "" || this.createdLeadObj.Country_of_Residence__c != undefined) {
                    this.updateCityOptions(this.createdLeadObj.Country_of_Residence__c)
                }
            } else {
                this.showLeadForm = false;
                this.isLeadCreated = false;
                this.isLoading = false;
            }
        } catch (error) {
            this.isLoading = false;
            console.log('error => ', error);
        };

    }
    updateCityOptions(name) {
        console.log('country Name ==>' + name);
        let key = this.cityFieldData.controllerValues[name];
        this.cityOptions = this.cityFieldData.values.filter(opt => opt.validFor.includes(key));
        console.log('this.cityOptions ==>' + JSON.stringify(this.cityOptions));
    }

   // MS-V1.2
    returnCityOptions(name) {
        if (!name) { return [];}
        const key = this.cityFieldData.controllerValues[name];
        if (!key) {return [];}
    
        const cityOptions = this.cityFieldData.values
            .filter(opt => opt.validFor.includes(key))
            .map(opt => ({
                label: opt.label,
                value: opt.value
            }));
      return cityOptions;
    }
    

    objectHas(object, attributeName) {
        if (object && attributeName) {
            for (const key in object) {
                if (key === attributeName) {
                    return true;
                }
            }
            return false;
        } else {
            return false;
        }
    }

    iscreateleadwithbuyer = false;
    isCreateNewLead = false;
    handleRadioChange(event) {
        this.createdLeadObj = {};
        let val = event.target.value;
        console.log('Val', val)
        this.leadRadioValue = val;
        this.showLeadLookup = val == 'existing' ? true : false;
        this.showLeadForm = val != 'existing' ? true : false;
        this.disableFieldsForExistingLead = val == 'existing' ? true : false;
        if (val == 'new') {
            this.isCreateNewLead = true;
            this.disableBuyerType = false;
            this.leadRecordId = '';
            this.eoiRecordId = '';
            this.isLeadCreated = true;
            this.ShowLeadCreationPage = false;
            this.isFileUploadScreen = false;
            this.ShowBuyerCreationpage = true;
            this.listOfAccounts = [];
            this.iscreateleadwithbuyer = true;
            if (this.listOfAccounts.length == 0) {
                this.createRow();
                if (this.listOfAccounts.length) {
                    this.listOfAccounts.forEach(itr => {
                        itr.setWholeObjectDisabled = false;
                    });
                }
            }
            this.activeSectionsBuyer = ['A', 'B', 'C'];
        } else {
            this.isCreateNewLead = false;
            this.iscreateleadwithbuyer = false;
            this.disableBuyerType = true;
            this.listOfAccounts.forEach(itr => {
                itr.setWholeObjectDisabled = true; // Fields disabled for existing
            });
        }
        //Code changes done by Arundhati on 04-Sep-2024
        if (this.showLeadForm) {
            this.createdLeadObj = { ...this.createdLeadObj, LeadSource: 'Self' }
        }
        //Code changes done by Arundhati on 04-Sep-2024
    }

    handleBooking() {
        this.isLoading = true;
        if (!this.isLeadCreated) {
            this.isLoading = false;
            this.showToast('', 'Please create a lead', 'error');
        }
        else if (this.paymentValue == 'none') {
            this.isLoading = false;
            this.showToast('', 'Please select payment plan', 'error');
        }
        else if (this.selectedInventories.length) {
            this.template.querySelector('.leadRecordForm').submit();
        }
        else {
            this.isLoading = false;
            this.showToast('', 'Please select atleast 1 inventory', 'error');
        }
    }

    handleError(event) {
        console.log('error');
        this.isLoading = false;
    }

    handleReset() {
        this.searchData = { property: '', bedroom: 'All', startUnitArea: 0, endUnitArea: 0, startPrice: 0, endPrice: 0 };
        this.propertyName = 'none';
        this.bedroomCount = 'All';
        this.leadRadioValue = 'existing';
        this.showLeadLookup = true;
        this.showLeadForm = false;
        this.refs.endPrice.value = '';
        this.refs.startPrice.value = '';
        this.refs.endUnitArea.value = '';
        this.refs.startUnitArea.value = '';
        this.showInventoryData = false;
        this.disablePayment = true;
        this.paymentValue = 'none';
    }

    handleMasterCheckbox(event) {
        let val = event.target.checked;
        if (val) {
            this.selectedInventories = [];
            this.selectedInventories = this.inventoryData.map(i => { return i.Id });
            this.template.querySelectorAll('.childCheckbox').forEach(i => {
                i.checked = true;
            });
        }
        else {
            this.selectedInventories = [];
            this.template.querySelectorAll('.childCheckbox').forEach(i => {
                i.checked = false;
            });
        }
    }

    handleTableCheckbox(event) {
        let invId = event.target.name;
        if (event.target.checked) {
            this.selectedInventories.push(invId);
            if (this.inventoryData.length == this.selectedInventories.length) {
                this.refs.masterCheckbox.checked = true;
            }
        }
        else if (this.selectedInventories.includes(invId)) {
            let index = this.selectedInventories.indexOf(invId);
            this.selectedInventories.splice(index, 1);
            this.refs.masterCheckbox.checked = false;
        }
        console.log('this.selectedInventories ==> ', JSON.stringify(this.selectedInventories));
    }
    @track finalPreviewInventories = [];
    @track displayPreview = false;
    handleAddSelectedInventory() {

        var tempFinalPreview = {};
        var oldLength = this.finalPreviewInventories.length;
        tempFinalPreview = this.inventoryData.filter((word) => this.selectedInventories.includes(word.Id));
        //this.finalPreviewInventories = this.finalPreviewInventories.concat(tempFinalPreview);
        this.finalPreviewInventories = [...this.finalPreviewInventories, ...tempFinalPreview];
        if (this.finalPreviewInventories.length > 1) {
            this.finalPreviewInventories = this.finalPreviewInventories.filter((value, index) => this.finalPreviewInventories.indexOf(value) === index);
        }
        if (this.finalPreviewInventories.length > 0) {
            getFinalPreviewInventoriesData(
                { finalInventoryList: this.finalPreviewInventories }
            ).then(result => {
                console.log('result is ==> ', JSON.stringify(result));
            }).catch(error => {
                console.log('error => ', error);
            });
        }
        console.log('finalPreviewInventories => ', JSON.stringify(this.finalPreviewInventories));
    }
    handlePrevieeCancel() {
        this.displayPreview = false;
    }
    handlePreviewInventory() {
        this.displayPreview = true;
        console.log('finalPreviewInventories => Preview 11', JSON.stringify(this.finalPreviewInventories));
        for (var i = 0; i < this.finalPreviewInventories.length; i++) {
            console.log('this.finalPreviewInventories[i] ==> 11', this.finalPreviewInventories[i]);
        }
    }
    handleLeadSuccess(event) {
        console.log('called 2');
        let Id = event.detail.id;
        this.leadRecordId = event.detail.id;
        console.log('leadrecordid ', event.detail.id);
        this.isLoading = true;
        this.ShowLeadCreationPage = false;
        this.isFileUploadScreen = false;
        this.ShowBuyerCreationpage = true;
        this.listOfAccounts = [];
        console.log('this.listOfAccounts > ', JSON.stringify(this.listOfAccounts));
        if (this.listOfAccounts.length == 0) {
            this.createRow();
        }
        this.isLoading = false;
    }

    uploadDocument(leadId) {
        console.log(leadId);
        addAttachment({ recordId: leadId, docId: this.docId })
            .then(data => {
                console.log('uploaded');
            })
            .catch(error => {
                console.log(error);
            })
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant, mode: 'dismissible' })
        );
    }

    @track docName = '';
    handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        console.log(uploadedFiles);
        this.docId = uploadedFiles[0].documentId;
        this.docName = uploadedFiles[0].name;
        console.log(this.docName);
    }


    showRegularPassport = false;
    showRegularEmirateId = false;
    showRegularVisaNumber = false;
    @track createdLeadObj = {};
    handleLeadCreation(event) {
        this.createdLeadObj = event.detail.fields;
        console.log('Lead Data > ', JSON.stringify(this.createdLeadObj));;
    }

    handleChange(event) {
        this.createdLeadObj.Campaign__c = event.detail.campaignId;
    }

    getLeadCompanyValue;
    showCompanyRelatedFields = true;
    showCompanyRelatedMandate = false;
    LeadRecordType = 'Individual';
    leadCompanyValueHandler(event) {
        this.getLeadCompanyValue = event.target.value;
        this.createdLeadObj = { ... this.createdLeadObj, Company: event.target.value };
        if (this.LeadRecordType == 'Corporate' || (this.getLeadCompanyValue != '' && this.getLeadCompanyValue != null && this.getLeadCompanyValue != undefined)) {
            this.showCompanyRelatedFields = false;
            this.showCompanyRelatedMandate = true;
            this.LeadRecordType = 'Corporate';
        }
        else {
            this.LeadRecordType = 'Individual';
            this.showCompanyRelatedFields = true;
            this.showCompanyRelatedMandate = false;
            this.getLeadCompanyValue = '';
        }
    }

    handleLeadData() {
        this.uaeValue = this.template.querySelector('.uaeResidentCheck').value;
        this.getLeadCompanyValue = this.template.querySelector('.leadCompanyValueByClass').value;
        if (this.getLeadCompanyValue != '' && this.getLeadCompanyValue != null && this.getLeadCompanyValue != undefined) {
            this.showCompanyRelatedFields = false;
            this.showCompanyRelatedMandate = true;
        }
        var uae = this.template.querySelector('.uaeResidentCheck').value;
        this.nationalityValue = this.template.querySelector('.nationalityCheck').value;
        var nation = this.template.querySelector('.nationalityCheck').value;
        console.log('uaeee ', typeof uae);
        if (nation != 'UAE' && uae == false) {
            console.log('inside');
            this.leadNationalityChange = true;
            this.leadUaeResidentChange = true;
        }
        else if (nation == 'UAE' && uae == true) {
            this.leadNationalityChange = false;
            this.leadUaeResidentChange = true;
        }
        else if (nation == 'UAE' && uae == false) {
            this.leadNationalityChange = false;
            this.leadUaeResidentChange = false;
        }
        else if (nation != 'UAE' && uae == true) {
            this.leadNationalityChange = true;
            this.leadUaeResidentChange = true;
        }
        else {
            this.leadNationalityChange = false;
            this.leadUaeResidentChange = false;
        }
    }

    @track leadNationalityChange = false;
    @track nationalityValue = '';
    @track uaeValue = false;
    handlerNationalityChange(event) {
        this.nationalityValue = event.detail.value;
        console.log('checkbox > >', event.detail.value);

        this.createdLeadObj = { ... this.createdLeadObj, Nationality__c: event.target.value, };
        if (this.nationalityValue != 'UAE' && this.uaeValue == false) {
            console.log('inside');
            this.leadUaeResidentChangeEid = false;
            this.leadNationalityChange = false;
            this.leadUaeResidentChange = true;
        }
        else if (this.nationalityValue == 'UAE' && this.uaeValue == true) {
            this.leadUaeResidentChangeEid = true;
            this.leadNationalityChange = false;
            this.leadUaeResidentChange = true;
        }
        else if (this.nationalityValue == 'UAE' && this.uaeValue == false) {
            this.leadNationalityChange = false;
            this.leadUaeResidentChange = true;
            this.leadUaeResidentChangeEid = false;
        }
        else if (this.nationalityValue != 'UAE' && this.uaeValue == true) {
            console.log('inside 4');
            this.leadNationalityChange = true;
            this.leadUaeResidentChange = true;
            this.leadUaeResidentChangeEid = true;
        }
        else {
            console.log('inside 5');
            this.leadNationalityChange = false;
            this.leadUaeResidentChange = false;
        }
    }

    @track leadUaeResidentChange = false;
    @track leadUaeResidentChangeEid = false;
    @track isppRequired = true;
    handlerUaeResidentChange(event) {
        this.uaeValue = event.detail.checked;
        this.createdLeadObj = { ... this.createdLeadObj, UAE_Residence__c: this.uaeValue };
        console.log('this.leadUaeResidentChange ', this.leadUaeResidentChange);

        this.isppRequired = !this.uaeValue;
    }

    get buyerTypes() {
        return [
            { label: 'Individual', value: 'Individual' },
            { label: 'Corporate', value: 'Corporate' }

        ];
    }

    @track leadSource = 'Self';
    @track PlatformSource = '';
    @track Medium = '';

    @track listOfAccounts = [];

    @api leadInfo = {};
    @api buyersList = [];
    @api backToFileUpload = false;
    initData() {
        console.log("backToFileUpload ==>", this.backToFileUpload)
        if (this.backToFileUpload) {
            this.ShowBuyerCreationpage = false;
            this.isFileUploadScreen = true;
            this.listOfAccounts = this.buyersList;
            console.log("backToFileUpload listOfAccounts ==>", JSON.stringify(this.listOfAccounts));
            this.createdLeadObj = this.leadInfo;
            this.ShowLeadCreationPage = false;
        } else {
            let listOfAccounts = [];
            this.listOfAccounts = listOfAccounts;
        }
        if (this.invokeLeadChangeForDefaultLead && this.leadInfo && this.leadInfo.Id) {
            this.handleLeadChange({
                detail: {
                    selectedRecord: this.leadInfo, isManager: false, isSalesExecutive: false, role: "", isSalesDirector: false
                }
            });
        }
    }

    makeLeadDropdownsMandatory = false;
    tradeDateInPast = false;
    @track leadPlatformSourceValues = [];
    @track leadMediumValues = [];

    leadDetailsChage(event) {
        console.log('createdObj > ', JSON.stringify(this.createdLeadObj));
        if (event.target.name == 'FirstName') {
            console.log('firstname > ', event.target.value);
            this.createdLeadObj = { ... this.createdLeadObj, FirstName: event.target.value };
        }
        console.log('createdObj > ', JSON.stringify(this.createdLeadObj));
        if (event.target.name == 'LastName') {
            this.createdLeadObj = { ... this.createdLeadObj, LastName: event.target.value };
        }
        if (event.target.name == 'MiddleName') {
            this.createdLeadObj = { ... this.createdLeadObj, MiddleName: event.target.value };
        }
        if (event.target.name == 'Email') {
            this.createdLeadObj = { ... this.createdLeadObj, Email: event.target.value };
        }
        if (event.target.name == 'LeadCountryCode') {
            this.createdLeadObj = { ... this.createdLeadObj, Mobile_Country_Code__c: event.target.value };
        }
        if (event.target.name == 'MobilePhone') {
            this.createdLeadObj = { ... this.createdLeadObj, MobilePhone: event.target.value };
        }
        if (event.target.name == 'nationality') {
            console.log('nationality > ' + event.target.value);
            this.createdLeadObj = { ... this.createdLeadObj, Nationality__c: event.target.value };
        }

        if (event.target.name == 'ArabicFirstName') {
            this.createdLeadObj = { ... this.createdLeadObj, Arabic_First_Name__c: event.target.value };
        }
        if (event.target.name == 'ArabicMiddleName') {
            this.createdLeadObj = { ... this.createdLeadObj, Middle_Name_In_Arabic__c: event.target.value };
        }
        if (event.target.name == 'ArabicLastName') {
            this.createdLeadObj = { ... this.createdLeadObj, Arabic_Last_Name__c: event.target.value };
        }

        if (event.target.name == 'Chanel') {
            this.createdLeadObj = { ... this.createdLeadObj, LeadSource: event.target.value };
            console.log('Lead Source  > > ', event.target.value);
            this.makeLeadDropdownsMandatory = false;
            this.leadPlatformSourceValues = [];

            this.isLoading = false;
        }
        if (event.target.name == 'leadMedium') {
            this.createdLeadObj = { ... this.createdLeadObj, Medium__c: event.target.value };
        }
        if (event.target.name == 'countryOfResidence') {
            this.createdLeadObj = { ... this.createdLeadObj, Country_of_Residence__c: event.target.value };
            this.createdLeadObj = { ... this.createdLeadObj, UAE_Resident__c: event.target.value === "United Arab Emirates" };
        }
        if (event.target.name == 'countryOfRegistration') {
            this.createdLeadObj = { ... this.createdLeadObj, Country_of_Registration__c: event.target.value };
        }
        if (event.target.name == 'RemarksBox') {
            this.createdLeadObj = { ... this.createdLeadObj, Remarks_Box__c: event.target.value };
        }
        if (event.target.name == 'arabicNationality') {
            this.createdLeadObj = { ... this.createdLeadObj, Arabic_Nationality__c: event.target.value };
        }
        if (event.target.name == 'CompanyRegistrationPlace') {
            this.createdLeadObj = { ... this.createdLeadObj, Company_Registration_Place__c: event.target.value };
        }
        if (event.target.name == 'CompanyRegistrationDate') {
            this.createdLeadObj = { ... this.createdLeadObj, Company_Registration_Date__c: event.target.value };
        }
        if (event.target.name == 'TradeLicenseNumber') {
            this.createdLeadObj = { ... this.createdLeadObj, Trade_License_Number__c: event.target.value };
        }
        if (event.target.name == 'TradeLicenseExpiryDate') {
            console.log('Trade License Expiry Date > ', event.target.value);
            const tempDate = new Date(event.target.value);
            const currentDate = new Date();
            const firstYear = tempDate.getFullYear();
            const firstMonth = tempDate.getMonth();
            const firstDay = tempDate.getDate();
            const secondYear = currentDate.getFullYear();
            const secondMonth = currentDate.getMonth();
            const secondDay = currentDate.getDate();
            if (firstYear < secondYear || (firstYear === secondYear && firstMonth < secondMonth) || (firstYear === secondYear && firstMonth === secondMonth && firstDay < secondDay)) {
                console.log('Trade License Expiry Date cannot be in past.');
                this.showToast('', 'Trade License Expiry Date cannot be in past.', 'error');
                this.tradeDateInPast = true;
            } else {
                this.tradeDateInPast = false;
                this.createdLeadObj = { ... this.createdLeadObj, Trade_License_Expiry_Date__c: event.target.value };
            }
        }
        if (event.target.name == 'ArabicCompanyName') {
            this.createdLeadObj = { ... this.createdLeadObj, Arabic_Company_Name__c: event.target.value };
        }
        if (event.target.name == 'AuthorizedPersonName') {
            this.createdLeadObj = { ... this.createdLeadObj, Authorized_Person_Name__c: event.target.value };
        }
        if (event.target.name == 'AuthorizedPersonDesignation') {
            this.createdLeadObj = { ... this.createdLeadObj, Authorized_Person_Designation__c: event.target.value };
        }
        // if (event.target.name == 'UAEResident') {
        //     this.createdLeadObj = { ... this.createdLeadObj, UAE_Resident__c: event.target.value };
        // }
        if (event.target.name == 'Passport') {
            this.createdLeadObj = { ... this.createdLeadObj, Passport__c: event.target.value };
        }
        //Changes Made by Arundhati on 16-sep-2024 for issue fixing
        if (event.target.name == 'PassportIssueDate') {
            this.createdLeadObj = { ... this.createdLeadObj, Passport_Issue_Date__c: event.target.value };
        }

        //Changes Made by Arundhati on 16-sep-2024 for issue fixing
        if (event.target.name == 'PassportExpiryDate') {
            this.createdLeadObj = { ... this.createdLeadObj, Passport_Expiry_Date__c: event.target.value };
        }
        if (event.target.name == 'NationalId') {
            this.createdLeadObj = { ... this.createdLeadObj, National_Id__c: event.target.value };
        }
        //Changes Made by Arundhati on 16-sep-2024 for issue fixing
        if (event.target.name == 'NationalIdIssueDate') {
            this.createdLeadObj = { ... this.createdLeadObj, National_ID_Issue_Date__c: event.target.value };
        }
        //Changes Made by Arundhati on 16-sep-2024 for issue fixing
        if (event.target.name == 'NationalIdExpiryDate') {
            this.createdLeadObj = { ... this.createdLeadObj, National_Id_Expiry_Date__c: event.target.value };
        }
        this.createdLeadObj = { ... this.createdLeadObj, Status: 'Qualified' };
        this.createdLeadObj = { ... this.createdLeadObj, Lead_Sub_Status__c: 'Deal in progress' };

    }

    @api interestedProjectId;
    currentUserId = loggedInUserId;
    LeadSaveAndProceed(event) {
        this.isLoading = true;
        console.log('this.tradeDateInPast > ', this.tradeDateInPast);

        if (this.createdLeadObj.email != undefined && this.createdLeadObj.email != null) {
            let email = this.createdLeadObj.email;
            const validEmailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,10}(?:\.[a-zA-Z]{2,})*$/;
            const invalidComAfterSpecificDomainRegex = /@([a-zA-Z0-9.-]+)\.com(?!(?:\.[a-zA-Z]{2})?$)/;
            const multipleComRegex = /\.com.*\.com/;
            if (validEmailRegex.test(email)) {
                if (invalidComAfterSpecificDomainRegex.test(email) || multipleComRegex.test(email)) {
                    console.log('Invalid Email : invalid trailing characters found. Please verify the domain.');
                    this.showToast('Invalid Email' ,'Invalid trailing characters found. Please verify the domain.', 'error');
                    this.isLoading = false;

                } else {
                    console.log('Valid email');
                }
            } else {
                console.log('Invalid: Email format is incorrect');
                this.showToast('Please provide a valid email Id', 'error');
                this.isLoading = false;

            }
        }

        if (this.createdLeadObj.FirstName == undefined || this.createdLeadObj.FirstName == '' || this.createdLeadObj.FirstName == null) {
            this.isLoading = false;
            this.showToast('', 'Please fill in proper lead details to proceed.', 'Error');
        } else if (this.tradeDateInPast == true) {
            event.preventDefault();
            event.stopPropagation();
            this.isLoading = false;
            this.showToast('', 'Trade License Expiry Date cannot be in past.', 'Error');
        } else {
            if (this.LeadRecordType == 'Corporate') {
                //adarsh - start
                this.showCompanyRelatedMandate = true;
                //adarsh - end
                this.activeSectionsBuyer = ['A', 'B', 'C'];
            } else {
                this.activeSectionsBuyer = ['A', 'C'];
            }
            // this.isLoading = true;
            var isVal = true;
            this.template.querySelectorAll('lightning-input').forEach(element => {
                isVal = isVal && element.reportValidity();
                this.isLoading = false;
            });
            this.template.querySelectorAll('lightning-combobox').forEach(element => {
                isVal = isVal && element.reportValidity();
                this.isLoading = false;
            });

            const today = new Date();
            var todaysDate = today.getFullYear() + '-' + today.getMonth() + '-' + today.getDate();
            const tempDate = new Date(this.createdLeadObj.National_Id_Expiry_Date__c);
            const currentDate = new Date();
            const firstYear = tempDate.getFullYear();
            const firstMonth = tempDate.getMonth();
            const firstDay = tempDate.getDate();
            const secondYear = currentDate.getFullYear();
            const secondMonth = currentDate.getMonth();
            const secondDay = currentDate.getDate();
            if (this.createdLeadObj.National_Id_Expiry_Date__c != null && this.createdLeadObj.National_Id_Expiry_Date__c != '' && this.createdLeadObj.National_Id_Expiry_Date__c != undefined) {
                if (firstYear < secondYear || (firstYear === secondYear && firstMonth < secondMonth) || (firstYear === secondYear && firstMonth === secondMonth && firstDay < secondDay)) {
                    this.isLoading = false;
                    isVal = false;
                    this.showToast('', 'National Id Expiry Date cannot be in past.', 'error');
                }
            }
            const tempDate1 = new Date(this.createdLeadObj.Passport_Expiry_Date__c);
            const firstYear1 = tempDate1.getFullYear();
            const firstMonth1 = tempDate1.getMonth();
            const firstDay1 = tempDate1.getDate();
            if (this.createdLeadObj.Passport_Expiry_Date__c != null && this.createdLeadObj.Passport_Expiry_Date__c != '' && this.createdLeadObj.Passport_Expiry_Date__c != undefined) {
                if (firstYear1 < secondYear || (firstYear1 === secondYear && firstMonth1 < secondMonth) || (firstYear1 === secondYear && firstMonth1 === secondMonth && firstDay1 < secondDay)) {
                    this.isLoading = false;
                    isVal = false;
                    this.showToast('', 'Passport Expiry Date cannot be in past.', 'error');
                }
            }
            isVal = true;
            if (isVal) {
                console.log('this.showLeadLookup ', this.showLeadLookup);
                this.createLeadMethod(isVal);
            }
            if (isVal) {
                console.log('this.createdLeadObj> ', JSON.stringify(this.createdLeadObj));
                if (this.createdLeadObj.Company == '' || this.createdLeadObj.Company == undefined) {
                    this.makeBuyerDobMandatory = true;
                } else {
                    this.makeBuyerDobMandatory = false;
                }
                if (this.createdLeadObj && this.createdLeadObj.Email) {
                    this.disableEmail = true;
                } else {
                    this.disableEmail = false; // Optional, depends on your logic
                }
                this.disableFields = {
                    disableEmail: !!this.createdLeadObj.Email,
                    disableMobile: !!this.createdLeadObj.MobilePhone,
                    disableCountryCode: !!this.createdLeadObj.Mobile_Country_Code__c,
                    disableLeadSource: !!this.createdLeadObj.LeadSource
                };
            }
            if (!isVal) {
                this.isLoading = false;
            }
        }
    }

    @track disableFields = {
        disableEmail: false,
        disableMobile: false,
        disableCountryCode: false,
        disableLeadSource: false
    };

    get isdobMandatory() {
        if (this.createdLeadObj.Company == '' || this.createdLeadObj.Company == undefined) {
            this.makeBuyerDobMandatory = true;
        }
        else {
            this.makeBuyerDobMandatory = false;
        }
        if (this.listOfAccounts && this.listOfAccounts.length == 1) {
            this.listOfAccounts.forEach(foundelement => {
                if (foundelement.buyerType == 'Individual') {
                    this.makeBuyerDobMandatory = true;
                } else if (foundelement.buyerType == 'Corporate') {
                    this.makeBuyerDobMandatory = false;
                }
            });
        }

        return this.makeBuyerDobMandatory;
    }

    createLeadMethod(isVal) {
        if (isVal) {
            this.isLoading = true;
            CreateLead({ leadObj: this.createdLeadObj, InterestedProjectId: this.interestedProjectId })
                .then(result => {
                    if (result) {
                        console.log('result ==> ', JSON.stringify(result));
                        this.leadRecordId = result.Id;
                        this.createdLeadObj = { ...result }
                        if (this.leadRadioValue === "existing") {
                            this.existingLead = true;
                            this.disableBuyerType = true;
                            this.showToast('Lead Details', 'Details fetched Successfully.', 'success');
                        } else {
                            this.showToast('Lead Details', 'Details Updated Successfully.', 'success');
                        }
                        this.ShowLeadCreationPage = false;
                        this.isFileUploadScreen = false;
                        this.ShowBuyerCreationpage = true;
                        this.listOfAccounts = [];
                        if (this.listOfAccounts.length == 0) {
                            this.createRow();
                        }
                        this.isLoading = false;



                        
                    } else {
                        this.isLoading = false;
                        this.showToast('', 'Error while creating lead', 'error');
                    }

                }).catch(error => {
                    this.isLoading = false;
                    console.log('error ===> ', error);
                    this.showToast('', 'Internal Error while creating lead', 'error');
                })
        }
    }

 

    @track showVisaOnBuyer = false;
    makeBuyerDobMandatory = false;
    handleBuyerNameChange2(event) {
        this.listOfAccounts.filter((ele) => {
            if (ele.Id == event.target.dataset.id) {
                let lel = { currentTarget: { dataset: { id: ele.Id, buyerType: ele.buyerType, dob: ele.buyerDob } } };
                this.showModalPopupScreen(lel);
                console.log('button clicked ', ele.isDisplayDocs);
                ele.isDisplayDocs = true;
            }
        });

    }
    @track filteredCities = [];
    @track buyerDobValue;
    isCorporate = false;
    isInvalidDate = false;
    get isCompany() {
        return this.listOfAccounts.some(rec => rec.buyerType === 'Corporate');
    }
    get isSignatoryVisible() {
        return this.listOfAccounts.some(rec => rec.buyerType === 'Individual') || this.isCompany;
    }
    get buyerLabel() {
        if (this.listOfAccounts.some(rec => rec.buyerType === 'Corporate')) {
            return 'Signatory Details';
        } else if (this.listOfAccounts.some(rec => rec.buyerType === 'Individual')) {
            return 'Buyer Details';
        }
        return '';
    }
    //K1
    formatEmiratesId(event) {
        let currentIndex = Number(event.target.dataset.id) - 1;
        let attrName = event.target.name;
        let value = (event.target.value);
        let attrValue = value.replaceAll('-', '');

        if (attrValue.length <= 3) {
            this.listOfAccounts[currentIndex].emirateID = attrValue;
        } else if (attrValue.length > 3 && attrValue.length <= 7) {
            this.listOfAccounts[currentIndex].emirateID = attrValue.slice(0, 3) + '-' + attrValue.slice(3);
        } else if (attrValue.length > 7 && attrValue.length <= 14) {
            this.listOfAccounts[currentIndex].emirateID = attrValue.slice(0, 3) + '-' + attrValue.slice(3, 7) + '-' + attrValue.slice(7, 14);
        } else if (attrValue.length > 14) {
            this.listOfAccounts[currentIndex].emirateID = attrValue.slice(0, 3) + '-' + attrValue.slice(3, 7) + '-' + attrValue.slice(7, 14) + '-' + attrValue.slice(14);
        }
        event.target.value = this.listOfAccounts[currentIndex].emirateID;
    }//K1
    handleBuyerNameChange(event) {

        let currentIndex = Number(event.target.dataset.id) - 1;
        let attrName = event.target.name;
        let attrVlaue = event.target.value
        console.log("currentIndex ==>", currentIndex);
        console.log("attrName ==>", attrName);
        console.log("attrVlaue ==>", attrVlaue);
        this.listOfAccounts[currentIndex][attrName] = attrVlaue;
        console.log('this.listOfAccounts===>', JSON.stringify(this.listOfAccounts));

            if (attrName === 'countryCode') {
                const rowId = event.target.dataset.id;

                const mobileInput = this.template.querySelector(
                    `lightning-input[data-name="mobile"][data-id="${rowId}"]`
                );
             if (mobileInput) { 
                    mobileInput.dispatchEvent(
                        new CustomEvent('change', { bubbles: true, composed: true })
                    );
                }
            }

        if (attrName == 'mobile' || attrName == 'MobilePhone') {
         const bypassCountries = ['Congo: 242','Congo: 243','Ivory Coast: 225','Monaco: 377','Guadeloupe: 590','Martinique: 596','Saint Martin: 590','French Guiana: 594'];
         const countryCode = this.listOfAccounts[currentIndex].countryCode;
        const allowZero = bypassCountries.includes(countryCode);

        let mobilePattern;
        let errorMessage;

            if (allowZero) {
                mobilePattern = /^[0-9]{5,15}$/;
                errorMessage = 'Enter a valid mobile number 5-15 digits.';
            } else {
                mobilePattern = /^[1-9][0-9]{4,14}$/;
                errorMessage = 'Enter a valid mobile number (5-15 digits, no leading 0).';
            }
            let inputField = event.target;
            if (!mobilePattern.test(attrVlaue)) {
                inputField.setCustomValidity(errorMessage);
            } else {
                inputField.setCustomValidity("");
            }
            inputField.reportValidity();
        }
        if (attrName == 'countryOfResidence') {
            this.listOfAccounts[currentIndex].buyerCity = '';
            let key = this.cityFieldData.controllerValues[event.target.value];
            this.listOfAccounts[currentIndex].cityOptions = this.cityFieldData.values.filter(opt => opt.validFor.includes(key));
        }
        //Ghouse
        if (attrName == 'countryOfResidence') {

            if (event.target.value === 'United Arab Emirates') {
                this.listOfAccounts[currentIndex].uaeResidence = true;
                //  this.listOfAccounts[currentIndex].passportcheck = false;
            } else {
                console.log('event.target.value-->' + event.target.value);
                this.listOfAccounts[currentIndex].passportcheck = true
                this.listOfAccounts[currentIndex].uaeResidence = false;
            }

            // Logic to auto-populate countryCode
            const selectedCountry = event.target.value;
            const countryCodeOption = this.countryCodeOptions.find(option =>
                option.label.split(':')[0].trim() === selectedCountry
            );

            if (countryCodeOption && this.leadRadioValue !== "existing") {
                this.listOfAccounts[currentIndex].countryCode = countryCodeOption.value;
                console.log('Country Code Updated: ', countryCodeOption.value);
            } else {
                console.error('Matching Country Code not found for:', selectedCountry);
            }
            // Dependent.

            if (this.CountryOfResidencePicklistValues && this.CountryOfResidencePicklistValues.data && this.CountryOfResidencePicklistValues.data.controllerValues) {
                const countryKey = this.CountryOfResidencePicklistValues.data.controllerValues[selectedCountry];
                if (countryKey !== undefined) {
                    console.log('Country Key:', countryKey);
                    // Filter dependent cities
                    if (this.AllCitiesPicklistValues && this.AllCitiesPicklistValues.data && this.AllCitiesPicklistValues.data.values) {
                        const filteredCities = this.AllCitiesPicklistValues.data.values.filter(cityOption =>
                            cityOption.validFor.includes(countryKey)
                        );
                        console.log('Filtered Cities:', filteredCities);
                        this.listOfAccounts[currentIndex].filteredCities = filteredCities;
                    } else {
                        console.error('All Cities metadata is missing or invalid.');
                    }
                } else {
                    console.error('No valid country key found for:', selectedCountry);
                }
            } else {
                console.error('Country of Residence metadata is missing or invalid.');
            }
        }
        if (attrName == 'AddressLine1') {
            this.listOfAccounts[currentIndex].buyerAddressLine1 = event.target.value;
        }
        if (attrName == 'AddressLine2') {
            this.listOfAccounts[currentIndex].buyerAddressLine2 = event.target.value;
        }
        if (attrName == 'ArabicAddressLine1') {
            this.listOfAccounts[currentIndex].buyerArabicAddLine1 = event.target.value;
        }
        if (attrName == 'ArabicAddressLine2') {
            this.listOfAccounts[currentIndex].buyerArabicAddLine2 = event.target.value;
        }
        if (attrName == 'buyerCity') {
            this.listOfAccounts[currentIndex].buyerCity = event.target.value;
        }
        if (attrName == 'buyerPostalCode') {
            this.listOfAccounts[currentIndex].buyerPostalCode = event.target.value;
        }
        if (attrName == 'firstName' || attrName == 'lastName' || attrName == 'middleName') { //by teja
            let firstName = this.listOfAccounts[currentIndex]['firstName'] ? this.listOfAccounts[currentIndex]['firstName'] : '';
            let middleName = this.listOfAccounts[currentIndex]['middleName'] ? this.listOfAccounts[currentIndex]['middleName'] : '';
            let lastName = this.listOfAccounts[currentIndex]['lastName'] ? this.listOfAccounts[currentIndex]['lastName'] : '';
            this.listOfAccounts[currentIndex].buyerName = firstName + ' ' + middleName + ' ' + lastName;
        }
        if (attrName == 'buyerName') {
            console.log('Name: ', event.target.value);
            let namee = event.target.value;
            console.log('namee ', namee);
            this.listOfAccounts[currentIndex].firstName = (namee.split(' ').length > 1) ? namee.split(' ')[0] : namee;
            this.listOfAccounts[currentIndex].lastName = (namee.split(' ').length > 1) ? namee.split(' ')[1] : '';
        }
        if (attrName == 'company') {
            //adarsh
            this.listOfAccounts[currentIndex].buyerType = 'Corporate';
            this.listOfAccounts[currentIndex].showCompanyRelatedMandate = true;
            this.listOfAccounts[currentIndex].showCompanyRelatedFields = false;
            this.listOfAccounts[currentIndex].makeBuyerDobMandatory = false;
            /*if (event.target.value != '') {
                this.listOfAccounts[currentIndex].buyerType = 'Corporate';
                this.listOfAccounts[currentIndex].showCompanyRelatedMandate = true;
                this.listOfAccounts[currentIndex].showCompanyRelatedFields = false;
                this.listOfAccounts[currentIndex].makeBuyerDobMandatory = false;
            } else {
                this.listOfAccounts[currentIndex].showCompanyRelatedMandate = false;
                this.listOfAccounts[currentIndex].showCompanyRelatedFields = true;
                this.listOfAccounts[currentIndex].buyerType = 'Individual';
                this.listOfAccounts[currentIndex].makeBuyerDobMandatory = true;
            }*/
        }
        if (attrName == 'Arabic First Name') {
            this.listOfAccounts[currentIndex].arabicFirstName = event.target.value;
        }
        if (attrName == 'Arabic Middle Name') {
            this.listOfAccounts[currentIndex].arabicMiddleName = event.target.value;
        }
        if (attrName == 'Arabic Last Name') {
            this.listOfAccounts[currentIndex].arabicLastName = event.target.value;
        }
        if (attrName == 'ArabicbuyerCity') {
            this.listOfAccounts[currentIndex].buyerArabicCity = event.target.value;
        }
        if (attrName == 'nationality') {
            this.listOfAccounts[currentIndex].showArabicFields = event.target.value == 'United Arab Emirates' ? true : false;
            this.listOfAccounts[currentIndex].buyerNation = event.target.value;
            let englishValue = event.target.value;
            let arabicNationality = this.nationalityMap.get(englishValue);
            this.listOfAccounts[currentIndex].arabicNationality = arabicNationality;
        }
        if (attrName == "ArabicAddressLine2") {
            this.listOfAccounts[currentIndex].buyerArabicAddLine2 = event.target.value;
        }
        if (attrName == "ArabicAddressLine1") {
            this.listOfAccounts[currentIndex].buyerArabicAddLine1 = event.target.value;
        }
        if (attrName == 'Chanel') {
            this.listOfAccounts[currentIndex].buyerChanel = event.target.value;
            console.log('buyer Source ==>> ', event.target.value);
            this.makeLeadDropdownsMandatory = false;
            this.leadPlatformSourceValues = [];
            this.isLoading = false;
        }
        if (attrName == 'buyerType') {
            if (event.target.value == 'Individual') {
                this.makeBuyerDobMandatory = true;
                this.makeCompanyRequired = false;
                this.listOfAccounts[currentIndex].makeCompanyRequired = false;
                this.listOfAccounts[currentIndex].makeBuyerDobMandatory = true;
                this.listOfAccounts[currentIndex].showCompanyRelatedMandate = false; //Adarsh 25-11-2025
                this.listOfAccounts[currentIndex].activeSectionsBuyer = ['A', 'B', 'C'];
            } else {
                this.makeBuyerDobMandatory = false;
                this.makeCompanyRequired = true;
                this.listOfAccounts[currentIndex].showCompanyRelatedFields = false; //Adarsh 31-10-2025
                this.listOfAccounts[currentIndex].showCompanyRelatedMandate = true; //Adarsh 25-11-2025
                this.listOfAccounts[currentIndex].makeCompanyRequired = true;
                this.listOfAccounts[currentIndex].makeBuyerDobMandatory = false;
                this.listOfAccounts[currentIndex].activeSectionsBuyer = ['A', 'B', 'C'];
            }
        }
        if ((attrName == 'passportIssueDate' || attrName == 'passportExpiryDate' || attrName == 'visaIssueDate' || attrName == 'visaExpiryDate' || attrName == 'NationalIdIssueDate' || attrName == 'NationalIdExpiryDate') && event.target.value) {
            let tmpissuedate = event.target.value;
            const todayDate = new Date(new Date().toISOString().slice(0, 10));
            const inputDate = new Date(tmpissuedate);
            let inputField = event.target;
            if (inputDate) {
                if (attrName === 'passportIssueDate' || attrName === 'visaIssueDate' || attrName === 'NationalIdIssueDate') {
                    if (inputDate > todayDate) {
                        this.showToast("", "Issue Date should be a past date.", "error");
                        inputField.setCustomValidity("Please check Issue Date.");
                        inputField.reportValidity();
                        event.target.value = "";
                        this.isInvalidDate = true;
                        return;
                    }else{ //K1
                        if(attrName === 'visaIssueDate'){
                           this.listOfAccounts[currentIndex].visaIssueDate = event.target.value;  
                        }
                    } //K1
                } else if (attrName === 'passportExpiryDate' || attrName === 'visaExpiryDate' || attrName === 'NationalIdExpiryDate') {
                    if (inputDate <= todayDate) {
                        this.showToast("", "Expiry Date should be a future date.", "error");
                        inputField.setCustomValidity("Please check Expiry Date.");
                        inputField.reportValidity();
                        event.target.value = "";
                        this.isInvalidDate = true;
                        return;
                    }else{  //K1
                        if(attrName === 'visaExpiryDate'){
                           this.listOfAccounts[currentIndex].visaExpiryDate = event.target.value;
                            this.listOfAccounts[currentIndex].emiratesIdExpiryDate = event.target.value;
                        }
                    }  //K1
                }
            }
            inputField.setCustomValidity("");
            inputField.reportValidity();
            this.isInvalidDate = false;
        }
        if (attrName == 'dateOfBirth') {
            this.listOfAccounts[currentIndex].buyerDob = event.target.value;
            let enteredDate = event.target.value;
            const today = new Date().getFullYear();
            const moonLanding = new Date(enteredDate).getFullYear();
            this.buyerDobValue = today - moonLanding;
            this.listOfAccounts[currentIndex].buyersAge = this.buyerDobValue;
            let documentListForBuyer = [];
            console.log('this.items[i].Document_Type__c');
            /*for (let i = 0; i < this.allDocumentData.length; i++) {
                if(this.listOfAccounts[currentIndex].buyerType == 'Individual'){
                    if(this.allDocumentData.length > 0){ 
                        if(this.buyerDobValue <= 21 && this.allDocumentData[i].Document_Type__c != 'Guardian Document')){
                            console.log('this.items[i].Document_Type__c'+JSON.stringify(this.allDocumentData[i]));
                            documentListForBuyer.push(this.allDocumentData[i]);
                            console.log(this.allDocumentData[i]);
                        }
                }else{
                    documentListForBuyer.push(this.allDocumentData[i]);

                }
            }
            if(documentListForBuyer.length >0){
                this.listOfAccounts[currentIndex].buyerDocsList = documentListForBuyer;
                this.listOfAccounts[currentIndex].buyerDocsList = JSON.stringify([... documentListForBuyer]);
            }*/

        }
        if (attrName === 'Remarks') {
            this.listOfAccounts[currentIndex].buyerRemarks = event.target.value;
        }

        if (attrName === "ownershipPercentage") {
            this.listOfAccounts[currentIndex].ownershipPercentage = event.target.value;
        }
        if (attrName === "CompanyRegistrationType") {
            this.listOfAccounts[currentIndex].companyRegistrationType = event.target.value;
        }
        //K1 
        if (this.listOfAccounts[currentIndex].countryOfResidence == 'United Arab Emirates' ||
            this.listOfAccounts[currentIndex].nationality == 'United Arab Emirates') {
            this.listOfAccounts[currentIndex].passportcheck = true
            this.listOfAccounts[currentIndex].uaeResidence = true;
        } else {
            this.listOfAccounts[currentIndex].passportcheck = true
            this.listOfAccounts[currentIndex].uaeResidence = false;
        }
        //K1 
        console.log('on change', JSON.stringify(this.listOfAccounts));
    }

    createRow() {
        this.isLoading = true;
        console.log("createdLeadObj ==>", JSON.stringify(this.createdLeadObj))
        let accountObject = {};
        if (this.listOfAccounts.length > 0) {
            this.disableBuyerType = true;
            this.isCorporate = this.listOfAccounts?.[this.listOfAccounts.length - 1]?.buyerType === 'Corporate';
            
            console.log("inside first if 1134");
            accountObject.index = this.listOfAccounts[this.listOfAccounts.length - 1].index + 1;
            accountObject.buyerName = "";
            accountObject.firstName = "";
            accountObject.lastName = "";
            accountObject.middleName = "";
            accountObject.Email = null;
            accountObject.mobile = null;
            accountObject.countryCode = null;
            accountObject.primaryParty = false;
            accountObject.buyerType = (this.createdLeadObj.Company != '' && this.createdLeadObj.Company != undefined) || (this.isCorporate) ? 'Corporate' : 'Individual';
            if (accountObject.buyerType == "Individual") {
                accountObject.makeCompanyRequired = false;
                accountObject.makeBuyerDobMandatory = true;
                accountObject.activeSectionsBuyer = ['A', 'B', 'C'];
                accountObject.buyerDocsList = JSON.stringify(this.loadMedataData({ buyerType: "Individual" }));
                console.log('In the lopp' + JSON.stringify(accountObject.buyerDocsList));
            } else {
                accountObject.makeCompanyRequired = true;
                accountObject.makeBuyerDobMandatory = false;
                accountObject.activeSectionsBuyer = ['A', 'B', 'C'];
                accountObject.buyerDocsList = JSON.stringify(this.loadMedataData({ buyerType: "Corporate" }));
                console.log('In the loop' + JSON.stringify(accountObject.buyerDocsList));
            }
            accountObject.company = null;
            accountObject.companyRegistrationPlace = null;
            accountObject.companyRegistrationDate = null;
            accountObject.buyerTradeLicenseNumber = null;
            accountObject.buyerTradeLicenseExpiryDate = null;
            accountObject.arabicFirstName = null;
            accountObject.arabicLastName = null;
            accountObject.buyerChanel = 'Self';
            accountObject.ownershipPercentage = 0;
            accountObject.uaeResidence = false;
            accountObject.passportcheck = !accountObject.uaeResidence;
            accountObject.uaeResidence = accountObject.uaeResidence;
            accountObject.passportNumber = null;
            accountObject.passportExpiryDate = null;
            accountObject.passportIssueDate = null;//Changes Made by Arundhati on 16-sep-2024 for issue fixing
            accountObject.emiratesIdExpiryDate = null;
            accountObject.visaExpiryDate = null;
            accountObject.visaIssueDate = null;//Changes Made by Arundhati on 16-sep-2024 for issue fixing
            accountObject.visaNumber = null;
            accountObject.emirateID = null;
            accountObject.countryOfResidence = null;
            accountObject.countryOfRegistration = null;
            accountObject.buyerRemarks = null;
            accountObject.arabicNationality = null;
            accountObject.nationality = null;
            accountObject.buyerAuthorizedPersonName = null;
            accountObject.buyerAuthorizedPersonDesignation = null;
            accountObject.leadId = '';
            accountObject.Id = '';
            accountObject.isDisplayDocs = false;
            accountObject.documentList = JSON.stringify(this.allDocumentData);// added by Kirti
            accountObject.buyerDocsList = JSON.stringify(this.allDocumentData);// added by Kirti
            accountObject.requiredDocuments = null;
            accountObject.isDisabled = false;
            // accountObject.buyerPlatformSource = this.createdLeadObj.Platform_Source__c;
            accountObject.buyerMedium = this.createdLeadObj.Medium__c;
            accountObject.buyerDob = null;
            accountObject.setWholeObjectDisabled = false;
            accountObject.buyerAddressLine1 = null;
            accountObject.buyerAddressLine2 = null;
            accountObject.buyerArabicAddLine1 = null;
            accountObject.buyerArabicAddLine2 = null;
            accountObject.buyerCity = null;
            accountObject.buyerPostalCode = null;
            accountObject.showArabicFields = false;
            accountObject.showDeleteButton = accountObject.index == 1 ? true : false;
            console.log('accountObject.company ===> from lead ==> ', accountObject.company);
            accountObject.showCompanyRelatedMandate = (accountObject.company != '' && accountObject.company != null && accountObject.company != undefined) ? true : false;
            accountObject.showCompanyRelatedFields = (accountObject.company != '' && accountObject.company != null && accountObject.company != undefined) ? false : true;
        } else {
            console.log("inside else 1208");
            if (this.createdLeadObj.Company != '' && accountObject.company != null && accountObject.company != undefined) {
                accountObject.showCompanyRelatedMandate = true;
                accountObject.showCompanyRelatedFields = false;
            } else {
                accountObject.showCompanyRelatedMandate = false;
                accountObject.showCompanyRelatedFields = true;
            }

            accountObject.buyerNation = this.createdLeadObj.Nationality__c;
            // Tradein
            accountObject.arabicFirstName = this.createdLeadObj.Arabic_First_Name__c;
            accountObject.arabicMiddleName = this.createdLeadObj.Middle_Name__c;
            accountObject.arabicLastName = this.createdLeadObj.Arabic_Last_Name__c;
            console.log('arabicLastName ', accountObject.arabicLastName);
            accountObject.buyerPostalCode = this.createdLeadObj.Postal_Code__c;
            accountObject.buyerAddressLine1 = this.createdLeadObj.Address_Line_1__c;
            console.log('AddressLine1 ', accountObject.AddressLine1);
            accountObject.buyerAddressLine2 = this.createdLeadObj.Address_Line_2__c;
            accountObject.buyerArabicAddLine1 = this.createdLeadObj.Arabic_Address_Line_1__c;
            accountObject.buyerArabicAddLine2 = this.createdLeadObj.Arabic_Address_Line_2__c;
            accountObject.buyerCity = this.createdLeadObj.City__c;
            accountObject.showArabicFields = (accountObject.buyerNation == 'UAE') ? true : false;
            accountObject.uaeBuyer = this.createdLeadObj.UAE_Resident__c;
            accountObject.buyerDob = this.createdLeadObj.Date_Of_Birth__c;
            if (!accountObject.uaeBuyer) {
                accountObject.passportcheck = true;
            } else {
                accountObject.passportcheck = false;
            }
            accountObject.index = 1;
            accountObject.buyerName = (this.createdLeadObj.FirstName ? this.createdLeadObj.FirstName : '') + ' ' + (this.createdLeadObj.LastName ? this.createdLeadObj.LastName : '');
            accountObject.buyerName = accountObject.buyerName && accountObject.buyerName.trim() && accountObject.buyerName.trim().length ? accountObject.buyerName : '';
            accountObject.firstName = this.createdLeadObj.FirstName;
            accountObject.middleName = this.createdLeadObj.MiddleName;
            accountObject.lastName = this.createdLeadObj.LastName;
            accountObject.Email = this.createdLeadObj.Email;
            accountObject.mobile = this.createdLeadObj.MobilePhone;
            // accountObject.buyerPostalCode = this.createdLeadObj.Postal_Code__c
            accountObject.primaryParty = true;
            accountObject.countryCode = this.createdLeadObj.Mobile_Country_Code__c;
            accountObject.buyerType = (this.createdLeadObj.Company != '' && this.createdLeadObj.Company != undefined) ? 'Corporate' : 'Individual';
            if (accountObject.buyerType == "Individual") {
                accountObject.makeCompanyRequired = false;
                accountObject.makeBuyerDobMandatory = true;
                accountObject.activeSectionsBuyer = ['A', 'B', 'C'];
                this.makeBuyerDobMandatory = true;
            } else {
                accountObject.makeCompanyRequired = true;
                accountObject.makeBuyerDobMandatory = false;
                accountObject.activeSectionsBuyer = ['A', 'B', 'C'];
                this.makeBuyerDobMandatory = false;
            }
            accountObject.company = this.createdLeadObj.Company;
            accountObject.companyRegistrationDate = this.createdLeadObj.Company_Registration_Date__c;
            accountObject.companyRegistrationPlace = this.createdLeadObj.Company_Registration_Place__c;
            accountObject.buyerTradeLicenseNumber = this.createdLeadObj.Trade_License_Number__c;
            accountObject.buyerTradeLicenseExpiryDate = this.createdLeadObj.Trade_License_Expiry_Date__c;
            accountObject.buyerChanel = this.createdLeadObj?.LeadSource ? this.createdLeadObj.LeadSource : 'Self';
            accountObject.buyerPlatformSource = this.createdLeadObj.Platform_Source__c;
            accountObject.buyerMedium = this.createdLeadObj.Medium__c;
            accountObject.ownershipPercentage = 100;
            accountObject.uaeResidence = this.createdLeadObj.UAE_Resident__c;
            if (!accountObject.uaeResidence) {
                accountObject.passportcheck = true;
            } else {
                accountObject.passportcheck = false;
            }
            accountObject.passportNumber = this.createdLeadObj.Passport__c;
            accountObject.passportExpiryDate = this.createdLeadObj.Passport_Expiry_Date__c;
            accountObject.passportIssueDate = this.createdLeadObj.Passport_Issue_Date__c;//Changes Made by Arundhati on 16-sep-2024 for issue fixing
            accountObject.emiratesIdExpiryDate = this.createdLeadObj.EID_Expiry_Date__c;
            accountObject.visaExpiryDate = this.createdLeadObj.National_Id_Expiry_Date__c;
            accountObject.visaIssueDate = this.createdLeadObj.National_ID_Issue_Date__c;//Changes Made by Arundhati on 16-sep-2024 for issue fixing
            accountObject.visaNumber = this.createdLeadObj.National_Id__c;
            accountObject.emirateID = this.createdLeadObj.National_Id__c; // MS - V1.2
            accountObject.countryOfResidence = this.createdLeadObj.Country_of_Residence__c;
            accountObject.cityOptions = this.returnCityOptions(this.createdLeadObj.Country_of_Residence__c);// MS - V1.2
            accountObject.countryOfRegistration = this.createdLeadObj.Country_of_Registration__c;
            accountObject.buyerRemarks = this.createdLeadObj.Remarks_Box__c;
            accountObject.arabicNationality = this.createdLeadObj.Arabic_Nationality__c;
            accountObject.buyerAuthorizedPersonName = this.createdLeadObj.Authorized_Person_Name__c;
            accountObject.buyerAuthorizedPersonDesignation = this.createdLeadObj.Authorized_Person_Designation__c;
            accountObject.leadId = this.leadRecordId;
            accountObject.Id = '';
            accountObject.isDisabled = false;
            accountObject.isDisplayDocs = false;
            accountObject.documentList = null;
            accountObject.requiredDocuments = null;
           // accountObject.buyerDob = null; //MS - V1.2
            accountObject.setWholeObjectDisabled = true;
            // accountObject.buyerAddressLine1 = null;
            // accountObject.buyerAddressLine2 = null;
            // accountObject.buyerArabicAddLine1 = null;
            // accountObject.buyerArabicAddLine2 = null;
            // accountObject.buyerCity = null;
            // accountObject.buyerPostalCode = null;
            accountObject.showDeleteButton = accountObject.index == 1 ? true : false;
        }
        this.listOfAccounts.push(accountObject);
        this.translateInitialData();   // GT
        console.log("listOfAccounts ==>", JSON.stringify(this.listOfAccounts));
        this.isLoading = false;
    }
    @track addBuyerRelationField = false;
    addNewRow() {
        this.isFileUploadScreen = false;
        this.ShowBuyerCreationpage = true;
        this.createRow();
        this.addBuyerRelationField = true;

    }

    // GT 
    async translateInitialData() {
        if (this.listOfAccounts.length === 1) {
            const fieldMap = { //firstName: 'arabicFirstName',middleName:'arabicMiddleName', lastName: 'arabicLastName',
                buyerAddressLine1: 'buyerArabicAddLine1',  buyerAddressLine2: 'buyerArabicAddLine2'
            };
            this.listOfAccounts[0] = await this.GT.translateObject(this.listOfAccounts[0], fieldMap, false ,'ar');
        }
    }


    async loadMedataData(param) {
        let data = param.buyerType;
        console.log("data from param ==>", param);
        await fetchMetadataForDocument({ "buyerType": data })
            .then(result => {
                console.log("fetchMetadataForDocument result ==>", result);
                return result;
            })
            .catch(error => {
                console.log("FetchMetaDataError ==>", error);
            })

    }


    removeRow(event) {
        this.isLoading = true;
        let toBeDeletedRowIndex = event.target.name;
        if (event.currentTarget.dataset.id != undefined && event.currentTarget.dataset.id != '' && event.currentTarget.dataset.id != null) {
            removeSelectedBuyer({
                removedBuyerId: event.currentTarget.dataset.id
            }).then(result => {
                let listOfAccounts = [];
                for (let i = 0; i < this.listOfAccounts.length; i++) {
                    let tempRecord = Object.assign({}, this.listOfAccounts[i]);
                    if (tempRecord.index !== toBeDeletedRowIndex) {
                        listOfAccounts.push(tempRecord);
                    }
                }
                for (let i = 0; i < listOfAccounts.length; i++) {
                    listOfAccounts[i].index = i + 1;
                }
                this.listOfAccounts = listOfAccounts;
            }).catch(error => {
                console.log('error => ', error);
            })
        }
        else {
            let listOfAccounts = [];
            for (let i = 0; i < this.listOfAccounts.length; i++) {
                let tempRecord = Object.assign({}, this.listOfAccounts[i]);
                if (tempRecord.index !== toBeDeletedRowIndex) {
                    listOfAccounts.push(tempRecord);
                }
            }
            for (let i = 0; i < listOfAccounts.length; i++) {
                listOfAccounts[i].index = i + 1;
            }
            this.listOfAccounts = listOfAccounts;
        }
        this.isLoading = false;
        console.log('this.listOfAccounts?.length ',this.listOfAccounts?.length);
        this.disableBuyerType = this.listOfAccounts?.length > 1 || this.existingLead;
    }

    handleInputChange(event) {
        let index = event.target.dataset.id;
        let fieldName = event.target.name;
        let value = event.target.value;
        for (let i = 0; i < this.listOfAccounts.length; i++) {
            if (this.listOfAccounts[i].index === parseInt(index)) {
                this.listOfAccounts[i][fieldName] = value;
            }
        }
    }

    isEmpty(value) {
        return (
            value === null ||
            value === undefined ||
            value === '' ||
            (typeof value === 'string' && value.trim() === '')
        );
    }


    @track isFileUploadScreen = false;
    uaeResidenceCheck = false;
    addGuardianLetterDoc = false;
    createBuyers() {
        this.isLoading = true;
        var isVal = true;
        this.template.querySelectorAll('lightning-input').forEach(element => {
            isVal = isVal && element.reportValidity();
            this.isLoading = false;
        });
        this.template.querySelectorAll('lightning-combobox').forEach(element => {
            isVal = isVal && element.reportValidity();
            this.isLoading = false;
        });

        let missingCity = false;
        this.listOfAccounts.forEach(rec => {
            console.log("Checking record:", rec);
            console.log("Country:", rec.countryOfResidence);
            console.log("City:", rec.buyerCity);
            if (rec.countryOfResidence && (!rec.buyerCity || rec.buyerCity.trim() === '')) {
                missingCity = true;
            }
        });


        let invalidemail = false;
        let invalidemailtrail = false;

        this.listOfAccounts.forEach(rec => {
            if (rec.Email != undefined && rec.Email != null) {
                let email = rec.Email;
                const validEmailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,10}(?:\.[a-zA-Z]{2,})*$/;
                const invalidComAfterSpecificDomainRegex = /@([a-zA-Z0-9.-]+)\.com(?!(?:\.[a-zA-Z]{2})?$)/;
                const multipleComRegex = /\.com.*\.com/;
                if (validEmailRegex.test(email)) {
                    if (invalidComAfterSpecificDomainRegex.test(email) || multipleComRegex.test(email)) {
                        invalidemailtrail = true;


                    }
                } else {
                    invalidemail = true;


                }
            }
        });


        if (invalidemailtrail) {
            console.log('Invalid Email : invalid trailing characters found. Please verify the domain.');
            this.showToast('Invalid Email' ,'Invalid trailing characters found. Please verify the domain.', 'error');
            this.isLoading = false;
            return;
        }
        if (invalidemail) {
            console.log('Invalid: Email format is incorrect');
            this.showToast('Please provide a valid email Id', 'error');
            this.isLoading = false;
            return;
        }
        if (missingCity) {
            this.showToast('Error', 'Please select a city for the selected country.', 'error');
            this.isLoading = false;
            return;
        }
        if (this.isInvalidDate) {
            this.showToast('Error', 'Please enter a valid Issue/expiry date before proceeding.', 'error');
            return;
        }

        console.log('isVal 11==> ', isVal);
        var listOfBuyersEmail = [];
        var listOfBuyersContact = [];
        this.listOfAccounts.filter((buyer) => {
            listOfBuyersEmail.push(buyer.passportNumber);
            listOfBuyersContact.push(buyer.emirateID);
        })
        console.log('listOfBuyersEmail ==> ', JSON.stringify(listOfBuyersEmail));
        console.log('listOfBuyersContact ==> ', JSON.stringify(listOfBuyersContact));
        if (isVal && listOfBuyersEmail.length > 0) {
            console.log('inside listOfBuyersEmail ==> ');
            const uniqueEmails = [];
            const duplicateEmails = [];
            listOfBuyersEmail.forEach(email => {
                if(!this.isEmpty(email)) {
                    if (uniqueEmails.includes(email)) {
                        duplicateEmails.push(email);
                    } else {
                        uniqueEmails.push(email);
                    }
                }
            })
            console.log('duplicateEmails ==> ', JSON.stringify(duplicateEmails));
            console.log('uniqueEmails ==> ', JSON.stringify(uniqueEmails));
            if (duplicateEmails.length > 0) {
                this.showToast('', 'Duplicate Passport found : ' + JSON.stringify(duplicateEmails), 'error');
                isVal = false;
                this.isLoading = false;
            } else {
                isVal = true;
                this.isLoading = false;
            }
        }
        if (isVal && listOfBuyersContact.length > 0) {
            var uniquePhone = [];
            var duplicatePhones = [];
            listOfBuyersContact.forEach(phone => {
                if(!this.isEmpty(phone)) {
                    if (uniquePhone.includes(phone)) {
                        duplicatePhones.push(phone);
                    } else {
                        uniquePhone.push(phone);
                    }
                }
            })
            console.log('duplicatePhones ==> ', JSON.stringify(duplicatePhones));
            console.log('uniquePhone ==> ', JSON.stringify(uniquePhone));
            if (duplicatePhones.length > 0) {
                this.showToast('', 'Duplicate Emirates Id found : ' + JSON.stringify(duplicatePhones), 'error');
                isVal = false;
                this.isLoading = false;
            } else {
                isVal = true;
            }
        }

        if (isVal) {
            if (this.makeBuyerDobMandatory == true) {
                if (!this.buyerDobValue || this.buyerDobValue <= 0) {
                    this.showToast('Error', 'The buyers Age should be greater than or equal to 1 year', 'Error');
                    let element = this.template.querySelector('[data-name="dateOfBirth"]');
                    isVal = isVal && element.reportValidity();
                    this.isLoading = false;
                    return;
                } else {
                    this.addGuardianLetterDoc = this.buyerDobValue < 21;
                }
            } else {
                this.addGuardianLetterDoc = this.buyerDobValue < 21;
            }

            console.log('before sending 1111111', JSON.stringify(this.listOfAccounts));
            var sumofpercent = 0;
            let isBuyerPercentageZero = false;
            for (let i = 0; i < this.listOfAccounts.length; i++) {
                sumofpercent = parseInt(sumofpercent) + parseInt(this.listOfAccounts[i].ownershipPercentage);
                if (!isBuyerPercentageZero) {
                    isBuyerPercentageZero = this.listOfAccounts[i].ownershipPercentage === 0 || this.listOfAccounts[i].ownershipPercentage == null || this.listOfAccounts[i].ownershipPercentage == undefined;
                }
            }
            console.log("isBuyerPercentageZero ==>", isBuyerPercentageZero);

            console.log('sumofpercent ', sumofpercent);
            if (sumofpercent != 100) {
                this.showToast('', 'Ownership Percentage should be 100%.', 'error');
                this.isLoading = false;
            } else if (isBuyerPercentageZero) {
                this.showToast('', 'Ownership Percentage cannot be 0%', 'error');
                this.isLoading = false;
            } else {
                this.getBuyers();
                this.isFileUploadScreen = true;
                this.ShowBuyerCreationpage = false;
                this.ShowLeadCreationPage = false;
            }
        }
    }

    @wire(getObjectInfo, { objectApiName: Buyer_OBJECT })
    objectInfo;

    @wire(getObjectInfo, { objectApiName: Lead_OBJECT })
    leadObjectInfo;

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: Nationality_FIELD })
    NationalityPicklistValues;

    get _NationalityPicklistValues() {
        return this.NationalityPicklistValues ? (this.NationalityPicklistValues.data ? this.NationalityPicklistValues.data.values : []) : [];
    }

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: Relationship_FIELD })
    RelationshipPicklistValues;

    get _RelationshipPicklistValues() {
        return this.RelationshipPicklistValues ? (this.RelationshipPicklistValues.data ? this.RelationshipPicklistValues.data.values : []) : [];
    }
    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: CompanyRegistrationType_FIELD })
    companyRType;

    get _companyRType() {
        return this.companyRType ? (this.companyRType.data ? this.companyRType.data.values : []) : [];
    }

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: Chanel_FIELD })
    chanelPicklistValues;

    get _chanelPicklistValues() {
        return this.chanelPicklistValues ? (this.chanelPicklistValues.data ? this.chanelPicklistValues.data.values : []) : [];
    }

    @wire(getPicklistValues, { recordTypeId: '$leadObjectInfo.data.defaultRecordTypeId', fieldApiName: LEADSOURCE_FIELD })
    leadSourcePicklistValues;

    get _leadSourcePicklistValues() {
        return this.leadSourcePicklistValues ? (this.leadSourcePicklistValues.data ? this.leadSourcePicklistValues.data.values : []) : [];
    }

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: CountryOfResidence_FIELD })
    CountryOfResidencePicklistValues;

    get _CountryOfResidencePicklistValues() {
        return this.CountryOfResidencePicklistValues ? (this.CountryOfResidencePicklistValues.data ? this.CountryOfResidencePicklistValues.data.values : []) : [];
    }

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: CountryOfRegistration_FIELD })
    CountryOfRegistrationPicklistValues;

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: MOBILE_COUNTRYCODES })
    mobileCountryCodes({ error, data }) {
        if (data) {
            console.log("mobile country Code Data ==>", data.values);
            this.countryCodeOptions = data.values;
        } else if (error) {
            console.log("mobile country code Error ==>", error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: AllCities_FIELD })
    AllCitiesPicklistValues;

    get _AllCitiesPicklistValues() {
        return this.AllCitiesPicklistValues ? (this.AllCitiesPicklistValues.data ? this.AllCitiesPicklistValues.data.values : []) : [];
    }

    @wire(fetchAraNatioanlity)
    arabicNationality({ error, data }) {
        if (data) {
            for (let x in data) {
                this.nationalityMap.set(x, data[x]);
            }
        } else if (error) {
            console.log("error ==>", error);
        }
    }

    get _CountryOfRegistrationPicklistValues() {
        return this.CountryOfRegistrationPicklistValues ? (this.CountryOfRegistrationPicklistValues.data ? this.CountryOfRegistrationPicklistValues.data.values : []) : [];
    }

    showLeadPageAgain() {
        console.log("showLeadPageAgain called");
        console.log("selected Lead ==>", this.leadRecordId);
        console.log("selected tradeIn ==>", this.tradeinId);
        console.log("selected Eoi ==>", this.eoiRecordName);

        if (this.tradeinId && this.leadRecordId) {
            console.log("Trade in selection");
            this.eoirecordId = this.eoiRecordName = '';
            this.disableEOILkp = this.disableLeadLkp = true;
            this.disableTradeInLkp = false;
        } else if (this.eoiRecordName && this.leadRecordId) {
            console.log("EOI selection");
            this.tradeinId = this.tradeinName = '';
            this.disableTradeInLkp = this.disableLeadLkp = true;
            this.disableEOILkp = false;
        } else if (this.leadRecordId && !this.eoiRecordName && !this.tradeinId) {
            console.log("Lead Selection");
            this.tradeinId = this.tradeinName = '';
            this.eoirecordId = this.eoiRecordName = '';
            this.disableTradeInLkp = this.disableEOILkp = true;
            this.disableLeadLkp = false;
        }

        this.ShowLeadCreationPage = true;
        this.ShowBuyerCreationpage = false;
        this.leadRadioValue = 'existing';
        this.showLeadLookup = true;
        this.showLeadForm = false;

        // Akshay
        // this.leadRecordId = this.leadRecordId;
        // this.eoirecordId = this.eoirecordId;
        // this.eoiRecordName = this.eoiRecordName;
        // console.log('eoiRecordName ', this.eoiRecordName);
        // this.tradeinId = this.tradeinId;
        // this.tradeinName = this.tradeinName;
        // console.log('Tradein ', this.tradeinName);
        // if (this.eoiRecordName) {
        //     this.tradeinId = '';
        //     this.tradeinName = '';
        //     this.disableTradeInLkp = true;
        //     console.log('Disable Tradein');
        // }
        // if (this.tradeinName) {
        //     this.eoirecordId = '';
        //     this.eoiRecordName = '';
        //     this.disableEOILkp = true
        //     console.log('Disable EOI');
        // }


    }

    previousToBuyersScreen() {
        this.isFileUploadScreen = false;
        this.ShowBuyerCreationpage = true;
        this.ShowLeadCreationPage = false;
        this.showModalPopup = false;
        console.log('buyer form ', JSON.stringify(this.listOfAccounts));
    }

    previousHandler() {
        this.dispatchEvent(new CustomEvent('previous', { detail: true }));
        console.log('child previous handler');
    }

    @track callChildDocumentVar = true;
    @track docListFinal = [];
    @track docListUploaded = {};

    documentListEventHandler(event) {
        this.isLoading = true;
        var findIndex;
        for (let i = 0; i < this.listOfAccounts.length; i++) {
            if (this.listOfAccounts[i].Id === event.detail[0].sObjId) {
                console.log('in if ');
                findIndex = i;
            }
        }
        if (event.detail && event.detail.length) {
            event.detail.forEach(itr => {
                this.docListUploaded[itr.documentType] = this.docListUploaded[itr.documentType] ? this.docListUploaded[itr.documentType] : (itr.contentVersionId ? true : false);
            });
        }
        this.isLoading = false;
    }

    nextToTokenPaymentDetails() {
        var isVal = true;
        var tempdoclist = [];
        console.log("listOfAccounts NextTokenPayment Page ==>", JSON.stringify(this.listOfAccounts));
        let errorMessage = '';
        this.listOfAccounts.forEach((buyer) => {
            const buyerDocsList = JSON.parse(buyer.buyerDocsList);
            const missingFiles = buyerDocsList.filter(
                (doc) => doc.isRequired && !doc.fileUploaded
            );
            console.log("missingFiles ==>", JSON.stringify(missingFiles));
            if (missingFiles.length > 0) {
                const missingDocNames = missingFiles.map((doc) => doc.docName).join(', ');
                errorMessage = `Buyer '${buyer.buyerName}' is missing required file(s): ${missingDocNames}`;
                this.showToast('Error', errorMessage, 'Error');
            } else {
                errorMessage = 'Success';
            }
            console.log("errorMessage ==>", errorMessage);
            return errorMessage;
        });

        if (errorMessage === 'Success') {
            isVal = true;
        } else {
            return;
        }

        console.log('isVal==> ', isVal);
        if (isVal) {
            console.log('docListFinal ', JSON.stringify(this.docListFinal));
            console.log('Tradein Name ', this.tradeinName);
            console.log('EOI Record Name ', this.eoiRecordName);
            setTimeout(() => {
                this.dispatchEvent(new CustomEvent('nexttotokenpaymentdetails', {
                    detail: { isTokenPaymentDetails: true, listOfBuyers: this.listOfAccounts, LeadId: this.leadRecordId, eoiId: this.eoirecordId, eoiRecordName: this.eoiRecordName, entireLeadInfo: this.createdLeadObj, tradeinId: this.tradeinId, tradeinName: this.tradeinName }
                }));
            }, 1000);
            this.isFileUploadScreen = false;
        }
    }

    @api showFileUploadComponent() {
        this.isFileUploadScreen = true;
        this.ShowBuyerCreationpage = false;
        this.ShowLeadCreationPage = false;
    }

    @track buyers = [];
    @track buyerIds = [];
    async getBuyers() {
        this.isLoading = true;
        console.log('method called data - ', JSON.stringify(this.listOfAccounts));
        var selectedBuyerIds = this.listOfAccounts.map((buy) => {
            return {
                'Id': buy.Id
            };
        });
        console.log('this.listOfAccounts ==> ', JSON.stringify(this.listOfAccounts));

        this.listOfAccounts = this.listOfAccounts.map(buyer => {
            delete buyer.buyerDocsList;
            delete buyer.documentList;
            buyer.campaign = this.createdLeadObj.Campaign__c;
            return buyer;
        });
        console.log('this.listOfAccounts 1669 ==> ', JSON.stringify(this.listOfAccounts));

        await getBuyersData({ buyers: this.listOfAccounts, salesBookingId: '', iscreateleadwithbuyer: this.iscreateleadwithbuyer })
            .then((result) => {
                console.log('results ==>', JSON.stringify(result));
                this.leadRecordId = result[0].leadId ? result[0].leadId : this.leadRecordId;
                this.prepareInsertedBuyers(result);
                this.isLoading = false;
            })
            .catch((error) => {
                console.log('getBuyersData Error => ', JSON.stringify(error));
                this.error = error;
                this.isLoading = false;
            });
    }

    async prepareInsertedBuyers(buyers) {
        this.isLoading = true;
        var docList = [];
        var listofaccountstemp = [];
        console.log('this.listOfAccounts>>> ' + JSON.stringify(this.listOfAccounts));
        let buyerIds = this.listOfAccounts.map((buyer) => buyer.Id);
        console.log('buyerIds:  ', JSON.stringify(buyerIds));
        await getDocumentsWithContentVersions({ buyerIds: buyerIds })
            .then((buyersDocs) => {
                console.log("buyer Docs getDocumentsWithContentVersions ==>", buyersDocs);
                buyers.filter((data, index) => {
                    console.log('data ==> ', JSON.stringify(data));
                    console.log('index ==> ', index);
                    let accountObject = {};
                    if (this.listOfAccounts[index].documentList != null) {
                        docList = this.listOfAccounts[index].documentList;
                        console.log('data.docList >>> ' + JSON.stringify(docList));
                    }
                    accountObject.index = index + 1;
                    accountObject.firstName = data.firstName;
                    accountObject.lastName = data.lastName;
                    accountObject.middleName = data.middleName;
                    accountObject.Email = data.email;
                    accountObject.buyerName = data.firstName + ' ' + data.lastName;
                    accountObject.mobile = data.mobile;
                    accountObject.primaryParty = data.primaryParty;
                    accountObject.countryCode = data.countryCode;
                    accountObject.buyerType = data.buyerType;
                    accountObject.company = data.company;
                    accountObject.ownershipPercentage = data.ownershipPercentage;
                    accountObject.uaeResidence = data.uaeResidence;
                    accountObject.passportcheck = data.passportCheck;
                    accountObject.passportNumber = data.passportNumber;
                    accountObject.passportExpiryDate = data.passportExpiryDate;
                    accountObject.passportIssueDate = data.passportIssueDate;//Changes Made by Arundhati on 16-sep-2024 for issue fixing
                    accountObject.emiratesIdExpiryDate = data.emiratesIdExpiryDate;
                    accountObject.arabicFirstName = data.arabicFirstName;
                    accountObject.arabicMiddleName = data.arabicMiddleName;
                    accountObject.arabicLastName = data.arabicLastName;
                    accountObject.buyerRemarks = data.buyerRemarks;
                    accountObject.arabicNationality = data.arabicNationality;
                    accountObject.companyRegistrationPlace = data.companyRegistrationPlace;
                    accountObject.companyRegistrationType = data.companyRegistrationType;
                    accountObject.companyRegistrationDate = data.companyRegistrationDate;
                    accountObject.buyerTradeLicenseExpiryDate = data.buyerTradeLicenseExpiryDate;
                    accountObject.buyerTradeLicenseNumber = data.buyerTradeLicenseNumber;
                    accountObject.buyerAuthorizedPersonDesignation = data.buyerAuthorizedPersonDesignation;
                    accountObject.buyerAuthorizedPersonName = data.buyerAuthorizedPersonName;
                    accountObject.visaExpiryDate = data.visaExpiryDate;
                    accountObject.visaIssueDate = data.visaIssueDate; //Changes Made by Arundhati on 16-sep-2024 for issue fixing
                    accountObject.visaNumber = data.visaNumber;
                    accountObject.emirateID = data.emirateID;
                    console.log('accountObject.emirateID =='+accountObject.emirateID );
                    accountObject.countryOfResidence = data.countryOfResidence;
                    accountObject.buyerNation = data.buyerNation;
                    accountObject.buyerChanel = data.buyerChanel;
                    accountObject.countryOfRegistration = data.Country_of_Registration__c;
                    accountObject.Id = data.Id;
                    accountObject.isDisabled = true;
                    accountObject.requiredDocuments = data.requiredDocuments;
                    accountObject.isDisplayDocs = data.isDisplayDocs;
                    accountObject.buyerDob = data.buyerDob;
                    accountObject.buyerAddressLine1 = data.buyerAddressLine1;
                    accountObject.buyerAddressLine2 = data.buyerAddressLine2;
                    accountObject.buyerArabicAddLine1 = data.buyerArabicAddLine1;
                    accountObject.buyerArabicAddLine2 = data.buyerArabicAddLine2;
                    accountObject.buyerCity = data.buyerCity; //K1
                    accountObject.buyerPostalCode = data.buyerPostalCode;
                    accountObject.showDeleteButton = accountObject.index == 1 ? true : false;
                    accountObject.setWholeObjectDisabled = true; // by teja
                    accountObject.showCompanyRelatedMandate = (accountObject.index == 1) ? false : (accountObject.company != '' && accountObject.company != null && accountObject.company != undefined) ? true : false;
                    accountObject.showCompanyRelatedFields = (accountObject.index == 1) ? true : (accountObject.company != '' && accountObject.company != null && accountObject.company != undefined) ? false : true;
                    accountObject.buyerDocsList = JSON.stringify(data.buyerDocsList);
                    listofaccountstemp.push(accountObject);
                });
                this.listOfAccounts = [...listofaccountstemp];
                this.isLoading = false;
                console.log('this.listOfAccounts returned inserted buyers==> ', JSON.stringify(this.listOfAccounts));
                console.log('ShowLeadCreationPage: ', this.ShowLeadCreationPage);
                console.log('ShowBuyerCreationpage: ', this.ShowBuyerCreationpage);
                console.log('isFileUploadScreen: ', this.isFileUploadScreen);
                //K1
                  if (this.isFileUploadScreen) {
                        this.listOfAccounts.forEach(item => {
                           const buyerDocsList = JSON.parse(item.buyerDocsList);
                          if (item.countryOfResidence === 'United Arab Emirates' ||
                              item.nationality === 'United Arab Emirates') {
                                   buyerDocsList.forEach(buyerDoc => {
                                  if (buyerDoc.docName == 'Emirates Id' || buyerDoc.docName == 'Passport') {
                                      buyerDoc.isRequired = true;
                                  }
                              })
                          } else {
                              buyerDocsList.forEach(buyerDoc => {
                                  if (buyerDoc.docName == 'Emirates Id') {
                                      buyerDoc.isRequired = false;
                                  } else if (buyerDoc.docName == 'Passport') {
                                      buyerDoc.isRequired = true;
                                  }
                              })
                          }
                          item.buyerDocsList =null;
                          item.buyerDocsList =JSON.stringify(buyerDocsList).replace(/"/g, '\"');
                      })
                  }//K1
            })
            .catch(error => {
                console.log('error', JSON.stringify(error));
                this.isLoading = false;
            });
    }

    handleEachfileUpload(event) {
        let receivedDocumentsUpdated = event.detail;
        const record = receivedDocumentsUpdated.recordId;
        console.log("record ==>", record);
        const files = receivedDocumentsUpdated.files
        console.log("files ==>", files);
        console.log(" handleEachfileUpload this.listOfAccounts ==>", JSON.stringify(this.listOfAccounts));
        this.listOfAccounts = this.listOfAccounts.map(element => {
            console.log("element ==>", element);
            if (element.Id === record) {
                return {
                    ...element,
                    buyerDocsList: files
                }
            } else {
                return {
                    ...element
                }
            }
        });

    }


    showModalPopup = false;
    myRecordId;
    @track documentList = [];
    showModalPopupScreen(event) {
        console.log('Documents ', JSON.stringify(event));
        this.isLoading = false;
        /*var buyersId = event.currentTarget.dataset.id;
        //this.documentList = this.allDocumentData;
        getDocumentMetaData({ buyerType: event.currentTarget.dataset.buyerType, buyerDob: event.currentTarget.dataset.buyerDob})
            .then((result) => {
                this.isLoading = false;
                console.log('Documents ', JSON.stringify(result));
                //this.allDocumentData = JSON.stringify(result);
            })
            .catch((error) => {
                this.error = error;
                this.isLoading = false;
                console.log('errorr ', JSON.stringify(error));
                //this.createDocumentWrapper(event.currentTarget.dataset.id);
            });
        //this.documentList = [];*/
    }

    handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        console.log('No. of files uploaded : ' + JSON.stringify(uploadedFiles));
    }

    hideModalPopup() {
        this.showModalPopup = false;
    }
}