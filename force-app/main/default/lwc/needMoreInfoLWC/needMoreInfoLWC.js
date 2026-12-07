import { LightningElement, api, track } from 'lwc';
import getMedatadataTypes from '@salesforce/apex/AgentOnboardingController.getAgencyOnboardingDocs';
import deleteOldDocuments from '@salesforce/apex/AgentOnboardingController.deleteOldDocuments';
import getNeedMoreInfoComments from '@salesforce/apex/AgentOnboardingController.getNeedMoreInfoComments';
//import callSharepointFileCreationEndpoint from '@salesforce/apex/AgentOnboardingController.callSharepointFileCreationEndpoint';
import uploadFile from '@salesforce/apex/AgentOnboardingController.uploadFile';
import THANKYOU_LOGO from '@salesforce/resourceUrl/Thank_You_Logo';
import LightningAlert from 'lightning/alert';

export default class NeedMoreInfo extends LightningElement {

    @api reqNum;
    @track heading;
    @track tradeLicenseRequired = false;
    @track reraRequired = false;
    @track passportRequired = false;
    @track visaRequired = false;
    @track emiratesRequired = false;
    @track nationalRequired = false;
    @track bankDocRequired = false;
    @track vatRequired = false;
    @track showFileName = false;
    @track tradeLicenseFileName;
    @track RERAFileName;
    @track passportFile;
    @track visaFile;
    @track emiratesFile;
    @track nationalFile;
    @track bankAccountDoc;
    @track vatFile;
    @track filesToUpload = [];
    @track taskComments;
    @track docsUploaded = [];
    @track showSpinner = false;
    @track uploadSuccess = false;
    @track PoaRequired = false;
    @track othersRequired = false;
    @track docsReq;
    @track thankyouLogo;
    @track documents = [];
    @track documentTypes =[];
    @track fileNames = []
    connectedCallback() {
        this.getComments();
        this.getTaskData();
        console.log(':::request Number::' + this.reqNum);
        this.thankyouLogo = THANKYOU_LOGO;
      
    }
    getTaskData(){
        getNeedMoreInfoComments({ reqNum: this.reqNum })
            .then(result => {
                this.docsReq = result.documentsReq;

                if (result != null) {
                    this.taskComments = result.comments.toLowerCase();
                    this.agentOnboardingId = result.requestId;
                    if (!this.taskComments.includes('please upload')) {
                        this.heading = 'Please upload ' + result.documentsReq;
                    } else {
                        this.heading = 'Please Upload ' + result.documentsReq;
                    }
                    this.checkComments();
                }
            })
            .catch(err => {
                console.log('::Error::' + err);
            });
    }

    getComments() {
        getMedatadataTypes({ reqNum: this.reqNum })
            .then(result => {
                console.log('Added' + JSON.stringify(result));
                console.log('::::Result documents::' + JSON.stringify(result));
                this.documents = result;
                this.documents = result.map(ele => {
                    return {
                        ...ele, hasFile: false,
                        hasBankFile: ele.Document_Type__c == 'Bank Letter' || ele.Document_Type__c == 'Company Bank Letter' ? true : false,
                        hasVatFile: ele.Document_Type__c == 'VAT Declaration' ? true : false,
                        file: {}
                    }
                })
                
                /*if (result != null) {
                    this.taskComments = result.comments.toLowerCase();
                    this.agentOnboardingId = result.requestId;
                    if (!this.taskComments.includes('please upload')) {
                        this.heading = 'Please upload ' + result.documentsReq;
                    } else {
                        this.heading = 'Please Upload ' + result.documentsReq;
                    }
                    this.checkComments();
                }*/
            })
            .catch(err => {
                console.log('::Error::' + err);
            });
    }

    checkComments() {
        console.log('Comments++' + this.taskComments);

        if (this.docsReq.includes('Valid Trade License')) {
            this.tradeLicenseRequired = true;
            this.docsUploaded.push('Valid Trade License');
        }
        if (this.docsReq.includes('Valid RERA Certificate')) {
            this.reraRequired = true;
            this.docsUploaded.push('Valid RERA Certificate');
        }
        if (this.docsReq.includes('Signatory passport copy')) {
            this.passportRequired = true;
            this.docsUploaded.push('Signatory passport copy');
        }
        if (this.docsReq.includes('Visa')) {
            this.visaRequired = true;
            this.docsUploaded.push('Visa');
        }
        if (this.docsReq.includes('Emirates ID Copy of Authorized Signatory')) {
            this.emiratesRequired = true;
            this.docsUploaded.push('Emirates ID Copy of Authorized Signatory');
        }
        if (this.docsReq.includes('Broker RERA Card')) {
            this.nationalRequired = true;
            this.docsUploaded.push('Broker RERA Card');
        }
        if (this.docsReq.includes('Bank Letter')) {
            this.bankDocRequired = true;
            this.docsUploaded.push('Bank Letter');
        }
        if (this.docsReq.includes('VAT Disclosure')) {
            this.vatRequired = true;
            this.docsUploaded.push('VAT Disclosure');
        }
        if (this.docsReq.includes('POA and MOA')) {
            this.PoaRequired = true;
            this.docsUploaded.push('POA and MOA');
        }
        if (this.docsReq.includes('Other Documents')) {
            this.othersRequired = true;
            this.docsUploaded.push('Other Documents');
        }
    }

