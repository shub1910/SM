import { LightningElement,api,track,wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateUnderTakingLetter from '@salesforce/apex/GenerateUnderTakingLetterForCase.generateUnderTakingLetter';
import updateLOUField from '@salesforce/apex/GenerateUnderTakingLetterForCase.updateLOUField';

export default class GenerateUnderTakingLetterForCaseLwc extends LightningElement {
    @api recordId;
    @api stopSpinner = false;

    @wire(generateUnderTakingLetter, {'caseId' : '$recordId'})
    createSPADoc({ error, data }) {
        console.log('data :::::' + data);
        if (data) {
            this.stopSpinner = true;
            this.showToastAlert('success', 'Undertaking Letter Generation is in process. Please check document section after 2 mins.');

            updateLOUField({'cseId' : this.recordId});
            
        } else if (error) {
            this.stopSpinner = true;
            this.showToastAlert('error', 'Undertaking Letter Generation failed.');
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