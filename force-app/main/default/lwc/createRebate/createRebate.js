import { LightningElement, api, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { createRecord } from 'lightning/uiRecordApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import CASE_OBJECT from '@salesforce/schema/Case';
import saveCaseNDocument from '@salesforce/apex/LWCUtilController.saveCaseNDocument';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';


export default class CreateRebate extends NavigationMixin(LightningElement) {
    @api customerunitOptions;
    @api accountId;

    @track isLoading = false;
    @track isCustomerPOA = false;
    @track showCustomerSelection = true;
    STATUS_PENDING_WITH_LEGAL_TEAM = 'Pending for Legal Team';
    
    onsubmitCaseStatus = 'CRM Manager Approval';
    finaldocuments = [];


    selectedUnit;
    rebateAmount;
    rebateTypeOptions = [{"label":"Normal Rebate","value":"Normal Rebate"}, {"label":"Advance Rebate","value":"Advance Rebate"}];
    comment;
    rebateType;
    
    poaDoc = [{
        "docName": "Customer POA  - Document",
        "required": true
    }]
    originaldocumentList = [
        {
            "docName": "Email Copy",
            "required": false
        },{
            "docName": "Passport Copy",
            "required": false
        }
    ];
    @track documentList = [];
    @track documentmap = new Map();
    @track mapSafeToSubmit = new Map();
    @track setDlt = new Set();


    @track caseObjectInfo;
    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseObjectInfo;
    getCaseRecordTypeId(recordTypeName) {
        // Returns a map of record type Ids
        const rtis = this.caseObjectInfo.data.recordTypeInfos;
        return Object.keys(rtis).find((rti) => rtis[rti].name === recordTypeName);
    }

    connectedCallback() {
        console.log(this.STATUS_PENDING_WITH_LEGAL_TEAM);
        if (this.accountId) {
            console.log('inside connected callback');
            this.documentList = [...this.originaldocumentList];
        }
    }

    refreshCustomerSelection(event){
        this.showCustomerSelection = false;
        this.showSpinner();

        setTimeout(() => {
            this.hideSpinner();
            this.showCustomerSelection = true;
        }, 100);

    }

    handleUnitChange(event){
        let value  = event.detail.value;
        if(!value){
            this.showErrorMessage('Please Select a valid Customer Unit.');
            this.refreshCustomerSelection();
            return;
        }
        this.selectedUnit = value;
    }
    handleCustomerPOAChange(event){
        this.isCustomerPOA  = event.detail.checked;
        this.documentList = [...this.originaldocumentList];
        if(this.isCustomerPOA){
            this.documentList.push(this.poaDoc[0]);
        }
    }
    handleRebateTypeChange(event){
        this.rebateType = event.detail.value;
    }
    handleComments(event){
        this.comment = event.target.value;
    }

    handleAddToMap(event){
        console.log('add to map in action', JSON.stringify(event.detail));

        this.documentmap.set(event.detail.docUniqueName, event.detail.cdId );
        this.mapSafeToSubmit.set(event.detail.cdId, event.detail );
        console.log('process done on updation ');
    }

    handleUpdateToMap(event){
        console.log('check update to map clean end ', JSON.stringify(event.detail));
        this.documentmap.set(event.detail.docUniqueName, event.detail.document__c );

        let olddata = this.mapSafeToSubmit.get(event.detail.cdId);
        let newdata = event.detail;
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.mapSafeToSubmit.set(event.detail.cdId, newdata );

        console.log('process clean ended');
    }
    addToDeleteList(event){
        console.log('check delete event ',JSON.stringify(event.detail));
        this.setDlt.add(event.detail.Id);
        console.log('added for deltion ', JSON.stringify(this.setDlt));
        this.setDlt.forEach((id)=>{
            console.log('check Id action >> ', id);
        });
    }

    validateFormFields(){
        const isInputsCorrect = [...this.template.querySelectorAll('lightning-input')]
            .reduce((validSoFar, inputField) => {
                inputField.reportValidity();
                return validSoFar && inputField.checkValidity();
            }, true);
        console.log(isInputsCorrect);
        
        if(!this.comment){
            this.showErrorMessage('Please enter Notes');
            return false;
        }
        if(!this.selectedUnit){
            this.showErrorMessage('Please select Customer Unit');
            return false;
        }
        if(!this.rebateType){
            this.showErrorMessage('Please select Rebate Type');
            this.hideSpinner();
            return;
        }
        return isInputsCorrect;
    }

    validateDocuments(){
        this.finaldocuments = [];
        let hasDocument = false;
        for (let [key, value] of this.documentmap) {
            hasDocument = true;
            console.log(key, value);
            this.finaldocuments.push(value);
        }
        let missingrequireddocs = false;
        if(this.isCustomerPOA){
            this.poaDoc.forEach((rec)=>{
                if(rec.required){
                    missingrequireddocs = (this.documentmap.get(rec.docName) == undefined && this.documentmap.get('_'+rec.docName) == undefined) || (this.documentmap.get(rec.docName) == null && this.documentmap.get('_'+rec.docName) == null);
                }
            });
        }
        this.originaldocumentList.forEach((rec)=>{
            if(rec.required){
                missingrequireddocs = (this.documentmap.get(rec.docName) == undefined && this.documentmap.get('_'+rec.docName) == undefined) || (this.documentmap.get(rec.docName) == null && this.documentmap.get('_'+rec.docName) == null);
            }
        });

        return missingrequireddocs;
    }

    handleCancel(event){
        const cancelEvent = new CustomEvent("cancel", { detail: true });
        // Dispatches the event.
        this.dispatchEvent(cancelEvent);
    }
    async handleSubmit(event){
        if(!this.validateFormFields())   return;
        this.showSpinner();
        
        const recordInsertInput = {
            "apiName": "Case",
            "fields": {
                "AccountId": this.accountId,
                "Origin": "Salesforce",
                "Status": this.isCustomerPOA ? this.STATUS_PENDING_WITH_LEGAL_TEAM : this.onsubmitCaseStatus,
                "RecordTypeId": this.getCaseRecordTypeId("Rebate"),
                "Request_Type__c": this.rebateType,
                "Amount__c": this.rebateAmount,
                "Comments": this.comment,
                "Is_Customer_POA__c": this.isCustomerPOA,
                "Existing_Customer_Unit__c": this.selectedUnit
            }
        };
        console.log(recordInsertInput);
        let missingrequireddocs = this.validateDocuments();

        if(missingrequireddocs){
            this.showErrorMessage('Please Upload mandatory Documents.');
            this.hideSpinner();
            return;
        }

        try {
            let caseResult = await createRecord(recordInsertInput);
            let cvids = [];
            this.mapSafeToSubmit.forEach((rec)=>{
                if(rec.cvId && !cvids.includes(rec.cvId))
                    cvids.push(rec.cvId);
            });
            this.showSuccessMessage('Rebate Case created!');
            console.log('caseResult: ', caseResult);
            let caseId = caseResult.id;
            if(caseId){
                // console.log('payload: ',JSON.stringify(ppresult));
                let docsaveresult = await saveCaseNDocument({"documents": this.finaldocuments, "caseId": caseId})
                console.log(docsaveresult);
                let filesassociation = await associateCaseNContentVersions({caseId: caseId, documents: cvids});
                console.log('filesassociation: ',filesassociation);
                this.hideSpinner();
                // this.showSuccessMessage('Aggregated Payment Line Item created!');
                this.navigateToRecordPage(caseId, 'Case');
            }else{
                this.hideSpinner();
            }
        } catch (error) {
            this.hideSpinner();
            this.showErrorMessage(error.body.message);
            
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