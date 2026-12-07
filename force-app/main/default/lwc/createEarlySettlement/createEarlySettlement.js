import { api, LightningElement, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecord, getFieldValue } from "lightning/uiRecordApi";
import { createRecord } from 'lightning/uiRecordApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import PAYMENT_PLAN_OBJECT from '@salesforce/schema/Selected_Payment_Plan__c';
import CASE_OBJECT from '@salesforce/schema/Case';
import EXISTING_CUSTOMER_UNIT_FIELD from "@salesforce/schema/Case.Existing_Customer_Unit__c";
import ACCOUNT_FIELD from "@salesforce/schema/Case.AccountId";

import getInitValues from '@salesforce/apex/CreateEarlySettlementController.getInitValues';
import getCaseDraftDetails from '@salesforce/apex/createSRForAOPTController.getCaseDraftDetails';
import createAggregatedPaymentItems from '@salesforce/apex/CreateEarlySettlementController.createAggregatedPaymentItems';

export default class CreateEarlySettlement extends NavigationMixin(LightningElement) {
    @api recordId;
    @track isLoading = false;
    @track initValues = {};
    @track refresh = 0;
    editablePaymentTerms = [];
    onsubmitCaseStatus = 'Submitted';

    @track originalAggregatedPPs = [];
    @track isEditableFirstTable = false;
    customerUnitsBookingId = '';

    @track revisedAggregatedPPs = [];
    @track isEditableSecondTable = true;
    @track selectedPaymentPlanAndItsRevisedInstallments = [];
    @track isDraftVisibility = false;
    @track isDisable = false;
    alldataLoaded = false;
    compactData = [];

    paymentPlanColumns = [
        { label: 'Name', fieldName: 'name', type: 'text', hideDefaultActions: true },
        { label: 'Percent', fieldName: 'percent', type: 'percent', hideDefaultActions: true },
        { label: 'Amount', fieldName: 'amount', type: 'currency', hideDefaultActions: true },
        { label: 'Invoice Generated', fieldName: 'invoicegenerated', type: 'boolean', hideDefaultActions: true },
        { label: 'Payment Date', fieldName: 'paymentdate', type: 'date', hideDefaultActions: true },
    ];
    editablePaymentPlanColumns = [
        { label: 'Name', fieldName: 'name', type: 'text', hideDefaultActions: true, editable: {fieldName: 'iseditable'} },
        { label: 'Percent (%)', fieldName: 'percentage', type: 'number', hideDefaultActions: true, editable: {fieldName: 'iseditable'} },
        { label: 'Amount', fieldName: 'amount', type: 'currency', hideDefaultActions: true, editable: {fieldName: 'iseditable'} },
        { label: 'Invoice Generated', fieldName: 'invoicegenerated', type: 'boolean', hideDefaultActions: true, editable: false },
        { label: 'Payment Date', fieldName: 'paymentdate', type: 'date', hideDefaultActions: true, editable: {fieldName: 'iseditable'} },
    ];

    @wire(getRecord, {
        recordId: "$recordId",
        fields: [EXISTING_CUSTOMER_UNIT_FIELD, ACCOUNT_FIELD]
    })
    caseRecord;

    @track caseObjectInfo;

    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseObjectInfo;

    getCaseRecordTypeId(recordTypeName) {
        // Returns a map of record type Ids
        const rtis = this.caseObjectInfo.data.recordTypeInfos;
        return Object.keys(rtis).find((rti) => rtis[rti].name === recordTypeName);
    }

    async connectedCallback(){
        this.showSpinner();
        setTimeout(() => {
            this.getInitMethod();
        }, 2000);
    }

    async getInitMethod(){
        let result = await getInitValues({"caseId": this.recordId});
        if(result.status == 'success'){
            this.initValues = result;
            this.editablePaymentTerms = result.editablePaymentTermMaps;
            this.revisedAggregatedPPs = result.wrapperRevisedList;
            this.originalAggregatedPPs = result.wrapperOriginalList;
            this.selectedPaymentPlanAndItsRevisedInstallments = result.selectedPaymentPlanAndItsRevisedInstallments;
            this.customerUnitsBookingId = result.bookingId;
            this.alldataLoaded = true;
            this.handoverQueueId = result.handoverQueueId;
            console.log(result);
            // this.refreshTracker();
        }
        this.isDraftVisibility = true;
        /* let result = await getCaseDraftDetails({caseId : this.recordId});
        this.originalAggregatedPPs = result.selectedPaymentPlanAndItsOriginalInstallments[0].scheduledPPLineItems;
        this.revisedAggregatedPPs = result.selectedPaymentPlanAndItsRevisedInstallments[0].scheduledPPLineItems;
        this.selectedPaymentPlanAndItsRevisedInstallments = result.selectedPaymentPlanAndItsRevisedInstallments;
        let existingCUnit = getFieldValue(this.caseRecord.data, EXISTING_CUSTOMER_UNIT_FIELD);
        result.listOfUnits.forEach(itr=>{
            if(existingCUnit == itr.customerUnit.Id)
                this.customerUnitsBookingId = itr.customerUnit.Sales_Booking__c;
        }); */

        this.hideSpinner();
    }

