import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import LightningConfirm from "lightning/confirm";
import convertToActualInvoice from '@salesforce/apex/InvoiceConvertToActualController.updateInvoiceAndOracleCallout';

export default class InvoiceConvertToActual extends NavigationMixin(LightningElement) {
    //@api recordId;
    _recordId;

    @api set recordId(value) {
        debugger;
        this._recordId = value;
        console.log('recordId in setter::::: '+ this.recordId);
        this.handleConfirmClick();
        /*convertToActualInvoice({ 'invoiceId' : this.recordId })
            .then((result)=>{
                console.log('check result',result);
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
                this.showToastAlert('Error', 'error', 'Invoice convertion failed.');
                //this.closeAction();
            });
            console.log('testing:::');
            //this.closeAction();
            //window.location.reload(); 
            this.navigateToRecordPage();*/
    }
    
    async handleConfirmClick() {
        const result = await LightningConfirm.open({
            message: "Are you sure you want to convert/validate this?",
            variant: "header", // headerless
            theme: "warning",
            label: "Convert / Validate a Record"
        });

        
        if (result) {
            console.log('confirm result',result);
            convertToActualInvoice({ 'invoiceId' : this.recordId })
            .then((result)=>{
                console.log('convertToActualInvoice result',result);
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
                this.showToastAlert('Error', 'error', 'Convertion failed.');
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
            window.location.reload();
          }, 3000);
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}