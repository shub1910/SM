import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { RefreshEvent } from "lightning/refresh";


import uploadData from '@salesforce/apex/DocumentListUploadFileController.uploadData';
import uploadOtherData from '@salesforce/apex/DocumentListUploadFileController.uploadOtherData';
import uploadDataAndReturnDocuments from '@salesforce/apex/DocumentListUploadFileController.uploadDataAndReturnDocuments';
import getDataInJS from '@salesforce/apex/DocumentListUploadFileController.getData';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import DOCUMENT_TYPE_FIELD from '@salesforce/schema/ContentVersion.Document_Type__c';
import getContentVersionBlob from '@salesforce/apex/DocumentListUploadFileController.getContentVersionBlob';
import getObjectNameInJS from '@salesforce/apex/DocumentListUploadFileController.getObjectName';
import getLeadId from '@salesforce/apex/DocumentListUploadFileController.getLeadId';
import CONTENT_VERSION_OBJ from '@salesforce/schema/ContentVersion';
import getPriviewURL from '@salesforce/apex/DocumentListUploadFileController.getPriviewURL';
import getUploadedFileSize from '@salesforce/apex/DocumentListUploadFileController.getUploadedFileSize';
import updateAgency from '@salesforce/apex/DocumentListUploadFileController.updateAgency';
import updateContentVersion from '@salesforce/apex/DocumentListUploadFileController.updateContentVersion';

export default class DocumentListLWC extends LightningElement {
    @api showAdditionalUpload;
    @api documentListData = [];
    @api tempDocumentListData = [];
    @api countOfData = 0;
    @api isLoaded = false;
    @api newFileData = {
        'fileName':'',
        'base64':'',
        'recordId':''
    };
    @api newDocrecordId = '';
    @api recordId ;
    @api objectAPIName = '';
    @track newUploadedFileName = '';
    @track newUploadedFileBlob = '';
    @track showProofOfPayment = false;
    @track hasDocumentList = false;
    leadId =  '';
    @track invalidData = true;
    lead_Id = '';
    @track isShowModal = false;
    @track isAddShowModal = false;
    @api isonlyStoreInSf = false;

    get acceptedFormats() {
        return ['.xlsx', '.xls',  '.png', '.doc', '.pdf', '.jpg', '.jpeg', '.tif'];//'.xlsx', '.xls',  '.png', '.doc', '.pdf', '.jpg', '.jpeg'
    }

    doctypePickVal

    @wire(getObjectInfo, { objectApiName: CONTENT_VERSION_OBJ })
    contentversionobjectInfo;

    @wire(getPicklistValues, { recordTypeId: '$contentversionobjectInfo.data.defaultRecordTypeId', fieldApiName: DOCUMENT_TYPE_FIELD })
    documentTypePicklistValues({ data, error }) {
        if (data) {

            this.doctypePickVal = data.values
            console.log('data', data)
        } else if (error) {
            console.log('error', error)
        }
    }
    

    documenttype
    handleDocumentType(event) {
        this.invalidData = false
        this.documenttype = event.target.value;
        console.log('document Tye====>', this.documenttype)
    }

    showModalBox() {  
        this.isShowModal = true;
        this.isAddShowModal = true;
        this.getObjectNameInFun();
    }

    hideModalBox() {  
        this.isShowModal = false;
        this.isAddShowModal = false;
    }
    showAddModalBox() {  
        this.isAddShowModal = true;
        this.getObjectNameInFun();
    }
    hideAddModalBox() {  
        this.isAddShowModal = false;
    }

    @wire(getLeadId,{leadId : '$recordId'})
    wiredContacts({ error, data }) {
        if (data) {
        
        console.log('lead_Id > > ',data);
        this.lead_Id = data;
        this.error = undefined;
        } else if (error) {
        console.log('DocumentListLWC ==> wiredContacts ==> error ==> ', error);
        this.error = error;
        this.contacts = undefined;
        }
    }
    disclaimerMSG = '';
    getObjectNameInFun() {
        getObjectNameInJS( { parentId : this.recordId} ).then((results) => {
                console.log('record id ',this.recordId);
                this.leadId = this.recordId;
                this.objectAPIName = results;
                if(this.objectAPIName != 'Agency__c' && this.objectAPIName != 'Agency_Employee__c' && this.objectAPIName != 'Broker_Agreement__c'){
                    this.disclaimerMSG = 'Disclaimer : File size upto 6MB is only allowed to upload.';
                    /* const   event = new ShowToastEvent({
                        title: '',
                        message: 'File size upto 6MB is only allowed to upload.',
                        variant: 'warning',
                        mode: 'dismissable'
                });
                this.dispatchEvent(event); */
                }
                console.log('this.objectAPIName ==> ' , this.objectAPIName);
            }).catch((error) => {
                console.error('Lookup error' +  JSON.stringify(error), JSON.stringify(error));
                this.errors = [error];
            }
        );
    }

