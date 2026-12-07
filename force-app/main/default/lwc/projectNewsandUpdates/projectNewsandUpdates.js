import { LightningElement,track,wire,api } from 'lwc';
import createCase from '@salesforce/apex/CustomerDetailsSrController.createNewCase';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { NavigationMixin } from 'lightning/navigation';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';

export default class ProjectNewsandUpdates extends NavigationMixin(LightningElement){

    //description = '';
    @track isCustomerPOA = false;
    customerDescription = '';
    @track isLoading= false;
    @api doclist = [];
    @api accId;
    @api documentListForRecordType = [];
    @api caseId;
    @api requestType;
    @track status;
    @track caseSuccessMessage;
    //isCustomerPOA = false;
    @api customerUnit;
    allRequiredUploaded = false;
    cancel = false;
    @track documentmap = new Map();
    @track mapSafeToSubmit = new Map();
    @track renderCustomerPOACheckbox = true;

    connectedCallback(){
        if(this.requestType == 'Executed SPA' || this.requestType == 'Project News and Updates'){
            this.renderCustomerPOACheckbox = false;
        }
    }

    handleDescription(event){

        this.customerDescription = event.target.value;

    }

    isCustomerPOAHandler(event){
        this.isCustomerPOA = event.detail.checked;
        console.log('this.documentListForRecordType ONE ::::: '+ JSON.stringify(this.documentListForRecordType));
        let tempList = JSON.parse(JSON.stringify(this.documentListForRecordType));
        tempList.forEach((rec)=>{
            if(rec.docName === 'Customer POA'){
                rec.required = event.detail.checked;
            }
        });
        this.documentListForRecordType = tempList;
    }
    saveCase(event){
        this.isLoading = true;
        if(!!this.customerDescription) {
            const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
            console.log('uploadDocComp.getStatus() :::: '+ JSON.stringify(uploadDocComp.getStatus()));
            const isValid = true;
            this.documentmap.forEach((rec)=>{
                if(isValid){
                    if(!rec.safe){
                        isValid =false;
                    }
                }
            });

            if(!isValid){
                this.isLoading = false;
                this.showToast('Wait ', 'Document upload in progress','error');
                return;
            }

            let cvids = [];
            this.mapSafeToSubmit.forEach((rec)=>{
                if(rec.cvId && !cvids.includes(rec.cvId))
                    cvids.push(rec.cvId);
            });

            if (uploadDocComp && isValid) {
                let obj = uploadDocComp.getStatus();
                console.log('uploadDocComp.getStatus() :::: '+ uploadDocComp.getStatus());
                obj.docList.forEach(obj => {
                    obj.documentId = obj.document__c;
                });
                if(obj.allRequiredUploaded) {
                    console.log(console.log('---||| ' ,event.target.name));
                    if(event.target.name == 'Submit'){
                        /*if(this.isCustomerPOA){
                            this.status = 'Pending for POA Validation';
                        } else {*/
                            this.status = 'Submitted';
                        //}
                    }else if(event.target.name == 'SaveAsDraft'){
                        this.status = 'Draft';
                    }
                    createCase({accountId:this.accId,description:this.customerDescription,existingUnit : this.customerUnit,status:this.status,docList:obj.docList,isCustomerPOA:this.isCustomerPOA,requestType:this.requestType})
                        .then(result=>{
                            if(result.status == 'Success') {
                                this.caseId = result.cs.Id;
                                console.log('result ',result);
                                //let caseNumber = result.CaseNumber;
                                this.caseSuccessMessage = 'The Case has been created Successfully';
                                console.log(this.caseSuccessMessage);
                                console.log(result);

                                if(cvids && cvids.length){
                                    associateCaseNContentVersions({caseId: this.caseId, documents: cvids})
                                    .then(filesassociation=>{
                                        console.log('filesassociation: ',filesassociation);
                                        this.navigatingToCase();
                                        this.isLoading = false;
                                        this.showToast('Success',this.caseSuccessMessage,'success');
                                    })
                                    .catch(err=>{
                                        this.isLoading = false;
                                        console.log('Error', err);
                                    });
                                }else{
                                    this.navigatingToCase();
                                    this.isLoading = false;
                                    this.showToast('Success',this.caseSuccessMessage,'success');
                                }
                            } else {
                                this.isLoading = false;
                                this.showToast('Error', result.status,'error');
                            }
                            
                        }).catch(error=>{
                            this.isLoading = false;
                                // this.errorNotification();
                            console.log(error);
                    })
                } else{
                    this.showToast('Error', 'all required files not uploaded.','error');
                    this.isLoading = false;
                    console.log('all required files not uploaded');
                }
            }
        } else {
            console.log('this.textAreaValue ::::: '+ this.textAreaValue);
            let elm = this.template.querySelector('.descriptionClass');
            elm.setCustomValidity('Please enter Description.');
            elm.reportValidity();
            this.isLoading = false;
        }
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
    navigatingToCase(){
        console.log('this.caseId---'+this.caseId);
        this[NavigationMixin.Navigate]({
                    "type": 'standard__recordPage',
                    "attributes": {
                        "recordId": this.caseId,
                        "objectApiName": "Case",
                        "actionName": "view"
                    }
                });
    }
    handleUpdateToMap(event){
        console.log('check update to map clean end ', JSON.stringify(event.detail));
        this.documentmap.set(event.detail.cdId, event.detail );
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if(obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.doclistCocd = uploadDocComp.getStatus().docList;

        let olddata = this.mapSafeToSubmit.get(event.detail.cdId);
        let newdata = event.detail;
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.mapSafeToSubmit.set(event.detail.cdId, newdata );
    }
    handleAddToMap(event){
        console.log('add to map in action', JSON.stringify(event.detail));

        this.documentmap.set(event.detail.cdId, event.detail.cdId );

        this.mapSafeToSubmit.set(event.detail.cdId, event.detail );
        console.log('process done on updation ');
    }

    spinnerHandler(event){
        this.isLoading = event.detail.isLoading;
    }
    handleCancel(){
        console.log('cancel-----'+this.cancel);
        this.cancel = true;
        const cancelEvent = new CustomEvent("cancel", { detail: true });
        // Dispatches the event.
        this.dispatchEvent(cancelEvent);
    }
    get enableSubmit() {
        console.log('this.customerDescription---'+this.customerDescription);
        //if(this.customerDescription != undefined && this.customerDescription != '' && (this.allRequiredUploaded || !this.isCustomerPOA)) {
        //if(this.allRequiredUploaded || !this.isCustomerPOA) {    
            return false;
        /*} else {
            return true;
        }*/
    }

}