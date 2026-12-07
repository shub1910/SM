import { LightningElement, wire, track } from 'lwc';
import getCustomerUnits from '@salesforce/apex/TerminationNotificationSendController.getCustomerUnits';
import uploadFile from '@salesforce/apex/TerminationNotificationSendController.uploadFile';
import runBatch from '@salesforce/apex/TerminationNotificationSendController.runBatch';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
//import uploadFile from '@salesforce/apex/UploadFileswithStandardDocuController.uploadFile';

const COLUMNS = [
    { label: 'Name', fieldName: 'Name' },
    { label: 'Customer Unit Name', fieldName: 'CustomerUnitName'},
    { label: 'Account', fieldName: 'AccountName' },
    { label: 'Email Address', fieldName: 'AccountEmail' },
    { label: 'Sales Booking', fieldName: 'SalesBookingName' },
   // { label: 'Defaulter Notice Generated', fieldName: 'DefaulterNoticeGenerated', type: 'boolean' },
   { label: 'Developer Notice Generated Date', fieldName: 'DeveloperNoticeGeneratedDate', type: 'text' },
    { label: 'Outstanding Amount', fieldName: 'Outstanding_Amont' },
    { label: 'Project Completion', fieldName: 'Project_Completion' },
    {
        type: 'button',
        label: 'Upload',
        initialWidth: 100,
        typeAttributes: {
            label: 'Upload',
            name: 'upload',
            variant: 'brand', 
            disabled: { fieldName: 'disableUpload' }
        }
    },
    {
        type: 'button',
        label: 'Send Email',
        initialWidth: 120,
        typeAttributes: {
            label: 'Send Email',
            name: 'send_email',
            variant: 'success',
            disabled: { fieldName: 'disableSend' }
        }
    }
];

export default class TerminationNotificationSend extends LightningElement {
    @track allCustomerUnits = [];
    @track customerUnits = [];
    @track selectedIds = [];
    @track searchKey = '';
    @track totalselected = 0;
    @track isUploadModalOpen = false;
    @track selectedRecordId;
    fileData;
    columns = COLUMNS;

    @wire(getCustomerUnits)
    wiredCustomerUnits({ data, error }) {
        if (data) {
            this.allCustomerUnits = data.map(row => ({
 
                Id: row.Id,
                Name: row.Name,
                CustomerUnitName: row.Customer_Unit__r.Name,
                AccountName: row.Customer_Unit__r.Account__r?.Name || '',
                AccountEmail: row.Customer_Unit__r.Account__r?.Email_Address_Masked__c || '',
                SalesBookingName: row.Customer_Unit__r.Sales_Booking__r?.Name || '',
                //DefaulterNoticeGenerated: row.Defaulter_Notice_Generated__c,
                DeveloperNoticeGeneratedDate: this.formatDate(row.Dev_Notice_Generation_Date__c),
                Outstanding_Amont: row.Customer_Unit__r.Outstanding_Installment_Amount__c,
                Project_Completion: row.Customer_Unit__r.Project_Completion__c,
                disableUpload: true,
                disableSend: true
            
            }));
            this.customerUnits = [...this.allCustomerUnits];
        } else if (error) {
            this.showToast('Error', error.body.message, 'error');
        }
    }

    formatDate(dateValue) {
    if (!dateValue) {
        return ''
    }

        const date = new Date(dateValue);

        const day = String(date.getDate()).padStart(2, '0');
        const month = String(date.getMonth() + 1).padStart(2, '0'); // Months are 0-based
        const year = date.getFullYear();

        return `${day}-${month}-${year}`;
    }


    get showBulkSend() {
        return this.selectedIds && this.selectedIds.length >= 2;
    }

    get showRowSend() {
        return !this.selectedIds || this.selectedIds.length < 2;
    }
    