     connectedCallback() {
        this.isonlyStoreInSf = ((this.isonlyStoreInSf && this.isonlyStoreInSf != 'false') || this.isonlyStoreInSf === 'true');
        this.getDataFromApex();
        this.getObjectNameInFun();
        this.countOfData = (this.documentListData.length > 0) ? this.documentListData.length : 0;
        this.tempDocumentListData.push.apply(this.tempDocumentListData, this.documentListData);
        var tempDocumentList = [];
        console.log('connectedCallback '+this.documentListData.length );
        console.log('in connected callback ',JSON.stringify(this.documentListData));
        if(this.documentListData.length > 0) {
            this.hasDocumentList = true;
           
        } else {
            this.hasDocumentList = false;
        }
        for(var i=0; i<this.documentListData.length;i++) {
            this.lead_Id = this.documentListData[i].leadId;
        }
        console.log('lead_Id ',this.lead_Id); 
    }
    
    renderedCallback(){        
        this.countOfData = (this.documentListData.length > 0) ? this.documentListData.length : 0;
        if(this.documentListData.length > 0) {
            this.hasDocumentList = true;
            console.log('truee ');
        } else {
            this.hasDocumentList = false;
        }
        console.log('rendered callback ==> this.documentListData ==> ' , JSON.stringify(this.documentListData));
    }
    displayOtherBankValue = false;
    otherBankValue = '';
    handleDocTypeChange(event) {

        
        if(event.target.value == 'Proof of Payment') {
            this.showProofOfPayment = true;
            this.invalidData = true;
        } else {
            this.showProofOfPayment = false;
            this.invalidData = false;
        }
        if(this.objectAPIName.includes('Agency__c') && event.target.value.includes('Others')){
            this.displayOtherBankValue = true;
        }else{
            this.displayOtherBankValue = false;
        }
        this.handleDocTypeChangeHandler(event);
    }

    handleDocTypeChangeHandler(event){
        var checkDuplicate = false;
        this.documentListData.filter((docList)=>{
            if(!event.target.value.includes('Others') && !event.target.value.includes('Proof of Payment') && event.target.value.includes(docList.documentType)){
                checkDuplicate = true;
                const   toastEvent = new ShowToastEvent({
                    title: '',
                    message: 'The file is already uploaded, please try to re upload on the same document again.',
                    variant: 'error',
                    mode: 'dismissable'
                });
                this.dispatchEvent(toastEvent);
            }
        })
        this.invalidData = checkDuplicate;
    }

    otherBankValueHandler(event){
        this.otherBankValue = event.target.value;
    }
    handleSubTypeChange(event) {
        if(event.target.value != '') {
            this.invalidData = false;
        } else {
            this.invalidData = true;
        }
    }

