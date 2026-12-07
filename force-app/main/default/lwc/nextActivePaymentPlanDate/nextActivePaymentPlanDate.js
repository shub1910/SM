import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getNextPaymentDate from '@salesforce/apex/NextActivePaymentPlanDateController.getNextPaymentDate';
import CUSTOMER_UNIT_FIELD from '@salesforce/schema/Calling_List__c.Customer_Unit__c';

export default class NextActivePaymentPlanDate extends LightningElement {
    @api recordId; // The Customer_Unit__c record Id
    @track nextPaymentDate;
    @track error;
    @track isLoading = true;
    @track customerUnitId;

    /**
     * Wire the getRecord method to retrieve the Customer_Unit__c ID from the Calling_List__c record
     */
    @wire(getRecord, { recordId: '$recordId', fields: [CUSTOMER_UNIT_FIELD] })
    wiredCallingList({ error, data }) {
        if (data) {
            this.customerUnitId = data.fields.Customer_Unit__c.value;
            this.error = undefined;
        } else if (error) {
            this.error = 'Error retrieving Customer Unit: ' + error.body.message;
            this.customerUnitId = undefined;
        }
    }

    /**
     * Wire the Apex method to get the next payment date when the component loads
     */
    @wire(getNextPaymentDate, { customerUnitId: '$customerUnitId' })
    wiredNextPaymentDate({ error, data }) {
        this.isLoading = false;
        if (data) {
            this.nextPaymentDate = data;
            this.error = undefined;
        } else if (error) {
            this.error = 'Error retrieving next payment date: ' + error.body.message;
            this.nextPaymentDate = undefined;
        }
    }

    /**
     * Check if there is a next payment date available
     */
    get hasNextPayment() {
        return this.nextPaymentDate != null;
    }

    /**
     * Format the date for display
     */
    get formattedNextPaymentDate() {
        if (!this.nextPaymentDate) return '';
        
        // Parse the date string into a Date object
        const paymentDate = new Date(this.nextPaymentDate);
        
        // Format the date as DD MMM YYYY (e.g., 05 Jan 2023)
        return paymentDate.toLocaleDateString('en-US', {
            day: '2-digit',
            month: 'short',
            year: 'numeric'
        });
    }
}