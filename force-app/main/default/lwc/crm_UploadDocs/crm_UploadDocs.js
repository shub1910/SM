import { LightningElement, api, track, wire } from 'lwc';
import createDocument from '@salesforce/apex/Crm_UploadDocsController.createDocument';
//import getAdditionalDocs from '@salesforce/apex/Crm_UploadDocsController.getAdditionalDocs';
import getDocDetails from '@salesforce/apex/Crm_UploadDocsController.getDocDetails';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import CONTENT_VERSION_OBJ from '@salesforce/schema/ContentVersion';
import DOCUMENT_TYPE_FIELD from '@salesforce/schema/ContentVersion.Document_Type__c';
export default class Crm_UploadDocs extends LightningElement {
    // @api documentList = [];
    @api parent;

    @track docList;

    @api listRefName;
    showSpinner = false;

    @track docMap = new Map();

    @api parentType
    @api isadditionalrequired;
    @track isAdditionalDoc = true;
    @api requestsubtype
    @api buyertype
    @track isResale = false
    @track doctypePickVal;
    @track showModal = false;
    @track disableConfirm = true;
    @track documentType;

    @api set documentList(lst) {
        console.log('document list is being set 1 ', JSON.stringify(lst));

        this.docList = [];
        console.log('chek issue');
        lst.forEach((doc, index) => {
            let temp = {};
            temp['docName'] = doc.docName;
            temp['parent'] = this.parent;
            temp['required'] = doc.required ? doc.required : false;
            temp['docId'] = doc.docId;
            //temp['docId'] =  '';
            // temp['docFileName'] ='';
            temp['uploaded'] = doc.uploaded ? doc.uploaded : false;
            temp['seq'] = index;
            temp['disabled'] = doc.disabled ? doc.uploaded : false;
            temp['document__c'] = doc.document__c ? doc.document__c : null;
            temp['view'] = doc.document__c ? true : false;
            temp['rec'] = doc.rec;
            temp['showError'] = false;
            console.log('check rec in upload ', JSON.stringify(doc.rec));
            if (doc.rec != undefined && doc.rec != null) {
                /* let htmlString = doc.rec.View_Document__c;
                var hrefRegex = /href="([^"]*)"/;
                var hrefValue = hrefRegex.exec(htmlString)[1];
                var cleanedUrl = hrefValue.replace(/&amp;/g, '&'); */
                // temp['fileURL'] = cleanedUrl;//doc.rec.View_Document__c;
                temp['fileURL'] = doc.rec.File_URL__c;
                console.log('doc.rec.File_URL__c==>', doc.rec.File_URL__c)
                if (doc.rec.File_URL__c != undefined && doc.rec.File_URL__c != null) {
                    //  temp['docFileName'] = doc.rec.File_URL__c.lastIndexOf('/');
                    let lastSlashIndex = doc.rec.File_URL__c.lastIndexOf('/');

                    let lastPart = doc.rec.File_URL__c.substring(lastSlashIndex + 1);
                    console.log('lastPart==>', lastPart)
                    temp['docFileName'] = doc.docFileName//doclastPart//+'.'+doc.rec.FileExtension__c;
                }
            }

            this.docList.push(temp);

            this.docMap.set(temp['parent'] + '_' + temp['docName'], temp);

        });
        console.log('chek issue 2');

        console.log('check doc List ', JSON.stringify(this.docList));
    }
    @wire(getObjectInfo, { objectApiName: CONTENT_VERSION_OBJ })
    contentversionobjectInfo;

    @wire(getPicklistValues, { recordTypeId: '$contentversionobjectInfo.data.defaultRecordTypeId', fieldApiName: DOCUMENT_TYPE_FIELD })
    documentTypePicklistValues({ data, error }) {
        if (data) {
            console.log('data ==>', data);
            this.doctypePickVal = data.values
        } else if (error) {
            console.log('error', error)
        }
    }
    closeModal() {
        this.showModal = false;
        // this.disableConfirm = false;
    }
    confirmUpload(event) {
        this.closeModal();
        this.disableConfirm = false;
    }
    // handleDocumentType(event) {
    //     this.documentType = event.target.value;
    //     if (this.documentType) {
    //         this.disableConfirm = false;

    //         let seq = this.seq + 1;
    //     this.seq++
    //     if (this.docList.length > 0) {
    //         let obj = {
    //             "docName": this.documentType,
    //             "parent": this.docList[0].parent,
    //             "required": false,
    //             "uploaded": false,
    //             "seq": this.docList.length,
    //             "disabled": false,
    //             "document__c": null,
    //             "view": false,
    //             "showError": false
    //         }
    //         this.docList.push(obj);
    //     }

