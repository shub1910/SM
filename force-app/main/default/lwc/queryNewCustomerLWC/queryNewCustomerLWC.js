import { LightningElement, api, track, wire } from 'lwc';
import COMPLAINT_SUB_TYPE_FIELD from '@salesforce/schema/Case.Complaint_Sub_Type__c';
import COMPLAINT_TYPE_FIELD from '@salesforce/schema/Case.Complaint_Type__c';
import createCase from '@salesforce/apex/CreateQueryController.createCaseForRequest';
//import checkForActiveCases from '@salesforce/apex/CreateQueryController.checkForActiveCases';
//import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import LightningConfirm from 'lightning/confirm';
import CASE_OBJ from '@salesforce/schema/Case';
import { getObjectInfo, getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import COUNTRY_FIELD from '@salesforce/schema/Case.Country_of_Residence__c';
import SOURCE_FIELD from '@salesforce/schema/Case.Case_Source__c';

import CODE_FIELD from '@salesforce/schema/Case.Country_Code__c';
import CITY_FIELD from '@salesforce/schema/Case.AllCities__c';

export default class QueryNewCustomerLWC extends NavigationMixin(LightningElement) {
@api accountId;
@track enableSubmit = false;
    @track selectedSRS = 'Query';
    isQueryType = false;
    showNoCUMsg = false;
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

    isValid = true;
@track emailRequired = false;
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
    @track codeOptions = []
    @track sourceOptions = [];
@track isBusinessAccount = false;
@track documentlistForRecordtype = [];
@api documentList = [];
    queryRecordTypeId;

    //took

    @api customerUnit;
@api querycalled;
@track selectedRequestType='';
@track selectedRequestSubtype='';
@track typeOptions = [];
@track subTypeOptions = [];
@track subOptions = [];
@track description = '';
@api accId;
@api doclistComplaint = [];
@api requestType;
@track isCustomerPOA = false;
caseStatus;
caseSuccessMessage = '';
@track isLoading = false;
caseId;
cancel = false;
@track documentmap = new Map();
@track mapSafeToSubmit = new Map();
@track recordTypeId='';
@track complaintRecordTypeId = '';
@track queryRecordTypeId = '';
//@api isQueryType = false; //changes for hiding customer poa checkbox -amar mishra
allRequiredUploaded = false;

//changes for hiding customer POA checkbox when case is query


@track uploadedFiles = []; // stores ContentDocumentIds
@track emailFiles = [];
@track uploadedFileIds = []; 

handleDocUploadFinished(event) {


const files = event.detail.files;
files.forEach(f => {
    this.uploadedFileIds.push(f.contentVersionId); 
});

files.forEach(file => {
    let fileInfo = {
        docId: file.documentId,
        name: 'Query' + file.name,
        type: event.target.name
    };

    this.uploadedFiles.push(fileInfo);

    // If this upload was for Email Copy
    if (event.target.name === 'emailCopy') {
        this.emailFiles.push(fileInfo);
    }
});



console.log('Uploaded Files: ', JSON.stringify(this.uploadedFiles));
console.log('Email Files: ', JSON.stringify(this.emailFiles));
}

//took


    @wire(getObjectInfo, { objectApiName: CASE_OBJ })
caseObjectInfo({data, error}) {
    if(data) {
        const rtInfos = data.recordTypeInfos;
        let rtValues = Object.values(rtInfos);
        console.log('rtValues',rtValues)
        for(let i = 0; i < rtValues.length; i++) {
            console.log('recors  ',  rtValues[i]);
            console.log('rtValues[i].name',rtValues[i].name)
            if(rtValues[i].name=='Complaint' || rtValues[i].name=='Request'){
                if(rtValues[i].name == this.requestType) {
                    this.selectedRequestType = '';
                    this.selectedRequestSubtype = '';
                    this.recordTypeId  = rtValues[i].recordTypeId;
                }
                console.log('recordType selected complaint')
            }
            else if(rtValues[i].name=='Query'){
                    this.queryRecordTypeId = rtValues[i].recordTypeId;
                    console.log('recordType selected query')
            }
            
        }
        this.recordTypeId = this.requestType === 'Query' ? this.queryRecordTypeId : this.recordTypeId;
        console.log('this.recordTypeId',this.recordTypeId);
    }else if(error) {
        window.console.log('Error'+JSON.stringify(error));
    }
}

connectedCallback() {

    
    
}



// Step 1: Load Case object info
@wire(getObjectInfo, { objectApiName: CASE_OBJ })
caseInfoHandler({ data, error }) {
    if (data) {
        // Extract record type Id by Name = "Query"
        const recordTypes = data.recordTypeInfos;
        this.queryRecordTypeId = Object.keys(recordTypes)
            .find(rtId => recordTypes[rtId].name === 'Query');

        console.log('Query RecordTypeId:', this.queryRecordTypeId);
    } else if (error) {
        console.error(error);
    }
}



@wire(getPicklistValues, { recordTypeId: '$queryRecordTypeId', fieldApiName: SOURCE_FIELD })
sourceFieldInfo({ data, error }) {
    if (data) {
            console.log('Data sourceOptions', JSON.stringify(data))
        this.sourceOptions = data.values.map(ele => {
            return { label: ele.label, value: ele.value }
        });
            console.log('sourceOptions', JSON.stringify(this.sourceOptions))
    } else if (error) {
        console.log(error)
    }

}

@wire(getPicklistValues, { recordTypeId: '$queryRecordTypeId', fieldApiName: COUNTRY_FIELD })
countryFieldInfo({ data, error }) {
    if (data) {
            console.log('Data countryOptions', JSON.stringify(data))
        this.countryOptions = data.values.map(ele => {
            return { label: ele.label, value: ele.value }
        });
            console.log('countryOptions', JSON.stringify(this.countryOptions))
    } else if (error) {
        console.log(error)
    }

}

@wire(getPicklistValues, { recordTypeId: '$queryRecordTypeId', fieldApiName: CITY_FIELD })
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

@wire(getPicklistValues, { recordTypeId: '$queryRecordTypeId', fieldApiName: CODE_FIELD })
codeFieldInfo({ data, error }) {
    if (data) {
        // console.log('Data countryOptions', JSON.stringify(data))
        this.codeOptions = data.values.map(ele => {
            return { label: ele.label, value: ele.value }
        });
            console.log('codeOptions', JSON.stringify(this.codeOptions))
    } else if (error) {
        console.log(error)
    }

}

@wire(getPicklistValues, { recordTypeId: '$queryRecordTypeId', fieldApiName: COMPLAINT_TYPE_FIELD })
compFieldInfo({ data, error }) {
    if (data) {
        console.log('Data typeOptions', JSON.stringify(data))
        this.typeOptions = data.values.map(ele => {
            return { label: ele.label, value: ele.value }
        });
        console.log('typeOptions', JSON.stringify(this.typeOptions))
    } else if (error) {
        console.log(error)
    }

}


@wire(getPicklistValues, { recordTypeId: '$queryRecordTypeId', fieldApiName: COMPLAINT_SUB_TYPE_FIELD })
if({ data, error }) {
    if (data) {
        this.subTypeOptions = data;
        console.log('this.subTypeOptions', JSON.stringify(this.subTypeOptions))
        // let key = this.subTypeOptions.controllerValues[this.selectedRequestType];
        // this.subOptions = this.subTypeOptions.values.filter(opt => opt.validFor.includes(key));
        console.log('subOptions', JSON.stringify(data.values))
    } else if (error) {
        console.log(error)
    }
}

handlePicklistChange(event) {
    const fieldName = event.target.name;
    const fieldValue = event.detail.value;

    console.log('fieldName = ' + fieldName);

    if (fieldName === 'ComplaintType') {
        this.selectedRequestType = fieldValue;
        
        let key = this.subTypeOptions.controllerValues[this.selectedRequestType];
        this.subOptions = this.subTypeOptions.values.filter(opt => opt.validFor.includes(key));
        console.log('subOptions', JSON.stringify(this.subOptions))
    } 
    if (fieldName === 'ComplaintSubType') {
        this.selectedRequestSubtype = fieldValue;
        console.log('selectedRequestSubtype', this.selectedRequestSubtype)
    }
    if(this.selectedRequestType != '' && this.selectedRequestSubtype != '') {
        this.disableButton = false;
    }
}



handleDescription(event){
    this.description = event.target.value;
}

saveCase(event){

    this.isValid =  true;
    this.isLoading = true;
    
    console.log('this.selectedRequestType ONE ::::: '+ this.selectedRequestType);
    console.log('this.selectedRequestSubtype ONE ::::: '+ this.selectedRequestSubtype);
    let payload = {
        buyerDetails: this.data,
        requestType: this.selectedRequestType,
        requestSubtype: this.selectedRequestSubtype,
        description: this.description,
        
        
    };

    console.log('Payload: ', JSON.stringify(payload));
    
    
        if(this.description == undefined || this.description == '' || this.description == null){
            console.log('this.description ::::: '+ this.description);
            let elm1 = this.template.querySelector('.descriptionClass');
            elm1.setCustomValidity('Please enter Description.');
            elm1.reportValidity();
            
            this.isLoading = false;
            this.isValid = false;
                return;
        }
        if(this.selectedRequestType  == undefined || this.selectedRequestType == '' || this.selectedRequestType == null){
            console.log('this.selectedRequestType ::::: '+ this.selectedRequestType);
            debugger;
            let elm2 = this.template.querySelector('.requestTypeClass');
            elm2.setCustomValidity('Please enter Request Type.');
            elm2.reportValidity();
            this.isLoading = false;
            this.isValid = false;
                return;
        }
        if(this.selectedRequestSubtype  == undefined || this.selectedRequestSubtype == '' || this.selectedRequestSubtype == null){
            console.log('this.selectedRequestSubtype ::::: '+ this.selectedRequestSubtype);
            let elm3 = this.template.querySelector('.requestSubTypeClass');
            elm3.setCustomValidity('Please enter Request sub type.');
            elm3.reportValidity();
            this.isLoading = false;
            this.isValid = false;
                return;
        }
console.log('this.uploadedFileIds.length ' + this.uploadedFileIds.length);
        /* if(this.sourceValue  != undefined && this.sourceValue != '' && this.sourceValue != null){

        if(this.uploadedFileIds.length == 0 && this.sourceValue == 'Email') {
            console.log('this.uploadedFileIds.length ::::: '+ this.uploadedFileIds.length);
            let elm3 = this.template.querySelector('.uploadRequired');
            elm3.setCustomValidity('Please upload the document.');
            elm3.reportValidity();
            this.isLoading = false;
            this.isValid = false;
                return;
        }
        }*/


        let requiredFields = this.template.querySelectorAll('.infoRequired');

        requiredFields.forEach(input => {
        if (!input.value) {
            input.setCustomValidity('Required Field.');
            input.reportValidity();
            this.isValid = false;
                this.isLoading = false;
            return;
        } else {
            
            input.setCustomValidity('');
            input.reportValidity();
        }
        });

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

            /*for (let key in validationRules) {
                if (this.data[key] && this.data[key].trim() !== "") {
                    let dependentField = validationRules[key].dependentField;
                    if (!this.data[dependentField] || this.data[dependentField].trim() === "") {
                        this.showToast('Error', validationRules[key].errorMessage, 'error');
                        this.isValid = false;
                        this.isLoading = false;
                        return;
                    }
                }
            }*/


            let email =
                    this.activeTab == 'primary-contact'
                        ? this.data["Email__c"]
                        : this.data["Email__c"];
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
                            this.isValid = false;
                            this.isLoading = false;
                            return;
                        }
                    } else {
                        this.showToast('Error', 'Please provide a valid email Id', 'error');
                        this.isValid = false;
                        this.isLoading = false;
                        return;
                    }
                }

                let mobileNumber =
                    this.activeTab == 'primary-contact'
                        ? this.data["Mobile__c"]
                        : this.data["Mobile__c"];
                if (mobileNumber != undefined && mobileNumber != "") {
                    if (mobileNumber.startsWith('0')) {
                        this.showToast('Error', 'Mobile number cannot start with 0', 'error');
                        this.isLoading = false;
                            this.isValid = false;
                        return;
                    }
                    if (mobileNumber.length < 8) {
                        this.showToast('Error', 'Please enter at least 8 digits for Mobile Number', 'error');
                        this.isLoading = false;
                        this.isValid = false;
                        return;
                    }
                }


    if(this.isValid == true) {
        this.enableSubmit = true;
        this.isLoading = true;
            createCase({requestJSON:JSON.stringify(payload)})
                    .then(result=>{
                        if(result.status == 'Success') {
                            this.enableSubmit = true;
                            this.caseId = result.cs.Id;
                            console.log('result ',result);
                            let caseNumber = result.CaseNumber;
                            this.caseSuccessMessage = 'The Case has been created Successfully';
                            this.navigatingToCase();
                            this.showToast('Success',this.caseSuccessMessage,'success');
                                // Show Toast
            
                // this.navigatingToCase();
                            console.log(this.caseSuccessMessage + 'uploadedFileIds' + this.uploadedFileIds);
                            console.log('case id' + this.caseId);
                            //this.successNotification();
                            /* if(this.uploadedFileIds && this.uploadedFileIds.length){
                                associateCaseNContentVersions({caseId: this.caseId, documents: this.uploadedFileIds})
                                .then(filesassociation=>{
                                    console.log('filesassociation: ',filesassociation);
                                    this.isLoading = true;
                                    this.navigatingToCase();
                                    this.showToast('Success',this.caseSuccessMessage,'success');
                                })
                                .catch(err=>{
                                    this.isLoading = false;
                                    console.log('Error', err);
                                });
                            }else{
                            this.isLoading = false;
                            this.navigatingToCase();
                            this.showToast('Success',this.caseSuccessMessage,'success');
                            }*/

                        } else {
                            this.isLoading = false;
                            this.showToast('Error', result.status,'error');
                        }
                        
                }).catch(error=>{
                    this.isLoading = false;
                        // this.errorNotification();
                    console.log(error);
                })

}
        this.isLoading = false;
    
}

