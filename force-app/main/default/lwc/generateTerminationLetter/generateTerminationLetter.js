import { LightningElement,api, track } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateRemedyNotice from '@salesforce/apex/GenerateTerminationLetter.generateTerminationLetter';
import getCustomerUnitId from '@salesforce/apex/GenerateTerminationLetter.getCustomerUnitId';

export default class GenerateRemedyNotice extends LightningElement {

    //@api recordId;
    //@api stopSpinner = false;
     _recordId;
    @track isLoading = false;
    
    
    @api
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        this._recordId = value;
        if (value) {
            console.log('recordId available:', value);
            this.loadCustomerUnit(value);
            //this.generateAgreement();
        }
    }

    async loadCustomerUnit(recordId){
    try{
        this.isLoading = true;

        const cuId = await getCustomerUnitId({ recordId });
            console.log('recordId available:', cuId);

        if(!cuId){
            this.showToastAlert('error', 'Customer Unit not found for this record.');
            this.closeAction();
            return;
        }

        this.generateAgreement(cuId);

    } catch(error){
        this.showToastAlert('error', 'Error fetching Customer Unit.');
        this.closeAction();
    }
}

    
    async generateAgreement(cuId) {
        try {
            console.log('cuu ' + cuId);
            this.isLoading = true;
            const result = await generateRemedyNotice({ customerUnitId: cuId });
            console.log('generateremedy result:', result);

            if (result === 'success') {
            this.showToastAlert('success', 'Termination Notice Generation is in process. Please check document section after a while.');
            } else {
            this.showToastAlert('error', 'Termination Notice Generation failed.');
            }
        } catch (error) {
            console.error('Error generating Termination Notice:', error);
            this.showToastAlert('error', 'An unexpected error occurred.');
        } finally {
            this.isLoading = false;
            this.closeAction();
        }
    }

   /* @wire(generateRemedyNotice, {'customerUnitId' : '$recordId'})
    createSPADoc({ error, data }) {
        console.log('data :::::' + data);
        if (data) {
            this.stopSpinner = true;
            this.showToastAlert('success', 'Remedy Notice Generation is in process. Please check document section after a while.');
        } else if (error) {
            this.stopSpinner = true;
            this.showToastAlert('error', 'Remedy Notice Generation failed.');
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