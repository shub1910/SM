import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { updateRecord } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import LEAD_OBJECT from "@salesforce/schema/Lead";
import { CloseActionScreenEvent } from 'lightning/actions';
import NAME_FIELD from '@salesforce/schema/Lead.Status';
import ID_FIELD from '@salesforce/schema/Lead.Id';
import STATUS_FIELD from '@salesforce/schema/Lead.Lead_Sub_Status__c';
import getLead from '@salesforce/apex/LeadRecordController.getLead';

export default class UpdateLeadStatus extends LightningElement {

    @api recordId;
    @track isLoading = false;
    updatedLeadId;

    @wire(getLead, { recordId: '$recordId' })
    lead({ data, error }) {
        if (data)
            console.log('error', JSON.stringify(data));
        //this.renderedCallbacks();
        else
            console.log('error', JSON.stringify(error));
    }

    @track statusOptions = [
        { label: 'Deal in progress', value: 'Deal in progress' },
        { label: 'Deal Won', value: 'Deal Won' },
        { label: 'Looking to buy property actively, interested in the project', value: 'Looking to buy property actively, interested in the project' },
        { label: 'Meeting Done', value: 'Meeting Done' },
        { label: 'Sales Offer/Proposal sent', value: 'Sales Offer/Proposal sent' },
        { label: 'Viewing Done', value: 'Viewing Done' },
        { label: 'Meeting Scheduled', value: 'Meeting Scheduled' },
        { label: 'Shared Brochure and Payment Plan with the client', value: 'Shared Brochure and Payment Plan with the client' },
        { label: 'Viewing Scheduled', value: 'Viewing Scheduled' },
    ];

    subStatusValue;
    statusChange(event) {
        if (event.detail.value == 'undefined' || event.detail.value == '') {
            this.showToast('Error!!', 'Please select a sub status', 'error', 'dismissable');
        }
        else
            this.subStatusValue = event.detail.value;
    }

    saveLead() {
        this.isLoading = true;
        console.log(' this.subStatusValue ', this.subStatusValue);
        const fields = {};
        fields[ID_FIELD.fieldApiName] = this.recordId;
        fields[NAME_FIELD.fieldApiName] = 'Qualified';
        fields[STATUS_FIELD.fieldApiName] = this.subStatusValue;
        const recordInput = { fields };
        console.log('fields ', JSON.stringify(recordInput));

        updateRecord(recordInput)
            .then(() => {
                this.showToast('Success!!', 'Lead Status updated to Qualified successfully!!', 'success', 'dismissable');
                this.isLoading = false;
                this.dispatchEvent(new CloseActionScreenEvent());
                return refreshApex(this.lead);
            })
            .catch(error => {
                this.isLoading = false;
                this.showToast('Error!!', error.body.message, 'error', 'dismissable');
            });
    }

    showToast(title, message, variant, mode) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
            mode: mode
        });
        this.dispatchEvent(evt);
    }

    handleCancel() {
        this.isLoading = false;
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    handleSuccess(event) {
        this.resetForm();
        this.updatedLeadId = event.detail.id;
        console.log('this.updatedLeadId ==>', this.updatedLeadId);
        const showToastEvent = new ShowToastEvent({
            title: 'Success',
            message: 'Lead created successfully!',
            variant: 'success',
        });
        this.dispatchEvent(showToastEvent);
        this.handleCancel();
    }

    resetForm() {
        const inputFields = this.template.querySelectorAll('lightning-input-field');
        if (inputFields) {
            inputFields.forEach(field => {
                field.reset();
            });
        }
    }


}