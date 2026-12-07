import { LightningElement, api } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getTaskUpdateActionContext from '@salesforce/apex/TaskUpdateActionController.getTaskUpdateActionContext';
import updateTaskFromAction from '@salesforce/apex/TaskUpdateActionController.updateTaskFromAction';

export default class TaskUpdateAction extends LightningElement {
    _recordId;
    isLoading = true;
    isSaving = false;
    errorMessage;

    canUpdate = false;
    status;
    comments;
    reasonToReject;
    thirdParty = false;
    thirdPartyValue;
    thirdPartyName;
    amlRiskOutcome;
    eddDocuments;
    eddSufficiency;
    screenType;
    statusOptions = [];
    reasonToRejectOptions = [];
    amlRiskOutcomeOptions = [];
    eddDocumentsOptions = [];
    eddSufficiencyOptions = [];
    thirdPartyOptions = [
        { label: 'Yes', value: 'Yes' },
        { label: 'No', value: 'No' }
    ];

    @api
    get recordId() {
        return this._recordId;
    }

    set recordId(value) {
        this._recordId = value;
        if (value) {
            this.loadContext();
        }
    }

    connectedCallback() {
        if (this.recordId) {
            this.loadContext();
        }
    }

    get showReasonToReject() {
        return this.status === 'Rejected';
    }

    get showThirdPartySection() {
        return this.screenType === 'RECEIPT_ALLOCATION_FINANCE_VERIFICATION' && this.status === 'Completed';
    }

    get isThirdPartyYes() {
        return this.thirdPartyValue === 'Yes';
    }

    get showAmlRiskOutcome() {
        return this.screenType === 'RECEIPT_ALLOCATION_AML_SCREENING' && this.status === 'Completed';
    }

    get showEddDocuments() {
        return this.screenType === 'RECEIPT_ALLOCATION_COMPLIANCE_EDD' && this.status === 'Completed';
    }

    get showEddSufficiency() {
        return this.screenType === 'RECEIPT_ALLOCATION_COMPLIANCE_SUFFICIENCY' && this.status === 'Completed';
    }

    get disableSave() {
        return this.isLoading || this.isSaving || !this.canUpdate;
    }

    async loadContext() {
        this.isLoading = true;
        this.errorMessage = undefined;

        try {
            const context = await getTaskUpdateActionContext({ taskId: this.recordId });
            this.canUpdate = context.canUpdate;
            this.status = context.currentStatus;
            this.comments = context.comments;
            this.reasonToReject = context.reasonToReject;
            this.thirdParty = context.thirdParty || false;
            this.thirdPartyValue = context.thirdParty ? 'Yes' : undefined;
            this.thirdPartyName = context.thirdPartyName;
            this.amlRiskOutcome = context.amlRiskOutcome;
            this.eddDocuments = context.eddDocuments;
            this.eddSufficiency = context.eddSufficiency;
            this.screenType = context.screenType;
            this.statusOptions = context.statusOptions || [];
            this.reasonToRejectOptions = context.reasonToRejectOptions || [];
            this.amlRiskOutcomeOptions = context.amlRiskOutcomeOptions || [];
            this.eddDocumentsOptions = context.eddDocumentsOptions || [];
            this.eddSufficiencyOptions = context.eddSufficiencyOptions || [];
        } catch (error) {
            this.errorMessage = this.reduceError(error);
        } finally {
            this.isLoading = false;
        }
    }

    handleStatusChange(event) {
        this.status = event.detail.value;
        if (!this.showReasonToReject) {
            this.reasonToReject = undefined;
        }
        if (!this.showAmlRiskOutcome) {
            this.amlRiskOutcome = undefined;
        }
        if (!this.showEddDocuments) {
            this.eddDocuments = undefined;
        }
        if (!this.showEddSufficiency) {
            this.eddSufficiency = undefined;
        }
    }

    handleCommentsChange(event) {
        this.comments = event.detail?.value ?? event.target?.value;
    }

    handleReasonChange(event) {
        this.reasonToReject = event.detail.value;
    }

    handleThirdPartyChange(event) {
        this.thirdPartyValue = event.detail.value;
        this.thirdParty = this.thirdPartyValue === 'Yes';
        if (!this.isThirdPartyYes) {
            this.thirdPartyName = undefined;
        }
    }

    handleThirdPartyNameChange(event) {
        this.thirdPartyName = event.detail.value;
    }

    handleAmlRiskOutcomeChange(event) {
        this.amlRiskOutcome = event.detail.value;
    }

    handleEddDocumentsChange(event) {
        this.eddDocuments = event.detail.value;
    }

    handleEddSufficiencyChange(event) {
        this.eddSufficiency = event.detail.value;
    }

    handleCancel() {
        this.closeAction();
    }

    async handleSave() {
        this.errorMessage = undefined;
        this.syncInputValues();

        if (!this.validateInputs()) {
            return;
        }

        this.isSaving = true;
        try {
            await updateTaskFromAction({
                taskId: this.recordId,
                status: this.status,
                comments: this.comments,
                reasonToReject: this.reasonToReject,
                thirdParty: this.thirdPartyValue === 'Yes',
                thirdPartyName: this.thirdPartyName,
                amlRiskOutcome: this.amlRiskOutcome,
                eddDocuments: this.eddDocuments,
                eddSufficiency: this.eddSufficiency
            });

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Task updated successfully',
                    variant: 'success'
                })
            );
            this.closeAction();
        } catch (error) {
            this.errorMessage = this.reduceError(error);
        } finally {
            this.isSaving = false;
        }
    }

    validateInputs() {
        const inputs = [...this.template.querySelectorAll('lightning-input, lightning-combobox, lightning-textarea')];
        return inputs.reduce((isValid, input) => input.reportValidity() && isValid, true);
    }

    syncInputValues() {
        const commentsInput = this.template.querySelector('lightning-textarea[name="comments"]');
        if (commentsInput) {
            this.comments = commentsInput.value;
        }
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
        this.dispatchEvent(new CustomEvent('closequickaction', { bubbles: true, composed: true }));
    }

    reduceError(error) {
        if (Array.isArray(error?.body)) {
            return error.body.map((item) => item.message).join(', ');
        }
        return error?.body?.message || error?.message || 'Something went wrong while updating the task.';
    }
}