    get hasPaymentTerms(){
        return this.initValues && this.initValues.paymentTermMaps && this.initValues.paymentTermMaps.length;
    }

    get hasEditablePaymentTerms(){
        return this.editablePaymentTerms && this.editablePaymentTerms.length;
    }

    refreshTracker(){
        this.refresh += 1;
    }

    handlePaymentTermSave(event){
        let saveDraftValues = event.detail.draftValues;
        console.log(saveDraftValues);
        let newMaps = [];
        this.initValues.editablePaymentTermMaps.forEach(
            itr=>{
                saveDraftValues.forEach(iitr =>{
                    if(itr.id == iitr.id){
                        console.log('matched: old ', itr);
                        console.log('matched: new ', iitr);
                        itr = Object.assign( {},itr, iitr );
                    }
                });
                newMaps.push(itr);
            }
        );
        this.initValues.editablePaymentTermMaps = newMaps;
    }

    handlePaymentTermValueChange(event){
        let value  = event.detail.value;
        let recId = event.currentTarget.dataset.id;
        let prodname = event.currentTarget.dataset.name;
        this.editablePaymentTerms.forEach(itr=>{
            if(recId == itr.id){
                console.log(prodname,' old: ',itr[prodname],' new: ',value);
                itr[prodname] = value;
            }
        });
    }

    removeRow(event){
        let recId = event.currentTarget.dataset.id;
        let newList = [];
        this.editablePaymentTerms.forEach(itr => {
            if(itr.id == recId){
            }else{
                newList.push(itr);
            }
        });

        this.editablePaymentTerms = newList;

    }

    updatedAggregatedPlansHandler(event){
        console.log('event called ==> event.detail from the child component ==> ' , JSON.stringify(event.detail));
        this.compactData = [];
            console.log('isEditable: ', event.detail.isEditable);
        if(event.detail.isEditable){
            this.revisedAggregatedPPs = event.detail.aggregatedPPs;
            event.detail.aggregatedPPs.forEach(itr=>{
                this.compactData.push({
                    DueType: itr.DueType,
                    SPPId: itr.aggregatedPaymentLineItemId,
                    index: itr.index,
                    isDisabled: itr.isDisabled,
                    isInvoiceGenerated: itr.isInvoiceGenerated,
                    milestoneDays: itr.milestoneDays,
                    SPDate: itr.SPDate,
                    SPName: itr.SPName,
                    SPPercent: itr.SPPercent,
                    SPPayment_Milestone: itr.SPPayment_Milestone
                });
            });
            // console.log('compactData: ', JSON.stringify(this.compactData));
            this.isDisable = true;
            if(this.isDraftVisibility){
                this.selectedPaymentPlanAndItsRevisedInstallments = [];
                this.selectedPaymentPlanAndItsRevisedInstallments = [...event.detail.selectedPaymentPlanAndItsRevisedInstallments];
                // console.log('this.selectedPaymentPlanAndItsRevisedInstallments after event update ==> ' , JSON.stringify(this.selectedPaymentPlanAndItsRevisedInstallments));
            }
        }else{
            this.originalAggregatedPPs = event.detail.aggregatedPPs;
        }
        console.log('updatedAggregatedPlansHandler executed---------------------------------------------------------------------------------------------');

    }

