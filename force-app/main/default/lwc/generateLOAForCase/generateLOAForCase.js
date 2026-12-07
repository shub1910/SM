import { LightningElement,api,wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generatLOA from '@salesforce/apex/GenerateLOAForCaseController.getCustomerUnitsAndGeneratLOAC';
export default class GenerateLOAForCase extends LightningElement {
    @api recordId;
    @api stopSpinner = false;

    @wire(generatLOA, {'caseId' : '$recordId'})
    createSPADoc({ error, data }) {
        console.log('data :::::' + data);
        if (data) {
            this.stopSpinner = true;
            this.showToastAlert('success', 'LOA Generation is in process. Please check document section after a while.');
        } else if (error) {
            this.stopSpinner = true;
            this.showToastAlert('error', 'LOA Generation failed.');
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