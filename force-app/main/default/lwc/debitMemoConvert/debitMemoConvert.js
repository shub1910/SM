import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import LightningConfirm from "lightning/confirm";
import convertDebitMemo from '@salesforce/apex/ProformaConvertToActualController.convertDebitMemo';

export default class DebitMemoConvert extends NavigationMixin(LightningElement) {
    _recordId;

    @api set recordId(value) {
        this._recordId = value;
        this.handleConfirmClick();
    }
    get recordId() {
        return this._recordId;
    }

    async handleConfirmClick() {
        const result = await LightningConfirm.open({
            message: "Are you sure you want to convert this Debit Memo?",
            variant: "header",
            theme: "warning",
            label: "Convert Debit Memo"
        });

        if (result) {
            convertDebitMemo({ debitMemoId: this.recordId })
                .then((result) => {
                    if(result.responseMsg === 'success'){
                        this.showToastAlert('Success', 'success', result.IdOrErrorMsg);
                    } else {
                        this.showToastAlert('Error', 'error', result.IdOrErrorMsg);
                    }
                })
                .catch((error) => {
                    this.showToastAlert('Error', 'error', 'Debit Memo conversion failed.');
                    console.error(error);
                });

            setTimeout(() => {
                this.navigateToRecordPage();
            }, 2000);
        } else {
            this.closeAction();
        }
    }

    navigateToRecordPage(){
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'Debit_Memo__c',
                actionName: 'view'
            }
        });
    }

    showToastAlert(title, type, msg){
        const evt = new ShowToastEvent({
            title: title,
            message: msg,
            variant: type,
        });
        this.dispatchEvent(evt);

        setTimeout(() => {
            window.location.reload();
        }, 3000);
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}