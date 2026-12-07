import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { getFocusedTabInfo, openSubtab } from 'lightning/platformWorkspaceApi';

import getPersonLeadRecordTypeId from "@salesforce/apex/LeadCreationController.getPersonLeadRecordTypeId";
import getBusinessLeadRecordTypeId from "@salesforce/apex/LeadCreationController.getBusinessLeadRecordTypeId";
import notToTriggerAutoAssignmentRule from "@salesforce/apex/LeadCreationController.notToTriggerAutoAssignmentRule";
import getLoggedInUserProfile from "@salesforce/apex/LeadCreationController.getLoggedInUserProfile";
import checkDuplicateLeadByPhone from "@salesforce/apex/LeadCreationController.checkDuplicateLeadByPhone";
import insertLeadRecordsForGuestUser from "@salesforce/apex/LeadCreationController.insertLeadRecordsForGuestUser";
import getLoggedInUsersRoleName from '@salesforce/apex/LeadCreationController.getLoggedInUsersRoleName';
import findDuplicateLeads from '@salesforce/apex/LeadCreationController.findDuplicateLeads';
import insertLeadRecords from '@salesforce/apex/LeadCreationController.insertLeadRecords';
import updateCallingListWithLead from '@salesforce/apex/LeadCreationController.updateCallingListWithLead';
import LightningAlert from 'lightning/alert';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import LEAD_OBJECT from '@salesforce/schema/Lead';
import LEADSOURCE_FIELD from '@salesforce/schema/Lead.LeadSource';
import userProfileId from '@salesforce/schema/User.Profile.Id';
import PROFILE_NAME_FIELD from '@salesforce/schema/User.Profile.Name';
import USER_ID from '@salesforce/user/Id';

import getProfileIdsByNames from '@salesforce/apex/PendingTasksListTabController.getProfileIdsByNames';

export default class LeadCreation extends NavigationMixin(LightningElement) {
    @track firstName = '';
    @track lastName = '';
    @track middleName = '';
    @track phone = '';
    @track Email = '';
    @track mobilePhone = '';
    @track interestedProject = '';
    @track interestedPropertyType = '';
    @track countryOfResidence = '';
    @track MobileCountryCode = '';
    @api interestedprojectId;
    @api disableRedirect;
    @api leadSourceValue;
    @api defaultAgencyId;
    @api recordId;
    @api objectApiName;
    @api sourceObject;
    @track Company = '';
    @track Agency = '';
    @track UnregisteredBrokerName = '';
    @track BrokerAgentType = '';
    @track isLoading = false;
    @track leadSource = '';
    @track preferredLanguage = 'English';
    @track PlatformSource = '';
    @track Medium = '';
    @track Campaign = null;
    @track salesPerson = null;
    @track isReceptionist = false;
    @track isOtherUser = false;
    @track receptionistData = [];
    @track tlnumber = '';
    @track tlExpiry;
    @track showagencyfields = false;
    @track noDuplicate = true;
    @track proceed = false;
    isShowModal = false
    @track singleClick = false;
    @track disableSubmit = false;
    @track eventFieldsList = [];
    @track duplicateLeadRecs = []
    @track selectedAgencyId;

    @track showTlfields = false;
    catchError = '';
    hasError = false;

    showContent = true;
    @api profilesVisibility;
    currentProfileId = userProfileId;
    error;

    // Flag to identify if component is on Calling List page
    isCallingListContext = false;

    filterConditions = [
        {
            "identifier": "1",
            "fieldName": "Active__c",
            "operator": "=",
            "value": true
        },
        {
            "identifier": "2",
            "fieldName": "Status__c",
            "operator": "=",
            "value": "Approved"
        },
    ];
    logic = "(1 AND 2)"
    @track finalCondition = ''
    @track salesPersonCondition = '(IsActive = true)'

    @track userProfileName;

    @wire(getRecord, { recordId: USER_ID, fields: [PROFILE_NAME_FIELD] })
    wiredUser({ error, data }) {
        if (data) {
            this.userProfileName = data.fields.Profile.displayValue;
            if(this.userProfileName =='Promotion Venue'){
                this.leadSourceValue = 'Promotional Venue';
                this.preferredLanguage = 'English';
            }
        } else if (error) {
            console.error(error);
        }
    }

