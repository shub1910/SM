import { LightningElement, api, track, wire } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveSchedule from '@salesforce/apex/CreateDdsMandateController.saveSchedule';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import DDS_MANDATE_OBJECT from '@salesforce/schema/DDS_Mandate__c';
import TYPE_FIELD from '@salesforce/schema/DDS_Mandate__c.Type__c';
import SB_OBJECT from '@salesforce/schema/Sales_Booking__c';
import SB_SECURE_TYPE_FIELD from '@salesforce/schema/Sales_Booking__c.DDS_Secure_Type__c';

export default class CreateDdsMandate extends LightningElement {
    @api set recordId(value) {
        this._recordId = value;
        if (value) {
            this.isLoading = false;
        }
    }
    
    get recordId() {
        return this._recordId;
    }
    @track isLoading = true;
    @track uploadedDocumentIds = [];

    @track startDate;
    @track endDate;
    @track ddsType;
    @track secureType;
    @track originatorRefNo;
    @track originatorIdCode;

    @track typeOptions = [];
    @track secureTypeOptions = [];

    @wire(getObjectInfo, { objectApiName: DDS_MANDATE_OBJECT })
    objectInfo;

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: TYPE_FIELD })
    wiredTypeOptions({ data, error }) {
        if (data) {
            this.typeOptions = data.values;
        } else if (error) {
            this.showError(error);
        }
    }

    @wire(getObjectInfo, { objectApiName: SB_OBJECT })
    sbObjectInfo;

    @wire(getPicklistValues, { recordTypeId: '$sbObjectInfo.data.defaultRecordTypeId', fieldApiName: SB_SECURE_TYPE_FIELD })
    wiredSecureTypeOptions({ data, error }) {
        if (data) {
            this.secureTypeOptions = data.values;
        } else if (error) {
            this.showError(error);
        }
    }



    handleFieldChange(event) {
        const field = event.target.dataset.field;
        if (field === 'startDate') this.startDate = event.target.value;
        if (field === 'endDate') this.endDate = event.target.value;
        if (field === 'ddsType') this.ddsType = event.target.value;
        if (field === 'secureType') this.secureType = event.target.value;
        if (field === 'originatorRefNo') this.originatorRefNo = event.target.value;
        if (field === 'originatorIdCode') this.originatorIdCode = event.target.value;
    }

    handleFilesUploaded(event) {
        if (event.detail && event.detail.files) {
            try {
                const files = JSON.parse(event.detail.files);
                this.uploadedDocumentIds = files.filter(f => f.fileUploaded).map(f => f.contentDocumentId);
            } catch (e) {
                console.error('Error parsing files from uploader', e);
            }
        }
    }

    handleSave() {
        if (!this.startDate || !this.endDate || !this.ddsType || !this.secureType || !this.originatorRefNo || !this.originatorIdCode) {
            this.showError({ message: 'Please fill in all required fields.' });
            return;
        }
        
        if (this.startDate > this.endDate) {
            this.showError({ message: 'End Date must be greater than or equal to Start Date.' });
            return;
        }

        if (this.uploadedDocumentIds.length === 0) {
            this.showError({ message: 'Please upload the requirement document before saving.' });
            return;
        }

        this.isLoading = true;
        saveSchedule({ 
            cuId: this.recordId, 
            startDate: this.startDate, 
            endDate: this.endDate, 
            ddsType: this.ddsType, 
            secureType: this.secureType,
            originatorRefNo: this.originatorRefNo,
            originatorIdCode: this.originatorIdCode,
            documentIds: this.uploadedDocumentIds
        })
            .then(() => {
                this.isLoading = false;
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'DDS Mandate created successfully',
                        variant: 'success'
                    })
                );
                getRecordNotifyChange([{ recordId: this.recordId }]);
                this.dispatchEvent(new CloseActionScreenEvent());
            })
            .catch(error => {
                this.isLoading = false;
                this.showError(error);
            });
    }

    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showError(error) {
        let msg = error.body && error.body.message ? error.body.message : error.message;
        this.dispatchEvent(new ShowToastEvent({ title: 'Error', message: msg, variant: 'error' }));
    }
}