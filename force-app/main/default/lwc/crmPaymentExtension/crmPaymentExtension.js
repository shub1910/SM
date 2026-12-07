import { api, LightningElement, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getInitValues from '@salesforce/apex/CRMPaymentExtensionController.getInitValues';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { createRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createPaymentPlanItems from '@salesforce/apex/CRMPaymentExtensionController.createPaymentPlanItems';
import CASE_OBJECT from '@salesforce/schema/Case';
import saveCaseNDocument from '@salesforce/apex/LWCUtilController.saveCaseNDocument';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';

export default class CrmPaymentExtension extends NavigationMixin(LightningElement) {
    @api customerunitOptions;
    @api recordId;
    @api testvar = 'test';
    @track isLoading = false;
    @track alldataLoaded = false;
    @track initValues = {};
    editablePaymentTerms = [];
    @track revisedAggregatedPPs = [];
    @track originalAggregatedPPs = [];
    @track selectedPaymentPlanAndItsRevisedInstallments = [];
    customerUnitsBookingId = '';
    unitId = '';
    paymentPlanId = '';
    alldataLoaded = false;
    @track isDraftVisibility = false;
    @track isEditableFirstTable = false;
    @track isEditableSecondTable = true;
    @track isDeletableSecondTable = false;
    @track isOnlySingleRowEditable = true;
    @track isNotDeletableSecondTable = true;
    compactData = [];
    onsubmitCaseStatus = 'CRM Manager Approval';
    penaltyPercent;
    paymentTerm;
    RevisedPaymentDate;
    OriginalPaymentDate;

    @track showCustomerSelection = true;

    @track caseObjectInfo;

    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseObjectInfo;

    getCaseRecordTypeId(recordTypeName) {
        // Returns a map of record type Ids
        const rtis = this.caseObjectInfo.data.recordTypeInfos;
        return Object.keys(rtis).find((rti) => rtis[rti].name === recordTypeName);
    }


    async connectedCallback() {
        
        this.isDraftVisibility = true;
        this.documentList = [...this.originaldocumentList];
    }

    refreshCustomerSelection(event){
        this.showCustomerSelection = false;
        this.showSpinner();

        setTimeout(() => {
            this.hideSpinner();
            this.showCustomerSelection = true;
        }, 100);

    }

    async customerunitChanged(event){
        let value  = event.detail.value;
        if(!value){
            this.showErrorMessage('Please Select a valid Customer Unit.');
            this.refreshCustomerSelection();
            return;
        }
        this.unitId = value;
        this.showSpinner();
        let result = await getInitValues({"accountId": this.recordId, "unitId": this.unitId});
        this.hideSpinner();
        if(result.status == 'success'){
            this.initValues = result;
            this.editablePaymentTerms = result.editablePaymentTermMaps;
            this.revisedAggregatedPPs = result.wrapperRevisedList;
            this.originalAggregatedPPs = result.wrapperOriginalList;
            this.selectedPaymentPlanAndItsRevisedInstallments = result.selectedPaymentPlanAndItsRevisedInstallments;
            this.customerUnitId = result.bookingId;
            this.customerUnitsBookingId = result.bookingId;
            this.alldataLoaded = true;
            this.penaltyPercent = result.penaltyPercent;
            // this.unitId = result.unitId;
            this.paymentPlanId = result.paymentPlanId;
            console.log(result);
            // this.refreshTracker();
        }
    }

    originaldates = {};
    modifieddates = {};

    updatedAggregatedPlansHandler(event){
        console.log('event called ==> event.detail from the child component ==> ' , JSON.stringify(event.detail));
        this.compactData = [];
        console.log('isEditable: ', event.detail.isEditable);
        if(event.detail.isEditable){
            this.revisedAggregatedPPs = event.detail.aggregatedPPs;
            event.detail.aggregatedPPs.forEach(itr=>{
                this.compactData.push({
                    DueType: itr.DueType,
                    index: itr.index,
                    isDisabled: itr.isDisabled,
                    isInvoiceGenerated: itr.isInvoiceGenerated,
                    milestoneDays: itr.milestoneDays,
                    SPDate: itr.SPDate,
                    SPName: itr.SPName,
                    SPPercent: itr.SPPercent,
                    SPPayment_Milestone: itr.SPPayment_Milestone
                });
                this.modifieddates[itr.paymentPlanLineItemId] = itr.SPDate;
            });

            this.originalAggregatedPPs.forEach(itr=>{
                this.originaldates[itr.paymentPlanLineItemId] = itr.SPDate;
            });

            for (const paymentLineItemId in this.modifieddates) {
                console.log(`${paymentLineItemId}: ${this.modifieddates[paymentLineItemId]}: ${this.originaldates[paymentLineItemId]}`);
                if(this.modifieddates[paymentLineItemId] != this.originaldates[paymentLineItemId]){
                    this.OriginalPaymentDate = this.originaldates[paymentLineItemId];
                    this.RevisedPaymentDate = this.modifieddates[paymentLineItemId];
                    this.paymentTerm = paymentLineItemId;
                }
            }
            // console.log('compactData: ', JSON.stringify(this.compactData));
            // this.isDisable = true;
            if(this.isDraftVisibility){
                this.selectedPaymentPlanAndItsRevisedInstallments = [];
                this.selectedPaymentPlanAndItsRevisedInstallments = [...event.detail.selectedPaymentPlanAndItsRevisedInstallments];
            }
        }else{
            this.originalAggregatedPPs = event.detail.aggregatedPPs;
        }
        console.log('updatedAggregatedPlansHandler executed---------------------------------------------------------------------------------------------');

    }

    
    handleCancelClick(event){
        // this.dispatchEvent(new CloseActionScreenEvent());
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
    }
    

    async processSubmit(event){
        this.showSpinner();
        // Create Early Settlement Case (Parent Case -> Early Handover Case (src record))
        let recordTypeId = this.getCaseRecordTypeId("Payment Extension");
        if(!this.RevisedPaymentDate || !this.OriginalPaymentDate){
            this.showErrorMessage('Please amend an Installment.');
            this.hideSpinner();
            return;
        }
        const recordInsertInput = {
            "apiName": "Case",
            "fields": {
                "Existing_Customer_Unit__c": this.unitId,
                "AccountId":    this.recordId,
                "Origin": "Salesforce",
                // "Status": this.onsubmitCaseStatus,
                "Status": this.isCustomerPOA ? 'Pending for Legal Team' : this.onsubmitCaseStatus,
                "Is_Customer_POA__c": this.isCustomerPOA,
                "Penalty__c": this.penaltyPercent,
                "Payment_Term__c": this.paymentTerm,
                "Revised_Payment_date__c": this.RevisedPaymentDate,
                "Original_Payment_date__c": this.OriginalPaymentDate,
                "Sales_Booking__c": this.customerUnitsBookingId
            }
        };
        if(recordTypeId)    recordInsertInput.fields["RecordTypeId"] = recordTypeId;
        let missingrequireddocs = this.validateDocuments();
        if(missingrequireddocs){
            this.showErrorMessage('Please Upload mandatory Documents.');
            this.hideSpinner();
            return;
        }
        try {
            let caseResult = await createRecord(recordInsertInput);
            let cvids = [];
            this.mapSafeToSubmit.forEach((rec)=>{
                if(rec.cvId && !cvids.includes(rec.cvId))
                    cvids.push(rec.cvId);
            });
            this.showSuccessMessage('Payment Extension Case created!');
            console.log('caseResult: ',caseResult);
            console.log('caseResult: ',JSON.stringify(caseResult));
            let caseId = caseResult.id;
            console.log('caseId: ',caseId);
            // Aggregated Payment Line Item from revisedAggregatedPPs with parent as Early Settlement
            /* let ppresult = await createPaymentPlanItems({
                "paymentTermsStr": JSON.stringify(this.compactData),
                "caseId": caseId,
                "bookingId": this.customerUnitsBookingId,
                "unitId": this.unitId,
                "paymentPlanId": this.paymentPlanId
            }); */
            // if(ppresult.status == 'success'){
            if(caseId){
                // console.log('payload: ',JSON.stringify(ppresult));
                let docsaveresult = await saveCaseNDocument({"documents": this.finaldocuments, "caseId": caseId})
                console.log(docsaveresult);
                let filesassociation = await associateCaseNContentVersions({caseId: caseId, documents: cvids});
                console.log('filesassociation: ',filesassociation);
                this.hideSpinner();
                // this.showSuccessMessage('Aggregated Payment Line Item created!');
                this.navigateToRecordPage(caseId, 'Case');
            }else{
                this.hideSpinner();
                // this.showErrorMessage(!ppresult.payload? ppresult.body.message : ppresult.payload);
            }
        } catch (error) {
            this.hideSpinner();
            this.showErrorMessage(error.body.message);
        }
        // redirect to the new case.

    }
    showRefreshRevisedTable = true;

    handleRefreshRevisedTable(event){
        this.showRefreshRevisedTable = false;
        this.showSpinner();

        setTimeout(() => {
            this.hideSpinner();
            this.showRefreshRevisedTable = true;
        }, 100);
    }



    
    @track isCustomerPOA = false;
    
    handleCustomerPOAChange(event){
        this.isCustomerPOA  = event.detail.checked;
        this.documentList = [...this.originaldocumentList];
        if(this.isCustomerPOA){
            this.documentList.push(this.poaDoc[0]);
        }
    }
    
    poaDoc = [{
        "docName": "Customer POA  - Document",
        "required": true
    }]
    originaldocumentList = [
        {
            "docName": "Email Copy",
            "required": false
        },{
            "docName": "CRF Copy",
            "required": true
        },{
            "docName": "Passport Copy",
            "required": false
        }
    ];
    @track documentList = [];
    finaldocuments = [];
    @track documentmap = new Map();
    @track mapSafeToSubmit = new Map();
    @track setDlt = new Set();

    validateDocuments(){
        this.finaldocuments = [];
        let hasDocument = false;
        for (let [key, value] of this.documentmap) {
            hasDocument = true;
            console.log(key, value);
            this.finaldocuments.push(value);
        }
        let missingrequireddocs = false;
        if(this.isCustomerPOA){
            this.poaDoc.forEach((rec)=>{
                if(rec.required){
                    missingrequireddocs = (this.documentmap.get(rec.docName) == undefined && this.documentmap.get('_'+rec.docName) == undefined) || (this.documentmap.get(rec.docName) == null && this.documentmap.get('_'+rec.docName) == null);
                }
            });
        }
        if(!missingrequireddocs){
            this.originaldocumentList.forEach((rec)=>{
                if(rec.required){
                    missingrequireddocs = (this.documentmap.get(rec.docName) == undefined && this.documentmap.get('_'+rec.docName) == undefined) || (this.documentmap.get(rec.docName) == null && this.documentmap.get('_'+rec.docName) == null);
                }
            });
        }

        return missingrequireddocs;
    }

    handleAddToMap(event){
        console.log('add to map in action', JSON.stringify(event.detail));

        this.documentmap.set(event.detail.docUniqueName, event.detail.cdId );
        this.mapSafeToSubmit.set(event.detail.cdId, event.detail );
        console.log('process done on updation ');
    }

    handleUpdateToMap(event){
        console.log('check update to map clean end ', JSON.stringify(event.detail));
        let olddata = this.mapSafeToSubmit.get(event.detail.cdId);
        let newdata = event.detail;
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.mapSafeToSubmit.set(event.detail.cdId, newdata );
        this.documentmap.set(event.detail.docUniqueName, event.detail.document__c );
        console.log('process clean ended');
    }
    addToDeleteList(event){
        console.log('check delete event ',JSON.stringify(event.detail));
        this.setDlt.add(event.detail.Id);
        console.log('added for deltion ', JSON.stringify(this.setDlt));
        this.setDlt.forEach((id)=>{
            console.log('check Id action >> ', id);
        });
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

    showSuccessMessage(message){
        const event = new ShowToastEvent({
            title: 'Success',
            message: message,
            variant: 'success',
            mode: 'dismissable'
        });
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


    showSpinner(event){
        this.isLoading = true;
    }
    hideSpinner(event){
        this.isLoading = false;
    }
}