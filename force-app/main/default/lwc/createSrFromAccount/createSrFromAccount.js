import { LightningElement, track, api, wire } from 'lwc';
import profileImage from "@salesforce/resourceUrl/ProfilePicture";

//By Amay
import getInitialDetails from '@salesforce/apex/CustomerDetailsSrController.getInitialDetails';
import getCustomerUnitDetails from '@salesforce/apex/CustomerDetailsSrController.getCustomerUnitDetails';
import getdoclist from '@salesforce/apex/CustomerDetailsSrController.getdoclist';
import getDraftCaseDetails from '@salesforce/apex/CustomerDetailsSrController.getDraftCaseDetails';
import checkForActiveCasesWithoutCU from '@salesforce/apex/CustomerDetailsSrController.checkForActiveCases';
import checkForActiveCasesWithCU from '@salesforce/apex/CustomerDetailsSrController.checkForActiveCasesWithCU';
import getProfileName from '@salesforce/apex/CustomerDetailsSrController.getProfileName';
import getAOPTDraftInitialData from '@salesforce/apex/CustomerDetailsSrController.getAOPTDraftInitialData';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getPaidPercentageThreshold from '@salesforce/apex/CustomerDetailsSrController.getPaidPercentageThreshold';
import getPaidPercentageForAssignment from '@salesforce/apex/CustomerDetailsSrController.getPaidPercentageForAssignment';
import { CurrentPageReference } from 'lightning/navigation';

export default class CreateSrFromAccount extends LightningElement {
    skipRecTypes = ['Handover', 'Termination', 'Early Handover','Payment Extension'];
    @track showEarlySettlementDiscount = false;
    @track userProfileImage;
    @api recordId;
    @api caseId;
    @track draftedCase = {};
    @track selectedRecId;
    @track showForm = false;

    @track accountData = [];
    @track recordTypeOptions = [];
    @track projectOptions = [];
    @track customerUnitOptions = [];
    @track paymentPlans = [];
    @track showUnitDetails = false;
    @track showPaymentPlanDetails;
    @track paymentLineItems = [];
    @track lineItemsToInsert = [];
    @track paymentPlansToInsert = [];

    unitStatus = 'SPA Executed';
    @track showSpinner = false;
    @track disableUnits = true;
    @track showAmendPaymentPlan = false;
    @track showEdit = false;
    accountNumber;
    accountName;
    nationality;
    passportNumber;
    country;
    email;
    mobile;
    @track projectNews = false;

    // By Amay
    @track accountDetails = {};
    @track srsValueset;
    selectedSRS;
    @track disableSRRequest = false;
    @track disableCU = false;

    @track customerUnitValueSet;
    selectedCustomerUnit;

    buyerPrimaryData = {}; // to save buyer data from primary form

    @track buyerTypeValueSet;
    selectedBuyerType;

    @track buyerCountryValueSet;
    selectedBuyerCountry;

    @track buyerNationalityValueSet;
    selectedBuyerNationality;

    @track canProceed = true;

    @track cuDetails = { 'Project__r': {}, 'Sales_Booking__r': {}, 'Inventory__r': {}, 'Building__r': {}, 'Payment_Plan__c': {} };
    @track documentlistForRecordtype = [];
    showComplaint = false;
    showCUComplaint = false;
    showRequest; //Venkatesh
    showLayoutAmendment = false;
    showPOPSR = false;
    showRefund = false;
    showPaymentExtenstion = false;
    @track isCustomerPOA = false;
    @track showUnitHandover = false;
    showRepurchaseOfNewUnit = false;
    showGoldenVisa = false;
    showAmendingLayout = false;
    showLitigation = false;
    showPenaltyWaiver = false;
    showFundTransfer = false;
    showPDCUpdate = false;
    @track recordsNotFound;
    @track showQuery = false; //query case records- amar mishra

    pageRef = null;
    pageParams = {};

