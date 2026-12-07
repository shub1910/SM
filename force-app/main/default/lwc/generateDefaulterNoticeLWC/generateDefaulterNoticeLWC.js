import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateDefaulterNotice from '@salesforce/apex/DefaulterNoticeLWCController.getCustomerUnitsAndGenerateNotice';

export default class GenerateDefaulterNoticeLWC extends LightningElement {
    @api recordId;
    @api stopSpinner = false;

    @wire(generateDefaulterNotice, {'callingListId' : '$recordId'})
    createDefaulterDoc({ error, data }) {
        console.log('data :::::' + data);
        if (data) {
            this.stopSpinner = true;
            this.showToastAlert('success', 'Defaulter Notice Generation is in process. Please check document section after a while.');
        } else if (error) {
            this.stopSpinner = true;
            this.showToastAlert('error', 'Defaulter Generation failed.');
            this.closeAction();
        }
        this.closeAction();
    }

    showToastAlert(type, msg){
        const evt = new ShowToastEvent({
            message: msg,
            variant: type,
          });
          this.dispatchEvent(evt);
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
     }
}