import { LightningElement,track,api } from 'lwc';
import createCase from '@salesforce/apex/CustomerDetailsSrController.createCaseForLitigation';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { NavigationMixin } from 'lightning/navigation';
export default class CustomerUnitLitigation extends NavigationMixin(LightningElement) {

    customerDescription=''
    @track isLoading= false;
    cancel = false;
    @api accId;
    @api requestType;
    @api customerUnit;
    status=''
    @track courtCaseChecked = false; // Tracks the checkbox state
    @track litigationReason = '';
    @track courtCaseDetails = '';
    @track stage = '';
    @track settlementAdvised = '';
    @track finalDecision = '';
    @track stageOptions = [
        { label: 'Open', value: 'Open' },
        { label: 'Pending', value: 'Pending' }
    ];

    handleDescription(event){
        this.customerDescription=event.target.value
    }

    handleCancel(){
        console.log('cancel-----'+this.cancel);
        this.cancel = true;
        const cancelEvent = new CustomEvent("cancel", { detail: true });
        // Dispatches the event.
        this.dispatchEvent(cancelEvent);
    }

    saveCase() {
        this.isLoading = true;
        this.status = 'Pending with Legal Team';
    
        // Validate inputs with 'validate' class
        const allValid = [...this.template.querySelectorAll('.validate')]
            .reduce((isValidSoFar, input) => {
                if (!input.reportValidity()) {
                    isValidSoFar = false;
                }
                return isValidSoFar;
            }, true);
    
        if (!allValid) {
            this.isLoading = false;
            this.showToast('Error', 'Please fill out all required fields correctly.', 'error');
            return;
        }
    
        let casedtl = { 'sobjectType': 'Case' };
        casedtl.AccountId = this.accId;
        casedtl.Existing_Customer_Unit__c = this.customerUnit;
        casedtl.Description = this.customerDescription;
        casedtl.Status = this.status;
        casedtl.Origin = 'Salesforce';
        casedtl.Litigation_Reason__c = this.litigationReason;
        casedtl.Court_Case__c = this.courtCaseChecked;
        casedtl.Court_Case_Details__c = this.courtCaseDetails;
        casedtl.Stage__c = this.stage;
        casedtl.Settlement_Advised__c = this.settlementAdvised;
        casedtl.Final_Decision__c = this.finalDecision;
    
        if (this.validationCheck()) {
            createCase({ caseDetails: casedtl, requestType: this.requestType })
                .then(result => {
                    if (result.status == 'Success') {
                        console.log('result ', result);
                        this.navigatingToCase(result.cs.Id);
                        this.isLoading = false;
                        this.showToast('Success', 'The Case has been created Successfully', 'success');
                    } else if (result.status == 'exist') {
                        this.isLoading = false;
                        this.showToast('Error', 'The case already exists for the selected customer unit', 'error');
                    } else {
                        this.isLoading = false;
                        this.showToast('Error', result.status, 'error');
                    }
                })
                .catch(error => {
                    this.isLoading = false;
                    console.log(error);
                });
        } else {
            this.isLoading = false;
        }
    }
    

    showToast(title,message,variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
            mode: 'dismissible'
        });
        this.dispatchEvent(evt);
    }

    navigatingToCase(caseId){
        this[NavigationMixin.Navigate]({
                    "type": 'standard__recordPage',
                    "attributes": {
                        "recordId": caseId,
                        "objectApiName": "Case",
                        "actionName": "view"
                    }
                });
    }

    validationCheck(){
        let isvalid=true;
        if(this.courtCaseChecked == true && (this.courtCaseDetails =='' ||  this.courtCaseDetails ==null)){
            isvalid = false
            this.showToast('Error','Court Case Details is required when Court case is checked.','error'); 
        }
         else if(this.customerDescription =='' &&  this.courtCaseDetails ==null){
            isvalid = false
            this.showToast('Error','Description is not Empty','error'); 
        }
        return isvalid
    }

    handleChange(event) {
        const field = event.target.name;

        if (field === 'courtCase') {
            this.courtCaseChecked = event.target.checked;
        } else if (field === 'litigationReason') {
            this.litigationReason = event.target.value;
        } else if (field === 'courtCaseDetails') {
            this.courtCaseDetails = event.target.value;
            //this.validateCourtCaseDetails();
        } else if (field === 'stage') {
            this.stage = event.target.value;
        } else if (field === 'settlementAdvised') {
            this.settlementAdvised = event.target.value;
        } else if (field === 'finalDecision') {
            this.finalDecision = event.target.value;
        }
    }
}