    @wire(CurrentPageReference)
    setCurrentPageReference(pageRef) {
        this.pageRef = pageRef;
        if (pageRef) {
            this.pageParams = pageRef.attributes.params || {};
        }
    }

    get allParams() {
        return Object.entries(this.pageParams).map(([key, value]) => `${key}: ${value}`).join(', ');
    }

    get showAssignmentJourney() {
        return this.selectedSRS == 'Assignment(Resale)';
    }

    get isQueryType() {
        return this.selectedSRS === 'Query';
    }

    get isEarlySettlementDiscountType(){
        return this.selectedSRS === 'Early Settlement Discount';
    }

    handleCompLoading(event) {
        this.showSpinner = event.detail.isLoading;
    }

    @track paidPercentageCheck;
    @track projectPropertyStatus;

    @wire(getPaidPercentageForAssignment, { projectPropertyStatus: '$projectPropertyStatus' })
    wiredLabel({ error, data }) {
        if (error) {
            console.error('Error fetching paid percentage threshold:', error);
        } else if (data) {
            this.paidPercentageCheck = data;
        }
    }

    get showDeleteJointBuyerJourney() {
        return this.selectedSRS == 'Deletion of Joint Buyer';
    }

    get showAdditionOfJointBuyer() {
        return this.selectedSRS == 'Addition of Joint Buyer';
    }

    get showAOPTJourney() {
        return this.selectedSRS == 'Amendment of Payment Term';
    }

    get showCOCD() {
        return this.selectedSRS == 'COCD' || this.selectedSRS == 'Change Of Contact Details';
    }

    get showEoiRefund() {
        return this.selectedSRS == 'EOI Refund';
    }

    async connectedCallback() {
        this.userProfileImage = profileImage;
        
        const param = 'strRecordId';
        this.recordId = this.getUrlParamValue(window.location.href, param);
        
        this.profileName = await getProfileName();

        if (this.recordId != null) {
            await this.loadInitialDetails();
        }

        this.caseId = this.getUrlParamValue(window.location.href, 'caseRecordId');
        const requestType = this.getUrlParamValue(window.location.href, 'requestType');
        
        if (this.caseId != null && requestType == 'Assignment(Resale)') { //Venkatesh
            this.loadInitialDetailsForDraft();
        }
        if (this.caseId != null && requestType == 'Amendment of Payment Term') {
            this.loadAOPTInitialDetailsForDraft();
        }
        if (this.caseId != null && (requestType == 'COCD' || requestType == 'Change Of Contact Details')) {
            //  this.loadInitialDetailsForDraft();
        }
        if (this.caseId != null && requestType == 'Addition of Joint Buyer') {
            this.loadInitialDetailsForDraft();
        }
        if(requestType == 'Early Settlement Discount'){
            this.selectedSRS = requestType;
            this.showEarlySettlementDiscount = true;
            this.getRequestTypeDoclist('Early Settlement Discount');
            this.loadCustomerUnitsForRequestType('Early Settlement Discount')
                .catch(error => {
                    console.error('Error loading customer units in connectedCallback:', error);
            });
        }
    }

    async loadAOPTInitialDetailsForDraft() {
        try {
            let cse = await getAOPTDraftInitialData({ 'caseId': this.caseId });
            this.recordId = cse.AccountId;
            this.selectedSRS = cse.RecordType.Name;
            await this.loadInitialDetails();
        } catch (error) {
            this.showToast('Error', 'Failed to load draft details: ' + error.message, 'error');
        }
    }

    getUrlParamValue(url, key) {
        return new URL(url).searchParams.get(key);
    }

    async loadInitialDetailsForDraft() {
        try {
            this.showSpinner = true;
            this.disableSRRequest = true;
            this.disableCU = true;

            let cse = await getDraftCaseDetails({ 'cseId': this.caseId });
            this.draftedCase = cse;
            this.selectedCustomerUnit = cse.Existing_Customer_Unit__c;
            this.selectedSRS = cse.RecordType.Name;
            this.recordId = cse.Existing_Customer_Unit__r.Account__c;
            this.srsValueset = cse.Status;
            
            await this.loadInitialDetails();
            this.getSelectedCustomerUnitDetailsForAssignment();
        } catch (error) {
            this.showToast('Error', 'Failed to load draft details: ' + error.message, 'error');
        } finally {
            this.showSpinner = false;
        }
    }