    handleUploadFinished(event) {
        // Get the list of uploaded files
        const uploadedFiles = event.detail.files;
        console.log(' files  : ' + uploadedFiles);
        console.log(' files  : ' + JSON.stringify(uploadedFiles)); //currentTarget.dataset.id
        var customEvent = {target : {name : event.target.name} , currentTarget : {dataset : {id : event.currentTarget.dataset.id}}}
        event.detail.docType = event.currentTarget.dataset.id;
        if(this.objectAPIName != 'Agency__c' && this.objectAPIName != 'Agency_Employee__c' && this.objectAPIName != 'Broker_Agreement__c'){
            getUploadedFileSize({contentVersionId : uploadedFiles[0].contentVersionId}).then(result =>{
                console.log('uploaded file size is ==> ' , result);
                if(result.includes('MB')){
                    console.log('inside mb');
                    var size = result.split(' ')[0];
                    console.log('size ==> ' , size , ' size type ==> ' , typeof parseFloat(size));
                    if(parseFloat(size) > 6){
                        const   toastEvent = new ShowToastEvent({
                            title: '',
                            message: 'Cannot accept file with size more than 6MB.',
                            variant: 'error',
                            mode: 'dismissable'
                        });
                        this.dispatchEvent(toastEvent);
                    }else{
                        console.log('less than 6 mb detected');
                        this.handleUploadFinishedHandler(event , customEvent);
                    }
                }else{
                    this.handleUploadFinishedHandler(event , customEvent);
                }
            }).catch(error =>{
                console.log('error ==> ' , JSON.stringify(error));
            })
        }else{
            this.handleUploadFinishedHandler(event , customEvent);
        }
        
    }
    handleUploadFinishedHandler(event , customEvent){
        const uploadedFiles = event.detail.files;
        console.log(' files  : ' + uploadedFiles);
        console.log(' files  : ' + JSON.stringify(uploadedFiles));
        console.log('documentNumber ',customEvent.target.name);
        console.log('currentTarget ',customEvent.currentTarget.dataset.id);
        var documentNumber = customEvent.target.name;
        this.currentDocumentNumberToBeSend = customEvent.currentTarget.dataset.id;
        console.log('this.currentDocumentNumberToBeSend ==> ' , this.currentDocumentNumberToBeSend);
        var tempDocumentList = [];
        for(var i=0; i<this.documentListData.length;i++) {
            var docObj = {};
            console.log('this.documentListData[i] while uploading document ==> ' , JSON.stringify(this.documentListData[i]));
            docObj.documentType = this.documentListData[i].documentType;
            docObj.documentNumber = this.documentListData[i].documentNumber;
            docObj.sObjectName = this.documentListData[i].sObjectName;
            docObj.sObjId = this.documentListData[i].sObjId;
            docObj.documentIDURL = this.documentListData[i].documentIDURL;
            docObj.isUploaded = this.documentListData[i].isUploaded;
            docObj.recordId = this.leadId;
            docObj.hasUrl = this.documentListData[i].hasUrl;
            docObj.fileUrl = window.location.host +this.documentListData[i].fileUrl;
            docObj.leadId = this.lead_Id;
            docObj.fileType = this.documentListData[i].fileType;
            docObj.isSalesBookingDocuments = this.documentListData[i].isSalesBookingDocuments;
            docObj.UnitName = (docObj.isSalesBookingDocuments) ? this.documentListData[i].UnitName : null;
            docObj.UnitId = (docObj.isSalesBookingDocuments) ? this.documentListData[i].UnitId : null;
            if(this.documentListData[i].documentID != undefined || this.documentListData[i].documentID != null || this.documentListData[i].documentID != ''  ) {
                docObj.documentID = this.documentListData[i].documentID;
            } else {
                docObj.documentID = '';
            }
            if(docObj.documentNumber == documentNumber) {
                console.log('docObj.documentNumber ==> ' , docObj.documentNumber);
                docObj.documentName = uploadedFiles[0].name;
                console.log('docObj.documentName ==> ' , docObj.documentName);
                //docObj.blobFile = await this.getContentVersionBlobs(uploadedFiles[0].contentVersionId);
                docObj.contentVersionId = uploadedFiles[0].contentVersionId;
                console.log('docObj.blobFile ==> ' , docObj.blobFile);
                docObj.fileType = uploadedFiles[0].mimeType;
                docObj.hasUrl = true;
                console.log('matched doc ext ==> ' , docObj.fileType);
                docObj.isUploaded = true;
            } else {
                docObj.documentName = this.documentListData[i].documentName;
                docObj.blobFile = null;
            }
            tempDocumentList.push(docObj);
        }
        this.documentListData = [];
        this.documentListData = tempDocumentList;
        console.log('JSON.stringify(this.documentListData) ===> ' , JSON.stringify(this.documentListData));
        this.handleClick(event);
    }
    