    get isDefaultRecordType() {
        let allowedProfiles = ['Promotion Venue', 'Telesales Agents'];
        return this.userProfileName && allowedProfiles.includes(this.userProfileName);
    }

    // Wire to detect if we're on a Calling List page
    @wire(getRecord, { recordId: '$recordId', fields: ['Id'] })
    wiredRecord({ error, data }) {
        if (data && data.apiName === 'Calling_List__c') {
            this.isCallingListContext = true;
            console.log('Component is on Calling List page with recordId:', this.recordId);
        } else {
            this.isCallingListContext = false;
        }
    }

    connectedCallback() {
        this.finalCondition = this.buildConditionString(this.filterConditions, this.logic);
        console.log('final logic ==>', this.finalCondition);
        if (this.defaultAgencyId) {
            this.leadObject.Agency__c = this.defaultAgencyId;
            this.selectedAgencyId = this.defaultAgencyId;
            this.leadSourceValue = 'Agents';
            this.showagencyfields = true;
        }
    }
    
    @wire(getPersonLeadRecordTypeId) personRecordTypeId;
    @wire(getBusinessLeadRecordTypeId) businessRecordTypeId;

    @wire(notToTriggerAutoAssignmentRule) notToTriggerAssignmentRule;
    @wire(getLoggedInUsersRoleName) loggedInUsersRoleName({ error, data }) {
        console.log('data ==> ', data);
        console.log('salesPersonWrapper ==> ', JSON.stringify(data));
        this.receptionistData = data;
        this.isReceptionist = (this.receptionistData != null) ? this.receptionistData.isReceptionist : false;
        this.isOtherUser = (this.receptionistData != null) ? this.receptionistData.isOtherUser : false;
        console.log('isReceptionist > ', this.isReceptionist + ' isOtherUser > ', this.isOtherUser);
    }

    isGuestUserProfile = false;
    isTSAorDSProfile = false;
    isPropertyConsultProfile = false;
    isPropertyConsultProfileDirect = false;
    @track picklistOptions = []
    @track rawPicklistOptions = [];
    @wire(getLoggedInUserProfile)
    isGuestUser({ error, data }) {
        console.log('profile ==>', data);
        if (data) {
            if (data.Profile.Name === 'Lead Creation Profile') {
                this.isGuestUserProfile = true;
                this.leadSourceValue = 'Website';
            }else if (data.Profile.Name === 'Telesales Agents')
            {
                this.isTSAorDSProfile = true;
            }
             else if (data.Profile.Name === 'Property Consultant' && data.Catogory__c === 'Direct Sales')
            {
              this.isPropertyConsultProfileDirect = true;
            }
             else if (data.Profile.Name === 'Property Consultant' && data.Catogory__c !== 'Direct Sales') 
            {
               this.isPropertyConsultProfile = true;
            }
    
            this.updatePicklistOptions();
        }
    }
    
    @wire(getObjectInfo, { objectApiName: LEAD_OBJECT })
    leadObjectInfo;
    
    @wire(getPicklistValues, {
        recordTypeId: '$leadObjectInfo.data.defaultRecordTypeId',
        fieldApiName: LEADSOURCE_FIELD
    })
    wiredPicklistValues({ error, data }) {
        if (data) {
            this.rawPicklistOptions = data.values;
            this.updatePicklistOptions();
        } else if (error) {
            console.error('Error loading picklist values', error);
        }
    }
    
    updatePicklistOptions() {
        if (!this.rawPicklistOptions) return;
    
        let options = this.rawPicklistOptions;
    
        if (this.isTSAorDSProfile) {
            options = options.filter(opt => opt.value !== 'Self' && opt.value !== 'Agents' && opt.value !== 'Promotional Venue');
        } 
        else if (this.isPropertyConsultProfileDirect) {
            options = [
                { label: 'Self', value: 'Self' },
                { label: 'Walk in', value: 'Walk in' },
                { label: 'Referral', value: 'Referral' }
            ];
        } 
        else if (this.isPropertyConsultProfile) {
            options = [
                { label: 'Self', value: 'Self' },
                { label: 'Agents', value: 'Agents' }
            ];
        }
    
        this.picklistOptions = options;
    }
    
    @wire(getProfileIdsByNames, { profielConstant: '$profilesVisibility', currentProfileId: '$currentProfileId' })
    wiredResult({ data, error }) {
        if (data) {
            this.showContent = result;
            this.error = undefined;
        } else {
            this.accounts = undefined;
            this.error = error;
        }
    }

