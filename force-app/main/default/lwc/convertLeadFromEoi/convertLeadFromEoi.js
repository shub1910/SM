import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createSalesLead from '@salesforce/apex/EOIController.createSalesLead';

export default class ConvertLeadFromEoi extends LightningElement {

    @api recordId;
    @track showSpinner = true;

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            let eoiId = currentPageReference.state.recordId;
            if (eoiId != null && eoiId != undefined) {
                this.recordId = eoiId;
            }
        }
    }

    connectedCallback() {
        console.log('::Record Id::' + this.recordId);
        this.createSalesLead();
    }

    createSalesLead() {
        createSalesLead({ recId: this.recordId })
            .then((result) => {
                console.log(':::result::' + result);
                if (result != 'fail') {
                    this.leadId = result;
                    const event = new ShowToastEvent({
                        title: 'Success',
                        message: 'Lead created successfully',
                        variant: 'success'
                    });
                    this.dispatchEvent(event);
                    this.showSpinner = false;
                    //this.navigatetoRecordPage();
                    this.closeModal();
                } else if (result == 'fail') {
                    const event = new ShowToastEvent({
                        title: 'Error',
                        message: 'Error occurred in creating lead',
                        variant: 'error'
                    });
                    this.dispatchEvent(event);
                    this.showSpinner = false;
                    this.closeModal();
                }

            }).catch((err) => {
                console.log('::Error Occurred::' + JSON.stringify(err));
            });
    }

    closeModal() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    navigatetoRecordPage() {
        window.open("/lightning/r/Lead/" + this.leadId + "/view", "_self");
    }

}