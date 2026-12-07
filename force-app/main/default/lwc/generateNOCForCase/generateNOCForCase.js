import { LightningElement,api,wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateNOC from '@salesforce/apex/GenerateNOCForCaseController.getCustomerUnitsAndGenerateNOC';
export default class GenerateNOCForCase extends LightningElement {
    @api recordId;
    @api stopSpinner = false;
    initialized = false;

    renderedCallback() {
        if (!this.initialized) {
            this.initialized = true;
            // Delay to ensure recordId is set
            setTimeout(() => {
                if (this.recordId) {
                    console.log('recordId is:', this.recordId);
                    this.createNOCDoc();
                } else {
                    console.error('recordId still undefined in setTimeout.');
                    this.showToastAlert('Error', 'Missing record Id. Cannot generate SPA.', 'error');
                    this.stopSpinner = true;
                    this.closeAction();
                }
            }, 300); // You can increase this to 200-300ms if needed
        }
    }

    createNOCDoc() {
        this.stopSpinner = false;
        generateNOC({ caseId: this.recordId })
            .then(data => {
                console.log('data ::::: ' + data);

                if (data === 'InvoiceAmountPending') {
                    this.stopSpinner = true;
                    this.showToastAlert('Error', 'NOC Due Amount should be paid.');
                } else if (data === 'success') {
                    this.stopSpinner = true;
                    this.showToastAlert('Success', 'NOC Generation is in process. Please check document section after 2 mins.');
                }

                this.closeAction();
            })
            .catch(error => {
                console.error('Error:', error);
                this.stopSpinner = true;
                this.showToastAlert('Error', 'NOC Generation failed.');
                this.closeAction();
            });
    }

    /*@wire(generateNOC, {'caseId' : '$recordId'})
    createSPADoc({ error, data }) {
        console.log('data :::::' + data);
        if (data) {
            if(data=='InvoiceAmountPending'){
                this.stopSpinner = true;
                this.showToastAlert('Error', 'NOC Due Amount should be paid.');
            }else if(data=='success') {
                this.stopSpinner = true;
                this.showToastAlert('success', 'NOC Generation is in process. Please check document section after 2 mins.');
            }
           
        } else if (error) {
            this.stopSpinner = true;
            this.showToastAlert('error', 'NOC Generation failed.');
            this.closeAction();
        }
        this.closeAction();
    }*/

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