import { LightningElement, wire, api, track } from 'lwc';
import getUnitPaymentPlansCase from '@salesforce/apex/unitPaymentPlanTableController.getUnitPaymentPlansCase';
import getPaymentPlanComparisonData from '@salesforce/apex/unitPaymentPlanTableController.getPaymentPlanComparisonData';

export default class CaseUnitPaymentPlanTable extends LightningElement {
    tableHeaders = ['Unit Payment Plan Name', 'Customer Unit', 'Payment Plan'];
    showTable = false;
    showpayTerm = false;
    showComparisonView = false;
    @api recordId; // This will receive the Case Id
    @track unitPaymentData = [];
    @track originalPlanData = null;
    @track modifiedPlanData = null;
   
    @wire(getPaymentPlanComparisonData, { caseId: '$recordId' })
    wiredComparisonData({ data, error }) {
        if (data) {
            try {
                // Process case plan data
                const casePlans = data.casePlans || [];
                this.unitPaymentData = this.createWrappedPaymentPlans(casePlans);
                
                // Process original plan data
                const originalPlans = data.originalPlans || [];
                if (originalPlans.length > 0) {
                    this.originalPlanData = this.createWrappedPaymentPlan(originalPlans[0]);
                    
                    if (casePlans.length > 0) {
                        this.modifiedPlanData = this.createWrappedPaymentPlan(casePlans[0]);
                    } else {
                        this.modifiedPlanData = null;
                    }
                    
                    this.showComparisonView = this.originalPlanData && this.modifiedPlanData;
                }
                
                this.showTable = this.unitPaymentData.length > 0;
                this.showpayTerm = this.unitPaymentData.some(item =>
                    item.paymentLineItems && item.paymentLineItems.length > 0
                );
            } catch (e) {
                console.error('Error processing data:', e);
                this.showComparisonView = false;
                // Fall back to the standard view if there's an error
            }
        } else if (error) {
            console.error('Error:', error);
            this.showTable = false;
            this.showpayTerm = false;
            this.showComparisonView = false;
            this.unitPaymentData = [];
        }
    }
    
    // Helper method to create wrapped payment plan objects
    createWrappedPaymentPlan(record) {
        if (!record) return null;
        
        const paymentLineItems = [];
        if (record.Payment_Line_Items__r) {
            record.Payment_Line_Items__r.forEach(item => {
                paymentLineItems.push({
                    id: item.Id,
                    name: item.Name,
                    installment: item.Installment__c,
                    dueType: item.Due_Type__c,
                    milestoneName: item.Milestone__r ? item.Milestone__r.Milestone_Event__c : '',
                    dueDate: item.Payment_Date__c,
                    paymentDate: item.Payment_Date__c,
                    finalAmount: item.Final_Amount__c,
                    invoiceGenerated: item.Invoice_Generated__c
                });
            });
        }
        
        return {
            id: record.Id,
            name: record.Name,
            isActive: record.Is_Active__c,
            statusText: record.Is_Active__c ? 'Active' : 'Inactive',
            statusClass: record.Is_Active__c ? 'slds-text-color_success' : 'slds-text-color_error',
            customerUnitName: record.Customer_Unit__r ? record.Customer_Unit__r.Name : '',
            paymentPlanName: record.Payment_Plan__r ? record.Payment_Plan__r.Name : '',
            createdDate: record.CreatedDate,
            paymentLineItems: paymentLineItems
        };
    }
    
    // Helper method to create wrapped payment plan objects for multiple records
    createWrappedPaymentPlans(records) {
        if (!records || !records.length) return [];
        
        return records.map(record => this.createWrappedPaymentPlan(record));
    }
    
    // Fallback to the original method if the comparison data isn't available
    @wire(getUnitPaymentPlansCase, { CaseId: '$recordId' })
    wiredPaymentPlans({ data, error }) {
        if (!this.showComparisonView && data) {
            // Transform the data to wrapper objects
            this.unitPaymentData = this.createWrappedPaymentPlans(data);
            this.showTable = this.unitPaymentData.length > 0;
            this.showpayTerm = this.unitPaymentData.some(item =>
                item.paymentLineItems && item.paymentLineItems.length > 0
            );
        } else if (!this.showComparisonView && error) {
            console.error('Error:', error);
            this.showTable = false;
            this.showpayTerm = false;
            this.unitPaymentData = [];
        }
    }
}