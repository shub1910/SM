import { LightningElement, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { loadScript } from 'lightning/platformResourceLoader';
import SHEETJS from '@salesforce/resourceUrl/SheetJS';
import insertTASRecords from '@salesforce/apex/TASAllocationController.insertTASRecords';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class UploadTAS extends NavigationMixin(LightningElement) {
    @track showSpinner = false;
    @track fileName = '';
    @track isFailed = false;
    @track isSuccess = false;
    @track isFileLoaded = false;
    @track errorsInUpsert = [];
    @track noOfSuccessRecords = 0;
    formattedData = [];

    get isUploadDisabled() {
        return !this.isFileLoaded;
    }

    connectedCallback() {
        loadScript(this, SHEETJS).catch(err => console.error(err));
    }

    downloadSampleFile() {
        const timestamp = new Date().getTime();
         let url = window.location.origin + '/resource/tas_upload?v=' + timestamp;
            this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: url }
        });
    }

    handleRefresh() {
        // Page refresh to clear all states and inputs
        window.location.reload();
    }

    handleFileChange(event) {
        const file = event.target.files[0];
        if (file) {
            this.fileName = file.name;
            this.showSpinner = true;
            this.isSuccess = false;
            this.isFailed = false;

            const reader = new FileReader();
            reader.onload = (e) => {
                const data = new Uint8Array(e.target.result);
                const workbook = XLSX.read(data, { type: 'array' });
                const worksheet = workbook.Sheets[workbook.SheetNames[0]];
                const jsonData = XLSX.utils.sheet_to_json(worksheet, { header: 1 });
                
                 const [headers, ...rows] = jsonData;
                 this.formattedData = rows.map(row => {
                     /* OLD MAPPING - COMMENTED OUT
                     let amountValue = row[2] ? row[2].toString().trim() : '';
                     if (!row[7] || isNaN(parseFloat(amountValue)) || row[7] === 'Total') {
                         return null; 
                     }
                     return {
                         Amount:amountValue,
                         Date: row[3] ? this.excelDateToJS(row[3]) : null,
                         Type: row[4] ? row[4].toString().trim() : '',
                         SubType: row[5] ? row[5].toString().trim() : '',
                         ReceiptRef: row[6] ? row[6].toString().trim() : '',
                         ProjectName: row[7] ? row[7].toString().trim() : '',
                         UnitNumber: row[8] ? row[8].toString().trim() : '',
                         Currency: 'AED'
                     };
                     */

                     // NEW MAPPING
                     let amountValue = row[4] ? row[4].toString().trim() : '';
                     
                     // Skip if Amount is empty, NaN, or if it's a Total row
                     if (!amountValue || isNaN(parseFloat(amountValue)) || row[0] === 'Total' || row[1] === 'Total') {
                         return null; 
                     }

                     return {
                         BuildingName: row[0] ? row[0].toString().trim() : '',
                         UnitNumber: row[1] ? row[1].toString().trim() : '',
                         SBNumber: row[2] ? row[2].toString().trim() : '',
                         PropertyType: row[3] ? row[3].toString().trim() : '',
                         Amount: amountValue,
                         Currency: row[5] ? row[5].toString().trim() : 'AED',
                         Date: row[6] ? this.excelDateToJS(row[6]) : null,
                         PaymentType: row[7] ? row[7].toString().trim() : '',
                         SubType: row[8] ? row[8].toString().trim() : '',
                         PaymentRef: row[9] ? row[9].toString().trim() : ''
                     };
                 }).filter(item => item !== null);

                this.validateDataOnLoad();
            };
            reader.readAsArrayBuffer(file);
        }
    }

    validateDataOnLoad() {
        insertTASRecords({ jsonString: JSON.stringify(this.formattedData), isValidateOnly: true })
            .then(result => {
                this.errorsInUpsert = result.failedRecords;
                this.isFailed = result.failedRecords.length > 0;
                this.isFileLoaded = true;
            })
            .catch(error => {
                this.showToast('Error', error.body.message, 'error');
            })
            .finally(() => { this.showSpinner = false; });
    }

    handleUpload() {
        this.showSpinner = true;
        insertTASRecords({ jsonString: JSON.stringify(this.formattedData), isValidateOnly: false })
            .then(result => {
                this.isSuccess = result.isSuccess;
                this.noOfSuccessRecords = result.noOfSuccessRecords;
                this.errorsInUpsert = result.failedRecords;
                this.isFailed = result.noOfFailedRecords > 0;
                
                if(this.isSuccess) {
                    this.showToast('Success', 'Data Uploaded successfully', 'success');
                    this.isFileLoaded = false;
                }
            })
            .catch(error => {
                this.showToast('Error', error.body.message, 'error');
            })
            .finally(() => { this.showSpinner = false; });
    }

    /*excelDateToJS(serial) {
        if(isNaN(serial)) return serial;
        const date = new Date(Math.round((serial - 25569) * 86400 * 1000));
        return date.toISOString().split('T')[0]; 
    } */
    excelDateToJS(dateVal) {
    if (!dateVal) return null;

    if (!isNaN(dateVal)) {
        const date = new Date(Math.round((dateVal - 25569) * 86400 * 1000));
        return date.toISOString().split('T')[0]; 
    }

    if (typeof dateVal === 'string') {
        const parts = dateVal.includes('-') ? dateVal.split('-') : dateVal.split('/');
        
        if (parts.length === 3) {
            const day = parts[0].padStart(2, '0');
            const month = parts[1].padStart(2, '0');
            const year = parts[2];
            
            return `${year}-${month}-${day}`;
        }
    }

    return dateVal; 
}

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}