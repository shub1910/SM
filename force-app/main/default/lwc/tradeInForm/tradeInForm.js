import { LightningElement, track, wire, api } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import CITY_FIELD from '@salesforce/schema/Account.All_Cities__c';
import createTradeInRecord from '@salesforce/apex/TradeInController.createTradeInRecord';
import createTradeInRecordExisting from '@salesforce/apex/TradeInController.createTradeInRecordExisting';
import findAccounts from '@salesforce/apex/TradeInController.findAccounts';
import findLeads from '@salesforce/apex/TradeInController.findLeads';
import getAccPicklistValues from '@salesforce/apex/TradeInController.getAccPicklistValues';
import getLeadPicklistValues from '@salesforce/apex/TradeInController.getLeadPicklistValues';
// import createAccountAndLead from '@salesforce/apex/TradeInController.createAccountAndLead';
import getContentVersionId from '@salesforce/apex/TradeInController.getContentVersionId';
import getAccountDetails from '@salesforce/apex/TradeInController.getAccountDetails';
import getRelatedLead from '@salesforce/apex/TradeInController.getRelatedLead';
import getLeadDetails from '@salesforce/apex/TradeInController.getLeadDetails';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';

export default class TradeInForm extends NavigationMixin(LightningElement) {
    @track selectedAssetType = '';
    @track accountSearchTerm = '';
    @track accountOptions = [];
    @track selectedAccountId = '';
    @track selectedAccountName = '';
    @track leadSearchTerm = '';
    @track leadOptions = [];
    @track selectedLeadId = '';
    @track selectedLeadName = '';
    @track buyerSelection = 'Individual';
    @track adminCharges = 0; // Static admin charges value
    @track allowedDocs = true;
    @track isLoading = false;

    @track assetOptions = [
        { label: 'Land', value: 'Land' },
        { label: 'Vehicle', value: 'Vehicle' },
        { label: 'Watch', value: 'Watch' }
    ];

    @track buyerOptions = [
        { label: 'Individual', value: 'Individual' },
        { label: 'Corporate', value: 'Corporate' },
    ];

    @track isLand = false
    @track isWatch = false
    @track isVehicle = false
    @track showButtons = false


    @track isTradeInVisible = true;
    @track isCreateNewVisible = false;
    // @track selectedBuyerType = 'Individual';
    @track isAccountLead = false
    @track countryOptions = [];
    @track cityOptions = [];
    @track countryCodeOptions = [];
    @track leadSourceOptions = [];
    @track leadStatusOptions = [];

    @track tradeInRecordId;
    @track isRecordCreated = false;
    @track storedFiles = [];

    @track isReadOnly = false;
    @track isLeadFieldDisabled = false;
    @track isAccountFieldDisabled = false;
    @track isPassportRequired = true;
    @track isEidRequired = false;


    @track formData = {
        FirstName: '',
        LastName: '',
        MiddleName: '',
        Email: '',
        CountryCode: '',
        Mobile: '',
        PassportNo: '',
        PassportIssue: '',
        PassportExpiry: '',
        Address: '',
        Address2: '',
        Country: '',
        Nationality: '',
        City: '',
        PostalCode: '',
        LeadSource: '',
        LeadStatus: '',
        companyName: '',
        TradeLicenseNumber: '',
        EmiratedId: '',
        BuyerType: '',
        EIDIssue: '',
        EIDExpiry: '',
        ArabicAddress: '',
        ArabicAddress2: ''
    };

    @track formData2 = {
        FirstName: '',
        LastName: '',
        MiddleName: '',
        Email: '',
        CountryCode: '',
        Mobile: '',
        PassportNo: '',
        PassportIssue: '',
        PassportExpiry: '',
        Address: '',
        Address2: '',
        Country: '',
        Nationality: '',
        City: '',
        PostalCode: '',
        LeadSource: '',
        LeadStatus: '',
        companyName: '',
        TradeLicenseNumber: '',
        EmiratedId: '',
        BuyerType: '',
        EIDIssue: '',
        EIDExpiry: '',
        ArabicAddress: '',
        ArabicAddress2: ''
    };


    get isLeadInputDisabled() {
        return this.isReadOnly || this.isLeadFieldDisabled;
    }

    get isAccountInutDisabled() {
        return this.isReadOnly || this.isAccountFieldDisabled;
    }

