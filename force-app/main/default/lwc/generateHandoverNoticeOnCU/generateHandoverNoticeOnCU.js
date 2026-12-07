import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateHandoverNotice from '@salesforce/apex/HandoverNoticeController.generateHandoverNoticeCU';

export default class GenerateHandoverNoticeOnCU extends LightningElement { 
    @api recordId;
    @api stopSpinner = false;

    @wire(generateHandoverNotice, {'CUId' : '$recordId'})
    createHandoverNotice({ error, data }) {
        console.log('data :::::' + data);
        if (data == 'success') {
            this.showToastAlert('success', 'Notice Generation is in process. Please check document section after a while.');
        } else { //if (error) {
            this.showToastAlert('error', 'Notice Generation failed.');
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