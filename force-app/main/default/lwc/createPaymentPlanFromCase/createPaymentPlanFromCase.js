import { LightningElement,api, track,wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import {ShowToastEvent} from 'lightning/platformShowToastEvent';
import getInitValues from '@salesforce/apex/CreatePaymentPlanFromCaseController.getInitValues';
import submitHandler from '@salesforce/apex/CreatePaymentPlanFromCaseController.submitHandler';

export default class CreatePaymentPlanFromCase extends NavigationMixin(LightningElement) {

    _recordId;
    @track isLoading = true;
    @api
    set recordId(value) {
        if (value && value !== this._recordId) {
            this._recordId = value;
            this.handleRecordIdChange();
        }
    }

    get recordId() {
        return this._recordId;
    }

    @track originalAggregatedPPs;
    @track revisedAggregatedPPs;
    @track bookingId;

    @track isdataLoaded = false;
    @track isEditableFirstTable = true;
    async handleRecordIdChange() {
        // Logic to execute when recordId becomes available
        console.log('Record ID is now:', this._recordId);
        let result = await getInitValues({recordId: this._recordId});
        console.log('result: ',result);
        if(result.selectedPaymentPlanAndItsOriginalInstallments && result.selectedPaymentPlanAndItsOriginalInstallments.length > 0 && result.selectedPaymentPlanAndItsOriginalInstallments[0].scheduledPPLineItems && result.selectedPaymentPlanAndItsOriginalInstallments[0].scheduledPPLineItems.length > 0){
            this.isEditableFirstTable = true;
            this.originalAggregatedPPs = result.selectedPaymentPlanAndItsOriginalInstallments[0].scheduledPPLineItems;
            this.revisedAggregatedPPs = result.selectedPaymentPlanAndItsOriginalInstallments[0].scheduledPPLineItems;
        }

        this.bookingId = result.bookingId;
        this.isdataLoaded = true;
        this.isLoading = false;
    }

    async updatedAggregatedPlansHandler(event){
        this.revisedAggregatedPPs = event.detail.aggregatedPPs;
        this.scheduledAggregatedLineItemsOnload = event.detail.scheduledAggregatedLineItemsOnload;
        await this.afterScheduledPlanData();
    }

    async afterScheduledPlanData(event){
        this.isLoading = true;
        let result = await submitHandler({revisedAggregatedPPs: this.revisedAggregatedPPs, recordId: this.recordId});
        console.log('result: ',result);
        this.isLoading = false;
        if(result && result == 'success'){
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Payment Plan created successfully',
                    variant: 'success',
                }),
            );
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.recordId,
                    objectApiName: 'Case',
                    actionName: 'view'
                },
            });
        }else{
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: result,
                    variant: 'error',
                }),
            );
        }
    }

    async submitHandler(){

        this.template.querySelectorAll("c-aggregated-line-items-modification-component").forEach(element => {
            element.proceedScheduledPlan();
        });
        
        
    }


}