import { LightningElement, track, wire } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference } from 'lightning/navigation';

import pickListValueDynamically from '@salesforce/apex/AgentOnboardingController.pickListValueDynamically';
import createNeedMoreInfoTask from '@salesforce/apex/SendNeedMoreInfoController.createNeedMoreInfoTask';

export default class SendNeedMoreInfoDocs extends LightningElement {

    @track documentOptions = [];
    @track selectedValues = [];
    @track comments = '';

    recId;

    @wire(CurrentPageReference)
    getPageReferenceParameters(currentPageReference) {
        if (currentPageReference) {
            console.log(currentPageReference);
            this.recId = currentPageReference.state.recordId || null;
        }
    }

    connectedCallback() {
        this.getPicklistValues({ 'sobjectType': 'Task' }, 'Documents_Required__c');
    }

    getPicklistValues(objName, fieldName) {
        pickListValueDynamically({ customObjInfo: objName, selectPicklistApi: fieldName })
            .then((result) => {
                console.log('>>>picklist result>>>' + JSON.stringify(result));
                this.documentOptions = result;
            }).catch((err) => {
                console.log('>>Error>>' + JSON.stringify(err));
            });
    }

    handleChange(event) {
        this.selectedValues = event.detail.value;
        console.log('>>>>>' + this.selectedValues);
    }

    handleCommentChange(event) {
        this.comments = event.target.value;
    }

    handleSave() {
        console.log('>>comments>>' + this.comments);
        if (this.selectedValues.length === 0 || this.comments.trim() === '') {
            this.showToast('Error', 'Please select at least one option and add a comment.', 'error');
            return;
        }

        this.showToast('Success', `Selected Values: ${this.selectedValues.join(';')}`, 'success');
        this.createNeedMoreInfoTask();
    }

    createNeedMoreInfoTask() {
        createNeedMoreInfoTask({ recordId: this.recId, reqDocs: this.selectedValues.join(';'), comments: this.comments })
            .then(result => {
                console.log('>>>submitted' + result);
            })
            .catch(err => {
                console.log('>>>error in submitting>>' + JSON.stringify(err));
            });
        this.handleCancel();
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }

    handleCancel() {
        this.closeQuickAction();
        this.selectedValues = [];
    }


    closeQuickAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

}