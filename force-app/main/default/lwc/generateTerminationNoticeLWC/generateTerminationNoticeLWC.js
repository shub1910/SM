import { LightningElement,api,wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateGenerateTerminationNotice from '@salesforce/apex/GenerateTerminationNotice.generateGenerateTerminationNotice';
export default class GenerateTerminationNoticeLWC extends LightningElement {

    @api recordId;
    @api stopSpinner = false;

    @wire(generateGenerateTerminationNotice, {'customerUnitId' : '$recordId'})
    createSPADoc({ error, data }) {
        console.log('data :::::' + data);
        if (data) {
            this.stopSpinner = true;
            this.showToastAlert('success', 'Termination Notice Generation is in process. Please check document section after a while.');
        } else if (error) {
            this.stopSpinner = true;
            this.showToastAlert('error', 'Termination Notice Generation failed.');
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