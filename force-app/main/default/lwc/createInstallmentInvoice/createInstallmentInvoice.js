import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import LightningConfirm from "lightning/confirm";
import ProfromaInvoiveCreationFromInstallment from '@salesforce/apex/CreateInvoiceController.ProfromaInvoiveCreationFromInstallment';

export default class CreateInstallmentInvoice extends NavigationMixin(LightningElement) {

    _recordId;

    @api set recordId(value) {
        debugger;
        this._recordId = value;
        console.log('recordId in setter::::: '+ this.recordId);
        this.handleConfirmClick();
    }
    // connectedCallBack(){
    //     debugger;
    //     console.log('recordId in setter::::: '+ this.recordId);
    //     this.handleConfirmClick();
    // }
    
    async handleConfirmClick() {
        const result = await LightningConfirm.open({
            message: "Are you sure you want to Create Invoice for this Installment?",
            variant: "header", // headerless
            theme: "warning",
            label: "Create Invoice"
        });
 
        if (result) {
            console.log('confirm result', result);
            ProfromaInvoiveCreationFromInstallment({PaymentLineItemId : this.recordId })
            .then((result)=>{
                console.log('ProfromaInvoiveCreationFromInstallment result',result);
                if(result.responseMsg == 'success'){
                    console.log('result :::::'+ result);
                    console.log('result.recId :::::'+ result.recId);
                    this.showToastAlert('Success', 'success', result.IdOrErrorMsg);
                    if(result.recId != null && result.recId != '' && result.recId != undefined){
                        this.navigateToRecordPage(result.recId);
                    }
                } else{
                    console.log('error > ',result);
                    this.showToastAlert('Error', 'error', result.IdOrErrorMsg);
                }
            }
            ).catch((error)=>{
                console.log('error from ',error);
                this.showToastAlert('Error', 'error', 'Invoice Creation Failed.');
            });
            
        } else {
            this.closeAction();
        }
    }


    get recordId() {
        return this._recordId;
    }

    navigateToRecordPage(recordId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: 'Invoice__c', // e.g., 'Invoice__c'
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