    //     } else {
    //         this.disableConfirm = true;
    //     }
    //     console.log('Document Type====>', this.documentType)
    // }


    get documentList() {
        return this.docList;
    }
    @track seq = 0;
    addAdditionalDocuments() {
        this.showModal = true;
        this.showfileUpload = false;
        this.documenttype = '';
        this._newDocument = {
            docName: "",
            parent: "",
            required: false,
            uploaded: false,
            seq: 0,
            disabled: false,
            document__c: null,
            view: false,
            showError: false
        };
        // let seq = this.seq + 1;
        // this.seq++
        // if (this.docList.length > 0) {
        //     let obj = {
        //         "docName": "Additional Document " + seq,
        //         "parent": this.docList[0].parent,
        //         "required": false,
        //         "uploaded": false,
        //         "seq": this.docList.length,
        //         "disabled": false,
        //         "document__c": null,
        //         "view": false,
        //         "showError": false
        //     }
        //     this.docList.push(obj);
        // }
    }

    get clmnDiv() {
        if (this.docList.length > 1) {
            return 'slds-col slds-size_1-of-2 slds-p-top_medium';
        } else {
            return 'slds-col slds-p-top_medium';
        }
    }

    async handleDocUploadFinished(event) {
        console.log('Inside handleDocUploadFinished crm_UploadDocs');
        //this.showSpinner = true;
        if(event.target.dataset.additional=="true"){
            const newDoc = this.newDocument
            this.docList.push(newDoc)
        }
        this.dispatchEvent(new CustomEvent('loading', { detail: { isLoading: true } }));
        let temp = event.target.dataset.doc;
        console.log('Constructing event ', this.parent + '_' + temp);

        console.log('Doc Upload Done cool good >>>>>');
        console.log('check name', event.detail.files[0].name);
        console.log('check Id ', event.detail.files[0].documentId);
        console.log('check input buyer  ', event.target.dataset.index);

        //Manu: updated file name to filter any special character. 
        let fileName = event.detail.files[0].name;
        let updatedFileName = fileName.replace(/[^\w\s.-]/g, '');
        console.log('updatedFileName-->', updatedFileName);


        if (event.detail.files[0].documentId != null && event.detail.files[0].documentId != undefined && event.detail.files[0].documentId != '') {
            let indx = event.target.dataset.index;
            this.docList[indx].docId = event.detail.files[0].documentId;
            this.docList[indx].uploaded = true;
            this.docList[indx].docFileName = updatedFileName;
            this.docList[indx]['disabled'] = false;
            this.docList[indx]['showError'] = false;
            console.log('Disabling is false');

            let dataTest = {
                'document__c': null,
                'safe': false,
                'cvId': event.detail.files[0].contentVersionId,
                'cdId': event.detail.files[0].documentId,
                'required': this.docList[indx].required,
                'docUniqueName': this.parent + '_' + event.target.dataset.doc
            }
            console.log("dataTest ==>", JSON.stringify(dataTest));

            const addToMap = new CustomEvent('addtomap', {
                'detail': dataTest
            });

            console.log('Event in action');
            this.dispatchEvent(addToMap);
            console.log('tes file name', updatedFileName);
            console.log('test file name cool>>> ', event.target.dataset.doc);

            let data = await createDocument({
                'cd': event.detail.files[0].documentId,
                'docType': event.target.dataset.doc,
                'docId': this.docList[indx].document__c,
                'updatedFileName': updatedFileName
            });

            let document = null;
            if (data.success == 'success') {
                console.log('data.success ::::: ' + data.success);
                document = data.doc;
            } else if (data.success == 'error') {
                this.docList[indx].docId = null;
                this.docList[indx].uploaded = false;
                this.docList[indx].docFileName = null;

                this.showToast('Error', 'Error occured while uploading document', 'error');

                const updateToMap = new CustomEvent('updatetomap', {
                    'detail': {
                        'safe': true,
                        'docUniqueName': this.parent + '_' + temp
                    }
                });
                this.dispatchEvent(updateToMap);

                return;
            }


            console.log('check whole doc ', JSON.stringify(document));
            if (document != null) {
                let documentId = document.Id;

                console.log('check Id of doc from apex >>>>> ', documentId);
                console.log('check list >>>>  >> ', JSON.stringify(this.docList[indx]));

                this.docList[indx]['document__c'] = documentId;

                let htmlString = document.View_Document__c;
                console.log('check html string ', htmlString);
                /* let hrefRegex = /href="([^"]*)"/;
                let hrefValue = hrefRegex.exec(htmlString)[1];
                let cleanedUrl = hrefValue.replace(/&amp;/g, '&'); */

                this.docList[indx]['rec'] = document;
                this.docList[indx]['view'] = true;
                this.docList[indx]['fileURL'] = document.File_URL__c;
                // this.docList[indx]['showError'] = true;

                console.log('Preparing to update list');

                const updateList = new CustomEvent('updatereflist', {
                    'detail': {
                        'ref': this.listRefName,
                        'index': indx,
                        'val': this.docList[indx],
                        'parent': this.parent
                    }
                });
                this.dispatchEvent(updateList);

                console.log('Constructing event ', this.parent + '_' + temp);
                const updateToMap = new CustomEvent('updatetomap', {
                    'detail': {
                        'document__c': documentId,
                        'safe': true,
                        'cdId': event.detail.files[0].documentId,
                        'docName': this.docList[indx]['docName'],
                        'docUniqueName': this.parent + '_' + temp
                    }
                });

                console.log('Event in action for update map ' + this.parent + '_' + temp);
                this.dispatchEvent(updateToMap);
                console.log('Event in action 2');
            }
        }
        this.showModal = false;
        //this.showSpinner = false;
        this.dispatchEvent(new CustomEvent('loading', { detail: { isLoading: false } }));
    }

