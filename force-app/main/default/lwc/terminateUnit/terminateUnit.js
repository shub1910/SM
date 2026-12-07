import { LightningElement, api, wire, track } from 'lwc';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import SALES_BOOKING_OBJECT from '@salesforce/schema/Sales_Booking__c';
import CANCELLATION_REJECTION_REASON_FIELD  from '@salesforce/schema/Sales_Booking__c.Cancellation_Rejection_Reason__c';     
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import getCustomerUnits from '@salesforce/apex/TerminateUnitController.getCustomerUnits';
import updateCustomerUnits from '@salesforce/apex/TerminateUnitController.updateCustomerUnits';
import updateSalesBookingasCancelled from '@salesforce/apex/TerminateUnitController.updateSalesBookingasCancelled';
import getSalesBookingId from '@salesforce/apex/TerminateUnitController.getSalesBookingId';

export default class CancelSalesBooking extends LightningElement {
    @api recordId;
    salesBId = '';
    data;
    selectedUnitMap = new Map();
    selectedRowIdset = new Set(); //selectedRowIdset has all the selected units irrespective of a user has entered cancellation reason or not. 
    cancelBookingChecked = false;
    cancelSpecificUnitsChecked = false;
    cancelBookingCheckBoxDisabled = false;
    cancelUnitsCheckBoxDisabled = false;
    cancelunitsReasonRequired = false;
    cancelunitsReasonDisabled = true;
    @track showLoading = false;
    bookingCancellationReason = '';
    unitCancellationReason = '';
    @track rejectionReasonOptions = [];
    @track selectedRejectionReason  = '';
    @track isCustomReasonRequired = false;
    tableHeaders = ['Select', 'Customer Unit', 'Enter the reason for cancellation',];
    enableSpecificCustomerUnits = false;
    cancelSalesBooking = false;
    wiredBookingResult;

    @wire(getSalesBookingId, { milestoneId: '$recordId' })
    wiredSB({ data, error }) {
        if (data) {
            this.salesBId = data;
            this.rejectionReasonOptions = [{ label: 'DLD Termination Completed', value: 'DLD Termination Completed' }];

            this.selectedRejectionReason = 'DLD Termination Completed'; // default value
    
            console.log('--getSalesBookingId ~ this.salesBId', this.salesBId);
        } else if (error) {
            console.error(error);
        }
    }

    @wire(getObjectInfo, { objectApiName: SALES_BOOKING_OBJECT })
    objectInfo;

    /*@wire(getPicklistValues, { 
        recordTypeId: '$objectInfo.data.defaultRecordTypeId', 
        fieldApiName: CANCELLATION_REJECTION_REASON_FIELD 
    })
    wiredPicklistValues({error, data}){
        if(data){
            this.rejectionReasonOptions = data.values.map(item =>{
                return {label: item.label, value: item.value};
            });
        }else if(error){
            console.log('erorr loading picklist values', error);
        }
    }*/


    handleRejectionReasonChange(event){
        this.selectedRejectionReason = event.detail.value;
        this.isCustomReasonRequired = this.selectedRejectionReason.toLowerCase() === 'other';

        if(!this.isCustomReasonRequired){
            const textAreaElement = this.template.querySelector('lightning-textarea[name="cancelbooking"]');
                if(textAreaElement){
                    textAreaElement.setCustomValidity('');
                    textAreaElement.reportValidity('');
                }
        }
    }
    
    @wire(getCustomerUnits, { salesBookingId: '$salesBId' })
    wiredUnits(result) {
        this.wiredBookingResult = result;
        if (result.data) {
            console.log(' result.data :::' + JSON.stringify(result.data));
            this.data = result.data;
        } else if (result.error) {
            this.showToast('Error loading data', error.body.message, 'error');
        }
    }