    get showCuDetails() {
        return this.selectedCustomerUnit != null && this.selectedCustomerUnit !== '';
    }

    handleCustomerPOAChange(event) {
        this.isCustomerPOA = event.detail.checked;
    }

    async loadInitialDetails() {
        try {
            this.showSpinner = true;
            
            // Reset customer unit value set for Assignment
            if (this.selectedSRS == 'Assignment(Resale)') {
                this.customerUnitValueSet = [];
            }
            
            const data = await getInitialDetails({
                'recId': this.recordId,
                'requestType': this.selectedSRS
            });
            console.log('data ==>', data);
            if (data) {
                this.accountDetails = data.account;
                
                // Process record types
                let tempSrsValues = [];
                data.lstRecordType.forEach((rec) => {
                    if (rec.Name == this.selectedSRS) {
                        this.selectedRecId = rec.Id;
                    }
                    
                    if (!this.skipRecTypes.includes(rec.Name)) {
                        tempSrsValues.push({label: rec.Name,value: rec.Name});

                        /*if (this.profileName == 'System Administrator') {
                            tempSrsValues.push({
                            label: rec.Name,
                            value: rec.Name
                        });
                        } else if(this.profileName != 'System Administrator' && rec.Name != 'Assignment(Resale)'){ //venkatesh
                            tempSrsValues.push({
                                label: rec.Name,
                                value: rec.Name
                            });
                        }*/
                    }
                });
                
                // Add Query if it doesn't exist
                let queryExists = tempSrsValues.some(item => item.value === 'Query');
                if (!queryExists) {
                    tempSrsValues.push({
                        label: 'Query',
                        value: 'Query'
                    });
                }
                
                this.srsValueset = tempSrsValues;
                
                // Process customer units
                if (data.lstCustomerUnit && data.lstCustomerUnit.length > 0) {
                    this.customerUnitValueSet = [{ label: '--None--', value: '' }];
                    data.lstCustomerUnit.forEach((rec) => {
                        this.customerUnitValueSet.push({
                            label: rec.Name,
                            value: rec.Id
                        });
                    });
                    this.recordsNotFound = false;
                } else {
                    // Special handling for Deletion of Joint Buyer
                    if (this.selectedSRS == 'Deletion Of Joint Buyer') {
                        this.customerUnitValueSet = [];
                    }
                    
                    // Set recordsNotFound flag for Assignment
                    if (this.selectedSRS == 'Assignment(Resale)' && 
                        (!this.customerUnitValueSet || this.customerUnitValueSet.length === 0)) {
                        this.recordsNotFound = true;
                    }
                }
            }
        } catch (error) {
            console.error('Error loading initial details:', error);
            this.showToast('Error', 'Failed to load initial details: ' + error.message, 'error');
        } finally {
            this.showSpinner = false;
        }
    }

    showToast(title, msg, variant) {
        const evt = new ShowToastEvent({
            'title': title,
            'message': msg,
            'variant': variant
        });
        this.dispatchEvent(evt);
    }

