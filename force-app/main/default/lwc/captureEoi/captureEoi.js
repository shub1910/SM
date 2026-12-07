import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import insertEOI from '@salesforce/apex/EOIController.insertEOI';
import updateEOI from '@salesforce/apex/EOIController.updateEOI';
import getLeadFields from '@salesforce/apex/EOIController.getLeadFields';
import pickListValueDynamically from '@salesforce/apex/EOIController.pickListValueDynamically';
import uploadFile from '@salesforce/apex/UploadFileswithStandardDocuController.uploadFile';
import deleteDocsOnServer from '@salesforce/apex/ContentManagerController.deleteContentDocList';
import updateDocumentType from '@salesforce/apex/ContentManagerController.updateDocumentType';
import getDocumentListfromcontent from '@salesforce/apex/UploadFileswithStandardDocuController.getDocumentListfromcontent';
import getProjectByName from '@salesforce/apex/EOIController.getProjectByName';
import getProjectUnitTokenAmount from '@salesforce/apex/EOIController.getProjectUnitTokenAmount';
import getEOIDocuments from '@salesforce/apex/EOIController.getEOIDocuments';
import minEoiAmount from '@salesforce/label/c.Min_EOI_Amount';
import LightningConfirm from 'lightning/confirm';
import ResolutionSummary from '@salesforce/schema/Incident.ResolutionSummary';
import { reduceErrors } from 'c/ldsUtils';
import uploadDocument from '@salesforce/apex/UploadFileController.uploadDocument';


export default class CaptureEoi extends NavigationMixin(LightningElement) {

    @api paramValue;
    @api filterName;
    @api toast;
    @track isModalOpen = false;
    @track showSpinner = false;
    @track disableAllFields = false;
    @track hideExchangeRate = true;
    @track currencyValue;
    @track originalAmount = 0;
    @track exchangeRate = 1;
    detailsPage = true;
    @track eoiData = {};
    @track emiratesRequired = false;
    @track passportRequired = true;
    @track showBankFields = false;
    @track showChequeFields = false;
    @track showCompanyFields = false;
    @track showIndividualFields = false;
    @track showCreditCard = false;
    @track countryCodeOptions = [];
    @track paymentModeOptions = [];
    @track chequeFile;
    @track showFileName = false;
    @track bankFile;
    @track POSFile;
    @track filesToUpload = [];
    @track documentsToUpload = [];
    @track today;
    @track tradeLicense;
    @track passport;
    @track passportSec;
    @track emirates;
    @track emiratesSec;
    @track emiratesRequiredSec;
    @track passportRequiredSec;
    @track paymentProof;
    @track showPaymentProof = false;
    @track secondaryRequired = false;
    @track showrightSec = true;
    @track showrightFirst = false;
    @track showrightPayment = false;
    @track showrightInfo = false;
    @track showrightCompany = false;
    @track eidNumber;
    @track secondaryEid;
    @track residencyType = '';
    @track residencyTypeSec = '';
    @track seccountryCode = 'United Arab Emirates: 971';
    @track primarycountryCode = 'United Arab Emirates: 971';
    @track secCountry = 'United Arab Emirates';
    @track country = 'United Arab Emirates';
    @track bookingType;
    @track isAgencyNameRequired = false;
    @track disableUnregisteredAgent = false;
    @track showSecondaryApplicantSection = true;
    requiredFieldMissingError = '';
    @track showInformationFields = true;
    @track minimunEoiAmount = 0;
    @track minAmtErrMsg = '';
    @track thirdPartyOptions = [{ 'label': 'Yes', 'value': 'Yes' }, { 'label': 'No', 'value': 'No' }];
    @track thirdParty = false;
    @track passportCopyName;
    @track nationalIDcopy;
    @track unitPreferenceValueSet = [];
    @track unitPreferenceList = [];
    @track popList = [];
    @track insertedMopList = [];
    @track inventoryDataList = [];
    totalEOIAmountForInventory = 0;
    totalEOIAmount = 0;
    @track tokenAmounts = {}

    @track recId;
    @track polling = false;
    @track intervalId;
    @track showDeleteButton = false;
    @track c = false;

    disableDP = false;
    @track showpopDetails = false;

    showrightUnitPreference = false;
    showUnitPreference = false;


    @track secondaryFieldNames = ['First_Name_Secondary__c', 'Last_Name_Secondary__c', 'Email_Address_Secondary__c', 'Mobile_Secondary__c', 'Resident_Type_Secondary__c',
        'SecondApplicantPassport__c', 'Passport_Expiry_Secondary__c', 'Emirates_ID_No_Secondary__c', 'Emirates_Expiry_Secondary__c',
        'Secondary_Applicant_Address__c', 'Secondary_Country__c', 'Secondary_City__c', 'Secondary_Postal_Code__c'];

    get acceptedFormats() {
        return ['.pdf', '.png', '.jpg', '.jpeg'];
    }

    connectedCallback() {
        this.today = new Date().toISOString().slice(0, 10);
        this.getPicklistValues({ 'sobjectType': 'EOI__c' }, 'Country_Code__c');
        this.minimunEoiAmount = Number(minEoiAmount);
        this.minAmtErrMsg = `Deposit Amount(AED) should be greater than or equal to ${minEoiAmount}`;
        this.eoiData['Deposit_Amount__c'] = 0;
        this.eoiData['Exchange_Rate__c'] = 1;

        this.getUnitPreferenceValues({ 'sobjectType': 'Unit_Preference__c' }, 'Unit_Preference__c');
        this.getPicklistValues({ 'sobjectType': 'Mode_Of_Payment__c' }, 'Payment_Mode__c');
        this.addNewRow();
        this.addNewPOPRow();
    }


    leadFilter = {
        criteria: [
            {
                fieldPath: 'Status',
                operator: 'ne',
                value: 'Closed Won'
            },
            {
                fieldPath: 'RecordType.DeveloperName',
                operator: 'in',
                value: ['Business_Lead', 'Person_Lead']
            }
        ],
        filterLogic: '1 AND 2'
    };
    
    leadMatching = {
        primaryField: { fieldPath: 'Name' },
        additionalFields: [{ fieldPath: 'Lead_Id__c' }]
    };
    
    leadDisplay = {
        primaryField: 'Name',
        additionalFields: ['Lead_Id__c']
    };

    handleLeadChange(event) {
        this.eoiData.Lead__c = event.detail.recordId;
        this.loadLeadInfo(this.eoiData.Lead__c);
    }

    

    get isEexistingLead() {
        return this.eoiData.Existing_Lead__c === 'Yes';
    }

    //MS
    @track computedEoiDataDisable = {};
    setEoiDataDisable(eoiData) {
        this.computedEoiDataDisable = {}; // reset
    
        if (eoiData && eoiData.Existing_Lead__c === 'Yes') {
            Object.keys(eoiData).forEach(field => {
                if (field !== 'Existing_Lead__c') {
                    this.computedEoiDataDisable[field] = !!eoiData[field];
                }
            });
        } else {
            Object.keys(eoiData || {}).forEach(field => {
                this.computedEoiDataDisable[field] = false;
            });
        }
    }
    //MS
    get eoiDataDisable() {
        let disableAll = null;
    
        if (this.disableAllFields) {
            disableAll = true; 
        }else if (!this.isEexistingLead && !this.disableAllFields) {
            disableAll = false; 
        } 
    
        if (disableAll !== null) {
            const allFields = {};
            Object.keys(this.computedEoiDataDisable).forEach(field => {
                allFields[field] = disableAll;
            });
            return allFields;
        }
    
        return this.computedEoiDataDisable;
    }
    
    
    

