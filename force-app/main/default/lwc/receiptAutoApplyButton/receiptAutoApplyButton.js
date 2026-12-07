import { LightningElement, api, wire,track } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import LightningConfirm from "lightning/confirm";
import autoApplyReceiptsOverCustomerUnit from '@salesforce/apex/ReceiptAutoApplyButtonController.autoApplyReceiptsOverCustomerUnit';

export default class ReceiptAutoApplyButton extends LightningElement {
    //@api recordId;
    _recordId;
   @track isProcessing = false;

    @api set recordId(value) {
        debugger;
        this._recordId = value;
        console.log('recordId in setter::::: '+ this.recordId);
        console.log('this.isProcessing>>'+this.isProcessing);
        if (this.isProcessing) {
            return;
        }
        this.isProcessing = true;
        this.handleConfirmClick();
    }
    
    async handleConfirmClick() {
        console.log('this.isProcessinghandleConfirmClick1>>'+this.isProcessing);
        const result = await LightningConfirm.open({
            message: "Are you sure you want to auto apply receipt?",
            variant: "header", // headerless
            theme: "warning",
            label: "Receipt Auto Apply"
        });
        console.log('this.isProcessinghandleConfirmClick2>>'+this.isProcessing);
        if (result) {
            console.log('confirm result', result);
            autoApplyReceiptsOverCustomerUnit({ 'customerUnitId' : this.recordId })
            .then((result)=>{
                console.log('autoApplyReceiptsOverCustomerUnit result',result);
                if(result.responseMsg == 'success'){
                    console.log('result :::::'+ result);
                    this.showToastAlert('Success', 'success', result.IdOrErrorMsg);
                } else{
                    console.log('error > ',result);
                    this.showToastAlert('Error', 'error', result.IdOrErrorMsg);
                }
            }
            ).catch((error)=>{
                console.log('error from ',error);
                this.showToastAlert('Error', 'error', 'Receipt Auto Apply failed.');
            });
            setTimeout(() => {
                this.navigateToRecordPage();
            }, 2000);
            setTimeout(() => {
                this.isProcessing = false;
            }, 3000);
        } else {
            this.closeAction();
        }
    }


    get recordId() {
        return this._recordId;
    }

    navigateToRecordPage(){
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'Customer_Unit__c',
                actionName: 'view'
            }
        });
    }

    showToastAlert(title, type, msg){
        const evt = new ShowToastEvent({
            title: title,
            message: msg,
            variant: type,
          });
          this.dispatchEvent(evt);
          setTimeout(() => {
            this.closeAction();
            //window.location.reload();
          }, 3000);
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}