    refreshView(){
        return Promise.all([
            refreshApex(this.wiredBookingResult),
            getRecordNotifyChange([{recordId: this.salesBId}])
        ])
        .then(() => {
            console.log('Data refreshed successfully');
        })
        .catch(error => {
            console.log('Error refreshing data:', error);
        });
    }
    handleCustomerUnitCheckboxChange(event) {
        debugger;
        let rowName;
        console.log('event.target.id::: ' + event.target.name);
        console.log('event.target.checked::: ' + event.target.checked);

        const rowId = event.target.name;
        const rowData = this.data.find(row => row.Id === rowId);
        if (rowData) {
            rowName = rowData.Name;
            console.log('rowName :::' + rowName);
        }

        const rowElement = this.template.querySelector(`tr[data-id="${rowId}"]`);
        const tdElement = rowElement.querySelector('td');  // First <td> element
        const textareaElement = rowElement.querySelector('lightning-textarea');  // <lightning-textarea> element

        console.log('tdElement :::: ' + tdElement);
        console.log('textareaElement :::: ' + textareaElement);
        if (textareaElement && event.target.checked) {

            textareaElement.disabled = false;
            textareaElement.required = true;
            textareaElement.setCustomValidity('Please enter the reason for cancellation.');
            textareaElement.reportValidity();
            this.selectedUnitMap.set(rowId, '');
            this.selectedRowIdset.add(rowId);
        }
        else if (textareaElement && !event.target.checked) {
            textareaElement.value = '';
            textareaElement.required = false;
            textareaElement.setCustomValidity('');
            textareaElement.reportValidity();
            textareaElement.disabled = true;
            this.selectedUnitMap.delete(rowId);
            this.selectedRowIdset.delete(rowId);
        }
    }
    handleSpecificCustomerUnit(event) {
        debugger;
        if (event.target.checked) {
            this.enableSpecificCustomerUnits = true;
            this.cancelSpecificUnitsChecked = true;
            this.cancelSalesBooking = false;
            this.cancelBookingChecked = false;
            //this.cancelBookingCheckBoxDisabled= true;

        }
        else if (!event.target.checked) {
            this.enableSpecificCustomerUnits = false;
            this.cancelBookingCheckBoxDisabled = false;
        }
    }
    handleCancelSalesBooking(event) {
        if (event.target.checked) {
            this.cancelBookingChecked = true;
            this.enableSpecificCustomerUnits = false;
            this.cancelSalesBooking = true;
            this.cancelSpecificUnitsChecked = false;
            // this.cancelUnitsCheckBoxDisabled = true;
        } else if (!event.target.checked) {
            this.cancelSalesBooking = false;
            this.cancelUnitsCheckBoxDisabled = false;
        }
    }
    validateCancellationReason(event) {
        const textarea = event.target;
        if (textarea.value === '') {
            textarea.setCustomValidity('Please enter the reason for cancellation.');
        } else {
            textarea.setCustomValidity('');
        }
        textarea.reportValidity();
    }
    saveCancellationReason() {
        debugger;
        console.log('cancelBookingChecked ::' + this.cancelBookingChecked);
        if (this.cancelBookingChecked === false && this.cancelSpecificUnitsChecked === false) {
            this.showToast('Error!!', ' Please select any one of the options!', 'error', 'dismissable');
        }
        else if (this.cancelBookingChecked === true) {
            console.log('Booking Cancellation Reason ::' + this.bookingCancellationReason);
            if (!this.selectedRejectionReason){
                const combobox = this.template.querySelector('lightning-checkbox-group[name="rejectionReasons"]');
                combobox.setCustomValidity('please select a rejection reason');
                combobox.reportValidity();
                return;
            }
            let textAreaElement = this.template.querySelector('.cancelBookingTextArea');
            if (!this.bookingCancellationReason || this.bookingCancellationReason.trim() === '') {
                textAreaElement.setCustomValidity('Please enter a valid reason (not just spaces)');
                textAreaElement.reportValidity();
            } else {
                this.showLoading = true;
                textAreaElement.setCustomValidity('');
                textAreaElement.reportValidity();

                updateSalesBookingasCancelled({salesbookingId: this.salesBId, CancellationReason: this.bookingCancellationReason, rejectionReasons: this.selectedRejectionReason})
                    .then(result => {
                        console.log('result -->' + result);
                        if (result === 'success') {
                            this.showToast('Success!!', 'Booking cancelled successfully!!', 'success', 'dismissable');
                            this.refreshView();
                            this.dispatchEvent(new CloseActionScreenEvent());
                                    
                        } else if (result === 'error') {
                            this.showToast('Error!!', 'Error Occurred! Please Contact your Administrator.', 'error', 'dismissable');
                            this.showLoading = false;
                        }
                    })
                    .catch(error => {
                        console.log('An error occurred');
                        this.showToast('Error!!', 'Error Occurred! Please Contact your Administrator.', 'error', 'dismissable');
                        this.showLoading = false;
                    });
            }
        }
        else if (this.cancelSpecificUnitsChecked === true) {
            let validate = this.validateOnConfirm();
            console.log(' Data Size ::: ' + this.data.length);
            console.log(' Data Size ::: ' + this.selectedRowIdset.size);
            if (this.data.length == this.selectedRowIdset.size) {
                this.showToast('Warning!!', 'You have selected all the customer units. Please switch to full cancellation mode.', 'warning', 'dismissable');
            }
            else if (validate) {
                this.showLoading = true;
                console.log('Inside Save Cancellation Reason :: ');
                //Printing MAP
                this.selectedUnitMap.forEach((value, key) => {
                    console.log(`Key: ${key}, Value: ${JSON.stringify(value)}`);
                });

                const arrayOfUnits = Array.from(this.selectedUnitMap.values());
                debugger;
                updateCustomerUnits({
                    "units": arrayOfUnits,
                    "salesBookingId": this.salesBId,
                    fullCancellation: false
                })
                    .then(result => {
                        console.log('result -->' + result);
                        if (result === 'success') {
                            this.showToast('Success!!', 'Units cancelled successfully!!', 'success', 'dismissable');
                            this.refreshView();
                            this.dispatchEvent(new CloseActionScreenEvent());
                        } else if (result === 'error') {
                            this.showToast('Error!!', 'Error Occurred! Please Contact your Administrator.', 'error', 'dismissable');
                            this.showLoading = false;
                        }

                    })
                    .catch(error => {
                        console.log('An error occurred');
                        this.showToast('Error!!', 'Error Occurred! Please Contact your Administrator.', 'error', 'dismissable');
                        this.showLoading = false;
                    });

            }
        }
    }
    handleChange(event) {
        const value = event.target.value;
        this.bookingCancellationReason = value;
        if (!value || value.trim() === '') {
            event.target.setCustomValidity('Please enter a valid reason(not just spaces)');
            event.target.reportValidity();
        }else if (value.length > 255) {
            event.target.setCustomValidity('Maximum 255 characters allowed');
            event.target.reportValidity();
        }
        else{
            event.target.setCustomValidity('');
            event.target.reportValidity();
        }
    }
    showToast(title, message, variant, mode) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
            mode: mode
        });
        this.dispatchEvent(evt);
    }
    handleUnitChange(event) {
        debugger;
        const unitId = event.target.name;
        const value = event.target.value;
        if (value && value.trim() !== '') {

            this.unitCancellationReason = value;
            this.selectedUnitMap.set(unitId, {
                Id: unitId,
                Cancellation_Reason__c: this.unitCancellationReason,
                Status__c: 'Cancelled'
            });

            console.log('selectedUnitMap ::: ' + JSON.stringify(this.selectedUnitMap));

            this.selectedUnitMap.forEach((value, key) => {
                console.log(`Key: ${key}, Value: ${JSON.stringify(value)}`);
            });
        }
        else {
            event.target.setCustomValidity('Please enter a valid reason (not just spaces)');
            event.target.reportValidity();
            this.selectedUnitMap.delete(unitId);
        }
    }
    validateOnConfirm() {
        let validateSuccess = true;
        this.selectedRowIdset.forEach(rowId => {
            debugger;
            const rowElement = this.template.querySelector(`tr[data-id="${rowId}"]`);
            const tdElement = rowElement.querySelector('td');  // First <td> element
            const textareaElement = rowElement.querySelector('lightning-textarea');  // <lightning-textarea> element

            console.log('tdElement :::: ' + tdElement);
            console.log('textareaElement :::: ' + textareaElement);
            console.log('If textareaElement value' + textareaElement.value);

            if (textareaElement.value === undefined || textareaElement.value === '') {
                textareaElement.setCustomValidity('Please enter the reason for cancellation.');
                textareaElement.reportValidity();
                validateSuccess = false;
            }

        });
        return validateSuccess;
    }
}