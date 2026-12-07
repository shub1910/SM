import { LightningElement,track,wire,api } from 'lwc';
import createCase from '@salesforce/apex/CustomerDetailsSrController.createCaseForDelayInHandover';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { NavigationMixin } from 'lightning/navigation';

export default class CustomerDelayHandover extends NavigationMixin(LightningElement){

    @track description = '';
    @track isCustomerPOA = false;
    customerDescription = '';
    @track isLoading=false;
    @api doclist = [];
    @api accId;
    @api doclistCocd = [];
    @api caseId;
    @api requestType;
    @track status;
    @track caseSuccessMessage;
    @api customerUnit;
    isCustomerPOA = false;
    allRequiredUploaded = false;
    cancel = false;
    @track mapSafeToSubmit = new Map();

    handleDescription(event){

        this.customerDescription = event.target.value;

    }

    isCustomerPOAHandler(event){
        this.isCustomerPOA = event.detail.checked;
        console.log('this.doclistCocd ONE ::::: '+ JSON.stringify(this.doclistCocd));
        let tempList = JSON.parse(JSON.stringify(this.doclistCocd));
        tempList.forEach((rec)=>{
            if(rec.docName === 'Customer POA'){
                rec.required = event.detail.checked;
            }
        });
        this.doclistCocd = tempList;
    }
    saveCase(event){
        this.isLoading = true;
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        console.log('uploadDocComp.getStatus() :::: '+ JSON.stringify(uploadDocComp.getStatus()));
        const isValid = true;
        this.mapSafeToSubmit.forEach((rec)=>{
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
        if (uploadDocComp && isValid) {
            let obj = uploadDocComp.getStatus();
            console.log('uploadDocComp.getStatus() :::: '+ uploadDocComp.getStatus());
            obj.docList.forEach(obj => {
                obj.documentId = obj.document__c;
            });
            if(obj.allRequiredUploaded) {
                console.log(console.log('---||| ' ,event.target.name));
                if(event.target.name == 'Submit'){
                    this.status = 'Submitted';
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
                            
                            this.navigatingToCase();
                            //this.successNotification();
                            this.isLoading = false;
                            this.showToast('Success',this.caseSuccessMessage,'success');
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
        this.mapSafeToSubmit.set(event.detail.cdId, event.detail );
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if(obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        console.log('uploadDocComp.getStatus() :::: '+ JSON.stringify(uploadDocComp.getStatus()));
        this.doclistCocd = uploadDocComp.getStatus().docList;
    }
    handleAddToMap(event){
        this.mapSafeToSubmit.set(event.detail.cdId, event.detail.cdId );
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
        //if(this.customerDescription != undefined && this.customerDescription != '' && this.allRequiredUploaded) {
        //if(this.allRequiredUploaded || !this.isCustomerPOA) {  
            return false;
        /*} else {
            return true;
        }*/
    }

}