showToast(title,message,variant) {
    const evt = new ShowToastEvent({
        title: title,
        message: message,
        variant: variant,
        mode: 'dismissible'
    });
    this.dispatchEvent(evt);
}

errorNotification(){
    const evt = new ShowToastEvent({
    title: 'error',
    message: 'The Case Creation is UnSuccessful',
    variant: 'error',
    mode : dismissible
    });
    this.dispatchEvent(evt);

}

navigatingToCase(){
    console.log('this.caseId---'+this.caseId);
    this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.caseId,
                    objectApiName: 'Case',
                    actionName: 'view'
                }
            });
}

    navigatingToCaseList(){
    console.log('cancel');
    // console.log('this.caseId---'+this.caseId);
    this[NavigationMixin.Navigate]({
                type: 'standard__objectPage',
                attributes: {
                    
                    objectApiName: 'Case',
                    actionName: 'list'
                }
            });
}



    handleCancel() {
    this.navigatingToCaseList();
}

isCustomerPOAHandler(event){
    this.isCustomerPOA = event.detail.checked;
    console.log('this.doclistComplaint ONE ::::: '+ JSON.stringify(this.doclistComplaint));
    let tempList = JSON.parse(JSON.stringify(this.doclistComplaint));
    tempList.forEach((rec)=>{
        if(rec.docName === 'Customer POA'){
            rec.required = event.detail.checked;
        }
    });
    this.doclistComplaint = tempList;
}

