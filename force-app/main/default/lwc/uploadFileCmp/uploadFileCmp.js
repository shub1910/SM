import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';

import updateEOIStatus from '@salesforce/apex/UploadFileController.updateEOIStatus';
import getDocumentListfromcontent from '@salesforce/apex/UploadFileController.getDocumentListfromcontent';
import getDocumentPreview from '@salesforce/apex/UploadFileController.getPriviewURLForDoc';
import updateDocumentType from '@salesforce/apex/UploadFileController.updateDocumentType';
import newVersion from '@salesforce/apex/UploadFileController.newVersion';
import { NavigationMixin } from 'lightning/navigation';

import CONTENT_VERSION_OBJ from '@salesforce/schema/ContentVersion';
import DOCUMENT_TYPE_FIELD from '@salesforce/schema/ContentVersion.Document_Type__c';
import uploadDocument from '@salesforce/apex/UploadFileController.uploadDocument';
import deleteFileFromApex from '@salesforce/apex/UploadFileController.deleteFile';



export default class UploadFileCmp extends NavigationMixin(LightningElement) {
    @api documentListData = [];
    @api tempDocumentListData = [];
    @api countOfData = 0;
    @api isLoaded = false;
    @api newFileData = {
        'fileName': '',
        'base64': '',
        'recordId': ''
    };
    @api newDocrecordId = '';
    @track uploadedDocList = [];
    @api recordId;
    @api objectAPIName = '';
    @track newUploadedFileName = '';
    @track newUploadedFileBlob = '';
    @track showProofOfPayment = false;
    @track hasDocumentList = false;
    leadId = '';
    @track invalidData = true;
    lead_Id = '';
    @track isShowModal = false;
    contentDocId;
    fileType = '';
    fileName = '';
    isExceedFileDetected = false;
    otherDocumentContentVersionId = '';
    @api showFileUploadColumn;
    @api showFileUploadButton;
    @api showEOIDocuementsUpload;

    get acceptedFormats() {
        return ['.xlsx', '.xls', '.png', '.doc', '.pdf', '.jpg', '.jpeg', '.tif','.docx'];
    }

    get disableSubmit(){
        return this.documenttype == null || this.documenttype == undefined || this.documenttype == '' || this.invalidData || this.uploadedFiles.length==0 ; 
    }

    doctypePickVal;

    @wire(getObjectInfo, { objectApiName: CONTENT_VERSION_OBJ })
    contentversionobjectInfo;

    @wire(getPicklistValues, { recordTypeId: '$contentversionobjectInfo.data.defaultRecordTypeId', fieldApiName: DOCUMENT_TYPE_FIELD })
    documentTypePicklistValues({ data, error }) {
        if (data) {
            this.doctypePickVal = data.values;
            console.log('data: ', data);
        } else if (error) {
            console.log('error', error);
        }
    }

    @track doctypePickValEOI = [
        { label: 'Trade License', value: 'Trade License' },
        { label: 'Passport', value: 'Passport' },
        { label: 'National ID', value: 'National ID' },
        { label: 'Bank Transfer Copy', value: 'Bank Transfer Copy' },
        { label: 'POS Receipt', value: 'POS Receipt' },
        { label: 'Cheque Copy', value: 'Cheque Copy' },
        { label: 'EOI Form', value: 'EOI Form' },
        { label: 'Cash Payment Proof', value: 'Cash Payment Proof' },
        { label: 'Others', value: 'Others' }]
        
    showModalBox() {
        this.isShowModal = true;
        this.uploadedFiles = [];
        console.log('Picklist Values ', this.doctypePickVal);
    }
    @track isShowModalEOI = false;
    showModalBoxEOI(){
        this.isShowModalEOI = true;
        this.uploadedFiles = [];

        console.log('Picklist Values ', this.doctypePickValEOI);
        getRequiredDocsEOI({recordId : this.recordId})
        .then(result=>{
            if(result!=null){

            }
        })
    }

    hideModalBox() {
        this.isShowModal = false;
        this.isShowModalEOI = false;
    }