    fileType = '';
    fileName = '';
    isExceedFileDetected = false;
    otherDocumentContentVersionId = '';
    openNewfileUpload(event) {
        this.isExceedFileDetected  = false;
        this.newUploadedFileName = '';
        
        const uploadedFiles = event.detail.files;
        console.log(' files  : ' + uploadedFiles);
        console.log(' files  : ' + JSON.stringify(uploadedFiles));
        if(this.objectAPIName != 'Agency__c' && this.objectAPIName != 'Agency_Employee__c' && this.objectAPIName != 'Broker_Agreement__c'){
            getUploadedFileSize({contentVersionId : uploadedFiles[0].contentVersionId}).then(result =>{
                console.log('uploaded file size is ==> ' , result);
                if(result.includes('MB')){
                    console.log('inside mb');
                    var size = result.split(' ')[0];
                    console.log('size ==> ' , size , ' size type ==> ' , typeof parseFloat(size));
                    if(parseFloat(size) > 6){
                        const   toastEvent = new ShowToastEvent({
                            title: '',
                            message: 'Cannot accept file with size more than 6MB.',
                            variant: 'error',
                            mode: 'dismissable'
                        });
                        this.dispatchEvent(toastEvent);
                        this.isExceedFileDetected  = true;
                        this.newUploadedFileName = '';
                    }else{
                        this.newUploadedFileName = uploadedFiles[0].name;
                    }
                }else{
                    this.newUploadedFileName = uploadedFiles[0].name;
                }
            }).catch(error =>{
                console.log('error ==> ' , JSON.stringify(error));
            })
        }else{
            this.newUploadedFileName = uploadedFiles[0].name;
        }
        this.fileType = uploadedFiles[0].mimeType;
        console.log('file name  ',this.fileType);
        this.otherDocumentContentVersionId = uploadedFiles[0].contentVersionId;
        /* const file = event.target.files[0];
        var reader = new FileReader();
        var fileSizeInMB = (file.size / 1024 / 1024).toFixed(2);
        if(fileSizeInMB >= 4){
            this.isLoaded = false;
            const   event = new ShowToastEvent({
                    title: 'error',
                    message: 'File size too large.',
                    variant: 'error',
                    mode: 'dismissable'
            });
            this.dispatchEvent(event);
        }else{
            reader.onload = () => {
                var base64 = reader.result.split(',')[1];
                this.newUploadedFileName = this.lead_Id+' '
                console.log('file ==> ' , file , 'file Name==> ' , file.fileName , 'file name ==> ' , file.name);
                this.fileType = file.type;
                this.fileName = file.name;
                console.log('file name  ',this.fileType);
                this.newUploadedFileBlob = base64;
            }
            reader.readAsDataURL(file);
        } */
    }
    getExtension(contentType) {
        const contentTypeToExtension = {
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document': 'docx',
            'application/vnd.ms-excel': 'csv',
            'audio/wav': 'wav',
            'video/x-ms-wmv': 'wmv',
            'audio/mpeg': 'mp3',
            'video/mp4': 'mp4',
            'image/png': 'png',
            'application/pdf': 'pdf',
            'text/plain': 'txt',
            'text/csv': 'csv',
            'image/jpeg': 'jpeg'
            // Add more mappings as needed
        };
    
        if (contentType && contentTypeToExtension.hasOwnProperty(contentType)) {
            return contentTypeToExtension[contentType];
        } else {
            // Default extension if content type is unknown
            return 'jpeg';
        }
    }
    
