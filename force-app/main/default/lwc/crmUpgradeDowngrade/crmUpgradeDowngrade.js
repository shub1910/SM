import { api, LightningElement, track, wire } from 'lwc';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { createRecord } from 'lightning/uiRecordApi';
import saveCaseNDocument from '@salesforce/apex/LWCUtilController.saveCaseNDocument';
import createCase from '@salesforce/apex/CustomerDetailsSrController.createCaseForUpgradeDowngrade';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import CASE_OBJECT from '@salesforce/schema/Case';
import staticResourceURL from '@salesforce/resourceUrl/DG_CRF_Form_ENG';

export default class CrmUpgradeDowngrade extends NavigationMixin(LightningElement) {
    @api customerunitOptions;
    @api accountId;
    customerUnit;
    @track documentmap = new Map();
    finaldocuments = [];
    @track requestType='';
    requestTypeOptions = [{"label":"Upgrade","value":"Upgrade"},{"label":"Downgrade","value":"Downgrade"}];
    poaDoc = [{
        "docName": "Customer POA  - Document",
        "required": true
    }]
    originaldocumentList = [
        {
            "docName": "Email Copy",
            "required": false
        },{
            "docName": "CRF Copy",
            "required": true
        },{
            "docName": "Others",
            "required": false
        }
    ];
     @api documentList = [];

    @track isLoading = false;

    @track isCustomerPOA = false;
        
    @track caseObjectInfo;

    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseObjectInfo;

    getCaseRecordTypeId(recordTypeName) {
        // Returns a map of record type Ids
        const rtis = this.caseObjectInfo.data.recordTypeInfos;
        return Object.keys(rtis).find((rti) => rtis[rti].name === recordTypeName);
    }
    connectedCallback() {
        this.documentList = [...this.originaldocumentList];
    }
    // theresult = [];
    // async connectedCallback() {
    //     this.theresult = await getInitialValues({"recId": this.accountId});
    //     this.customerunitOptions = new Array();
    //     this.theresult.forEach(element => {
    //         let temp = {};
    //         temp['label'] = element.Name;
    //         temp['value'] = element.Id;
    //         this.customerunitOptions.push(temp);
    //     });
    // }

    // generateOptions(thedata){
    //     let result = new Array();
    //     thedata.forEach(itr=>{
    //         let temp = {};
    //         temp['label'] = itr.Name;
    //         temp['value'] = itr.Id;
    //         result.push(temp);
    //     });

    //     return result;
    // }

    handleRequestTypeChange(event){
        this.requestType = event.detail.value;
    }

    handleCustomerUnitChange(event){
        this.customerUnit = event.detail.value;
    }

    handleCustomerPOAChange(event){
        console.log('event',JSON.stringify(event.detail))
        this.isCustomerPOA  = event.detail.checked;  
        if(this.isCustomerPOA){
            this.documentList = [...this.documentList];
            this.documentList.push(this.poaDoc[0]);
            console.log('this.documentList-->',JSON.stringify( this.documentList))
        }else if(!this.isCustomerPOA){
            this.documentList = this.documentList.filter(doc => {
                console.log('Checking doc:', doc.docName);
                return doc.docName?.trim() !== 'Customer POA  - Document'
            });
        console.log('Updated documentList -->', JSON.stringify(this.documentList));
        }
        
    }