    async srsRequestChanged(event) {
        try {
            this.showSpinner = true;
            
            // Reset state
            this.selectedCustomerUnit = '';
            this.selectedSRS = event.detail.value;
            this.resetAllFlags();
            
            // For Query type, explicitly reset customer units and set recordsNotFound
            if (this.selectedSRS === 'Query') {
                // Load customer units based on selected request type
                await this.loadInitialDetails();
                
                //this.customerUnitValueSet = [];
                //this.recordsNotFound = true;
                this.showComplaint = true;
                this.getRequestTypeDoclist(this.selectedSRS);
            } else {
                // Load customer units based on selected request type
                await this.loadInitialDetails();
                
                // Handle specific request types
                if (this.selectedSRS == 'Complaint' || this.selectedSRS == 'Request') {
                    this.showComplaint = true;
                    this.getRequestTypeDoclist(this.selectedSRS);
                    
                    if (!this.customerUnitValueSet || this.customerUnitValueSet.length === 0) {
                        this.recordsNotFound = true;
                    }
                } else if (this.selectedSRS == 'COCD' || this.selectedSRS == 'Change Of Contact Details') {
                await this.checkForActiveCases();
            } else if (this.selectedSRS == 'Golden Visa') {
                this.showGoldenVisa = true;
                this.getRequestTypeDoclist('Golden Visa');
            } else if (this.selectedSRS == 'Delay in Unit Handover') {
                this.showUnitHandover = true;
                if (!this.customerUnitValueSet || this.customerUnitValueSet.length === 0) {
                    this.recordsNotFound = true;
                }
                this.getRequestTypeDoclist('Delay in Unit Handover');
            } else if (['Project News and Updates', 'Oqood copy', 'Unit Layout', 
                        'Copy of SPA', 'Executed SPA', 'Lost SPA'].includes(this.selectedSRS)) {
                this.projectNews = true;
                if (!this.customerUnitValueSet || this.customerUnitValueSet.length === 0) {
                    this.recordsNotFound = true;
                }
            } else if (this.selectedSRS == 'Layout Amendment') {
                this.showLayoutAmendment = true;
            } else if (this.selectedSRS == 'Early Settlement Discount') {
                this.showEarlySettlementDiscount = true;
                this.getRequestTypeDoclist('Early Settlement Discount');
                await this.loadCustomerUnitsForRequestType('Early Settlement Discount');
            } else if (this.selectedSRS == 'POP') {
                this.showPOPSR = true;
            } else if (this.selectedSRS == 'Refund') {
                this.showRefund = true;
            } else if (this.selectedSRS == 'Payment Extension') {
                this.showPaymentExtenstion = true;
            } else if (this.selectedSRS == 'Repurchase of new unit') {
                this.showRepurchaseOfNewUnit = true;
                this.getRequestTypeDoclist('Repurchase of new unit');
            } else if (this.selectedSRS == 'Upgrade/Downgrade') {
                this.showUpgradeDowngrade = true;
            } else if (this.selectedSRS == 'Merge Unit') {
                this.showMergeUnit = true;
            } else if (this.selectedSRS == 'Amending Layout') {
                this.showAmendingLayout = true;
            } else if (this.selectedSRS == 'Litigation') {
                this.showLitigation = true;
            } else if (this.selectedSRS == 'Rebate') {
                this.showRebate = true;
            } else if (this.selectedSRS == 'Penalty Waiver') {
                this.showPenaltyWaiver = true;
            } else if (this.selectedSRS == 'Fund Transfer') {
                this.showFundTransfer = true;
            } else if (this.selectedSRS == 'PDC Update') {
                this.showPDCUpdate = true;
            }
            // No need for additional loadInitialDetails calls for these types
            // as we already called it at the beginning
            }
        } catch (error) {
            console.error('Error in srsRequestChanged:', error);
            this.showToast('Error', 'Failed to process request type change: ' + error.message, 'error');
        } finally {
            this.showSpinner = false;
        }
    }

    resetAllFlags() {
        this.showComplaint = false;
        this.showGoldenVisa = false;
        this.projectNews = false;
        this.showUnitHandover = false;
        this.recordsNotFound = false;
        this.showPOPSR = false;
        this.showLayoutAmendment = false;
        this.showRefund = false;
        this.showPaymentExtenstion = false;
        this.showRepurchaseOfNewUnit = false;
        this.canProceed = true;
        this.showUpgradeDowngrade = false;
        this.showMergeUnit = false;
        this.showRebate = false;
        this.showAmendingLayout = false;
        this.showLitigation = false;
        this.showPenaltyWaiver = false;
        this.showFundTransfer = false;
        this.showPDCUpdate = false;
        this.showQuery = false;
        this.showEarlySettlementDiscount = false;
        this.pauseErrorMsg = true;
    }

