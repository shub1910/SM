import { LightningElement, api, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { createRecord, updateRecord  } from 'lightning/uiRecordApi';
import { getObjectInfo , getPicklistValues} from 'lightning/uiObjectInfoApi';
import CASE_OBJECT from '@salesforce/schema/Case';
import saveCaseNDocument from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import getApproverIds from '@salesforce/apex/PenaltyWaiverController.getApproverIds';
import staticResourceURL from '@salesforce/resourceUrl/DG_CRF_Form_ENG';
import getPenaltyInvoices from '@salesforce/apex/PenaltyWaiverController.getPenaltyInvoices';
import getCustomerUnits from '@salesforce/apex/PenaltyWaiverController.getCustomerUnits';
import PENALTY_SUB_TYPE_FIELD from '@salesforce/schema/Case.Penalty_Sub_Type__c';
import saveDebitMemos from '@salesforce/apex/PenaltyWaiverController.updateCaseOnDebitMemo';
import fetchCRMDocumentDetails from '@salesforce/apex/PenaltyWaiverController.fetchCRMDocumentDetails';
import getCaseNumber from '@salesforce/apex/PenaltyWaiverController.getCaseNumber';



export default class CreatePenaltyWaiver extends NavigationMixin(LightningElement) {
    @api customerunitOptions;
    @api accountId;
    @track isLoading = false;
    @track isCustomerPOA = false;
    @track showCustomerSelection = true;
    STATUS_PENDING_WITH_LEGAL_TEAM = 'Pending for Legal Team';
    STATUS_PENDING_WITH_ACCOUNTANT = 'Pending With Accountant';   
    onsubmitCaseStatus = 'Pending With Manager Approval';
    @track mapSafeToSubmit = new Map();
    selectedUnit;
    penaltyAmount;
    @track comment;
    penaltyReasonOptions = [];

    @track documentList = [];
    @track setDlt = new Set();


    @track caseObjectInfo;
    getCaseRecordTypeId(recordTypeName) {
        const rtis = this.caseObjectInfo?.data?.recordTypeInfos;
        if (!rtis) {
            return null;
        }

        return Object.keys(rtis).find(
            (rti) => rtis[rti].name === recordTypeName
        );
    }

    get penaltyWaiverRecordTypeId() {
        return this.getCaseRecordTypeId('Penalty Waiver');
    }

    get showPenaltyTable() {
        return this.penaltyReason != 'Grace Period Paid';
    }

    
    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseObjectInfo;
    getCaseRecordTypeId(recordTypeName) {
        // Returns a map of record type Ids
        const rtis = this.caseObjectInfo.data.recordTypeInfos;
        return Object.keys(rtis).find((rti) => rtis[rti].name === recordTypeName);
    }

    @wire(getPicklistValues, {
        recordTypeId: '$penaltyWaiverRecordTypeId',
        fieldApiName: PENALTY_SUB_TYPE_FIELD
    })
    wiredPicklistValues({ data, error }) {
        if (data) {
            this.penaltyReasonOptions = data.values;
        }
    }
    showErr = false;
    async connectedCallback() {
        if (this.accountId) {
            console.log('inside connected callback');
            try {
                let result = await getCustomerUnits({accountId: this.accountId});
                console.log('result: ',result);
                this.customerunitOptions = result;
            }catch (error) {
                console.log('error: ',error);
            }
        }
    }

     fetchDocuments(){
        fetchCRMDocumentDetails({penaltySubType: this.penaltyReason})
        .then(result => {
            this.documentList = result;
            console.log('*****this.documentList: ', this.documentList);
        })
    }

    get hasCustomerUnits(){
        return this.customerunitOptions && (this.customerunitOptions.length || this.customerunitOptions.size);
    }

    paginatedPenaltyInvoices(){
        return this.penaltyInvoices;
    }

    @track penaltyInvoices;
    async handleSelectionChange(event) {
        this.penaltyInvoices = event.detail.invoices;
        this.penaltyAmount = event.detail.totalAmount;
        this.isAllInvoicesChecked = event.detail.isAllChecked;
    }


    refreshCustomerSelection(event){
        this.showCustomerSelection = false;
        this.showSpinner();

        setTimeout(() => {
            this.hideSpinner();
            this.showCustomerSelection = true;
        }, 100);

    }

    showError(message){
        this.showErr = true;
        this.errMsg = message ? message : 'Error..';
    }
    resetError(){
        this.showErr = false;
    }

    @track showFullForm = false;
    @track showAmountErr = false;
    async handleUnitChange(event){
        let value  = event.detail.value;
        if(!value){
            this.showErrorMessage('Please Select a valid Customer Unit.');
            this.refreshCustomerSelection();
            return;
        }
        this.selectedUnit = value;
        this.resetError();
        let penaltyInvoices = await getPenaltyInvoices({customerUnitId: this.selectedUnit});
        this.penaltyInvoices = penaltyInvoices;
        if(!this.penaltyInvoices || !this.penaltyInvoices.length){
            this.showError('No Penalty for the selected Unit.');
            this.showFullForm = false;
        }else{
            this.showFullForm = true;
        }
       
    }

    handleCRFFormClick(event){
        // Create a link element
        const link = document.createElement('a');
        link.href = staticResourceURL;
        link.target = '_blank';
        link.download = 'CRF_Form.pdf'; // Set the desired file name

        // Append the link to the body (necessary for Firefox)
        document.body.appendChild(link);

        // Programmatically click the link to trigger the download
        link.click();

        // Remove the link from the document
        document.body.removeChild(link);

    }
    
    async handlePenaltyReasonChange(event){
        let value  = event.detail.value;
        this.penaltyReason = value;
        // Uncheck all penalty invoices
        if (this.penaltyInvoices && this.penaltyInvoices.length) {
            this.penaltyInvoices = this.penaltyInvoices.map(inv => ({ ...inv, isChecked: false }));
        }
        this.isAllInvoicesChecked = false;
        this.penaltyAmount = 0;
        if(this.penaltyReason){
             this.fetchDocuments();
        }
    }

    @track approvers = [];
    @track isAllInvoicesChecked = false;
    async storeApprovers(){
        let result;
        try {
            
            result = await getApproverIds({penaltyAmount: this.penaltyAmount, penaltyReason: this.penaltyReason});
            console.log('approver result: ',result);
        } catch (error) {
            result = [];
            console.log(error);
        }
        
        this.approvers = result;
    }

    handleCustomerPOAChange(event){
        this.isCustomerPOA  = event.detail.checked;
        this.documentList = [...this.originaldocumentList];
        if(this.isCustomerPOA){
            this.documentList.push(this.poaDoc[0]);
        }
    }
    handlePenaltyAmountChange(event){
        this.penaltyAmount = event.detail.value;
    }
    handleRebateTypeChange(event){
        this.rebateType = event.detail.value;
    }
    handleComments(event){
        this.comment = event.detail.value;
    }

    validateFormFields(){
        const isInputsCorrect = [...this.template.querySelectorAll('lightning-input')]
            .reduce((validSoFar, inputField) => {
                inputField.reportValidity();
                return validSoFar && inputField.checkValidity();
            }, true);
        console.log(isInputsCorrect);
        
        if(!this.penaltyReason){
            this.showErrorMessage('Please enter penalty sub type');
            return false;
        }
         
        if(!this.comment){
            this.showErrorMessage('Please enter notes');
            return false;
        }
        if(!this.selectedUnit){
            this.showErrorMessage('Please select Customer Unit');
            return false;
        }

        const selectedRecords = this.penaltyInvoices.filter(row => row.isChecked);
        console.log('selectedRecords>>'+JSON.stringify(selectedRecords));
        if (this.penaltyReason != 'Grace Period Paid' && selectedRecords.length === 0) {
            // Optional: show an error or toast
            this.showErrorMessage('Please select at least one record.');
            return false;
        }
        return isInputsCorrect;
    }

    handleCancel(event){
        const cancelEvent = new CustomEvent("cancel", { detail: true });
        // Dispatches the event.
        this.dispatchEvent(cancelEvent);
    }
    async handleSubmit(event){
        if(!this.validateFormFields()) return;
        this.showSpinner();

        const missingDocs = this.documentList.filter(
            (doc) => doc.required && !doc.uploaded
        );
        let cvids = [];
        let isValid = true;

        this.mapSafeToSubmit.forEach((rec) => {
            if (isValid) {
                if (rec.cvId && !cvids.includes(rec.cvId)) cvids.push(rec.cvId);
                if (!rec.safe) {
                    isValid = false;
                }
            }
        });
        if (missingDocs.length > 0) {
            this.errormsg = 'Error : Please upload all required document(s)';
            return;
        }

        let recordTypeId = this.getCaseRecordTypeId("Penalty_Waiver");
        recordTypeId = !recordTypeId ? this.getCaseRecordTypeId("Penalty Waiver") : recordTypeId;
        console.log('comment'+this.comment);
        const recordInsertInput = {
            "apiName": "Case",
            "fields": {
                "AccountId": this.accountId,
                "Origin": "Salesforce",
                "Status": this.isCustomerPOA ? this.STATUS_PENDING_WITH_LEGAL_TEAM : this.penaltyReason === 'Grace Period Paid' ? 'Pending With Accountant' : this.onsubmitCaseStatus,
                "Amount__c": this.penaltyAmount,
                "Penalty_Sub_Type__c": this.penaltyReason,
                "Comments__c": this.comment,
                "Is_Customer_POA__c": this.isCustomerPOA,
                "Existing_Customer_Unit__c": this.selectedUnit
            }
        };
        console.log(recordInsertInput);
        recordInsertInput.fields.RecordTypeId = recordTypeId;
        try {
            let caseResult = await createRecord(recordInsertInput);
            this.showSuccessMessage('Penalty Waiver Case created!');
            console.log('caseResult: ', caseResult);
            let caseId = caseResult.id;
            // Fetch the auto-generated CaseNumber
            let caseNumber = await getCaseNumber({ caseId: caseId });

            // Update Subject with CaseNumber
            await updateRecord({
                fields: {
                    Id: caseId,
                    Subject: `Penalty Waiver : ${caseNumber}`
                }
            });
            if(caseId){
                let debitMemoToBeWaivedOff = [];
                this.penaltyInvoices.filter((inv) => {
                    if (inv.isChecked) {
                        debitMemoToBeWaivedOff.push(inv.Id);
                    }
                });
                console.log('debitMemoToBeWaivedOff: ',debitMemoToBeWaivedOff);
                let pwrresult = await saveDebitMemos({debitMemoIdList: debitMemoToBeWaivedOff, caseId: caseId});
                console.log('pwrresult: ',pwrresult);
                if (cvids && cvids.length) {
                    associateCaseNContentVersions({ caseId: caseId, documents: cvids })
                    .then((res) => {
                        console.log('associateCaseNContentVersions result ==>', res);
                    })
                    .catch((err) => {
                        console.log('associateCaseNContentVersions error ==>', err);
                    });
                }               
                this.hideSpinner();
                this.navigateToRecordPage(caseId, 'Case');
            }else{
                this.hideSpinner();
            }
        } catch (error) {
            this.hideSpinner();
            this.showErrorMessage(error.body.message);
            
        }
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
    showSpinner(event){
        this.isLoading = true;
    }
    hideSpinner(event){
        this.isLoading = false;
    }

     @track allRequiredUploaded = false;
    handleUpdateToMap(event) {
        let olddata = this.mapSafeToSubmit.get(event.detail.cdId);
        let newdata = event.detail;
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.mapSafeToSubmit.set(event.detail.cdId, newdata);
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if (obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.documentList = uploadDocComp.getStatus().docList;
        console.log("documentList ==>", JSON.stringify(this.documentList));
    }
    handleAddToMap(event) {
        let cdId = event.detail.cdId;
        console.log('****cdId : ', cdId);
        let datanew = JSON.parse(JSON.stringify(event.detail));
        console.log("datanew ==>", JSON.stringify(datanew));
        this.mapSafeToSubmit.set(cdId, datanew);
        console.log("mapSafeToSubmit ==>", this.mapSafeToSubmit);
    }
    spinnerHandler(event) {
        this.isLoading = event.detail.isLoading;
    }
}