    handleSubmit(event) {
        
        this.isLoaded = true;
        console.log('onsubmit event recordEditForm'+ event.detail.fields);
        event.preventDefault();
        // Get data from submitted form
        const fields = event.detail.fields;
        // Here you can execute any logic before submit
        // and set or modify existing fields
        fields[this.objectAPIName] = this.recordId;
        fields['FileExtension__c'] = this.getExtension(this.fileType);
        fields['File_Name__c'] = this.newUploadedFileName;
        fields['Other_Document_Type__c'] = this.otherBankValue;
        if(this.newUploadedFileName == '' || this.newUploadedFileName == null || this.newUploadedFileName == undefined) {
            const event = new ShowToastEvent({
                title: 'Warning',
                message: 'Please select file to upload.',
                variant: 'warning',
                mode: 'dismissable'
            });
            this.dispatchEvent(event);
            this.isLoaded = false;
        } else {
            // You need to submit the form after modifications
            if(this.objectAPIName.includes('Agency__c') && this.displayOtherBankValue && (this.otherBankValue == '' || this.otherBankValue == undefined)){
                let elm = this.template.querySelector('.otherBankValue');
                elm.setCustomValidity('Please enter a require field.');
                elm.reportValidity();
            }else{
                /* let elm = this.template.querySelector('.otherBankValue');
                elm.setCustomValidity('');
                elm.reportValidity(); */
                this.template.querySelector('lightning-record-edit-form').submit(fields);
                this.invalidData = true;
            }
            this.isLoaded = false;
        }
        
    }
    handleSuccess(event) {
        console.log('onsuccess event recordEditForm', this.lead_Id);
        console.log('uploadOtherData ====> this.recordId ==> ', this.recordId);
        // if(this.objectAPIName.includes('Agency__c') && this.displayOtherBankValue){
        //     updateAgency({recordId : this.recordId , otherBankValue : this.otherBankValue}).then(result =>{
        //         console.log('result ==> ' , result);
        //     }).catch(error =>{
        //         console.log('error ==> ' , error);
        //     })
        // }
        this.newDocrecordId = event.detail.id;
        if(!this.isExceedFileDetected){
            uploadOtherData( { ContentVersionId : this.otherDocumentContentVersionId, fileName : this.newUploadedFileName, recordId: this.newDocrecordId , leadId : this.recordId,fileType : this.fileType} ).then((results) => {
            
                if(results.startsWith("Success")) {
                    this.hasDocumentList = true;
                    const event = new ShowToastEvent({
                        title: 'Success',
                        message: results,
                        variant: 'success',
                        mode: 'dismissable'
                    });
                    this.dispatchEvent(event);
    
                    this.newDocrecordId = '';
                    this.newUploadedFileName = '';
                    this.newUploadedFileBlob = '';
                    this.showProofOfPayment = false;
                    window.setTimeout(1000, this.getDataFromApex());
                    
                    /* console.log('before refresh event ====> ');
                    this.dispatchEvent(new RefreshEvent()); */
                    //this.documentListData = [];
                    //this.documentListData.push.apply(this.documentListData, this.tempDocumentListData);
                    //this.documentListData = this.tempDocumentListData;
                } else if(results.startsWith("Warning")) {
                    const event = new ShowToastEvent({
                        title: 'Warning',
                        message: results,
                        variant: 'warning',
                        mode: 'dismissable'
                    });
                    this.dispatchEvent(event);
                } else if(results.startsWith("Error")) {
                    const event = new ShowToastEvent({
                        title: 'Error',
                        message: results,
                        variant: 'error',
                        mode: 'dismissable'
                    });
                    this.dispatchEvent(event);
                }
                this.isLoaded = false;
                this.isShowModal = false;
                // this will tell the view to refresh its contents
                
                //hideModalBox();
                //location.reload();
                //resetForm();
                }).catch((error) => {
                    this.isLoaded = false;
                    console.error('Lookup error' +  JSON.stringify(error), JSON.stringify(error));
                    this.errors = [error];
                }
            );
        }else{
            this.newUploadedFileName = '';
            this.fileType = '';
            console.log('file name  ',this.fileType);
            this.otherDocumentContentVersionId = '';
        }
        
    }