    disclaimerMSG = 'Disclaimer : File size upto 6MB is only allowed to upload.';

    connectedCallback() {
        console.log(this.recordId);
        if(this.recordId == undefined || this.recordId == null){
            const urlParams = new URLSearchParams(window.location.search);
            this.recordId = urlParams.get('recordId');
            console.log('Parsed Record ID:', this.recordId);
        }
        if (typeof window !== 'undefined' && (window.location.href.includes('Verify_AML') || window.location.href.includes('Verification_Check'))) {
            this.showFileUploadButton = true;
        }
        getDocumentListfromcontent({ recordId: this.recordId })
            .then(result => {
                console.log('Result=====>> ', result);
                this.uploadedDocList = result;
            }).catch(error => {
                console.log('Error======>> ', error);
            });

        this.countOfData = (this.documentListData.length > 0) ? this.documentListData.length : 0;
        this.tempDocumentListData.push.apply(this.tempDocumentListData, this.documentListData);
        console.log('connectedCallback ' + this.documentListData.length);
        console.log('in connected callback ', JSON.stringify(this.documentListData));
        this.hasDocumentList = this.documentListData.length > 0;

        for (var i = 0; i < this.documentListData.length; i++) {
            this.lead_Id = this.documentListData[i].leadId;
        }
        console.log('lead_Id ', this.lead_Id);
    }

    renderedCallback() {
        this.countOfData = (this.documentListData.length > 0) ? this.documentListData.length : 0;
        this.hasDocumentList = this.documentListData.length > 0;
        console.log('rendered callback ==> this.documentListData ==> ', JSON.stringify(this.documentListData));
    }

    displayOtherBankValue = false;
    otherBankValue = '';

    handleDocTypeChange(event) {
        if (event.target.value == 'Proof of Payment') {
            this.showProofOfPayment = true;
            this.invalidData = true;
        } else {
            this.showProofOfPayment = false;
            this.invalidData = false;
        }
        if (this.objectAPIName.includes('Agency__c') && event.target.value.includes('Others')) {
            this.displayOtherBankValue = true;
        } else {
            this.displayOtherBankValue = false;
        }
        this.handleDocTypeChangeHandler(event);
    }

    documenttype;

    handleDocumentType(event) {
        this.invalidData = false;
        this.documenttype = event.detail.value;
        console.log('document Type====>', this.documenttype);
    }

    documentId;
    docuType;

    uploadDocHandler(event) {
        const isEOI = event.target.dataset.name == 'EOI' ? true : false;
        this.hideModalBox();
        console.log('contentDocId id', this.contentDocId);
        if (this.contentversionid) {
            updateDocumentType({ contentDocId: this.contentDocId, doctype: this.documenttype })
                .then(result => {
                    console.log('Updated content version result ', result);
                    return getDocumentListfromcontent({ recordId: this.recordId });
                })
                .then(result => {
                    console.log('Result=====>> ', result);
                    this.uploadedDocList = result;
                    if(isEOI){
                        return this.updateEOIStatusAfterUpload();
                    }
                    this.isShowModal = false; // close modal if open
                })
                .catch(error => {
                    console.log('Error======>> ', error);
                    this.showToast('Error', 'Error updating document type or fetching documents', 'error');
                });
        }

        this.documentId = this.uploadedDocList.documentId;
        this.docuType = this.documenttype;
        console.log('for apex===>', this.uploadedDocList[0]?.documentId);
        console.log('document Type====>', this.documenttype);
    }

    handleDocTypeChangeHandler(event) {
        let checkDuplicate = false;
        this.documentListData.forEach((docList) => {
            if (!event.target.value.includes('Others') && !event.target.value.includes('Proof of Payment') && event.target.value.includes(docList.documentType)) {
                checkDuplicate = true;
                this.showToast('', 'The file is already uploaded, please try to re upload on the same document again.', 'error');
            }
        });
        this.invalidData = checkDuplicate;
    }

    contentversionid;
    contentDocumentId;
    @track newVersionData = {};

