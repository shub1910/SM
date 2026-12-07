import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateSPA from '@salesforce/apex/GenerateSPAForCaseController.getCustomerUnitsAndGenerateSPA';
export default class GenerateSPAForCase extends LightningElement {
    @api recordId;
    @api stopSpinner = false;

    @wire(generateSPA, {'caseId' : '$recordId'})
    createSPADoc({ error, data }) {
        console.log('data :::::' + data);
        if (data) {
            this.stopSpinner = true;
            this.showToastAlert('success', 'SPA Generation is in process. Please check document section after 2 minutes.');
        } else if (error) {
            this.stopSpinner = true;
            this.showToastAlert('error', 'SPA Generation failed.');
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