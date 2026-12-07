import { api, LightningElement } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import sendAgencyNOCViaDocusign from '@salesforce/apex/Send_Document_Via_Docusign_Controller.sendAgencyNOCViaDocusign';
import getDocumentListfromcontent from '@salesforce/apex/UploadFileswithStandardDocuController.getDocumentListfromcontent';

export default class SendAgencyNOCViaDocusign extends NavigationMixin(LightningElement) {
    @api recordId;
    loading = false;
    uploadedDocList;
    buttonDisabled = true;

    async connectedCallback(){
        //this.showSpinner();
        this.iterativeCallTillRecordIdPopulated();
    }

    iterativeCallTillRecordIdPopulated(){
        setTimeout(() => {
            if(this.recordId) {
                console.log(this.recordId);
                getDocumentListfromcontent({ recordId: this.recordId })
                .then(result => {
                    console.log('REsult=====>> ', result)
                    this.uploadedDocList = result;
                    //add selected cehckbox boolean
                    this.uploadedDocList = result.map(item => {
                        const dateObj = new Date(item.createdDate);
                        const options = {
                            year: 'numeric',
                            month: 'short',
                            day: '2-digit',
                            hour: '2-digit',
                            minute: '2-digit',
                            hour12: true
                        };
                        return {    
                            ...item,
                            selected: false,
                            formattedDate: dateObj.toLocaleString('en-US', options)
                        }
                    });

                    this.uploadedDocList = this.uploadedDocList.filter(row => row.documentType === 'NOC');

                }).catch(error => {
                    console.log('Errorr======>> ', error)
                })
                //this.sendAgencyAgreement();
            }
            else this.iterativeCallTillRecordIdPopulated();
        }, 1000);


    }

    sendAgencyAgreement(){
        const selectedIds = this.selectedDocumentIds;

        sendAgencyNOCViaDocusign({ "agencyId": this.recordId, "documentType" : "NOC" , "documentIds": selectedIds})
        .then(result => {
            if(result == 'success') this.showSuccessMessage('Agency NOC sent successfully!');
            else this.showErrorMessage(result);
            this.hideSpinner();
            this.closeAction();
        })
        .catch(error => {
            console.log('error occurred', JSON.stringify(error));
            this.showErrorMessage(error.body.message);
            this.hideSpinner();
            this.closeAction();
        });
    }

    closeAction(){
        this.dispatchEvent(new CloseActionScreenEvent());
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
        this.loading = true;
    }
    
    hideSpinner(event){
        this.loading = false;
    }

    handleCheckboxChange(event) {
        const rowName = event.target.dataset.rowName;
        const isChecked = event.target.checked;

        this.uploadedDocList = this.uploadedDocList.map(row => {
            if (row.documentID === rowName) {
                return { ...row, selected: isChecked };
            }
            return row;
        });

        console.log(this.selectedRows);

        this.buttonDisabled = !this.isButtonDisabled;
        
    }

    get selectedRows() {
        return this.uploadedDocList.filter(row => row.selected);
    }

    get isButtonDisabled(){
        return this.uploadedDocList.filter(row => row.selected).length > 0;
    }

    get selectedDocumentIds() {
        return this.uploadedDocList
            .filter(row => row.selected)
            .map(row => row.documentID);
    }

    uploadDocHandler(){
        this.showSpinner();
        this.sendAgencyAgreement();
    }

}