spinnerHandler(event){
    this.isLoading = event.detail.isLoading;
}
//  get enableSubmit() {
    // console.log('this.description---'+this.description);
    /*if(this.selectedRequestType != undefined && this.selectedRequestType != '' && 
        this.selectedRequestSubtype != undefined && this.selectedRequestSubtype != '' && 
        this.description != undefined && this.description &&
        (this.allRequiredUploaded || (this.customerUnit == undefined || this.customerUnit == ''))) {*/
        //return false;
    /*} else {
        return true;
    }*/
// }

//took




handleKeyPress(event) {
    const charCode = event.which ? event.which : event.keyCode;
    if (charCode > 31 && (charCode < 48 || charCode > 57)) {
        event.preventDefault();
    }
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



@track countryValue = ''
    @track mobileValue = ''
    @track emailValue = ''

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
        if (event.target.name == 'Mobile__c') {
            this.mobileValue = this.data["Mobile__c"];
        }
        if (event.target.name == 'Email__c') {
            this.emailValue = this.data["Email__c"];
        }

        if (event.target.name == 'Case_Source__c') {
            this.sourceValue = this.data["Case_Source__c"];
            if(this.sourceValue == 'Email') {
this.emailRequired =  false;
            }
            else {
this.emailRequired =  false;
            }
        }
        

}


@track activeTab = 'primary-contact';
@track activeTabLabel = 'PRIMARY CONTACT';

convertToTitleCase(str) {
    return str
        .split(' ')
        .map(word => {
            return word.charAt(0).toUpperCase() + word.slice(1).toLowerCase();
        })
        .join(' ');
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