    async checkForActiveCases() {
        try {
            const result = await checkForActiveCasesWithoutCU({ 
                accountId: this.recordId, 
                customerUnitId: this.selectedCustomerUnit,
                srType: this.selectedSRS 
            });
            
            if (result === true) {
                this.showToast(
                    'Error',
                    'An active case (SR) has been detected on this account. Please close the existing SR before proceeding.',
                    'error'
                );
                this.showForm = false;
            } else {
                this.showForm = true;
            }
        } catch (error) {
            console.error('Error checking for active cases:', error);
            this.showToast('Error', 'Failed to check for active cases: ' + error.message, 'error');
        }
    }

    async loadCustomerUnitsForRequestType(requestType) {
        try {
            this.showSpinner = true;
            const data = await getInitialDetails({
                'recId': this.recordId,
                'requestType': requestType
            });
            
            if (data && data.lstCustomerUnit && data.lstCustomerUnit.length > 0) {
                this.customerUnitValueSet = [{ label: '--None--', value: '' }];
                data.lstCustomerUnit.forEach((rec) => {
                    this.customerUnitValueSet.push({ label: rec.Name, value: rec.Id });
                });
                this.recordsNotFound = false;
            } else {
                this.recordsNotFound = true;
                this.customerUnitValueSet = [];
            }
        } catch (error) {
            console.error(`Error loading customer units for ${requestType}:`, error);
            this.recordsNotFound = true;
            this.showToast('Error', `Failed to load customer units for ${requestType}.`, 'error');
            throw error; // Re-throw to allow caller to handle
        } finally {
            this.showSpinner = false;
        }
    }

    async handleCustomerUnitChange(event) {
        try {
            this.selectedCustomerUnit = event.detail.value;
            this.canProceed = true;
            
            if (!this.selectedCustomerUnit) {
                this.showForm = false;
                return;
            }
            
            this.showCUComplaint = true;
            
            if (this.selectedSRS === 'Complaint' || this.selectedSRS === 'Early Settlement Discount') {
                // Check for active cases with customer unit for Complaint
                const result = await checkForActiveCasesWithCU({ 
                    accountId: this.recordId, 
                    customerUnitId: this.selectedCustomerUnit, 
                    srType: this.selectedSRS
                });
                
                if (result === true) {
                    this.showToast(
                        'Error',
                        'An active complaint case has been detected. Please close the existing complaint before proceeding.',
                        'error'
                    );
                    this.showForm = false;
                } else {
                    this.showForm = true;
                    this.getSelectedCustomerUnitDetailsForOthers();
                }
            } else {
                // Check for active cases without customer unit for other types
                const result = await checkForActiveCasesWithoutCU({ 
                    accountId: this.recordId, 
                    srType: this.selectedSRS
                });
                
                if (result === true) {
                    this.showToast(
                        'Error',
                        'An active case has been detected on this account. Please close the existing case before proceeding.',
                        'error'
                    );
                    this.showForm = false;
                } else {
                    this.showForm = true;
                    if (this.selectedSRS === 'Assignment(Resale)' || this.selectedSRS === 'Addition of Joint Buyer') {
                        this.getSelectedCustomerUnitDetailsForAssignment();
                    } else {
                        this.getSelectedCustomerUnitDetailsForOthers();
                    }
                }
            }
        } catch (error) {
            console.error('Error in handleCustomerUnitChange:', error);
            this.showToast('Error', 'Failed to process customer unit change: ' + error.message, 'error');
        }
    }
    loadCustomerUnitsForEarlySettlement() {
        return new Promise((resolve, reject) => {
            this.showSpinner = true;
            getInitialDetails({
                'recId': this.recordId,
                'requestType': 'Early Settlement Discount'
            })
            .then((data) => {
                if (data && data.lstCustomerUnit && data.lstCustomerUnit.length > 0) {
                    this.customerUnitValueSet = [{ label: '--None--', value: '' }];
                    data.lstCustomerUnit.forEach((rec) => {
                        this.customerUnitValueSet.push({ label: rec.Name, value: rec.Id });
                    });
                    this.recordsNotFound = false;
                    console.log('Customer units loaded successfully:', this.customerUnitValueSet.length);
                } else {
                    console.log('No customer units found');
                    this.recordsNotFound = true;
                    this.customerUnitValueSet = [];
                }
                resolve();
            })
            .catch((error) => {
                console.error('Error in loadCustomerUnitsForEarlySettlement:', error);
                this.recordsNotFound = true;
                reject(error);
            })
            .finally(() => {
                this.showSpinner = false;
            });
        });
    }
    async getSelectedCustomerUnitDetailsForAssignment() {
        try {
            const data = await getCustomerUnitDetails({
                'recId': this.selectedCustomerUnit,
                'requestType': this.selectedSRS
            });
            
            this.recordsNotFound = false;
            this.cuDetails = JSON.parse(JSON.stringify(data.cu));
            this.projectPropertyStatus = data.cu.Project__r.Property_Status__c;
            
            // Set payment plan
            this.cuDetails['Payment_Plan__c'] = data.pp;
            
            // Handle null/undefined properties
            if (!data.cu.Inventory__c) this.cuDetails['Inventory__r'] = {};
            if (!data.cu.Project__c) this.cuDetails['Project__r'] = {};
            if (!data.cu.Building__c) this.cuDetails['Building__r'] = {};
            if (!data.cu.Sales_Booking__c) this.cuDetails['Sales_Booking__r'] = {};
            
            // Check if user can proceed
            if (this.profileName == 'System Administrator') {
                this.canProceed = true;
            } else {
                if (data.cu.Dispute__c) {
                    this.canProceed = false;
                } else {
                    this.canProceed = true;
                }
            }
            
            this.documentlistForRecordtype = data.docList;
        } catch (error) {
            console.error('Error in getSelectedCustomerUnitDetailsForAssignment:', error);
            this.showToast('Error', 'Failed to get customer unit details: ' + error.message, 'error');
        }
    }