    openfileUploadNew(event) {
        const file = event.target.files[0];
        this.newVersionData = event.target.dataset;
        console.log('file openfileUpload ==>', file);
        var reader = new FileReader();
        console.log('Reader ==>', reader);
        reader.onload = () => {
            var base64 = reader.result.split(',')[1];
            this.updateVersionData(base64, file.name);
        };
        reader.readAsDataURL(file);
    }

    updateVersionData(base64value, filename) {
        newVersion({ base64: base64value, filename: filename, contentDocumentId: this.newVersionData.id, recordId: this.recordId, docType: this.newVersionData.doctype })
            .then(result => {
                this.uploadedDocList = result;
                console.log('result........', result);
                this.newVersionData = {};
                // this.updateEOIStatusAfterUpload();
            })
            .catch(error => {
                this.showToast('Error', 'Error uploading new version', 'error');
                console.error(error);
            });
    }

    updateEOIStatusAfterUpload() {
        this.isLoaded = true;
        return updateEOIStatus({ recordId: this.recordId })
            .then((result) => {
                console.log('result: ', result);
                console.log('EOI status updated successfully');
                if(result){
                    if (result.response == 'Success') {
                        this.isLoaded = false;
                        this.isShowModal = false;
                        this.isShowModalEOI = false;
                        this.showToast('Success', 'Document uploaded and EOI status updated', 'success');
                        setTimeout(() => {
                            window.location.reload();
                        }, 500);
                    } else if (result.response == 'Pending') {
                        this.isLoaded = false;
                        this.isShowModal = false;
                        this.isShowModalEOI = false;
                        const missedDocs = result.missedDocuments?.length
                            ? result.missedDocuments.join(', ')
                            : 'Some documents are still pending.';

                        // Show toast with missed documents
                        this.showToast('Warning', `EOI Pending. Please upload: ${missedDocs}`, 'warning');
                        // setTimeout(() => {
                        //     window.location.reload();
                        // }, 500);
                    }
                }
                else {
                    console.log('EOI status not updated or different result:', result);
                    this.isShowModal = false;
                    this.isShowModalEOI = false;
                }
                this.isLoaded = false;
                return result;
            })
            .catch(error => {
                this.isLoaded = false;
                this.showToast('Error', 'Error updating EOI status', 'error');
                console.error(error);
            });
    }

    onclickHandler(event) {
        console.log('Current id', event.currentTarget.dataset.id);
        this.contentDocumentId = event.currentTarget.dataset.id;
    }

    handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        console.log('Uploaded files ', uploadedFiles);
        this.contentversionid = uploadedFiles[0].contentVersionId;
        this.contentDocId = uploadedFiles[0].documentId;
        console.log(JSON.stringify(uploadedFiles));
        // this.updateEOIStatusAfterUpload();
    }

    openNewfileUpload(event) {
        this.isExceedFileDetected = false;
        this.newUploadedFileName = '';
        const uploadedFiles = event.detail.files;
        console.log(' files  : ' + uploadedFiles);
        console.log(' files  : ' + JSON.stringify(uploadedFiles));
    }

    handleSubmit(event) {
        this.isLoaded = true;
        console.log('onsubmit event recordEditForm' + event.detail.fields);
        event.preventDefault();
        this.isLoaded = false;
    }

    handleSuccess(event) {
        console.log('onsuccess event recordEditForm', this.lead_Id);
        console.log('uploadOtherData ====> this.recordId ==> ', this.recordId);
    }

    handleError() {
        console.log(error.getMessage());
    }

    @track currentDocumentNumberToBeSend;
    @api calledFromCreateLeadsLwc = false;

    openfileUpload(event) {
        this.isLoaded = true;
        const file = event.target.files[0];
        console.log('openfileUpload ==> file ===> ', file);
        console.log('details in file upload - ', event.target.name);
        this.isLoaded = false;
    }

    handleBase64ToBlob(base64String) {
        const base64WithoutPrefix = base64String.replace(/^data:[^;]+;base64,/, '');
        const uint8Array = atob(base64WithoutPrefix).split('').map(char => char.charCodeAt(0));
        const blob = new Blob([new Uint8Array(uint8Array)], { type: 'application/octet-stream' });
        return blob;
    }

    handleClick(event) {
        this.isLoaded = true;
        console.log('handle click in action ', this.calledFromCreateLeadsLwc);
    }

    docPreview;

    documentPreviewHandler(event) {
        console.log('selected document id ==> ', event.currentTarget.dataset.id);
        console.log('window.location.hostname ==> ', window.location.hostname);
        console.log('window.location ==> ', window.location);
        getDocumentPreview({ documentId: event.currentTarget.dataset.id })
            .then(result => {
                this.docPreview = result;
                console.log('Preview Result===', this.docPreview);
            }).catch(error => {
                console.log('Preview Error===', error);
            });
        console.log('Docu Id=== ', event.currentTarget.dataset.id);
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

    isfileUploading = false;
    @track uploadedFiles = [];
    @api maxFileSizeMB = 4; 

    handleFileUpload(event) {

        if(this.documenttype == null || this.documenttype == undefined || this.documenttype == ''){
            this.showToast('Error', 'Please select Document Type', 'error');
            return;
        }

        const file = event.target.files[0];
        if (!file) return;
    
        const recordId = event.target.dataset.recordId;
        const maxFileSizeMB = Math.min(this.maxFileSizeMB, 4);
        const MAX_FILE_SIZE = maxFileSizeMB * 1024 * 1024; 
    
        if (file.size > MAX_FILE_SIZE) {
            this.showToast('Error', `File size exceeds ${maxFileSizeMB} MB: ${file.name}`, 'error');
            return;
        }
        this.isfileUploading = true;

        const fileName = file.name;

    
        this.convertFileToBase64(file)
            .then(base64 => uploadDocument({
                base64: base64,
                filename: fileName,
                recordId: recordId,
                docType: this.documenttype
            }))
            .then(result => {
                this.contentversionid = result.contentVersionId;
                this.contentDocId = result.contentDocumentId;

                this.uploadedFiles = [
                    {
                        documentId: result.contentDocumentId,
                        fileName: fileName
                    }
                ];
                
            })
            .catch(error => {
                this.showToast('Error', `Error uploading ${fileName}: ${this.reduceErrors(error).join(', ')}`, 'error');
            })
            .finally(() => {
                this.isfileUploading = false;

            });
    }

    removeFile(event) {
        const contentDocId = event.currentTarget.dataset.id;
        (this.uploadedFiles.find(d => d.documentId === contentDocId) || {}).isDeleting = true;
        deleteFileFromApex({ contentDocId: contentDocId})
            .then(() => {
                this.uploadedFiles = this.uploadedFiles.filter(doc => doc.documentId !== contentDocId);
                this.showToast('Success', 'File deleted successfully', 'success');
            })
            .catch(error => {
                this.showToast('Error', `Error deleting file: ${this.reduceErrors(error).join(', ')}`, 'error');
            })
            .finally(() => {
            });
      }

    
    reduceErrors(errors) {
        if (!Array.isArray(errors)) errors = [errors];
        return errors
            .filter(e => !!e)
            .map(error => {
                if (Array.isArray(error.body)) return error.body.map(e => e.message);
                if (error?.body?.pageErrors?.length) return error.body.pageErrors.map(e => e.message);
                if (error?.body?.fieldErrors) return Object.values(error.body.fieldErrors).flatMap(arr => arr.map(e => e.message));
                if (error?.body?.output?.errors?.length) return error.body.output.errors.map(e => e.message);
                if (error?.body?.output?.fieldErrors) return Object.values(error.body.output.fieldErrors).flatMap(arr => arr.map(e => e.message));
                if (error?.body?.message) return error.body.message;
                if (error?.message) return error.message;
                return error?.statusText || 'Unknown error';
            })
            .flat()
            .filter(Boolean);
    }
    
    
    convertFileToBase64(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => resolve(reader.result.split(',')[1]);
            reader.onerror = error => reject(error);
            reader.readAsDataURL(file);
        });
    }

    // Reusable toast method
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant,
            mode: 'dismissable'
        }));
    }
}