    @api
    getStatus() {

        let obj = { 'allRequiredUploaded': true, 'docList': this.docList };

        this.docList.forEach((doc) => {
            if (doc.required && obj.allRequiredUploaded) {
                if (doc.uploaded == false) {
                    obj.allRequiredUploaded = false;
                }
            }
        });

        return obj;
    }

    @api
    deleteDocument(event) {
        console.log('delete');
        let indx = event.target.dataset.index;

        if (this.docList[indx]['document__c'] != undefined && this.docList[indx]['document__c'] != null) {
            console.log('deleting doc ', this.docList[indx]['document__c']);
            const deleteEvent = new CustomEvent('delete', {
                'detail': {
                    'Id': this.docList[indx]['document__c']
                }
            });
            this.dispatchEvent(deleteEvent);
        }

        this.docList[indx].docId = null;//.detail.files[0].documentId;
        this.docList[indx].uploaded = false;// true;
        this.docList[indx].docFileName = null;//event.detail.files[0].name;
        this.docList[indx]['document__c'] = null;
        this.docList[indx]['fileURL'] = null;
        this.docList[indx]['view'] = false;
        this.docList[indx]['rec'] = null;
        console.log('Preparing to update list');

        const updateList = new CustomEvent('updatereflist', {
            'detail': {
                'ref': this.listRefName,
                'index': indx,
                'val': this.docList[indx],
                'parent': this.parent
            }
        });
        this.dispatchEvent(updateList);
        console.log('doc deleted');
    }

    viewDocument(event) {
        let indx = event.target.dataset.index;
        // if (this.docList[indx]['document__c'] != null && this.docList[indx]['document__c'] != undefined) {
        if (event?.target?.dataset?.id != undefined) {
            let viewPage = window.location.origin + '/' + event.target.dataset.id;
            //    let viewPage = this.docList[indx]['fileURL'];
            console.log('check view url ', viewPage);
            window.open(viewPage, "_blank");
        }
    }

    @api
    validateInputs() {
        console.log('Validating inputs by child >>>>>>');
        const requiredFields = this.template.querySelectorAll('lightning-file-upload');
        console.log('check file upload ', requiredFields.length);
        requiredFields.forEach(field => {
            let indx = field.dataset.index;
            console.log('crm upload data index ', indx);
            field.classList.add('slds-has-error');

            if (!this.docList[indx]['document__c'] && this.docList[indx]['required']) {
                this.docList[indx]['showError'] = true;
            }

        });
    }

    showToast(title, msg, variant) {
        const evt = new ShowToastEvent({
            'title': title,
            'message': msg,
            'variant': variant
        });
        this.dispatchEvent(evt);
    }

    additionalDocTypes = []
    additionalDocTypesCopy = []
    isOtherDocumentButtonClicked

