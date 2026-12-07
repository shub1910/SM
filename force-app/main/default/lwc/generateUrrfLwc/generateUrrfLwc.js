import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateURRF from '@salesforce/apex/GenerateURRFLWCController.getCustomerUnitsAndGenerateURRF';

export default class GenerateUrrfLwc extends LightningElement {
    @api recordId;

    @wire(generateURRF, {'salesBookingId' : '$recordId'})
    createSPADoc({ error, data }) {
        console.log('data :::::' + data);
        if (data == 'success') {
            this.showToastAlert('success', 'URRF Generation is in process. Please check document section after a while.');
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