    handleCancelClick(event){
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    async processSubmit(event){
        this.showSpinner();
        // Create Early Settlement Case (Parent Case -> Early Handover Case (src record))
        let recordTypeId = this.getCaseRecordTypeId("Handover");
        const recordInsertInput = {
            "apiName": "Case",
            "fields": {
                "Existing_Customer_Unit__c": getFieldValue(this.caseRecord.data, EXISTING_CUSTOMER_UNIT_FIELD),
                "AccountId": getFieldValue(this.caseRecord.data, ACCOUNT_FIELD),
                "Origin": "Salesforce",
                "Status": this.onsubmitCaseStatus,
                "Parent_Case__c": this.recordId,
                "ParentId": this.recordId,
                "Request_Type__c": "Early Settlement"
            }
        };
        if(recordTypeId)    recordInsertInput.fields["RecordTypeId"] = recordTypeId;
        if(this.handoverQueueId)    recordInsertInput.fields["OwnerId"] = this.handoverQueueId;
        try {
            let caseResult = await createRecord(recordInsertInput);
            this.showSuccessMessage('Early Settlement Case created!');
            console.log('caseResult: ',caseResult);
            console.log('caseResult: ',JSON.stringify(caseResult));
            let caseId = caseResult.id;
            console.log('caseId: ',caseId);
            // Aggregated Payment Line Item from revisedAggregatedPPs with parent as Early Settlement
            let ppresult = await createAggregatedPaymentItems({"paymentTermsStr": JSON.stringify(this.compactData), "caseId": caseId, "bookingId": this.customerUnitsBookingId});
            if(ppresult.status == 'success'){
                this.hideSpinner();
                this.showSuccessMessage('Payment Line Items created!');
              //  this.showSuccessMessage('Aggregated Payment Line Item created!');
                this.navigateToRecordPage(caseId, 'Case');
            }else{
                this.hideSpinner();
                this.showErrorMessage(!ppresult.payload? ppresult.body.message : ppresult.payload);
            }
        } catch (error) {
            this.hideSpinner();
            this.showErrorMessage(error.body.message);
            if(error.body.output && error.body.output.fieldErrors){
                let fieldErrs = error.body.output.fieldErrors;
                console.log(fieldErrs);
                console.log(Object.values(fieldErrs));
                this.showErrorMessage(Object.values(fieldErrs)[0][0].message);
            }
        }
        // redirect to the new case.

    }

    handleSubmitClick(event){
        this.showSpinner();
        this.template.querySelectorAll("c-aggregated-line-items-modification-component").forEach(element => {
            element.proceedScheduledPlan();
        });
        console.log('this.revisedAggregatedPPs: ',JSON.stringify(this.revisedAggregatedPPs));
        this.hideSpinner();

        console.log('submit invoked++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++');
        console.log('compactData: ', JSON.stringify(this.compactData));
        if(this.compactData && this.compactData.length){
            this.processSubmit();

        }
        
        // this.showSpinner();
        /* let recordTypeId = this.getCaseRecordTypeId("Early Settlement");
        const recordInsertInput = {
            "apiName": "Case",
            "fields": {
                "Existing_Customer_Unit__c": getFieldValue(this.caseRecord.data, EXISTING_CUSTOMER_UNIT_FIELD),
                "AccountId": getFieldValue(this.caseRecord.data, ACCOUNT_FIELD),
                "Origin": "Salesforce",
                "Status": this.onsubmitCaseStatus
            }
        };
        if(recordTypeId)    recordInsertInput.fields["RecordTypeId"] = recordTypeId;
        console.log(recordInsertInput);
        createRecord(recordInsertInput)
        .then(caseresult => {
            let caseId = caseresult.id;
            console.log('caseId: ',caseId);
            this.createPaymentPlan(caseId);
        })
        .catch(error => {
            this.hideSpinner();
            this.showErrorMessage(error.body.message);
        }); */
    }

    createPaymentPlan(caseId){
        const recordInsertInput = {
            "apiName": "Selected_Payment_Plan__c",
            "fields": {
                "Customer_Unit__c": getFieldValue(this.caseRecord.data, EXISTING_CUSTOMER_UNIT_FIELD)/* ,
                "AccountId": getFieldValue(this.caseRecord.data, ACCOUNT_FIELD),
                "Origin": "Salesforce",
                "Status": this.onsubmitCaseStatus */
            }
        };
        createRecord(recordInsertInput)
        .then(ppresult => {
            let pplanId = ppresult.id;
            console.log('pplanId: ',pplanId);
            this.hideSpinner();
            this[NavigationMixin.GenerateUrl]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: pplanId,
                    actionName: 'view',
                },
            }).then((url) => {
                this.showSuccessMessage('Payment Plan {0} created! See it {1}', ['Salesforce', {"url": url, "label": "here"}]);
            });
            // this.createPaymentPlan(caseId);
            let paymentTerms = [];
            this.editablePaymentTerms.forEach(itr => {
                if(!itr.invoicegenerated)
                    paymentTerms.push(
                        {
                            "oldid": itr.id,
                            "paymentPlanId": pplanId,
                            "paymentDate": itr.paymentdate,
                            "amount": parseFloat(itr.amount),
                            "percentage": parseFloat(itr.percentage)
                        }
                    );
            });
                
            if(paymentTerms && paymentTerms.length){
                createPaymentPlan()
                .then(ptresult => {
                    this.hideSpinner();
                    this.showSuccessMessage('Payment Terms created!');
                    this.handleCancelClick();
                })
                .catch(error => {
                    this.hideSpinner();
                    this.showErrorMessage(error.body.message);
                });
            }else{
                this.hideSpinner();
            }
        })
        .catch(error => {
            this.hideSpinner();
            this.showErrorMessage(error.body.message);
        });

    }

    showSpinner(event){
        this.isLoading = true;
    }
    hideSpinner(event){
        this.isLoading = false;
    }

    showSuccessMessage(message, messageData){
        const toastEventData = {
            title: 'Success',
            message: message,
            variant: 'success',
            mode: 'dismissable'
        };
        if(messageData)
            toastEventData['messageData'] = messageData;
        const event = new ShowToastEvent(toastEventData);
        this.dispatchEvent(event);
    }
    showErrorMessage(message){
        const event = new ShowToastEvent({
            title: 'Error',
            message: message,
            variant: 'error',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }
    navigateToRecordPage(recordId, objectAPIName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: objectAPIName,
                actionName: 'view'
            }
        });
    }
}