    @track currentDocumentNumberToBeSend;
    @api calledFromCreateLeadsLwc = false;
    openfileUpload(event) {
        this.isLoaded = true;
        const file = event.target.files[0];
        console.log('openfileUpload ==> file ===> ' , file);
        console.log('details in file upload - ',event.target.name);
        var documentNumber = event.target.name;
        this.currentDocumentNumberToBeSend = event.currentTarget.dataset.id;
        var reader = new FileReader();
        reader.onload = () => {
            var base64 = reader.result.split(',')[1];
            console.log('base64 length ',base64.length);
            console.log('base64 in mb ',(file.size / 1024 / 1024).toFixed(2));
            var fileSizeInMB = (file.size / 1024 / 1024).toFixed(2);
            var tempDocumentList = [];
            console.log(documentNumber);
            console.log('calledFromCreateLeadsLwc ',this.calledFromCreateLeadsLwc);
            if(fileSizeInMB >= 4){
                this.isLoaded = false;
                const   event = new ShowToastEvent({
                        title: 'error',
                        message: 'File size too large.',
                        variant: 'error',
                        mode: 'dismissable'
                });
                this.dispatchEvent(event);
            }else{
                for(var i=0; i<this.documentListData.length;i++) {
                    var docObj = {};
                    console.log('this.documentListData[i] while uploading document ==> ' , JSON.stringify(this.documentListData[i]));
                    docObj.documentType = this.documentListData[i].documentType;
                    docObj.documentNumber = this.documentListData[i].documentNumber;
                    docObj.sObjectName = this.documentListData[i].sObjectName;
                    docObj.sObjId = this.documentListData[i].sObjId;
                    docObj.documentIDURL = this.documentListData[i].documentIDURL;
                    docObj.isUploaded = this.documentListData[i].isUploaded;
                    docObj.recordId = this.leadId;
                    docObj.hasUrl = this.documentListData[i].hasUrl;
                    docObj.fileUrl = window.location.host +this.documentListData[i].fileUrl;
                    docObj.leadId = this.lead_Id;
                    docObj.fileType = this.documentListData[i].fileType;
                    docObj.isSalesBookingDocuments = this.documentListData[i].isSalesBookingDocuments;
                    docObj.UnitName = (docObj.isSalesBookingDocuments) ? this.documentListData[i].UnitName : null;
                    docObj.UnitId = (docObj.isSalesBookingDocuments) ? this.documentListData[i].UnitId : null;
                    if(this.documentListData[i].documentID != undefined || this.documentListData[i].documentID != null || this.documentListData[i].documentID != ''  ) {
                        docObj.documentID = this.documentListData[i].documentID;
                    } else {
                        docObj.documentID = '';
                    }
                    if(docObj.documentNumber == documentNumber) {
                        docObj.documentName = file.name;
                        docObj.blobFile = base64;
                        docObj.fileType = file.type;
                        docObj.hasUrl = true;
                        console.log('matched doc ext ==> ' , docObj.fileType);
                        docObj.isUploaded = true;
                    } else {
                        docObj.documentName = this.documentListData[i].documentName;
                        docObj.blobFile =null;
                    }
                    tempDocumentList.push(docObj);
                }
                this.documentListData = [];
                this.documentListData = tempDocumentList;
                this.handleClick(event);
            }
            
             console.log('child previous handler');
        }
        console.log('this.documentListData >>>>>> ',JSON.stringify(this.documentListData) );
        reader.readAsDataURL(file);
        this.isLoaded = false;
    }

    

