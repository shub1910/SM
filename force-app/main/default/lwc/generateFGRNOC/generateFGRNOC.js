import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateFGRNOC from '@salesforce/apex/GenerateFGRNOCController.getCustomerUnitsAndGenerateFGRNOC';

export default class GenerateFGRNOC extends LightningElement {
    
   // @api recordId;
    //@api stopSpinner = false;

     @api
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        this._recordId = value;
        if (value) {
            console.log('recordId available:', value);
            this.generateFGRNOCAgreement();
        }
    }

 async generateFGRNOCAgreement() {
        try {
           /* this.isLoading = true; */
            const result = await generateFGRNOC({ salesBookingId: this.recordId });
            console.log('generateFGRNOC result:', result);

   
        if (result == 'success') {
            this.showToastAlert('success', 'FGR-NOC Generation is in process. Please check FGR document section after a while.');
        } else { //if (error) {
            this.showToastAlert('error', 'FGR-NOC Generation failed.');
            this.closeAction();
         }
        }
        catch(error) {
            console.error('Error generating FGR Agreement:', error);
            this.showToastAlert('error', 'An unexpected error occurred.');
        } finally {
           // this.isLoading = false;
            this.closeAction();
        }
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