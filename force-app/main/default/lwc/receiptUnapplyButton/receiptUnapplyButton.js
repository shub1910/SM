import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import LightningConfirm from "lightning/confirm";
import autoApplyReceiptsOverCustomerUnit from '@salesforce/apex/ReceiptAutoUnapplyButtonController.autoApplyReceiptsOverCustomerUnit';

export default class ReceiptUnapplyButton extends LightningElement {
    _recordId;

    @api set recordId(value) {
        debugger;
        this._recordId = value;
        console.log('recordId in setter::::: '+ this.recordId);
        this.handleConfirmClick();
    }
    
    async handleConfirmClick() {
        const result = await LightningConfirm.open({
            message: "Are you sure you want to un apply receipt?",
            variant: "header", // headerless
            theme: "warning",
            label: "Receipt Auto Apply"
        });

        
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