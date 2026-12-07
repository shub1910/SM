import { LightningElement,api,track,wire} from 'lwc';
import {CloseActionScreenEvent} from "lightning/actions";
import {ShowToastEvent} from 'lightning/platformShowToastEvent';
import getAggregatedLineItems from '@salesforce/apex/createSRForAOPTController.getAggregatedLineItems';
import finalApproveOrRejectProcessControllerHandler from '@salesforce/apex/createSRForAOPTController.finalApproveOrRejectProcessControllerHandler';
import { loadStyle } from 'lightning/platformResourceLoader';
import customStyles from '@salesforce/resourceUrl/customStyles';
export default class CaseManageApprovalComponent extends LightningElement {
    @api recordId;
    @track isLoading = true;
    @track approvalRecordDetails;
    @track recordFound = true;
    parameter
    originalPaymentLineItems = [];
    revisedPaymentLineItems = [];
    isEditable = false;
    remarksModal = false;
    isApproveRemarks = false;
    isRejectRemarks = false;
    approveValue = '';
    rejectValue = '';
    @wire(getAggregatedLineItems, {caseId: '$recordId'}) 
    PaymentPlanLineItems(par) {
        this.parameter = par;
        let {data , error} = par;
        console.log('getAggregatedLineItems inside iff');
        this.approvalRecordDetails = data;
        console.log('this.approvalRecordDetails ==> ' , JSON.stringify(this.approvalRecordDetails));
        //document.querySelectorAll(".slds-modal__container")[0].style.minWidth = "80rem";
        if(this.approvalRecordDetails != null){
            this.recordFound = true;
        }else{
            this.recordFound = false;
        }
        this.isLoading = false;
    }
    connectedCallback() {
        loadStyle(this, customStyles)
            .then(() => {
                console.log('Styles loaded successfully');
            })
            .catch(error => {
                console.error('Error loading styles', error);
            });
    }
    approvedRejectedRemarksHandler(event){
        if(event.target.name.includes('Approve')){
            this.approveValue = event.target.value;
            let correctionRemarksCmp = this.template.querySelector(".approve");
            correctionRemarksCmp.setCustomValidity("");
            correctionRemarksCmp.reportValidity();
        }else if(event.target.name.includes('Reject')){
            this.rejectValue =  event.target.value;
            let correctionRemarksCmp = this.template.querySelector(".reject");
            correctionRemarksCmp.setCustomValidity("");
            correctionRemarksCmp.reportValidity();
        }
        /* this.approveValue = event.target.name.includes('Approve') ? event.target.value : '';
        this.rejectValue = event.target.name.includes('Reject') ? event.target.value : ''; */
        console.log('approve value ==> ' , this.approveValue);
        console.log('reject value ==> ' , this.rejectValue);
    }
    proceedScheduledPlanApproveOrReject(event){
        console.log(event.target.name);
        this.remarksModal = true;
        this.isApproveRemarks = event.target.name.includes('Approve') ? true : false;
        this.isRejectRemarks = event.target.name.includes('Reject') ? true : false;
    }
    finalApproveOrRejectHandler(event){
        if(event.target.name.includes('Approve')){
            this.finalApproveOrRejectProcessHandler('Approve' , this.approveValue);
        }else if(event.target.name.includes('Reject')){
            this.finalApproveOrRejectProcessHandler('Reject' , this.rejectValue);
        }
    }
    finalApproveOrRejectProcessHandler(action, comment) {
        let isValid = false;
        if (action.includes('Approve')) {
            if (comment) {
                isValid = true;
            } else {
                let correctionRemarksCmp = this.template.querySelector(".approve");
                correctionRemarksCmp.setCustomValidity("Remark is required");
                correctionRemarksCmp.reportValidity();
                isValid = false;
            }
        } else if (action.includes('Reject')) {
            if (comment) {
                isValid = true;
            } else {
                let correctionRemarksCmp = this.template.querySelector(".reject");
                correctionRemarksCmp.setCustomValidity("Remark is required");
                correctionRemarksCmp.reportValidity();
                isValid = false;
            }
        }
        
        if (isValid) {
            this.isLoading = true;
            finalApproveOrRejectProcessControllerHandler({ action: action, comment: comment, caseId: this.recordId })
                .then(result => {
                    this.showToast('Success', result, 'success');
                    this.isLoading = false;
                    this.dispatchEvent(new CloseActionScreenEvent());
                    window.location.href = '/' + this.recordId;
                })
                .catch(error => {
                    this.isLoading = false;
                    this.showToast('Error', error.body.message, 'error');
                    this.dispatchEvent(new CloseActionScreenEvent());
                    window.location.href = '/' + this.recordId;
                });
        } else {
            console.log('finalApproveOrRejectProcessHandler ==> ', isValid);
        }
    }
    
    closeHandler(){
        this.dispatchEvent(new CloseActionScreenEvent());
    }
    closeModal(){
        this.remarksModal = false;
    }
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title,message,variant,mode : 'dismissible'})
        );
    }
}