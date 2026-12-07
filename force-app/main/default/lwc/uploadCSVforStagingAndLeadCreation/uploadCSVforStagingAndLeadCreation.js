import { LightningElement,track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import uploadFile from '@salesforce/apex/uploadCSVForStagingAndLeadCreation.uploadFile';
import getStagingData from '@salesforce/apex/uploadCSVForStagingAndLeadCreation.getStagingData';
export default class UploadCSVforStagingAndLeadCreation extends NavigationMixin(LightningElement) {
    filesUploaded = [];
    @track fileName = '';
    @track showFileName = false;
    @track fileName = '';
    file
    fileContents;
    fileReader;
    content; 
    batachName;
    selectedStagingBatchId;
    isShowTable = false;
    isLoading = false;
    batchStatus = 'All';
    stagingData = [];
    isDisabledSubmitHandler = true;
    

    tableHeaders = ['Name','FirstName','Last Name','Email','Mobile','Status'];
    SBStatusOptions = [{'label' : 'All' , 'value' : 'All'},{'label' : 'Success' , 'value' : 'Success'},{'label' : 'Failure' , 'value' : 'Failure'}];
    openfileUpload(event) {
        if(event.target.files.length > 0) {
            this.filesUploaded = event.target.files; 
            this.fileName = event.target.files[0].name;
            this.showFileName = true;
        }
    }
    handleClick(event) {
        this.isLoading = true;
        this.file = this.filesUploaded[0];
        if(this.file == undefined) {
            this.isLoading = false;
            this.handleToastMessage("Error","No File is Uploaded");
        }else if(this.batachName == undefined || this.batachName == ''){
            this.handleToastMessage("Error","Enter the batch name");
            this.isLoading = false;
        }else{
            this.fileReader= new FileReader();
                this.fileReader.onloadend = (() => {
                this.fileContents = this.fileReader.result;
                this.saveToFile();
            });
            this.fileReader.readAsText(this.file);
           // this.isLoading = false;
        }
        
    }
    saveToFile(){
        uploadFile({ base64Data: JSON.stringify(this.fileContents) , batchName : this.batachName})
        .then(result => {
            console.log('result is ==> ', JSON.stringify(result));
            this.data = result;
            this.isLoading = false;
            this.handleToastMessage("Info","File upload is in progress, for the more information please check the Progress Tracker section");
            this.batachName = '';
        })
        .catch(error => {
            this.isLoading = false;
            console.log("Error",JSON.stringify(error));
            this.handleToastMessage("Error",JSON.stringify(error));
        });
    }
    handleToastMessage(toastType, message){
        var variant;
        toastType == "Success" ? variant = "success" : (toastType == "Error" ? variant = "error": (toastType == "Info" ? variant = "info": variant = ''));
        const event = new ShowToastEvent({
            title: toastType,
            message: message,
            variant: variant,
            mode: "dismissable"
        });
        this.dispatchEvent(event);
    }
    batachNameChangeHandler(event){
        this.batachName = event.target.value;
    }
    lookupRecord(event){
        this.selectedStagingBatchId = (JSON.stringify(event.detail.selectedRecord) != undefined && JSON.stringify(event.detail.selectedRecord) != '') ?  event.detail.selectedRecord.Id : '';
        this.isDisabledSubmitHandler = (this.selectedStagingBatchId != undefined && this.selectedStagingBatchId != '') ? false : true;
    }
    handleSBStatus(event){
        this.batchStatus = event.target.value;
    }
    showNoRecordsMessage = false;
    submitHandler(){
        this.isLoading = true;
        getStagingData({
            stagingBatchId : this.selectedStagingBatchId,
            stagingStatus : this.batchStatus
        }).then(result =>{
            if(result.length > 0){
                this.showNoRecordsMessage = false;
                this.isShowTable = true;
                this.stagingData = result;
                this.showPaginationButtons = this.stagingData.length  > this.itemsPerPage ? true : false;
            }else{
                this.isShowTable = false;
                this.showNoRecordsMessage = true;
            }
            this.isLoading = false;
        }).catch(error =>{
            this.isLoading = false;
        })
    }
    /* pagination methods and properties start here */
    currentPage = 1;
    itemsPerPage = 10;
    disablePrev = true;
    disableNext = false;
    showPaginationButtons = false;
    get pageSizes() {
        const maxRecords = this.stagingData.length; 
        const validPageSizes = [];
        for (let pageSize = 10; pageSize <= maxRecords; pageSize += 10) {
            validPageSizes.push({ label: String(pageSize), value: pageSize });
        }
        validPageSizes.push({ label: String(this.stagingData.length), value: this.stagingData.length });
        return validPageSizes;
    }
    get startRecord() {
        return (this.currentPage - 1) * this.itemsPerPage + 1;
    }

    get endRecord() {
        return Math.min(this.currentPage * this.itemsPerPage, this.stagingData.length);
    }
    get paginatedStagingList() {
        const start = (this.currentPage - 1) * this.itemsPerPage;
        const end = start + this.itemsPerPage;
        return this.stagingData.slice(start, end);
    }
    handlePrevious(){
        if (this.currentPage > 1) {
            this.currentPage--;
            this.disableNext = false;
        }
        this.disablePrev = this.currentPage == 1;
    }
    handleNext(){
        if (this.currentPage < Math.ceil(this.stagingData.length / this.itemsPerPage)) {
            this.currentPage++;
            this.disablePrev = false;
        }
        this.disableNext = this.currentPage >= Math.ceil(this.stagingData.length / this.itemsPerPage);
    }
    handlePageSizeChange(event) {
        this.itemsPerPage = parseInt(event.detail.value, 10);
        this.currentPage = 1;
        this.disablePrev = this.currentPage === 1;
        this.disableNext = this.currentPage >= Math.ceil(this.stagingData.length / this.itemsPerPage);
    }
    /* pagination methods and properties end here */
    /* download csv sample format for the lead import start here */
    @track userData= [{}];
    @track headers = {
        LeadID : 'Lead ID',
        CampaignName : 'Campaign Name',
        ResidenceCountry : 'Residence Country',
        Project : 'Project',
        InquiryDate : 'Inquiry Date',
        PropertyConsultant : 'PC',
        Channel : 'Channel**',
        PlatformSource : 'Platform Source**',
        Medium : 'Medium**',
        FirstName:"First Name**",
        LastName:"Last Name**",
        MobileCountryCode : 'Mobile country code**',
        MobileNumber : 'Number**',
        AlternateNumber1 : 'Alternate Number 1',
        AlternateNumber2 : 'Alternate Number 2',
        AlternateNumber3 : 'Alternate Number 3',
        Email: 'E-mail**',
        LeadStatus : 'Lead Status',
        Rating : 'Rating',
        LeadSubStatus : 'Lead Sub-Status',
        Remarks : 'Remarks',
        BrokerName : 'Broker Name',
        UnregisteredBrokerName : 'Unregistered Broker Name'
    }
    downloadCSV(){
        this.exportCSVFile(this.headers, this.userData, "LeadUploadCSVFormat")
    }
    exportCSVFile(headers, totalData, fileTitle){
        if(!totalData || !totalData.length){
            return null
        }
        const jsonObject = JSON.stringify(totalData)
        const result = this.convertToCSV(jsonObject, headers)
        if(result === null) return
        const blob = new Blob([result])
        const exportedFilename = fileTitle ? fileTitle+'.csv' :'export.csv'
        if(navigator.msSaveBlob){
            navigator.msSaveBlob(blob, exportedFilename)
        } else if (navigator.userAgent.match(/iPhone|iPad|iPod/i)){
            const link = window.document.createElement('a')
            link.href='data:text/csv;charset=utf-8,' + encodeURI(result);
            link.target="_blank"
            link.download=exportedFilename
            link.click()
        } else {
            const link = document.createElement("a")
            if(link.download !== undefined){
                const url = 'data:text/csv;charset=utf-8,' + encodeURIComponent(result);
                link.setAttribute("href", url)
                link.setAttribute("download", exportedFilename)
                link.style.visibility='hidden'
                document.body.appendChild(link)
                link.click()
                document.body.removeChild(link)
            }
        }
        
    
    }
    convertToCSV(objArray, headers){
        const columnDelimiter = ','
        const lineDelimiter = '\r\n'
        const actualHeaderKey = Object.keys(headers)
        const headerToShow = Object.values(headers) 
        let str = ''
        str+=headerToShow.join(columnDelimiter) 
        str+=lineDelimiter
        const data = typeof objArray !=='object' ? JSON.parse(objArray):objArray
        return str
    }
    

   
    /* download csv sample format for the lead import end here */
}