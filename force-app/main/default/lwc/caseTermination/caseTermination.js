import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import updateCaseRemarks from '@salesforce/apex/CaseTerminationController.updateCaseRemarks';

export default class CaseTerminationRemarks extends LightningElement {
    @api recordId;
    @track remarks = '';
    @track showLoading = false;

    get isSaveDisabled() {
        return !this.remarks.trim();
    }

    handleRemarksChange(event) {
        this.remarks = event.target.value;
    }

    async handleSave() {
        if (!this.validateForm()) return;

        this.showLoading = true;
        try {
            await updateCaseRemarks({
                caseId: this.recordId,
                remarks: this.remarks
            });

            this.showToast('Success', 'Booking Terminated successfully', 'success');
            this.dispatchEvent(new CloseActionScreenEvent());
        } catch (error) {
            this.handleError('Error saving remarks', error);
        } finally {
            this.showLoading = false;
        }
    }

    validateForm() {
        const remarksArea = this.template.querySelector('.remarksArea');
        if (!this.remarks.trim()) {
            remarksArea.setCustomValidity('Please enter termination remarks');
            remarksArea.reportValidity();
            return false;
        }
        remarksArea.setCustomValidity('');
        remarksArea.reportValidity();
        return true;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant
        }));
    }

    handleError(message, error) {
        console.error(message, error);
        this.showToast(
            'Error',
            error.body?.message || message,
            'error'
        );
    }
}