import { LightningElement, wire, api, track } from 'lwc';
import getUnitPaymentPlans from '@salesforce/apex/unitPaymentPlanTableController.getUnitPaymentPlans';

export default class UnitPaymentPlanTable extends LightningElement {
    tableHeaders = ['Unit Payment Plan Name', 'Customer Unit', 'Payment Plan'];
    showTable = false;
    showpayTerm = false;
    @api recordId;
    @track unitPaymentData = [];
    @track totalDueAmount = 0;
    @track totalPercentage = 0;

    @wire(getUnitPaymentPlans, { sbId: '$recordId' })
    wiredPaymentPlans({ data, error }) {
        if (data) {
            // First, calculate the total due amount across all payment line items
            let grandTotal = 0;
            data.forEach(record => {
                if (record.Payment_Line_Items__r && record.Payment_Line_Items__r.length > 0) {
                    record.Payment_Line_Items__r.forEach(lineItem => {
                        if (lineItem.Final_Amount__c) {
                            grandTotal += parseFloat(lineItem.Final_Amount__c);
                        }
                    });
                }
            });

            // Transform the data to include status text, class, and percentage calculations
            this.unitPaymentData = data.map(record => {
                let transformedRecord = {
                    ...record,
                    statusText: record.Is_Active__c ? 'Active' : 'Inactive',
                    statusClass: record.Is_Active__c ? 'slds-text-color_success' : 'slds-text-color_error'
                };

                // Process payment line items if they exist
                if (record.Payment_Line_Items__r && record.Payment_Line_Items__r.length > 0) {
                    transformedRecord.Payment_Line_Items__r = record.Payment_Line_Items__r.map(lineItem => {
                        // Debug logging to see what's in the lineItem
                        console.log('Full lineItem object:', lineItem);
                        console.log('lineItem.Final_Amount__c:', lineItem.Final_Amount__c);
                        console.log('All properties of lineItem:', Object.keys(lineItem));
                        
                        const finalAmount = parseFloat(lineItem.Final_Amount__c) || 0;
                        console.log('Parsed finalAmount:', finalAmount);
                        
                        const percentage = grandTotal > 0 ? ((finalAmount / grandTotal) * 100).toFixed(2) : '0.00';
                        
                        // Safely handle milestone relationship
                        let milestoneEventDisplay = '';
                        if (lineItem.Milestone__r && lineItem.Milestone__r.Milestone_Event__c) {
                            milestoneEventDisplay = lineItem.Milestone__r.Milestone_Event__c;
                        } else {
                            milestoneEventDisplay = 'No Milestone';
                        }
                        
                        return {
                            ...lineItem,
                            formattedFinalAmount: this.formatCurrency(finalAmount),
                            percentage: percentage,
                            milestoneEventDisplay: milestoneEventDisplay
                        };
                    });
                }

                return transformedRecord;
            });

            this.totalDueAmount = grandTotal;
            this.totalPercentage = 100; // Total percentage should always be 100%
            
            this.showTable = this.unitPaymentData.length > 0;
            this.showpayTerm = this.unitPaymentData.some(item =>
                item.Payment_Line_Items__r && item.Payment_Line_Items__r.length > 0
            );
        } else if (error) {
            console.error('Error:', error);
            this.showTable = false;
            this.showpayTerm = false;
            this.unitPaymentData = [];
            this.totalDueAmount = 0;
            this.totalPercentage = 0;
        }
    }

    // Getter for formatted total due amount
    get totalDueAmountFormatted() {
        return this.formatCurrency(this.totalDueAmount);
    }

    // Getter for formatted total percentage
    get totalPercentageFormatted() {
        return this.totalPercentage.toFixed(2);
    }

    // Helper method to format currency
    formatCurrency(amount) {
        if (amount === null || amount === undefined || isNaN(amount)) {
            return '0.00';
        }
        
        // Format the number with US numbering system without currency symbol
        return new Intl.NumberFormat('en-US', {
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        }).format(amount);
    }
}