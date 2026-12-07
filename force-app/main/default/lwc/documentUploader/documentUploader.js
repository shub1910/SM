// documentUploader.js
import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import deleteContentRecords from '@salesforce/apex/ContentManagerController.deleteContentRecords';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import CONTENT_VERSION_OBJ from '@salesforce/schema/ContentVersion';
import DOCUMENT_TYPE_FIELD from '@salesforce/schema/ContentVersion.Document_Type__c';
import updateDocTypeOnCV from '@salesforce/apex/ContentManagerController.updateDocTypeOnCV';
import TradeInDocuments from '@salesforce/label/c.TradeIn_Documents';
import { reduceErrors } from 'c/ldsUtils';
import uploadDocument from '@salesforce/apex/UploadFileController.uploadDocument';

export default class DocumentUploader extends LightningElement {
    @api buttonLabel = 'Upload Additional Docs';
    @api recordId;
    @api documentList;
    @track documents = [];
    @track showModal = false;
    @api isRequiredToParse = false;
    isLoading = false;
    doctypePickVal;
    showfileUpload = false;
    additionalFileUploaded = false;

    @api allowedDocumentTypes = [];
    @api isTradeIn = false; 

    get acceptedFormats() {
        return ['.pdf', '.png', '.jpg', '.jpeg'];
    }

    @wire(getObjectInfo, { objectApiName: CONTENT_VERSION_OBJ })
    contentversionobjectInfo;

    // @wire(getPicklistValues, { recordTypeId: '$contentversionobjectInfo.data.defaultRecordTypeId', fieldApiName: DOCUMENT_TYPE_FIELD })
    // documentTypePicklistValues({ data, error }) {
    //     if (data) {
    //         console.log('data ==>', data);
    //         this.doctypePickVal = data.values
    //     } else if (error) {
    //         console.log('error', error)
    //     }
    // }

    // Limited DocumentType
    @wire(getPicklistValues, { recordTypeId: '$contentversionobjectInfo.data.defaultRecordTypeId', fieldApiName: DOCUMENT_TYPE_FIELD })
    documentTypePicklistValues({ data, error }) {
        if (data) {
            const allValues = data.values;

            if (this.isTradeIn && this.allowedDocumentTypes.length > 0) {
                this.doctypePickVal = allValues.filter((value) =>
                    this.allowedDocumentTypes.includes(value.label)
                );
            } else {
                this.doctypePickVal = allValues;
            }
        } else if (error) {
            console.error('Error fetching picklist values:', error);
        }
    }


    documentType
    handleDocumentType(event) {
        this.invalidData = false;
        this.documentType = event.target.value;
        if (this.documentType) {
            this.showfileUpload = true;
        } else {
            this.showfileUpload = false;
        }
        console.log('Document Type====>', this.documentType)
    }

    connectedCallback() {
        console.log("this.documentList ==>", JSON.stringify(this.documentList));
        console.log('Child Button Label:', this.buttonLabel);

        if (TradeInDocuments) {
            this.allowedDocumentTypes = TradeInDocuments.split(',').map((item) => item.trim());
        }

        if (this.documentList) {
            if(this.isRequiredToParse){
                this.documents = this.documentList;
                this.isLoading = false;
                this.documents.map((element, index) => {
                    if(!element.hasOwnProperty("fileUploaded")) element.fileUploaded = false;
                    if(!element.hasOwnProperty("index")) element.index = index + 1;
                    if(!element.hasOwnProperty("contentDocumentId")) element.contentDocumentId = '';
                    if(!element.hasOwnProperty("contentVersionId")) element.contentVersionId = '';
                    if(!element.hasOwnProperty("recordId")) element.recordId = this.recordId;
                });
            }else{
                this.isLoading = true;
                this.documents = JSON.parse(this.documentList);
                this.documents.map((element, index) => {
                    if(!element.hasOwnProperty("fileUploaded")) element.fileUploaded = false;
                    if(!element.hasOwnProperty("index")) element.index = index + 1;
                    if(!element.hasOwnProperty("contentDocumentId")) element.contentDocumentId = '';
                    if(!element.hasOwnProperty("contentVersionId")) element.contentVersionId = '';
                    if(!element.hasOwnProperty("recordId")) element.recordId = this.recordId;
                });
            }
            
           // console.log("this.documents ==>", JSON.stringify(this.documents));
           
            console.log("this.documents ==>", JSON.stringify(this.documents));
        }
        this.isLoading = false;
    }


