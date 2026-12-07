import { LightningElement, api, wire, track } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getProjectPlans from '@salesforce/apex/MarkMilestoneCompleteLwcController.getProjectPlans';
import getPaymentScheduleForPaymentPlan from '@salesforce/apex/MarkMilestoneCompleteLwcController.getPaymentScheduleForPaymentPlan';
import updatePaymentSchedulesDate from '@salesforce/apex/MarkMilestoneCompleteLwcController.updatePaymentSchedulesDate';
import getUniqueMilestonesForTheBuilding from '@salesforce/apex/MarkMilestoneCompleteLwcController.getUniqueMilestonesForTheBuilding';
import getUniqueMilestonesForTheProject from '@salesforce/apex/MarkMilestoneCompleteLwcController.getUniqueMilestonesForTheProject';
import updatePaymentSchedules from '@salesforce/apex/MarkMilestoneCompleteLwcController.updatePaymentSchedules';
export default class MarkMilestoneCompleteLwc extends LightningElement {
    @api recordId;
    @track projectPlanOptions = [];
    @track showSpinner = false;
    @track showDetails = false;
    @track lstPaymentSchedules = [];
    @track paymentSchedulesToUpdate = [];
    selectedProjectPlan;
    disableSubmit =true;
    showMessage = false;

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            let buildingId = currentPageReference.state.recordId;
            if (buildingId != null && buildingId != undefined) {
                this.recordId = buildingId;
            }
        }
    }

    connectedCallback() {
        console.log('::building Id::' + this.recordId);
        this.getProjectPlans();
        //below method added by rahul salunke
        this.getUniqueMilestonesForTheBuilding();
        this.getUniqueMilestonesForTheProject();
    }
    //Added by rahul start here
    @track listOfConstrustionBasedPaymentSchedules = [];
    @track listOfConstrustionBasedOtherChargesPaymentSchedules = [];
    @track OtherChargespaymentMilestoneArray = [];
    @track paymentMilestoneArray = [];
    getUniqueMilestonesForTheBuilding(){
        getUniqueMilestonesForTheBuilding({buildingId : this.recordId}).then(result =>{
            this.listOfConstrustionBasedPaymentSchedules = result;
            if(this.listOfConstrustionBasedPaymentSchedules != null){
                this.processPaymentSchedules(this.listOfConstrustionBasedPaymentSchedules);
            }
        }).catch(error =>{
            console.log('getUniqueMilestonesForTheBuilding ==> error ==>', error);
        })
    }

    getUniqueMilestonesForTheProject(){
        getUniqueMilestonesForTheProject({buildingId : this.recordId}).then(result =>{
            this.listOfConstrustionBasedOtherChargesPaymentSchedules = result;
            if(this.listOfConstrustionBasedOtherChargesPaymentSchedules != null){
                this.processOtherChargesPaymentSchedules(this.listOfConstrustionBasedOtherChargesPaymentSchedules);
            }
        }).catch(error =>{
            console.log('getUniqueMilestonesForTheProject ==> error ==>', error);
        })
    }

    processPaymentSchedules(paymentSchedules) {
        const paymentMilestoneMap = new Map();
        paymentSchedules.forEach(schedule => {
            const milestoneId = schedule.Payment_Milestone__c;
            if (!paymentMilestoneMap.has(milestoneId)) {
                paymentMilestoneMap.set(milestoneId, {
                    milestoneEvent: schedule.Payment_Milestone__r.Milestone_Event__c,
                    date : schedule.Date__c
                });
            }
        });
        this.paymentMilestoneArray = Array.from(paymentMilestoneMap.entries()).map(([key, value]) => {
            return { Id: key, ...value };
        });
        console.log('this.paymentMilestoneMap ==> ' , this.paymentMilestoneArray);
    }

    processOtherChargesPaymentSchedules(paymentSchedules) {
        const paymentMilestoneMap = new Map();
        paymentSchedules.forEach(schedule => {
            const milestoneId = schedule.Payment_Milestone__c;
            if (!paymentMilestoneMap.has(milestoneId)) {
                paymentMilestoneMap.set(milestoneId, {
                    milestoneEvent: schedule.Payment_Milestone__r.Milestone_Event__c,
                    date : schedule.Date__c
                });
            }
        });
        this.OtherChargespaymentMilestoneArray = Array.from(paymentMilestoneMap.entries()).map(([key, value]) => {
            return { Id: key, ...value };
        });
        console.log('this.paymentMilestoneMap ==> ' , JSON.stringify(this.OtherChargespaymentMilestoneArray));
    }

    handleCompletionDateChange(event){
        console.log('milestone Id ==> ' , event.currentTarget.dataset.id);
        const milestoneId = event.currentTarget.dataset.id;
        console.log('selected date is ==> ' , event.target.value);
        this.listOfConstrustionBasedPaymentSchedules.filter((paySchedule) =>{
            if(paySchedule.Payment_Milestone__c == milestoneId){
                paySchedule.Date__c =  event.target.value;//Date.parse(new Date(event.target.value));
            }
        })
        console.log('this.listOfConstrustionBasedPaymentSchedules ==> ' , JSON.stringify(this.listOfConstrustionBasedPaymentSchedules));
    }

    handleOtherChargeCompletionDateChange(event){
        console.log('milestone Id ==> ' , event.currentTarget.dataset.id);
        const milestoneId = event.currentTarget.dataset.id;
        console.log('selected date is ==> ' , event.target.value);
        this.listOfConstrustionBasedOtherChargesPaymentSchedules.filter((paySchedule) =>{
            if(paySchedule.Payment_Milestone__c == milestoneId){
                paySchedule.Date__c =  event.target.value;//Date.parse(new Date(event.target.value));
            }
        })
        console.log('this.listOfConstrustionBasedPaymentSchedules ==> ' , JSON.stringify(this.listOfConstrustionBasedPaymentSchedules));
    }

    //Added by rahul end here
    getProjectPlans() {
        getProjectPlans({ 'buildingId': this.recordId })
            .then((result) => {
                console.log('::result::' + JSON.stringify(result));
                let projectOptions = [];
                for (var i = 0; i < result.length; i++) {
                    projectOptions.push({ 'label': result[i].Name, 'value': result[i].Id });
                }
                this.projectPlanOptions = projectOptions;
            }).catch((err) => {
                console.log('::Error::' + JSON.stringify(err));
            });
    }

    handleOptionChange(event) {
        this.selectedProjectPlan = event.target.value;
        console.log('=====Slected project plan==>' + this.selectedProjectPlan);
    }

    viewDetails() {
        this.showDetails = true;
        this.getPaymentSchedules();
    }

    getPaymentSchedules() {
        getPaymentScheduleForPaymentPlan({ 'projectPlanId': this.selectedProjectPlan })
            .then(result => {
                console.log('payment schedules >>>>>>' );
                if(result.length >0){
                    this.lstPaymentSchedules = result;
                    this.showMessage = false;
                }else{
                    this.showMessage = true;
                }
                
            })
            .catch(err => {
                console.log(':::Error::' + JSON.stringify(err));
            });
    }

    handleDateChange(event) {
        console.log('Check date>> ' + event.detail.value);
        if(event.detail.value !== null){
            let indx = null;
            for(let i=0; i < this.paymentSchedulesToUpdate.length; i++){
                if(event.target.dataset.id == this.paymentSchedulesToUpdate[i]['Id']){
                    indx = i;
                }
            }
            if(indx != null){
                this.paymentSchedulesToUpdate[indx]['Date__c'] = event.detail.value;
            }else{
                console.log('Inside else');
                let rec ={};
                rec['Id'] = event.target.dataset.id;
                rec['Date__c'] = event.target.value;
                rec['Payment_Milestone__r.Milestone_Event__c'] = event.target.dataset.milestone;
                console.log('Check milestone ',rec['Milestone_Event__c']);
                this.paymentSchedulesToUpdate.push(rec);
            }
        }else if(event.detail.value == null){
            let indx = null;
            for(let i=0; i < this.paymentSchedulesToUpdate.length; i++){
                if(event.target.dataset.id == this.paymentSchedulesToUpdate[i]['Id']){
                    indx = i;
                }
            }
            if(indx != null) this.paymentSchedulesToUpdate.splice(indx, 1);
        }
        this.disableSubmit = this.paymentSchedulesToUpdate.length == 0 ? true : false;
    }

    handleSave() {
        console.log('this.paymentMilestoneMap => ' , JSON.stringify(this.OtherChargespaymentMilestoneArray));
        this.showSpinner = true;
        updatePaymentSchedules({paymentSchedules : this.listOfConstrustionBasedPaymentSchedules , buildingId : this.recordId, otherChargePaymentSchedules : this.listOfConstrustionBasedOtherChargesPaymentSchedules}).then(result =>{
            if(result == 'success'){
                const event = new ShowToastEvent({
                    title: 'Success',
                    message: 'Payment Schedule updated Successfully',
                    variant: 'success'
                });
                this.dispatchEvent(event);
                this.showSpinner = false;
                this.closeModal();
            }
        }).catch((error)=>{
            console.log('Error ', error);
                const event = new ShowToastEvent({
                    title: 'Error',
                    message: error.body.message,
                    variant: 'success'
                });
                this.dispatchEvent(event);
                this.showSpinner = false;
                this.closeModal();
        });
    }

    closeModal() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
   
}