    get promotionalRequired() {
        return this.leadSourceValue == 'Promotional Venue';
    }

    get promotionalRequiredShow() {
        return this.userProfileName == 'Promotion Venue';
    }

    get telesalesRequiredShow() {
        return this.userProfileName == 'Telesales Agents';
     }

     get pcRequiredShow() {
        return this.userProfileName == 'Property Consultant';
     }

    buildConditionString(conditions, testlogic) {
        let logic = testlogic;
        let filters = conditions.filter(cond => typeof cond === "object");
        let conditionMap = {};
        filters.forEach(cond => {
            let value = (typeof cond.value === "string") ? `'${cond.value}'` : cond.value;
            conditionMap[cond.identifier] = `${cond.fieldName} ${cond.operator} ${value}`;
        });
        for (let key in conditionMap) {
            logic = logic.replace(key, conditionMap[key])
        }
        return logic;
    }

    handleInputChange(event) {
        const fieldName = event.target.fieldName;
        this[fieldName.toLowerCase()] = event.target.value;
    }
    
    salesPersonChangeHandler(event) {
        this.salesPerson = event.target.value;
    }
    
    updateLeadSource(event) {
        this.showagencyfields = false;
        this.leadSourceValue = event.target.value;
        
        if (event.target.value == 'Referral') {
            this.PlatformSource = 'Referral';
            this.Medium = 'Lead Form';
        } else if (event.target.value == 'Call Center') {
            this.PlatformSource = 'Inbound Calls';
            this.Medium = 'Call';
        } else if (event.target.value == 'Prospect DB') {
            this.PlatformSource = 'Prospect DB';
            this.Medium = 'Call';
        } else if (event.target.value == 'Walk-In') {
            this.PlatformSource = 'Walk-In';
            this.Medium = 'Lead Form';
        } else if (event.target.value == 'Agents') {
            this.PlatformSource = 'Agents';
            this.showagencyfields = true;
        }
        else if (event.target.value == 'Digital') {
            this.isDigitalSelected = true;
        }
        
        if (this.leadSourceValue != '') {
            this.leadObject.LeadSource = this.leadSourceValue;
        }
        if (this.PlatformSource != '') {
            this.leadObject.Platform_Source__c = this.PlatformSource;
        }
        if (this.Medium != '') {
            this.leadObject.Medium__c = this.Medium;
        }
    }

    updateMediumFields(event) {
        if (event.target.value != '') {
            this.leadObject.Medium__c = event.target.value;
        }
    }

    updatePlatformFields(event) {
        if (event.target.value != '') {
            this.leadObject.Platform_Source__c = event.target.value;
        }
    }

    selectedBrokerRecordId;
    selectedProjectRecordId;
    selectedCampaignRecordId;
    selectedUserRecordId;
    isDisabledSubmitHandler = true;
    
    lookupBrokerRecord(event) {
        this.selectedBrokerRecordId = event.detail.selectedRecord ? event.detail.selectedRecord.Id : '';
        this.leadObject.Agency__c = this.selectedBrokerRecordId;
    }

    lookupProjectRecord(event) {
        this.selectedProjectRecordId = event.detail.selectedRecord ? event.detail.selectedRecord.Id : '';
        this.leadObject.Interested_Project__c = this.selectedProjectRecordId;
    }

    lookupCampaignRecord(event) {
        this.selectedCampaignRecordId = event.detail.selectedRecord ? event.detail.selectedRecord.Id : '';
        this.leadObject.Campaign__c = this.selectedCampaignRecordId;
    }

    lookupUserRecord(event) {
        this.selectedUserRecordId = event.detail.selectedRecord ? event.detail.selectedRecord.Id : '';
        if (this.selectedUserRecordId != '') {
            this.leadObject.OwnerId = this.selectedUserRecordId;
            this.salesPerson = this.selectedUserRecordId;
            this.leadObject.Not_to_Trigger_Auto_Assignment_Rule__c = true;
        }
        else {
            this.leadObject.Not_to_Trigger_Auto_Assignment_Rule__c = false;
        }
    }