    //SEARCH    
    handleSearch(event) {
        this.searchKey = event.target.value.toLowerCase();

        this.customerUnits = this.allCustomerUnits.filter(row =>
            row.CustomerUnitName.toLowerCase().includes(this.searchKey) ||
            row.Name.toLowerCase().includes(this.searchKey) ||
            row.AccountName.toLowerCase().includes(this.searchKey) ||
            row.SalesBookingName.toLowerCase().includes(this.searchKey)
        );
    }

    // ROW SELECTION
   handleRowSelection(event) {
        this.selectedIds = event.detail.selectedRows.map(row => row.Id);

        const isBulkMode = this.selectedIds.length >= 2;

        this.customerUnits = this.customerUnits.map(row => {
            return {
                ...row,
                disableUpload: !this.selectedIds.includes(row.Id),
                disableSend: isBulkMode || !this.selectedIds.includes(row.Id),
            };
        });

        this.totalselected = this.selectedIds.length;
    }

    handleRowAction(event) {
        
        console.log('--handleRowAction : ');

        const actionName = event.detail.action.name;
        const row = event.detail.row;

        if (actionName === 'upload') {
            this.selectedRecordId = row.Id;
            this.isUploadModalOpen = true;
        } else if (actionName === 'send_email') {
            this.sendSingle(row.Id);
            console.log('handleRowAction ~ Id : ' ,row.Id);
        }
    }

    openFileUpload(recordId) {
        this.template.querySelector('lightning-file-upload').recordId = recordId;
    }

    sendSingle(noticeId) {
        console.log('sendSingle ~ Id : ' ,noticeId);
        runBatch({ noticeIds: noticeId})
            .then(() => {
                this.showToast('Success', 'Email sent successfully', 'success');
            })
            .catch(error => {
                this.showToast('Error', error.body.message, 'error');
            });
    }

        @track fileName = ''; 

        // Getter to determine the dynamic label
        get dynamicLabel() {
        return this.fileName ? `Selected File: ${this.fileName}` : 'Select File (.pdf)';
        }

    handleFileChange(event) {
        const file = event.target.files[0];
        if (!file) return;

        // 1. Get the file extension
        const extension = file.name.substring(file.name.lastIndexOf('.')).toLowerCase();

        // 2. Validate the extension
        if (extension !== '.pdf') {
            this.showToast('Error', 'Invalid file type. Please upload a PDF file.', 'error');
            this.fileName = ''; 
            // Clear the file data and reset the input field
            this.fileData = null;
            event.target.value = null; 
            return;
        }
         this.fileName = file.name;
        const reader = new FileReader();
        reader.onload = () => {
            const base64 = reader.result.split(',')[1];
            this.fileData = {
                base64,
                filename: 'Signed Developer Notice.pdf'
            };
        };
        reader.readAsDataURL(file);
    }

    handleUpload() {
    if (!this.fileData) {
            this.showToast('Error', 'Please select a file', 'error');
            return;
        }

        uploadFile({
            base64: this.fileData.base64,
            filename: this.fileData.filename,
            recordId: this.selectedRecordId,
            docType: 'Signed Developer Notice'
        })
        .then(() => {
            this.showToast('Success', 'File uploaded successfully', 'success');
            this.closeModal();
        })
        .catch(error => {
            this.showToast('Error', error.body.message, 'error');
        });
    }

    closeModal() {
        this.isUploadModalOpen = false;
        this.fileData = null;
        this.fileName = ''; 
    }

    //Bulk Send
    handleBulkSend() {
        if (this.selectedIds.length === 0) {
            this.showToast('Warning', 'Please select at least one record', 'warning');
            return;
        }
    console.log('--handleBulkSend ~ selectedIds : ' , JSON.stringify(this.selectedIds));
        runBatch({ noticeIds: this.selectedIds })
            .then(() => {
                this.showToast('Success', 'Bulk email sending initiated', 'success');
            })
            .catch(error => {
                this.showToast('Error', error.body.message, 'error');
            });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}