    // Options for the buyer type combobox
    // get buyerTypeOptions() {
    //     return [
    //         { label: 'Individual', value: 'Individual' },
    //         { label: 'Company', value: 'Company' }
    //     ];
    // }

    @wire(getObjectInfo, { objectApiName: 'Account' })
    objectInfo;

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: CITY_FIELD })
    cityFieldInfo({ data, error }) {
        if (data) {
            this.cityFieldData = data;
            console.log('City Picklist Data:', JSON.stringify(data.values));
        } else if (error) {
            console.error('Error fetching city picklist values:', error);
        }
    }

    // handleBuyerTypeChange(event) {
    //     this.selectedBuyerType = event.detail.value;
    // }

    // get isCompany() {
    //     return this.selectedBuyerType === 'Company';
    // }

    // get isIndividual() {
    //     return this.selectedBuyerType === 'Individual';
    // }

    handleChange1(event) {
        const field = event.target.name;
        const value = event.target.value;

        if (value) {
            if (value.startsWith(" ")) {
                event.target.setCustomValidity('Please enter valid value.');
            } else {
                event.target.setCustomValidity('');
            }
            event.target.reportValidity();
        } else {
            event.target.setCustomValidity('');
            event.target.reportValidity();
        }

        if (field === 'Mobile') {
            // Validate that the mobile number does not start with 0 and has more than 8 digits
            const isValidMobile = /^[1-9][0-9]{8,}$/.test(value);
            if (!isValidMobile) {
                event.target.setCustomValidity('Mobile number must not start with 0 and must have more than 8 digits.');
            } else {
                event.target.setCustomValidity('');
            }

            event.target.reportValidity();
        }

        if (field === 'Country') {
            this.country = value;
            if (this.cityFieldData) {
                let key = this.cityFieldData.controllerValues[this.country];
                this.cityOptions = this.cityFieldData.values
                    .filter(opt => opt.validFor.includes(key))
                    .map(opt => ({
                        label: opt.label,
                        value: opt.value
                    }));
                console.log('City Options:', this.cityOptions);
            }

            // Logic to auto-populate countryCode
            const selectedCountry = event.target.value;
            const countryCodeOption = this.countryCodeOptions.find(option =>
                option.label.split(':')[0].trim() === selectedCountry
            );
            this.formData.CountryCode = countryCodeOption.value;
            console.log('selectedCountry ', this.selectedCountry);
            // Required fields based on the selected Country
            //  this.updateRequiredFields(value);

            if (selectedCountry === 'United Arab Emirates') {
                this.isPassportRequired = false;
                this.isEidRequired = true;
            } else {
                this.isPassportRequired = true;
                this.isEidRequired = false;
            }
        }

        const selectedDate = new Date(value);
        const today = new Date();
        today.setHours(0, 0, 0, 0);

        if (field === 'PassportIssue') {
            if (selectedDate >= today) {
                event.target.setCustomValidity('Passport Issue Date must be a past date.');
            } else {
                event.target.setCustomValidity('');
            }
            event.target.reportValidity();
        }

        if (field === 'PassportExpiry') {
            if (selectedDate <= today) {
                event.target.setCustomValidity('Passport Expiry Date must be a future date.');
            } else {
                event.target.setCustomValidity('');
            }
            event.target.reportValidity();
        }

        if (field === 'EIDIssue') {
            if (selectedDate >= today) {
                event.target.setCustomValidity('Emirates ID issue Date must be a past date.');
            } else {
                event.target.setCustomValidity('');
            }
            event.target.reportValidity();
        }

        if (field === 'EIDExpiry') {
            if (selectedDate <= today) {
                event.target.setCustomValidity('Emirates ID Expiry Date must be a future date.');
            } else {
                event.target.setCustomValidity('');
            }
            event.target.reportValidity();
        }

        this.formData[field] = value;
        console.log('Form Data:', JSON.stringify(this.formData));
    }

    //  updateRequiredFields(selectedCountry) {
    //     const emiratesIdField = this.template.querySelector('lightning-input[name="EmiratedId"]');
    //     const postalCodeField = this.template.querySelector('lightning-input[name="PostalCode"]');

    //     if (emiratesIdField && postalCodeField) {
    //         if (selectedCountry === 'United Arab Emirates') {
    //             emiratesIdField.required = true;
    //             postalCodeField.required = false;
    //             this.isPassportRequired = false;
    //             this.isEidRequired = true;
    //         } else {
    //             emiratesIdField.required = false;
    //             postalCodeField.required = true;
    //             this.isPassportRequired = true;
    //             this.isEidRequired = false;
    //         }
    //     }
    // }

    handleAccountLeadCreated(accountId, leadId) {
        this.selectedAccountId = accountId;
        this.selectedLeadId = leadId;

        this.storedFields['Account__c'] = this.selectedAccountId;
        this.storedFields['Lead__c'] = this.selectedLeadId;

        console.log('storedFields after auto-populating:', this.storedFields);
    }


    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(event);
    }

    clearForm() {
        this.formData = {
            FirstName: '',
            LastName: '',
            MiddleName: '',
            Email: '',
            CountryCode: '',
            Mobile: '',
            ResidencyType: '',
            PassportNo: '',
            PassportIssue: '',
            PassportExpiry: '',
            Address: '',
            Address2: '',
            ArabicAddress: '',
            ArabicAddress2: '',
            City: '',
            Country: '',
            Nationality: '',
            City: '',
            PostalCode: '',
            LeadSource: '',
            companyName: '',
            EmiratedId: '',
            EIDIssue: '',
            EIDExpiry: ''

        };
        const inputFields = this.template.querySelectorAll('lightning-input-field');
        if (inputFields) {
            inputFields.forEach(field => {
                field.reset(); // Resets fields tied to lightning-record-edit-form
            });
        }

        // Clear lightning-input values
        const inputs = this.template.querySelectorAll('lightning-input');
        if (inputs) {
            inputs.forEach(input => {
                input.value = ''; // Clear value
            });
        }

        // Clear combobox values
        const comboboxes = this.template.querySelectorAll('lightning-combobox');
        if (comboboxes) {
            comboboxes.forEach(box => {
                box.value = ''; // Clear value
            });
        }
    }

    get tradeInButtonVariant() {
        return this.isTradeInVisible ? 'brand' : 'neutral';
    }

    get createNewButtonVariant() {
        return this.isCreateNewVisible ? 'brand' : 'neutral';
    }

    showTradeIn() {
        this.isTradeInVisible = true;
        this.isCreateNewVisible = false;
    }

    showCreateNew() {
        this.isTradeInVisible = false;
        this.isCreateNewVisible = true;
    }

    handleAccountSearch(event) {
        this.accountSearchTerm = event.target.value;

        if (this.accountSearchTerm) {
            findAccounts({ searchTerm: this.accountSearchTerm })
                .then(result => {
                    this.accountOptions = result;
                })
                .catch(error => {
                    console.error('Error retrieving accounts', error);
                });
        } else {
            this.accountOptions = [];
            this.isLeadFieldDisabled = false;
        }
    }

    handleAccountSelect(event) {
        this.selectedAccountId = event.currentTarget.dataset.id;
        this.selectedAccountName = event.currentTarget.innerText;

        this.storedFields['Account__c'] = this.selectedAccountId;


        getRelatedLead({accountIdLead: this.selectedAccountId})
        .then(result =>{
            this.storeFields['Lead__c'] = result.Id
        })
        .catch(error => {
            console.error('Error fetching Associated Lead details:', error);
        });

        this.accountOptions = [];
        this.accountSearchTerm = this.selectedAccountName;
        this.isLeadFieldDisabled = true;
        this.isAccountLead = true;

        getAccountDetails({ accountId: this.selectedAccountId })
            .then(result => {
                this.formData2.FirstName = result.FirstName || '';
                this.formData2.LastName = result.LastName || '';
                this.formData2.MiddleName = result.MiddleName || '';
                this.formData2.Email = result.Email_Address__c || '';
                this.formData2.CountryCode = result.Mobile_Country_Code__c || '';
                this.formData2.Mobile = result.Mobile_Number__c || '';
                this.formData2.PassportNo = result.Passport_Number__c || '';
                this.formData2.Address = result.Address_Line_1__c || '';
                this.formData2.Country = result.Country_of_Residence__c || '';
                this.formData2.City = result.All_Cities__c || '';
                this.formData2.EmiratesId = result.EID_Number__c || '';
                this.formData2.EidIssueDate = result.EID_Issue_Date__c || '';
                this.formData2.EidExpiryDate = result.EID_Expiry_Date__c || '';
                this.formData2.PostalCode = result.Postal_Code__c || '';
                this.formData2.PassportIssueDate = result.Passport_Issue_Date__c || '';
                this.formData2.PassportExpiryDate = result.Passport_Expiry_Date__c || '';
            })
            .catch(error => {
                console.error('Error fetching account details:', error);
            });

        console.log('Selected Account:', this.selectedAccountId);
    }


    handleLeadSearch(event) {
        this.leadSearchTerm = event.target.value;

        if (this.leadSearchTerm) {
            findLeads({ searchTerm: this.leadSearchTerm })
                .then(result => {
                    this.leadOptions = result;
                })
                .catch(error => {
                    console.error('Error retrieving leads', error);
                });
        } else {
            this.leadOptions = [];
            this.isAccountFieldDisabled = false;
        }
    }

    handleLeadSelect(event) {
        this.selectedLeadId = event.currentTarget.dataset.id;
        this.selectedLeadName = event.currentTarget.innerText;

        this.storedFields['Lead__c'] = this.selectedLeadId;

        this.leadOptions = [];
        this.leadSearchTerm = this.selectedLeadName;

        this.isAccountFieldDisabled = true;
        this.isAccountLead = true;

        getLeadDetails({ leadId: this.selectedLeadId })
            .then(result => {
                this.formData2.FirstName = result.FirstName || '';
                this.formData2.LastName = result.LastName || '';
                this.formData2.MiddleName = result.MiddleName || '';
                this.formData2.Email = result.Email || '';
                this.formData2.CountryCode = result.Mobile_Country_Code__c || '';
                this.formData2.Mobile = result.MobilePhone || '';
                this.formData2.PassportNo = result.Passport__c || '';
                this.formData2.LeadSource = result.LeadSource || '';
                this.formData2.LeadStatus = result.Status || '';
                this.formData2.Address = result.Address_Line_1__c || '';
                this.formData2.Country = result.Country_of_Residence__c || '';
                this.formData2.City = result.City || '';
                this.formData2.EmiratesId = result.National_Id__c || '';
                this.formData2.EidIssueDate = result.National_ID_Issue_Date__c || '';
                this.formData2.EidExpiryDate = result.National_Id_Expiry_Date__c || '';
                this.formData2.PostalCode = result.Postal_Code__c || '';
                this.formData2.PassportIssueDate = result.Passport_Issue_Date__c || '';
                this.formData2.PassportExpiryDate = result.Passport_Expiry_Date__c || '';
            })
            .catch(error => {
                console.error('Error fetching account details:', error);
            });
        console.log('Selected Lead:', this.selectedLeadId);
    }

    handleBuyerChange(event) {
        this.buyerSelection = event.target.value;
        this.formData.BuyerType = event.target.value;
        console.log('BuyerType ', this.formData.BuyerType);
        if (this.formData.BuyerType !== 'Corporate') {
            this.formData.companyName = '';
        }
    }

    get isCorporateType() {
        return this.formData.BuyerType === 'Corporate';
    }

    handleAssetTypeChange(event) {
        this.selectedAssetType = event.target.value;
        this.isLand = this.selectedAssetType == 'Land' ? true : false;
        this.isWatch = this.selectedAssetType == 'Watch' ? true : false;
        this.isVehicle = this.selectedAssetType == 'Vehicle' ? true : false;
        this.showButtons = true;
        console.log('Selected Asset Type: ', this.selectedAssetType);
        console.log('isLand:', this.isLand, 'isVehicle:', this.isVehicle, 'isWatch:', this.isWatch);
    }

    resetForm(formClass) {
        const form = this.template.querySelector(`.${formClass}`);

        if (form) {
            form.querySelectorAll('lightning-input-field').forEach(field => {
                field.reset();
            });

            form.querySelectorAll('lightning-input').forEach(input => {
                input.value = '';
            });

            form.querySelectorAll('lightning-combobox').forEach(combobox => {
                combobox.value = '';
            });
        }
    }


    // validateForm() {
    //     let isValid = true;
    //     let requiredFields = this.template.querySelectorAll('lightning-input-field[required]');

    //     requiredFields.forEach(field => {
    //         if (!field.value) {
    //             isValid = false;
    //             field.reportValidity();
    //         }
    //     });

    //     return isValid;
    // }

    validateForm() {
        let allValid = true;

        // Validate <lightning-input> components
        const inputs = this.template.querySelectorAll('lightning-input');
        inputs.forEach(input => {
            if (!input.checkValidity()) {
                input.reportValidity();
                allValid = false;
            }
        });

        //     // Validate <lightning-input-field> components
        //     const inputFields = this.template.querySelectorAll('lightning-input-field');
        //     inputFields.forEach(field => {
        //         if (!field.value) { // Check if the field value is empty
        //             field.reportValidity(); // This triggers the Salesforce form validation message
        //             allValid = false;
        //         }
        //     });

        return allValid;
    }


    handleSubmit(event) {
        const selectedAsset = this.selectedAssetType;
        this.buttonName = 'Upload Documents';
        console.log('selectedAsset is ', selectedAsset);
        if (selectedAsset === 'Land') {
            if (!this.isReadOnly && !this.storedFields['Property_Type__c']) {
                this.showToast('Property is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Location__c']) {
                this.showToast('Location is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Current_Owner__c']) {
                this.showToast('Current Owner is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Ownership_Type__c']) {
                this.showToast('Ownership type is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Deed_Type__c']) {
                this.showToast('Deed type is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Zoning_Classification__c']) {
                this.showToast('Zoning Classification is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Allowed_Uses__c']) {
                this.showToast('Allowed uses is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Coordinates2__Latitude__s'] && !this.storedFields['Coordinates2__Longitude__s']) {
                this.showToast('Coordinates is required.');
                return;
            }
            if (!this.isReadOnly && this.storedFields['Coordinates2__Latitude__s']) {
                const latitude = parseFloat(this.storedFields['Coordinates2__Latitude__s']);
                if (isNaN(latitude) || latitude < -90 || latitude > 90) {
                    event.preventDefault();
                    this.showToast('Error', 'Coordinates (Latitude) must be between -90 to 90', 'error');
                    return;
                }
            }
            if (!this.isReadOnly && this.storedFields['Coordinates2__Longitude__s']) {
                const longitude = parseFloat(this.storedFields['Coordinates2__Longitude__s']);
                if (isNaN(longitude) || longitude < -180 || longitude > 180) {
                    event.preventDefault();
                    this.showToast('Error', 'Coordinates (Longitude) must be between -180 to 180', 'error');
                    return;
                }
            }
            if (!this.isReadOnly && !this.storedFields['Lot_Size__c']) {
                this.showToast('Lot Size is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Final_Valuation__c']) {
                this.showToast('Final Valuation is required.');
                return;
            }
        }

        if (selectedAsset === 'Vehicle') {
            if (!this.isReadOnly && !this.storedFields['Make__c']) {
                this.showToast('Make is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Model__c']) {
                this.showToast('Model is required.');
                return;
            }

            const marketValue = this.storedFields['Current_Market_Value__c'];
            if (isNaN(marketValue) || marketValue === null || marketValue === '') {
                this.showToast('Current Market Value must be a valid number.');
                return;
            }
        }

        if (selectedAsset === 'Watch') {
            if (!this.isReadOnly && !this.storedFields['Reference_Number__c']) {
                this.showToast('Reference Number is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Movement_Type__c']) {
                this.showToast('Movement type is required.');
                return;
            }
        }

        if (!this.isReadOnly && !this.storedFields['Final_Valuation__c']) {
            this.showToast('Final Valuation is required.');
            return;
        }
        var fields = this.storedFields;
        event.preventDefault();
        if (!this.validateForm()) {
            this.showToast('Missing values', 'Please fill in all required fields.', 'error');
            return;
        }

        // Add asset type and admin charges to the record
        fields.Asset_Type__c = this.selectedAssetType;
        // fields.Admin_Charges__c = this.adminCharges;
            console.log('FormData2');
            fields.Company_Name__c = this.formData2.companyName
            fields.First_Name__c = this.formData2.FirstName;
            fields.Last_Name__c = this.formData2.LastName;
            fields.All_Cities__c = this.formData2.City;
            fields.Country_of_Residence__c = this.formData2.Country;
            fields.Nationality__c = this.formData2.Nationality;
            fields.Mobile__c = this.formData2.Mobile;
            fields.Email_Address__c = this.formData2.Email;
            fields.Arabic_First_Name__c = this.formData2.ArabicFirstName;
            fields.Arabic_Last_Name__c = this.formData2.ArabicLastName;
            fields.Arabic_Middle_Name__c = this.formData2.ArabicMiddleName;
            fields.Address_Line_1__c = this.formData2.Address;
            fields.Address_Line_2__c = this.formData2.Address2;
            fields.Arabic_Address_Line_1__c = this.formData2.ArabicAddress;
            fields.Arabic_Address_Line_2__c = this.formData2.ArabicAddress2;
            fields.Postal_Code__c = this.formData2.PostalCode;
            fields.Country_Code__c = this.formData2.CountryCode;
            fields.Mobile__c = this.formData2.Mobile;
            fields.National_ID_Emirates_ID__c = this.formData2.EmiratedId;
            fields.National_ID_Emirates_ID_Issue_Date__c = this.formData2.EIDIssue;
            fields.National_ID_Emirates_ID_Expiry_Date__c = this.formData2.EIDExpiry;
            fields.Passport_No__c = this.formData2.PassportNo;
            fields.Passport_Issue_Date__c = this.formData2.PassportIssue;
            fields.Passport_Expiry_Date__c = this.formData2.PassportExpiry;
      

        // Create trade-in record
        const tradeInRecord = { sobjectType: 'Trade_In__c', ...fields };
        console.log('tradeInRecord...', tradeInRecord);
        this.isLoading = true;
        createTradeInRecordExisting({ tradeInRecord: tradeInRecord, filesData: this.storedFiles })
            .then(result => {
                this.tradeInRecordId = result;  // Assuming result returns the record ID
                this.isRecordCreated = true;
                this.isReadOnly = true;
                this.showToast('Success', 'Trade-In record created successfully', 'success');
                //this.handleSuccessfulSubmission(result);
                //console.log(this)
            })
            .catch(error => {
                console.log('Error', this.getErrorMessage(error), 'error');
            }).finally(() => {
                this.isLoading = false;
            });
        this.showButtons = false;
    }


    handleSubmitNew(event) {
        const selectedAsset = this.selectedAssetType;
        this.buttonName = 'Upload Documents';
        console.log('selectedAsset is ', selectedAsset);
        if (selectedAsset === 'Land') {
            if (!this.isReadOnly && !this.storedFields['Property_Type__c']) {
                this.showToast('Property is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Location__c']) {
                this.showToast('Location is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Current_Owner__c']) {
                this.showToast('Current Owner is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Ownership_Type__c']) {
                this.showToast('Ownership type is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Deed_Type__c']) {
                this.showToast('Deed type is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Zoning_Classification__c']) {
                this.showToast('Zoning Classification is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Allowed_Uses__c']) {
                this.showToast('Allowed uses is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Coordinates2__Latitude__s'] && !this.storedFields['Coordinates2__Longitude__s']) {
                this.showToast('Coordinates is required.');
                return;
            }
            if (!this.isReadOnly && this.storedFields['Coordinates2__Latitude__s']) {
                const latitude = parseFloat(this.storedFields['Coordinates2__Latitude__s']);
                if (isNaN(latitude) || latitude < -90 || latitude > 90) {
                    event.preventDefault();
                    this.showToast('Error', 'Coordinates (Latitude) must be between -90 to 90', 'error');
                    return;
                }
            }
            if (!this.isReadOnly && this.storedFields['Coordinates2__Longitude__s']) {
                const longitude = parseFloat(this.storedFields['Coordinates2__Longitude__s']);
                if (isNaN(longitude) || longitude < -180 || longitude > 180) {
                    event.preventDefault();
                    this.showToast('Error', 'Coordinates (Longitude) must be between -180 to 180', 'error');
                    return;
                }
            }
            if (!this.isReadOnly && !this.storedFields['Lot_Size__c']) {
                this.showToast('Lot Size is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Final_Valuation__c']) {
                this.showToast('Final Valuation is required.');
                return;
            }
        }

        if (selectedAsset === 'Vehicle') {
            if (!this.isReadOnly && !this.storedFields['Make__c']) {
                this.showToast('Make is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Model__c']) {
                this.showToast('Model is required.');
                return;
            }

            const marketValue = this.storedFields['Current_Market_Value__c'];
            if (isNaN(marketValue) || marketValue === null || marketValue === '') {
                this.showToast('Current Market Value must be a valid number.');
                return;
            }
        }

        if (selectedAsset === 'Watch') {
            if (!this.isReadOnly && !this.storedFields['Reference_Number__c']) {
                this.showToast('Reference Number is required.');
                return;
            }
            if (!this.isReadOnly && !this.storedFields['Movement_Type__c']) {
                this.showToast('Movement type is required.');
                return;
            }
        }

        if (!this.isReadOnly && !this.storedFields['Final_Valuation__c']) {
            this.showToast('Final Valuation is required.');
            return;
        }
        var fields = this.storedFields;
        event.preventDefault();
        if (!this.validateForm()) {
            this.showToast('Missing values', 'Please fill in all required fields.', 'error');
            return;
        }

        // Add asset type and admin charges to the record
        fields.Asset_Type__c = this.selectedAssetType;
        // fields.Admin_Charges__c = this.adminCharges;

       
            console.log('FormData');
            fields.Type__c = this.buyerSelection;
            console.log('Type__c ' , fields.Type__c);
            fields.Company_Name__c = this.formData.companyName
            fields.First_Name__c = this.formData.FirstName;
            fields.Middle_Name__c = this.formData.MiddleName
            fields.Last_Name__c = this.formData.LastName;
            fields.All_Cities__c = this.formData.City;
            fields.Country_of_Residence__c = this.formData.Country;
            fields.Nationality__c = this.formData.Nationality;
            fields.Mobile__c = this.formData.Mobile;
            fields.Email_Address__c = this.formData.Email;
            fields.Arabic_First_Name__c = this.formData.ArabicFirstName;
            fields.Arabic_Last_Name__c = this.formData.ArabicLastName;
            fields.Arabic_Middle_Name__c = this.formData.ArabicMiddleName;
            fields.Address_Line_1__c = this.formData.Address;
            fields.Address_Line_2__c = this.formData.Address2;
            fields.Arabic_Address_Line_1__c = this.formData.ArabicAddress;
            fields.Arabic_Address_Line_2__c = this.formData.ArabicAddress2;
            fields.Postal_Code__c = this.formData.PostalCode;
            fields.Country_Code__c = this.formData.CountryCode;
            fields.Mobile__c = this.formData.Mobile;
            fields.National_ID_Emirates_ID__c = this.formData.EmiratedId;
            fields.National_ID_Emirates_ID_Issue_Date__c = this.formData.EIDIssue;
            fields.National_ID_Emirates_ID_Expiry_Date__c = this.formData.EIDExpiry;
            fields.Passport_No__c = this.formData.PassportNo;
            fields.Passport_Issue_Date__c = this.formData.PassportIssue;
            fields.Passport_Expiry_Date__c = this.formData.PassportExpiry;
        // }

        // Create trade-in record
        const tradeInRecord = { sobjectType: 'Trade_In__c', ...fields };
        console.log('tradeInRecord...', tradeInRecord);
        this.isLoading = true;
        createTradeInRecord({ tradeInRecord: tradeInRecord, filesData: this.storedFiles })
            .then(result => {
                this.tradeInRecordId = result;  // Assuming result returns the record ID
                this.isRecordCreated = true;
                this.isReadOnly = true;
                this.showToast('Success', 'Trade-In record created successfully', 'success');
                //this.handleSuccessfulSubmission(result);
                //console.log(this)
            })
            .catch(error => {
                console.log('Error', this.getErrorMessage(error), 'error');
            }).finally(() => {
                this.isLoading = false;
            });
        this.showButtons = false;
    }

    // handleReload() {
    // window.location.reload();
    // }

    handleReload() {
        this.isLoading = true;
        if (this.tradeInRecordId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.tradeInRecordId,
                    objectApiName: 'Trade_In__c', // Replace with your object API name if different
                    actionName: 'view'
                }
            });
        } else {
            this.showToast('Error', 'No record to redirect to.', 'error');
        }
        this.clearForm();
        this.selectedAssetType = '';
        this.isLand = false;
        this.isVehicle = false;
        this.isWatch = false;
        this.isCreateNewVisible = false;
        this.isRecordCreated = false;
        this.storedFiles = [];
        this.isReadOnly = false;
        this.showButtons = true;
        this.isCreateNewVisible = true;
        this.isLoading = false;
    }

    // async handleSubmitNew(event) {
    //     // await this.handleSubmitAccountLead();
    //     this.handleSubmit(event);
    // }


    handleSuccess(recordId) {
        this.resetForm();
        this.selectedAssetType = '';
        this.dispatchEvent(new CustomEvent('recordcreated', {
            detail: {
                recordId: recordId
            }
        }));
    }

    handleCancel() {
        this.resetForm('existing-form');
        this.isReadOnly = false;
        this.isRecordCreated = false;
        this.selectedAssetType = '';
        this.storedFiles = [];

        this.dispatchEvent(new CustomEvent('cancel'));
    }

    handleCancel1() {
        this.resetForm('new-form');
        this.isReadOnly = false;
        this.isRecordCreated = false;
        this.selectedAssetType = '';
        this.storedFiles = [];
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }

    getErrorMessage(error) {
        return (error.body && error.body.message) ?
            error.body.message :
            'An error occurred while creating the record.';
    }

    handleFieldChange(event) {
        const fieldName = event.target.fieldName;
        const fieldValue = event.target.value;

        if (fieldName === 'Final_Valuation__c' && fieldValue) {
            if (fieldValue <= 0) {
                this.showToast('Error', 'Final Valuation must be greater than zero.', 'error');
                event.target.reset();
            }
        }
    }

    connectedCallback() {
        console.log('tradin loaded!');
        this.adminCharges = 100;
        this.fetchAccPicklistValues('Mobile_Country_Code__c', 'countryCodeOptions');
        this.fetchAccPicklistValues('Country_of_Residence__c', 'countryOptions');
        this.fetchAccPicklistValues('All_Cities__c', 'cityOptions');
        this.fetchLeadPicklistValues('LeadSource', 'leadSourceOptions');
        this.fetchLeadPicklistValues('Status', 'leadStatusOptions');
        this.formData.LeadStatus = 'New';
        this.formData.LeadSource = 'Self';
    }

    fetchAccPicklistValues(fieldName, targetProperty) {
        getAccPicklistValues({ fieldName: fieldName })
            .then(result => {
                this[targetProperty] = result.map(value => {
                    return { label: value, value: value };
                });
            })
            .catch(error => {
                console.error('Error fetching picklist values:', error);
            });
    }

    fetchLeadPicklistValues(fieldName, targetProperty) {
        getLeadPicklistValues({ fieldName: fieldName })
            .then(result => {
                if (fieldName === 'Status') {
                    const filteredValues = result.filter(value => value === 'Qualified');
                    this[targetProperty] = filteredValues.map(value => {
                        return { label: value, value: value };
                    });
                } else {
                    // For other fields like "LeadSource," map all values
                    this[targetProperty] = result.map(value => {
                        return { label: value, value: value };
                    });
                }
            })
            .catch(error => {
                console.error('Error fetching picklist values:', error);
            });
    }

    handleFileUpload(event) {
        const files = event.target.files;
    }

    @track columns = [
        { label: 'File Name', fieldName: 'name', type: 'text', wrapText: true },
        {
            label: 'Preview',
            type: 'button',
            typeAttributes: {
                label: 'Preview',
                name: 'preview',
                variant: 'base',
                disabled: false
            }
        }
    ];

    @track storedFiles = []
    handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        this.storedFiles = [...this.storedFiles];

        uploadedFiles.forEach(file => {
            this.storedFiles.push({
                docId: file.documentId,
                name: file.name
            });
        });
        console.log('Stored Files:', this.storedFiles);
    }

    handleRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;

        if (actionName === 'preview') {
            console.log('Row Data:', row);

            getContentVersionId({ documentId: row.docId }) // Call Apex method
                .then((versionId) => {
                    console.log('ContentVersionId:', versionId); // Debug to check versionId
                    const filePreviewUrl = `https://${window.location.host}/sfc/servlet.shepherd/version/renditionDownload?rendition=THUMB720BY480&versionId=${versionId}`;
                    console.log('File Preview URL:', filePreviewUrl); // Debug to verify URL
                    window.open(filePreviewUrl, '_blank'); // Open preview in a new tab
                })
                .catch((error) => {
                    console.error('Error fetching ContentVersionId:', error);
                });
        }
    }

    @track storedFields = {}
    handleChange(event) {
        console.log('event.detail.fieldName...' + event.target.fieldName)
        // if(event.target.fieldName == 'Coordinates2__Latitude__s' && event.target.value){
        //     if(isFinite(event.target.value) && Math.abs(event.target.value) <= 90){
        //         //console.log('latitude is correct : ',event.target.value);
        //     }else{
        //         //console.log('latitude is incorrect : ',event.target.value);

        //     }
        // }else if(event.target.fieldName == 'Coordinates2__Longitude__s' && event.target.value){

        // }
        this.storedFields[event.target.fieldName] = event.target.value;
        console.log('this.storedFields...' + JSON.stringify(this.storedFields));
    }


    validateDocumentation() {
        let isValid = true;
        const assetType = this.selectedAssetType;

        if (assetType === 'Land') {
        } else if (assetType === 'Vehicle') {
        } else if (assetType === 'Watch') {
        }

        return isValid;
    }
}