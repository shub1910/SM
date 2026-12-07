import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateURRF from '@salesforce/apex/GenerateURRFForCaseLWCController.getCustomerUnitsAndGenerateURRF';



export default class GenerateUrrfForCase extends LightningElement {
    @api recordId;

    @wire(generateURRF, {'caseId' : '$recordId'})
    createSPADoc({ error, data }) {
        console.log('data :::::' + data);
        if (data == 'success') {
            this.showToastAlert('success', 'URRF Generation is in process. Please check document section after 2 minutes.');
        } else { //if (error) {
            this.showToastAlert('error', 'URRF Generation failed.');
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