    get disableBuyerType() {
        return this.disableAllFields || this.eoiData?.Existing_Lead__c === 'Yes';
    }
//K1
    get isBuyerDisabled(){
        if(this.disableAllFields){
            return true;
        } else if( this.eoiData?.Existing_Lead__c  ==='Yes'){
            return false;
        } else{
            return false;
        }
    }
//K1

    // Mapping for Business (Company) buyer type
    businessFieldMap = {
        FirstName: 'Representative_First_Name__c',
        MiddleName: 'Representative_Middle_Name__c',
        LastName: 'Representative_Last_Name__c',
        Email: 'Company_Email__c',
        MobilePhone: 'Mobile__c',
        Mobile_Country_Code__c: 'Country_Code__c',
        Trade_License_Number__c: 'Trade_License_Number__c',
        Trade_License_Expiry_Date__c: 'Trade_License_Expiry_Date__c',
        Company: 'Company_Name__c',
        Nationality__c: 'Country__c',
        Country_of_Residence__c: 'Country_of_Residence__c',
        LeadSource : 'FTHB__c',   //K2
    };

    // Mapping for Person (Individual) buyer type
    individualFieldMap = {
        FirstName: 'First_Name__c',
        MiddleName: 'Middle_Name__c',
        LastName: 'Last_Name__c',
        Email: 'Email_Address__c',
        MobilePhone: 'Mobile__c',
        Mobile_Country_Code__c: 'Country_Code__c',
        Passport__c: 'Passport_No__c',
        Passport_Expiry_Date__c: 'Passport_Expiry_Date__c',
        National_Id__c: 'National_ID_Number__c',
        National_Id_Expiry_Date__c: 'National_ID_Expiry_Date__c',
        Address_Line_1__c: 'First_Applicant_Address__c',
        City: 'Cities__c',
        PostalCode: 'Postal_Code__c',
        Nationality__c: 'Country__c',
        Country_of_Residence__c: 'Country_of_Residence__c',
        LeadSource : 'FTHB__c',   //K2
    };





    displayItem(args) {
        this.values = []; //initialize first
        this.totalEOIAmountForInventory = 0;
        this.inventoryIds = [];
        args.map(element => {
            this.values.push(element.label);
            this.inventoryIds.push(element.value);
            console.log(element.value);
        });
        this.isItemExists = (args.length > 0);
        if (this.isItemExists) {
            getInventoryList({ inventoryIds: this.inventoryIds })
                .then(result => {
                    console.log(result);
                    this.inventoryDataList = result;
                    this.totalEOIAmountForInventory = this.inventoryDataList.reduce((sum, item) => {
                        return sum + (item.Token_Amount_Number__c || 0);
                    }, 0)
                    this.eoiData.Deposit_Amount__c = (this.totalEOIAmountForInventory + this.totalEOIAmount);
                    this.showInterestedUnit = (args.length > 0);
                })
                .catch(err => {
                    console.log('error in getInventoryList ' + JSON.stringify(err));
                });
        }
        this.selectedItemsToDisplay = this.values.join(', ');
    }

    // Akshay
    addNewRow(event) {
        this.unitPreferenceList = this.unitPreferenceList.filter(item => item !== null);
        this.showDeleteButton = this.unitPreferenceList.length == 0 ? false : true;
        let unitPreference = {
            'EOI__c': null, 'index': this.unitPreferenceList.length,
            'No_Of_Units__c': 0, 'EOI_Amount__c': 0, 'showDeleteButton': this.showDeleteButton
        };
        this.unitPreferenceList.push(unitPreference);
        console.log('addNewRow unitPreferenceList ', JSON.stringify(this.unitPreferenceList));
    }

    addNewPOPRow(event) {
        this.popList = this.popList.filter(item => item !== null);
        let showPopDeleteButton = this.popList.length == 0 ? false : true;
        let popInstance = { "index": this.popList.length, "showpopDelButton": showPopDeleteButton };
        this.popList.push(popInstance);
        console.log('paymentModeOptions ==>', JSON.stringify(this.paymentModeOptions));
    }

    // Akshay
    unitPreferenceValueChanged(event) {
        console.log('preference name ', event.target.name, '  Value  ', event.detail.value, '  data id  ', event.target.dataset.id);
        let indx = event.target.dataset.id;
        if (event.target.name === 'Unit_Preference__c') {
            this.unitPreferenceList[indx].Unit_Preference__c = event.detail.value;
            this.unitPreferenceList[indx].No_Of_Units__c = 0;
            this.unitPreferenceList[indx].EOI_Amount__c = 0;
            this.unitPreferenceList[indx].minimunEoiAmount = 0;

            if (event.detail.value == 'Retail') {
                let retailMinEoiAmt = this.tokenAmounts.Token_Amount_for_Retail_Units__c;
                this.minimunEoiAmount = retailMinEoiAmt;
                this.minAmtErrMsg = `Deposit Amount(AED) should be greater than or equal to ${retailMinEoiAmt}`;
                this.unitPreferenceList[indx].minimunEoiAmount = retailMinEoiAmt;
                this.unitPreferenceList[indx].minAmtErrMsg = `Deposit Amount(AED) should be greater than or equal to ${retailMinEoiAmt}`;
                this.unitPreferenceList[indx].amountPerUnit = this.unitPreferenceList[indx].Amount_Per_Unit__c = retailMinEoiAmt;
            } else if (event.detail.value == 'Commercial Office') {
                let commercialMinEoiAmt = this.tokenAmounts.Token_Amount_for_Commercial_Units__c;
                this.minimunEoiAmount = commercialMinEoiAmt;
                this.minAmtErrMsg = `Deposit Amount(AED) should be greater than or equal to ${commercialMinEoiAmt}`;
                this.unitPreferenceList[indx].minimunEoiAmount = commercialMinEoiAmt;
                this.unitPreferenceList[indx].minAmtErrMsg = `Deposit Amount(AED) should be greater than or equal to ${commercialMinEoiAmt}`;
                this.unitPreferenceList[indx].amountPerUnit = this.unitPreferenceList[indx].Amount_Per_Unit__c = commercialMinEoiAmt;
            } else {
                let mintokenAmount = this.tokenAmounts.Unit_Type_wise_Token_Amount__c;
                this.minimunEoiAmount = mintokenAmount;
                this.minAmtErrMsg = `Deposit Amount(AED) should be greater than or equal to ${mintokenAmount}`;
                this.unitPreferenceList[indx].minimunEoiAmount = mintokenAmount;
                this.unitPreferenceList[indx].minAmtErrMsg = `Deposit Amount(AED) should be greater than or equal to ${mintokenAmount}`;
                this.unitPreferenceList[indx].amountPerUnit = this.unitPreferenceList[indx].Amount_Per_Unit__c = mintokenAmount;
            }
        } else if (event.target.name === 'No_Of_Units__c') {
            let noOfUnits = event.detail.value;
            let amountPerUnit = !this.unitPreferenceList[indx].amountPerUnit ? 0 : this.unitPreferenceList[indx].amountPerUnit;
            let eoiAmount = noOfUnits * amountPerUnit;
            this.unitPreferenceList[indx].No_Of_Units__c = noOfUnits;
            this.unitPreferenceList[indx].EOI_Amount__c = eoiAmount;
        } else if (event.target.name === "amountPerUnit") {
            let amountPerUnit = this.unitPreferenceList[indx].amountPerUnit = event.detail.value;
            this.unitPreferenceList[indx].EOI_Amount__c = amountPerUnit * this.unitPreferenceList[indx].No_Of_Units__c;
            this.unitPreferenceList[indx].Amount_Per_Unit__c = amountPerUnit;
        }
        console.log('unitPreferenceList ', JSON.stringify(this.unitPreferenceList));
        this.calculateTotalEOIAmount();
    }

