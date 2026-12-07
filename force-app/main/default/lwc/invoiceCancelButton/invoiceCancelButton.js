import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import LightningConfirm from "lightning/confirm";
import cancelInvoice from '@salesforce/apex/InvoiceCancellationController.cancelInvoice';

export default class InvoiceCancelButton extends NavigationMixin(LightningElement) {
    _recordId;

    @api set recordId(value) {
        debugger;
        this._recordId = value;
        console.log('recordId in setter::::: '+ this.recordId);
        this.handleConfirmClick();
    }
    
    async handleConfirmClick() {
        const result = await LightningConfirm.open({
            message: "Are you sure you want to cancel invoice?",
            variant: "header", // headerless
            theme: "warning",
            label: "Invoice Cancellation"
        });

        
        if (result) {
            console.log('confirm result',result);
            cancelInvoice({ 'invoiceId' : this.recordId })
            .then((result)=>{
                console.log('cancelInvoice result', result);
                if(result.responseMsg == 'success'){
                    console.log('success result :::::'+ result);
                    this.showToastAlert('Success', 'success', result.IdOrErrorMsg);
                } else{
                    console.log('Error result :::::'+ result);
                    this.showToastAlert('Error', 'error', result.IdOrErrorMsg);
                }
            }
            ).catch((error)=>{
                console.log('error from ',error);
                this.showToastAlert('Error', 'error', 'Invoice cancellation failed.');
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
        console.log('Inside navigateToRecordPage :::::');
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'Invoice__c',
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
          console.log('Before Dispatch :::::');
          this.dispatchEvent(evt);
          console.log('After Dispatch new10:::::');
          setTimeout(() => {
            window.location.reload();
          }, 3000);
          
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}