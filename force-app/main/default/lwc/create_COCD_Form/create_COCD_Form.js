import { LightningElement, api, track, wire } from 'lwc';
//import getExsistingCase from '@salesforce/apex/Create_COCD_Controller.checkExsistingCaseForCOCD';
import getCustomerUnitDetails from '@salesforce/apex/Create_COCD_Controller.getCustomerUnitDetails';
// import getBuyerDetails from '@salesforce/apex/Create_COCD_Controller.getBuyerDetails';
import submitCase from '@salesforce/apex/Create_COCD_Controller.submitCase';
import checkForActiveCases from '@salesforce/apex/Create_COCD_Controller.checkForActiveCases';
import staticResourceURL from '@salesforce/resourceUrl/DG_CRF_Form_ENG';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import LightningConfirm from 'lightning/confirm';
import BUYER_OBJ from '@salesforce/schema/Buyer__c';
import { getObjectInfo, getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import COUNTRY_FIELD from '@salesforce/schema/Buyer__c.Country_of_Residence__c';
import CITY_FIELD from '@salesforce/schema/Buyer__c.AllCities__c';
export default class Create_COCD_Form extends NavigationMixin(LightningElement) {
    @api accountId;
    isExistingCase;
    existingCaseRecord;
    customerUnitValueSet;
    selectedCustomerUnit;
    selectedBuyer;
    buyerValueSet;
    @track buyerDetails = {};
    buyerList;
    countryCodeList;
    countryList;
    data = {};
    @track doclistCOCD = [];
    @track mapSafeToSubmit = new Map();
    isLoading = false;
    isCustomerPOA = false;
    recordsNotFound = false;
    @track resetPassport = false;
    @track showForm = false;
    @track resetAdditional = false;
    @track resetPrimary = false;
    @track isModalOpen = false;
    @track modalMessage = '';
    @track modalLabel = '';
    @track cityOptions = []
    @track cityFieldData = []
    @track countryOptions = []
    @track isBusinessAccount = false;

    @wire(getObjectInfo, { objectApiName: BUYER_OBJ })
    objectInfo
    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: COUNTRY_FIELD })
    countryFieldInfo({ data, error }) {
        if (data) {
            // console.log('Data countryOptions', JSON.stringify(data))
            this.countryOptions = data.values.map(ele => {
                return { label: ele.label, value: ele.value }
            });
            // console.log('countryOptions', JSON.stringify(this.countryOptions))
        } else if (error) {
            console.log(error)
        }

    }

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: CITY_FIELD })
    cityFieldInfo({ data, error }) {
        if (data) {
            this.cityFieldData = data;
            // console.log('cityOptions From Wire ==> ', JSON.stringify(data))
            // let key = this.cityFieldData.controllerValues[this.country];
            // this.cityOptions = this.cityFieldData.values.filter(opt => opt.validFor.includes(key));
            // console.log('cityOptions', JSON.stringify(data.values))
        } else if (error) {
            console.log(error)
        }
    }
    connectedCallback() {
        getCustomerUnitDetails({
            recordId: this.accountId
        })
            .then(result => {
                //console.log('result ::::: ' + JSON.stringify(result));
                if (result) {
                    console.log('buyerList ::::: ' + JSON.stringify(result.buyerList));
                    if (result.buyerList) {
                        this.customerUnitValueSet = new Array();
                        // this.buyerValueSet = new Array();
                        this.buyerList = result.buyerList;
                        result.buyerList.forEach((rec) => {
                            let temp = {};
                            temp['label'] = rec.Name;
                            temp['value'] = rec.Id;
                            // this.buyerValueSet.push(temp);
                            this.countryCodeList = result.CountryCode;
                            this.countryList = result.CountryList;
                            this.doclistCOCD = result.docList;
                        });
                        this.buyerDetails = this.buyerList[0]
                        this.isBusinessAccount = this.buyerList[0].RecordType.DeveloperName == 'Business_Account' ? true : false;
                        this.showForm = true
                    }
                    else {
                        this.recordsNotFound = true;
                    }
                }
            })
            .catch(error => {
                console.error(error);
            });
    }
    spinnerHandler(event) {
        this.isLoading = event.detail.isLoading;
    }
    handleCustomerUnitChange(event) {
        this.selectedCustomerUnit = event.detail.value;

        this.getSelectedCustomerUnitBuyerDetails();
    }
    handleCRFFormClick() {
        // Create a link element
        const link = document.createElement('a');
        link.href = staticResourceURL;
        link.target = '_blank';
        link.download = 'CRF_Form.pdf'; // Set the desired file name

        // Append the link to the body (necessary for Firefox)
        document.body.appendChild(link);

        // Programmatically click the link to trigger the download
        link.click();

        // Remove the link from the document
        document.body.removeChild(link);
    }
    handleBuyerChange(event) {
        this.selectedBuyer = event.detail.value;
        this.buyerDetails = this.buyerList.find(({ Id }) => Id == this.selectedBuyer);
        checkForActiveCases({ accountId: this.accountId })
            .then(result => {
                if (result == true) {
                    this.showToast(
                        'Error',
                        'An active case has been detected on this account. Please resolve the issue before proceeding.',
                        'error'
                    );
                    this.showForm = false;
                }
                else {
                    this.showForm = true;
                }
            }).catch(error => {
                console.log('checkForActiveCases error ===>', error)
            })
        console.log(this.buyerDetails);
        //this.getSelectedCustomerUnitDetails();
    }

    // getSelectedCustomerUnitBuyerDetails() {
    //     getBuyerDetails({
    //         recordId: this.selectedCustomerUnit
    //     }).then((result) => {
    //         this.buyerValueSet = new Array();
    //         if (result.buyerList) {
    //             this.buyerList = result.buyerList;
    //             result.buyerList.forEach((rec) => {
    //                 let temp = {};
    //                 temp['label'] = rec.Name;
    //                 temp['value'] = rec.Id;
    //                 this.buyerValueSet.push(temp);
    //             });
    //         }

    //     }).catch((error) => {
    //         console.log('Error ', JSON.stringify(error));
    //     });
    // }

    isCustomerPOAHandler(event) {
        this.isCustomerPOA = event.target.checked;
        this.updateDocListStatus(this.isCustomerPOA, 'Customer POA');
    }
    handleKeyPress(event) {
        const charCode = event.which ? event.which : event.keyCode;
        if (charCode > 31 && (charCode < 48 || charCode > 57)) {
            event.preventDefault();
        }
    }
    handleAdditionalChange(event) {
        this.data[event.target.name] = event.target.value.trim();
    }

    handleCancel() {
        this.cancel = !this.cancel;
        const cancelEvent = new CustomEvent("cancel", { detail: true });
        // Dispatches the event.
        this.dispatchEvent(cancelEvent);
    }

    handleAlphanumericKey(event) {
        const key = event.key;
        const alphanumericRegex = /^[a-zA-Z0-9]$/;
        const allowedKeys = [
            'Backspace',
            'Tab',
            'ArrowLeft',
            'ArrowRight',
            'Delete',
            'Home',
            'End',
        ];
        if (!allowedKeys.includes(key) && !alphanumericRegex.test(key)) {
            event.preventDefault();
        }
    }

    handleSubmit() {
        console.log(this.data);
        const missingDocs = this.doclistCOCD.filter(
            (doc) => doc.required && !doc.uploaded
        );

        try {
            this.isLoading = true;
            let cvids = [];
            let isValid = true;

            this.mapSafeToSubmit.forEach((rec) => {
                if (isValid) {
                    if (rec.cvId && !cvids.includes(rec.cvId)) cvids.push(rec.cvId);
                    if (!rec.safe) {
                        isValid = false;
                    }
                }
            });

            if (this.activeTab == 'passport-details') {
                let allFields =
                    this.activeTab == 'primary-contact'
                        ? this.template.querySelectorAll('.Primary')
                        : this.template.querySelectorAll('.Passport');

                allFields.forEach((field) => {
                    if (field.required && field.value !== undefined) {
                        if (field.value.trim() == "") {
                            field.setCustomValidity('This field is required.');
                            field.reportValidity();
                            isValid = false;
                            this.isLoading = false;
                        } else {
                            field.setCustomValidity('');
                            field.reportValidity();
                            this.isLoading = false;
                        }
                    }
                });
            }

            if (this.activeTab == 'primary-contact') {
                if (!this.data) {
                    isValid = false
                }
            }

            if (isValid) {
                if (!this.data || Object.keys(this.data).length === 0) {
                    this.showToast('Error', 'Cannot submit: request form is empty.', 'error');
                    this.isLoading = false;
                    return;
                }

                const validationRules = {
                    "Country_Code__c": {
                        dependentField: "Mobile__c",
                        errorMessage: "Mobile Number is required."
                    },
                    "Country_of_Residence__c": {
                        dependentField: "City__c",
                        errorMessage: "City is required."
                    },
                    "City__c": {
                        dependentField: "Postal_Code__c",
                        errorMessage: "Postal Code is required."
                    }
                };

                for (let key in validationRules) {
                    if (this.data[key] && this.data[key].trim() !== "") {
                        let dependentField = validationRules[key].dependentField;
                        if (!this.data[dependentField] || this.data[dependentField].trim() === "") {
                            this.showToast('Error', validationRules[key].errorMessage, 'error');
                            this.isLoading = false;
                            return;
                        }
                    }
                }


                const hasValidField = Object.values(this.data).some((value) => value.trim() !== '');

                if (!hasValidField) {
                    this.showToast('Error', 'Cannot submit: No valid data in the form.', 'error');
                    this.isLoading = false;
                    return;
                }

                if (this.activeTab == 'primary-contact' || this.activeTab == 'additional-details') {
                    let email =
                        this.activeTab == 'primary-contact'
                            ? this.data["Email__c"]
                            : this.data["Secondary_Email__c"];
                    const validEmailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,10}(?:\.[a-zA-Z]{2,})*$/;

                    const invalidComAfterSpecificDomainRegex = /@([a-zA-Z0-9.-]+)\.com(?!(?:\.[a-zA-Z]{2})?$)/;
                    const multipleComRegex = /\.com.*\.com/;

                    if (email != undefined && email != "") {
                        if (validEmailRegex.test(email)) {
                            if (
                                invalidComAfterSpecificDomainRegex.test(email) ||
                                multipleComRegex.test(email)
                            ) {
                                this.showToast(
                                    'Error',
                                    'Invalid Email : invalid trailing characters found. Please verify the domain.',
                                    'error'
                                );
                                isValid = false;
                                this.isLoading = false;
                                return;
                            }
                        } else {
                            this.showToast('Error', 'Please provide a valid email Id', 'error');
                            isValid = false;
                            this.isLoading = false;
                            return;
                        }
                    }

                    let mobileNumber =
                        this.activeTab == 'primary-contact'
                            ? this.data["Mobile__c"]
                            : this.data["Alternate_Mobile_Number__c"];
                    if (mobileNumber != undefined && mobileNumber != "") {
                        if (mobileNumber.startsWith('0')) {
                            this.showToast('Error', 'Mobile number cannot start with 0', 'error');
                            this.isLoading = false;
                            return;
                        }
                        if (mobileNumber.length < 8) {
                            this.showToast('Error', 'Please enter at least 8 digits for Mobile Number', 'error');
                            this.isLoading = false;
                            return;
                        }
                    }
                }

                if (missingDocs.length > 0) {
                    this.showToast(
                        'Error',
                        `Please upload the following required documents: ${missingDocs
                            .map((doc) => doc.docName)
                            .join(', ')}`,
                        'error'
                    );
                    this.isLoading = false;
                    return;
                }
                this.data.Change_Request_Type__c = this.activeTabLabel;
                if(this.buyerDetails.LastName != undefined && this.buyerDetails.LastName != null && this.buyerDetails.LastName != ''){
                    this.data.Last_Name__c = this.buyerDetails.LastName;
                }
                if(this.buyerDetails.FirstName != undefined && this.buyerDetails.FirstName != null && this.buyerDetails.FirstName != ''){
                    this.data.First_Name__c = this.buyerDetails.FirstName;
                }

                if(this.buyerDetails.Name != undefined && this.buyerDetails.Name != null && this.buyerDetails.Name != ''){
                    this.data.Full_Name__c = this.buyerDetails.Name;
                }
                this.isLoading = true;
                submitCase({
                    caseRecord: this.data,
                    docList: [],
                    accountId: this.accountId,
                    isCustomerPOA: this.isCustomerPOA,
                })
                    .then((result) => {
                        if (result) {
                            this.isLoading = false;
                            if (cvids && cvids.length) {
                                associateCaseNContentVersions({ caseId: result, documents: cvids })
                                    .then((res) => {
                                        console.log('associateCaseNContentVersions result ==>', res);
                                    })
                                    .catch((err) => {
                                        console.log('associateCaseNContentVersions error ==>', err);
                                    });
                            }
                            this.navigateToCase(result);
                        }
                    })
                    .catch((err) => {
                        console.log('Error:', JSON.stringify(err));
                        this.isLoading = false;
                        this.showToast('Error', 'Error while creating SR. Please contact Admin.', 'error');
                    });
            }
        } catch (error) {
            console.log('Error:', error);
            this.isLoading = false;
            this.showToast('Error', 'Error while creating SR. Please contact Admin.', 'error');
        }
    }


    // handlePassReqChange(event) {
    //     let temp = this.doclistCOCD;
    //     const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
    //     let obj = uploadDocComp.getStatus();
    //     console.log('test ::::: ' + JSON.stringify(obj.docList));
    //     obj.docList.forEach(obj => {
    //         if (obj.docName === 'Passport') {
    //             obj.required = event.detail;
    //         }
    //     });
    //     this.doclistCOCD = [...obj.docList];
    //     console.log('this.doclistCOCD ::::: ' + JSON.stringify(this.doclistCOCD));
    // }
    @track countryValue = ''

    handleCaseChanges(event) {
        this.data = Object.assign(this.data, event.detail.data);
        if (event.detail.countryChanged) {
            this.countryValue = this.data["Country_of_Residence__c"];
            let key = this.cityFieldData.controllerValues[this.countryValue];
            this.cityOptions = this.cityFieldData.values.filter(opt => opt.validFor.includes(key));
            console.log('cityOptions', JSON.stringify(this.cityFieldData.values))
        }
        console.log('this.data 229 ::::: ' + JSON.stringify(this.data));
    }

    handleAddToMap(event) {
        let cdId = event.detail.cdId;
        let datanew = JSON.parse(JSON.stringify(event.detail));
        console.log("datanew ==>", JSON.stringify(datanew));
        this.mapSafeToSubmit.set(cdId, datanew);
        console.log("mapSafeToSubmit ==>", this.mapSafeToSubmit);
    }

    handleUpdateToMap(event) {
        let olddata = this.mapSafeToSubmit.get(event.detail.cdId);
        let newdata = event.detail;
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.mapSafeToSubmit.set(event.detail.cdId, newdata);
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if (obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.doclistCOCD = uploadDocComp.getStatus().docList;
        console.log("doclistCOCD ==>", JSON.stringify(this.doclistCOCD));
    }

    showToast(title, msg, variant) {
        const evt = new ShowToastEvent({
            'title': title,
            'message': msg,
            'variant': variant
        });
        this.dispatchEvent(evt);
    }

    handleChange(event) {
        console.log('here');
        console.log('here' + event.target.value);
        this.data[event.target.name] = event.target.value.trim();
        console.log(JSON.stringify(this.data));
        if (event.target.name == 'Country_of_Residence__c') {
            this.countryValue = this.data["Country_of_Residence__c"];
            let key = this.cityFieldData.controllerValues[this.countryValue];
            this.cityOptions = this.cityFieldData.values.filter(opt => opt.validFor.includes(key));
            console.log('cityOptions', JSON.stringify(this.cityFieldData.values))
            console.log('this.cityOptions', JSON.stringify(this.cityOptions))
        }
    }

    handlePassChange(event) {
        console.log('here');
        console.log('value' + event.target.value);
        console.log('event.target.name' + event.target.name);
        this.data[event.target.name] = event.target.value.trim();
        console.log('this.data' + this.data);
        try {
            Object.entries(this.buyerDetails).forEach(([key, value]) => {
                console.log('key' + key);
                console.log('value' + value);

                if (this.data[event.target.name] == '') this.data[event.target.name] = null;

                if (this.buyerDetails[event.target.name] != this.data[event.target.name]) {
                    this.isPassportValueChanged = true;
                }
                else {
                    this.isPassportValueChanged = false;
                }
            });
            // this.dispatchEvent(new CustomEvent('valuechange', { detail: this.isPassportValueChanged }));
            this.dispatchEvent(new CustomEvent('casevaluechange', { detail: this.data }));
            if (event.target.name == 'Passport_Expiry_Date__c') {
                this.pastDateCheckHandler(event.target.value);
            }
            if (event.target.name == 'Passport_Issue_Date__c') {
                this.futureDateCheckHandler(event.target.value);
            }
        } catch (e) {
            console.log('e ==>', e)
        }
    }

    pastDateCheckHandler(passportDate) {
        if (passportDate != '' && passportDate != undefined && passportDate != null) {
            const tempDate = new Date(passportDate);
            const currentDate = new Date();
            const firstYear = tempDate.getFullYear();
            const firstMonth = tempDate.getMonth();
            const firstDay = tempDate.getDate();
            const secondYear = currentDate.getFullYear();
            const secondMonth = currentDate.getMonth();
            const secondDay = currentDate.getDate();
            console.log('tempDate ==> ', tempDate);
            if (firstYear < secondYear || (firstYear === secondYear && firstMonth < secondMonth) || (firstYear === secondYear && firstMonth === secondMonth && firstDay < secondDay)) {
                console.log('currentDate ==>', currentDate);
                console.log('less date detected');
                let elm = this.template.querySelector('.expDate');
                elm.setCustomValidity('Please select a date that is not in the past');
                elm.reportValidity();
                return false;
            } else {
                let elm = this.template.querySelector('.expDate');
                elm.setCustomValidity('');
                elm.reportValidity();
                return true;
            }
        }
    }

    futureDateCheckHandler(passportDate) {
        if (passportDate != '' && passportDate != undefined && passportDate != null) {
            const tempDate = new Date(passportDate);
            const currentDate = new Date();
            const firstYear = tempDate.getFullYear();
            const firstMonth = tempDate.getMonth();
            const firstDay = tempDate.getDate();
            const secondYear = currentDate.getFullYear();
            const secondMonth = currentDate.getMonth();
            const secondDay = currentDate.getDate();
            console.log('tempDate ==> ', tempDate);
            if (firstYear > secondYear || (firstYear === secondYear && firstMonth > secondMonth) || (firstYear === secondYear && firstMonth === secondMonth && firstDay >= secondDay)) {
                console.log('currentDate ==>', currentDate);
                console.log('future date detected');
                let elm = this.template.querySelector('.issueDate');
                elm.setCustomValidity('Please select a date in the past.');
                elm.reportValidity();
                return false;
            } else {
                let elm = this.template.querySelector('.issueDate');
                elm.setCustomValidity('');
                elm.reportValidity();
                return true;
            }
        }
    }

    validateDate(passportDetails) {
        var validIssueDate = true;
        var validExpiryDate = true;
        if (!!passportDetails.Passport_Issue_Date__c) {
            validIssueDate = this.futureDateCheckHandler(passportDetails.Passport_Issue_Date__c);
        }
        if (!!passportDetails.Passport_Expiry_Date__c) {
            validExpiryDate = this.pastDateCheckHandler(passportDetails.Passport_Expiry_Date__c);
        }
        return (validIssueDate && validExpiryDate) ? true : false;
    }

    @track activeTab = 'primary-contact';
    @track activeTabLabel = 'PRIMARY CONTACT';
    async tabHandler(event) {
        event.preventDefault();
        this.isLoading = true;
        const newTab = event.target.value;
        if (event.target.label != undefined && event.target.label != "")
            this.activeTabLabel = this.convertToTitleCase(event.target.label);
        console.log('this.activeTabLabel ===>', this.activeTabLabel)
        const activeTab = this.activeTab
        if (event.target.value != this.activeTab) {
            this.activeTab = ''
            const confirmed = await LightningConfirm.open({
                message: `You have unsaved changes. If you switch to the "${event.target.label}" tab, your current data will be discarded. Do you want to continue?`,
                label: 'Confirm Tab Switch',
                variant: 'warning',
                theme: 'default',
            });
            if (confirmed) {
                this.data = {}
                let formToBeResetted;
                if (activeTab == 'primary-contact') {
                    this.template.querySelectorAll('.Primary').forEach(input => {
                        input.value = '';
                    });
                } else if (activeTab == 'additional-details') {
                    this.template.querySelectorAll('.Additional').forEach(input => {
                        input.value = '';
                    });
                } else if (activeTab == 'passport-details') {
                    this.template.querySelectorAll('.Passport').forEach(input => {
                        input.value = '';
                    });
                }
                this.isLoading = false;
                console.log('reset form this.data==>', JSON.stringify(this.data))
                this.activeTab = newTab;
            } else {
                console.log('this.activeTab==>', this.activeTab + '  ===  ' + activeTab)
                this.activeTab = activeTab
                this.isLoading = false;
            }
        }
        else {
            this.onPageLoad = false;
            this.isLoading = false;
        }
        if (this.activeTab === 'passport-details') {
            this.updateDocListStatus(true, 'Passport');  // Set passport required to true
        } else {
            this.updateDocListStatus(false, 'Passport'); // Set passport required to false
        }
    }

    convertToTitleCase(str) {
        return str
            .split(' ')
            .map(word => {
                return word.charAt(0).toUpperCase() + word.slice(1).toLowerCase();
            })
            .join(' ');
    }
    updateDocListStatus(isRequired, docName) {
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();

        obj.docList.forEach(doc => {
            if (doc.docName == docName) {
                doc.required = isRequired;
            }
        });

        this.doclistCOCD = [...obj.docList];
        console.log('this.doclistCOCD ::::: ' + JSON.stringify(this.doclistCOCD));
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
}