import { LightningElement, api,track} from 'lwc';
import reverseMemo from '@salesforce/apex/ReverseCreditDebitMemoController.reverseMemo';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import LightningConfirm from "lightning/confirm";
export default class ReverseCreditAndDebitMemo extends LightningElement {
    @api recordId;
    @api objectApiName;
    @track objectLabel;
    @track isLoading = false;
    @api invoke() {

        console.log('Inside invoke');
        this.handleConfirmClick();
    }
     async handleConfirmClick() {
        this.objectLabel = this.objectApiName == 'Credit_Memo__c' ? 'Credit Memo' :
                this.objectApiName == 'Debit_Memo__c'  ?   'Debit Memo' : '';
        const result = await LightningConfirm.open({
            message: "Are you sure you want to reverse "+this.objectLabel+"?",
            variant: "header",
            theme: "warning",
            label: "Reverse "+ this.objectLabel});
        if (result) {
            this.isLoading = true;
            const recordIdList = [this.recordId];
            if (this.recordId && this.objectApiName) {
                reverseMemo({ memoRecordIdList: recordIdList})
                .then(result => {
                    this.isLoading = false;
                    this.handleToastMessage('Success',result);
                })
                .catch(error => {
                    this.isLoading = false;
                    this.handleToastMessage('Error','Unexpected error: ' + JSON.stringify(error));
                });
            }
        }
     }

    handleToastMessage(toastType, message){
        var variant;
        toastType == "Success" ? variant = "success" : (toastType == "Error" ? variant = "error": variant = "");
        const event = new ShowToastEvent({
            title: toastType,
            message: message,
            variant: variant,
            mode: "dismissable"
          });
        this.dispatchEvent(event);
        setTimeout(() => {window.location.reload()},2000)
    }
}