    async handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        console.log("uploadedFiles ==>", JSON.stringify(uploadedFiles));
        const index = Number(event.target.dataset.docid);
        console.log("index ==>", index);
        const docId = event.target.recordId;
        console.log("docId ==>", docId);
        let documentTypeToUpdate = '';
        if (uploadedFiles.length > 0) {
            this.documents = this.documents.map(element => {
                if (element.index === index) {
                    documentTypeToUpdate = element.documentType
                    return {
                        ...element,
                        fileUploaded: true,
                        docName: uploadedFiles[0].name,
                        contentDocumentId: uploadedFiles[0].documentId,
                        contentVersionId: uploadedFiles[0].contentVersionId
                    };
                }
                return element;
            });
            
            console.log("UPDATED DOCUMENTS LIST ==>", JSON.stringify(this.documents));
            await this.updatedocTypeOnContentVersion(uploadedFiles[0].contentVersionId, documentTypeToUpdate)
            await this.dispatchFilesToParent();
        }
    }

    dispatchFilesToParent() {
        const event = new CustomEvent('updatefilesuploaded', {
            detail: { "recordId": this.recordId, "files": JSON.stringify(this.documents) }
        });
        this.dispatchEvent(event);
    }

    confirmUpload(event) {
        if(this.additionalFileUploaded) {
            this.closeModal();
        } else {
            this.showToast("Error", "Please Upload a file to Proceed", "error");
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant, mode: 'dismissible' })
        );
    }

convertFileToBase64(file) {
    return new Promise((resolve, reject) => {
        const reader = new FileReader();
        reader.onload = () => resolve(reader.result.split(',')[1]); // Base64 string
        reader.onerror = error => reject(error);
        reader.readAsDataURL(file);
    });
}

async handleFileInputChange(event) {
    const file = event.target.files[0];

    const MAX_FILE_SIZE = 4 * 1024 * 1024;
    if (file.size >= MAX_FILE_SIZE) {
        this.showToast('Error', 'File size exceeds 4 MB', 'error');
        return;
    }


    const index = Number(event.target.dataset.docid);

    if (!file) return;

    this.isLoading = true;

    try {
        const base64 = await this.convertFileToBase64(file);

        const result = await uploadDocument({ 
            base64, 
            filename: file.name, 
            recordId: this.recordId, 
            docType: this.documents[index - 1].documentType 
        });

        if (result) {
            const doc = this.documents[index - 1];
            doc.fileUploaded = true;
            doc.docName = file.name;
            doc.contentDocumentId = result.contentDocumentId;
            doc.contentVersionId = result.contentVersionId;

            await updateDocTypeOnCV({ 
                contentVersionId: result.contentVersionId, 
                documentType: doc.documentType 
            });

            this.documents = [...this.documents]; 
            await this.dispatchFilesToParent();
        }
    } catch (error) {
        this.showToast('Error', reduceErrors(error).join(', '), 'error');
    } finally {
        this.isLoading = false;
    }
}

