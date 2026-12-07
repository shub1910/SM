import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, updateRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import createAMLCaseForReceipt from '@salesforce/apex/ConvertReceiptToIdentified.createAMLCaseForReceipt';

import RECEIPT_OBJECT from '@salesforce/schema/Receipt__c';
import ID_FIELD from '@salesforce/schema/Receipt__c.Id';
import VALIDATION_REQUESTED_FIELD from '@salesforce/schema/Receipt__c.Third_Party_Validation_Requested__c';
import CU_FIELD from '@salesforce/schema/Receipt__c.Customer_Unit__c';

export default class RequestThirdPartyValidation extends LightningElement {
    @api recordId;
    @track validationRequested = false;
    @track customerUnitId;
    @track isLoading = false;

    @wire(getRecord, { recordId: '$recordId', fields: [VALIDATION_REQUESTED_FIELD, CU_FIELD] })
    wiredReceipt({ error, data }) {
        if (data) {
            this.validationRequested = getFieldValue(data, VALIDATION_REQUESTED_FIELD) || false;
            this.customerUnitId = getFieldValue(data, CU_FIELD);
        } else if (error) {
            console.error(error);
        }
    }

    handleCheckboxChange(event) {
        this.validationRequested = event.target.checked;
    }

    async handleSubmit() {
        if (!this.validationRequested) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'Please check the Third Party Validation Requested box before submitting.',
                variant: 'error'
            }));
            return;
        }

        if (!this.customerUnitId) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'This receipt is not linked to a Customer Unit. Please link it before requesting validation.',
                variant: 'error'
            }));
            return;
        }

        this.isLoading = true;
        
        try {
            // Update the Receipt record using LDS
            const fields = {};
            fields[ID_FIELD.fieldApiName] = this.recordId;
            fields[VALIDATION_REQUESTED_FIELD.fieldApiName] = true;
            const recordInput = { fields };
            await updateRecord(recordInput);
            
            // Call Apex to create Case and set AML status
            const result = await createAMLCaseForReceipt({ receiptId: this.recordId, customerUnitId: this.customerUnitId });
            
            if (result.responseMsg === 'success') {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Success',
                    message: 'Validation requested successfully and AML case created.',
                    variant: 'success'
                }));
                this.dispatchEvent(new CloseActionScreenEvent());
            } else {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: result.successOrErrorMsg,
                    variant: 'error'
                }));
            }
        } catch (error) {
            let errorMsg = error.message;
            if (error.body && error.body.message) {
                errorMsg = error.body.message;
            }
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error updating receipt',
                message: errorMsg,
                variant: 'error'
            }));
        } finally {
            this.isLoading = false;
        }
    }
}