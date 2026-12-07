// soaButton.js
import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getRecord } from 'lightning/uiRecordApi';
import CUSTOMER_UNIT_FIELD from "@salesforce/schema/Case.Existing_Customer_Unit__c";
import generateAndEmailPDF from '@salesforce/apex/SendSOAHandler.generateAndEmailPDF';
import generateInvoiceAndEmailPDF from '@salesforce/apex/SendSOAHandler.generateInvoiceAndEmailPDF';
import sendEmails from '@salesforce/apex/CustomerUnitController.sendEmails';

const CASE_FIELDS = [CUSTOMER_UNIT_FIELD];
export default class SoaButtons extends LightningElement {
    @api recordId;
    customerUnitId;
    isLoading = false;

    @wire(getRecord, { recordId: '$recordId', fields: CASE_FIELDS })
    receipt({ error, data }) {
        if (data) {
            this.customerUnitId = data.fields.Existing_Customer_Unit__c.value;
            console.log('this.customerUnitId ::::: ' + this.customerUnitId);
        } else if (error) {
            console.error('Error fetching receipt:', error);
        }
    }

    async handleClick() {
        this.isLoading = true;
        try {
            const result = await generateAndEmailPDF({ recordId: this.recordId });

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Email Status',
                    message: result,
                    variant: result.includes('successfully') ? 'success' : 'error'
                })
            );
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error.body?.message || 'Unknown error occurred',
                    variant: 'error'
                })
            );
        } finally {
            this.isLoading = false;
        }
    }


    async handleInvoiceClick() {
        this.isLoading = true;
        try {
            const result = await generateInvoiceAndEmailPDF({ recordId: this.recordId });

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Email Status',
                    message: result,
                    variant: result.includes('successfully') ? 'success' : 'error'
                })
            );
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error.body?.message || 'Unknown error occurred',
                    variant: 'error'
                })
            );
        } finally {
            this.isLoading = false;
        }
    }

    async handleSendHandoverNoticeClick() {
        this.isLoading = true;
        try {
            let unitIds = [this.customerUnitId];

            const result = await sendEmails({ unitIds: unitIds });

            let toastData = {};
            if (result === 'success') {
                toastData = {
                    title: 'Success',
                    message: `Notice emails initiated successfully for ${unitIds.length} unit${unitIds.length > 1 ? 's' : ''}. Emails will be sent shortly.`,
                    variant: 'success'
                };
            } else if (result && result.includes('already released')) {
                toastData = {
                    title: 'Information',
                    message: result,
                    variant: 'warning'
                };
            } else if (result && result.includes('No documents found')) {
                toastData = {
                    title: 'Document Missing',
                    message: 'Handover notice documents are missing for selected units. Please generate notices first.',
                    variant: 'error'
                };
            } else if (result && result.includes('No email addresses')) {
                toastData = {
                    title: 'Email Missing',
                    message: 'Email addresses are missing for some selected units. Please update customer email addresses.',
                    variant: 'error'
                };
            } else {
                toastData = {
                    title: 'Partial Success',
                    message: result || 'Some emails may not have been sent. Please check the results and try again for failed units.',
                    variant: 'warning'
                };
            }

            this.dispatchEvent(
                new ShowToastEvent(toastData)
            );
        } catch (error) {
            console.error('showSendEmails error:', error);
            
            let errorMessage = 'Failed to send notice emails due to an unexpected error.';
            
            if (error.body) {
                if (error.body.message) {
                    errorMessage = error.body.message;
                } else if (error.body.pageErrors && error.body.pageErrors.length > 0) {
                    errorMessage = error.body.pageErrors[0].message;
                }
            } else if (error.message) {
                errorMessage = error.message;
            }

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Email Sending Failed',
                    message: errorMessage,
                    variant: 'error'
                })
            );
        } finally {
            this.isLoading = false;
        }
    }
}