    connectedCallback() {
        if(this.isadditionalrequired != undefined && this.isadditionalrequired != null){
            this.isAdditionalDoc = this.isadditionalrequired == 'true' ? true : this.isadditionalrequired == 'false' ? false : true;
            console.log('this.isadditionalrequired ==>',this.isadditionalrequired)
            console.log('this.isAdditionalDoc ==>',this.isAdditionalDoc)
        }
        console.log('requestSubType', this.requestsubtype);
        console.log('buyerType', this.buyertype);
        if ((this.parent == 'primaryBuyer' || this.parentType == 'JointBuyer') && (this.requestsubtype == 'Resale' || this.requestsubtype == 'Deceased')) {
            this.isResale = true
            this.isOtherDocumentButtonClicked = true
            //this.getAdditionalDocs()
        }

    }

    getAdditionalDocs() {
        getAdditionalDocs({ requestSubType: this.buyertype, supportProcess: this.requestsubtype })
            .then(result => {
                this.additionalDocTypes = result.map(item => {
                    return { label: item, value: item }
                })
                const docNames = this.documentList.map(doc => doc.docName);
                this.additionalDocTypesCopy = this.additionalDocTypes.filter(option => !docNames.includes(option.value));
            }).catch(error => {
                console.log(error)
            })
    }

    handleChangeAdditionalDocs(event) {
        let obj = {}
        obj.docName = event.target.value
        this.documentList = [...this.documentList, obj]
        const docNames = this.documentList.map(doc => doc.docName);
        this.additionalDocTypesCopy = this.additionalDocTypes.filter(option => !docNames.includes(option.value));

    }

    handleClick() {
        if ((this.parent == 'primaryBuyer' || this.parentType == 'JointBuyer') && (this.requestsubtype == 'Resale' || this.requestsubtype == 'Deceased')) {
            this.isOtherDocumentButtonClicked = !this.isOtherDocumentButtonClicked
        }

    }

    @track documentType = '';
    @track showfileUpload = false;
    @track
    _newDocument = {
        docName: "",
        parent: "",
        required: false,
        uploaded: false,
        seq: 0,
        disabled: false,
        document__c: null,
        view: false,
        showError: false
    };

    get newDocument() {
        return this._newDocument;
    }
    set newDocument(value) {
        this._newDocument = value;
    }

    get acceptedFormats() {
        return ['.pdf', '.png', '.jpg', '.jpeg'];
    }
    handleDocumentType(event) {
        this.documentType = event.target.value;
        this.showfileUpload = true;
        console.log('Document Type====>', this.documentType);

        if (this.docList && this.docList.length > 0) {
            this._newDocument = {
                "docName": this.documentType,
                "parent": this.docList[0]?.parent ? this.docList[0].parent : "",
                "required": false,
                "uploaded": false,
                "seq": this.docList?.length,
                "disabled": false,
                "document__c": null,
                "view": false,
                "showError": false
            };
            console.log('this.newDocument ===>', JSON.stringify(this._newDocument));
        } else {    
            console.error('docList is empty or undefined');
        }
    }    

    // handleDocumentType(event) {
    //     this.documentType = event.target.value;
    //     if (this.documentType) {
    //         this.disableConfirm = false;

    //         let seq = this.seq + 1;
    //     this.seq++
    //     if (this.docList.length > 0) {
    //         let obj = {
    //             "docName": this.documentType,
    //             "parent": this.docList[0].parent,
    //             "required": false,
    //             "uploaded": false,
    //             "seq": this.docList.length,
    //             "disabled": false,
    //             "document__c": null,
    //             "view": false,
    //             "showError": false
    //         }
    //         this.docList.push(obj);
    //     }

    //     } else {
    //         this.disableConfirm = true;
    //     }
    //     console.log('Document Type====>', this.documentType)
    // }

    // async handleAdditionalUpload(event) {
    //     console.log(JSON.stringify(event.detail.files));
    //     const uploadedFiles = event.detail.files;
    //     try {

    //         if (uploadedFiles.length > 0) {
    //             const newDoc = {
    //                 documentType: this.documentType,
    //                 isRequired: false,
    //                 fileUploaded: true,
    //                 index: this.documents.length + 1,
    //                 contentDocumentId: uploadedFiles[0].documentId,
    //                 fileName: uploadedFiles[0].name,
    //                 docName: uploadedFiles[0].name,
    //                 recordId: this.recordId,
    //                 contentVersionId: uploadedFiles[0].contentVersionId
    //             };
    //             this.documents = [...this.documents, newDoc];
    //             await this.updatedocTypeOnContentVersion(newDoc.contentVersionId, newDoc.documentType);
    //             this.additionalFileUploaded = true;
    //             // this.closeModal();
    //             this.showModal = false;
    //             this.showfileUpload = false;
    //         }
    //     } catch (error) {

    //     }
    // }
}