    // Akshay
    removeUnitPreference(event) {
        let indx = event.target.dataset.id;
        this.unitPreferenceList.splice(indx, 1);
        this.calculateTotalEOIAmount();
    }

    removePopMop(event) {
        let indx = event.target.dataset.id;
        this.popList.splice(indx, 1);
    }

    // Akshay
    calculateTotalEOIAmount() {
        let totalAmount = 0;
        this.unitPreferenceList.forEach(element => {
            totalAmount += element.EOI_Amount__c;
        });
        console.log('totalAmount ', totalAmount);
        this.totalEOIAmount = totalAmount;
        this.eoiData.Original_Deposit_Amount__c = (this.totalEOIAmount + this.totalEOIAmountForInventory);
        this.eoiData.Deposit_Amount__c = (this.totalEOIAmount + this.totalEOIAmountForInventory);
    }

    openModal() {
        this.isModalOpen = true;
    }

    getPicklistValues(objName, fieldName) {
        pickListValueDynamically({ customObjInfo: objName, selectPicklistApi: fieldName })
            .then(result => {
                console.log(`picklist values for ${fieldName} ==>` + JSON.stringify(result));
                if (fieldName == 'Country_Code__c') {
                    this.countryCodeOptions = result;
                } else if (fieldName === "Payment_Mode__c") {
                    console.log("Inside Payment_Mode__c ==>", JSON.stringify(result));
                    this.paymentModeOptions = result;
                }
            })
            .catch(err => {
                console.log('::;error in picklist' + JSON.stringify(err));
            });
    }

    //Changes Added by Arundhati on 11-oct-2024 for mobile Validation
    keyPressHandler(event) {
        let fieldName = event.target.name;
        if (fieldName == 'Mobile__c') {
            const charCode = event.which ? event.which : event.keyCode;
            if (charCode > 31 && (charCode < 48 || charCode > 57)) {
                event.preventDefault();
            }
        }
    }

    fieldsValidation() {
        let isValid = true;
        let emailValue = '';

        // Validate Deposit Amount
        const depositAmount = parseFloat(this.eoiData.Deposit_Amount__c);
        if (!isNaN(depositAmount)) {
            if (depositAmount < this.minimunEoiAmount) {
                this.showToast('Error', `Deposit Amount (AED) should be greater than or equal to ${this.minimunEoiAmount}`, 'error');
                isValid = false;
            }
        }

        // Validate Email Based on Buyer Type
        if (this.eoiData.Buyer_Type__c === 'Individual') {
            emailValue = this.eoiData.Email_Address__c;
        } else {
            emailValue = this.eoiData.Company_Email__c;
        }
        //K1
         if (this.emiratesReq && !this.showCompanyFields && this.eoiData.National_ID_Number__c.length !='18') {
             isValid = false;
            this.showToast('Error', 'Please correct the Emirate Id', 'error');

         }
            //K1
        if (emailValue) {
            const validEmailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,10}(?:\.[a-zA-Z]{2,})*$/;
            const invalidComAfterSpecificDomainRegex = /@([a-zA-Z0-9.-]+)\.com(?!(?:\.[a-zA-Z]{2})?$)/;
            const multipleComRegex = /\.com.*\.com/;

            if (validEmailRegex.test(emailValue)) {
                if (invalidComAfterSpecificDomainRegex.test(emailValue) || multipleComRegex.test(emailValue)) {
                    this.showToast('Error', 'Invalid Email : invalid trailing characters found. Please verify the domain.', 'error');
                    isValid = false;
                }
            } else {
                this.showToast('Error', 'Please provide a valid email address.', 'error');
                isValid = false;
            }
        }
        //MS
        if (this.eoiData.Project__c == null || this.eoiData.Project__c === '') {
            this.showToast('Error', 'Please select Project to proceed', 'error');
            isValid = false;
        }