    handleBase64ToBlob(base64String) {
        // Remove the data URL prefix (e.g., "data:image/png;base64,")
        const base64WithoutPrefix = base64String.replace(/^data:[^;]+;base64,/, '');

        // Convert the base64 string to a Uint8Array
        const uint8Array = atob(base64WithoutPrefix).split('').map(char => char.charCodeAt(0));

        // Create a Blob from the Uint8Array
        const blob = new Blob([new Uint8Array(uint8Array)], { type: 'application/octet-stream' });

        return blob;
    }

    
    handleClick(event) {
        this.isLoaded = true;
        console.log('handle click in action ', this.calledFromCreateLeadsLwc);
        if(this.calledFromCreateLeadsLwc){
            console.log('harshal check ==> JSON.stringify(this.documentListData) ==> ', JSON.stringify(this.documentListData));
            console.log('currentDocumentNumberToBeSend : ',this.currentDocumentNumberToBeSend);
           
            if(!this.isonlyStoreInSf){
                uploadDataAndReturnDocuments( { documentListJSON : JSON.stringify(this.documentListData),currentDocumentNumberToBeSend : this.currentDocumentNumberToBeSend } ).then((results) => {
                    var tempData = [];
                    console.log('uploadDataAndReturnDocuments ==> results ==> ', JSON.stringify(results));
                        for(var i=0; i<this.documentListData.length;i++) {
                            for (let j = 0; j <  results.length; j++) {
                                var docObj = {};
                                docObj.documentType = this.documentListData[i].documentType;
                                docObj.documentNumber = this.documentListData[i].documentNumber;
                                docObj.sObjectName = this.documentListData[i].sObjectName;
                                docObj.sObjId = this.documentListData[i].sObjId;
                                docObj.documentIDURL = this.documentListData[i].documentIDURL;
                                docObj.isUploaded = this.documentListData[i].isUploaded;
                                docObj.hasUrl = this.documentListData[i].hasUrl;
                                docObj.fileUrl = window.location.host +this.documentListData[i].fileUrl;
                                docObj.recordId = this.leadId;
                                docObj.leadId = this.lead_Id;
                                docObj.fileType = this.documentListData[i].fileType;
                                if(this.documentListData[i].documentID != undefined || this.documentListData[i].documentID != null || this.documentListData[i].documentID != ''  ) {
                                    docObj.documentID = this.documentListData[i].documentID;
                                } else {
                                        if(this.documentListData[i].documentType == results[j].Document_Type__c){
                                            docObj.documentID = results[j].documentID;
                                            docObj.fileType = results[j].FileExtension__c;
                                        }
                                    docObj.documentID = '';
                                }
                                docObj.documentName = this.documentListData[i].documentName;
                                docObj.blobFile = this.documentListData[i].blobFile;
                                tempData.push(docObj);
                            }
                        }
                        
                        this.documentListData = [];
                        this.documentListData = tempData;
                        //this.dispatchEvent(new RefreshEvent());
                        //this.getDataFromApex();
                        this.dispatchEvent(new CustomEvent('documentlist' , {detail : this.documentListData,bubbles: true}));
                        this.isLoaded = false;
                }).catch((error) => {
                    this.isLoaded = false;
                    const event = new ShowToastEvent({
                        title: 'error',
                        message: JSON.stringify(error).includes('heap') ? 'File size too large.': error,
                        variant: 'error',
                        mode: 'dismissable'
                    });
                    this.dispatchEvent(event);
                    console.error('Lookup error' +  JSON.stringify(error));
                    this.errors = [error];
                });
            }else{
                console.log('files: ', JSON.stringify(event.detail.files));
                this.dispatchEvent(new CustomEvent('documentlist' , {detail : this.documentListData,bubbles: true}));
                updateContentVersion({cvId: event.detail.files[0].contentVersionId, docType: event.detail.docType}).then(()=>{
                    console.log('files: success');
                    this.isLoaded = false;
                }).catch((error) => {
                    this.isLoaded = false;
                    const event = new ShowToastEvent({
                        title: 'error',
                        message: JSON.stringify(error).includes('heap') ? 'File size too large.': error,
                        variant: 'error',
                        mode: 'dismissable'
                    });
                    this.dispatchEvent(event);
                    console.error('Lookup error' +  JSON.stringify(error));
                    this.errors = [error];
                });
            }
                 
        }
        else{
            this.isLoaded = true;
            console.log('JSON.stringify(this.documentListData) ===> ' , JSON.stringify(this.documentListData));
            uploadData( { documentListJSON : JSON.stringify(this.documentListData)} ).then((results) => {
                console.log('resultsresults > ',JSON.stringify(results));
                if(results.startsWith("Success")) {
                    const event = new ShowToastEvent({
                        title: 'Success',
                        message: results,
                        variant: 'success',
                        mode: 'dismissable'
                    });
                    this.dispatchEvent(event);
                    var tempData = [];
                    for(var i=0; i<this.documentListData.length;i++) {
                        var docObj = {};
                        console.log('fileUrl >>>> ',this.documentListData[i].fileUrl);
                        docObj.documentType = this.documentListData[i].documentType;
                        docObj.documentNumber = this.documentListData[i].documentNumber;
                        docObj.sObjectName = this.documentListData[i].sObjectName;
                        docObj.sObjId = this.documentListData[i].sObjId;
                        docObj.documentIDURL = this.documentListData[i].documentIDURL;
                        docObj.isUploaded = this.documentListData[i].isUploaded;
                        docObj.hasUrl = this.documentListData[i].hasUrl;
                        docObj.fileUrl = window.location.host +this.documentListData[i].fileUrl;
                        docObj.recordId = this.leadId;
                        docObj.leadId = this.lead_Id;
                        docObj.fileType = this.documentListData[i].fileType;
                        docObj.isSalesBookingDocuments = this.documentListData[i].isSalesBookingDocuments;
                        docObj.UnitName = (docObj.isSalesBookingDocuments) ? this.documentListData[i].UnitName : null;
                        docObj.UnitId = (docObj.isSalesBookingDocuments) ? this.documentListData[i].UnitId : null;
                        console.log('doc id in child1',this.documentListData[i].documentID);
                        if(this.documentListData[i].documentID != undefined || this.documentListData[i].documentID != null || this.documentListData[i].documentID != ''  ) {
                            docObj.documentID = this.documentListData[i].documentID;
                        } else {
                            docObj.documentID = '';
                        }
                        docObj.documentName = this.documentListData[i].documentName;
                        docObj.blobFile =null;
                        
                        tempData.push(docObj);
                    }
                    this.documentListData = [];
                    this.documentListData = tempData;
                    this.isLoaded = false;
                    //this.documentListData.push.apply(this.documentListData, this.tempDocumentListData);
                    //this.documentListData = this.tempDocumentListData;
                } else if(results.startsWith("Warning")) {
                    const event = new ShowToastEvent({
                        title: 'Warning',
                        message: results,
                        variant: 'warning',
                        mode: 'dismissable'
                    });
                    this.dispatchEvent(event);
                    this.isLoaded = false;
                } else if(results.startsWith("Error")) {
                    const event = new ShowToastEvent({
                        title: 'Error',
                        message: results,
                        variant: 'error',
                        mode: 'dismissable'
                    });
                    this.dispatchEvent(event);
                }
                this.isLoaded = false;
                // this will tell the view to refresh its contents
                this.dispatchEvent(new RefreshEvent());
                //this.getDataFromApex();
                //this.dispatchEvent(new CustomEvent('documentlist' , {detail : this.documentListData,bubbles: true}));
    
                //location.reload();
                //resetForm();
            }).catch((error) => {
                this.isLoaded = false;
                console.error('Lookup error' +  JSON.stringify(error), JSON.stringify(error));
                this.errors = [error];
            });
        }
        
        console.log('documentListData at the end  ',JSON.stringify(this.documentListData));
    }

