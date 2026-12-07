import { LightningElement, api, wire, track } from 'lwc';
import getApprovalData from '@salesforce/apex/CustomApprovalController.getApprovalData';
import processApprovalAction from '@salesforce/apex/CustomApprovalController.processApprovalAction';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class CustomApprovalPanel extends LightningElement {
    @api recordId;
    @track approvalData;
    @track approvalSteps = [];
    @track showModal = false;
    @track modalTitle;
    @track modalActionLabel;
    @track actionType;
    @track comments = '';
    @track showActionButtons = true;


    columns = [
        { label: 'Step Name', fieldName: 'stepName' },
        { label: 'Date Assigned', fieldName: 'dateAssigned',  type: 'date',
            typeAttributes: {
                day: '2-digit',
                month: '2-digit',
                year: 'numeric',
                hour: '2-digit',
                minute: '2-digit',
                hour12: true
            }
        },
        { label: 'Status', fieldName: 'status' },
        {
            label: 'Assigned To',
            fieldName: 'approverLink',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'approver' },
                target: '_blank'
            }
        },
        { label: 'Comments', fieldName: 'comments' }
    ];
   
    @wire(getApprovalData, { recId: '$recordId' })
    wiredData({ data, error }) {
        if (data) {
            this.approvalData = data;
            this.approvalSteps = (data.steps || []).map(step => ({
                ...step,
                approverLink: step.approverId ? '/' + step.approverId : null,
                rowClass: step.isCurrent ? 'current-step' : ''
            }));

            this.showActionButtons = this.approvalSteps.some(step => step.isCurrent);

        } else if (error) {
            this.showToast('Error', error.body.message, 'error');
        }
    }

    handleApprove() {
        this.openModal('Approve', 'Approve', 'Approve');
    }
    handleReject() {
        this.openModal('Reject', 'Reject', 'Reject');
    }

    openModal(title, label, type) {
        this.modalTitle = title;
        this.modalActionLabel = label;
        this.actionType = type;
        this.showModal = true;
    }

    handleCommentsChange(event) {
        this.comments = event.target.value;
    }

    closeModal() {
        this.showModal = false;
        this.comments = '';
    }

    async submitApprovalAction() {
        if (!this.comments) {
            this.showToast('Comments Required', 'Please enter comments before proceeding.', 'warning');
            return;
        }

        try {
            await processApprovalAction({
                recId: this.recordId,
                actionType: this.actionType,
                comments: this.comments
            });
            this.showToast('Success', `Record ${this.actionType}d successfully.`, 'success');
            this.showModal = false;
            setTimeout(() => window.location.reload(), 1000);
        } catch (error) {
            this.showToast('Error', error.body.message, 'error');
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}