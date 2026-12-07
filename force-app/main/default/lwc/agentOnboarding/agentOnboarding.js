import { LightningElement, track, wire, api } from 'lwc';
import THANKYOU_LOGO from '@salesforce/resourceUrl/Thank_You_Logo';
import HEADER_LOGO from '@salesforce/resourceUrl/agencyonboargheader';
import { getObjectInfo, getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import NO_OF_PARTNERS_FIELD from '@salesforce/schema/Agency_Onboarding__c.Number_Of_Partners__c';
import COUNTRY_FIELD from '@salesforce/schema/Agency_Onboarding__c.Country1__c'; // added by Kirti
import CITY_FIELD from '@salesforce/schema/Agency_Onboarding__c.Cities__c';// commented by Kirti
import { deleteRecord } from 'lightning/uiRecordApi';
import insertAgentOnboarding from '@salesforce/apex/AgentOnboardingController.insertAgentOnboarding';
import insertBankDetailsUpdate from '@salesforce/apex/AgentOnboardingController.insertBankDetailsUpdate';
import AGENT_ONBOARDING_OBJ from '@salesforce/schema/Agency_Onboarding__c';
import sendVerificationOtp from '@salesforce/apex/AgentOnboardingTriggerHandler.sendOtpMail';
import pickListValueDynamically from '@salesforce/apex/AgentOnboardingController.pickListValueDynamically';
import checkEmail from '@salesforce/apex/AgentOnboardingController.checkEmail';
import generateCaptchaCode from '@salesforce/apex/AgentOnboardingController.generateCaptchaCode';
import getAgentDetails from '@salesforce/apex/AgentOnboardingController.getAgentDetails';
import bankDetails from '@salesforce/apex/AgentOnboardingController.bankDetails';
import nocDetails from '@salesforce/apex/AgentOnboardingController.nocDetails';
import getBanks from '@salesforce/apex/AgentOnboardingController.getBanks';
import vatDetails from '@salesforce/apex/AgentOnboardingController.vatDetails';
//import callSharepointFileCreationEndpoint from '@salesforce/apex/AgentOnboardingController.callSharepointFileCreationEndpoint';
import getAgencyEmpDetails from '@salesforce/apex/AgentOnboardingController.getAgencyEmpDetailsById';
import checkDuplicate from '@salesforce/apex/AgentOnboardingController.checkDuplicates';
import checkDuplicatesScreen2 from '@salesforce/apex/AgentOnboardingController.checkDuplicatesScreen2';
import updateDocuments from '@salesforce/apex/AgentOnboardingController.updateDocuments';
import deleteDocument from '@salesforce/apex/AgentOnboardingController.deleteDocument';
// import getOnboardingDocuments from '@salesforce/apex/AgentOnboardingController.getOnboardingDocuments';
import uploadFile from '@salesforce/apex/AgentOnboardingController.uploadFile';
import fetchDocuments from '@salesforce/apex/AgentOnboardingController.fetchDocuments';
import { NavigationMixin } from 'lightning/navigation';
import LightningAlert from 'lightning/alert';
import sendReqSubmittedEmail from '@salesforce/apex/AgentOnboardingTriggerHandler.sendReqSubmittedEmail';
import getAgencyAccountManagers from '@salesforce/apex/AgentOnboardingController.getAgencyAccountManagers';

export default class AgentOnboarding extends NavigationMixin(LightningElement) {

    @api reqNum;
    @track companyLogo;
    @track headerLogo;
    @track buildingLogo;
    @track thankyouLogo;
    @track cityOptions = [];
    @track roleOptions = [];
    @track idTypeOptions = [];
    @track showAgentOnboarding = true;
    @track showUpdateBankDetails = false;
    @track showScreen1 = true;
    @track showScreen2 = false;
    @track showScreen3 = false;
    @track showScreen4 = false;
    @track showScreen5 = false;
    @track hasBank = true;
    @track hasIBAN = false;
    @track showPrevBtn = false;
    @track showSubmitBtn = false;
    @track RERARequired = false;
    @track showSpinner = false;
    @track showSubmittedScreen = false;
    @track showOtpScreen = true;
    @track showOtpSection = false;
    @track showAgencyOtpSection = false;
    @track showToastBar = false;
    @track showFileName = false;
    @track VATRequired = false;
    @track toastType;
    @track toastMessage;
    @track toastIcon;
    @track agencyName;
    @track agencyAccountManagerName;
    @track tradeLicense;
    @track tradeLicenseExpiry;
    @track companyEmail;
    @track companyPhone;
    @track reraNumber;
    @track reraregistration;
    @track fname;
    @track lName;
    @track trn = '';
    @track idNumber;
    @track idExpiry;
    @track signMobile;
    @track signEmail;
    @track role;
    @track add1;
    @track add2;
    @track country = 'United Arab Emirates';
    @track isCountryUAE = true
    @track city = '';
    @track bankName;
    @track bankAccNum = '';
    @track BenfName;
    @track IbanNum = '';
    @track branchName;
    @track swiftCode;
    @track poBox;
    @track passport;
    @track passportExpiry;
    @track companyRera;
    @track companyReraExpiry='';
    @track trnNumber;
    @track bankAdd;
    @track bankCity;
    @track currency = 'AED';
    @track vatFile;
    @track visaFile;
    @track salesPerson;
    today;
    @track tradeLicenseFileName;
    @track ReraCard;
    @track bankAccountDoc;
    @track emiratesFile;
    @track passportFile;
    @track RERAFileName;
    @track RERADisabled = true;
    @track haveTrn = false;
    @track showUpdateAgentDetails = false;
    @track showScreen6 = false;
    @track isShowModal = false;
    @track bankDetails = false;
    @track agentRecToInsert = {};
    @track countryOptions = [];
    @track filesToUpload = [];
    @track trnOptions = [];
    @track currecyOptions = [];
    @track countryCodeOptions = [];
    @track agencyTypeOptions = []
    @track agencySubTypeOptions = []
    @track filteredDepPicklistOpts = []
    @track filteredDocuments = []
    @track isAgentTypeSelected = false
    @track agencySubType
    @track recordType = 'Agent Onboarding'
    @track agentOnboardingId;
    @track showAgencyOtpScreen = true;
    //agentOnboardingId2 = 'a1VOt0000038MHlMAM'
    nationalFile;
    @track compcountryCode = 'United Arab Emirates: 971';
    @track signCountryCode = 'United Arab Emirates: 971';
    @track termsConditions = false;
    @track captchaCodeGenerated;
    @track captchVerified = false;
    @track invalidCaptcha = false;
    @track captchaCodeEntered = '';
    @track enableSubmitBtn = true;
    @track regNum;
    @track haveUrlReqNum = false;
    @track showFilePreview = false;
    @track blobUrl;
    @track tabName = 'onboarding';
    @track savedBenfName;
    @track savedSwiftCode;
    @track savedIbanNum;
    @track savedBankAccNo;
    @track savedBranchName;
    @track savedBankName;
    @track savedTradeLicense;
    @track savedtradeLicenseExpiry;
    @track savedcompanyEmail;
    @track savedcountryCode;
    @track savedcompanyPhone;
    @track savedcompanyRera;
    @track savedcompanyReraExpiry='';
    @track savedadd1;
    @track savedadd2;
    @track savedcountry;
    @track savedcity;
    @track savedpoCode;
    @track solePropeirateryOptions = [];
    @track solePropeiratery;
    @track tradeCategoryOptions = [];
    @track tradeCategory;
    // @track agencyTypeOptions = [];
    @track isCorporate = false;
    @track agencyType;
    @track agentInfo = 'Agent Information';
    @track showWarningpopup = false;
    @track fileUploaded = [];
    @track fileSizeMb;
    @track fileNames = []
    @track uploadedFiles = []
    @track fileData = []
    @track docIds = []
    @track cityFieldData = []
    @track isScreen3Click = false
    @track fileCount = 0; // Added by Manoj
    @track isEmailField = true
    @track disableTRN = false;
    @track isCompany = true; // Added by Kirti
    @track nationalId;
    @track nationality='United Arab Emirates';
    @track nationalIdExpiry;
    @track nationalityOptions = []
    @track isReadonly = true;
    @track visaNo;
    @track visaExpiry
    @track placeholder = '';
    @track IbanRequired = true;
    @track passportEntered;
    @track agencyTypeSelectedonScreenFive = 'Corporate';
    @track agencyTypeSelectedValueonScreenFive= false;// Added by now kirti
    @track showScreenFiveSelected = true; // Added now Kirti
    @track disableEmirates = true;
    @track isUAELocal = false;
    @track isAgencyTypeIndividual = false;
    @track brokerRERARegistered;
    @track agencyTypeSelectedForBankDetail = 'Corporate';;
    @track agencyTypeSelectedForBankDetailIndividual = false;// Added now Kirti
    @track showScreenFiveBankDetail = true; // added now kirti
    @track reraName;
    @track isCompanyDisabled=false
    @track poBoxPattern = '[0-9]*'
    @track tradeCategoryOptionsFiltered=[]
    @track bankIbanInfo={label:'IBAN Number(23 digits for UAE)',maxlength : 23}
    @track bankCountryOptions=[]
    @track bankCountryValue = 'United Arab Emirates'
    @track isInternational=false
    @track phoneMaxLength = '9';
    @track selectedBankDocValue=''
    @track cancelledChequeCopy=true
    @track SOA=true
    @track savedBankCountryValue= ''
    @track isAgencyTypeRERA=false
    @track bankAvaliability=false
    @track bankAvaliabilityCheck= false
    @track isDuplicate = false
    trackPropertiesCorporate = ['agencyName','agencyAccountManagerName','tradeLicense','tradeLicenseExpiry','companyEmail','companyAlternateEmail1','companyAlternateEmail2','companyPhone','salesPerson','add1','add2','poBox','companyRera','companyReraExpiry','trn','trnNumber','compcountryCode','country','bankName','bankAccNum','BenfName','IbanNum','swiftCode','branchName','bankAdd'] ;
    trackPropertiesIndividual = ['agencyAccountManagerName','fname','lName','salesPerson','companyEmail','add1','add2','companyPhone','idNumber','idExpiry','visaNo','visaExpiry','nationalId','nationalIdExpiry','passport','passportExpiry','signMobile','signEmail','role','reraNumber','reraregistration','bankName','bankAccNum','BenfName','IbanNum','swiftCode','branchName','bankAdd'];
    options = [
        { label: 'Sole Proprietary', value: 'Sole Proprietary' },
        { label: 'Partnership', value: 'Partnership' },
    ];

    AgencyTypeOptions = [
        { label: 'Corporate', value: 'Corporate' },
        { label: 'Individual', value: 'Individual' },
    ];
    optionsBankDoc = [
        { label: 'Cancelled Cheque Copy', value: 'Cancelled Cheque Copy' },
        { label: 'SOA', value: 'SOA' },
    ];

    @track AgencyTypeSelectedValue = 'Corporate';
    @track selectedValue = ''
    @track documents = []
    @track documentsCopy = []

    uploadeFilesData = []
    get acceptedFormats() {
        return ['.doc, .docx, .pdf, .jpg, .png'];
    }


    @wire(getObjectInfo, { objectApiName: AGENT_ONBOARDING_OBJ })
    objectInfo

    @track bankAccountAvailability = ''; // Value of the picklist
    @track isMandatory = false; // Determines if fields are required

    // Options for "Bank Account Availability"
    get bankAccountAvailabilityOptions() {
        return [
            { label: 'Yes', value: 'Yes' },
            { label: 'No', value: 'No' }
        ];
    }


    // @wire(getOnboardingDocuments)
    // onboardingDocs({ data, error }) {
    //     if (data) {
    //         //console.log('data-->', JSON.stringify(data))
    //         this.documents = data.map(ele => {
    //             return { ...ele, file: {}, hasFile: false, hasBankFile: ele.Label == 'Bank Confirmation Letter with Signature' ? true : false, hasVatFile: ele.Label == 'VAT Declaration' ? true : false, isRequired: ele.Label == 'Other Documents' ? false : true, haveVatCertificate: ele.Label == 'VAT Certificate' ? true : false }
    //         })
    //         //console.log('this.documents-->', JSON.stringify(this.documents))
    //     } else if (error) {
    //         console.log(error)
    //     }
    // }

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: COUNTRY_FIELD })
    countryFieldInfo({ data, error }) {
        if (data) { 
            console.log('Data countryOptions', JSON.stringify(data))
            this.countryOptions = data.values.map(ele => {
                return { label: ele.label, value: ele.value }
            });
            console.log('countryOptions', JSON.stringify(this.countryOptions))
        } else if (error) {
            console.log('country error',error)
        }

    }

    @track NoOfPartnersOptions = [];
    // @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: NO_OF_PARTNERS_FIELD })
    // NoOfPartnersOptions({ data, error }) {
    //     if (data) {
    //         console.log('Data NoOfPartnersOptions', JSON.stringify(data))
    //         this.NoOfPartnersOptions = data.values.map(ele => {
    //             return { label: ele.label, value: ele.value }
    //         });
    //         console.log('NoOfPartnersOptions', JSON.stringify(this.NoOfPartnersOptions))
    //     } else if (error) {
    //         console.log('NoOfPartnersOptions error',error)
    //     }
    // }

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


    @wire(fetchDocuments, { recordType: '$recordType', agencySubType: '$agencySubType' })
    //@wire(fetchDocuments,{recordType:'Agent Onboarding',agencySubType:'Real Estate Company - Dubai - (RERA Registered)',tradeLicCategory:'Dubai Economy Department',hasBank:'$hasBank'})
    onboardingDocs({ data, error }) {
        if (data) {
            //console.log('data-->', JSON.stringify(data))
            this.documents = data.map(ele => {
                return {
                    ...ele, hasFile: false,
                    hasBankFile: ele.Document_Type__c == 'Bank Letter' || ele.Document_Type__c == 'Company Bank Letter' ? true : false,
                    hasVatFile: ele.Document_Type__c == 'VAT Declaration' ? true : false,
                    hasNOCFile: ele.Document_Type__c == 'NOC - BANK ACCOUNT' ? true : false,
                    file: {}
                }
            })
            this.documentsCopy = this.documents
            console.log('documents-->', JSON.stringify(this.documents))
        } else if (error) {
            console.log(error)
        }
    }

    // handelChangeHasBank(event){
    //     this.hasBank = event.target.checked;
    // }

    handleAvailabilityChange(event) {
        this.bankAccountAvailability = event.detail.value;
        if (event.detail.value === 'Yes') {
             this.hasBank = true 
             this.bankAvaliability = false
             this.bankAvaliabilityCheck = true
            this.bankDetails = false;
            this.isMandatory =true ; // Make fields mandatory if "Yes"
            this.template.querySelectorAll('.bankfield').forEach(element => {
                element.classList.add('validate');
            })
            this.applyFilters(this.hasBank,this.haveTrn,this.hasIBAN,this.cancelledChequeCopy,this.SOA);
            // this.documents = this.documents.filter(doc => doc.Document_Type__c !== 'NOC');

        } else if (event.detail.value === 'No') {
            this.bankAvaliability = true
            this.bankAvaliabilityCheck = false
             this.hasBank = false
             this.IbanNum=''
             this.currency=''
             this.bankCountryValue=''
            this.bankDetails = true;
            this.isMandatory =false;
            this.template.querySelectorAll('.bankfield').forEach(element => {
                if (element.classList.contains('validate')) {
                    element.classList.remove('validate');
                }
            })
            this.applyFilters(this.hasBank,this.haveTrn,this.hasIBAN,this.cancelledChequeCopy,this.SOA);
            // const documentTypesToRemove = [
            //     'IBAN Letter',
            //     'Company Bank Letter',
            //     'SOA',
            //     'Cancelled Cheque Copy',
            //     'Bank Letter'
            // ];

            // // Filter out the documents with the specified Document_Type__c values
            // this.documents = this.documents.filter(
            //     doc => !documentTypesToRemove.includes(doc.Document_Type__c)
            // );
        }

    }

    @track bankNameOptions = [];
    @track BanksData = [];
    @track  bankBranchOptions = [];
    @track userList = [];
    @track agencyAccManagers = [];
    connectedCallback() {

        const queryString = window.location.search;
        const urlParams = new URLSearchParams(queryString);
        this.reqnum = urlParams.get('reqnum');
        this.today = new Date().toISOString().slice(0, 10);
        this.thankyouLogo = THANKYOU_LOGO;
        this.headerLogo = HEADER_LOGO;
        this.generateCaptchaCode();
        this.getPicklistValues({ 'sobjectType': 'Agency_Onboarding__c' }, 'TRN__c');
        //this.getPicklistValues({ 'sobjectType': 'Agency_Onboarding__c' }, 'City__c');
        this.getPicklistValues({ 'sobjectType': 'Agency_Onboarding__c' }, 'Role__c');
        this.getPicklistValues({ 'sobjectType': 'Agency_Onboarding__c' }, 'Currency__c');
        this.getPicklistValues({ 'sobjectType': 'Agency_Onboarding__c' }, 'Nationality__c');
        this.getPicklistValues({ 'sobjectType': 'Agency_Onboarding__c' }, 'Country_Code__c');
        this.getPicklistValues({ 'sobjectType': 'Agency_Onboarding__c' }, 'Sole_Propeiratery__c');
        this.getPicklistValues({ 'sobjectType': 'Agency_Onboarding__c' }, 'Company_Trade_License_Registration_Type__c');
        this.getPicklistValues({ 'sobjectType': 'Agency_Onboarding__c' }, 'Agency_Type__c');
        this.getPicklistValues({ 'sobjectType': 'Agency_Onboarding__c' }, 'Agency_Sub_Type__c');
        this.getPicklistValues({ 'sobjectType': 'Agency_Onboarding__c' }, 'Number_Of_Partners__c');
        this.getPicklistValues({ 'sobjectType': 'Agency_Onboarding__c' }, 'Bank_Country__c');
        console.log('Req Num from url::' + this.reqNum);
        this.applyFilters(this.hasBank,this.haveTrn,this.hasIBAN,this.cancelledChequeCopy,this.SOA);
        if (this.reqNum != null && this.reqNum != undefined && this.reqNum != '') {
            this.haveUrlReqNum = true;
        } else {
            this.haveUrlReqNum = false;
        }

        getBanks()
            .then(result => {
                this.BanksData = result;
                this.bankNameOptions = result.map(item => {
                    return { label: item.BankName__c, value: item.Id };
                });
            })

        getAgencyAccountManagers()
        .then(result => {
                this.userList = result;
                this.agencyAccManagers = result.map(item => {
                    return { label: item.Name, value: item.Id };
                });
            })
    }
    get internationalClient(){
        return (this.agentRecToInsert['Agency_Sub_Type__c'] == 'International Company' ||
                this.agentRecToInsert['Agency_Sub_Type__c'] == 'INDIVIDUAL INTERNATIONAL') ? true : false;
    }
    get uaeClient(){
        return (this.agentRecToInsert['Agency_Sub_Type__c'] == 'International Company' ||
                this.agentRecToInsert['Agency_Sub_Type__c'] == 'INDIVIDUAL INTERNATIONAL') ? false : true;
    }
    get bankLetter(){
        return (this.agentRecToInsert['Agency_Sub_Type__c'] == 'International Company' ||
                this.agentRecToInsert['Agency_Sub_Type__c'] == 'INDIVIDUAL INTERNATIONAL') ? 'Bank Letter' : 'IBAN Letter (Bank Letter)';      
    }
    get tradeNumber(){
        return (this.agentRecToInsert['Agency_Sub_Type__c'] == 'International Company') ? 'Company Registration Number' : 'Trade License Number';      
    }
    get registrationExpiryDate(){
        return (this.agentRecToInsert['Agency_Sub_Type__c'] == 'International Company') ? 'Company Registration Expiry Date' : 'Trade License Expiry Date';      
    }

    getPicklistValues(objName, fieldName) {
        pickListValueDynamically({ customObjInfo: objName, selectPicklistApi: fieldName })
            .then(result => {
                console.log('===>result' + JSON.stringify(result));
                if (fieldName == 'TRN__c') {
                    this.trnOptions = result;
                }
                if (fieldName == 'Nationality__c') {
                    this.nationalityOptions = result;
                }
                if (fieldName == 'Role__c') {
                    this.roleOptions = result;
                }
                if (fieldName == 'Currency__c') {
                    this.currecyOptions = result;
                }
                // if (fieldName == 'Country1__c') {
                //     this.countryOptions = result;
                // }
                if (fieldName == 'Country_Code__c') {
                    this.countryCodeOptions = result;
                }
                if (fieldName == 'Sole_Propeiratery__c') {
                    this.solePropeirateryOptions = result;
                }
                if (fieldName == 'Company_Trade_License_Registration_Type__c') {
                    this.tradeCategoryOptions = result;
                }
                if (fieldName == 'Agency_Type__c') {
                    this.agencyTypeOptions = result;

                }
                if (fieldName == 'Agency_Sub_Type__c') {
                    this.agencySubTypeOptions = result;
                    console.log('this.agencySubTypeOptions' + JSON.stringify(this.agencySubTypeOptions));
                    if (this.AgencyTypeSelectedValue === 'Corporate') {
                        this.isAgencyTypeIndividual = false;
                        this.signatoryMobileLabel = 'Signatory Mobile';
                        this.signatoryEmailLabel = 'Signatory Email';
                        this.options = [
                            { label: 'Sole Proprietary', value: 'Sole Proprietary' },
                            { label: 'Partnership', value: 'Partnership' },
                        ];
                        this.filteredDepPicklistOpts = this.agencySubTypeOptions.filter(option => option.value != 'INDIVIDUAL INTERNATIONAL' && option.value != 'INDIVIDUAL UAE (NATIONAL OR RESIDENT)');
                    }
                }
                if(fieldName == 'Number_Of_Partners__c'){
                    this.NoOfPartnersOptions = result;
                }
                if(fieldName == 'Bank_Country__c'){
                    this.bankCountryOptions = result;
                }
            })
            .catch(err => {
                console.log(':::error in picklist' + JSON.stringify(err));
            });
    }

    get innerClass() {
        return 'slds-icon_container slds-icon-utility-' + this.toastType + ' slds-m-right_small slds-no-flex slds-align-top';
    }

    get outerClass() {
        return 'slds-notify slds-notify_toast slds-theme_' + this.toastType;
    }

    handleAgencyTypeChangeOnScreen(event){
        console.log(event.target.value);
        this.agencyTypeSelectedonScreenFive = event.target.value;
        this.agentUpdatesToInsert['Agency_Type__c'] = event.target.value;
        console.log(event.target.value);
        if(this.agencyTypeSelectedonScreenFive === 'Individual'){
            this.agencyTypeSelectedValueonScreenFive = true;
            this.showScreenFiveSelected = true;
            this.passportEntered='';
            this.emailEntered='';
            this.tradeLicenseEntered='';
            this.showNoOfPartners = false;
        }else{
            this.agencyTypeSelectedValueonScreenFive = false;
            this.showScreenFiveSelected = true;
            this.passportEntered='';
            this.emailEntered='';
            this.tradeLicenseEntered='';
            this.showNoOfPartners=false
        }
        //this.showAgencyOtpScreen = false; 
        this.otpEntered = '';
        this.generatedOTP='';
        this.showAgencyOtpSection = false;

    }
    handleAgencyTypeChangeForBankDetail(event){
        console.log(event.target.value);
        this.agencyTypeSelectedForBankDetail = event.target.value;
        this.bankUpdatesToInsert['Agency__c'] = event.target.value;
        console.log(event.target.value);
        if(this.agencyTypeSelectedForBankDetail === 'Individual'){
            this.agencyTypeSelectedForBankDetailIndividual = true;
            this.showScreenFiveBankDetail = true;

        }else{
            this.agencyTypeSelectedForBankDetailIndividual = false;
            this.showScreenFiveBankDetail = true;
        }
        this.showOtpSection = false;
        this.otpEntered='';
        this.generatedOTP='';

    }

    handleAgencyTypeChange(event) {
        console.log(this.trackPropertiesCorporate);
        
        this.AgencyTypeSelectedValue = event.target.value;
        console.log('ina--', this.AgencyTypeSelectedValue)
        console.log('this.agencySubTypeOptions--', JSON.stringify(this.agencySubTypeOptions))
        this.isAgentTypeSelected = false
        this.agencyType = event.target.value
        this.filteredDepPicklistOpts = []
        this.companyRera = ''
        this.companyReraExpiry = ''
        this.reraNumber = ''
        this.reraregistration = ''
        //this.agencySubType=''
        if (this.AgencyTypeSelectedValue === 'Corporate') {
            console.log('-- inside--')
            this.trackPropertiesCorporate.forEach(prop => {
                console.log(prop);
                   {
                    console.log('In the list'+this[prop]);
                    this[prop] = null;
                }
            });
            this.trn = '';
            this.filteredDepPicklistOpts = this.agencySubTypeOptions.filter(option => option.value != 'INDIVIDUAL INTERNATIONAL' && option.value != 'INDIVIDUAL UAE (NATIONAL OR RESIDENT)');
            console.log('this.filteredDepPicklistOpts inside--', JSON.stringify(this.filteredDepPicklistOpts))
            this.showScreen1 = true;
            this.showScreen2 = false;
            this.showScreen3 = false;
            this.showScreen4 = false;
            this.isAgencyTypeIndividual = false;

            this.signatoryMobileLabel = 'Signatory Mobile';
            this.signatoryEmailLabel = 'Signatory Email';
            this.selectedValue = '';
            this.agentRecToInsert['Sole_Proprietary1__c'] = false;
            this.options = [
                { label: 'Sole Proprietary', value: 'Sole Proprietary' },
                { label: 'Partnership', value: 'Partnership' },
            ];

        } else if (this.AgencyTypeSelectedValue === 'Individual') {
            this.trackPropertiesIndividual.forEach(prop => {
                console.log(prop);
                   {
                    console.log('In the list'+this[prop]);
                    this[prop] = null;
                }
            });
            this.showScreen1 = false;
            this.showScreen2 = true;
            this.showScreen3 = false;
            this.showScreen4 = false;
            this.isAgencyTypeIndividual = true;
            this.role = 'Owner';
            this.signatoryMobileLabel = 'Agent Mobile';
            this.signatoryEmailLabel = 'Agent Email';
            this.totalFiles = 3;
            this.trn = 'No';
            this.agencySubType = 'INDIVIDUAL UAE (NATIONAL OR RESIDENT)';
            this.isUAELocal = true;
            this.showNoOfPartners= false
            this.country = 'United Arab Emirates';
            this.tradeLicenseExpiry='';
            this.add1 = '';
            this.add2='';

            this.companyEmail='';
            this.isCountryUAE =  true;
            this.IbanRequired = true;
            this.selectedValue = 'Sole Proprietary';
            this.agentRecToInsert['Sole_Proprietary1__c'] = true;
            this.agentRecToInsert['Partnership__c'] = false
            this.options = [
                { label: 'Sole Proprietary', value: 'Sole Proprietary' }
            ];
            this.filteredDepPicklistOpts = this.agencySubTypeOptions.filter(option => option.value == 'INDIVIDUAL UAE (NATIONAL OR RESIDENT)' || option.value == 'INDIVIDUAL INTERNATIONAL');
            this.RERARequired = false;
            this.RERADisabled = true;
            this.template.querySelectorAll('.rera').forEach(element => {
                if (element.classList.contains('validate')) {
                    element.classList.remove('validate');
                }
            });
        }
    }

    handleOnboardingTab() {
        console.log(this.tabName);

        this.tabName = 'onboarding';
        this.recordType = 'Agent Onboarding'
        this.showWarningpopup = true;

        if (this.showAgentOnboarding == false) {
            if (this.isAgencyTypeIndividual) {
                //this.showScreen1 = true;
                this.showScreen2 = true;
            } else {
                this.showScreen1 = true;
                this.showScreen2 = false;
            }

            //this.showScreen1 = true;
            // this.showScreen2 = false;
            this.showScreen3 = false;
            this.showScreen4 = false;
            this.showPrevBtn = false;
            this.showAgentOnboarding = true;
            this.showUpdateBankDetails = false;
            this.showUpdateAgentDetails = false;
            this.showLeadCreation = false;
            this.template.querySelector('.agent').classList.add('onboard');
            this.template.querySelector('.bankd').classList.remove('onboard');
            this.template.querySelector('.bankd').classList.add('bankupdate');
            this.template.querySelector('.agent').classList.remove('bankupdate');
            this.template.querySelector('.aDetail').classList.remove('onboard');
            this.template.querySelector('.aDetail').classList.add('bankupdate');
        }
    }

    handleBankDetailsTab() {
        this.tabName = 'bankUpdate';
        this.recordType = 'Bank Detail Update'
        this.showWarningpopup = true;
        console.log(this.tabName);
        this.passportEntered = '';
        this.emailEntered = '';
        this.tradeLicenseEntered = '';
        this.showOtpSection = false;
        this.agencyTypeSelectedValueonScreenFive= false;
        /*this.showAgentOnboarding = false;
        this.showUpdateBankDetails = true;
        this.showUpdateAgentDetails = false;*/
        this.template.querySelector('.bankd').classList.add('onboard');
        this.template.querySelector('.agent').classList.remove('onboard');
        this.template.querySelector('.agent').classList.add('bankupdate');
        this.template.querySelector('.bankd').classList.remove('bankupdate');
        this.template.querySelector('.aDetail').classList.remove('onboard');
        this.template.querySelector('.aDetail').classList.add('bankupdate');
        
    }

    handleAgentDetailsTab() {
        this.tabName = 'detailsUpdate';
        this.recordType = 'Agent Details Update'
        this.showWarningpopup = true;
        console.log(this.tabName);
        this.passportEntered = '';
        this.emailEntered = '';
        this.tradeLicenseEntered = '';
        /*this.showAgentOnboarding = false;
        this.showUpdateBankDetails = false;
        this.showUpdateAgentDetails = true;*/
        this.showOtpSection = false;
        this.showLeadCreation = false;
        this.agencyTypeSelectedValueonScreenFive= false;
        this.showAgencyOtpScreen = true;
        
        console.log('Here I m');
        console.log( this.template.querySelector('.bankd').classList.add('bankupdate'));
        this.template.querySelector('.aDetail').classList.add('onboard');
        this.template.querySelector('.agent').classList.remove('onboard');
        this.template.querySelector('.agent').classList.add('bankupdate');
        this.template.querySelector('.aDetail').classList.remove('bankupdate');
        this.template.querySelector('.bankd').classList.add('bankupdate');
        this.template.querySelector('.bankd').classList.remove('onboard');
        
    }

    hideModalBoxYes() {
        this.showScreen1 = false;
        this.showScreen2 = false;
        this.showScreen3 = false;
        this.showScreen4 = false;
        this.showPrevBtn = false;
        this.showScreen5 = false;
        this.showScreen6 = false;
        this.showAgencyOtpScreen = false;
        this.showAgencyOtpSection = false;
        
        this.showAgentOnboarding = false;
        this.showUpdateBankDetails = false;
        this.showUpdateAgentDetails = false;
        this.agencyTypeSelectedValueonScreenFive = false;
        this.showOtpScreen = false;
        this.showScreenFiveBankDetail = false;
        this.hideModalBoxNo();
        if (this.tabName == 'onboarding' && this.showAgentOnboarding == false) {
            this.showScreen1 = true;
            /*this.showScreen2 = false;
            this.showScreen3 = false;
            this.showScreen4 = false;
            this.showPrevBtn = false;*/
            this.showAgentOnboarding = true;
            //this.showUpdateBankDetails = false;
            //this.showUpdateAgentDetails = false;
            this.template.querySelector('.agent').classList.add('onboard');
            this.template.querySelector('.bankd').classList.remove('onboard');
            this.template.querySelector('.bankd').classList.add('bankupdate');
            this.template.querySelector('.agent').classList.remove('bankupdate');
            this.template.querySelector('.aDetail').classList.remove('onboard');
            this.template.querySelector('.aDetail').classList.add('bankupdate');
        } else if (this.tabName == 'bankUpdate' && this.showUpdateBankDetails == false) {
            //this.showAgentOnboarding = false; Added now
            this.showUpdateBankDetails = true;
            this.showOtpScreen = true;
            this.showScreenFiveBankDetail = true;
            //this.showUpdateAgentDetails = false; Added now
            //this.showScreen5 = true;
            
            this.template.querySelector('.bankd').classList.add('onboard');
            this.template.querySelector('.agent').classList.remove('onboard');
            this.template.querySelector('.agent').classList.add('bankupdate');
            this.template.querySelector('.bankd').classList.remove('bankupdate');
            this.template.querySelector('.aDetail').classList.remove('onboard');
            this.template.querySelector('.aDetail').classList.add('bankupdate');
        } else if (this.tabName == 'detailsUpdate' && this.showUpdateAgentDetails == false) {
            //this.showAgentOnboarding = false; Added nw
            //this.showUpdateBankDetails = false; Added now
            this.showUpdateAgentDetails = true;
            this.showAgencyOtpScreen = true;
            //this.isBankUploadDocsScreen = false; Added now
            //this.showOtpSection = false;// Added now
            this.agencyTypeSelectedValueonScreenFive= true;
            this.template.querySelector('.aDetail').classList.add('onboard');
            this.template.querySelector('.agent').classList.remove('onboard');
            this.template.querySelector('.agent').classList.add('bankupdate');
            this.template.querySelector('.aDetail').classList.remove('bankupdate');
            this.template.querySelector('.bankd').classList.add('bankupdate');
            this.template.querySelector('.bankd').classList.remove('onboard');
        }
    }

    hideModalBoxNo() {
        this.showWarningpopup = false;
    }

    PoaRequiredClass = '';
    PoaRequired = false;
    totalFiles = 0;
    @track showNoOfPartners = false;
    @track noOfPartners = '';
    handleRadioChange(event) {
        let eventValue = event.target.value;
        console.log('eventValue-->', eventValue)
        this.selectedValue = eventValue;
        if (eventValue == 'Sole Proprietary') {
            this.showNoOfPartners = false;
            this.selectedValue = event.target.value;
            this.agentRecToInsert['Sole_Proprietary1__c'] = true;
            this.PoaRequired = false;
            this.totalFiles = this.totalFiles >= 1 ? this.totalFiles - 1 : 0;
            this.PoaRequiredClass = '';
        } else if (eventValue == 'Partnership') {
            this.agentRecToInsert['Partnership__c'] = true;
            this.showNoOfPartners = true;
            this.PoaRequired = true;
            this.totalFiles = this.totalFiles + 1;
            this.PoaRequiredClass = 'validate';
        } else {
            this.showNoOfPartners = false;
            this.agentRecToInsert['Sole_Proprietary1__c'] = false;
            this.agentRecToInsert['Partnership__c'] = false;
            this.PoaRequired = false;
            this.PoaRequiredClass = '';
        }
        console.log('this.agentRecToInsert ra-->', JSON.stringify(this.agentRecToInsert))
    }
    
    handleRadioChangeBank(event){
        let eventValue = event.target.value;
        console.log('eventValue-->', eventValue)
        this.selectedBankDocValue = eventValue;
        if (eventValue == 'Cancelled Cheque Copy') {
           this.cancelledChequeCopy = true;
           this.SOA= false
           this.applyFilters(this.hasBank,this.haveTrn,this.hasIBAN,this.cancelledChequeCopy,this.SOA);
        } else if (eventValue == 'SOA') {
            this.cancelledChequeCopy = false;
            this.SOA= true
            this.applyFilters(this.hasBank,this.haveTrn,this.hasIBAN,this.cancelledChequeCopy,this.SOA);
        } else {
            this.cancelledChequeCopy = true;
           this.SOA= true
           this.applyFilters(this.hasBank,this.haveTrn,this.hasIBAN,this.cancelledChequeCopy,this.SOA);
        }
    }


    handleChangeEvent(event) {
        let fieldName = event.target.name;
        let fieldvalue = event.target.value.trim();
        console.log('fieldName ==>', fieldName);
        console.log('fieldvalue ==>', fieldvalue);
    }
    handleChangeIBANLetter(event) {
        this.hasIBAN = event.target.checked;
        this.applyFilters(this.hasBank,this.haveTrn,this.hasIBAN,this.cancelledChequeCopy,this.SOA);
        console.log('v',event.target.checked);
    }

    handleKeyPress(event) {
        const charCode = event.which ? event.which : event.keyCode;
        const key = event.key;
        
        // Allow Enter key
        if (charCode === 13) {
            event.preventDefault();
            console.log('Enter pressed');
            return;
        }
    
        // Allow alphanumeric characters (letters and numbers) only
        const alphanumericPattern = /^[a-zA-Z0-9]$/;
        if (!alphanumericPattern.test(key)) {
            event.preventDefault();
        }
    }

    @track ibanLabel='IBAN/SWFT/SORT/IFSC';
    @track ibanOptions = [
        { label:'IBAN Number', value:'IBAN Number'},
        {label: 'SWIFT Code', value:'SWIFT Code'},
        {label: 'SORT Code', value:'SORT Code'},
        {label: 'IFSC Code', value:'IFSC Code'}
    ];
    @track isIBANMandatory = false;// for validation
    @track isIBANNumber = false; // skip IBAN mandatory if International
    handleChange(event) {

        let fieldName = event.target.name;
        console.log('fieldName ==>', fieldName);
        console.log('type ==>', event.target.type);
        let fieldvalue
        if(event.target.type != 'date'){
            fieldvalue = event.target.value.trim();
        }else{
            fieldvalue = event.target.value;
        }
        console.log('fieldvalue ==>', fieldvalue);
        if(fieldName == 'Type') {this.ibanLabel = fieldvalue}
        if(fieldName == 'Type'){

            if(fieldvalue === 'IBAN Number'){
                this.isIBANMandatory = true;
                this.isIBANNumber = false;  
            }else{
                this.isIBANMandatory =false;
                this.isIBANNumber = true;
            }
        }
        if (fieldName === 'IBAN_Number__c') {
            this.IbanNum = fieldvalue;
        }
        if (fieldName === 'Type' && fieldvalue === 'IBAN Number') {
            this.IbanNum = 'AE';
        } else if (fieldName === 'Type') {
            this.IbanNum = '';
        }
        console.log('isIBANNumber ==>', this.isIBANNumber);
        if (fieldName == 'Bank_Country__c') { this.bankCountryValue = fieldvalue; }
        if (fieldName == 'Number_Of_Partners__c') { this.noOfPartners = fieldvalue; }
        if (fieldName == 'Agency_Name__c') { this.agencyName = fieldvalue; if (this.agencyName === 'Individual') { this.isCompany = false; } console.log(this.isCompany); }
        //if (fieldName == 'Agency_Account_Manager_Name__c') { this.agencyAccountManagerName = fieldvalue; }
        if (fieldName == 'Agency_Account_Manager__c') { this.agencyAccountManagerName = fieldvalue; }
        if (fieldName == 'Trade_License_Number__c') { this.tradeLicense = fieldvalue; }
        if (fieldName == 'Trade_License_Expiry__c') { 
            this.tradeLicenseExpiry = fieldvalue;
            if(this.agencySubType == 'Real Estate Company - Dubai - (RERA Registered)'){
                this.companyReraExpiry = this.tradeLicenseExpiry
                this.agentRecToInsert['RERA_Registration_Exp_Date__c'] = this.tradeLicenseExpiry
            }
        }
        if (fieldName == 'Email__c') { this.companyEmail = fieldvalue; }
        if (fieldName == 'Phone__c') { this.companyPhone = fieldvalue; }
        if (fieldName == 'RERA_Number__c') { this.companyRera = fieldvalue; }
        if (fieldName == 'RERA_Registration_Exp_Date__c') {
            this.companyReraExpiry = fieldvalue;
        }
        if (fieldName == 'First_Name__c') {
            this.fname = fieldvalue;
        }
        if (fieldName == 'Last_Name__c') {
            this.lName = fieldvalue;
        }

        //this.disableTRN = fieldName == 'Agency_Type__c';

        if (fieldName == 'TRN__c') {
            this.trn = fieldvalue;
            if (this.trn == 'Yes') {
                this.haveTrn = true;
                this.VATRequired = true;
                this.totalFiles = 8;
                // this.documents = this.documentsCopy.filter(doc => doc.Document_Type__c !== 'VAT Declaration');
                this.applyFilters(this.hasBank,this.haveTrn,this.hasIBAN,this.cancelledChequeCopy,this.SOA);

            } else {
                this.haveTrn = false;
                this.VATRequired = false;
                this.totalFiles = 7;
                this.applyFilters(this.hasBank,this.haveTrn,this.hasIBAN,this.cancelledChequeCopy,this.SOA);
                // this.documents = this.documentsCopy.filter(doc => doc.Document_Type__c !== 'TRN');
            }
        }
        // if (fieldName == 'TRN_No__c') {
        //     if (fieldName === "TRN_No__c" && fieldvalue.length > 0 && !fieldvalue.endsWith("3")) {
        //         this.template.querySelector(`[name="${fieldName}"]`).setCustomValidity("TRN Number must end with 3");
        //     } else {
        //         this.template.querySelector(`[name="${fieldName}"]`).setCustomValidity("");
        //     }
        
        //     this.template.querySelector(`[name="${fieldName}"]`).reportValidity(); // Ensure error message is shown
        
        //     this[fieldName] = fieldvalue;
        //     this.trnNumber = fieldvalue;
        // }
        if(fieldName == 'Company_Alternate_Email_1__c'){
            this.companyAlternateEmail1 =  fieldvalue;
        }
        if(fieldName == 'Company_Alternate_Email_2__c'){
            this.companyAlternateEmail2 =  fieldvalue;
        }
        if(fieldName == 'Visa_No__c'){
            this.visaNo = fieldvalue;
        }
        if(fieldName == 'Visa_Expiry__c'){
            this.visaExpiry = fieldvalue;
        }
        if (fieldName == 'ID_Number__c') {
            this.idNumber = fieldvalue;
            console.log('Id Number length' + this.idNumber.length);
            if (this.idNumber.length == 3) {
                this.idNumber = this.idNumber + '-';
            }
            if (this.idNumber.length == 8) {
                this.idNumber = this.idNumber + '-';
            }
            if (this.idNumber.length == 16) {
                this.idNumber = this.idNumber + '-';
            }
        }
        if (fieldName == 'ID_Expiry_Date__c') {
            this.idExpiry = fieldvalue;
            this.visaExpiry = fieldvalue
        }
        if (fieldName == 'Signatory_Mobile__c') {
            this.signMobile = fieldvalue;
        }
        if (fieldName == 'Signatory_Email__c') {
            this.signEmail = fieldvalue;
        }
        if (fieldName == 'Role__c') {
            this.role = fieldvalue;
        }
        if (fieldName == 'Address_Line_1__c') {
            this.add1 = fieldvalue;
        }
        if (fieldName == 'Sole_Propeiratery__c') {
            this.solePropeiratery = fieldvalue;
        }
        if (fieldName == 'Address_Line_2__c') {
            this.add2 = fieldvalue;
        }
        
        if (fieldName == 'Country1__c') {
            this.country = fieldvalue;
            let key = this.cityFieldData.controllerValues[fieldvalue];
            this.cityOptions = this.cityFieldData.values.filter(opt => opt.validFor.includes(key));
        }
        if (fieldName == 'Cities__c' && fieldvalue == 'Dubai') {
            this.city = fieldvalue;
        } else if (fieldName == 'Cities__c') {
            this.city = fieldvalue;
        }
        
        if (fieldName == 'Bank_Account_No__c') {
            this.bankAccNum = fieldvalue;
        }
        if (fieldName == 'Beneficiary_Name__c') {
            this.BenfName = fieldvalue;
        }
        if (fieldName == 'IBAN_Number__c') {
            this.IbanNum = fieldvalue;
        }
        if (fieldName == 'Swift_Code__c') {
            this.swiftCode = fieldvalue;
        }
        if (fieldName == 'PO_Box__c') {
            this.poBox = fieldvalue;
        }
        if (fieldName == 'Passport__c') {
            this.passport = fieldvalue;
        }
        if (fieldName == 'Passport_Exp_Date__c') {
            this.passportExpiry = fieldvalue;
        }
        if (fieldName == 'Nationality__c') {
            this.nationality = fieldvalue;
        }
        if (fieldName == 'National_Id__c') {
            this.nationalId = fieldvalue;
        }
        if (fieldName == 'National_Id_Expiry__c') {
            this.nationalIdExpiry = fieldvalue;
        }
        if (fieldName == 'Signatory_RERA_Registration_No__c') {
            this.reraNumber = fieldvalue;
        }
        if (fieldName == 'Broker_RERA_NAME__c') {
            this.reraName = fieldvalue;
        }
        if (fieldName == 'Signatory_RERA_Registration_Exp_Date__c') {
            this.reraregistration = fieldvalue;
        }
        if (fieldName == 'Bank_Address__c') {
            this.bankAdd = fieldvalue;
        }
        if (fieldName == 'Bank_City__c') {
            this.bankCity = fieldvalue;
        }
        if (fieldName == 'Currency__c') {
            this.currency = fieldvalue;
        }

        if (fieldName == 'Preferred_Sales_Person__c') {
            this.salesPerson = fieldvalue;
        }

        if (fieldName == 'Company_Trade_License_Registration_Type__c') {
            this.tradeCategory = fieldvalue;
        }

        if (fieldName == 'Country_Code__c' && this.compcountryCode == '') {
            this.phoneMaxLength = fieldvalue == 'United Arab Emirates (+971)'? '9' : '13';    
            this.compcountryCode = fieldvalue;
        } else if (fieldName == 'Signatory_Country_Code__c' && this.signCountryCode == '') {
            this.phoneMaxLength = fieldvalue == 'United Arab Emirates (+971)'? '9' : '13';
            this.signCountryCode = fieldvalue;
        }

        console.log("AgencyTypeSelectedValue ==>", this.AgencyTypeSelectedValue)

        console.log('fieldName ==>', fieldName);
        if (fieldName == 'Agency_Type__c') {
            
            this.isAgentTypeSelected = false
            this.agencyType = fieldvalue
            this.filteredDepPicklistOpts = []
            this.companyRera = ''
            this.companyReraExpiry = ''
            this.reraNumber = ''
            this.reraregistration = ''
            console.log("this.AgencyTypeSelectedValue ==>", this.AgencyTypeSelectedValue);
            console.log("fieldvalue ==>", fieldvalue);
            if (this.AgencyTypeSelectedValue == 'Individual') {
                savedrole = 'Owner';
                this.trn = 'No';
                console.log("this.agencySubType1 ==>", this.agencySubType);
                this.agencySubType = fieldvalue ? fieldvalue : 'INDIVIDUAL UAE (NATIONAL OR RESIDENT)';
                if(this.agencySubType == 'INDIVIDUAL UAE (NATIONAL OR RESIDENT)'){
                this.bankIbanInfo.label = 'IBAN Number(23 digits for UAE)'
                this.bankIbanInfo.maxlength = 23
                this.IbanNum='AE'
                }
                console.log("this.agencySubType2 ==>", this.agencySubType);
                this.selectedValue = 'Sole Proprietary';
                this.agentRecToInsert['Sole_Proprietary1__c'] = true;
                this.agentRecToInsert['Partnership__c'] = false
                this.options = [
                    { label: 'Sole Proprietary', value: 'Sole Proprietary' }
                ];
                // this.filteredDepPicklistOpts = this.agencySubTypeOptions.filter(option => option.value == 'UAE (NATIONAL OR RESIDENT)' || option.value == 'INDIVIDUAL INTERNATIONAL');
                this.RERARequired = false;
                this.RERADisabled = true;
                this.template.querySelectorAll('.rera').forEach(element => {
                    if (element.classList.contains('validate')) {
                        element.classList.remove('validate');
                    }
                });
            } else if (this.AgencyTypeSelectedValue == 'Corporate') {
                this.options = [
                    { label: 'Sole Proprietary', value: 'Sole Proprietary' },
                    { label: 'Partnership', value: 'Partnership' },
                ];
                // this.filteredDepPicklistOpts = this.agencySubTypeOptions.filter(option => option.value != 'INDIVIDUAL INTERNATIONAL' && option.value != 'INDIVIDUAL UAE (NATIONAL OR RESIDENT)');
            }
            console.log('this.agentRecToInsert-->', JSON.stringify(this.agentRecToInsert))
        }
        if (fieldName == 'Agency_Sub_Type__c') {
            this.applyFilters(this.hasBank,this.haveTrn,this.hasIBAN,this.cancelledChequeCopy,this.SOA);
            this.agencySubType = fieldvalue
            if (fieldvalue == 'Real Estate Company - Dubai - (RERA Registered)') {
                //this.filteredDocuments = this.documents
                this.nationality = 'United Arab Emirates'
                this.isAgencyTypeRERA =true
                this.bankIbanInfo.label = 'IBAN Number(23 digits for UAE)'
                this.bankIbanInfo.maxlength = 23
                this.tradeCategoryOptionsFiltered=this.tradeCategoryOptions.filter(option => option.value != 'Mainland')
                .map(option => {
                    console.log('option-->', JSON.stringify(option))
                    if (option.label === 'Dubai Economy Department') {
                        return {
                             ...option,
                             label: option.label + ' - Mainland'
                        };
                    }
                    return option;
                });
                this.RERARequired = true;
                this.RERADisabled = false;
                this.city = 'Dubai';
                this.poBox = '';
                this.companyAlternateEmail1 = '';
                this.companyAlternateEmail2 = '';
                this.tradeLicense='';
                this.tradeLicenseExpiry='';
                this.companyReraExpiry =''
                this.add1 = '';
                this.add2 = '';
                this.trnNumber = '';
                this.trn ='';
                this.IbanNum = 'AE';
                this.isInternational= true
                //this.nationalId='';
                this.template.querySelectorAll('.rera').forEach(element => {
                    element.classList.add('validate');
                });
                console.log(' this.city-->', this.city)
            } else {
                this.tradeCategoryOptionsFiltered=this.tradeCategoryOptions.filter(option => option.value != 'Dubai Economy Department')
                this.poBox = '';
                this.isInternational= true
                this.companyAlternateEmail1 = '';
                this.companyAlternateEmail2 = '';
                this.tradeLicense='';
                this.tradeLicenseExpiry='';
                this.add1 = '';
                this.add2 = '';
                this.trnNumber = '';
                this.companyRera = ''
                this.companyReraExpiry = ''
                this.reraNumber = ''
                this.reraregistration = ''
                this.RERARequired = false;
                this.RERADisabled = true;
                this.isCompanyDisabled = false
                this.isCompany=true
                this.isAgencyTypeRERA =false
                this.bankIbanInfo.label = 'IBAN Number(23 digits for UAE)'
                this.bankIbanInfo.maxlength = 23
                this.trn ='';
                this.IbanNum = 'AE';
                //this.nationalId='';
                this.template.querySelectorAll('.rera').forEach(element => {
                    if (element.classList.contains('validate')) {
                        element.classList.remove('validate');
                    }
                });
            }
            if (fieldvalue == 'International Company' || fieldvalue == 'INDIVIDUAL INTERNATIONAL') {
                debugger;
                this.isInternational= false
                this.bankIbanInfo.label = 'IBAN/SWFT/SORT/IFSC'
                this.bankIbanInfo.maxlength = 34
                this.isCountryUAE = false
                this.city = '';
                this.country ='';
                this.IbanNum = '';
                this.compcountryCode = '';
                this.IbanRequired = false;
                this.visaNo = '';
                this.visaExpiry = '';
                this.idExpiry = '';
                this.isCompanyDisabled = true
                this.isCompany=false
                //this.idNumber = '';
                this.disableTRN = true;
                console.log(this.disableTRN);
                this.trnNumber='';
                this.passport='';
                this.passportExpiry='';
                this.signCountryCode='';
                this.signEmail='';
                this.signMobile='';
                this.companyAlternateEmail1='';
                this.companyAlternateEmail2='';
                this.companyEmail='';
                this.tradeLicense='';
                this.tradeLicenseExpiry='';
                this.poBox='';
                this.add1='';
                this.add2='';
                this.tradeLicenseExpiry='';
                this.companyEmail='';
                this.IbanNum = '';
                this.bankAccNum='';
                this.bankName='';
                this.bankAdd='';
                this.bankCity='';
                this.swiftCode='';
                this.BenfName='';
                this.trn ='';
                if (fieldvalue == 'International Company' || fieldvalue == 'INDIVIDUAL INTERNATIONAL') {
                    this.poBoxPattern = '[A-Za-z0-9]*'; // Alphanumeric pattern for International
                } else {
                    this.poBoxPattern = '[0-9]*'; // Numeric pattern for Domestic
                }
                //this.nationalId='';
                //this.countryOptions.filter(item => !item.name.includes("United Arab Emirates"));
                
            } else {
                this.isCountryUAE = true
                this.country = 'United Arab Emirates'
                this.nationality='United Arab Emirates'
                this.bankCountryValue='United Arab Emirates'
                this.city = 'Dubai'
                this.placeholder = 'AE'
                let key = this.cityFieldData.controllerValues[this.country];
                this.cityOptions = this.cityFieldData.values.filter(opt => opt.validFor.includes(key));
                this.compcountryCode = 'United Arab Emirates: 971';
                this.IbanNum = 'AE';
                this.IbanRequired = true;
                this.disableTRN = false;
                this.trn ='';
                //this.nationalId='';

            }
          
        }

        this.agentRecToInsert['sobjectType'] = 'Agency_Onboarding__c';
        this.agentRecToInsert['Country1__c'] = this.country;
        this.agentRecToInsert['Country_Code__c'] = this.compcountryCode;
        this.agentRecToInsert['Signatory_Country_Code__c'] = this.signCountryCode;
        this.agentRecToInsert[fieldName] = fieldvalue;
        this.agentRecToInsert['Agency_Sub_Type__c'] = this.agencySubType;
        this.agentRecToInsert['Company_Alternate_Email_2__c'] = this.companyAlternateEmail2;
        this.agentRecToInsert['Company_Alternate_Email_1__c'] = this.companyAlternateEmail1;
        this.agentRecToInsert['Visa_No__c'] = this.visaNo;
        this.agentRecToInsert['Visa_Expiry__c'] = this.visaExpiry;
     
        this.agentRecToInsert['Nationality__c'] = this.nationality;
        if (fieldName == 'Bank_Name__c') {
            this.bankName = fieldvalue;
            const selectedBank = this.BanksData.find(item => item.Id == fieldvalue);
            console.log('selectedBank:', JSON.stringify(selectedBank));
            if (selectedBank) {
                this.agentRecToInsert["FusionBanknameID__c"] = selectedBank.FusionBanknameID__c;
                this.agentRecToInsert["Bank_Name__c"] = selectedBank.BankName__c;
            }
            this.bankBranchOptions = this.BanksData.filter(item => item.BankName__c == this.agentRecToInsert["Bank_Name__c"]).map(item => {
                return { label: item.Name, value: item.Id };
            })
        }
        if (fieldName == 'Bank_Branch_Name__c') {
            this.branchName = fieldvalue;
                const selectedBank = this.BanksData.find(item => item.Id == fieldvalue);
                if (selectedBank) {
                    this.agentRecToInsert["FusionBranchID__c"] = selectedBank.FusionBranchID__c;
                    this.agentRecToInsert["Bank_Branch_Name__c"] = selectedBank.Name;
                }
        }
        console.log('this.agentRecToInsert ==>', JSON.stringify(this.agentRecToInsert))
    }

    handleTRNChange(event){
        let fieldName = event.target.name;
        let fieldValue = event.target.value;
    
        // Ensure the value ends with '3'
        if (!fieldValue.endsWith("3")) {
            event.target.setCustomValidity("TRN Number must end with 3");
        } else {
            event.target.setCustomValidity(""); // Clear error if valid
        }
    
        event.target.reportValidity(); // Show validation message
        this[fieldName] = fieldValue;
        this.trnNumber = fieldValue;
    }

    handleModalPopup() {
        if (this.validateFields()) {
            this.isShowModal = true;
        }
    }
    @track hideNextButton = false;
    insertOnboardingrequest() {
        this.showSpinner = true;
        this.agentRecToInsert['Agency_Type__c'] = this.AgencyTypeSelectedValue;
        this.agentRecToInsert['Cities__c'] = this.city;
        this.agentRecToInsert['Preferred_Sales_Person__c'] = this.salesPerson;
        this.agentRecToInsert['TRN__c'] = this.trn;
        this.agentRecToInsert['TRN_No__c'] = this.trnNumber;
        this.agentRecToInsert['Bank_Country__c'] = this.bankCountryValue;
        this.agentRecToInsert['Currency__c'] = this.currency;
        console.log('this.agentRecToInsert-->', JSON.stringify(this.agentRecToInsert))
        if (this.agentOnboardingId != '' && this.agentOnboardingId != undefined) {
            this.agentRecToInsert['Id'] = this.agentOnboardingId;
        }
        if(!this.showNoOfPartners){
            this.agentRecToInsert['Number_Of_Partners__c'] = '0';
        }
        // if(!this.isDuplicate){
        insertAgentOnboarding({ recToInsert: this.agentRecToInsert, recordType: 'Agency_Registration' })
            .then((result) => {
                console.log(':::result::' + result);
                if (result != null && result != undefined && result != '') {
                    console.log('inside condition')
                    this.agentOnboardingId = result[0].Id;
                    console.log(result[0].Id);
                    console.log('Hello' + result[0].Id);
                    this.regNum = result[0].Name;
                    this.isDuplicate = true
                    //this.agentRecToInsert['Id'] = this.agentOnboardingId;

                    //this.callSharepointIntegrationHelper(this.filesToUpload, this.agentOnboardingId);
                    this.showScreen3 = false;
                    this.applyFilters(this.hasBank,this.haveTrn,this.hasIBAN,this.cancelledChequeCopy,this.SOA);
                    console.log("this.hasBank"+this.hasBank);
                    console.log("this.haveTrn"+this.haveTrn);
                    this.showScreen4 = true;
                    this.hideNextButton = false;
                    this.showPrevBtn = true;
                    this.bankAvaliability=false
                    this.showSubmitBtn = true;
                    this.template.querySelector('.attach').classList.add('circle4');
                    this.template.querySelector('.attach').classList.remove('attach');
                    this.template.querySelector('.circle3').classList.add('bank');
                    this.template.querySelector('.circle3').classList.remove('circle3');

                    if (this.haveTrn) {
                        this.vatFileClass = 'validate';
                    } else {
                        this.vatFileClass = '';
                    }

                    this.showSpinner = false;

                } else {
                    //this.showToastMessage('Duplicate Trade License Found!!', 'error', 'error');
                    this.showSpinner = false;
                    //window.setTimeout(() => { this.showToastBar = false }, 2000);
                }

            }).catch((err) => {
                this.hideNextButton = false;
                console.log(':::Error::' + JSON.stringify(err));
                console.log(':::Error::' + err);
                this.showSpinner = false;
                if(!err.includes('classList)')){
                    this.showToastMessage('Error occurred while submitting request', 'error', 'error');
                    window.setTimeout(() => { this.showToastBar = false }, 2000);
                }
                
            });
        // } else {
        //     this.hideNextButton = false;
        // }
    }

    handleSubmit() {
        console.log('uploadedDate...' + JSON.stringify(this.uploadedFiles))
        if (this.validateFields()) {
            console.log('::;Inside Submit:::');
            console.log('uploadedFiles...' + JSON.stringify(this.uploadedFiles))
            this.showSpinner = true;
            this.showSubmittedScreen = true;
            this.showSpinner = false;
            updateDocuments({ agentOnboardingId: this.agentOnboardingId })
                .then(result => {
                    console.log('done..')
                })

        }
    }

    hanldeBankDetailsChange(event) {
        let fieldName = event.target.name;
        let fieldValue = event.target.value;

        if (fieldName == 'Trade License Number') {
            this.tradeLicenseEntered = fieldValue;
            this.passportEntered = '';
           
        }
        else if (fieldName == 'Email__c') {
            this.emailEntered = fieldValue;
        }
        else if(fieldName == 'Passport__c'){
            this.passportEntered = fieldValue;
            this.tradeLicenseEntered = '';
        }else if(fieldName == 'Broker_RERA_Registration_No__c'){
            this.brokerRERARegistered = fieldValue;
            this.tradeLicenseEntered = '';
        }
       
    }
    randomString(length) {
        let characters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';

        let result = ' ';
        const charactersLength = characters.length;
        for (let i = 0; i < length; i++) {
            result += characters.charAt(Math.floor(Math.random() * charactersLength));
        }

        return result;
    }

    @track tradelicense;
    @track reraCertificate;

    handleTradeLicenseUpload(event) {
        console.log('inside trade');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsTradeLicense == true) {
                this.filesToUpload[i].IsTradeLicense = false;
                this.removeDupFile(this.filesToUpload[i].FileKey);
            }
        }
        this.handleFileUpload(event, 'Trade License');
    }

    handleRERACertificateUpload(event) {
        console.log('inside rera');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsReraCertified == true) {
                this.filesToUpload[i].IsReraCertified = false;
                this.removeDupFile(this.filesToUpload[i].FileKey);
            }
        }
        this.handleFileUpload(event, 'RERA Certificate');
    }

    handlePassportUpload(event) {
        console.log('inside passport');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsPassportCopy == true) {
                this.filesToUpload[i].IsPassportCopy = false;
                this.removeDupFile(this.filesToUpload[i].FileKey);
            }
        }
        this.handleFileUpload(event, 'Passport Copy');
    }

    handleVisaCopy(event) {
        console.log('inside Visa Copy');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsVisaCopy == true) {
                this.filesToUpload[i].IsVisaCopy = false;
                this.removeDupFile(this.filesToUpload[i].FileKey);
            }
        }
        this.handleFileUpload(event, 'Visa Copy');
    }

    handleEmiratesID(event) {
        console.log('inside Emirates ID');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsEmiratesID == true) {
                this.filesToUpload[i].IsEmiratesID = false;
                this.removeDupFile(this.filesToUpload[i].FileKey);
            }
        }
        this.handleFileUpload(event, 'Emirates ID');
    }

    handleNationalID(event) {
        console.log('Broker RERA Card');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsNationalID == true) {
                this.filesToUpload[i].IsNationalID = false;
                this.removeDupFile(this.filesToUpload[i].FileKey);
            }
        }
        this.handleFileUpload(event, 'Broker RERA Card');
    }

    handleBankAccountDetails(event) {
        console.log('inside Bank Account Details');
        this.openfileUpload(event);
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsBankAccountDetails == true) {
                this.filesToUpload[i].IsBankAccountDetails = false;
                this.removeDupFile(this.filesToUpload[i].FileKey);
            }
        }
        this.handleFileUpload(event, 'Bank Account');
    }

    handleVATDisclosure(event) {
        console.log('inside VAT Disclosure');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsVATDisclosure == true) {
                this.filesToUpload[i].IsVATDisclosure = false;
                this.removeDupFile(this.filesToUpload[i].FileKey);
            }
        }
        var vatType = this.haveTrn ? 'VAT Certificate' : 'VAT Disclosure';
        this.handleFileUpload(event, vatType);
    }

    handleOtherDocs(event) {
        console.log('inside Other Upload');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].ISOtherDoc == true) {
                this.filesToUpload[i].ISOtherDoc = false;
                this.removeDupFile(this.filesToUpload[i].FileKey);
            }
        }
        this.handleFileUpload(event, 'Others');
    }

    handlePOADocUpload(event) {
        console.log('inside POA Upload');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsPoaDoc == true) {
                this.filesToUpload[i].IsPoaDoc = false;
                this.removeDupFile(this.filesToUpload[i].FileKey);
            }
        }
        this.handleFileUpload(event, 'POA or MOA');
    }

    removeDupFile(filename) {
        //this.filesToUpload = [];
        let count = 0;
        for (let i = 0; i < this.filesToUpload.length; i++) {
            if (this.filesToUpload[i].FileKey == filename) {
                this.filesToUpload.splice(count, 1);
            }
            count = count + 1;
        }
    }
    handleSendOtp() {
        if (this.validateFields()) { 
            this.showSpinner = true;
            checkEmail({ tradeLicense: this.tradeLicenseEntered, emailId: this.emailEntered, passportNo: this.passportEntered })
                .then(result => {
                    if (result == 'valid Email') {
                        sendVerificationOtp({ tradeLicense: this.tradeLicenseEntered, companyEmail: this.emailEntered, passportNo: this.passportEntered, tabName: this.tabName })
                            .then(result => {
                                if (result != 'Error' && result != 'No Agent found with this Trade License Number') {
                                    this.generatedOTP = result;
                                    this.showToastMessage('OTP sent successfully', 'success', 'success');
                                    if(this.showUpdateBankDetails){
                                        this.showOtpSection = true;
                                    }else{
                                        this.showAgencyOtpSection = true;
                                    }
                                    
                                    window.setTimeout(() => { this.showSpinner = false }, 1000);
                                    window.setTimeout(() => { this.showToastBar = false }, 2000);
                                } else if (result == 'No Agent found with this Trade License Number') {
                                    this.showToastMessage('No Agent found with this Trade License Number', 'error', 'error');
                                    window.setTimeout(() => { this.showSpinner = false }, 1000);
                                    window.setTimeout(() => { this.showToastBar = false }, 2000);
                                } else {
                                    this.showToastMessage('Error while sending OTP', 'error', 'error');
                                    window.setTimeout(() => { this.showSpinner = false }, 1000);
                                    window.setTimeout(() => { this.showToastBar = false }, 2000);
                                }
                            })
                            .catch(err => {
                                console.log('::Error::' + JSON.stringify(err));
                                this.showToastMessage('Error while sending OTP', 'error', 'error');
                                window.setTimeout(() => { this.showSpinner = false }, 1000);
                                window.setTimeout(() => { this.showToastBar = false }, 2000);
                            });
                    } else {
                        if(this.agencySubType == 'Corporate'){
                            this.showToastMessage('Please enter valid signatory email and valid Trade License', 'error', 'error');
                        }else{
                            this.showToastMessage('Please enter valid details.', 'error', 'error');
                        }
                        
                        window.setTimeout(() => { this.showSpinner = false }, 1000);
                        window.setTimeout(() => { this.showToastBar = false }, 4000);
                    }
                })
                .catch(err => {
                    console.log('Error while checking email' + JSON.stringify(err));
                    window.setTimeout(() => { this.showSpinner = false }, 1000);
                    window.setTimeout(() => { this.showToastBar = false }, 2000);
                })
        }
    }

    handleOTPChange(event) {
        this.otpEntered = event.target.value;
    }

    @track bankUpdatesToInsert = {};
    @track agentUpdatesToInsert = {};
    @track showtradeLicenseEdit = false;
    @track showReraEdit = false;
    @track savedbankAdd;
    @track savedbankCity;
    @track savedcurrency;
    @track savedAgencyName = '';
    @track savedAgencyAccountManagerName = '';
    @track agencyExistingRecord;
    @track savedcompanyAlternateEmail1;
    @track savedcompanyAlternateEmail2;
    @track savedTRN;
    @track isTRNNeeded = true;
    handleOtpSubmit() {
        this.showSpinner = true;
        if (this.otpEntered == this.generatedOTP) {
            getAgentDetails({ tradeLicense: this.tradeLicenseEntered, passportNo: this.passportEntered, brokerRERARegistered: this.brokerRERARegistered})
                .then(result => {
                    console.log(':::result:::' + JSON.stringify(result));
                    this.agencyExistingRecord = result[0];
                    console.log(':::agencyExistingRecord:::' + JSON.stringify(this.agencyExistingRecord.Trade_License_Number__c));
                    this.agentId = result[0].Id;
                    this.savedAgencyName = result[0].Name;
                    //this.savedAgencyAccountManagerName = result[0].Agency_Account_Manager_Name__c;
                    this.savedAgencyAccountManagerName = result[0].Agency_Account_Manager__c;
                    this.savedTradeLicense = result[0].Trade_License_Number__c;
                    this.savedtradeLicenseExpiry = result[0].Trade_License_Expiry__c;
                    this.savedsalesPerson = result[0].Sales_Representative__c;
                    this.savedcompanyEmail = result[0].Company_Email__c;
                    this.savedcountryCode = result[0].Country_Code__c;
                    this.savedcompanyPhone = result[0].Company_Phone__c;
                    this.savedcompanyRera = result[0].RERA_Number__c;
                    this.savedcompanyReraExpiry = result[0].RERA_License_Expiry__c;
                    this.savedadd1 = result[0].Address_Line_1__c;
                    this.savedadd2 = result[0].Address_Line_2__c;
                    this.savedcountry = result[0].Country1__c;
                    this.savedcompanyAlternateEmail1 = result[0].Company_Alternate_Email_1__c;
                    this.savedcompanyAlternateEmail2 = result[0].Company_Alternate_Email_2__c;
                    this.savedcity = result[0].Cities__c;
                    this.savedpoCode = result[0].PO_Box__c;
                    this.agencySubType = result[0].Agency_SubType__c;
                    if(result[0].TRN__c != null){
                        this.savedTRN = result[0].TRN__c;
                    }
                    
                    if (this.agencySubType == 'Real Estate Company - Dubai - (RERA Registered)' ) {
                        //this.filteredDocuments = this.documents
                        this.RERARequired = true;
                        this.RERADisabled = false;
                        this.showReraEdit = false
                        this.template.querySelectorAll('.rera').forEach(element => {
                            element.classList.add('validate');
                        });
                        this.isCountryUAE = true;
                    } else if(this.agencySubType == 'International Company' || this.agencySubType == 'INDIVIDUAL INTERNATIONAL'){
                        this.RERARequired = true;
                        this.RERADisabled = false;
                        this.showReraEdit = false
                        this.template.querySelectorAll('.rera').forEach(element => {
                            element.classList.add('validate');
                        });
                        this.isCountryUAE = false;
                        this.isTRNNeeded = false;

                    }
                    else {
                        this.isCountryUAE = true;
                        this.showReraEdit = true
                        this.companyRera = ''
                        this.companyReraExpiry = ''
                        this.reraNumber = ''
                        this.reraregistration = ''
                        this.RERARequired = false;
                        this.RERADisabled = true;
                        this.template.querySelectorAll('.rera').forEach(element => {
                            if (element.classList.contains('validate')) {
                                element.classList.remove('validate');
                            }
                        });
                    }

                    if (this.savedTradeLicense != '' && this.savedTradeLicense != null) {
                        this.showtradeLicenseEdit = true;
                    }
                    if (this.savedcompanyRera != '' && this.savedcompanyRera != null) {
                        this.showReraEdit = true;
                    }

                    this.agentUpdatesToInsert['sobjectType'] = 'Agency_Onboarding__c';
                    this.agentUpdatesToInsert['Trade_License_Number__c'] = this.savedTradeLicense;
                    this.agentUpdatesToInsert['Trade_License_Expiry__c'] = this.savedtradeLicenseExpiry;
                    this.agentUpdatesToInsert['Email__c'] = this.savedcompanyEmail;
                    this.agentUpdatesToInsert['Country_Code__c'] = this.savedcountryCode;
                    this.agentUpdatesToInsert['Phone__c'] = this.savedcompanyPhone;
                    this.agentUpdatesToInsert['RERA_Number__c'] = this.savedcompanyRera;
                    this.agentUpdatesToInsert['RERA_Registration_Exp_Date__c'] = this.savedcompanyReraExpiry;
                    this.agentUpdatesToInsert['Address_Line_1__c'] = this.savedadd1;
                    this.agentUpdatesToInsert['Address_Line_2__c'] = this.savedadd2;
                    this.agentUpdatesToInsert['Country1__c'] = this.savedcountry;
                    this.agentUpdatesToInsert['Cities__c'] = this.savedcity;
                    this.agentUpdatesToInsert['PO_Box__c'] = this.savedpoCode;
                    this.agentUpdatesToInsert['Agency_Name__c'] = this.savedAgencyName;
                    //this.agentUpdatesToInsert['Agency_Account_Manager_Name__c'] = this.savedAgencyAccountManagerName;
                    this.agentUpdatesToInsert['Agency_Account_Manager__c'] = this.savedAgencyAccountManagerName;
                    this.agentUpdatesToInsert['Agency_Sub_Type__c'] = this.agencySubType;
                    this.agentUpdatesToInsert['TRN_No__c'] = this.savedTRN;
                    this.agentUpdatesToInsert['Preferred_Sales_Person__c'] = this.savedsalesPerson;
                    this.getSignatoryDetails(this.agentId);
                })
                .catch(err => {
                    console.log(':::Error::' + err);
                    console.log(':::Error::' + JSON.stringify(err));
                });
            this.bankAccNum = '';
            this.bankName = '';
            this.branchName = '';
            this.BenfName = '';
            this.IbanNum = '';
            this.swiftCode = '';
            //this.showAgencyOtpScreen = false;
            if(this.showAgencyOtpSection){
                this.showScreen6 = true;
                this.showScreen5 = false;
                this.showAgencyOtpScreen = false;
            }else{
                this.showScreen5 = true;
                this.showScreen6 = false;
                this.showAgencyOtpScreen = false;
            }
            
            //this.showScreen6 = true;
            window.setTimeout(() => { this.showSpinner = false }, 2000);
        } else {
            this.showToastMessage('Invalid OTP', 'error', 'error');
            window.setTimeout(() => { this.showSpinner = false }, 1000);
            window.setTimeout(() => { this.showToastBar = false }, 2000);
        }
    }
    handleBankDetailOtpSubmit() {
        console.log('Inside submit OTP' + this.generatedOTP);
        console.log('OTP Entered===>' + this.otpEntered);
        this.showSpinner = true;
        if (this.otpEntered == this.generatedOTP) {
            getAgentDetails({ tradeLicense: this.tradeLicenseEntered, passportNo: this.passportEntered, brokerRERARegistered: this.brokerRERARegistered})
                .then(result => {
                    console.log(':::result:::' + JSON.stringify(result));
                    this.agencyExistingRecord = result[0];
                    console.log(':::agencyExistingRecord:::' + JSON.stringify(this.agencyExistingRecord.Trade_License_Number__c));
                    this.agentId = result[0].Id;
                    this.savedAgencyName = result[0].Name;
                    //this.savedAgencyAccountManagerName = result[0].Agency_Account_Manager_Name__c;
                    this.savedAgencyAccountManagerName = result[0].Agency_Account_Manager__c;
                    this.savedBankName = result[0].Bank_Name__c;
                    this.savedBranchName = result[0].Bank_Branch_Name__c;
                    this.savedBankAccNo = result[0].Bank_Account_Number__c;
                    this.savedIbanNum = result[0].IBAN_Number__c;
                    this.savedSwiftCode = result[0].Swift_Code__c;
                    this.savedcurrency = result[0].Currency__c ? result[0].Currency__c : 'AED';
                    this.savedbankAdd = result[0].Bank_Address__c;
                    this.savedbankCity = result[0].Bank_City__c;
                    this.savedBenfName = result[0].Beneficiary_Name__c;
                    this.savedTradeLicense = result[0].Trade_License_Number__c;
                    this.savedBankCountryValue = result[0].Bank_Country__c;
                    this.agencySubType = result[0].Agency_SubType__c;
                    if(result[0].Agency_SubType__c == 'International Company' || result[0].Agency_SubType__c == 'INDIVIDUAL INTERNATIONAL'){
                        this.bankIbanInfo.label = 'IBAN/SWFT/SORT/IFSC'
                        this.bankIbanInfo.maxlength = 34
                        this.isInternational=true
                    }else{
                        this.bankIbanInfo.label = 'IBAN Number(23 digits for UAE)'
                        this.bankIbanInfo.maxlength = 23
                        this.isInternational=false
                    }
                    this.bankUpdatesToInsert['sobjectType'] = 'Agency_Onboarding__c';
                    this.bankUpdatesToInsert['Bank_Name__c'] = this.savedBankName;
                    this.bankUpdatesToInsert['Bank_Account_No__c'] = this.savedBankAccNo;
                    this.bankUpdatesToInsert['Beneficiary_Name__c'] = this.savedBenfName;
                    this.bankUpdatesToInsert['IBAN_Number__c'] = this.savedIbanNum;
                    this.bankUpdatesToInsert['Bank_Branch_Name__c'] = this.savedBranchName;
                    this.bankUpdatesToInsert['Swift_Code__c'] = this.savedSwiftCode;
                    this.bankUpdatesToInsert['Bank_Address__c'] = this.savedbankAdd;
                    this.bankUpdatesToInsert['Currency__c'] = this.savedcurrency;
                    this.bankUpdatesToInsert['Agency__c'] = this.agencyExistingRecord.Id;
                    this.bankUpdatesToInsert['Agency_Name__c'] = this.savedAgencyName;
                    //this.bankUpdatesToInsert['Agency_Account_Manager_Name__c'] = this.savedAgencyAccountManagerName;
                    this.bankUpdatesToInsert['Agency_Account_Manager__c'] = this.savedAgencyAccountManagerName;
                    this.bankUpdatesToInsert['Email__c'] = result[0].Company_Email__c;
                    this.bankUpdatesToInsert['Agency_Sub_Type__c'] = this.agencySubType;
                    this.bankUpdatesToInsert['Agency_Type__c'] = result[0].RecordType.Name;
                    this.bankUpdatesToInsert['Trade_License_Number__c'] = result[0].Trade_License_Number__c;
                    this.bankUpdatesToInsert['Passport__c'] = result[0].Passport_Number__c;
                    this.bankUpdatesToInsert['Bank_Country__c'] = result[0].Bank_Country__c;
                    this.bankUpdatesToInsert['Bank_City__c'] = this.savedbankCity;

                })
                .catch(err => {
                    console.log(':::Error::' + err);
                    console.log(':::Error::' + JSON.stringify(err));
                });
            this.bankAccNum = '';
            this.bankName = '';
            this.branchName = '';
            this.BenfName = '';
            this.IbanNum = '';
            this.swiftCode = '';
            this.showOtpScreen = false;
            this.showScreen1 = false;
            this.showScreen2 = false;
            this.showScreen3 = false;
            this.showScreen4 = false;
            this.showPrevBtn = false;
            this.showAgentOnboarding = false;
            //this.showUpdateBankDetails = false;
            this.showUpdateAgentDetails = false;
            this.agencyTypeSelectedValueonScreenFive = false;
            this.showScreen5 = true;
            this.showScreen6 = false;
            //this.showAgencyOtpScreen= false;
            
            window.setTimeout(() => { this.showSpinner = false }, 2000);
        } else {
            this.showToastMessage('Invalid OTP', 'error', 'error');
            window.setTimeout(() => { this.showSpinner = false }, 1000);
            window.setTimeout(() => { this.showToastBar = false }, 2000);
        }
    }

    @track savedsigncountryCode;
    @track savedmobileNum;
    @track savedreraExpiry;
    @track savedpassportExpiry;
    @track savedlastName;
    @track savedfirstName;
    @track savedidNumber;
    @track savedidExpiry;
    @track savedpassport;
    @track savedsignEmail;
    @track savedrole;
    @track savedreraNumber;
    @track savedreraName;

    getSignatoryDetails(agentId) {
        getAgencyEmpDetails({ recordId: agentId })
            .then(result => {
                console.log(':::result11111::' + JSON.stringify(result));
                this.savedfirstName = result[0].First_Name__c;
                this.savedlastName = result[0].Last_Name__c;
                this.savedidNumber = result[0].EID_Number__c;
                this.savedidExpiry = result[0].EID_Expiry_Date__c;
                this.savedpassport = result[0].Passport__c;
                this.savedpassportExpiry = result[0].Passport_Expiry_Date__c;
                this.savedreraExpiry = result[0].RERA_License_Expiry__c;
                this.savedreraName =  result[0].Broker_RERA_NAME__c;// Added now
                this.savedmobileNum = result[0].Signatory_Mobile__c;
                this.savedsigncountryCode = result[0].Country_Code__c;
                this.savedsignEmail = result[0].Signatory_Email__c;
                this.savedrole = result[0].Role__c;
                this.savedreraNumber = result[0].Signatory_RERA_Number__c;

                this.agentUpdatesToInsert['sobjectType'] = 'Agency_Onboarding__c';
                this.agentUpdatesToInsert['Agency__c'] = result[0].Agent__c;
                if(this.savedreraExpiry != null && this.savedreraExpiry != ''){
                    this.agentUpdatesToInsert['Signatory_RERA_Registration_Exp_Date__c'] = this.savedreraExpiry;
                }
                if(this.savedpassportExpiry != null && this.this.savedpassportExpiry != ''){
                    this.agentUpdatesToInsert['Passport_Exp_Date__c'] = this.savedpassportExpiry;
                }
                if(this.savedmobileNum != null && this.savedmobileNum != ''){
                    this.agentUpdatesToInsert['Signatory_Mobile__c'] = this.savedmobileNum;
                }
                if(this.savedsigncountryCode != null && this.savedsigncountryCode != ''){
                    this.agentUpdatesToInsert['Signatory_Country_Code__c'] = this.savedsigncountryCode;
                }
                if(this.savedfirstName != null && this.savedfirstName != ''){
                    this.agentUpdatesToInsert['First_Name__c'] = this.savedfirstName;
                }
                if(this.savedlastName != null && this.savedlastName != ''){
                    this.agentUpdatesToInsert['Last_Name__c'] = this.savedlastName;
                }
                if(this.savedidNumber != null && this.savedidNumber != ''){
                    this.agentUpdatesToInsert['ID_Number__c'] = this.savedidNumber;
                }
                if(this.savedidExpiry != null && this.savedidExpiry != ''){
                    this.agentUpdatesToInsert['ID_Expiry_Date__c'] = this.savedidExpiry;
                }
                if(this.savedsignEmail != null && this.savedsignEmail != ''){
                    this.agentUpdatesToInsert['Signatory_Email__c'] = this.savedsignEmail;
                }
                if(this.savedpassport != null && this.savedpassport != ''){
                    this.agentUpdatesToInsert['Passport__c'] = this.savedpassport;
                }
                
                
                /*this.agentUpdatesToInsert['Signatory_Country_Code__c'] = this.savedsigncountryCode;
                this.agentUpdatesToInsert['First_Name__c'] = this.savedfirstName;
                this.agentUpdatesToInsert['Last_Name__c'] = this.savedlastName;
                this.agentUpdatesToInsert['ID_Number__c'] = this.savedidNumber;
                this.agentUpdatesToInsert['ID_Expiry_Date__c'] = this.savedidExpiry;
                this.agentUpdatesToInsert['Passport__c'] = this.savedpassport;
                this.agentUpdatesToInsert['Signatory_Email__c'] = this.savedsignEmail;*/
                if(this.savedrole != null){
                    this.agentUpdatesToInsert['Role__c'] = this.savedrole;
                }
                
                this.agentUpdatesToInsert['Signatory_RERA_Registration_No__c'] = this.savedreraNumber;
                this.agentUpdatesToInsert['Agency_Name__c'] = this.savedAgencyName;
                //this.agentUpdatesToInsert['Agency_Account_Manager_Name__c'] = this.savedAgencyAccountManagerName;
                this.agentUpdatesToInsert['Agency_Account_Manager__c'] = this.savedAgencyAccountManagerName;
            })
            .catch(err => {
                console.log(':::Error in get Authorized SIgnatory details');
            });
    }

    handleBankUpdateChange(event) {

        let fieldName = event.target.name;
        let value = event.target.value;

        if (fieldName == 'Bank_Account_No__c') {
            this.savedBankAccNo = value;
        }
        if (fieldName == 'Beneficiary_Name__c') {
            this.savedBenfName = value;
        }
        if (fieldName == 'IBAN_Number__c') {
            this.savedIbanNum = value;
        }
        if (fieldName == 'Swift_Code__c') {
            this.savedSwiftCode = value;
        }

        //this.bankUpdatesToInsert['sobjectType'] = 'Agency_Onboarding__c';
        this.bankUpdatesToInsert[fieldName] = value;
        this.bankUpdatesToInsert['Agency_Name__c'] = this.agencyName;
        // this.bankUpdatesToInsert['Bank_Account_No__c'] = this.savedBankAccNo;
        // this.bankUpdatesToInsert['Beneficiary_Name__c'] = this.savedBenfName;
        // this.bankUpdatesToInsert['IBAN_Number__c'] = this.savedIbanNum;
        // this.bankUpdatesToInsert['Bank_Branch_Name__c'] = this.savedBranchName;
        // this.bankUpdatesToInsert['Swift_Code__c'] = this.savedSwiftCode;
        if (fieldName == 'Bank_Name__c') {
            this.savedBankName = value;
            const selectedBank = this.BanksData.find(item => item.Id == value);
            console.log('selectedBank:', JSON.stringify(selectedBank));
            if (selectedBank) {
                this.bankUpdatesToInsert["FusionBanknameID__c"] = selectedBank.FusionBanknameID__c;
                this.bankUpdatesToInsert["Bank_Name__c"] = selectedBank.BankName__c;
            }
            this.bankBranchOptions = this.BanksData.filter(item => item.BankName__c == this.bankUpdatesToInsert["Bank_Name__c"]).map(item => {
                return { label: item.Name, value: item.Id };
            })
        }
        if (fieldName == 'Bank_Branch_Name__c') {
            this.savedBranchName = value;
                const selectedBank = this.BanksData.find(item => item.Id == value);
                if (selectedBank) {
                    this.bankUpdatesToInsert["FusionBranchID__c"] = selectedBank.FusionBranchID__c;
                    this.bankUpdatesToInsert["Bank_Branch_Name__c"] = selectedBank.Name;
                }
        }
        console.log('this.bankUpdatesToInsert ==>', JSON.stringify(this.bankUpdatesToInsert))
    }

    updateRERADisabled = true;
    updateRERARequired = false;
    @track reraClasses;
    @track savedagencyAccountManagerName;
    @track savedsalesPerson;
    handleAgentUpdate(event) {
        let fieldName = event.target.name;
        let value = event.target.value;

        if (fieldName == 'Trade_License_Number__c') {
            this.savedTradeLicense = value;
        }
        else if (fieldName == 'Trade_License_Expiry__c') {
            this.savedtradeLicenseExpiry = value;
        }
        else if (fieldName == 'Email__c') {
            this.savedcompanyEmail = value;
        }
        else if (fieldName == 'Country_Code__c') {
            this.savedcountryCode = value;
        }
        else if (fieldName == 'Phone__c') {
            this.savedcompanyPhone = value;
        }
        else if (fieldName == 'RERA_Number__c') {
            this.savedcompanyRera = value;
        }
        else if (fieldName == 'RERA_Registration_Exp_Date__c') {
            this.savedcompanyReraExpiry = value;
        }
        else if (fieldName == 'Address_Line_1__c') {
            this.savedadd1 = value;
        }
        else if (fieldName == 'Address_Line_2__c') {
            this.savedadd2 = value;
        }
        
        else if (fieldName == 'Country1__c') {
            let key = this.cityFieldData.controllerValues[value];
            this.cityOptions = this.cityFieldData.values.filter(opt => opt.validFor.includes(key));
            this.savedcountry = value;
        }
        else if (fieldName == 'PO_Box__c') {
            this.savedpoCode = value;
        }

        else if (fieldName == 'Cities__c') {

            this.savedcity = value;
        }

        else if (fieldName == 'Agency_Account_Manager__c') {

            this.savedAgencyAccountManagerName = value;
        }
        else if(fieldName == 'National_Id__c'){
            this.savedNationalId = value;
        }
        else if(fieldName == 'National_Id_Expiry__c'){
            this.savedNationalExpiryId = value;
        }
        else if(fieldName == 'ID_Number__c'){
            this.savedIdNumber = value;
        }
        else if(fieldName == 'ID_Expiry_Date__c'){
            this.savedIdExpiryDate = value;
        }else if(fieldName == 'Visa_No__c'){
            this.savedvisaNo =  value;
        }else if(fieldName == 'Visa_Expiry__c'){
            this.savedvisaExpiry =  value;
        }else if(fieldName == 'Nationality__c'){
            this.savednationality =  value;
        }else if(fieldName == 'ID_Expiry_Date__c'){
            this.savedidExpiry =  value;
        }else if(fieldName == 'Passport__c'){
            this.savedpassport =  value;
            console.log(this.savedpassport);
        }else if(fieldName == 'Passport_Exp_Date__c'){
            this.savedpassportExpiry =  value;
        }else if(fieldName == 'Company_Alternate_Email_1__c'){
            this.savedcompanyAlternateEmail1 =  value;
        }else if(fieldName == 'Company_Alternate_Email_2__c'){
            this.savedcompanyAlternateEmail2 =  value;
        }else if(fieldName == 'Agency_Account_Manager__c'){
            this.savedagencyAccountManagerName =  value;
        }else if(fieldName == 'Preferred_Sales_Person__c'){
            this.savedsalesPerson =  value;
        }

        this.agentUpdatesToInsert[fieldName] = value;
        this.agentUpdatesToInsert['Agency_Name__c'] = this.savedAgencyName;
    }

    handleBankUpdateFileDownload() {
        bankDetails({ agentData: this.bankUpdatesToInsert })
            .then(content => {
                this.downloadFile(content, 'Bank Account Confirmation Letter.pdf');
            })
            .catch(error => {
                console.error('Error:', JSON.stringify(error));
            });
    }


    @track isBankUploadDocsScreen = false
    @track isAgentUploadDocsScreen = false

    handleBankUpdateSubmission() {
        if (this.validateFields()) {
            this.showSpinner = true;
            insertBankDetailsUpdate({ recToInsert: this.bankUpdatesToInsert, recordType: 'Bank_Detail_Update' })
                .then((result) => {
                    console.log(':::result::' + result);
                    if (result != null && result != undefined && result != '') {
                        this.agentOnboardingId = result[0].Id;
                        this.regNum = result[0].Registration_Number__c;
                         console.log('reg',result)
                        this.isBankUploadDocsScreen = true
                        this.showSpinner = false;
                    }
                }).catch((err) => {
                    console.log(':::Error::' + JSON.stringify(err));
                    this.showSpinner = false;
                    this.showToastMessage('Error occurred while submitting request', 'error', 'error');
                    window.setTimeout(() => { this.showToastBar = false }, 2000);
                });
        }
    }


    handleBankUpdateDetailsSubmission() {
        this.showScreen5 = false;
        this.showSubmittedScreen = true;
        this.showSpinner = false;
        this.isBankUploadDocsScreen = false
    }

    handleAgentDetailSubmission() {
        this.showSpinner = true;
        console.log('showSpinner true' + JSON.stringify(this.showSpinner));
        if (this.validateFields()) {
            this.showSpinner = false;
            insertBankDetailsUpdate({ recToInsert: this.agentUpdatesToInsert, recordType: 'Agent_Details_Update', tradeLicense: this.tradeLicenseEntered })
                .then((result) => {
                    console.log(':::result::' + result);
                    if (result != null && result != undefined && result != '') {
                        // this.showScreen6 = false;
                        // this.showSubmittedScreen = true;
                        this.isAgentUploadDocsScreen = true
                        this.agentOnboardingId = result[0].Id;
                        this.regNum = result[0].Registration_Number__c;
                        // this.callSharepointIntegrationHelper(this.filesToUpload, this.agentOnboardingId);
                        // this.showSpinner = false;
                    }
                }).catch((err) => {
                    console.log(':::Error::' + JSON.stringify(err));
                    this.showSpinner = false;
                    this.showToastMessage('Error occurred while submitting request', 'error', 'error');
                    window.setTimeout(() => { this.showToastBar = false }, 2000);
                });
        }
    }

    handleUpdateAgentDetailSubmission() {
        this.showScreen6 = false;
        this.showSubmittedScreen = true;
        this.showSpinner = false;
        this.isAgentUploadDocsScreen = false
    }

    handleVATDownload() {
        vatDetails({ agentData: this.agentRecToInsert })
            .then(content => {
                this.downloadFile(content, 'VAT Disclosure.pdf');
            })
            .catch(error => {
                console.error('Error:', JSON.stringify(error));
            });
    }

    handleFileDownload() {
        bankDetails({ agentData: this.agentRecToInsert })
            .then(content => {
                this.downloadFile(content, 'Bank Account Confirmation Letter.pdf');
            })
            .catch(error => {
                console.error('Error:', JSON.stringify(error));
            });
    }

    handleNOCUpdateFileDownload() {
        nocDetails({ agentData: this.agentRecToInsert })
            .then(content => {
                this.downloadFile(content, 'NOC Confirmation Letter.pdf');
            })
            .catch(error => {
                console.error('Error:', JSON.stringify(error));
            });
    }

    downloadFile(content, fileName) {
        const element = document.createElement('a');
        element.href = 'data:application/pdf;base64,' + content;
        element.download = fileName;
        document.body.appendChild(element);
        element.click();
        document.body.removeChild(element);
    }

    vatFileClass = '';


    hanldeNextBtn() {
        this.applyFilters(this.hasBank,this.haveTrn,this.hasIBAN,this.cancelledChequeCopy,this.SOA);
        this.showSpinner = true;
        // this.hideNextButton = true;
        console.log('Spinner>>> ' + JSON.stringify(this.showSpinner));
        try {
        if (this.showScreen1 == true && this.validateFields()) {
            console.log('this.agentRecToInsert ==>' + JSON.stringify(this.agentRecToInsert));
            if(!this.validateEmailAndMobile()){
                console.log('Inside validateEmailAndMobile');
                this.showSpinner = false;
                return;
            }
            this.showSpinner = true;
            console.log('::Inside IF:::' + this.tradeLicense);
            if (this.tradeLicense != null && this.tradeLicense != '') {
                this.checkDuplicates();
            } else {
                console.log('::::Inside else::::');
                if(!this.validateEmailAndMobile()){
                    this.showSpinner = false;
                    return;
                }
                this.showScreen1 = false;
                this.showScreen2 = true;
                this.showPrevBtn = true;
                this.template.querySelector('.personal').classList.add('circle2');
                this.template.querySelector('.info').classList.add('circle1');
                this.template.querySelector('.info').classList.remove('info');
            }

            //this.showSpinner = false;
            // this.showScreen1 = false;
            // this.showScreen2 = true;
            // this.showPrevBtn = true;
            // this.template.querySelector('.personal').classList.add('circle2');
            // this.template.querySelector('.info').classList.add('circle1');
            // this.template.querySelector('.info').classList.remove('info');
        } else if (this.showScreen2 == true && this.validateFields()) {
            if(!this.validateEmailAndMobile()){
                console.log('Inside validateEmailAndMobile');
                this.showSpinner = false;
                return;
            }
            if (this.passport != null && this.passport != '' && this.idNumber != null || this.idNumber != '') {
                this.checkDuplicates2();
            } else {
                this.showScreen2 = false;
                this.showScreen3 = true;
                this.showPrevBtn = true;
                this.template.querySelector('.bank').classList.add('circle3');
                this.template.querySelector('.bank').classList.remove('bank');
                this.template.querySelector('.circle2').classList.remove('circle2');
                //this.showSpinner = false;
            }
        } else if (this.showScreen3 === true) {
            this.isScreen3Click =true
            this.hideNextButton = true;
            if(!this.validateEmailAndMobile()){
                this.hideNextButton = false;
                console.log('Inside validateEmailAndMobile');
                this.showSpinner = false;
                return;
            }
            // Validate fields and check IBAN Number
            if (!this.validateFields()) {
                // Prevent navigation if validation fails
                this.showToastMessage('Please fill in all required fields.', 'error', 'error');
                this.hideNextButton = false;
                window.setTimeout(() => { this.showToastBar = false }, 2000);
            } else if (this.IbanNum != undefined && this.IbanNum != null && this.IbanNum != '' && this.isIBANMandatory ){
                if (this.IbanNum.length < 23 ) {
                    // IBAN validation fails
                    this.hideNextButton = false;
                    this.showToastMessage('Please enter a valid IBAN Number', 'error', 'error');
                    window.setTimeout(() => { this.showToastBar = false }, 2000);
                }else{
                    this.isScreen3Click = true
                    this.insertOnboardingrequest();
                }
            } else {
                /*this.showScreen3 = false;
                this.showScreen4 = true;
                this.showPrevBtn = true;
                this.showSubmitBtn = true;
                this.template.querySelector('.attach').classList.add('circle4');
                this.template.querySelector('.attach').classList.remove('attach');
                this.template.querySelector('.circle3').classList.add('bank');
                this.template.querySelector('.circle3').classList.remove('circle3');

                if (this.haveTrn) {
                    this.vatFileClass = 'validate';
                } else {
                    this.vatFileClass = '';
                }*/
                this.isScreen3Click = true
                this.insertOnboardingrequest(); //added 8/3
                //this.showSpinner = false;

            }
        }else if(this.showScreen4 === true){
            if (!this.validateFields()) {
                // Prevent navigation if validation fails
                this.showToastMessage('Please fill in all required fields.', 'error', 'error');
                window.setTimeout(() => { this.showToastBar = false }, 2000);
            }else{
                this.isScreen3Click = true
                this.insertOnboardingrequest(); 
            }

        }
        setTimeout(() => {
            this.showSpinner = false;
            console.log('Spinner set to false after 2 seconds');
        }, 2000);
        }
        catch(error){
            console.log('error ==>', JSON.stringify(error));
            console.log('error ==>', error);
        }
    }

    validateEmailAndMobile() {
        var isValid = true;
        var countryCode = this.agentRecToInsert["Country_Code__c"] ? this.agentRecToInsert["Country_Code__c"] : '';

        for (const field in this.agentRecToInsert) {
            if (field.toLowerCase().includes('email') && this.agentRecToInsert[field] != undefined && this.agentRecToInsert[field] != "") {

            let email = this.agentRecToInsert[field];
            const validEmailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,10}$/;
            // Comment these lines as they require the option to enter characters after "".com" Ex: .com.ae
            //const invalidComAfterSpecificDomainRegex = /@([a-zA-Z0-9.-]+)\.com(?!$)/;
            //const multipleComRegex = /\.com.*\.com/;
                if (email != undefined && email != "") {
                    if (validEmailRegex.test(email)) {
                        // Extract domain part
                        let domain = email.substring(email.indexOf("@") + 1).toLowerCase();
                        let comCount = (domain.match(/\.com/g) || []).length;
                        if (comCount > 1){
                            this.showToastMessage(
                                'Invalid email: Multiple ".com" segments are not allowed.',
                                'Error',
                                'error'
                            );
                            isValid = false;
                            this.showSpinner = false;
                            return;
                        }
                    } else {
                        this.showToastMessage('Please provide a valid email Id', 'Error', 'error');
                        isValid = false;
                        this.showSpinner = false;
                        return;
                    }
                }
            }
            if ((field.toLowerCase().includes('mobile') || field.toLowerCase().includes('phone') && !field.toLowerCase().includes('code')) && this.agentRecToInsert[field] != undefined && this.agentRecToInsert[field] != "") {
            let mobileNumber = this.agentRecToInsert[field]
                if (mobileNumber != undefined && mobileNumber != "") {
                    if (mobileNumber.startsWith('0')) {
                        this.showToastMessage('Mobile number cannot start with 0', 'Error', 'error');
                        isValid = false;
                        this.showSpinner = false;
                        // window.alert('Mobile number cannot start with 0')
                        return;                        
                    }
                    if (mobileNumber.length < 9) {
                        if(countryCode == "United Arab Emirates: 971"){
                            if (mobileNumber.length != 9) {
                                this.showToastMessage('Please enter 9 digit Mobile Number', 'Error', 'error');
                                isValid = false;
                                this.showSpinner = false;
                                return;
                            }
                        } else {
                            if (mobileNumber.length < 8) {
                                this.showToastMessage('Please enter at least 8 digits for Mobile Number', 'Error', 'error');
                                isValid = false;
                                this.showSpinner = false;
                                // window.alert('Please enter at least 8 digits for Mobile Number')
                                return;
                            }
                        }
                    }
                }
            }
        }
        return isValid;
    }

    checkDuplicates() {
        console.log('Hello');
        console.log('Is popultaed' + this.agentOnboardingId);
        console.log('this.agentRecToInsert-->', JSON.stringify(this.agentRecToInsert))
        if (this.tradeLicense.length >= 4) {
            checkDuplicate({ tradeLicense: this.tradeLicense, agencyId: this.agentOnboardingId })
                .then(result => {
                    console.log('::result::' + JSON.stringify(this.result))
                    if (result.length == 0) {
                        console.log('::Inside result::' + result);
                        this.showScreen1 = false;
                        this.showScreen2 = true;
                        this.showPrevBtn = true;
                        this.template.querySelector('.personal').classList.add('circle2');
                        this.template.querySelector('.info').classList.add('circle1');
                        this.template.querySelector('.info').classList.remove('info');
                        if (this.RERARequired == true) {
                            this.template.querySelectorAll('.rera').forEach(element => {
                                element.classList.add('validate');
                            });
                        }
                    } else {
                        this.showToastMessage('Duplicate Trade License Found', 'error', 'error');
                        this.showSpinner = false;
                        window.setTimeout(() => { this.showToastBar = false }, 2000);
                    }
                })
                .catch(err => {
                    console.log(':::Error in duplicate::' + JSON.stringify(err));
                });
        } else {
            this.showToastMessage('Trade license is not valid', 'error', 'error');
            this.showSpinner = false;
            window.setTimeout(() => { this.showToastBar = false }, 2000);
        }
    }

    checkDuplicates2() {
        if (this.passport != '' && this.idNumber != '') {
            checkDuplicatesScreen2({ passport: this.passport, eid: this.idNumber, agencyId: this.agentOnboardingId })
                .then(result => {
                    console.log('::result::' + result);
                    if (result.length == 0) {
                        console.log('::Inside result::' + result);
                        this.showScreen2 = false;
                        this.showScreen3 = true;
                        this.showPrevBtn = true;
                        this.template.querySelector('.bank').classList.add('circle3');
                        this.template.querySelector('.bank').classList.remove('bank');
                        this.template.querySelector('.circle2').classList.remove('circle2')
                        // if (this.RERARequired == true) {
                        //     this.template.querySelectorAll('.rera').forEach(element => {
                        //         element.classList.add('validate');
                        //     });
                        // }
                    } else {
                        this.showToastMessage('Duplicate Passport No or EID Number Found', 'error', 'error');
                        this.showSpinner = false;
                        window.setTimeout(() => { this.showToastBar = false }, 2000);
                    }
                })
                .catch(err => {
                    console.log(':::Error in duplicate::' + JSON.stringify(err));
                });
        } else {
            this.showToastMessage('Please enter Passport No or Id Number', 'error', 'error');
            this.showSpinner = false;
            window.setTimeout(() => { this.showToastBar = false }, 2000);
        }
    }

    handlePrevBtn() {
        this.bankAvaliability = false
        this.hideNextButton = false;
        if (!this.isAgencyTypeIndividual && this.tabName != 'detailsUpdate' && this.tabName != 'bankUpdate') {
        if (this.showScreen2 == true) {
            this.showScreen2 = false;
            this.showScreen1 = true;
            this.showPrevBtn = false;
            this.template.querySelector('.personal').classList.remove('circle2');
            this.template.querySelector('.circle1').classList.add('info');
            this.template.querySelector('.circle1').classList.remove('circle1');
        } else if (this.showScreen3 == true) {
            this.showScreen3 = false;
            this.showScreen2 = true;
            this.showPrevBtn = true;
            this.template.querySelector('.circle3').classList.add('bank');
            this.template.querySelector('.circle3').classList.remove('circle3');
            this.template.querySelector('.personal').classList.add('circle2');
        } else if (this.showScreen4 == true) {
            this.showScreen4 = false;
            this.showScreen3 = true;
            this.showPrevBtn = true;
            this.showSubmitBtn = false;
            this.template.querySelector('.circle4').classList.add('attach');
            this.template.querySelector('.circle4').classList.remove('circle4');
            this.template.querySelector('.bank').classList.add('circle3');
        }
    }else if(this.tabName != 'detailsUpdate' &&  this.tabName != 'bankUpdate') {
        if (this.showScreen3 == true) {
            this.showScreen3 = false;
            this.showScreen2 = true;
            this.showPrevBtn = false;

            this.template.querySelector('.circle3').classList.add('bank');
            this.template.querySelector('.circle3').classList.remove('circle3');
            
            /*this.template.querySelector('.circle3').classList.add('bank');
            this.template.querySelector('.circle3').classList.remove('circle3');
            this.template.querySelector('.personal').classList.add('circle2');*/

            

        } else if (this.showScreen4 == true) {
            this.showScreen4 = false;
            this.showScreen3 = true;
            this.showPrevBtn = true;
            this.showSubmitBtn = false;
            this.template.querySelector('.circle4').classList.add('attach');
            this.template.querySelector('.circle4').classList.remove('circle4');
            this.template.querySelector('.bank').classList.add('circle3');
        }
    }else if(this.tabName == 'detailsUpdate'){
        this.showScreen6 = true;
        this.isAgentUploadDocsScreen = false;
        this.showPrevBtn = false;
        //this.showSubmitBtn = false;
    }else if(this.tabName == 'bankUpdate'){
        this.showScreen5 = true;
        this.isAgentUploadDocsScreen = false;
        this.showPrevBtn = false;
    }
    }

    validateFields() {
        var isValid = true;
        this.showSpinner = false;

         if (this.showScreen3) {
        // Validation logic for Screen 3
        const inputFields = [...this.template.querySelectorAll('.bankfield')];
        console.log('inputFields length-->', inputFields.length);

        // If no input fields are found, skip validation and return true
        if (inputFields.length === 0) {
            console.warn('No input fields found with class .bankfield');
            return true;
        }else{
            
        }

        // Proceed with validation if input fields are found
        const isInputsCorrect = inputFields.reduce((validSoFar, inputField) => {
            // Check for mandatory fields if `isMandatory` is true
            if (this.isMandatory && (inputField.value === '' || inputField.value === undefined)) {
                console.log('isMandatory-->', this.isMandatory);
                inputField.setCustomValidity('This field is required.');
            } else {
                inputField.setCustomValidity(''); // Clear custom error
            }

            inputField.reportValidity();
            return validSoFar && inputField.checkValidity();
        }, true);

        console.log(':::isInputsCorrect for Screen 3:::', isInputsCorrect);
        return isInputsCorrect;
    }

        if (!this.showScreen4) {
            const isInputsCorrect = [...this.template.querySelectorAll('.validate')]
                .reduce((validSoFar, inputField) => {
                    inputField.reportValidity();
                    return validSoFar && inputField.checkValidity();
                }, true);

            console.log(':::isInputsCorrect:::' + isInputsCorrect);
            return isInputsCorrect;
        } else if (this.showScreen4) {
            this.documents.forEach(doc => {
                if (doc.IsRequired__c && (!doc.file || !doc.file.name)) {
                    console.log(':::::report validity::::');
                    console.log('::::total files before::' + this.totalFiles);
    
                    if (this.agencyType === 'Individual') {
                        this.totalFiles -= 2;
                    }
    
                    console.log('::::total files after::' + this.totalFiles);
    
                    this.showToastMessage('Required Files Missing', 'error', 'error');
                    window.setTimeout(() => { this.showToastBar = false }, 2000);
                    isValid = false;
                }
            });
            return isValid;
        }
    }

    generateCaptchaCode() {
        generateCaptchaCode()
            .then(result => {
                this.captchaCodeGenerated = result;
                console.log(':::::captcha code:::' + this.captchaCodeGenerated);
            })
            .catch(err => {
                console.log(':::error in captcha' + JSON.stringify(err));
            });
    }

    handleRefresh() {
        this.generateCaptchaCode();
    }
    handleCaptchaChange(event) {
        if (event.target.value != '' && event.target.value != undefined) {
            this.captchaCodeEntered = event.target.value;
            if (this.captchaCodeEntered == this.captchaCodeGenerated) {
                this.captchVerified = true;
                //if (this.termsConditions) {
                this.enableSubmitBtn = false;
                this.template.querySelector('.submitfinal').classList.add('finalnext');
                this.template.querySelector('.submitfinal').classList.remove('finalnextdisable');
                // } else {
                //     this.enableSubmitBtn = true;
                // }
                this.invalidCaptcha = false;
            } else {
                this.captchVerified = false;
                if (this.template.querySelector('.submitfinal').classList.contains('finalnext')) {
                    this.template.querySelector('.submitfinal').classList.remove('finalnext');
                }
                if (!this.template.querySelector('.submitfinal').classList.contains('finalnextdisable')) {
                    this.template.querySelector('.submitfinal').classList.add('finalnextdisable');
                }
                this.enableSubmitBtn = true;
                this.invalidCaptcha = true;
            }
        }
        console.log('::::captcha entered::' + this.captchaCodeEntered);
    }

    showToastMessage(toastMessage, toastType, toastIcon) {
        this.toastMessage = toastMessage;
        this.toastType = toastType;
        this.toastIcon = 'utility:' + toastIcon;
        this.showToastBar = true;
        setTimeout(() => {
            this.showToastBar = false;
        }, 3000);
    }

    hideToast() {
        this.showToastBar = false;
    }
    hideModalBox() {
        this.showFilePreview = false;
    }

    // handlePreviewClick(event) {
    //     console.log('Preview');
    //     this.showFilePreview = true;
    //     const fileName = event.target.dataset.name;

    //     console.log('Requested File Name:', fileName);

    //     console.log('filesToUpload', JSON.stringify(this.filesToUpload));
    //     let fileFound = false;
    //     for (let i = 0; i < this.filesToUpload.length; i++) {
    //         if (this.filesToUpload[i].fileName === fileName) {
    //             const fileData = this.filesToUpload[i].fileBody; // Assuming fileBody contains base64 data
    //             console.log('File Found:', fileData);

    //             // Check if the file data is available
    //             if (fileData && typeof fileData === 'string' && fileData.length > 0) {
    //                 fileFound = true;
    //                 this.convertToPdf(fileData);
    //             } else {
    //                 console.log('File Data Not Found!');
    //             }
    //             break; // Break the loop once the file is found
    //         }
    //     }

    //     if (!fileFound) {
    //         console.log('File Not Found!');
    //     }
    // }

    // convertToPdf(base64String) {
    //     if (base64String) {
    //         const byteCharacters = atob(base64String);
    //         console.log('Byte Characters:', byteCharacters);

    //         const byteNumbers = new Array(byteCharacters.length);
    //         for (let i = 0; i < byteCharacters.length; i++) {
    //             byteNumbers[i] = byteCharacters.charCodeAt(i);
    //         }
    //         console.log('Byte Numbers:', byteNumbers);

    //         const byteArray = new Uint8Array(byteNumbers);
    //         console.log('Byte Array:', byteArray);

    //         const blobData = new Blob([byteArray], { type: 'application/pdf' });
    //         console.log('Blob Size:', blobData.size);

    //         const blobUrl = URL.createObjectURL(blobData);
    //         console.log('Blob URL:', blobUrl);

    //         // Set the blob URL to the tracked property
    //         this.blobUrl = blobUrl;

    //         // Load the PDF into the iframe
    //         this.loadpdf();
    //     }
    // }

    // loadpdf() {
    //     const pdfFrame = this.template.querySelector('#pdfFrame');
    //     if (pdfFrame && pdfFrame.contentWindow) {
    //         // Set the src attribute of the iframe dynamically
    //         pdfFrame.src = this.blobUrl;
    //     } else {
    //         console.error('PDF Frame or content window not available.');
    //     }
    // }

    //@track imageData = [];
    @track isShowModalImage;
    hideModalBoxImage() {
        this.isShowModalImage = false;
    }
    openfileUpload(event) {
        const file = event.target.files[0]
        const docName = event.target.name
        const sanitizedFileName = file.name.replace(/[^a-zA-Z0-9. ]/g, '_'); 
        if(this.agentOnboardingId == null || this.agentOnboardingId == undefined){
            this.insertOnboardingrequest();
        }
        
        var reader = new FileReader()
        reader.onload = () => {
            var base64 = reader.result.split(',')[1]
            uploadFile({ base64: base64, filename: sanitizedFileName, recordId: this.agentOnboardingId, docType: docName }).then(result => {
                console.log('result', result)
                this.docIds.push(result);
                console.log('fileData....' + JSON.stringify(this.fileData))
                for (let i = 0; i < this.documents.length; i++) {
                    console.log('this.documents[i].Label....' + this.documents[i].Label + '...........' + docName)

                    if (this.documents[i].Document_Type__c == docName) {
                        this.documents[i].hasFile = true;
                        this.documents[i].file = { "name": sanitizedFileName, "documentId": result ,"doctype": docName};
                        if (this.fileNames.includes(sanitizedFileName)) {
                            LightningAlert.open({
                                message: '"' + sanitizedFileName + '" is Already Uploaded. Please Upload a different file/with different name',
                                theme: 'error', // 'success', 'error', 'warning', 'info'
                                label: 'Error',
                            });
                            console.log(result + 'false' + sanitizedFileName + docName)
                            this.removeFile(result, false, sanitizedFileName, docName);
                        }
                        else {
                            const obj = {
                                id: result,
                                docType: docName,
                                fileName: sanitizedFileName
                            }
                            this.fileNames.push(sanitizedFileName)
                            this.uploadedFiles.push(obj);
                        }
                        console.log('this.documents[i].file....' + JSON.stringify(this.documents[i].file))
                    }
                }
            })
            this.fileData = {
                'filename': sanitizedFileName,
                'base64': base64,
                'recordId': this.agentOnboardingId
            }
        }
        reader.readAsDataURL(file)
        console.log('file....' + JSON.stringify(file))
        // this.uploadFile();
    }
    handlePreviewClick(event) {
        const fileId = event.target.dataset.fileId;
        // Logic to handle file preview using fileId
        this[NavigationMixin.Navigate]({
            type: 'standard__namedPage',
            attributes: {
                pageName: 'filePreview'
            },
            state: {
                selectedRecordId: fileId
            }
        });
        console.log('Preview file with ID: ', fileId);
    }

    handleRemoveFile(event) {
        const fileId = event.target.dataset.fileId;
        const documentName = event.target.dataset.doctype;
        const fileName = event.target.name
        this.removeFile(fileId, true, fileName, documentName);
        console.log('Removed file with ID: ', fileId);
        console.log('documentName...' + documentName)
        console.log('event.target.value...' + event.target.value)
        console.log('fileName...' + fileName)
    }
    removeFile(fileId, notDup, fileName, docName) {
        console.log('fileId...' + fileId)
        console.log('docName...' + docName)
        deleteDocument({ contentDocumentId: fileId })
            .then((result) => {
                //this.filesToUpload = this.filesToUpload.filter(file => file.fileId !== fileId);
                this.documents = this.documents.map(doc => {
                    if (doc.Document_Type__c == docName) {
                        return { ...doc, file: {}, hasFile: false };
                    }
                    return doc;
                });
                this.uploadedFiles = this.uploadedFiles.filter(file => file.id !== fileId);
                console.log('after delete this.documents' + JSON.stringify(this.documents))
                if (notDup) {
                    LightningAlert.open({
                        message: 'Record deleted successfully',
                        theme: 'success', // 'success', 'error', 'warning', 'info'
                        label: 'Success',
                    });
                }
            })
            .catch(error => {
                // Show error message
                // LightningAlert.open({
                //     message: error.body.message,
                //     theme: 'error',
                //     label: 'Error Deleting Record',
                // });
            });
        if (notDup) {
            this.fileNames = this.fileNames.filter(name => name !== fileName);
        }
    }

    applyFilters(hasBank, haveTrn,hasIBAN,cancelledChequeCopy,SOA) {
        let filteredDocuments = [...this.documentsCopy];
    
        // Exclude NOC if hasBank = true
        if (hasBank) {
            filteredDocuments = filteredDocuments.filter(
                doc => doc.Document_Type__c !== 'NOC - BANK ACCOUNT'
            );

            if(hasIBAN){
                filteredDocuments = filteredDocuments.filter(
                    doc => doc.Document_Type__c !== 'Bank Letter'
                ); 
            }else{
                filteredDocuments = filteredDocuments.filter(
                    doc => doc.Document_Type__c !== 'IBAN Letter'
                ); 
            }
            if(cancelledChequeCopy){
                filteredDocuments = filteredDocuments.filter(
                    doc => doc.Document_Type__c !== 'SOA'
                ); 
            }
            if(SOA){
                filteredDocuments = filteredDocuments.filter(
                    doc => doc.Document_Type__c !== 'Cancelled Cheque Copy'
                ); 
            }
        } else {
            // Exclude all bank-related documents if hasBank = false
            const bankRelatedDocs = [
                'IBAN Letter',
                'Company Bank Letter',
                'SOA',
                'Cancelled Cheque Copy',
                'Bank Letter'
            ];
            filteredDocuments = filteredDocuments.filter(
                doc => !bankRelatedDocs.includes(doc.Document_Type__c)
            );
        }
    
        // Include TRN or VAT Declaration based on haveTrn
        if (haveTrn) {
            filteredDocuments = filteredDocuments.filter(
                doc => doc.Document_Type__c !== 'VAT Declaration'
            );
        } else {
            filteredDocuments = filteredDocuments.filter(
                doc => doc.Document_Type__c !== 'TRN'
            );
        }
    
        console.log('Filtered Documents:', filteredDocuments.map(doc => doc.Document_Type__c));
        this.documents = filteredDocuments;
    }

    preventTextEntry(event) {
        event.preventDefault(); // Prevents manual text entry
    }
    
}