    handleFileUploadsSubmit() {
        console.log('Inside Submit::' + JSON.stringify(this.docsUploaded));

        if (this.validateFields()) {
            this.showSpinner = true;
            console.log('Inside validate fields submit');
            deleteOldDocuments({ agencyRecordId: this.agentOnboardingId, uploadedDocs: this.docsUploaded })
                .then(result => {
                    console.log('::Result::' + result);
                    if (result) {
                        this.uploadNewDocuments();
                    }
                })
                .catch(err => {
                    console.log(':Error::' + JSON.stringify(err));
                    console.log(':Erro handle filer::' + err);
                })
        }
    }

    uploadNewDocuments() {
        if (this.filesToUpload) {
            for (var i = 0; i < this.filesToUpload.length; i++) {
                console.log('>>upload new>>'+this.filesToUpload[i].Title);
                uploadFile({ base64: this.filesToUpload[i].VersionData, filename: this.filesToUpload[i].Title, recordId: this.agentOnboardingId, docType: this.filesToUpload[i].DocType })
                    .then(result => {
                        console.log('>>file uploaded>>>');
                        this.uploadSuccess = true;
                        this.showSpinner = false;
                    })
                    .catch(err => {
                        console.log('>>error in uploading>>' + JSON.stringify(err));
                        this.showSpinner = false;
                    });
            }
        }
    }



    sendSuccessEmail(agentOnboardingId) {
        sendEmail({ reqId: agentOnboardingId })
            .then((result) => {
                console.log('::Email sent successfully:' + result);
            })
            .catch((err) => {
                console.log('::Error in send more info email' + JSON.stringify(err));
            });
    }

    validateFields() {
        var isValid = true;
        this.template.querySelectorAll('.validate').forEach(element => {
            if (element.value == '' || element.value == undefined) {
                console.log(':::::report validity::::');
                element.reportValidity();
                isValid = false;
            }
        });
        console.log('::isvalid::', isValid);
        return isValid;
    }

    handleTradeLicenseUpload(event) {
        console.log('inside trade');
        this.handleFileUpload(event, 'Valid Trade License');
        this.docsUploaded.push('Valid Trade License');
    }

    handleRERACertificateUpload(event) {
        console.log('inside rera');
        this.handleFileUpload(event, 'Valid RERA Certificate');
        this.docsUploaded.push('Valid RERA Certificate');
    }

    handlePassportUpload(event) {
        console.log('inside passport');
        this.handleFileUpload(event, 'Signatory passport copy');
        this.docsUploaded.push('Signatory passport copy');
    }

    handleVisaCopy(event) {
        console.log('inside Visa Copy');
        this.handleFileUpload(event, 'Visa');
        this.docsUploaded.push('Visa');
    }

    handleEmiratesID(event) {
        console.log('inside Emirates ID');
        this.handleFileUpload(event, 'Emirates ID Copy of Authorized Signatory');
        this.docsUploaded.push('Emirates ID Copy of Authorized Signatory');
    }

    handleNationalID(event) {
        console.log('Broker RERA Card');
        this.handleFileUpload(event, 'Broker RERA Card');
        this.docsUploaded.push('Broker RERA Card');
    }

    handleBankAccountDetails(event) {
        console.log('inside Bank Account Details');
        this.handleFileUpload(event, 'Bank Letter');
        this.docsUploaded.push('Bank Letter');
    }

    handleVATDisclosure(event) {
        console.log('inside VAT Disclosure');
        this.handleFileUpload(event, 'VAT Disclosure');
        this.docsUploaded.push('VAT Disclosure');
    }

    handleOtherDocUpload(event) {
        console.log('inside Other');
        this.handleFileUpload(event, 'Other Documents');
        this.docsUploaded.push('Other Documents');
    }

    handlePOADocUpload(event) {
        console.log('inside POA Upload');
        this.docsUploaded.push('POA and MOA');
        this.handleFileUpload(event, 'POA and MOA');
    }