async handleAdditionalFileInputChange(event) {
    const file = event.target.files[0];
    if (!file) return;

    
    const MAX_FILE_SIZE = 4 * 1024 * 1024;
    if (file.size >= MAX_FILE_SIZE) {
        this.showToast('Error', 'File size exceeds 4 MB', 'error');
        return;
    }

    this.isLoading = true;

    try {
        const base64 = await this.convertFileToBase64(file);

        const result = await uploadDocument({ 
            base64, 
            filename: file.name, 
            recordId: this.recordId, 
            docType: this.documentType 
        });

        if (result) {
            const newDoc = {
                documentType: this.documentType,
                isRequired: false,
                fileUploaded: true,
                index: this.documents.length + 1,
                contentDocumentId: result.contentDocumentId,
                contentVersionId: result.contentVersionId,
                docName: file.name,
                fileName: file.name,
                recordId: this.recordId
            };
            this.documents = [...this.documents, newDoc];

            // Update document type
            await updateDocTypeOnCV({ 
                contentVersionId: result.contentVersionId, 
                documentType: this.documentType 
            });

            this.additionalFileUploaded = true;
            this.showToast('Success', 'File uploaded successfully', 'success');

            await this.dispatchFilesToParent();

        }
    } catch (error) {
        this.showToast('Error', reduceErrors(error).join(', '), 'error');
    } finally {
        this.isLoading = false;
    }
}


    async handleAdditionalUpload(event) {
        console.log(JSON.stringify(event.detail.files));
        const uploadedFiles = event.detail.files;
        if (uploadedFiles.length > 0) {
            const newDoc = {
                documentType: this.documentType,
                isRequired: false,
                fileUploaded: true,
                index: this.documents.length + 1,
                contentDocumentId: uploadedFiles[0].documentId,
                fileName: uploadedFiles[0].name,
                docName: uploadedFiles[0].name,
                recordId: this.recordId,
                contentVersionId : uploadedFiles[0].contentVersionId
            };
            this.documents = [...this.documents, newDoc];
            await this.updatedocTypeOnContentVersion(newDoc.contentVersionId, newDoc.documentType);
            this.additionalFileUploaded = true;
            // this.closeModal();
        }
    }

    async updatedocTypeOnContentVersion(contentVersionId, documentType) {
        await updateDocTypeOnCV({ "contentVersionId": contentVersionId, "documentType": documentType })
            .then(result => {
                console.log("result => ", result);
            })
            .catch(error => {
                console.log("error =>", error);
            })
    }

    handleRemoveFile(event) {
        const index = Number(event.target.dataset.docid);
        console.log("index ==>", index);
        let contentDocumentToDelete = '';
        this.documents = this.documents.map(element => {
            if (element.index === index) {
                contentDocumentToDelete = element.contentDocumentId
                return {
                    ...element,
                    fileUploaded: false,
                    docName: element.documentType,
                    contentDocumentId: ''
                };
            }
            return element;
        });
        console.log("contentDocumentToDelete ==>", contentDocumentToDelete);
        if (contentDocumentToDelete) {
            deleteContentRecords({ "contentDocumentId": contentDocumentToDelete })
                .then(result => {
                    console.log("result ==>", result);
                    this.dispatchFilesToParent();
                })
                .catch(error => {
                    console.log("Error ==>", error);
                })
        }
    }

    handleAddDocument() {
        this.showModal = true;
    }

    closeModal() {
        this.showModal = false;
    }

    // documentPreviewHandler(event) {
    //     let index = event.currentTarget.dataset.docid;
    //     console.log("index ==>", index);

    //     let previewId = '';
    //     this.documents.forEach(element => {
    //         if (element.index == index) {
    //             previewId = element.contentDocumentId
    //         }
    //     });
    //     let redirecrURL = '/' + previewId;
    //     window.open(redirecrURL);
    // }

    documentPreviewHandler(event) {
        let index = event.currentTarget.dataset.docid;
        console.log("index ==>", index);
    
        let versionId = '';
        this.documents.forEach(element => {
            if (element.index == index) {
                versionId = element.contentVersionId;
            }
        });
    
        let previewURL = `https://${window.location.host}/sfc/servlet.shepherd/version/renditionDownload?rendition=THUMB720BY480&versionId=${versionId}`;
        
        window.open(previewURL, '_blank');
    }    

}