        return isValid;
    }
    // Akshay
    getUnitPreferenceValues(objName, fieldName) {
        pickListValueDynamically({ customObjInfo: objName, selectPicklistApi: fieldName })
            .then(result => {
                console.log('===>Unit_Preference__c ' + JSON.stringify(result));
                if (fieldName == 'Unit_Preference__c') {
                    this.unitPreferenceValueSet = result;
                }
            })
            .catch(err => {
                console.log('::;error in picklist' + JSON.stringify(err));
            });
    }


    //MS
    get emiratesReq() {
        return this.eoiData['Resident_Type__c'] === 'UAE'  || this.eoiData['Country_of_Residence__c'] === 'United Arab Emirates' 
        || this.eoiData['Country__c'] === 'United Arab Emirates';  
    }
    get emiratesReqClass() {

        if( this.eoiData['Resident_Type__c'] === 'UAE'  || this.eoiData['Country_of_Residence__c'] === 'United Arab Emirates'  
            || this.eoiData['Country__c'] === 'United Arab Emirates'){
            return 'inputwidth validate';
        }
        return 'inputwidth';
    }
    

    //K1
    formatEmiratesId(event) {
        
        let value = (event.target.value);
        let attrValue = value.replaceAll('-', '');
        if (attrValue.length <= 3) {
            this.eoiData['National_ID_Number__c'] = attrValue;
        } else if (attrValue.length > 3 && attrValue.length <= 7) {
            this.eoiData['National_ID_Number__c'] = attrValue.slice(0, 3) + '-' + attrValue.slice(3);
        } else if (attrValue.length > 7 && attrValue.length <= 14) {
            this.eoiData['National_ID_Number__c'] = attrValue.slice(0, 3) + '-' + attrValue.slice(3, 7) + '-' + attrValue.slice(7, 14);
        } else if (attrValue.length > 14) {
            this.eoiData['National_ID_Number__c'] = attrValue.slice(0, 3) + '-' + attrValue.slice(3, 7) + '-' + attrValue.slice(7, 14) + '-' + attrValue.slice(14);
        }
        event.target.value = this.eoiData['National_ID_Number__c'];
    }//K1

    handleChange(event) {
        try {

            if(event.detail?.campaignId){
                this.eoiData.Campaign__c = event.detail.campaignId;
                return;
            }

            let fieldName = event.target.name;
            let fieldValue = event.target.value;
            console.log('::::Field name:::' + fieldName);
            console.log(':::field value:::' + fieldValue);
            if (fieldName === 'Booking_Type__c') {
                this.isAgencyNameRequired = (fieldValue === 'Broker Sale');
                this.bookingType = fieldValue;
            }
            if (fieldName == 'Buyer_Type__c' && fieldValue == 'Company') {
                this.showCompanyFields = true;
                this.showIndividualFields = false;

                this.setDefault({
                    Country__c: '',
                    Country_of_Residence__c: ''
                });


            } else if (fieldName == 'Buyer_Type__c') {
                this.showIndividualFields = true;
                this.showCompanyFields = false;
                this.showSecondaryApplicantSection = false

                this.setDefaultIfEmpty({
                    Country_Code__c: this.primarycountryCode,
                    Country__c: this.country,
                    Country_of_Residence__c: this.country
                });
            }

        

            if (fieldName == 'Existing_Lead__c') {
                this.eoiData['Buyer_Type__c'] = '';

                const leadFieldsValSet = Array.from(
                    new Set([
                        ...Object.values(this.businessFieldMap),
                        ...Object.values(this.individualFieldMap)
                    ])
                );

                // Initialize eoiData keys with empty strings
                leadFieldsValSet.forEach(field => {
                    this.eoiData[field] = '';
                });




                if (fieldValue == 'No') {
                    this.eoiData['Lead__c'] = '';
                }
                this.eoiData['Existing_Lead__c'] = fieldValue;
            }

            if (fieldName == 'Lead__c') {
                this.loadLeadInfo(fieldValue);
            }



            if (fieldName == 'Secondary_Country_Code__c') {
                this.seccountryCode = fieldValue;
            }

            if (fieldName == 'EID_No__c') {
                this.eidNumber = fieldValue;
                if (this.eidNumber.length == 3) {
                    this.eidNumber = this.eidNumber + '-';
                }
                if (this.eidNumber.length == 8) {
                    this.eidNumber = this.eidNumber + '-';
                }
                if (this.eidNumber.length == 16) {
                    this.eidNumber = this.eidNumber + '-';
                }
            }

            if (fieldName == 'Emirates_ID_No_Secondary__c') {
                this.secondaryEid = fieldValue;
                if (this.secondaryEid.length == 3) {
                    this.secondaryEid = this.secondaryEid + '-';
                }
                if (this.secondaryEid.length == 8) {
                    this.secondaryEid = this.secondaryEid + '-';
                }
                if (this.secondaryEid.length == 16) {
                    this.secondaryEid = this.secondaryEid + '-';
                }
            }
            if (fieldName == 'Original_Deposit_Amount__c') {
                this.originalAmount = parseFloat(event.target.value) > 0 ? parseFloat(event.target.value) : 0.0;
                const depositAmount = parseFloat(this.originalAmount) * parseFloat(this.exchangeRate);
            }
            if (fieldName == 'Currency__c') {
                this.currencyValue = fieldValue;
                this.hideExchangeRate = fieldValue == 'AED' ? true : false;
            }
            if (fieldName == 'Exchange_Rate__c') {
                this.exchangeRate = parseFloat(fieldValue) > 0 ? parseFloat(fieldValue) : 0.0;
                this.eoiData['Exchange_Rate__c'] = this.exchangeRate;
            }
//Moblie validation
if (fieldName === 'Mobile__c') {
    const mobileNumber = event.target.value || '';
    const minLength = 5;
    const maxLength = 13;
    const allowLeadingZeroCountries = ['Congo: 242','Congo: 243','Monaco: 377','Guadeloupe: 590','Martinique: 596','Saint Martin: 590','French Guiana: 594'];
    const selectedCountry = this.eoiData.Country_Code__c;
    const allowLeadingZero = allowLeadingZeroCountries.includes(selectedCountry);

    let errorMessage = '';

    // Length validation
    if (mobileNumber.length < minLength || mobileNumber.length > maxLength) {
        errorMessage = `Enter a valid mobile number (${minLength}-${maxLength} digits).`;
    }

    // Leading zero validation (ONLY for restricted countries)
    else if (!allowLeadingZero && mobileNumber.startsWith('0')) {
        errorMessage = 'Mobile number cannot start with 0.';
    }

    event.target.setCustomValidity(errorMessage);
    event.target.reportValidity();
}


            //getUnitTokenAmount
            if (fieldName == 'Project__c') {
                if (fieldValue != '' && fieldValue != null) {
                    this.disableDP = true;
                    this.showUnitPreference = true;
                    getProjectUnitTokenAmount({ projectId: fieldValue })
                        .then(result => {
                            this.minAmtErrMsg = ''
                            if (result.Unit_Type_wise_Token_Amount__c != 0 && result.Unit_Type_wise_Token_Amount__c != null) {
                                this.tokenAmounts = result;
                                console.log('tokenAmounts', JSON.stringify(this.tokenAmounts));
                            } else {
                                this.minimunEoiAmount = Number(minEoiAmount);
                                this.minAmtErrMsg = `Deposit Amount(AED) should be greater than or equal to ${minEoiAmount}`;
                            }
                            console.log('(result.Unit_Type_wise_Token_Amount__c', result.Unit_Type_wise_Token_Amount__c);
                            console.log('project', JSON.stringify(result));
                        }).catch(error => {
                            console.log(error)
                        })
                } else {
                    this.eoiData.Deposit_Amount__c = 0;
                    this.totalEOIAmount = 0;
                    this.showUnitPreference = false;
                    this.disableDP = false;
                    this.unitPreferenceList = []
                    this.addNewRow();
                    this.addNewPOPRow();
                    this.minimunEoiAmount = Number(minEoiAmount);
                    this.minAmtErrMsg = `Value should be greater than or equal to ${minEoiAmount}`;
                }
            }

            

            if (this.secondaryFieldNames.includes(fieldName) && (fieldValue != '' || !fieldValue)) {
                console.log('::::inside if secondary:::');
                this.secondaryRequired = true;
                this.template.querySelectorAll('.sec').forEach(element => {
                    element.classList.add('validate');
                });
            }
            if (this.secondaryFieldNames.includes(fieldName) && (fieldValue == '' || fieldValue == null)) {
                console.log('::inside else if::');
                this.secondaryRequired = false;
                this.template.querySelectorAll('.sec').forEach(element => {
                    if (element.classList.contains('validate')) {
                        element.classList.remove('validate');
                    }
                });
            }

           

            if (fieldName == 'Mode_of_Payment__c' && fieldValue == 'Bank Transfer') {
                this.showChequeFields = false;
                this.showBankFields = true;
                this.showCreditCard = false;
                this.showPaymentProof = false;
            } else if (fieldName == 'Mode_of_Payment__c' && fieldValue == 'Cheque') {
                this.showChequeFields = true;
                this.showBankFields = false;
                this.showCreditCard = false;
                this.showPaymentProof = false;
            } else if (fieldName == 'Mode_of_Payment__c' && fieldValue == 'Credit Card') {
                this.showChequeFields = false;
                this.showBankFields = false;
                this.showCreditCard = true;
                this.showPaymentProof = false;
            } else if (fieldName == 'Mode_of_Payment__c' && fieldValue == 'Cash') {
                this.showChequeFields = false;
                this.showBankFields = false;
                this.showCreditCard = false;
                this.showPaymentProof = true;
            } else if (fieldName == 'Mode_of_Payment__c') {
                this.showBankFields = false;
                this.showChequeFields = false;
                this.showCreditCard = false;
                this.showPaymentProof = false;
            }

            if (fieldName == 'First_Name_Secondary__c' && fieldValue != null && fieldValue != '') {
                this.eoiData['Secondary_Country_Code__c'] = this.seccountryCode;
                this.eoiData['Resident_Type_Secondary__c'] = this.residencyTypeSec;
                this.eoiData['Secondary_Country__c'] = this.secCountry;
            } else {
                this.eoiData['Secondary_Country_Code__c'] = '';
                this.eoiData['Resident_Type_Secondary__c'] = '';
                this.eoiData['Secondary_Country__c'] = '';
            }

            if (fieldName == 'Secondary_Country__c') {
                this.secCountry = fieldValue;
            }

       

            if (fieldName == 'Agency_Name__c') {
                if (fieldValue !== undefined && fieldValue !== '') {
                    this.disableUnregisteredAgent = true;
                } else {
                    this.disableUnregisteredAgent = false;
                }
            }

            if (fieldName == "Additional_Comments__c" && fieldValue !== undefined && fieldValue !== '') {
                this.eoiData['Additional_Comments__c'] = fieldValue
            }

            this.eoiData[fieldName] = fieldValue;
            this.eoiData['sObjectType'] = 'EOI__c';
            this.eoiData['Status__c'] = 'Pending Documents Upload';
            this.eoiData['Resident_Type__c'] = this.residencyType;

            if(this.paramValue && this.paramValue !== ''){
                this.eoiData['Campaign__c'] = this.paramValue;
            }
            this.eoiData['Exchange_Rate__c'] = this.currencyValue == 'AED' ? 1 : this.exchangeRate;
           
            //this.eoiData['Deposit_Amount__c'] = parseFloat(parseFloat(this.originalAmount) * parseFloat(this.eoiData.Exchange_Rate__c));
            console.log('::EOI data:::' + JSON.stringify(this.eoiData));
            if (fieldName == 'Third_Party_Cheque__c') {
                console.log(':::3rd party::' + event.target.value);
                let thirdPartyVal = event.target.value;
                if (thirdPartyVal == 'Yes') {
                    this.eoiData['Third_Party_Cheque__c'] = true;
                    this.thirdParty = true;
                } else if (thirdPartyVal == 'No') {
                    this.eoiData['Third_Party_Cheque__c'] = false;
                    this.thirdParty = false;
                }
            }
        } catch (error) {
            console.log("handle Input Error ==>", error);
        }
    }

    popDetailsChanged(event) {
        let index = event.target.dataset.id;
        console.log("index ==>" + index);

        let fieldName = event.target.name;
        let fieldValue = event.detail.value;
        console.log(`The value for the field ${fieldName} is ${fieldValue}`);

        if (fieldName === "Payment_Mode__c") {
            this.popList[index].Payment_Mode__c = fieldValue;
            if (fieldValue == 'Wire Transfer/Bank Transfer') {
                this.popList[index].showChequeFields = false;
                this.popList[index].showBankFields = true;
                this.popList[index].showCreditCard = false;
                this.popList[index].showPaymentProof = false;
            } else if (fieldValue == 'Cheque') {
                this.popList[index].showChequeFields = true;
                this.popList[index].showBankFields = false;
                this.popList[index].showCreditCard = false;
                this.popList[index].showPaymentProof = false;
            } else if (fieldValue == 'Credit Card') {
                this.popList[index].showChequeFields = false;
                this.popList[index].showBankFields = false;
                this.popList[index].showCreditCard = true;
                this.popList[index].showPaymentProof = false;
            } else if (fieldValue == 'Cash') {
                this.popList[index].showChequeFields = false;
                this.popList[index].showBankFields = false;
                this.popList[index].showCreditCard = false;
                this.popList[index].showPaymentProof = true;
            } else {
                this.popList[index].showBankFields = false;
                this.popList[index].showChequeFields = false;
                this.popList[index].showCreditCard = false;
                this.popList[index].showPaymentProof = false;
            }
        } else if (fieldName === "Bank_Name__c") {
            this.popList[index].Bank_Name__c = fieldValue;
        } else if (fieldName === "Bank_Transaction__c") {
            this.popList[index].Bank_Transaction__c = fieldValue;
        } else if (fieldName === "Bank_Transfer_Date__c") {
            this.popList[index].Bank_Transfer_Date__c = fieldValue;
        } else if (fieldName === "Proof_of_Payment_Reference__c") {
            this.popList[index].Proof_of_Payment_Reference__c = fieldValue;
        } else if (fieldName === "Authorization_Code__c") {
            this.popList[index].Authorization_Code__c = fieldValue;
        } else if (fieldName === "Cheque_Number__c") {
            this.popList[index].Cheque_Number__c = fieldValue;
        } else if (fieldName === "Payment_Date__c") {
            this.popList[index].Payment_Date__c = fieldValue;
        } else if (fieldName === "Cheque_Issued_By__c") {
            this.popList[index].Cheque_Issued_By__c = fieldValue;
        } else if (fieldName === "ID_of_issuer_PP_EID__c") {
            this.popList[index].ID_of_issuer_PP_EID__c = fieldValue;
        } else if (fieldName === "Sales_Claimed_Amount__c") {
            this.popList[index].Sales_Claimed_Amount__c = fieldValue;
        }
        console.log("this.popList ==>", JSON.stringify(this.popList));
    }

    handlePassportUpload(event) {
        console.log('inside passport upload');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsPassportCopy == true) {
                this.filesToUpload[i].IsPassportCopy = false;
                this.removeFileByFileType(this.filesToUpload[i].FileKey);
            }
        }
        this.fileUploadHandler(event, 'Passport')
    }

    handleEmiratesUpload(event) {
        console.log('inside national id upload');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsEmiratesID == true) {
                this.filesToUpload[i].IsEmiratesID = false;
                this.removeFileByFileType(this.filesToUpload[i].FileKey);
            }
        }
        this.fileUploadHandler(event, 'National ID')
    }

    handlePassportUploadSec(event) {
        console.log('inside passport upload');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsPassportCopySec == true) {
                this.filesToUpload[i].IsPassportCopySec = false;
                this.removeFileByFileType(this.filesToUpload[i].FileKey);
            }
        }
    }

    handleEmiratesUploadSec(event) {
        console.log('inside national id upload');
        this.fileUploadHandler(event, 'National ID')
    }

    handleTradeLicenseUpload(event) {
        console.log('inside trade license');
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsTradeLicense == true) {
                this.filesToUpload[i].IsTradeLicense = false;
                this.removeFileByFileType(this.filesToUpload[i].FileKey);
            }
        }
        this.fileUploadHandler(event, 'Trade License')
    }

    handlePaymentUpload(event) {
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsPaymentProof == true) {
                this.filesToUpload[i].IsPaymentProof = false;
                this.removeFileByFileType(this.filesToUpload[i].FileKey);
            }
        }
        this.fileUploadHandler(event, 'Cash Payment Proof')
    }

    handleTransactionCopyUpload(event) {
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsTransaction == true) {
                this.filesToUpload[i].IsTransaction = false;
                this.removeFileByFileType(this.filesToUpload[i].FileKey);
            }
        }
        this.fileUploadHandler(event, 'Bank Account')
    }

    handlePOSCopyUpload(event) {
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsPosCopy == true) {
                this.filesToUpload[i].IsPosCopy = false;
                this.removeFileByFileType(this.filesToUpload[i].FileKey);
            }
        }
        this.fileUploadHandler(event, 'POS Receipt')
    }

    handleChequeUpload(event) {
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsChequeCopy == true) {
                this.filesToUpload[i].IsChequeCopy = false;
                this.removeFileByFileType(this.filesToUpload[i].FileKey);
            }
        }
        this.fileUploadHandler(event, 'Cheque Copy')
    }

    handleEoiFormUpload(event) {
        for (var i in this.filesToUpload) {
            if (this.filesToUpload[i].IsEoiForm == true) {
                this.filesToUpload[i].IsEoiForm = false;
                this.removeFileByFileType(this.filesToUpload[i].FileKey);
            }
        }
        this.fileUploadHandler(event, 'EOI');
    }

    handleFileDownload() {
        eoiDetails({ eoiData: this.eoiData })
            .then(content => {
                this.downloadFile(content, 'EOI_form');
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

    //Added by Sujata
    // @track showSpinner = true;
    @track documentId;
    @api eoiId;

    // Method to handle document download
    handleDownload() {
        this.startApexPolling();
    }

    startApexPolling() {
        if (!this.polling) {
            this.polling = true;
            this.intervalId = setInterval(() => {
                this.fetchDocument();
            }, 3000);
        }
    }

    stopPolling() {
        if (this.intervalId) {
            clearInterval(this.intervalId);
            this.intervalId = null;
            this.polling = false;
        }
    }

    fetchDocument() {
        //this.stopPolling();
        getEOIDocuments({ eoiId: this.recId })
            .then((result) => {
                console.log('this.documentId result ==>', result);
                this.documentId = result;
                console.log('this.documentId', this.documentId)
                if (this.documentId) {
                    this.stopPolling();
                    const downloadUrl = `/sfc/servlet.shepherd/version/download/${this.documentId}`;
                    console.log('downloadUrl ==>', downloadUrl);
                    const link = document.createElement('a');
                    link.href = downloadUrl;
                    link.target = '_blank';
                    link.download = 'Document.pdf';
                    document.body.appendChild(link);
                    link.click();
                    document.body.removeChild(link);
                }
                this.showSpinner = false;
            })
            .catch((error) => {
                this.showToast('Error', error.body.message, 'error');
                this.showSpinner = false;
                this.stopPolling();
            });
    }

    // Utility method to show toast notifications
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(evt);
    }
    //End By Sujata

    fileData = []
    fileUploadHandler(event, doctype) {
        console.log('Record Id for Apex== ', this.recId)
        console.log('event.target.files', event.target.files);
        console.log(':::doc type::' + doctype);
        if (event.target.files.length > 0) {
            console.log('Inside if');
            let files = [];
            for (var i = 0; i < event.target.files.length; i++) {
                let file = event.target.files[i];
                let reader = new FileReader();
                console.log('file size ::::: ' + file.size);
                let isTradeLicense = false;
                let isPassportCopy = false;
                let isPaymentProof = false;
                let isEmiratesID = false;
                let isTransaction = false;
                let isPosCopy = false;
                let isChequeCopy = false;
                let isEoiForm = false;
                if (doctype == 'Trade License') {
                    isTradeLicense = true;
                } else if (doctype == 'Passport') {
                    isPassportCopy = true;
                    this.passportCopyName = file.name
                } else if (doctype == 'Cash Payment Proof') {
                    isPaymentProof = true;
                } else if (doctype == 'National ID') {
                    isEmiratesID = true;
                    this.nationalIDcopy = file.name
                } else if (doctype == 'Bank Account') {
                    isTransaction = true;
                } else if (doctype == 'POS Receipt') {
                    isPosCopy = true;
                } else if (doctype == 'Cheque Copy') {
                    isChequeCopy = true;
                } else if (doctype == 'EOI') {
                    isEoiForm = true;
                }
                reader.onload = e => {
                    let base64 = 'base64,';
                    let content = reader.result.split(',')[1];
                    console.log('fileName::' + file.name + ':::Doctype:::' + doctype);
                    uploadFile({ base64: content, filename: file.name, recordId: this.recId, docType: doctype })
                        .then(result => {
                            console.log('createdContentDocument ==>', JSON.stringify(result));
                            let fileUploadObj = {};
                            fileUploadObj.PathOnClient = file.name;
                            fileUploadObj.Title = file.name;
                            fileUploadObj.VersionData = content;
                            fileUploadObj.DocType = doctype;
                            fileUploadObj.FileKey = file.name + '' + doctype;
                            fileUploadObj.IsTradeLicense = isTradeLicense;
                            fileUploadObj.IsPassportCopy = isPassportCopy;
                            fileUploadObj.IsPaymentProof = isPaymentProof;
                            fileUploadObj.IsEmiratesID = isEmiratesID;
                            fileUploadObj.IsTransaction = isTransaction;
                            fileUploadObj.IsPosCopy = isPosCopy;
                            fileUploadObj.IsChequeCopy = isChequeCopy;
                            fileUploadObj.IsEoiForm = isEoiForm;
                            fileUploadObj.fileExtension = file.type;
                            fileUploadObj.contentDocumentId = result;
                            console.log('fileUploadObj ===>' + JSON.stringify(fileUploadObj));
                            this.filesToUpload.push(fileUploadObj);
                        })
                        .catch(error => {
                            console.log('Error ==>', error);
                        })
                };
                reader.readAsDataURL(file);
            }
        } else {
            console.log('Inside else');
        }
    }

    async removeFileByFileType(fileType) {
        console.log("removeFileByFileType fileType", fileType);
        this.showSpinner = true;
        let contentDocumentToDelete = [];
        this.filesToUpload = this.filesToUpload.filter((element) => {
            if (element.FileKey == fileType) {
                console.log("to delete contentDocument =>", element.contentDocumentId);
                contentDocumentToDelete.push(element.contentDocumentId);
                return false;
            }
            return true;
        });
        console.log("this.filesToUpload after==>", JSON.stringify(this.filesToUpload));
        console.log("to delete contentDocument =>", JSON.stringify(contentDocumentToDelete));
        await deleteDocsOnServer({ "contentDocumentIdList": contentDocumentToDelete })
            .then(result => {
                if (result === "SUCCESS") {
                    contentDocumentToDelete = [];
                    this.showSpinner = false;
                } else {
                    console.log("DELETION FAILED");
                    this.showSpinner = false;
                }
            })
            .catch(error => {
                console.log("Error on file Deletion", error);
                this.showSpinner = false;
            })
    }

    removeFile(event) {
        let count = 0;
        console.log("this.filesToUpload before==>", JSON.stringify(this.filesToUpload));
        this.showSpinner = true;
        let contentDocumentToDelete = [];
        this.filesToUpload = this.filesToUpload.filter((element) => {
            if (element.FileKey == event.target.name) {
                console.log("to delete contentDocument =>", element.contentDocumentId);
                contentDocumentToDelete.push(element.contentDocumentId);
                return false;
            }
            return true;
        });
        console.log("this.filesToUpload after==>", JSON.stringify(this.filesToUpload));
        console.log("to delete contentDocument =>", JSON.stringify(contentDocumentToDelete));
        deleteDocsOnServer({ "contentDocumentIdList": contentDocumentToDelete })
            .then(result => {
                if (result === "SUCCESS") {
                    contentDocumentToDelete = [];
                    this.showSpinner = false;
                } else {
                    console.log("DELETION FAILED");
                    this.showSpinner = false;
                }
            })
            .catch(error => {
                console.log("Error on file Deletion", error);
                this.showSpinner = false;
            })
    }

    @track isShowModalImage;
    hideModalBoxImage() {
        this.isShowModalImage = false;
    }

    handlePreviewClick(event) {
        this.isShowModalImage = true;
        let contentType;
        let blobData;
        for (let i = 0; i < this.filesToUpload.length; i++) {
            if (this.filesToUpload[i].FileKey == event.target.name) {
                contentType = this.filesToUpload[i].PathOnClient;
                contentType = contentType.substring(contentType.indexOf('.') + 1);
                blobData = "data:" + contentType + ";base64," + this.filesToUpload[i].VersionData;
                this.imageData = blobData;
                break;
            }
        }
    }

    handleSave() {
        console.log('::inside save:::');
        const missingDocs = this.documentsToUpload.filter(doc => doc.required && !doc.contentDocumentId).map(doc => doc.documentName);
        if (missingDocs.length > 0) {
            this.showToast(
                'Missing Required Documents',
                'Please upload the following required documents: ' + missingDocs.join(', '),
                'error'
            );
            return;
        }
        this.showSpinner = true;
        this.updateRecord(false);
        getDocumentListfromcontent({ recordId: this.recId })
            .then(result => {
                console.log('REsult=====>> ', result)
                this.uploadedDocList = result;
            }).catch(error => {
                console.log('Errorr======>> ', error)
            });
    }

    updateRecord(flag) {
        updateEOI({ recordId: this.recId, deleteRec: flag })
            .then(result => {
                this.ProceedToEOI = flag ? result : false;
                console.log(result)
                this.navigateToNewItemDetailPage();
            }).catch(error => {
                console.log(error)
            })
    }

    disconnectedCallback() {
        if (ProceedToEOI) {
            this.updateRecord(true);
        }
    }

    validateFields() {
        var isValid = true;
      
        this.template.querySelectorAll('.validate').forEach(element => {
            if (!element.disabled && (element.value == '' || element.value == undefined)) {
                element.reportValidity();
                isValid = false;
            }
        });
        console.log('::isvalid::', isValid);
        return isValid;
    }

    handleAccordian(event) {
        let type = event.currentTarget.dataset.name;
        console.log(':::event company::' + type);
        if (type == 'company') {
            this.showrightCompany = !this.showrightCompany;
        }

        if (type == 'firstApplicant') {
            this.showrightFirst = !this.showrightFirst;
        }

        if (type == 'secondApplicant') {
            this.showrightSec = !this.showrightSec;
        }
        if (type == 'uploadFiles') {
            this.showrightFiles = !this.showrightFiles;
        }

        if (type == 'payments') {
            this.showrightPayment = !this.showrightPayment;
        }

        if (type == 'information') {
            this.showrightInfo = !this.showrightInfo;
        }

        if (type == 'unitPreference') {
            this.showrightUnitPreference = !this.showrightUnitPreference;
        }
        if (type === "proofOfPaymentDetails") {
            this.showpopDetails = !this.showpopDetails;
        }
    }

    @track showFilesScreen = false;
    handleNext() {
        if (this.validateFields()) {
            this.showSpinner = true;
            if (this.recId) {
                this.eoiData['Id'] = this.recId;
            }
            if (this.fieldsValidation()) {
                this.insertEOIMethod();
            } else {
                this.showToast('Error', 'Error while creating EOI. Please check your input and try again.', 'Error');
                this.showSpinner = false;
            }
        }
    }

    async insertEOIMethod() {
        const result = await LightningConfirm.open({
            message: 'You cannot edit the form after this step. Please confirm if you are good to proceed with EOI submission?',
            variant: 'headerless',
            label: 'this is the aria-label value',
        });
        console.log('Result: ' + result);
        if (!result) {
            this.showSpinner = false;
        } else if (result) {
            this.showSpinner = true;
            this.setdefaultValue();

            insertEOI({ eoiRecToInsert: this.eoiData, unitPreferenceList: this.unitPreferenceList, popMopList: this.popList })
                .then(result => {
                    console.log('insertEOIMethod Result =>', JSON.stringify(result));
                    this.recId = result.eoiRecordId;
                    this.insertedMopList = result.paymentModeList;
                    this.heading = 'Upload Documents';
                    // this.showrightInfo = true;
                    // this.showrightPayment = true;
                    // this.showrightSec = true;
                    // this.showrightFirst = true;
                    // this.showrightCompany = true;
                    this.showFilesScreen = true;
                    this.detailsPage = false;
                    this.showSpinner = false;
                    this.disableAllFields = true;
                    this.disableUnregisteredAgent = true;
                    this.hideExchangeRate = true;
                    this.prepareDocumentToUpload();
                    this.setEoiDataDisable(this.eoiData);
                    setTimeout(() => {
                        this.fetchDocument();
                    }, 3000);

                    this.scrollToPage('uploadFiles');

                })
                .catch(error => {
                    /*   console.log('::Error::' + JSON.stringify(error));
                      let errorMessages = [];
                      this.disableAllFields = false;
                      this.hideExchangeRate = this.currencyValue = 'AED' ? true : false;
                      if (error.body && error.body.fieldErrors) {
                          for (let field in error.body.fieldErrors) {
                              if (error.body.fieldErrors.hasOwnProperty(field)) {
                                  error.body.fieldErrors[field].forEach(err => {
                                      errorMessages.push(err.message);
                                      console.log('::field::' + JSON.stringify(field));
                                      console.log('::err.message::' + JSON.stringify(err.message));
                                  });
                              }
                          }
                      }
                      console.log('::errorMessages::' + JSON.stringify(errorMessages));
                      this.showToast('Error', errorMessages[0], 'error') */

                    const messages = reduceErrors(error);

                    // Use first message if messages is an array with at least one element
                    const msg = Array.isArray(messages) && messages.length > 0
                        ? messages[0]
                        : (error.body?.message || error.message || ' Please reach out to Admistrrator');


                    this.showToast('Error', msg, 'error');

                    this.showSpinner = false;
                });
        }
    }

    setdefaultValue() {
        if(this.emiratesReq){
            this.eoiData['Resident_Type__c'] = 'UAE';
        }else{
            this.eoiData['Resident_Type__c'] = 'NON UAE';
        }
    }

    prepareDocumentToUpload() {
        if (this.eoiData.Buyer_Type__c === "Company") {
            this.documentsToUpload.push({ "parentRecordId": this.recId, "required": true, documentName: "Trade License", documentType: "Valid Trade License" });
        } else {
            if (this.emiratesReq) {
                this.documentsToUpload.push({ "parentRecordId": this.recId, "required": true, documentName: "Passport Copy", documentType: "Passport" });
                this.documentsToUpload.push({ "parentRecordId": this.recId, "required": true, documentName: "National Id", documentType: "National ID" });
            } else {
                this.documentsToUpload.push({ "parentRecordId": this.recId, "required": true, documentName: "Passport Copy", documentType: "Passport" });
                this.documentsToUpload.push({ "parentRecordId": this.recId, "required": false, documentName: "National Id", documentType: "National ID" });
            }
        }

        if (this.insertedMopList.length > 0) {
            this.insertedMopList.forEach(element => {
                this.documentsToUpload.push({ "parentRecordId": element.Id, required: true, documentName: element.Payment_Mode__c + "_" + element.Name, documentType: "Proof Of Payment" });
            });
        }
    }

    handleFileChange(event) {
        let index = event.currentTarget.dataset.id;
        console.log('index ==>', index);
        if (event.detail.files.length > 0) {
            const filecaptured = event.detail.files[0];
            console.log('documentId ==>', filecaptured.documentId);
            console.log('name ==>', filecaptured.name);
            this.documentsToUpload[index].contentDocumentId = filecaptured.documentId;
            this.documentsToUpload[index].uploadedDocName = filecaptured.name;
            let documentType = this.documentsToUpload[index].documentType;
            let documentName = this.documentsToUpload[index].documentName;
            let eoiRecordId = null;
            if (documentType === "Proof Of Payment") {
                eoiRecordId = this.recId;
            } else {
                eoiRecordId = null;
            }
            updateDocumentType({ "contentDocId": filecaptured.documentId, "documentType": documentType, "eoiRecordId": eoiRecordId, "documentName": documentName })
                .then(result => { })
                .catch(error => {
                    console.log('error ==>', error);
                });
        }
    }


    handleFileUpload(event) {
        const docIndex = event.target.dataset.index;
        const recordId = event.target.dataset.recordId;
        const file = event.target.files[0];
        if (!file) return;

        const doc = this.documentsToUpload[docIndex];
        const MAX_FILE_SIZE = 4 * 1024 * 1024;
        if (file.size >= MAX_FILE_SIZE) {
            this.showToast('Error', 'File size exceeds 4 MB', 'error');
            return;
        }

        if (!doc.uploadedFiles) {
            doc.uploadedFiles = [];
        }
    
        let eoiRecordId = null;
        if (doc.documentType === "Proof Of Payment") {
            eoiRecordId = this.recId;
        }

        doc.isUploading = true;
        this.documentsToUpload = [...this.documentsToUpload];

        this.convertFileToBase64(file)
            .then(base64 => uploadDocument({ base64, filename: file.name, recordId, docType: doc.documentType }))
            .then(result => {
                let rec = result;
                updateDocumentType({ contentDocId: rec.contentDocumentId,  documentType: doc.documentType, eoiRecordId: eoiRecordId,  documentName: doc.documentName 
                })
                .then(() => {
                    doc.uploadedFiles.push({ contentDocumentId: result.contentDocumentId, fileName: file.name, isDeleting: false });
                    doc.contentDocumentId = rec.contentDocumentId;
                    doc.uploadedDocName = file.name;
                    this.documentsToUpload = [...this.documentsToUpload];
                })
                .catch(error => {
                    this.showToast('Error', this.reduceErrors(error).join(', '), 'error');
                });
            })
            .catch(error => this.showToast('Error', this.reduceErrors(error).join(', '), 'error'))
            .finally(() => {
                doc.isUploading = false;
                this.documentsToUpload = [...this.documentsToUpload];
            });
    }

    removeDocument(event) {
        const docIndex = event.currentTarget.dataset.docIndex;
        const fileIndex = event.currentTarget.dataset.fileIndex;
        const contentDocId = event.currentTarget.dataset.id;

        const file = this.documentsToUpload[docIndex].uploadedFiles[fileIndex];
        file.isDeleting = true;
        this.documentsToUpload = [...this.documentsToUpload];

        deleteDocsOnServer({ contentDocumentIdList: [contentDocId] })
        .then(() => {
            const doc = this.documentsToUpload[docIndex];
            doc.uploadedFiles.splice(fileIndex, 1);
            doc.contentDocumentId = null;
            doc.uploadedDocName = null;
            this.documentsToUpload = [...this.documentsToUpload];
        }).catch(error => this.showToast('Error', this.reduceErrors(error).join(', '), 'error'))
        .finally(() => this.documentsToUpload = [...this.documentsToUpload]);
    }
   
    convertFileToBase64(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => resolve(reader.result.split(',')[1]);
            reader.onerror = error => reject(error);
            reader.readAsDataURL(file);
        });
    }
    
    deleteDocument(event) {
        let contentToDelete = [];
        let filetoDelete = event.currentTarget.dataset.id;
        contentToDelete.push(event.currentTarget.dataset.id);
        console.log("contentToDelete ==>", contentToDelete);
        this.showSpinner = true;
        deleteDocsOnServer({ "contentDocumentIdList": contentToDelete })
            .then(result => {
                if (result === "SUCCESS") {
                    contentToDelete = [];
                    this.showSpinner = false;
                    this.documentsToUpload.forEach(element => {
                        if (element.contentDocumentId === filetoDelete) {
                            element.contentDocumentId = '';
                            element.uploadedDocName = '';
                        }
                    })
                } else {
                    this.showToast('Error', 'Error deleting the File. Please reach out to Admin', 'Error');
                    this.showSpinner = false;
                }
            })
            .catch(error => {
                console.log('error ==>', error);
                this.showToast('Error', 'Error deleting the File. Please reach out to Admin', 'Error')
                this.showSpinner = false;
            })
    }

    handlePrevious() {
        this.heading = 'Expression of Interest';
        this.showFilesScreen = false;
        this.detailsPage = true;
    }

    closeModal() {
        console.log('Filter Name--> ' + this.filterName)
        this.isModalOpen = false;
        this.navigateToNewItemPage();
    }

    navigateToNewItemDetailPage() {
        window.open("/lightning/r/EOI__c/" + this.recId + "/view", "_self");
    }

    navigateToNewItemPage() {
        history.back();
    }

    handleProjectChange() {
        getProjectByName({ projectName: this.projectName })
            .then(result => {
                this.projectList = result;
                console.log('this.projectList' + JSON.stringify(this.projectList));
            })
            .catch(err => {
                console.log('::;error in picklist' + JSON.stringify(err));
            });
    }

    showToast(titletext, messageinfo, variantInfo) {
        const event = new ShowToastEvent({
            title: titletext,
            message: messageinfo,
            variant: variantInfo
        });
        this.dispatchEvent(event);
    }



    loadLeadInfo(leadId) {

        // Get unique Lead fields (keys) from both maps
        const leadFields = Array.from(
            new Set([
                ...Object.keys(this.businessFieldMap),
                ...Object.keys(this.individualFieldMap)
            ])
        );
        
        // Get unique mapped values (field API names)
        const leadFieldsValSet = Array.from(
            new Set([
                ...Object.values(this.businessFieldMap),
                ...Object.values(this.individualFieldMap)
            ])
        );

        // Initialize eoiData keys with empty strings
        leadFieldsValSet.forEach(field => {
            this.eoiData[field] = '';
        });


        if (!leadId) {
            return;
        }


        getLeadFields({ leadId: leadId, fieldNames: leadFields })
            .then(result => {
                const recordTypeName = result.RecordType ? result.RecordType.DeveloperName : null;

                if (recordTypeName === 'Business_Lead') {
                    this.eoiData['Buyer_Type__c'] = 'Company';
                    this.showCompanyFields = true;
                    this.showIndividualFields = false;

                    Object.entries(this.businessFieldMap).forEach(([leadField, eoiField]) => {
                        if (result[leadField] !== undefined) {
                             if(leadField !='LeadSource'){                       //K2
                              this.eoiData[eoiField] = result[leadField];
                            }else if( leadField =='LeadSource' && result[leadField] =='FTHB'){
                               this.eoiData[eoiField] =true;
                            } else if( leadField =='LeadSource' && result[leadField] !='FTHB'){
                               this.eoiData[eoiField] =false;
                            }                                                    //K2
                        }
                    });



                } else if (recordTypeName === 'Person_Lead') {
                    this.eoiData['Buyer_Type__c'] = 'Individual';
                    this.showIndividualFields = true;
                    this.showCompanyFields = false;
                    this.showSecondaryApplicantSection = false;
                    Object.entries(this.individualFieldMap).forEach(([leadField, eoiField]) => {
                        if (result[leadField] !== undefined) {
                             if(leadField !='LeadSource'){                       //K2
                              this.eoiData[eoiField] = result[leadField];
                            }else if( leadField =='LeadSource' && result[leadField] =='FTHB'){
                               this.eoiData[eoiField] =true;
                            }else if( leadField =='LeadSource' && result[leadField] !='FTHB'){
                               this.eoiData[eoiField] =false;
                            }                                                   //K2
                        }
                    });


                } else {
                    this.eoiData['Buyer_Type__c'] = '';


                }
      
                this.setEoiDataDisable(this.eoiData); //MS

                if (this.eoiData['Buyer_Type__c'] === 'Individual') {
                    this.setDefaultIfEmpty({
                        Country_Code__c: this.primarycountryCode,
                        Country__c: this.country,
                        Country_of_Residence__c: this.country
                    });
                }
                

            })
            .catch(error => {
                console.error('Error loading Lead info:', error);
            });
    }

    //MS
    setDefaultIfEmpty(fields) {
        Object.keys(fields).forEach(field => {
            if (!this.eoiData[field]) {
                this.eoiData[field] = fields[field];
            }
        });
    }
    //MS
    setDefault(fields) {
        Object.keys(fields).forEach(field => {
                this.eoiData[field] = fields[field];
          });
    }

    //MS
    scrollToPage(sectionName) {
        setTimeout(() => {
            const el = this.template.querySelector(`[data-name="${sectionName}"]`);
            if (el) {
                el.scrollIntoView({ behavior: 'smooth', block: 'start' });
            }
        }, 0);
    }
    
    
}