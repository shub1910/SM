import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';

import generateFGRAgreement from '@salesforce/apex/GenerateFGRAgreementController.getCustomerUnitsAndGenerateFGRAgreement';
import saveFGRAsDocument from '@salesforce/apex/GenerateFGRAgreementController.saveFGRAsDocument';

export default class GenerateFGRAgreement extends LightningElement {
    @track pdfUrl;
    @track fgrId;
    @track isLoading = false;
    //@track hasFile = false;

    _recordId;

    @api
    get recordId() {
        return this._recordId;
    }

    set recordId(value) {
        this._recordId = value;
        if (value) {
            console.log('recordId available:', value);
            this.generateAgreement();
        }
    }

    async generateAgreement() {
        try {
            this.isLoading = true;
            const result = await generateFGRAgreement({ salesBookingId: this.recordId });
            console.log('generateFGRAgreement result:', result);

            if (result) {
                this.fgrId = result.fgrId;
                //this.pdfUrl = '/apex/FGR_AGREEMENT?id=' + result;
                //--Added by Suresh
                const vfPage = result.isBusinessAccount ? 'FGR_ROI' : 'FGR_Agreement';
                this.pdfUrl = `/apex/${vfPage}?id=${this.fgrId}`;
                //this.hasFile = result.hasFile;
                this.vfPageName = vfPage;
                this.showToastAlert('success', 'PDF generated. Preview it below.');
            } else {
                this.showToastAlert('error', 'Unable to generate FGR PDF.');
            }
        } catch (error) {
            console.error('Error generating FGR Agreement:', error);
            this.showToastAlert('error', 'Error generating FGR: ' + (error.body?.message || error.message));
        } finally {
            this.isLoading = false;
        }
    }

    async saveDocument() {
        try {
            this.isLoading = true;
            const saveResult = await saveFGRAsDocument({
                 fgrId: this.fgrId ,
                 vfPageName: this.vfPageName
                 });
            console.log('PDF saved as ContentVersion ID:', saveResult);
            this.showToastAlert('success', 'PDF saved successfully.');
            //this.hasFile = true;
            getRecordNotifyChange([{recordId: this.recordId}]);
            this.closeAction();
        } catch (error) {
            console.error('Error saving PDF:', error);
            this.showToastAlert('error', 'Error saving PDF: ' + (error.body?.message || error.message));
        } finally {
            this.isLoading = false;
        }
    }

    downloadPDF() {
        if (this.pdfUrl) {
            window.open(this.pdfUrl, '_blank');
        }
    }

    showToastAlert(type, msg) {
        this.dispatchEvent(new ShowToastEvent({
            message: msg,
            variant: type
        }));
    }

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}