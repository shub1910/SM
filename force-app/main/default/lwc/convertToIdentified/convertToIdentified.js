import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecord } from 'lightning/uiRecordApi';
import Crossed_Unidentified_Limit__c from '@salesforce/schema/Receipt__c.Crossed_Unidentified_Limit__c';
import UnidentifiedFieldConfirmationMessage from '@salesforce/label/c.UnidentifiedFieldConfirmationMessage'; 

export default class ConvertToIdentified extends LightningElement {
    @api recordId;
    showSingleUnit = true;
    showMultipleUnits = false;
    hideButtons = false;
    showSubmitButton = false;
    hideCancelButton = false;

    @track isWarningVisible = false;
    warningMessage = '';

    @wire(getRecord, { recordId: '$recordId', fields: [Crossed_Unidentified_Limit__c] })
    wiredRecord({ data }) {
        if (data) {
            const isUnidentified = data.fields.Crossed_Unidentified_Limit__c.value;
            if (isUnidentified) {
               this.showWarningMessage(UnidentifiedFieldConfirmationMessage);
            } 
        } 
    }

    showWarningMessage(message) {
        this.warningMessage = message;
        this.isWarningVisible = true;
    }

    hideWarningMessage() {
        this.isWarningVisible = false;
    }

    handleCloseWarning() {
        this.isWarningVisible = false;
    }

    handleSubmit(event) {
        if (event.detail) {
            this.dispatchEvent(new CloseActionScreenEvent());
        }
    }

    singleUnitHandler() {
        this.showSingleUnit = true;
        this.showMultipleUnits = false;
        this.hideButtons = false;
        this.showSubmitButton = true;
        this.hideCancelButton = true;
    }

    multipleUnitsHandler() {
        this.showSingleUnit = false;
        this.showMultipleUnits = true;
        this.hideButtons = false;
        this.showSubmitButton = true;
        this.hideCancelButton = true;
    }

    handleClickCancel() {
        this.hideCancelButton = false;
        this.hideButtons = true;
        this.showSingleUnit = false;
        this.showMultipleUnits = false;
        this.showSubmitButton = false;
    }

    renderedCallback() {
        if (this.isLoaded) return;
        const STYLE = document.createElement("style");
        STYLE.innerHTML = `.uiModal--medium .modal-container {
            width: 48% !important;
            max-width: 640px;
            min-width: 480px;
            max-height: 100%;
            min-height: auto;
        }

        .slds-modal__content {
            min-height: 260px;
        }`;
        this.template.querySelector('lightning-card').appendChild(STYLE);
        this.isLoaded = true;
    }
}
