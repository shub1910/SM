import { LightningElement , wire } from 'lwc';
import getAllPaymentPlan from '@salesforce/apex/PaymentPlanCreationController.returnAllInProgressPaymentPlan';
import submitForApproval from '@salesforce/apex/PaymentPlanCreationController.submitRecordsForApproval';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';


export default class InProgressPaymentPlans extends NavigationMixin(LightningElement) {
    showSpinner;
    data;
    filteredList;
    isChecked = false;
    selectedList = [];
    isSubmitForApprovalDisabled = true;


    connectedCallback() {
        this.showSpinner = true;
        getAllPaymentPlan()
            .then(result => {
                this.data = result.map(item => {
                    return {
                        ...item,
                        type: item.DP_Plan__c ? 'DLD Plan' : 'Payment Plan'
                    };
                });
                this.filteredList = this.data;
            })
            .catch(error => {
                console.error('Error fetching payment plans:', error);
            })
            .finally(() => {
                this.showSpinner = false;
            });
    }
    

    checkAllCheckBox(){
        this.isChecked = !this.isChecked;
        if(this.isChecked){
            this.filteredList = this.data;
            this.filteredList.forEach(element => {
                this.selectedList.push(element.Id);
            });
            this.isSubmitForApprovalDisabled = false;
        }
        else{
            this.isSubmitForApprovalDisabled = true;
            this.selectedList = [];
        }
    }

    handleRowSelection(event){
        var selectedColumn = event.target.name;
        //console.log(JSON.stringify(event.detail.checked));
        
        //console.log(JSON.stringify(this.filteredList[selectedColumn]));

        if(event.detail.checked)
            this.selectedList.push(this.filteredList[selectedColumn].Id);
        else{
            const index = this.selectedList.indexOf(this.filteredList[selectedColumn].Id);
            if (index > -1) { 
                this.selectedList.splice(index, 1);
            }
        }

        if(this.selectedList.length > 0)
            this.isSubmitForApprovalDisabled = false;
        else 
            this.isSubmitForApprovalDisabled = true;
        
    }

    // handlebuildingChange(event){
    //     console.log(event.detail.recordId);
    //     if(event.detail.recordId){
    //         let tempSet = new Set();
    //         this.filteredList = this.data.filter(item=> {
    //             if(!tempSet.has(item.id)) {
    //                 if (!item === undefined || item.Building__c != event.detail.recordId) {
    //                     return false;
    //                 }
    //                 tempSet.add(item.id);
    //                 return true;
    //             }
    //         });
    //     }
    //     else{
    //         this.filteredList = this.data;
    //     }
    // }
    
    handlebuildingChange(event) {
        const buildingId = event.detail.recordId;
        console.log(buildingId);

        if (buildingId) {
            this.filteredList = this.data.filter(item => 
                item && item.Building__c === buildingId
            );
        } else {
            this.filteredList = this.data;
        }
    }

    handleSubmission(){
        this.showSpinner = true;
        submitForApproval({
            recordIds : this.selectedList
        }).then(result => {
            if(result == 'SUCCESS'){
                const event = new ShowToastEvent({
                    title: 'SUCCESS',
                    message: 'Successfully Submitted for Approval',
                    variant: 'success',

                });
                this.dispatchEvent(event);
            }else{
                const event = new ShowToastEvent({
                    title: 'Error',
                    message: 'Please Contact Sytem Admin',
                    variant: 'error',

                });
                this.dispatchEvent(event);
            }
            this.connectedCallback();
        }).catch(error=>{
                const event = new ShowToastEvent({
                    title: 'Error',
                    message: 'Please Contact Sytem Admin',
                    variant: 'error',

                });
                this.dispatchEvent(event);
            console.error(error);
        }).finally(final=>{
            this.showSpinner = false;
        })
    }

    navigateToRecord(event){
        const recordId = event.currentTarget.dataset.id;
    
        this[NavigationMixin.GenerateUrl]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                actionName: 'view'
            }
        }).then(url => {
            window.open(url);
        });
    }
    
}