    async getSelectedCustomerUnitDetailsForOthers() {
        try {
            const data = await getCustomerUnitDetails({
                'recId': this.selectedCustomerUnit,
                'requestType': this.selectedSRS
            });
            
            this.cuDetails = JSON.parse(JSON.stringify(data.cu));
            
            // Only set document list if not Query type
            if (this.selectedSRS !== 'Query') {
                this.documentlistForRecordtype = data.docList;
            }
        } catch (error) {
            console.error('Error in getSelectedCustomerUnitDetailsForOthers:', error);
            this.showToast('Error', 'Failed to get customer unit details: ' + error.message, 'error');
        }
    }

    get showNoCUMsg() {
        console.log('this.selectedSRS = ', this.selectedSRS);
        console.log('this.customerUnitValueSet = ', this.customerUnitValueSet);

        if ((this.selectedSRS != null && this.selectedSRS != undefined) && 
            (this.customerUnitValueSet == null || this.customerUnitValueSet == undefined || 
             this.customerUnitValueSet.length == 0)) {
            this.recordsNotFound = true;
            return true;
        }
        return false;
    }

    getRequestTypeDoclist(requestType) {
        // Use Complaint document type for Query
        const typeToUse = (requestType === 'Query') ? 'Complaint' : requestType;
        
        getdoclist({ 'requestType': typeToUse }).then((data) => {
                this.documentlistForRecordtype = data;
                console.log('documentlistForRecordtype data ', JSON.stringify(this.documentlistForRecordtype));
            }).catch((error) => {
                console.log('Error ', error);
                this.showToast('Error', 'Failed to load document list.', 'error');
            });
    }

    resetRequestType(event) {
        if (event.detail == true) {
            this.selectedSRS = '';
            this.resetAllFlags();
        }
    }
}