    @track isBookingDocumentsFound = false;
    getDataFromApex() {
        console.log('called');
        this.isLoaded = true;
        console.log('this.recordId ====> ', this.recordId);
        console.log('objectAPIName =====> ' , this.objectAPIName);
        getDataInJS( { parentId : this.recordId} ).then((results) => {
                
            console.log('inside ',results.length);
            console.log('prepared doc list ==> ' , JSON.stringify(results));
            if(results.length>0) {
                this.hasDocumentList = true;
                this.documentListData = results;
                this.isBookingDocumentsFound = this.documentListData[0].isSalesBookingDocuments;
                console.log('inside1 ',this.hasDocumentList);
            } else {
                this.hasDocumentList = false;
            }
            for(var i=0; i<this.documentListData.length;i++) {
                console.log('URl Check '+this.documentListData[i].hasUrl);
            }
            this.isLoaded = false;
        }).catch((error) => {
            
            console.error('Lookup error' +  JSON.stringify(error), JSON.stringify(error));
            this.errors = [error];
            this.isLoaded = false;
        });
    }


    resetForm() {
        const inputFields = this.template.querySelectorAll('lightning-input-field');
        if (inputFields) {
            inputFields.forEach(field => {
                field.reset();
            });
        }
    }
    documentPreviewHandler(event){
        console.log('selected document id ==> ' , event.currentTarget.dataset.id);
        console.log('window.location.hostname ==> ' , window.location.hostname);
        console.log('window.location ==> ' , window.location);
        //window.open('/lightning/cmp/c__GetSharepointFileHelper?c__recordId='+event.currentTarget.dataset.id+'&c__parentId="');
       // window.open('/lightning/cmp/c__GetSharepointFileHelper?c__recordId='+event.currentTarget.dataset.id+'&c__parentId="');
        ///lightning/cmp/c__GetSharepointFileHelper?c__recordId=a0E2600000pmPnM&amp;c__parentId="
        if(this.isonlyStoreInSf){
            let redirecrURL = '/'+event.currentTarget.dataset.cvid;
            console.log('redirecrURL: ',redirecrURL);
            window.open(redirecrURL);
        }else{
            getPriviewURL({documentId : event.currentTarget.dataset.id}).then(result =>{
                var htmlString = result;
                var hrefRegex = /href="([^"]*)"/;
                var hrefValue = hrefRegex.exec(htmlString)[1];
                var cleanedUrl = hrefValue.replace(/&amp;/g, '&');
                window.open(cleanedUrl);
                console.log('hrefValue ===> ',cleanedUrl);
                
            }).catch(error =>{
                console.log('documentPreviewHandler ==> error ==> ' , JSON.stringify(error));
    
            })
        }
    }

}