    handleSubmit(event) {
        this.isLoading = true;
        this.disableSubmit = true;
        event.preventDefault();

        var eventFields = event.detail.fields;
        eventFields["LeadSource"] = this.leadSourceValue;
        
        if (this.CompanyValue) {
            eventFields["Company"] = this.CompanyValue;
        }
        
        if(!this.isDefaultRecordType){
            if (!eventFields['Company']) {
                eventFields["RecordTypeId"] = this.personRecordTypeId.data;
            } else {
                eventFields["RecordTypeId"] = this.businessRecordTypeId.data;
            }
        }

        if(this.userProfileName == 'Promotion Venue'){
            eventFields["Initiated_By_PV__c"] = USER_ID;
        }
        if(this.userProfileName == 'Telesales Agents'){
            eventFields["TeleSales_Lead_Agent__c"] = USER_ID;
        }

        if (this.tlExpiry) {
            eventFields["Trade_License_Expiry_Date__c"] = this.tlExpiry;
        }

        if (this.tlnumber) {
            eventFields["Trade_License_Number__c"] = this.tlnumber;
        }

        eventFields['Not_to_Trigger_Auto_Assignment_Rule__c'] = (this.receptionistData != null && this.isReceptionist && this.salesPerson) ? true : 
            (this.receptionistData != null && this.isReceptionist && !this.salesPerson) ? false : this.notToTriggerAssignmentRule.data;
        
        if (this.receptionistData != null && this.isReceptionist && this.salesPerson) {
            eventFields['OwnerId'] = this.salesPerson;
        } else if (this.receptionistData != null && this.isReceptionist && !this.salesPerson) {
            eventFields['OwnerId'] = this.receptionistData.leadQueueId;
        }

        if (!this.validateRequiredFields()) {
            this.isLoading = false;
            this.disableSubmit = false;
            return;
        }

        if (eventFields["LeadSource"] == 'Agents') {
            let unregisteredAgents = eventFields["Unregistered_Broker_Name__c"];
            let selectedAgency = this.leadObject?.Agency__c;
            if (!unregisteredAgents && !selectedAgency) {
                this.showToast('Error', 'Please select a Broker Name or enter Unregistered Broker Name', 'error');
                this.isLoading = false;
                this.disableSubmit = false;
                return;
            }
        }

        if (eventFields["Company"]) {
            let tlNum = eventFields["Trade_License_Number__c"];
            let tlExp = eventFields["Trade_License_Expiry_Date__c"];
            
            if (!eventFields["Company"].trim()) {
                eventFields["Trade_License_Number__c"] = "";
                eventFields["Trade_License_Expiry_Date__c"] = "";
            }
            
            if (tlNum && this.showTlfields && eventFields["Company"].trim()) {
                const givenDate = new Date(tlExp);
                const today = new Date();
                givenDate.setHours(0, 0, 0, 0);
                today.setHours(0, 0, 0, 0);
                if (givenDate < today) {
                    this.showToast('Error', 'Trade License Expiry Date cannot be in the past', 'error');
                    this.isLoading = false;
                    this.disableSubmit = false;
                    return;
                }
            }
            
            if ((!tlNum || !tlExp) && eventFields["Company"].trim()) {
                this.isLoading = false;
                this.disableSubmit = false;
                return;
            }
        }

        if (eventFields["Email"]) {
            let email = eventFields["Email"];
            const validEmailRegex = /^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}(?:\.[A-Za-z]{2,})*$/;
            if (!validEmailRegex.test(email)) {
                this.showToast('Error', 'Please provide a valid email Id', 'error');
                this.isLoading = false;
                this.disableSubmit = false;
                return;
            }
        }

        const bypassCountries = ['Congo: 242','Ivory Coast','Monaco: 377','Guadeloupe: 590','Martinique: 596','Saint Martin: 590',' French Guiana: 594','Congo: 243'];
        if (eventFields["MobilePhone"]) {
            if (eventFields["MobilePhone"] && !bypassCountries.includes(eventFields["Mobile_Country_Code__c"])) {
                if (eventFields["MobilePhone"].startsWith('0')) {
                    this.showToast('Error', 'Mobile number should not start with 0.', 'error');
                    this.isLoading = false;
                    this.disableSubmit = false;
                    return;
                }
            }
            if (eventFields["MobilePhone"].length < 5 || eventFields["MobilePhone"].length > 15) {
                this.showToast('Error', 'Mobile number must be between 5 and 15 digits.', 'error');
                this.isLoading = false;
                this.disableSubmit = false;
                return;
            }
        }

