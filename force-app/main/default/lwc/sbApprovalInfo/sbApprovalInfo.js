import { LightningElement, api, wire, track } from 'lwc';
import getSalesBookingDetails from '@salesforce/apex/SBApprovalController.getSalesBookingDetails';
import getApprovalHistory from '@salesforce/apex/SBApprovalController.getApprovalHistory';
import approveRecord from '@salesforce/apex/SBApprovalController.approveRecord';
import rejectRecord from '@salesforce/apex/SBApprovalController.rejectRecord';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class RecordDetails extends LightningElement {
    @api recordId; // Current Sales_Booking__c record ID
    @track salesBooking = {};
    @track approvalHistory = [];
    @track salesBookingDetails = {};
    @track error;

    @track isModalOpen = false;
    @track userComment = '';
    @track modalAction = '';
    @track modalTitle = '';
    @track workItemId = null;

    connectedCallback() {
        console.log('recordId ', this.recordId);
        this.fetchSalesBookingDetails();
        this.fetchApprovalHistory();
    }

    fetchSalesBookingDetails() {
        getSalesBookingDetails({ recordId: this.recordId })
            .then(result => {
                console.log('Sales Booking Details:', result);

                // Extract values and map them for display
                this.salesBookingDetails = {
                    customerName: result.Lead__r?.Name ? result.Lead__r?.Name : result.Account__r?.Name,
                    customerEmail: result.Lead__r?.Email ? result.Lead__r?.Email : result.Account__r?.Email,
                    customerMobile: result.Lead__r?.MobilePhone || 'N/A',
                    project: result.Project__r?.Name || 'N/A',
                    projectCountry: result.Project__r?.Country__c || 'N/A',
                    projectCurrency: result.Project__r?.Project_Currency__c || 'N/A',
                    totalSellingPrice: result.Selling_Price__c || 'N/A',
                    salesType: result.Sales_Type__c || 'N/A'
                };
                this.error = null; // Reset error state
            })
            .catch(error => {
                console.error('Error fetching Sales Booking Details:', error);
                this.error = 'Failed to fetch Sales Booking details.';
                this.salesBookingDetails = {}; // Reset details
            });
    }


    fetchApprovalHistory() {
        getApprovalHistory({ recordId: this.recordId })
            .then((result) => {
                console.log('Approval Details:', result);
                this.approvalHistory = result.map((item) => {
                    return {
                        ...item,
                        disabled: !item.isActionable,
                    };
                });
            })
            .catch((error) => {
                this.error = error;
                console.error('Error', 'Error fetching Approval History', 'error');
            });
    }

    handleApprove(event) {
        this.modalTitle = 'Approve Record';
        this.modalAction = 'Approve';
        this.workItemId = event.target.dataset.id;
        this.isModalOpen = true; // Open the modal
    }
    handleReject(event) {
        this.modalTitle = 'Reject Record';
        this.modalAction = 'Reject';
        this.workItemId = event.target.dataset.id;
        this.isModalOpen = true; // Open the modal
    }

    handleCommentChange(event) {
        this.userComment = event.target.value;
    }

    handleModalCancel() {
        this.isModalOpen = false; 
        this.userComment = ''; 
    }

    handleModalSubmit() {
        if (this.modalAction === 'Approve') {
            approveRecord({ workItemId: this.workItemId, comment: this.userComment })
                .then(() => {
                    this.showToast('Success', 'Record approved successfully.', 'success');
                    this.isModalOpen = false; 
                    this.userComment = ''; 
                    this.fetchApprovalHistory(); 
                    location.reload();
                })
                .catch((error) => {
                    this.showToast('Error', 'Error approving record.', 'error');
                    console.error('Error approving record:', error);
                });
        } else if (this.modalAction === 'Reject') {
            rejectRecord({ workItemId: this.workItemId, comment: this.userComment })
                .then(() => {
                    this.showToast('Success', 'Record rejected successfully.', 'success');
                    this.isModalOpen = false; 
                    this.userComment = ''; 
                    this.fetchApprovalHistory(); 
                    location.reload();
                })
                .catch((error) => {
                    this.showToast('Error', 'Error rejecting record.', 'error');
                    console.error('Error rejecting record:', error);
                });
        }
    }


    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title,
            message,
            variant,
        });
        this.dispatchEvent(event);
    }
}