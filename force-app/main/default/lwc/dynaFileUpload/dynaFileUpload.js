import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import uploadDocument from '@salesforce/apex/UploadFileController.uploadDocument';
import deleteFileFromApex from '@salesforce/apex/UploadFileController.deleteFile';
import { reduceErrors } from 'c/ldsUtils';

export default class DynaFileUpload extends LightningElement {

    @api label;                    
    @api documentType;             
    @api maxFileSizeMB;            
    @api allowMultiple = false;            
    @api acceptedFormats;
    @api required = false;
    @api disabled = false;

    @api uploadedFiles = [];
    isfileUploading = false;
    @track errorMessage = '';
    @track deletingFileIds = [];

    // Default settings
    defaultSettings = {
        allowMultiple: true,
        maxFileSizeMB: 4,
        showPreview: true,
        acceptedFormats: ['.xlsx', '.xls', '.png', '.doc', '.pdf', '.jpg', '.jpeg', '.tif', '.docx'],
        files: []
    };

    connectedCallback() {
        this.allowMultiple = this.allowMultiple ?? this.defaultSettings.allowMultiple;
        this.maxFileSizeMB = this.maxFileSizeMB ?? this.defaultSettings.maxFileSizeMB;
        this.acceptedFormats = this.acceptedFormats ?? this.defaultSettings.acceptedFormats;
        this.uploadedFiles = this.uploadedFiles ?? this.defaultSettings.files;
    }

    get computedFormats() {
        return this.acceptedFormats.join(',');
    }

    get showError() {
        return this.errorMessage && this.errorMessage !== '';
    }

    get filesWithDeletingState() {
        return this.uploadedFiles.map(file => ({
            ...file,
            isDeleting: this.deletingFileIds.includes(file.contentDocumentId)
        }));
    }

    handleFileUpload(event) {
        const files = event.target.files;
        if (!files || files.length === 0) return;

        const MAX_FILE_SIZE = (this.maxFileSizeMB || 10) * 1024 * 1024;

        Array.from(files).forEach(file => {

            if (file.size > MAX_FILE_SIZE) {
                this.showToast('Error', `File exceeds ${this.maxFileSizeMB} MB: ${file.name}`, 'error');
                return;
            }

            this.isfileUploading = true;

            this.convertFileToBase64(file)
                .then(base64 => uploadDocument({
                    base64: base64,
                    filename: file.name,
                    docType: this.documentType
                }))
                .then(result => {
                    const fileObj = {
                        contentVersionId: result.contentVersionId,
                        contentDocumentId: result.contentDocumentId,
                        fileName: file.name,
                        documentType: this.documentType
                    };

                    this.uploadedFiles = [...this.uploadedFiles, fileObj];
                    this.dispatchFileChange();
                    this.validate();
                })
                .catch(error => {
                    this.showToast('Error', reduceErrors(error).join(', '), 'error');
                })
                .finally(() => {
                    this.isfileUploading = false;
                });
        });
    }

    handlePreview(event) {
        const docId = event.currentTarget.dataset.id;
        if (docId) {
            window.open(`/lightning/r/ContentDocument/${docId}/view`, '_blank');
        }
    }

    removeFile(event) {
        const contentDocId = event.currentTarget.dataset.id;

        // Add to deleting set
        this.deletingFileIds = [...this.deletingFileIds, contentDocId];

        deleteFileFromApex({ contentDocId })
            .then(() => {
                this.uploadedFiles = this.uploadedFiles.filter(f => f.contentDocumentId !== contentDocId);
                this.dispatchFileChange();
                this.validate();
                this.showToast('Success', 'File deleted successfully', 'success');
            })
            .catch(error => {
                this.showToast('Error', reduceErrors(error).join(', '), 'error');
            })
            .finally(() => {
                // Remove from deleting set
                this.deletingFileIds = this.deletingFileIds.filter(id => id !== contentDocId);
            });
    }

    convertFileToBase64(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => resolve(reader.result.split(',')[1]);
            reader.onerror = error => reject(error);
            reader.readAsDataURL(file);
        });
    }

    dispatchFileChange() {
        this.dispatchEvent(new CustomEvent('filechange', {
            detail: { files: this.uploadedFiles, label: this.label }
        }));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant,
            mode: 'dismissable'
        }));
    }

    @api
    validate() {
        let isValid = true;
        this.errorMessage = '';

        if (this.required && (!this.uploadedFiles || this.uploadedFiles.length === 0)) {
            isValid = false;
            this.errorMessage = `${this.label} is required`;
            const inputEl = this.template.querySelector('lightning-input');
            if (inputEl) {
                inputEl.focus();
            }
        }

        return { isValid, errorMessage: this.errorMessage };
    }
}