    handleFileUpload(event) {
        
        console.log('event.target.files', event.target.files);
        this.docsUploaded.push(event.target.name);
        console.log('Inside if');
        const file = event.target.files[0]
        const docName = event.target.name
            
        let reader = new FileReader();
        reader.onload = e => {
            let base64 = 'base64,';
            let content = reader.result.split(',')[1];
            let fileUploadObj = {};
            fileUploadObj.PathOnClient = file.name;
            fileUploadObj.Title = file.name;
            fileUploadObj.VersionData = content;
            fileUploadObj.DocType = docName;
            fileUploadObj.reUploaded = true;
            this.filesToUpload.push(fileUploadObj);
            for (let i = 0; i < this.documents.length; i++) {
                console.log('this.documents[i].Label....' + this.documents[i].Label + '...........' + docName)

                if (this.documents[i].Document_Type__c == docName) {
                    this.documents[i].hasFile = true;
                    this.documents[i].file = { "name": file.name };
                    if (this.fileNames.includes(file.name)) {
                        LightningAlert.open({
                            message: '"' + file.name + '" is Already Uploaded. Please Upload a different file/with different name',
                            theme: 'error', // 'success', 'error', 'warning', 'info'
                            label: 'Error',
                        });
                        console.log(result + 'false' + file.name + docName)
                        this.removeFile(result, false, file.name, docName);
                    }
                    else {
                        const obj = {
                            docType: docName,
                            fileName: file.name
                        }
                        this.fileNames.push(file.name)
                        
                    }
                    console.log('this.documents[i].file....' + JSON.stringify(this.documents[i].file))
                }
            }
            console.log('this.filesToUpload', JSON.stringify(this.filesToUpload));
        };

        reader.readAsDataURL(file);
    }

    removeFile(event) {
        //this.filesToUpload = [];
        // Modified by Manoj
        let count = 0;
        for (let i = 0; i < this.filesToUpload.length; i++) {
            if (this.filesToUpload[i].FileKey == event.target.name) {
                this.filesToUpload.splice(count, 1);
            }
            count = count + 1;
        }
    }

    @track isShowModalImage;
    hideModalBoxImage() {
        this.isShowModalImage = false;
    }
    handlePreviewClick(event) {
        // Changes done by Manoj

        console.log('Inside preview click');
        this.isShowModalImage = true;
        let contentType;
        let blobData;
        for (let i = 0; i < this.filesToUpload.length; i++) {
            if (this.filesToUpload[i].FileKey == event.target.name) {
                contentType = this.filesToUpload[i].PathOnClient;
                contentType = contentType.substring(contentType.indexOf('.') + 1);
                blobData = "data:" + contentType + ";base64," + this.filesToUpload[i].VersionData;
                this.imageData = blobData;
                break;
            }
        }
    }

    /*handleFileUpload(event) {
        let fileType = event.target.name;
        let file = event.target.files[0];
        console.log(':::file type:::' + fileType);
        var documentType = '';

        if (fileType == 'tradeLicense') {
            this.showFileName = true;
            this.tradeLicenseFileName = file.name;
            documentType = 'Trade License';
        }
        if (fileType == 'RERA Certificate') {
            this.showFileName = true;
            this.RERAFileName = file.name;
            documentType = 'RERA Certificate';
        }
        if (fileType == 'passport') {
            this.showFileName = true;
            this.passportFile = file.name;
            documentType = 'Passport';
        }
        if (fileType == 'visa') {
            this.showFileName = true;
            this.visaFile = file.name;
            documentType = 'Visa';
        }
        if (fileType == 'emirates') {
            this.showFileName = true;
            this.emiratesFile = file.name;
            documentType = 'Emirates ID';
        }
        if (fileType == 'national') {
            this.showFileName = true;
            this.nationalFile = file.name;
            documentType = 'National ID';
        }
        if (fileType == 'bankAccounts') {
            this.showFileName = true;
            this.bankAccountDoc = file.name;
            documentType = 'Bank Account';
        }

        if (fileType == 'vatDsiclosure') {
            this.showFileName = true;
            this.vatFile = file.name;
            documentType = 'VAT Disclosure';
        }

        var reader = new FileReader()
        reader.onload = () => {
            var base64 = reader.result.split(',')[1]
            var extension = file.name.split('.').pop()
            this.filesToUpload.push({
                'fileName': file.name,
                'fileBody': base64,
                'fileType': documentType,
                'fileExtension': extension
            });
            console.log(':::files To upload::' + this.filesToUpload.length);
            console.log(':::files To Upload:::' + JSON.stringify(this.filesToUpload));
        }
        reader.readAsDataURL(file)
    }*/

}