    handleCRFFormClick(event){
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

    handleDescription(event){
       this.description = event.target.value;
   }

    handleUpdateToMap(event){
        // console.log('update to map in action', JSON.stringify(event.detail));
        // console.log('event.detail.docName ==> ' , event.detail.docName , ' event.detail.document__c ==> ' , event.detail.document__c);
        // this.documentmap.set(event.detail.docName, event.detail.document__c);
        // console.log('this.documentmap ==> ' , this.documentmap);

        let olddata = this.documentmap.get(event.detail.cdId);
        let newdata = event.detail;
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.documentmap.set(event.detail.cdId, newdata );
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if(obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.documentList = uploadDocComp.getStatus().docList;
        console.log('uploadDocComp.getStatus().docList-->',JSON.stringify(uploadDocComp.getStatus().docList))
    }
    
    handleAddToMap(event){
        this.documentmap.set(event.detail.cdId, event.detail );
        console.log('add to map in action', JSON.stringify(event.detail));
    }

    customSpinnerHandler(event){
        this.isLoading = event.detail.isLoading;
    }

    
    handleCancelClick(event){
        // redirect back to account
        this.navigateToRecordPage(this.accountId, 'Account');
    }
    handleSubmitClick() {
        // Validate required fields
        debugger
        if (!this.customerUnit || !this.requestType || !this.description) {
            this.showErrorMessage('Please fill in all required fields: Customer Unit, Request Type, and Description.');
            return;
        }
    
        this.showSpinner();
        let casedtl = { 'sobjectType': 'Case' };
        casedtl.AccountId = this.accountId;
        casedtl.Origin = "Salesforce";
        casedtl.Status = this.isCustomerPOA ? 'Pending for Legal Team' : 'Pending with CRM Team';
        casedtl.RecordTypeId = this.getCaseRecordTypeId("Upgrade/Downgrade");
        casedtl.Existing_Customer_Unit__c = this.customerUnit;
        casedtl.Is_Customer_POA__c = this.isCustomerPOA;
        casedtl.Description = this.description;
        casedtl.Request_Type__c=this.requestType;
    
        const recordInsertInput = {
            "apiName": "Case",
            "fields": {
                "AccountId": this.accountId,
                "Origin": "Salesforce",
                "Request_Type__c":this.requestType,
                "Status": this.requestType === 'Upgrade'? this.isCustomerPOA ? 'Pending for Legal Team' : 'Pending with CRM Team': this.isCustomerPOA ? 'Pending for Legal Team' : 'Refund Eligibility',
                "RecordTypeId": this.getCaseRecordTypeId("Upgrade/Downgrade"),
                "Existing_Customer_Unit__c": this.customerUnit,
                "Is_Customer_POA__c": this.isCustomerPOA,
                "Description": this.description,
                
            }
        };
    
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        console.log('uploadDocComp.getStatus() :::: ' + JSON.stringify(uploadDocComp.getStatus()));
        const isValid = true;
        let cvids = [];
        this.documentmap.forEach((rec) => {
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
            //this.showToast('Wait', 'Document upload in progress.', 'error');
            return;
        }
    
        if (uploadDocComp && isValid) {
            let obj = uploadDocComp.getStatus();
            console.log('uploadDocComp.getStatus() :::: ' + uploadDocComp.getStatus());
            obj.docList.forEach(obj => {
                obj.documentId = obj.document__c;
            });
            if (obj.allRequiredUploaded) {
                console.log(recordInsertInput);
                createCase({ caseDetails: casedtl })
                    .then(caseresult => {
                        if(caseresult.status =='Success'){
                        let caseId = caseresult.cs.Id;
                        if (cvids && cvids.length) {
                            associateCaseNContentVersions({ caseId: caseId, documents: cvids })
                                .then(docresult => {
                                    this.hideSpinner();
                                    this.showSuccessMessage('Upgrade/Downgrade Case created successfully!');
                                    this.navigateToRecordPage(caseId, 'Case');
                                    console.log(docresult);
                                })
                                .catch(error => {
                                    this.hideSpinner();
                                    this.showErrorMessage(error.body.message);
                                });
                        } else {
                            this.hideSpinner();
                            this.navigateToRecordPage(caseId, 'Case');
                            this.showSuccessMessage('Upgrade/Downgrade Case created successfully!');
                        }
                    }else if(caseresult.status =='exist'){
                        this.hideSpinner();
                        this.showErrorMessage('Case Already Exist with this unit.'); 
                    }else{
                        this.hideSpinner();
                        this.showErrorMessage('Failed to Create Case'); 
                    }
                    })
                    .catch(error => {
                        this.hideSpinner();
                        this.showErrorMessage(error.body.message);
                    });
            } else {
                this.hideSpinner();
                this.showErrorMessage('Please upload all required documents.');
            }
        }
    }
    
    showSuccessMessage(message){
        const event = new ShowToastEvent({
            title: 'Success',
            message: message,
            variant: 'success',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }
    showErrorMessage(message){
        const event = new ShowToastEvent({
            title: 'Error',
            message: message,
            variant: 'error',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }

    navigateToRecordPage(recordId, objectAPIName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: objectAPIName,
                actionName: 'view'
            }
        });
    }
    showSpinner(event){
        this.isLoading = true;
    }
    hideSpinner(event){
        this.isLoading = false;
    }
}