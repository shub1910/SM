import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getDocumentListfromcontent from '@salesforce/apex/UploadFileswithStandardDocuController.getDocumentListfromcontent';
import getDocumentPreview from '@salesforce/apex/UploadFileswithStandardDocuController.getPriviewURLForDoc';

export default class DocumentPreviewComponent extends NavigationMixin(LightningElement) {
    @api recordId;
    @track uploadedDocList = [];
    @track isLoaded = false;
    @track error;

    connectedCallback() {
        this.loadDocuments();
    }

    loadDocuments() {
        this.isLoaded = true;
        getDocumentListfromcontent({ recordId: this.recordId })
            .then(result => {
                this.uploadedDocList = result || [];
                this.error = null;
            })
            .catch(error => {
                this.error = 'Error loading documents';
                this.uploadedDocList = [];
            })
            .finally(() => {
                this.isLoaded = false;
            });
    }

    get hasDocuments() {
        return Array.isArray(this.uploadedDocList) && this.uploadedDocList.length > 0;
    }

    documentPreviewHandler(event) {
        getDocumentPreview({ documentId: event.currentTarget.dataset.id })
            .then(result => {
            })
            .catch(error => {
            });
        
        this[NavigationMixin.Navigate]({
            type: 'standard__namedPage',
            attributes: {
                pageName: 'filePreview'
            },
            state: {
                selectedRecordId: event.currentTarget.dataset.id,
            }
        });
    }
}