        this.eventFieldsList = eventFields;
        this.isLoading = false;
        this.proceedToSubmit(event);
    }

    validateRequiredFields() {
        let isValid = true;
        const fields = this.template.querySelectorAll('.rqd');
        fields.forEach(field => {
            if (!field.value) {
                field.setCustomValidity('Complete this field');
                isValid = false;
            } else {
                field.setCustomValidity('');
            }
            field.reportValidity();
        });
        return isValid;
    }

    async proceedToSubmit(event) {
        this.isLoading = true;
        this.eventFieldsList = Object.assign({ "sobjectType": "Lead" }, this.eventFieldsList);
        
        try {
            const result = await insertLeadRecords({ obj: this.eventFieldsList });
            
            if (result) {
                // Update Calling List if on Calling List page
                if (this.isCallingListContext && this.recordId) {
                    try {
                        await updateCallingListWithLead({ 
                            callingListId: this.recordId, 
                            leadId: result 
                        });
                        console.log('Calling List updated successfully');
                    } catch (updateError) {
                        console.log('Error updating Calling List:', updateError);
                        this.showToast('Warning', 'Lead created but failed to link to Calling List', 'warning');
                    }
                }
                
                this.dispatchEvent(new CustomEvent('leadcreated', { detail: { result: result } }));
                await this.handleSuccess('', result);
            }
            this.isLoading = false;
        } catch(error) {
            this.disableSubmit = false;
            event.preventDefault();
            this.error = error;
            
            let errorArr = error.body.message.split(',');
            let errorMessage = errorArr.find(ele => !ele.includes('EXCEPTION')) || 'An error occurred';
            
            this.showToast('Error', errorMessage, 'error');
            this.isLoading = false;
        }
        
        this.isShowModal = false;
    }
    
    cancelLead() {
        this.isShowModal = false;
        this.disableSubmit = false;
    }
    
    async navToRecPage(event) {
        const recid = event.target.getAttribute('data-id');
        
        if (this.isConsoleApp()) {
            await this.navigateToRecordInConsole(recid);
        } else {
            const url = await this[NavigationMixin.GenerateUrl]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: recid,
                    actionName: 'view'
                }
            });
            window.open(window.location.origin + url, '_blank');
        }
    }

    async handleSuccess(event, recId) {
        this.resetForm();

        if (!recId) {
            recId = event;
        }

        this.leadSourceValue = '';
        
        // CHANGED: Customize success message based on context
        let successMessage = 'Lead created successfully!';
        if (this.isCallingListContext) {
            successMessage = 'Lead created successfully and linked to Calling List!';
        }
        
        this.showToast('Success', successMessage, 'success');
        this.isLoading = false;
        
        // CHANGED: Always navigate to the new lead regardless of context
        // Only skip if disableRedirect is true
        if (recId && this.disableRedirect != 'true') {
            if (this.isConsoleApp()) {
                await this.navigateToRecordInConsole(recId);
            } else {
                const baseUrl = window.location.origin;
                const recordViewUrl = `${baseUrl}/lightning/r/Lead/${recId}/view`;
                window.open(recordViewUrl, '_blank');
            }
        }
    }

    isConsoleApp() {
        return (typeof getFocusedTabInfo === 'function') || 
               (window.sforce && window.sforce.console) ||
               window.location.pathname.includes('/one/one.app') ||
               document.querySelector('.workspace-manager-tabs') !== null ||
               document.querySelector('.oneConsole') !== null;
    }

    async navigateToRecordInConsole(recordId) {
        try {
            // Try Workspace API first
            if (typeof getFocusedTabInfo === 'function') {
                try {
                    const focusedTab = await getFocusedTabInfo();
                    await openSubtab(focusedTab.tabId, {
                        pageReference: {
                            type: 'standard__recordPage',
                            attributes: {
                                recordId: recordId,
                                objectApiName: 'Lead',
                                actionName: 'view'
                            }
                        },
                        focus: true
                    });
                    return;
                } catch (e) {
                    console.log('Workspace API failed:', e);
                }
            }
            
            // Fallback to sforce.console API
            if (window.sforce && window.sforce.console) {
                window.sforce.console.openPrimaryTab(
                    null,
                    '/lightning/r/Lead/' + recordId + '/view',
                    true,
                    recordId
                );
                return;
            }
            
            // Final fallback to NavigationMixin
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: recordId,
                    objectApiName: 'Lead',
                    actionName: 'view'
                }
            }, false);
            
        } catch(e) {
            console.log('All navigation methods failed:', e);
            // Last resort - open in new tab
            window.open('/lightning/r/Lead/' + recordId + '/view', '_blank');
        }
    }

    resetForm() {
        const inputFields = this.template.querySelectorAll('lightning-input-field');
        const inputFields2 = this.template.querySelectorAll('lightning-input');
        const cc = this.template.querySelectorAll('c-custom-lookup-l-w-c-component');
        
        cc.forEach(ff => ff.clear());
        inputFields.forEach(field => field.reset());
        inputFields2.forEach(field => field.value = '');
        
        this.disableSubmit = false;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    handleError(event) {
        if (event?.detail?.message?.includes("The requested resource does not exist") || 
            event?.detail?.message?.includes("You do not have the level of access")) {
            event.preventDefault();
            this.showToast('Success', 'Lead created successfully!', 'success');
            this.leadSourceValue = '';
            this.resetForm();
            this.singleClick = false;
            this.isLoading = false;
        } else {
            this.showToast('Error', 'Failed to save the record. ' + (event?.detail?.detail || ''), 'error');
            this.hasError = true;
            this.isLoading = false;
        }
    }

    handleKeyPress(event) {
        if (event.keyCode === 13) {
            event.preventDefault();
        }
        let fieldName = event.currentTarget.dataset.id;
        if (fieldName == 'mobilephone') {
            const charCode = event.which ? event.which : event.keyCode;
            if (charCode > 31 && (charCode < 48 || charCode > 57)) {
                event.preventDefault();
            }
        }
    }
    
    @track leadObject = { 'sobjectType': 'Lead' };
    @track CompanyValue;
    
    getLeadDetailChange(event) {
        let fieldName = event.currentTarget.dataset.id;
        if (fieldName == 'firstName') this.leadObject.FirstName = event.target.value;
        if (fieldName == 'lastName') this.leadObject.LastName = event.target.value;
        if (fieldName == 'middleName') this.leadObject.MiddleName = event.target.value;
        if (fieldName == 'mobileCountryCode') this.leadObject.Mobile_Country_Code__c = event.target.value;
        if (fieldName == 'mobilephone') this.leadObject.MobilePhone = event.target.value;
        if (fieldName == 'leadEmail') this.leadObject.Email = event.target.value;
        if (fieldName == 'leadPropertyType') this.leadObject.Interested_Property_Type__c = event.target.value;
        if (fieldName == 'leadResidence') this.leadObject.Country_of_Residence__c = event.target.value;
        if (fieldName == 'leadUnregisteredBrokerName') this.leadObject.Unregistered_Broker_Name__c = event.target.value;
        if (fieldName == 'pvComments') this.leadObject.PV_Comments__c = event.target.value;
        if (fieldName == 'tcComments') this.leadObject.TeleSales_Agent_Comments__c = event.target.value;
        if (fieldName == 'pcComments') this.leadObject.PC_Comments__c = event.target.value;
        if (fieldName == 'leadPreferredLanguage') this.leadObject.Preferred_Language__c = event.target.value;

        if (fieldName == 'campaignId') {
            this.leadObject.Campaign__c = event.target.value;
            this.selectedCampaignRecordId = event.target.value;
        }
        
        if (fieldName == "agencyId") {
            this.leadObject.Agency__c = event.target.value;
            this.selectedAgencyId = event.target.value;
        }

        if (fieldName == 'leadCompany') {
            this.CompanyValue = event.target.value;
            this.leadObject.Company = event.target.value.trim();
            this.showTlfields = !!this.leadObject.Company;
        }
        
        if (fieldName == "TradeLicNumber") {
            this.leadObject.Trade_License_Number__c = event.target.value.trim();
        }
        
        if (fieldName == "TradeLicExpiry") {
            this.leadObject.Trade_License_Expiry_Date__c = event.target.value;
        }
        
        if (this.leadSourceValue) {
            this.leadObject.LeadSource = this.leadSourceValue;
        }
    }

    lightningAlert(msg, theme, label) {
        LightningAlert.open({ message: msg, theme: theme, label: label });
    }

    isDigitalSelected = false;
    
    createLeadFunct(event) {
        this.disableSubmit = true;
        this.isLoading = true;
        var isVal = true;
        this.template.querySelectorAll('lightning-input-field').forEach(element => {
            isVal = isVal && element.reportValidity();
        });

        console.log('trade before')
        console.log('trade before => ' + this.leadObject.Company + '  = > ' + this.leadObject.Trade_License_Expiry_Date__c + '  =>  ' + this.leadObject.Trade_License_Number__c)
        if (this.leadObject.Company == undefined || this.leadObject.Company.trim() == '' || this.leadObject.Company == null) {
            console.log('trade if')
            this.leadObject.RecordTypeId = this.personRecordTypeId.data;
        } else {
            this.leadObject.RecordTypeId = this.businessRecordTypeId.data;
            console.log('trade else')
            if (this.leadObject.Trade_License_Expiry_Date__c == undefined || this.leadObject.Trade_License_Expiry_Date__c.trim() == '' || this.leadObject.Trade_License_Expiry_Date__c == null) {
                console.log('trade exp date')
                this.lightningAlert('Please Select Trade License Expiry Date', 'error', 'Error!');
                this.isLoading = false;
                return;
            }
            else if (this.leadObject.Trade_License_Number__c == undefined || this.leadObject.Trade_License_Number__c.trim() == '' || this.leadObject.Trade_License_Number__c == null) {
                console.log('trade license')
                this.lightningAlert('Please Enter Trade License Number', 'error', 'Error!');
                this.isLoading = false;
                return;
            }
        }
        console.log('this.leadObject....' + this.leadObject.Trade_License_Expiry_Date__c);
        const givenDate = new Date(this.leadObject.Trade_License_Expiry_Date__c);
        const today = new Date();
        givenDate.setHours(0, 0, 0, 0);
        today.setHours(0, 0, 0, 0);
        console.log('givenDate...' + givenDate);
        console.log('today...' + today);
        if (givenDate < today) {
            this.lightningAlert('Trade License Expiry Date cannot be in the past', 'error', 'Error!');
            this.isLoading = false;
            return;
        }
        let email = this.leadObject.Email;
        const validEmailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,6}$/;
        const invalidComAfterSpecificDomainRegex = /@([a-zA-Z0-9.-]+)\.com(?!$)/;
        const multipleComRegex = /\.com.*\.com/;
        if (validEmailRegex.test(email)) {
            if (invalidComAfterSpecificDomainRegex.test(email) || multipleComRegex.test(email)) {
                console.log('Invalid: Extra characters found after ".com" for specific domain or multiple ".com" found');
                this.lightningAlert('Invalid: Extra characters found after ".com" for specific domain or multiple ".com" found', 'error', 'Error!');
                this.isLoading = false;
                return;
            } else {
                console.log('Valid email');
            }
        } else {
            console.log('Invalid: Email format is incorrect');
            this.lightningAlert('Please provide a valid email Id', 'error', 'Error!');
            this.isLoading = false;
            return;
        }

        console.log('unitData 11: ', this.storedDate);
        if (isVal) {
            insertLeadRecordsForGuestUser({ obj: this.leadObject, salesPerson: this.salesPerson })
                .then(result => {
                    if (result == 'success') {
                        console.log('result ', result);
                        LightningAlert.open({
                            message: 'Lead created successfully',
                            theme: 'success',
                            label: 'Success!',
                        });
                        this.resetForm();
                        this.singleClick = false
                    }
                    this.isLoading = false;
                })
                .catch(error => {
                    this.disableSubmit = false;
                    event.preventDefault();
                    this.error = error;
                    console.log('error >' + JSON.stringify(error));
                    console.log('error >' + error.body.message);
                    let errorArr = error.body.message
                    console.log('Error Message ', errorArr)
                    errorArr = errorArr.split(',')
                    let errorMessage = errorArr

                    console.log(' Error Message>>> ', errorArr)
                    errorMessage.forEach(ele => {
                        if (!ele.includes('EXCEPTION')) {
                            console.log(ele)
                            this.catchError = ele
                            console.log('catchError', this.catchError)
                            return;
                        }
                    })
                    LightningAlert.open({
                        message: this.catchError,
                        theme: 'error',
                        label: 'Error!',
                    });
                    this.isLoading = false;
                })
        } else {
            this.isLoading = false;
        }
    }
}