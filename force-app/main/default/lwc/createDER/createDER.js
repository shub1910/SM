import { api, LightningElement, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import MOBILE_NUMBER_FIELD from '@salesforce/schema/Account.Mobile_Number__c';
import EMAIL_ADDRESS_FIELD from '@salesforce/schema/Account.Email_Address__c';
import getInitValues from '@salesforce/apex/CreateDERController.getInitValues';
import getDiscountOptions from '@salesforce/apex/CreateDERController.getDiscountOptions';
import processSubmit from '@salesforce/apex/CreateDERController.processSubmit';
import getUploadedFilesSize from '@salesforce/apex/DocumentListUploadFileController.getUploadedFilesSize';
import getOriginalPaymentPlan from '@salesforce/apex/CreateDERController.getOriginalPaymentPlan';
import getPaymentMilestones from '@salesforce/apex/CreateDERController.getPaymentMilestones';
import getAgencyDetails from '@salesforce/apex/CreateDERController.getAgencyDetails';
import createFGRRecs from '@salesforce/apex/InventoryBookingControllerBulk.createFGRRecs';
import fetchMetadataForDocument from '@salesforce/apex/InventoryBookingControllerBulk.fetchMetadataForDocument';
import getBanks from '@salesforce/apex/InventoryBookingControllerBulk.getBanks';
import ACCOUNT_CURRENCY_FIELD from '@salesforce/schema/Fixed_Guaranteed_Returns__c.Account_Currency_Type__c';
import FGR_OBJECT from '@salesforce/schema/Fixed_Guaranteed_Returns__c';
import { getObjectInfo, getPicklistValues } from "lightning/uiObjectInfoApi";
import StartDate from '@salesforce/schema/Contract.StartDate';
import getDefaultProject from "@salesforce/apex/Constants.getFPDefaultForProject";
const FILE_SIZE_LIMIT = 6; // MB
import { reduceErrors } from 'c/ldsUtils';
import uploadDocument from '@salesforce/apex/UploadFileController.uploadDocument';
import deleteDocsOnServer from '@salesforce/apex/ContentManagerController.deleteContentDocList';
//Label Imports
import DER_AccMobileValidation from '@salesforce/label/c.DER_AccMobileValidation';  //K1
import userId from '@salesforce/user/Id'
import getSalesManagerDetails from '@salesforce/apex/InventoryBookingControllerBulk.getSalesManagerDetails';

export default class CreateDER extends NavigationMixin(LightningElement) {
    label={                          //K1
        DER_AccMobileValidation   
    }                                //K1
    
    @track furnitureMapObj = {};
    @track makeFPReadOnly = false;
    @track defaultProject = '';

    // Public properties
    @api units;
    @api paymentplan;
    @api projectid;
    @api buildingid;
    //changes for Create furniture package payment plan module
    @track showFurniturePaymentPlanButton = false;

    // Tracked properties for UI state
    @track unitsCopy;
    @track isLoading = false;
    @track showPageOne = true;
    @track showPageTwo = false;
    @track showNextButton = true;
    @track showSubmitButton = false;
    @track showSummary = false;
    @track paymentplanoptions = [];
    @track discountOptions = [];
    @track furniturePackageOptions = [];
    @track fileData = { hasFile: false, files: [] };
    @track der_data = {};
    @track leadCreationResult;
    @track selectedPaymentPlanName = '';
    @track selectedAgencyName = '';

    // Payment Plan Properties
    @track showPaymentPlanModal = false;
    @track currentPaymentPlan = [];
    @track totalPercentage = 0;
    @track isPercentageError = false;
    @track isPaymentPlanModified = false;

    // Add these properties to your class
    @track accountId;
    @track accountMobileNumber;
    @track accountEmailAddress;
    milestoneMonthsMap = {};
    milestoneDueTypeMap = {};

    //Added by Adarsh | For only showing Qualified Leads
    leadLookupFilter = ' RecordType.DeveloperName IN (\'Person_Lead\',\'Business_Lead\') AND Status = \'Qualified\' ';

    // Constants and Options
    @track CONSTANTS = {
        TRUE: true,
        FALSE: false
    };

    @track furniturePackageAvailOptions = [
        { label: 'Yes', value: 'Yes' },
        { label: 'No', value: 'No' }
    ];

    @track DualValueOptions = [
        { label: 'Yes', value: 'Yes' },
        { label: 'No', value: 'No' }
    ];

    @track dueTypeOptions = [
        { label: 'Date Based', value: 'Date Based' },
        { label: 'Construction Based', value: 'Construction Based' }
    ];

    @track milestonesByType = {
        'Date Based': [],
        'Construction Based': []
    };

    //adarsh
    @track furnitureMilestonesByType = {
        'Date Based': [],
        'Construction Based': []
    };

    @track FPDiscountPercentList = [
        { label: '0', value: '0' },
        { label: '25', value: '25' },
        { label: '50', value: '50' },
        { label: '75', value: '75' },
        { label: '100', value: '100' },
        { label: 'Custom', value: 'Custom' }
    ];

    @track DualValueData = {
        isPaymentPlanChanged: 'No',
        isPaymentPlanChangedbool: false,
        isDiscountApply: 'No',
        isDiscountApplybool: false,
        isTokenChanged: 'No',
        isTokenChangedbool: false,
        isAgencyExist: 'No',
        isAgencyExistbool: false,
        isUseExistingLead: 'Yes',
        isUseExistingLeadbool: true,
        isUseExistingCustomer: 'Yes',
        isUseExistingCustomerbool: true,
        isPOPApplied: 'No',
        isPOPAppliedbool: false,
        isAgentCommission: 'No',
        isAgentCommissionbool: false,
        isCommissionGivenAsDiscount: 'No',
        isCommissionGivenAsDiscountbool: false
    };

    @track modeOfPaymentOptions = [];

    @track additionalFileData = { hasFile: false, files: [] };

    //track properties for furniture pack payment plan creation
    @track showFurniturePaymentPlanButton = false;
    @track showFurniturePaymentPlanModal = false;
    @track furnitureDownPaymentPercentage = 100;
    @track furnitureInstallmentCount = 0;
    @track furnitureInstallmentMonths = 1;
    @track selectedFurnitureUnits = [];
    @track totalFurnitureAmount = 0;
    @track furniturePaymentPlanOptions = [];
    @track selectedFurniturePaymentPlan = '';
    // Counter for generating unique IDs
    uniqueIdCounter = 0;

    @track FGRLabels = {
        accountHolderName: 'Account Holder Name',
        bankName: 'Bank Name',
        iban: 'IBAN',
        accountNumber: 'Account Number',
        swiftCode: 'Swift Code',
        branchName: 'Branch Name',
        accountCurrency: 'Account Currency'
    };
    @track accountCurrencyType = 'AED';
    
    @wire(getObjectInfo, { objectApiName: FGR_OBJECT })
    objectInfo;

    // Then get picklist values using default recordTypeId
    @wire(getPicklistValues, {
        recordTypeId: '$objectInfo.data.defaultRecordTypeId',
        fieldApiName: ACCOUNT_CURRENCY_FIELD
    })
    picklistValues({ error, data }) {
        if (data) {
            this.FGRCurrencyOptions = data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        } else if (error) {
            console.error('Error loading picklist values', error);
        }
    }
// v5
    handlefieldChange(event) {
        const fieldName = event.target.name;
        const fieldValue = event.detail.value;
    
        this.der_data = {
            ...this.der_data,
            [fieldName]: fieldValue
        };
    }
    
    // MS-V1: Added for DP Split
    @track dpSplitValue = 'No';
    @track dpSplitPercentage;
    get isDPSplitYes() {
        return this.dpSplitValue === 'Yes' || this.isDPSplit;
    }

    get dpSplitFinalValue() {
        return this.isDPSplitYes ? 'Yes' : 'No';
    }   

    get dpPercent() {
        return this.totalDPPercentage ? this.totalDPPercentage : this.dpSplitPercentage ? this.totalDPPercentage : this.originalDpPercent;
    }

    handleDPChange(event) {
        this.dpSplitValue = event.detail.value;
        if (this.dpSplitValue !== 'Yes') {
            this.dpSplitPercentage = null;
        }
    }

    handleDPSPercentageChange(event) {
        this.dpSplitPercentage = event.target.value;
    }

    // Computed properties
    get listOfUnitsStr() {
        if (this.unitsCopy?.length) {
            return this.unitsCopy.map(unit => unit.Unit_Code__c || unit.Name).join(', ');
        }
        return 'Loading...';
    }

    get isNextDisabled() {
        let isDiscountError = false;
        if (this.DualValueData.isDiscountApplybool) {
            if (!this.discount) isDiscountError = true;
            if (this.discountError) isDiscountError = this.discountError;

            this.template.querySelectorAll('.discountelem')?.forEach(elm => {
                if (elm.validity.valid) {
                    elm.setCustomValidity('');
                } else {
                    elm.setCustomValidity('Invalid discount. Discount can only be upto 2 decimals.');
                    isDiscountError = true;
                }
                elm.reportValidity();
            });
        }
        return !this.paymentplan || isDiscountError;
    }

    get isSubmitDisabled() {
        let leadvalidationError = (this.DualValueData.isUseExistingLeadbool && !this.der_data.Lead__c)
        let customerValidationError = this.showExistingCustomerSection ? (this.DualValueData.isUseExistingCustomerbool && !this.der_data.Account__c) : false;
        let leadCustomerNotExistError = !this.DualValueData.isUseExistingLeadbool && !this.DualValueData.isUseExistingCustomerbool;
        let othervalidationError = !this.der_data.RM_Remarks__c;
        let isDiscountError = this.discountError;
        /* this.template.querySelectorAll('.discountelem2')?.forEach(elm => {
            if(elm.validity.valid){
                elm.setCustomValidity('');
            }else{
                elm.setCustomValidity('Invalid discount. Discount can only be upto 2 decimals.');
                isDiscountError = true;
            }
            elm.reportValidity();
        }); */
        return leadvalidationError || customerValidationError || leadCustomerNotExistError || othervalidationError || isDiscountError;
    }

    get showExistingCustomerSection() {
        return !(this.DualValueData.isUseExistingLeadbool /* && this.der_data.Lead__c */);
    }

    @track bankNameOptions = [];
    @track BanksData = [];
    @track bankBranchOptions = [];
    @track selectedBankId;
    @track selectedBranchId;

    // Lifecycle Hooks
    async connectedCallback() {
        try {
            this.isLoading = true;
            this.unitsCopy = JSON.parse(JSON.stringify(this.units));
            this.initializeUnits();
            getDefaultProject()
                .then(result => {
                    console.log('getDefaultProject result ==>', result);
                    this.defaultProject = result;
                })
                .catch(error => {
                    console.log('error ==>', error);
                });
            const initValues = await getInitValues({ buildingId: this.buildingid, projectId: this.projectid });
            console.log('initValues ==>', initValues);

            this.furnitureMapObj = initValues?.furnitureMap;
            getBanks()
                .then(data => {
                    if (data) {
                        console.log('Banks Data ==> ', JSON.stringify(data));
                        this.BanksData = data;
                        this.bankNameOptions = data.map(item => {
                            return { label: item.BankName__c, value: item.Id };
                        });
                    }
                    else {
                        console.log('error==>')
                    }
                })
                .catch(error => {
                    console.log('error==>', error)
                })
            this.der_data.Project__c = this.projectid;
            this.modeOfPaymentOptions = initValues.modeOfPaymentOptions;
            this.processFurnitureOptions(initValues);
            await this.processPaymentPlan(initValues);
            await this.loadPaymentMilestones();
            await this.loadFurniturePaymentMilestones();
            await this.getManagerDetails();

        } catch (error) {
            this.handleError('Error initializing component', error);
        } finally {
            this.isLoading = false;
        }
    }

    // Initialize methods
    initializeUnits() {
        if (this.unitsCopy) {
            this.unitsCopy = this.unitsCopy.map(unit => ({
                ...unit,
                selectedFurniturePackage: 'No',
                isSelectedFurniturePackage: false,
                sellingPrice: unit.Unit_Price_Number__c,
                selectedFPDiscountPercent: '0',
                disableCustomDiscount: true
            }));
            this.applyDiscount();
        }
    }

    // Payment Plan Methods
    async loadPaymentMilestones() {
        try {
            const result = await getPaymentMilestones({ buildingId: this.buildingid });
            this.milestonesByType = result.reduce((acc, milestone) => {
                if (!acc[milestone.Type__c]) {
                    acc[milestone.Type__c] = [];
                }
                acc[milestone.Type__c].push({
                    label: milestone.Milestone_Event__c,
                    value: milestone.Id
                });

                //adarsh
                if(milestone.Milestone_Event__c === 'Immediate'){
                    acc['Construction Based'].push({
                        label: milestone.Milestone_Event__c,
                        value: milestone.Id
                    });
                }

                if(milestone.Event_Type__c === 'Percentage' || milestone.Milestone_Event__c === 'On Completion' ){
                    acc['Date Based'].push({
                        label: milestone.Milestone_Event__c,
                        value: milestone.Id
                    });
                }

                return acc;
            }, {
                'Date Based': [],
                'Construction Based': []
            });
            this.milestoneDueTypeMap = result.reduce((acc, milestone) => {
                acc[milestone.Id] = milestone.Type__c;
                return acc;
            }, {});

        } catch (error) {
            this.handleError('Error loading milestones', error);
        }
    }

    // Furniture Payment Plan Methods || adarsh
    immediatePPPlan;
    async loadFurniturePaymentMilestones() {
        try {
            const result = await getPaymentMilestones({ buildingId: this.buildingid });
            //adarsh
            this.furnitureMilestonesByType = result.reduce((acc, milestone) => {
                if (milestone.Event_Type__c === 'Percentage') return acc;

                if(milestone.Months__c <= 6){
                    if(milestone.Months__c == 0){
                        this.immediatePPPlan = milestone.Id;
                    }
                    if (!acc[milestone.Type__c]) {
                        acc[milestone.Type__c] = [];
                    }
                    acc[milestone.Type__c].push({
                        label: milestone.Milestone_Event__c,
                        value: milestone.Id
                    });
                }
                return acc;
            }, {
                'Date Based': [],
                'Construction Based': []
            });
        } catch (error) {
            
            console.error('Error loading milestones ', error);
            this.handleError('Error loading milestones', error);
        }
    }

    async processPaymentPlan(initValues) {
        this.paymentplan = initValues.defaultPaymentPlan?.Id;
        let addedPlans = [];

        if (this.paymentplan) {
            if (this.paymentplanoptions) {
                const planExists = this.paymentplanoptions.some(
                    option => option.value === this.paymentplan
                );

                if (!planExists && initValues.defaultPaymentPlan) {
                    this.paymentplanoptions.push({
                        label: initValues.defaultPaymentPlan.Name,
                        value: initValues.defaultPaymentPlan.Id,
                        DP: initValues.defaultPaymentPlan.DP_Percentage__c,//  V4
                        DP_Split: initValues.defaultPaymentPlan.DP_Split__c || 'No' // V4 // V4
                    });
                    this.paymentPlanRecords[initValues.defaultPaymentPlan.Id] = initValues.defaultPaymentPlan;
                    addedPlans.push(initValues.defaultPaymentPlan.Id);
                    this.selectedPaymentPlanName = initValues.defaultPaymentPlan.Name;
                    this.handleFGRPlan(initValues.defaultPaymentPlan);
                    //this.handleSpecialPP(initValues.defaultPaymentPlan); //adarsh
                }
            }
            await this.populateDiscountOptions();
            this.populateDpSplit(this.paymentplan); //  V4
        } else {
            this.DualValueData.isPaymentPlanChanged = 'Yes';
            this.DualValueData.isPaymentPlanChangedbool = true;
        }
        if (initValues.paymentPlans) {
            initValues.paymentPlans.forEach(itr => {
                if (!addedPlans.includes(itr.Id)) {
                    this.paymentPlanRecords[itr.Id] = itr;
                    this.paymentplanoptions.push({
                        label: itr.Name,
                        value: itr.Id,
                        DP: itr.DP_Percentage__c,//  V4
                        DP_Split: itr.DP_Split__c || 'No' //  V4
                    });
                }
            });
        }
    }

    @track paymentPlanRecords = {};
    @track isFGRPPlan = false;
    @track showFGRPPlanModal = false;
    handleFGRPlan(pplan) {
        this.isFGRPPlan = false;
        console.log('pplan: ', JSON.parse(JSON.stringify(pplan)));

        if (pplan?.is_FGR__c) {
            this.isFGRPPlan = true;
        }
    }

    handleFGRPaymentPlan(event) {
        this.showMainPage = false;
        this.showFGRPPlanModal = true;
    }

    closeFGRPPlanModal(event) {
        this.showMainPage = true;
        this.showFGRPPlanModal = false;

    }
    saveFGRPModifications(event) {
        const fgrDocsList = JSON.parse(this.fgrDocuments);
        const missingFiles = fgrDocsList.filter(
            (doc) => doc.isRequired && !doc.fileUploaded
        );
        console.log("missingFiles ==>", JSON.stringify(missingFiles));
        if (missingFiles.length > 0) {
            const missingDocNames = missingFiles.map((doc) => doc.docName).join(', ');
            let errorMessage = `Please upload ${missingDocNames} file`;
            this.showToast('Error', errorMessage, 'Error');
            return;
        }
        this.showFGRPPlanModal = false;


        this.showMainPage = true;
    }


    handleEachfileUpload(event) {
        let receivedDocumentsUpdated = event.detail;
        const record = receivedDocumentsUpdated.recordId;
        console.log("record ==>", record);
        const files = receivedDocumentsUpdated.files
        console.log("files ==>", files);
        console.log(" handleEachfileUpload this.fgrDocuments ==>", JSON.stringify(this.fgrDocuments));
        this.fgrDocuments = files;
    }


    @track isFGRError = false;
    @track FGRObject = {};
    @track showDocs = false;
    @track uploadedFGRFiles = [];
    @track fgrRecordId;
    @track fgrDocuments = [];
    @track isThirdParty = false
    @track isFGRDisabled = false;
    @track FGRCurrencyOptions = [];

    FGRDetailsHandler(event) {
        let inputValue = event.target.name
        let value = event.target.value;
        if (event.target.name == 'Third_Party__c') {
            this.FGRObject['Third_Party__c'] = event.target.checked ? true : false;
            this.isThirdParty = event.target.checked ? true : false;
            this.updateLabels(event.target.checked);
        } else if (event.target.name == "Bank_Name__c") {
            this.selectedBankID = value;
            const selectedBank = this.BanksData.find(item => item.Id == value);
            console.log('selectedBank:', JSON.stringify(selectedBank));
            if (selectedBank) {
                this.FGRObject[event.target.name] = selectedBank.BankName__c;
                this.FGRObject["FusionBanknameID__c"] = selectedBank.FusionBanknameID__c;
            }
            this.bankBranchOptions = this.BanksData.filter(item => item.BankName__c == this.FGRObject["Bank_Name__c"]).map(item => {
                return { label: item.Name, value: item.Id };
            })
        }
        else if (event.target.name == "Branch_Name__c") {
            this.selectedBranchID = value;
            const selectedBank = this.BanksData.find(item => item.Id == value);
            if (selectedBank) {
                this.FGRObject["FusionBranchID__c"] = selectedBank.FusionBranchID__c;
                this.FGRObject[event.target.name] = selectedBank.Name;
            }
        }
        else {
            this.FGRObject[event.target.name] = event.target.value;
        }
        if (event.target.name == 'Account_Currency_Type__c') {
            this.accountCurrencyType = event.target.value;
        }

    }

    updateLabels(isThirdParty) {
        const prefix = isThirdParty ? '3rd Party ' : '';
        this.FGRLabels = {
            accountHolderName: `${prefix}Account Holder Name`,
            bankName: `${prefix}Bank Name`,
            iban: `${prefix}IBAN`,
            accountNumber: `${prefix}Account Number`,
            swiftCode: `${prefix}Swift Code`,
            branchName: `${prefix}Branch Name`,
            accountCurrency: `${prefix}Account Currency`
        };
    }

    validateFGRInputs() {
        const wrapper = this.template.querySelector('.fgr-grid');
        const inputs = wrapper.querySelectorAll('lightning-input[required]');
        let isValid = true;

        inputs.forEach(input => {
            // Validate standard required inputs
            if (!input.checkValidity()) {
                input.reportValidity();
                isValid = false;
            }

            // Custom validation for Account Number
            if (input.name === 'Account_Number__c') {
                const regex = /^\d+$/;
                if (!regex.test(input.value)) {
                    input.setCustomValidity('Account Number must contain only numbers.');
                    input.reportValidity();
                    isValid = false;
                } else {
                    input.setCustomValidity('');
                    input.reportValidity();
                }
            }
        });

        return isValid;
    }

    async createFGRHandler() {
        this.isLoading = true;
        console.log('createFGRHandler ==> ', JSON.stringify(this.FGRObject));
        // if(this.primaryBuyer?.Id != undefined && this.primaryBuyer?.Id != null && this.primaryBuyer?.Id != ''){
        //     this.FGRObject['Buyer__c'] = this.primaryBuyer.Id;
        // }
        if (!this.validateFGRInputs()) {
            this.isLoading = false;
            return;
        }

        createFGRRecs({ fgrRecord: this.FGRObject })
            .then(result => {
                this.fgrRecordId = result;
                this.isLoading = false;
                this.isFGRDisabled = true;
                if (this.fgrRecordId) {
                    fetchMetadataForDocument()
                        .then(result => {
                            console.log("fetchMetadataForDocument result ==>", result);
                            this.fgrDocuments = JSON.stringify(result);
                            this.showDocs = true;
                        })
                        .catch(error => {
                            console.log("FetchMetaDataError ==>", error);
                            this.showToast('error', error.body.message, 'error');
                            this.isLoading = false;
                        })
                }
            }).catch(error => {
                console.error(error)
                this.showToast('error', error.body.message, 'error');
                this.isLoading = false;
            })

    }

    processFurnitureOptions(initValues) {

        const furniturePackageTopMap = initValues.fPOptionsByTopology || {};
        const fpDefaultProject = initValues.fPOptionsByDefaultTopology || {};
        console.log('furniturePackageTopMap ==>', furniturePackageTopMap);
        console.log('fpDefaultProject ==>', fpDefaultProject);
        this.unitsCopy = this.unitsCopy.map(row => {
            const topology = row.Unit_Type__c;
            console.log('topology ==>', topology);
            let options = furniturePackageTopMap[topology] || [];
            if (options.length === 0) {
                row.isFPEligibleForUnit = false;
                options = [
                    { label: 'No Furniture Packages', value: '' }
                ];
            }else{
                row.isFPEligibleForUnit = true;
            }
            row.furniturePackageOptions = options;

            if (fpDefaultProject[topology]) {
                row.selectedFurniturePackage = 'Yes';
                row.selectedFurniture = options.length > 0 ? options[0].value : '';
                row.isSelectedFurniturePackage = true;
                row.makeFPReadOnly = true;

                const details = this.furnitureMapObj[row.selectedFurniture] || {};
                const discountExists = this.FPDiscountPercentList.some(item => item.value === String(details.Discount__c));
                row.selectedFPDiscountPercent = discountExists ? String(details.Discount__c) : 'Custom';
                row.customFPDiscount = discountExists ? null : details.Discount__c;
                row.disableCustomDiscount = discountExists;
                row.discountFPValue = details.Discount__c;
            }

            return row;
        });

    }
    //Furniture payment plan logic changes

    get getFurniturePackageYesList() {
        return this.unitsCopy.filter(row => row?.selectedFurniturePackage === 'Yes' && !!row?.selectedFurniture)
        .map(row => {
                const details = this.furnitureMapObj[row.selectedFurniture] || {};
                const price = details?.Price__c || 0;
                const discount = row?.discountFPValue || 0;
                const finalPrice = price - (price * discount / 100);

                let showFPEyeIconVar = row.Furniture_Payment_Plan_JSON__c? true : false;

                return {
                    ...row,
                    selectedFurniturePackageDetails: details,
                    discountedPrice: finalPrice,
                    showFPEyeIcon: showFPEyeIconVar
                };
        });
    }

    handleUnitFurniturePPAtNext() {
        try{
        this.unitsCopy = this.unitsCopy.map(unit => {
            if (unit.selectedFurniturePackage === 'Yes' && !!unit.selectedFurniture) {
                const unitId = unit.Id;
                let planList = this.unitFurniturePPMap.get(unitId) || [];
                console.log('planList before check',planList);
                const selectedFurnitureDetails = this.furnitureMapObj[unit.selectedFurniture] || {};
                const price = parseFloat(selectedFurnitureDetails?.Price__c) || 0;
                const discount = parseFloat(unit.discountFPValue) || 0;
                const finalPrice = price - (price * discount / 100);
                const vatRate = parseFloat(selectedFurnitureDetails?.VAT__c) || 0;

                const milestoneList = this.getFurnitureMilestonesForDueType('Date Based') || [];
                if (planList.length === 0) {
                    planList = [{
                        installment: 'FP001',
                        dueType: 'Date Based',
                        percentage: 100,
                        paymentMilestone: milestoneList?.[0]?.value || '',
                        milestoneOptions: milestoneList,
                        isFurnitureDueDateDisabled: false,
                        isFirst: true,
                        totalFurnitureAmount: price,
                        totalFurnitureAmountAfterDiscount: finalPrice,
                        furnitureVAT: vatRate,
                        discountPercent: discount,
                        dueDate: new Date().toISOString().split('T')[0],
                        amount: this.calculateFurnitureAmount(finalPrice, 100),
                        paymentMilestoneName: milestoneList?.[0]?.label || '',
                        unitRecordId: unitId
                    }];
                }

                const cleanPlanList = JSON.parse(JSON.stringify(planList));
                console.log('planList before check',planList);
                this.unitFurniturePPMap.set(unitId, cleanPlanList);
                console.log('this.unitFurniturePPMap',cleanPlanList);

                const modifiedPlan = cleanPlanList.map(item => ({
                    instal: item.installment,
                    dueType: item.dueType,
                    dueDate: item.dueDate,
                    percentage: parseFloat(Number(item.percentage).toFixed(2)),
                    payMil: item.paymentMilestone || milestoneList?.[0]?.value || '',
                    totFPPrice: item.totalFurnitureAmount,
                    totFPDiscPrice: finalPrice,
                    discPer: discount,
                    furVAT: item.furnitureVAT,
                    amount: this.calculateFurnitureAmount(finalPrice, item.percentage),
                    unitRecId: item.unitRecordId,
                    milId: item.paymentMilestone || milestoneList?.[0]?.value || '',
                    milName: item.paymentMilestoneName || milestoneList?.[0]?.label || '',
                    amountIncVAT: this.calculateFurnitureAmountWithVAT(finalPrice,item.percentage,item.furnitureVAT)
                }));

                return {
                    ...unit,
                    Furniture_Price_After_Discount__c: finalPrice,
                    Furniture_Payment_Plan_JSON__c: JSON.stringify(modifiedPlan)
                };
            }else{
                return {
                    ...unit,
                    Furniture_Price_After_Discount__c: 0,
                    Furniture_Payment_Plan_JSON__c: null
                };
            }
        });
    }catch(error){
        console.error('Error in handleUnitFurniturePPAtNext:', error);
    }
    }

    //adarsh
    calculateFurnitureAmountWithVAT(furniturePrice, percentage, vatPer) {
        const finalPrice = (parseFloat(percentage) / 100) * (furniturePrice || 0);
        return finalPrice + (finalPrice * (parseFloat(vatPer) / 100));
    }

    handleFPDiscountPercentChange(event){
        const recordId = event.target.dataset.id;
        const discount = event.target.value;

        this.unitsCopy = this.unitsCopy.map(unit => {
            if (unit.Id === recordId) {
                return {
                    ...unit,
                    discountFPValue: discount !== 'Custom' ? discount : 0,
                    customFPDiscount: '',
                    disableCustomDiscount: discount !== 'Custom',
                    selectedFPDiscountPercent: discount
                };
            }
            return {...unit};
        });
    }

    handleFPDiscountChange(event){
        const recordId = event.target.dataset.id;
        const discount = event.target.value;

        //Rajiv
        if (discount > 100) {
            event.target.setCustomValidity('Discount cannot be greater than 100');
        } else if (discount < 0) {
            event.target.setCustomValidity('Discount cannot be negative');
        } else {
            event.target.setCustomValidity('');
        }

        this.unitsCopy = this.unitsCopy.map(unit => {
            if (unit.Id === recordId) {
                return {
                    ...unit,
                    discountFPValue: discount,
                    customFPDiscount: discount
                };
            }
            return {...unit};
        });
    }
    //end of furniture payment plan logicchanges

    @track showMainPage = true;
    // Payment Plan Modal Handlers
    async handleModifyPaymentPlan() {
        this.currentPaymentPlan = [];
        // if (!this.currentPaymentPlan.length) {
        this.isLoading = true;
        await this.loadOriginalPaymentPlan();
        this.isLoading = false;
        this.showPaymentPlanModal = true;
        this.showMainPage = false;
        // }
    }

    async loadOriginalPaymentPlan() {
        try {
            if (this.isPaymentPlanModified) {
                const savedPlan = JSON.parse(this.der_data.Modified_Payment_Plan_Json__c);
                this.initializePaymentPlan(savedPlan);
                return;
            }
            
            const result = await getOriginalPaymentPlan({ paymentPlanId: this.paymentplan });
            this.initializePaymentPlan(result);
        } catch (error) {
            this.isLoading = true;
            this.handleError('Error loading payment plan', error);
        }
    }

    originalDpPercent = 0;  // MS-V1
    initializePaymentPlan(planData) {

        // MS-V1: 
        let dpCount = 0;
        this.currentPaymentPlan = planData.map(plan => {
            const isDp = plan.installment === 'DP';
            dpCount = isDp ? dpCount + 1 : dpCount;
    
            return {
                uniqueId: this.generateUniqueId(),
                installment: plan.installment,
                dueType: plan.dueType || 'Date Based',
                dueDate: plan.dueDate,
                percentage: plan.percentage,
                paymentMilestone: plan.paymentMilestone,
                amount: this.calculateAmount(plan.percentage),
                milestoneOptions: this.getMilestonesForDueType(plan.dueType || 'Date Based'),
                isFirst: isDp && dpCount === 1,   
                milestoneId: plan.paymentMilestone,
                months: plan.months,
                dates: plan.dates,
                eventType: plan.eventType,
                isDueDateEnabled: plan.dueType ? plan.dueType === 'Date Based' : true
            };
        });
    
         // MS-V1: 
        this.isDPSplit = dpCount > 1;
        this.dpSplitValue = this.isDPSplit ? 'Yes' : 'No';
                

        this.updateTotalPercentage();
        this.prepareModifiedPaymentPlanJson();

        if(!this.originalPaymentPlan?.length){
            this.originalPaymentPlan = this.currentPaymentPlan.map(plan => ({ ...plan })); //Adarsh
        }
    }



    // Payment Plan Row Management
    generateUniqueId() {
        return `row-${++this.uniqueIdCounter}`;
    }

    generateInstallmentName(index) {
        if (index === 0) return 'DP';
        if (this.currentPaymentPlan?.length && this.currentPaymentPlan[index].installment == 'DP') return 'DP';
        return `I${String(index).padStart(4, '0')}`;
    }
    generateInstallmentNameAbs(data, index) {
        if (data.installment == 'DP') return 'DP';
        return `I${String(index).padStart(4, '0')}`;
    }

    addNewPaymentRow() {
        const newIndex = this.currentPaymentPlan.length;
        const newRow = {
            uniqueId: this.generateUniqueId(),
            installment: this.generateInstallmentName(newIndex),
            dueType: 'Date Based',
            dueDate: null,
            percentage: 0,
            paymentMilestone: '',
            amount: 0,
            milestoneOptions: this.getMilestonesForDueType('Date Based'),
            isFirst: false
        };

        this.currentPaymentPlan = [...this.currentPaymentPlan, newRow];
        this.updateTotalPercentage();
        //this.prepareModifiedPaymentPlanJson(); //Adarsh Commented 29-12-2025 - Only need to update the time of save
    }

    @track isDPSplit = false;
    @track originalDPPercentage;
    @track totalDPPercentage;
    @track isDPError = false;

    handleDPSplitChange(event) {
        const isChecked = event.target.checked;
       this.isDPSplit = isChecked;
        this.isDPError = false;
        if (isChecked) {
            if (this.currentPaymentPlan && this.currentPaymentPlan.length > 0) {
                // Find the first DP row
                const dpRow = this.currentPaymentPlan.find(row => row.installment === 'DP');
                if (dpRow) {
                    this.originalDPPercentage = parseFloat(dpRow.percentage || 0);
                } else {
                    this.originalDPPercentage = 0;
                }
            } else {
                this.originalDPPercentage = 0;
            }
        } else {
            // Disable DP Split
            this.consolidateDPRows();
            this.isDPSplit = false;
        }
        this.updateTotalPercentage();
        //this.prepareModifiedPaymentPlanJson(); //Adarsh Commented 29-12-2025 - Only need to update the time of save
        if (isChecked) {
            this.addIntermediatePaymentRow(event);
        }
    }

    // Add this method to consolidate DP rows when disabling DP Split
    consolidateDPRows() {
        if (!this.currentPaymentPlan || this.currentPaymentPlan.length === 0) return;

        // Find all DP rows
        const dpRows = this.currentPaymentPlan.filter(row => row.installment === 'DP');

        if (dpRows.length <= 1) return; // Nothing to consolidate

        // Set the first DP row to have the original percentage
        if (dpRows.length > 0 && this.originalDPPercentage > 0) {
            dpRows[0].percentage = this.originalDPPercentage;
        }

        // Remove additional DP rows (starting from the second one)
        this.currentPaymentPlan = this.currentPaymentPlan.filter(row => {
            // Keep the row if it's not a DP row or if it's the first DP row
            return row.installment !== 'DP' || row === dpRows[0];
        });

        // Reset the original DP percentage
        this.originalDPPercentage = 0;
        this.isDPError = false;

        // Update the installment names to ensure proper sequence
        this.updateInstallmentLabels();
    }
    // Add this helper method to update installment labels after consolidation
    updateInstallmentLabels() {
        let counter = 0;
        this.currentPaymentPlan.forEach((row, index) => {
            if (row.installment !== 'DP') {
                row.installment = `I${String(counter + 1).padStart(4, '0')}`;
                counter++;
            }
        });
    }
    updateFurnitureInstallmentLabels() {
        let counter = 0;
        this.currentFurniturePaymentPlan.forEach((row, index) => {
            //if (row.installment !== 'DP') {
                row.installment = `FP${String(counter + 1).padStart(4, '0')}`;
                counter++;
            //}
        });
    }


    addIntermediatePaymentRow(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const newIndex = index + 1;
        let installmentName;
        let paymentMilestone = '';
        let months;

        const isFirstDPRow = index === 0 && this.currentPaymentPlan[index]?.installment === 'DP';

        if (isFirstDPRow && !this.isDPSplit) {
            const simulatedEvent = { target: { checked: true, dataset: { index: index } } };
            this.handleDPSplitChange(simulatedEvent);
            return;
        }


        if (this.isDPSplit && (this.currentPaymentPlan[index]?.installment == 'DP')) {
            let dpCount = 0;
            this.currentPaymentPlan.forEach(itr => {
                if (itr.installment == 'DP')
                    dpCount += 1;
            });

            installmentName = 'DP';
            paymentMilestone = this.currentPaymentPlan[index]?.paymentMilestone;
            months = this.currentPaymentPlan[index]?.months;
        }
        else if (this.currentPaymentPlan.length === newIndex ){
            installmentName = `I${String(index).padStart(4, '0')}`;
        }
        else{
            installmentName = this.generateInstallmentName(index);
        }
        const newRow = {
            uniqueId: this.generateUniqueId(),
            installment: installmentName,
            dueType: 'Date Based',
            dueDate: null,
            percentage: 0,
            paymentMilestone: paymentMilestone,
            months: months,
            amount: 0,
            milestoneOptions: this.getMilestonesForDueType('Date Based'),
            isFirst: false
        };

        this.currentPaymentPlan.splice(newIndex, 0, newRow);
        /* for (let i = newIndex + 1; i < this.currentPaymentPlan.length; i++) {
            if (this.currentPaymentPlan[i].installment !== 'DP') {
                let currentInstallment = parseInt(this.currentPaymentPlan[i].installment.substring(1), 10);
                this.currentPaymentPlan[i].installment = `I${String(currentInstallment + 1).padStart(4, '0')}`;
            }
        } */
        this.updateInstallmentLabels();

        this.updateTotalPercentage();
        //this.prepareModifiedPaymentPlanJson(); //Adarsh Commented 29-12-2025 - Only need to update the time of save

    }

    removePaymentRow(event) {
        const index = parseInt(event.target.dataset.index, 10);
        if (this.currentPaymentPlan[index].isFirst) return;

        const deletingDP = this.currentPaymentPlan[index].installment === 'DP';
        const totalDP = this.currentPaymentPlan.filter(row => row.installment === 'DP').length;
    
        if (deletingDP && totalDP === 2 && this.isDPSplit) {
            const simulatedEvent = { target: { checked: false, dataset: { index: index } } };
            this.handleDPSplitChange(simulatedEvent);
            return; 
        }
    
        let tmpData = this.currentPaymentPlan
            .filter((_, i) => i !== index)
            .map((item, i) => ({
                ...item
            }));
        console.log('tmpData: ', tmpData.length, JSON.parse(JSON.stringify(tmpData)));

        let theCounter = 0;
        this.currentPaymentPlan = tmpData.map((item, i) => {
            if (item.installment != 'DP' && theCounter == 0) {
                theCounter = 1;
            }
            const toreturnData = {
                ...item,
                installment: this.generateInstallmentNameAbs(item, theCounter)
            }
            if (theCounter != 0) theCounter += 1;
            return toreturnData;
        });


        this.updateTotalPercentage();
        //this.prepareModifiedPaymentPlanJson(); //Adarsh Commented 29-12-2025 - Only need to update the time of save
    }

    // Payment Plan Field Handlers
    handlePaymentPlanFieldChange(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const field = event.target.dataset.field;
        const value = event.target.value;

        const updatedPlan = [...this.currentPaymentPlan];
        updatedPlan[index][field] = value;

        if (field === 'percentage') {
            updatedPlan[index].amount = this.calculateAmount(value);
        }

        if (field === 'dueType') {
            updatedPlan[index].paymentMilestone = '';
            updatedPlan[index].milestoneOptions = this.getMilestonesForDueType(value);
            updatedPlan[index].isDueDateEnabled = value === 'Date Based';
        }

        if (field === 'paymentMilestone') {
            const key = String(value);
            updatedPlan[index].months = this.milestoneMonthsMap?.[key] ?? null;
        }

        this.currentPaymentPlan = updatedPlan;
        this.updateTotalPercentage();
        //this.prepareModifiedPaymentPlanJson(); //Adarsh Commented 29-12-2025 - Only need to update the time of save
    }

    handlePaymentPlanChange(event) {
        const selectedPlan = event.detail.value;
        this.paymentplan = selectedPlan;
        this.discount = 0;

        const selectedOption = this.paymentplanoptions.find(
            option => option.value === selectedPlan
        );
        if (selectedOption) {
            this.selectedPaymentPlanName = selectedOption.label;
        }

        if (this.paymentplan) {
            this.handleFGRPlan(this.paymentPlanRecords[this.paymentplan]);
            //this.handleSpecialPP(this.paymentPlanRecords[this.paymentplan]); //adarsh
            this.populateDiscountOptions();
            this.populateDpSplit(this.paymentplan); //v4
        }

        this.isPaymentPlanModified = false;
    }

    populateDpSplit(paymentplanId) {
        const selectedPlan = this.paymentplanoptions.find(plan => plan.value === paymentplanId);
        this.totalDPPercentage = selectedPlan ? selectedPlan.DP : 0;
        this.originalDpPercent =  this.totalDPPercentage;
        this.dpSplitValue = selectedPlan ? selectedPlan.DP_Split : 'No';
        this.isDPSplit = selectedPlan ? (selectedPlan.DP_Split === 'Yes') : false;
    }

    // Discount Handling
    @track isSTDDiscountEnabled = false;
    @track showStdDiscount = true;
    @track showCustomDiscount = false;
    @track discount = 0;
    @track eldiscountId;

    async populateDiscountOptions() {
        try {
            this.discountOptions = [{
                label: 'Custom Discount',
                value: 'custom'
            }];

            const result = await getDiscountOptions({
                buildingId: this.buildingid,
                paymentPlanId: this.paymentplan
            });

            this.discountOptions = [...this.discountOptions, ...result];
        } catch (error) {
            this.handleError('Error loading discount options', error);
        }
    }

    handleElDiscountChange(event) {
        const selectedValue = event.detail.value;

        if (selectedValue === 'custom') {
            this.showCustomDiscount = true;
            this.showStdDiscount = false;
        } else {
            this.der_data.Eligible_Discount__c = selectedValue;
            this.discountOptions.forEach(option => {
                if (option.value === selectedValue) {
                    this.discount = parseFloat(option.percentage);
                }
            });
            this.applyDiscount();
        }
    }

    handleDiscountChange(event) {
        this.discount = parseFloat(event.detail.value);
        this.applyDiscount();
        if (this.discountError) {
            event.target.setCustomValidity("Invalid discount. Discount can\'t be more than the Minimum Selling Price.");
        } else {
            event.target.setCustomValidity(""); // Clears error if valid
        }

        event.target.reportValidity(); // Triggers validation message
    }

    @track discountError = false;
    applyDiscount() {
        if (this.unitsCopy) {
            /* this.unitsCopy = this.unitsCopy.map(unit => ({
                ...unit,
                discount: this.discount,
                sellingPrice: unit.Unit_Price_Number__c * (1 - this.discount/100)
            })); */
            this.discountError = false;
            const belowSellingPrice = [];
            this.unitsCopy = this.unitsCopy.map(unit => {
                let newSellingPrice = unit.Unit_Price_Number__c * (1 - this.discount / 100);
                if (newSellingPrice < unit.Min_Selling_Price__c) {
                    this.discountError = true;
                    belowSellingPrice.push(unit.Unit_Code__c + ' : ' + unit.Min_Selling_Price__c);
                }
                return {
                    ...unit,
                    discount: this.discount,
                    sellingPrice: Math.max(newSellingPrice, unit.Min_Selling_Price__c) // Ensures it doesn't go below the min price
                };
            });
            if (this.discountError) {
                this.handleError(JSON.stringify(belowSellingPrice), { message: 'Discount can\'t be more than Minimum Selling Price. Please Fix before proceeding.' });
            }
        }
    }


    toSFDate(dateValue) {
        const dateObj = dateValue ? new Date(dateValue) : new Date(); // default to today
        return dateObj.toISOString().split('T')[0]; // "YYYY-MM-DD"
    }


    async savePaymentPlanModifications() {
        let validationResult = await this.validatePaymentPlan();
        if (!validationResult) {
            return;
        }

        try {
            // Mark plan as modified
            this.isPaymentPlanModified = true;

            // Format payment plan for storage
            const modifiedPlan = this.currentPaymentPlan.map(item => {
                const milestoneKey = String(item.paymentMilestone || '');
                return ({
                installment: item.installment,
                dueType: this.milestoneDueTypeMap?.[milestoneKey] || item.dueType,
                dueDate: item.dueDate,
                percentage: parseFloat(parseFloat(item.percentage).toFixed(2)),
                paymentMilestone: item.paymentMilestone,
                amount: this.calculateAmount(item.percentage),
                milestoneId: item.paymentMilestone, // Store the milestone ID
                months:item.months,
                dates: item.dates,
                eventType: item.eventType
                });
            });

            // Store in DER data
            this.der_data.Modified_Payment_Plan_Json__c = JSON.stringify(modifiedPlan);
            this.closePaymentPlanModalAfterSave(); //v4
            this.showToast('Success', 'Payment plan modifications saved', 'success');
        } catch (error) {
            this.handleError('Error saving payment plan modifications', error);
        }
    }

    closePaymentPlanModal() {
        this.showMainPage = true;
        this.showPaymentPlanModal = false;
        this.totalDPPercentage = this.originalDpPercent;
        this.isDPSplit = this.dpSplitValue === 'Yes' ? true : false;
    }

    closePaymentPlanModalAfterSave() {
        this.showMainPage = true;
        this.showPaymentPlanModal = false;
        this.dpSplitValue = this.isDPSplit === true ? 'Yes' : 'No';
    }


    get showUnitDetails() {
        return this.der_data?.Commission_as_Discount_Percentage__c != null 
            && this.der_data.Commission_as_Discount_Percentage__c > 0;
    }


    get unitsSummDetails() {
    const discountPct = this.discount || 0; // B

    const agentComm = this.der_data?.Agent_Commission_Percentage__c || 0; // F
    const disKickbackPct = this.der_data?.Commission_as_Discount_Percentage__c || 0; // F

        return this.unitsCopy?.map(unit => {
        const listPrice = unit.Unit_Price_Number__c; // A

        // Step 1: Discount
        const discountAmt = listPrice * (discountPct / 100); // C = A * B%

        // Step 2: Kickback (apply on original list price, not discounted price)
        const kickbackAmt = listPrice * (disKickbackPct / 100); // G = A * F%

        // Step 3: Final Selling Price after discount + kickback
        const sellingPriceAfterDiscount = listPrice - discountAmt - kickbackAmt;  // H

        // Optional: Selling price after only the standard discount
        const spAfterDiscount = listPrice - discountAmt; // D

        return {
            ...unit,
            sellingPrice: spAfterDiscount,              // D
            sellingPriceAfterDiscount: sellingPriceAfterDiscount // H
        };
    }) || [];

}



    validatePaymentPlanBeforeSave() {
        if (this.isPercentageError) {
            this.showToast('Error', 'Total percentage must equal 100%', 'error');
            return false;
        }

        const isValid = this.currentPaymentPlan.every(item => {
            const isDueDateRequired = item.dueType === 'Date Based';
            const isDueDateValid = true;//!isDueDateRequired || (isDueDateRequired && item.dueDate);
            console.log('item.percentage: ', item.percentage, ' ', (item.percentage > 0));
            return item.installment &&
                item.dueType &&
                isDueDateValid &&
                item.percentage && item.percentage > 0 &&
                item.paymentMilestone;
        });

        if (!isValid) {
            this.showToast('Error', 'Please fill in all required fields', 'error');
            return isValid;//need to update false after5 chage 
        }

        // Validate dates if they exist
        const hasInvalidDates = this.currentPaymentPlan.some(item => {
            if (item.dueDate) {
                const dueDate = new Date(item.dueDate);
                return dueDate < new Date();
            }
            // return false;
        });

        if (hasInvalidDates) {
            // this.showToast('Error', 'Due dates cannot be in the past', 'error');
            // return false;
        }

        // Validate installment sequence
        let previousInstallment = null;
        for (let item of this.currentPaymentPlan) {
            if (this.isDPSplit && item.installment == 'DP') continue;
            if (previousInstallment && item.installment <= previousInstallment) {
                this.showToast('Error', 'Installments must be in sequential order', 'error');
                return false;
            }
            previousInstallment = item.installment;
        }

        return true;
    }

    handleSaveError(error) {
        console.error('Error saving payment plan:', error);
        this.showToast(
            'Error',
            'Failed to save payment plan modifications. Please try again.',
            'error'
        );
    }

    updatePaymentPlanSummary() {
        // Update summary section if needed
        if (this.isPaymentPlanModified) {
            const totalAmount = this.currentPaymentPlan.reduce((sum, item) =>
                sum + (parseFloat(item.amount) || 0), 0
            );

            this.der_data.Total_Amount__c = totalAmount;
            this.der_data.Payment_Plan_Modified__c = true;
        }
    }



    // Payment Plan Validation and JSON Preparation
    @track zeroPercentError = false;
    validatePaymentPlan() {
        // Basic percentage validation
        if (this.isPercentageError && !this.zeroPercentError) {
            this.showToast('Error', 'Total percentage must equal 100%', 'error');
            return false;
        }
        let total = 0;
        let missingMilestone = false;
        this.zeroPercentError = false;
        this.currentPaymentPlan.forEach(itr => {
            total = parseFloat((total + (parseFloat(itr.percentage) || 0)).toFixed(2));
            if (!itr.percentage || itr.percentage <= 0) this.zeroPercentError = true;
            if (!itr.paymentMilestone) {
                missingMilestone = true;
            }
        });

        if (this.zeroPercentError) {
            this.isPercentageError = true;
            this.showToast('Error', 'Percentage should be in positive and cannot be 0.', 'error');
            return false;
        }
        if (this.isPercentageError) {
            this.showToast('Error', 'Total percentage must equal 100%', 'error');
            return false;
        }

        if (missingMilestone) {
            this.showToast('Error', 'Payment Milestone is required.', 'error');
            return false;
        }

        console.log('this.totalPercentage: ', this.totalPercentage);
        console.log('total: ', total);

        if (this.totalPercentage > 100 || total > 100) {
            this.showToast('Error', 'Total percentage must equal 100%', 'error');
            return false;
        }
        // Use enhanced validation
        return this.validatePaymentPlanBeforeSave();
    }

    updateTotalPercentage() {
        this.totalPercentage = this.currentPaymentPlan.reduce((sum, item) => {
            console.log('percent: ', parseFloat(item.percentage));
            console.log('percent.toFixed(2): ', parseFloat(item.percentage).toFixed(2));
            console.log('parseFloat percent.toFixed(2): ', parseFloat(parseFloat(item.percentage).toFixed(2)));

            return parseFloat((sum + (parseFloat(item.percentage) || 0)).toFixed(2));
        }, 0);
        this.isPercentageError = Math.abs(100 - this.totalPercentage) > 0.0001;
        if (this.isDPSplit && this.originalDpPercent) {
            let calculatedtotalDPPercentage = this.currentPaymentPlan.reduce((sum, item) => {
                let curdppercent = (item.installment == 'DP' ? parseFloat(item.percentage || 0) : 0);
                return parseFloat((sum + (curdppercent)).toFixed(2));
            }, 0);
            this.totalDPPercentage = calculatedtotalDPPercentage;
        } else {
            this.isDPError = false;
        }
    }

    @track totalFurniturePercentage = 100;
    updateTotalFurniturePercentage() {
        this.totalFurniturePercentage = this.currentFurniturePaymentPlan.reduce((sum, item) => {
            console.log('percent: ', parseFloat(item.percentage));
            console.log('percent.toFixed(2): ', parseFloat(item.percentage).toFixed(2));
            console.log('parseFloat percent.toFixed(2): ', parseFloat(parseFloat(item.percentage).toFixed(2)));

            return parseFloat((sum + (parseFloat(item.percentage) || 0)).toFixed(2));
        }, 0);
        this.isFurniturePercentageError = Math.abs(100 - this.totalFurniturePercentage) > 0.0001;
       /*  if (this.isDPSplit && this.originalDPPercentage) {
            let calculatedtotalDPPercentage = this.currentFurniturePaymentPlan.reduce((sum, item) => {
                let curdppercent = (item.installment == 'DP' ? parseFloat(item.percentage || 0) : 0);
                return parseFloat((sum + (curdppercent)).toFixed(2));
            }, 0);
            this.totalDPPercentage = calculatedtotalDPPercentage;
            this.isFurniturePercentageError = Math.abs(this.originalDPPercentage - calculatedtotalDPPercentage) > 0.0001;
            this.isDPError = this.isFurniturePercentageError;
        } else {
            this.isDPError = false;
        } */
    }

    async saveFurniturePaymentPlanModifications(event) {
        let validationResult = await this.validateFurniturePaymentPlan();
        if (!validationResult) {
            return;
        }
        try {
            let unitId ;
            // Format payment plan for storage
            const modifiedPlan = this.currentFurniturePaymentPlan.map(item => {
                unitId = item.unitRecordId; // assign here safely
                return {
                    installment: item.installment,
                    dueType: item.dueType,
                    dueDate: item.dueDate,
                    percentage: parseFloat(parseFloat(item.percentage).toFixed(2)),
                    paymentMilestone: item.paymentMilestone,
                    totalFurnitureAmount: item.totalFurnitureAmount,
                    totalFurnitureAmountAfterDiscount: item.totalFurnitureAmountAfterDiscount,
                    discountPercent: item.discountPercent,
                    furnitureVAT: item.furnitureVAT,
                    amount: this.calculateFurnitureAmount(item.totalFurnitureAmountAfterDiscount, item.percentage),
                    unitRecordId: item.unitRecordId,
                    milestoneId: item.paymentMilestone,
                    paymentMilestoneName: item.paymentMilestoneName
                };
            });

            console.log('unitId =>', unitId);


            this.unitsCopy = this.unitsCopy.map(unit => {
                if (unit.Id === unitId) {
                    return {
                        ...unit,
                        Furniture_Payment_Plan_JSON__c: JSON.stringify(modifiedPlan)
                    };
                }
                return {...unit};
            });
            this.unitFurniturePPMap.set(unitId, this.currentFurniturePaymentPlan);
            
            this.closeFurniturePaymentPlanModal();
            this.showToast('Success', 'Furniture Payment plan modifications saved', 'success');
        } catch (error) {
            this.handleError('Error saving Furniture payment plan modifications', error);
        }

    }

    @track isFurniturePercentageError = false;
    validateFurniturePaymentPlan() {
        // Basic percentage validation
        if (this.isFurniturePercentageError && !this.zeroPercentError) {
            this.showToast('Error', 'Total percentage must equal 100%', 'error');
            return false;
        }
        let total = 0;
        let missingMilestone = false;
        let missingDueDate = false; //adarsh
        let dueDateIsGreater6Mnths = false; //adarsh
        this.zeroPercentError = false;
        this.currentFurniturePaymentPlan.forEach(itr => {
            total = parseFloat((total + (parseFloat(itr.percentage) || 0)).toFixed(2));
            if (!itr.percentage || itr.percentage <= 0) this.zeroPercentError = true;
            if (!itr.paymentMilestone) {
                missingMilestone = true;
            }
            if (!itr.dueDate) {
                missingDueDate = true;
            }else{
                const start = new Date();
                const due = new Date(itr.dueDate);
                const diffInMonths = (due.getFullYear() - start.getFullYear()) * 12 + (due.getMonth() - start.getMonth());

                if (diffInMonths > 6 || (diffInMonths === 6 && due.getDate() > start.getDate())) {
                    dueDateIsGreater6Mnths = true;
                }
            }
        });

        if (this.zeroPercentError) {
            this.isFurniturePercentageError = true;
            this.showToast('Error', 'Percentage should be in positive and cannot be 0.', 'error');
            return false;
        }
        if (this.isFurniturePercentageError) {
            this.showToast('Error', 'Total percentage must equal 100%', 'error');
            return false;
        }

        //adarsh
        if(missingDueDate) {
            this.showToast('Error', 'Due Date is required.', 'error');
            return false;
        }

        //adarsh
        if(dueDateIsGreater6Mnths) {
            this.showToast('Error', 'Due Date duration is more than 6 months', 'error');
            return false;
        }

        if (missingMilestone) {
            this.showToast('Error', 'Payment Milestone is required.', 'error');
            return false;
        }

        console.log('this.totalPercentage: ', this.totalFurniturePercentage);
        console.log('total: ', total);

        if (this.totalFurniturePercentage > 100 || total > 100) {
            this.showToast('Error', 'Total percentage must equal 100%', 'error');
            return false;
        }

        return true;
        // Use enhanced validation
        // return this.validatePaymentPlanBeforeSave();
    }

    prepareModifiedPaymentPlanJson() {
        const jsonData = this.currentPaymentPlan.map(row => ({
            installment: row.installment,
            dueType: row.dueType,
            dueDate: row.dueDate,
            percentage: parseFloat(parseFloat(row.percentage).toFixed(2)),
            paymentMilestone: row.paymentMilestone,
            amount: row.amount,
            milestoneId: row.milestoneId
        }));

        this.der_data.Modified_Payment_Plan_Json__c = JSON.stringify(jsonData);
    }

    prepareFurniturePaymentPlanJson() {
        const jsonData = this.currentFurniturePaymentPlan.map(row => ({
            installment: row.installment,
            dueType: row.dueType,
            // dueDate: row.dueDate,
            percentage: parseFloat(parseFloat(row.percentage).toFixed(2)),
            paymentMilestone: row.paymentMilestone,
            // amount: row.amount,
            milestoneId: row.milestoneId,
            isFirst: row.isFirst,
            paymentMilestoneName: row.paymentMilestoneName
        }));

    }

    // Unit and Furniture Package Handlers
    handleFurniturePackageChange(event) {
        const inventoryId = event.currentTarget.dataset.id;
        const inputValue = event.target.value;
        
        this.unitsCopy = this.unitsCopy.map(data => {
            if (data.Id === inventoryId) {
                const selectedFurniture = inputValue === 'Yes' && data.furniturePackageOptions.length > 0 ? data.furniturePackageOptions[0].value : null;
                const details = this.furnitureMapObj[selectedFurniture] || {};
                const discountExists = this.FPDiscountPercentList.some(item => item.value === String(details.Discount__c));

                const updatedData = {
                    ...data,
                    selectedFurniturePackage: inputValue,
                    isSelectedFurniturePackage: inputValue === 'Yes',
                    selectedFurniture: selectedFurniture,
                    selectedFPDiscountPercent: discountExists ? String(details.Discount__c) : 'Custom',
                    customFPDiscount: discountExists ? null : details.Discount__c,
                    disableCustomDiscount: discountExists,
                    discountFPValue: details.Discount__c
                };

                this.updateFurniturePaymentPlanButtonVisibility();
                return updatedData;
            }
            return { ...data };
        });
        this.updateFurniturePaymentPlanButtonVisibility();
    }

    handleFurnitureChange(event) {
        const inventoryId = event.currentTarget.dataset.id;
        const inputValue = event.target.value;

        this.unitsCopy = this.unitsCopy.map(data => {
            if (data.Id === inventoryId) {
                const details = this.furnitureMapObj[inputValue] || {};
                const discountExists = this.FPDiscountPercentList.some(item => item.value === String(details.Discount__c));
                return {
                    ...data,
                    selectedFurniture: inputValue,
                    selectedFPDiscountPercent: discountExists ? String(details.Discount__c) : 'Custom',
                    customFPDiscount: discountExists ? null : details.Discount__c,
                    disableCustomDiscount: discountExists,
                    discountFPValue: details.Discount__c
                };
            }
            return { ...data };
        });
        this.updateFurniturePaymentPlanButtonVisibility();
    }

    get firstFurnitureOption() {
        if (this.furniturePackageOptions && this.furniturePackageOptions.length > 0) {
            return [this.furniturePackageOptions[0]];
        }
        return [];
    }

    updateFurniturePaymentPlanButtonVisibility() {
        this.showFurniturePaymentPlanButton = this.unitsCopy.some(unit => unit.isSelectedFurniturePackage && unit.selectedFurniture);
    }

    @track furniturePaymentTermLimit = false; //adarsh
    addIntermediateFurniturePaymentRow(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const newIndex = index + 1;
        this.furniturePaymentTermLimit = newIndex === 5; //adarsh
        let installmentName = this.generateInstallmentName(newIndex, index);
        let paymentMilestone = '';
        /* if(this.isDPSplit && this.currentPaymentPlan[index]?.installment == 'DP'){
            let dpCount = 0;
            this.currentPaymentPlan.forEach(itr=>{
                if(itr.installment == 'DP')
                    dpCount += 1;
            });
            if(dpCount >= 3){
                    this.showToast(
                        'Warning',
                        'Maximum 3 DP is allowed.',
                        'warning'
                    );
                return;
            }
            installmentName = 'DP';
            paymentMilestone = this.currentPaymentPlan[index]?.paymentMilestone;
        } */
        const newRow = {
            uniqueId: this.generateUniqueId(),
            installment: installmentName,
            dueType: 'Date Based',
            dueDate: null,
            percentage: 0,
            paymentMilestone: paymentMilestone,
            amount: 0,
            milestoneOptions: this.getFurnitureMilestonesForDueType('Date Based'), //adarsh
            isFurnitureDueDateDisabled: false, //adarsh
            totalFurnitureAmount: this.currentFurniturePaymentPlan[index].totalFurnitureAmount,
            furnitureVAT: this.currentFurniturePaymentPlan[index].furnitureVAT,
            totalFurnitureAmountAfterDiscount: this.currentFurniturePaymentPlan[index].totalFurnitureAmountAfterDiscount,
            discountPercent: this.currentFurniturePaymentPlan[index].discountPercent,
            unitRecordId: this.currentFurniturePaymentPlan[index].unitRecordId,
            isFirst: false,
            paymentMilestoneName: '',
        };

        this.currentFurniturePaymentPlan.splice(newIndex, 0, newRow);
        /* for (let i = newIndex + 1; i < this.currentPaymentPlan.length; i++) {
            if (this.currentPaymentPlan[i].installment !== 'DP') {
                let currentInstallment = parseInt(this.currentPaymentPlan[i].installment.substring(1), 10);
                this.currentPaymentPlan[i].installment = `I${String(currentInstallment + 1).padStart(4, '0')}`;
            }
        } */
        this.updateFurnitureInstallmentLabels();

        this.updateTotalFurniturePercentage();
        this.prepareFurniturePaymentPlanJson();


    }

    removeFurniturePaymentRow(event) {
        const index = parseInt(event.target.dataset.index, 10);
        if (this.currentFurniturePaymentPlan[index].isFirst) return;

        let tmpData = this.currentFurniturePaymentPlan
            .filter((_, i) => i !== index)
            .map((item, i) => ({
                ...item
            }));
        console.log('tmpData: ', tmpData.length, JSON.parse(JSON.stringify(tmpData)));

        let theCounter = 0;
        this.currentFurniturePaymentPlan = tmpData.map((item, i) => {
            if (item.installment != 'FP001' && theCounter == 0) {
                theCounter = 1;
            }
            const toreturnData = {
                ...item,
                installment: this.generateInstallmentNameAbs(item, theCounter)
            }
            if (theCounter != 0) theCounter += 1;
            return toreturnData;
        });

        this.furniturePaymentTermLimit = false; //adarsh
        this.updateTotalFurniturePercentage();
        this.prepareFurniturePaymentPlanJson();
    }

    @track currentFurniturePaymentPlan = [];
    @track showFurniturePPlan = false;
    @track unitFurniturePPMap = new Map(); //adarsh
    //start of furniture pack payment plan module changes
    handleCreateFurniturePaymentPlan(event) {
        this.isLoading = true;
        this.showFurniturePPlan = true;
        this.showMainPage = false;
        this.isFurniturePercentageError = false;

        const recordId = event.target.dataset.id;
        const furnitureRecord = this.getFurniturePackageYesList.find(r => r.Id === recordId);

        this.selectedFurnitureUnits = this.unitsCopy.filter(unit =>
            unit.isSelectedFurniturePackage && unit.selectedFurniture);

        if (this.selectedFurnitureUnits.length === 0) {
            this.isLoading = false;
            this.showToast('Error', 'Please select at least one furniture package', 'error');
            return;
        }

        console.log('furnitureRecord: ', furnitureRecord);
        const milestoneList = this.getFurnitureMilestonesForDueType('Date Based'); //adarsh
        this.currentFurniturePaymentPlan = this.unitFurniturePPMap.get(recordId) || [{
            installment: 'FP001',
            dueType: 'Date Based',
            percentage: 100,
            paymentMilestone: milestoneList?.[0]?.value || '',
            milestoneOptions: milestoneList, //adarsh
            isFurnitureDueDateDisabled: false, //adarsh
            isFirst: true,
            totalFurnitureAmount: furnitureRecord.selectedFurniturePackageDetails.Price__c,
            totalFurnitureAmountAfterDiscount: furnitureRecord.discountedPrice,
            furnitureVAT: furnitureRecord.selectedFurniturePackageDetails.VAT__c,
            discountPercent: furnitureRecord.selectedFurniturePackageDetails.Discount__c,
            amount: this.calculateFurnitureAmount(furnitureRecord.discountedPrice,100),
            unitRecordId: recordId,
            paymentMilestoneName: milestoneList?.[0]?.label || ''
        }];

        this.unitFurniturePPMap.set(recordId, this.currentFurniturePaymentPlan);
        this.isLoading = false;
    }

    closeFurniturePaymentPlanModal(event) {
        this.showMainPage = true;
        this.showFurniturePPlan = false;
    }

    handleFurniturePaymentPlanFieldChange(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const field = event.target.dataset.field;
        const value = event.target.value;
        const updatedPlan = [...this.currentFurniturePaymentPlan];
        updatedPlan[index][field] = value;

        if (field === 'percentage') {
            updatedPlan[index].amount = this.calculateFurnitureAmount(updatedPlan[index].totalFurnitureAmountAfterDiscount, value);
        }

        if (field === 'dueType') {
            updatedPlan[index].paymentMilestone = '';
            updatedPlan[index].milestoneOptions = this.getFurnitureMilestonesForDueType(value); //adarsh
            updatedPlan[index].isFurnitureDueDateDisabled = value !== 'Date Based';
            updatedPlan[index].paymentMilestoneName = '';
        }

        if(field === 'paymentMilestone') {
            const selectedOption = updatedPlan[index].milestoneOptions.find(opt => opt.value === value);
            const selectedLabel = selectedOption ? selectedOption.label : '';
            updatedPlan[index].paymentMilestoneName = selectedLabel;
        }

        this.currentFurniturePaymentPlan = updatedPlan;
        this.updateTotalFurniturePercentage();
        this.prepareFurniturePaymentPlanJson();

    }

    // File Upload Handlers
    async handleFileUpload(event) {
        const uploadedFiles = event.detail.files;
        const contentVersionIds = uploadedFiles.map(file => file.contentVersionId);

        try {
            const fileSizes = await getUploadedFilesSize({ contentVersionIds });
            const FILE_SIZE_LIMIT_MB = 4;
            for (let file of uploadedFiles) {
                const fileSize = fileSizes[file.contentVersionId];
                const sizeInMB = parseFloat(fileSize.split(' ')[0]) / 1000;

                if (sizeInMB > FILE_SIZE_LIMIT_MB) {
                    throw new Error(`File ${file.name} exceeds ${FILE_SIZE_LIMIT_MB}MB limit`);
                }

                this.fileData.files.push({
                    filename: file.name,
                    fileType: file.mimeType,
                    contentVersionId: file.contentVersionId,
                    contentDocumentId: file.documentId
                });
            }

            this.fileData.hasFile = this.fileData.files.length > 0;
            this.showToast('Success', 'Files uploaded successfully', 'success');
        } catch (error) {
            this.showToast('Error', reduceErrors(error).join(', '), 'error');
        }
    }

    async handleFileInputChange(event) {
        const files = Array.from(event.target.files);
        if (!files.length) return;
        const FILE_SIZE_LIMIT_MB = 4;

        try {
            for (const file of files) {
                const sizeInMB = file.size / (1024 * 1024);
                if (sizeInMB >= FILE_SIZE_LIMIT_MB) {
                    throw new Error(`File ${file.name} exceeds ${FILE_SIZE_LIMIT_MB}MB limit`);
                }
    
                const base64 = await this.convertFileToBase64(file);
    
                const result = await uploadDocument({
                    base64,
                    filename: file.name,
                    recordId: this.recordId
                });
    
                this.fileData.files.push({
                    filename: file.name,
                    fileType: file.type,
                    contentVersionId: result.contentVersionId,
                    contentDocumentId: result.contentDocumentId
                });
            }
    
            this.fileData.hasFile = this.fileData.files.length > 0;
            this.showToast('Success', 'Files uploaded successfully', 'success');
    
        } catch (error) {
            this.showToast('Error', reduceErrors(error).join(', '), 'error');
        }
    }
    
    // Agency and Commission Handlers
    handleAgentCommissionPercentageChange(event) {
        this.der_data.Agent_Commission_Percentage__c = parseFloat(event.detail.value);
        if (event.detail.value && event.detail.value.split('.').length >= 2 && event.detail.value.split('.')[1].length > 2) {
            event.target.setCustomValidity("Invalid discount. Discount can only be upto 2 decimals.");
            this.discountError = true;
        } else {
            this.discountError = false;
            event.target.setCustomValidity(""); // Clears error if valid
        }
        event.target.reportValidity();
    }

    handleCommissionDiscountPercentageChange(event) {
        this.der_data.Commission_as_Discount_Percentage__c = parseFloat(event.detail.value);
        if (event.detail.value && event.detail.value.split('.').length >= 2 && event.detail.value.split('.')[1].length > 2) {
            event.target.setCustomValidity("Invalid discount. Discount can only be upto 2 decimals.");
            this.discountError = true;
        } else {
            this.discountError = false;
            event.target.setCustomValidity(""); // Clears error if valid
        }
        event.target.reportValidity();
    }

    handleUnregisteredAgencyChange(event) {
        this.der_data.Unregistered_Agency__c = event.detail.value;
        this.selectedAgencyName = event.detail.value;
    }

    handleRemarks(event) {
        this.der_data.RM_Remarks__c = event.target.value;
    }

    get commissionpayoutavailable() {
        let commision = this.der_data?.Agent_Commission_Percentage__c ? this.der_data.Agent_Commission_Percentage__c : 0;
        let commisionsubtract = this.der_data?.Commission_as_Discount_Percentage__c ? this.der_data.Commission_as_Discount_Percentage__c : 0;
        return commision - commisionsubtract;
    }
    @track createdLeadId;
    get showLeadCreationForm() {
        let toShow = !this.DualValueData.isUseExistingLeadbool && !this.DualValueData.isUseExistingCustomerbool && !this.createdLeadId;
        return toShow;
    }

    @track agencyType;
    async agencyLookupChangeHandler(event) {
        const selectedRecord = event.detail.selectedRecord;
        this.agencyType = '';
        if (selectedRecord) {
            let result = await getAgencyDetails({ agencyId: selectedRecord?.Id });
            if (result && result?.RecordType) {
                this.agencyType = result?.RecordType;
            }
            if (this.agencyType == 'Individual') {
                this.der_data.Agent_Commission_Percentage__c = 4;
            } else if (this.agencyType == 'Corporate') {
                this.der_data.Agent_Commission_Percentage__c = 6;
            }
            this.DualValueData.isAgentCommission = 'Yes';
            this.DualValueData.isAgentCommissionbool = true;
            this.der_data.Agency__c = selectedRecord.Id;
            this.selectedAgencyName = selectedRecord.Name;
            this.der_data.Unregistered_Agency__c = null;

            const unregisteredInput = this.template.querySelector('.unregistedAgency');
            if (unregisteredInput) {
                unregisteredInput.value = '';
                unregisteredInput.disabled = true;
            }
        } else {
            this.DualValueData.isAgentCommission = 'No';
            this.DualValueData.isAgentCommissionbool = false;
            this.der_data.Agent_Commission_Percentage__c = 0;
            this.der_data.Agency__c = null;
        }

        const unregisteredInput = this.template.querySelector('.unregistedAgency');
        if (unregisteredInput) {
            unregisteredInput.disabled = !!selectedRecord;
        }
    }

    // Add this wire adapter to fetch the account data
    @wire(getRecord, { recordId: '$accountId', fields: [MOBILE_NUMBER_FIELD, EMAIL_ADDRESS_FIELD] })
    accountRecord({ error, data }) {
        if (data) {
            // Extract the field values
            this.accountMobileNumber = getFieldValue(data, MOBILE_NUMBER_FIELD);
            this.accountEmailAddress = getFieldValue(data, EMAIL_ADDRESS_FIELD);

            // Store in der_data if needed
            if (!this.accountMobileNumber || !this.accountEmailAddress) {
                this.showToast(
                    'Warning',
                    'Please make sure that the account has mobile and email address',
                    'warning'
                );
            }

            console.log('Account Mobile:', this.accountMobileNumber);
            console.log('Account Email:', this.accountEmailAddress);
        } else if (error) {
            console.error('Error loading account details', error);
        }
    }


    // Lead and Customer Handlers
    accountLookupChangeHandler(event) {
        const selectedRecord = event.detail.selectedRecord;
        this.der_data.Account__c = selectedRecord?.Id;
        // Update accountId to trigger the wire adapter
        this.accountId = selectedRecord?.Id;

    }

    leadLookupChangeHandler(event) {
        const selectedRecord = event.detail.selectedRecord;
        this.der_data.Lead__c = selectedRecord?.Id;
    }

    handleLeadCreated(event) {
        this.leadCreationResult = event.detail.result;
        this.showPageTwo = true;
        this.showSubmitButton = true;
        this.showNextButton = false;
        this.createdLeadId = this.leadCreationResult;
        if (this.createdLeadId) {
            this.der_data.Lead__c = this.createdLeadId;
            this.DualValueData.isUseExistingLead = 'Yes';
            this.DualValueData.isUseExistingLeadbool = true;
        }
        // this.handleSubmit();
    }

    // Other Field Handlers
    handleTokenAmountChange(event) {
        this.der_data.Token_Amount_Number__c = parseFloat(event.detail.value);
    }

    handleModeOfPaymentChange(event) {
        this.der_data.Mode_of_payment__c = event.detail.value;
    }

    handleCloseCustomDiscount() {
        this.showCustomDiscount = false;
        this.showStdDiscount = this.isSTDDiscountEnabled && true;
        this.discount = 0;
        this.applyDiscount();
    }

    // Navigation and Form State Handlers
    handleDualValueDataChange(event) {
        const { name, value } = event.target;
        const boolValue = value === 'Yes';

        this.DualValueData[name] = value;
        this.DualValueData[`${name}bool`] = boolValue;

        this.handleSpecificFieldChanges(name, boolValue);
    }

    handleChange(event) {
        this.der_data.Campaign__c = event.detail.campaignId
    }

    handleSpecificFieldChanges(fieldName, boolValue) {
        switch (fieldName) {
            case 'isDiscountApply':
                if (!boolValue) {
                    this.discount = 0;
                    this.applyDiscount();
                } else {
                    if (!this.isSTDDiscountEnabled) {
                        this.showCustomDiscount = true;
                        this.showStdDiscount = false;
                    }
                }
                break;
            case 'isUseExistingLead':
                // this.showSubmitButton = boolValue;
                if(!boolValue){
                    this.der_data.Lead__c = '';
                }
                break;
            case 'isPOPApplied':
                this.der_data.Proof_of_Payment__c = boolValue ? 'Yes' : 'No';
                break;
            case 'isAgencyExist':
                if (!boolValue) {
                    this.der_data.Agency__c = null;
                    this.der_data.Unregistered_Agency__c = null;
                    this.selectedAgencyName = '';
                }
                break;
            case 'isAgentCommission':
                this.der_data.Agent_Commission__c = boolValue ? 'Yes' : 'No';
                break;
            case 'isCommissionGivenAsDiscount':
                if (!boolValue) {
                    this.der_data.Commission_as_Discount_Percentage__c = null;
                }
                break;
        }
    }

    handleNext() {
        if (this.validatePageOne()) {
            this.showPageOne = false;
            this.showPageTwo = true;
            this.showNextButton = false;
            this.showSubmitButton = true;
            this.showSummary = true;
            this.handleUnitFurniturePPAtNext(); //adarsh
        }
    }

    handlePrevious() {
            this.showPageTwo = false;
            this.showPageOne = true;
            this.showNextButton = true;
            this.showSubmitButton = false;
            this.showSummary = false;
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('createdercancel'));
        this.dispatchEvent(new CustomEvent('close'));
    }

    // Form Validation Methods
    validatePageOne() {
        let fgrError = false;
        if (this.DualValueData.isPaymentPlanChangedbool && this.isFGRPPlan && !this.fgrRecordId) fgrError = true;
        if (fgrError) {
            this.showToast('Error', 'Please fill the details of the recipient of the FGR', 'error');
            return false;
        }
        const isValid = [...this.template.querySelectorAll('lightning-input, lightning-combobox')]
            .reduce((valid, inputField) => {
                inputField.reportValidity();
                return valid && inputField.checkValidity();
            }, true);

        if (!isValid) {
            this.showToast('Error', 'Please fill in all required fields', 'error');
        }

        return isValid;
    }

    validatePageTwo() {
        if (this.DualValueData.isPOPAppliedbool && !this.fileData.hasFile) {
            this.showToast('Error', 'Please upload proof of payment documents', 'error');
            return false;
        }

        if (this.DualValueData.isUseExistingLeadbool && !this.der_data.Lead__c) {
            this.showToast('Error', 'Please select a lead', 'error');
            return false;
        }

        // Validate commission percentages if agency exists
        if (this.DualValueData.isAgencyExistbool && this.DualValueData.isAgentCommissionbool) {
            const agentCommission = this.der_data.Agent_Commission_Percentage__c;
            const discountCommission = this.der_data.Commission_as_Discount_Percentage__c;

            if (agentCommission == null) {
                this.showToast('Error', 'Please enter Agent Commission Percentage', 'error');
                return false;
            }

            if (this.DualValueData.isCommissionGivenAsDiscountbool) {
                if (discountCommission == null) {
                    this.showToast('Error', 'Please enter Commission as Discount Percentage', 'error');
                    return false;
                }

                if (discountCommission > agentCommission) {
                    this.showToast('Error', 'Commission as Discount cannot be greater than Agent Commission', 'error');
                    return false;
                }
            }
        }

        return true;
    }

    // Submit Handler
    async handleSubmit() {
        if (this.isPaymentPlanModified && this.isPercentageError) {
            this.showToast('Error', 'Please correct payment plan percentage total before submitting', 'error');
            return;
        }

        if (!this.validatePageTwo()) {
            return;
        }

        //adarsh
        if(!this.validateSalesManagerDetails()){
            return;
        }

        try {
            this.isLoading = true;

            const derData = {
                ...this.der_data,
                List_of_Units__c: this.listOfUnitsStr,
                Lead__c: this.leadCreationResult || this.der_data.Lead__c,
                Modified_Payment_Plan_Json__c: this.isPaymentPlanModified ?
                    this.der_data.Modified_Payment_Plan_Json__c : null
            };

            if (this.isDPSplit) {
                derData.Original_DP_Percentage__c = this.originalDPPercentage;
            }
            //MS V1
            derData.Original_DP_Percentage__c = this.originalDpPercent; 
            derData.DP_Split__c = this.dpSplitFinalValue;
            derData.DP_Split_Percentage__c = this.dpPercent;

            const derUnits = this.unitsCopy.map(unit => ({
                Inventory__c: unit.Id,
                Furniture_Package__c: unit.selectedFurniture,
                Payment_Plan__c: this.paymentplan,
                Requested_Price__c: unit.sellingPrice,
                List_Price__c: unit.Unit_Price_Number__c,
                Furniture_Price_After_Discount__c: unit.Furniture_Price_After_Discount__c, //adarsh
                Furniture_Payment_Plan_JSON__c: unit.Furniture_Payment_Plan_JSON__c //adarsh
            }));
            console.log('derUnits ==>', JSON.stringify(derUnits));
            const contentDetails = {
                docIds: this.fileData.files.map(file => file.contentDocumentId),
                versionIds: this.fileData.files.map(file => file.contentVersionId),
                additionalDocIds: this.additionalFileData.files.map(file => file.contentDocumentId),
                additionalVersionIds: this.additionalFileData.files.map(file => file.contentVersionId)
            };

            const result = await processSubmit({
                der: derData,
                der_units: derUnits,
                contentDocIds: contentDetails.docIds,
                contentVersionIds: contentDetails.versionIds,
                additionalDocIds: contentDetails.additionalDocIds,
                additionalVersionIds: contentDetails.additionalVersionIds,
                fgrId: this.fgrRecordId
            });
            
            this.showToast('Success', 'Deal Exception Request Created', 'success');
            this.navigateToRecord(result);
        } catch (error) {
            this.showToast( 'Error', 'DER Submission failed: ' + reduceErrors(error).join(', '), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // Navigation Methods
    navigateToRecord(recordId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId,
                objectApiName: 'Deal_Exception_Request__c',
                actionName: 'view'
            }
        });
    }

    redirectToUnitHandler(event) {
        const unitId = event.currentTarget.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: unitId,
                objectApiName: 'Inventory__c',
                actionName: 'view'
            }
        });
    }

    // Utility Methods
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant,
                mode: 'dismissible'
            })
        );
    }

    handleError(message, error) {
        console.error(message, error);
        this.showToast(
            'Error',
            error.message || 'An unexpected error occurred',
            'error'
        );
    }

    getMilestonesForDueType(dueType) {
        return this.milestonesByType[dueType] || [];
    }

    //adarsh
    getFurnitureMilestonesForDueType(dueType) {
        return this.furnitureMilestonesByType[dueType] || [];
    }

    //adarsh
    calculateFurnitureAmount(furniturePrice, percentage) {
        return (parseFloat(percentage) / 100) * (furniturePrice || 0);
    }

    calculateAmount(percentage) {
        return (parseFloat(percentage) / 100) * (this.unitsCopy?.[0]?.Unit_Price_Number__c || 0);
    }

    handleAdditionalFileUpload(event) {
        const uploadedFiles = event.detail.files;
        const contentVersionIds = uploadedFiles.map(file => file.contentVersionId);

        try {
            getUploadedFilesSize({ contentVersionIds })
                .then(fileSizes => {
                    for (let file of uploadedFiles) {
                        const fileSize = fileSizes[file.contentVersionId];
                        const sizeInMB = parseFloat(fileSize.split(' ')[0]) / 1000;

                        if (sizeInMB > FILE_SIZE_LIMIT) {
                            throw new Error(`File ${file.name} exceeds ${FILE_SIZE_LIMIT}MB limit`);
                        }

                        this.additionalFileData.files.push({
                            filename: file.name,
                            fileType: file.mimeType,
                            contentVersionId: file.contentVersionId,
                            contentDocumentId: file.documentId
                        });
                    }

                    this.additionalFileData.hasFile = this.additionalFileData.files.length > 0;
                    this.showToast('Success', 'Additional files uploaded successfully', 'success');
                })
                .catch(error => {
                    this.handleError('File upload error', error);
                });
        } catch (error) {
            this.handleError('File upload error', error);
        }
    }

    async handleAdditionalFileInputChange(event) {
        const files = event.target.files;
        if (!files.length) return;
    
        const FILE_SIZE_LIMIT_MB = 4; 
        this.additionalFileData.files = this.additionalFileData.files || [];
    
        for (let file of files) {
            const sizeInMB = file.size / 1024 / 1024;
            if (sizeInMB >= FILE_SIZE_LIMIT_MB) {
                this.showToast('Error', `File "${file.name}" exceeds ${FILE_SIZE_LIMIT_MB} MB limit`, 'error');
                continue; 
            }
    
            try {
                const base64 = await this.convertFileToBase64(file);
                const result = await uploadDocument({
                    base64,
                    filename: file.name,
                    recordId: null,
                    docType: null
                });
    
                this.additionalFileData.files.push({
                    filename: file.name,
                    fileType: file.type,
                    contentVersionId: result.contentVersionId,
                    contentDocumentId: result.contentDocumentId
                });

                
                this.additionalFileData.hasFile = this.additionalFileData.files.length > 0;
            
                if (this.additionalFileData.hasFile) {
                    this.showToast('Success', 'Additional files uploaded successfully', 'success');
                }

            } catch (error) {
                this.showToast('Error', reduceErrors(error).join(', '), 'error');
            }
        }

    }
    
    
    
    convertFileToBase64(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => resolve(reader.result.split(',')[1]);
            reader.onerror = error => reject(error);
            reader.readAsDataURL(file);
        });
    }
    

    handleRemoveAdditionalinputFile(event) {
        const docId = event.target.dataset.id;
        let contentDocumentToDelete = [];
        contentDocumentToDelete.push(docId);
        if (docId) {
           deleteDocsOnServer({ "contentDocumentIdList": contentDocumentToDelete })
                .then(() => {
                    this.additionalFileData.files = this.additionalFileData.files.filter(file => file.contentDocumentId !== docId);
                    this.additionalFileData.hasFile = this.additionalFileData.files.length > 0;

                    this.showToast('Success', 'File removed successfully', 'success');
                })
                .catch(error => {
                    this.showToast('Error', error.body ? error.body.message : error.message, 'error');
                });
        }
    }

    handleRemoveinputFile(event) {
        const docId = event.target.dataset.id;
        let contentDocumentToDelete = [];
        contentDocumentToDelete.push(docId);
        if (docId) {
           deleteDocsOnServer({ "contentDocumentIdList": contentDocumentToDelete })
                .then(() => {
                    this.fileData.files = this.fileData.files.filter(file => file.contentDocumentId !== docId);
                    this.fileData.hasFile = this.fileData.files.length > 0;

                    this.showToast('Success', 'File removed successfully', 'success');
                })
                .catch(error => {
                    this.showToast('Error', error.body ? error.body.message : error.message, 'error');
                });
        }
    }


    // Method to handle file removal
    handleRemoveAdditionalFile(event) {
        const documentIdToRemove = event.target.dataset.id;
        this.additionalFileData.files = this.additionalFileData.files.filter(
            file => file.documentId !== documentIdToRemove
        );
        this.additionalFileData.hasFile = this.additionalFileData.files.length > 0;
    }

    //adarsh
    @track managerDetails;
    async getManagerDetails() {
        getSalesManagerDetails({ salesExecutiveId: userId })
            .then(result => {
                if (result) {
                    this.managerDetails = result;
                }
            })
            .catch(error => {
                console.error('Error fetching manager', error);
            });
    }

    //adarsh
    validateSalesManagerDetails() {
        if (this.managerDetails.salesManagerName && !this.managerDetails.salesManagerActive) {
            this.showToast('Error', 'Sales Manager is not active', 'Error');
            return false;
        }
        if (this.managerDetails.salesVPName && !this.managerDetails.salesVPActive) {
            this.showToast('Error', 'Sales VP is not active', 'Error');
            return false;
        }
        if (this.managerDetails.salesCSOName && !this.managerDetails.salesCSOActive) {
            this.showToast('Error', 'CSO is not active', 'Error');
            return false;
        }
        return true;
    }
}