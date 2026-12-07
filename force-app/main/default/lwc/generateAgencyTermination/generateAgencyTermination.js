import { api, wire , LightningElement } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import generateTermination from '@salesforce/apex/GenerateAgencyTerminationController.generateTerminationNotice';

export default class GenerateAgencyTermination extends LightningElement {
        @api recordId;
        @api stopSpinner = false;
    
        @wire(generateTermination, {'agencyId' : '$recordId'})
        createTerminationDoc({ error, data }) {
            console.log('data :::::' + data);
            if (data) {
                if(data === 'registrationError'){
                    this.showToastAlert('Error', 'Please check the agnecy status should be Active.', 'Error');
                }
                if(data === 'success'){
                    this.stopSpinner = true;
                    this.showToastAlert('Success', 'Termination Notice Generation is in process. Please check document section after a 2 mins.', 'Success');
                }
                
            } else if (error) {
                this.stopSpinner = true;
                this.showToastAlert('Error', 'Termination Notice Generation failed.', 'Error');
                this.closeAction();
            }
            this.closeAction();
        }
    
    
        showToastAlert(title, message, variant) {
            const event = new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            });
            this.dispatchEvent(event);
        }
    
        closeAction() {
            this.dispatchEvent(new CloseActionScreenEvent());
         }
    }