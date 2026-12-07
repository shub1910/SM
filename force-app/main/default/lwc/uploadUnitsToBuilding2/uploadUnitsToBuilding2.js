import { LightningElement, track, api } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import PARSER from '@salesforce/resourceUrl/PapaParse';
import getFloorIds from '@salesforce/apex/InventoryUploadController2.getFloorIds';
import getFieldName from '@salesforce/apex/InventoryUploadController2.getFieldName';
import upsertInventories from '@salesforce/apex/InventoryUploadController2.upsertInventories';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import SHEETJS from '@salesforce/resourceUrl/SheetJS';
import { NavigationMixin } from 'lightning/navigation';
export default class UploadUnitsToBuilding2 extends NavigationMixin(LightningElement) {

    //@api recordId;

    parserInitialized = false;
    @track countoffailedRecords = '';
    @track failedRecords = false;
    loading = false;
    @track _results;
    @track _rows;
    @track floorNames;
    @api recordId;
    @track floorIdObject;
    @track columnsFromFile;
    @track inventories;
    @track errorsInUpsert = [];
    @track isFileLoaded = false;
    @track hasFile = false;
    @track havingErrors;
    @track fileName = '';
    @track test = false;
    columnNamesFromFile = [];
    @track successreccount;
    @track isFailed = false;
    @track isInsert = true;
    @track operationType = ''
    @track showInventoryUpload = false
    @track labelType = ''
    @track operationTypes = [{
        label: 'Inventory Upload',
        value: 'Insert'
    },
    {
        label: 'Inventory/Pricing Update',
        value: 'Update'
    }]
    handleOperation(event) {
        this.operationType = event.target.value;
        this.labelType = event.target.value == 'Update' ? 'Inventory/Pricing Update' : 'Inventory Upload';
        this.showInventoryUpload = true;
        this.isInsert = event.target.value == 'Insert' ? true : false;
    }


    downloadSampleFile(event) {
        // alert(window.location.origin);
        //  let url =      'https://data-site-5944--dardev.sandbox.lightning.force.com/resource/Inventory_Upload_Sample_Format';
        // const fileName = ;
        let url = window.location.origin + '/resource/Inventory_Upload_Sample';
        this[NavigationMixin.Navigate]({
            "type": "standard__webPage",
            "attributes": {
                "url": url
            }
        });

    }
    get columns() {
        const columns = [
            { label: 'FloorName', fieldName: 'FloorName' },
            { label: 'UnitName', fieldName: 'UnitName' },
            { label: 'UnitCode', fieldName: 'UnitCode' },
            { label: 'Area', fieldName: 'Area' }
        ];
        if (this.results.length) {
            columns.push({ label: 'Result', fieldName: 'result' });
        }
        return columns;
    }

    get results() {
        if (this._results) {
            return this._results.map(r => {
                const result = {};
                result.success = r.status === 'fulfilled';
                result.id = result.success ? r.value.id : undefined;
                result.error = !result.success ? r.reason.body.message : undefined;
                return result;
            });
        }
        return [];
    }

    cancel() {
        this._rows = undefined;
        this._results = undefined;
        this.inventories = null;
        this.isFileLoaded = false;
        this.isFailed = false;
        this.hasFile = false;
        this.template.querySelector('.createButton').disabled = false;
        this.failedRecords = false;
        this.errorsInUpsert = [];
        //  this.dispatchEvent(new CloseActionScreenEvent());
    }

    renderedCallback() {
        if (!this.parserInitialized) {
            loadScript(this, PARSER)
                .then(() => {
                    this.parserInitialized = true;
                })
                .catch(error => console.error(error));
        }
    }

    @track fileData = []
    handleInputChange(event) {
        if (event.target.files.length > 0) {
            this.fileData = event.target.files[0];
            const file = event.target.files[0];
            this.fileName = file.name;
            this.loading = true;
    
            // Dynamically load the SheetJS library
            loadScript(this, SHEETJS).then(() => {
                if (this.fileName.endsWith('.csv')) {
                    this.handleCSVFile(file);
                } else if (this.fileName.endsWith('.xls') || this.fileName.endsWith('.xlsx')) {
                    this.handleExcelFile(file);
                } else {
                    this.showErrorToast('Please upload a valid CSV or Excel file', 'error', 'Error with File');
                    this.loading = false;
                }
            }).catch(error => {
                console.error('Error loading SheetJS library:', error);
                this.loading = false;
            });
        }
    }
    
    handleCSVFile(file) {
        Papa.parse(file, {
            quoteChar: '"',
            header: 'true',
            complete: (results) => {
                this.processFileData(results.data, results.meta.fields);
            },
            error: (error) => {
                console.error(error);
                this.loading = false;
            }
        });
    }
    
    handleExcelFile(file) {
        const reader = new FileReader();
        reader.onload = (e) => {
            const data = new Uint8Array(e.target.result);
            const workbook = XLSX.read(data, { type: 'array' });
    
            // Read the first worksheet
            const worksheet = workbook.Sheets[workbook.SheetNames[0]];
            const jsonData = XLSX.utils.sheet_to_json(worksheet, { header: 1 });
    
            // Extract column names and rows
            const [columns, ...rows] = jsonData;
    
            const formattedData = rows.map(row => {
                let obj = {};
                columns.forEach((col, index) => {
                    let cellValue = row[index];
    
                    // Apply date conversion only for Start Date and End Date columns
                    if ((col.toLowerCase().includes('start date') || col.toLowerCase().includes('end date')) && !isNaN(cellValue) && cellValue > 30000 && cellValue < 50000){
                        cellValue = this.excelSerialToDate(cellValue);
                    }
    
                    obj[col] = cellValue;
                });
                return obj;
            });
    
            this.processFileData(formattedData, columns);
        };
    
        reader.onerror = (error) => {
            console.error('Error reading Excel file:', error);
            this.loading = false;
        };
    
        reader.readAsArrayBuffer(file);
    }
    
    processFileData(data, columns) {
        // Remove empty rows
        this._rows = data.filter(row => Object.values(row).some(cell => cell !== null && cell.trim() !== ''));
    
        // Extract column names
        this.floorNames = this._rows.map(item => item.FloorName);
    
        console.log('UPDATED RESULT DATA:: ', JSON.stringify(this._rows));
        this.columnsFromFile = JSON.stringify(columns);
    
        getFieldName({ columns: JSON.stringify(columns) })
            .then(result => {
                this.columnNamesFromFile = [];
                columns.forEach(col => {
                    if (result[col]) {
                        this.columnNamesFromFile.push(result[col]);
                    }
                });
    
                // Format and clean the data
                this.inventories = this._rows.map(row => {
                    let cleanedRow = {};
                    Object.keys(row).forEach(key => {
                        const cleanedKey = this.toCamelCase(key);
                        cleanedRow[cleanedKey] = row[key];
                    });
                    return cleanedRow;
                }).filter(row => Object.values(row).some(value => value.trim() !== ''));
    
                console.log('FINAL CLEANED DATA:: ', JSON.stringify(this.inventories));
                this.hasFile = true;
            })
            .catch(error => {
                console.error(error.message);
            })
            .finally(() => {
                this.loading = false;
                this.isFileLoaded = true;
            });
    }
    
    // Helper function to convert Excel serial dates to readable dates
    excelSerialToDate(serial) {
        const excelEpoch = new Date(1899, 11, 30); // Excel epoch starts at Dec 30, 1899
        const date = new Date(excelEpoch.getTime() + serial * 86400000); // 86400000 = milliseconds in a day
        return date.toISOString().split('T')[0]; // Returns "YYYY-MM-DD"
    }
    toCamelCase(str) {
        return str
            .replace(/[^a-zA-Z0-9]/g, ' ')  // Replace special characters with space
            .replace(/\s(.)/g, (match) => match.toUpperCase()) // Capitalize letters after spaces
            .replace(/\s/g, '') // Remove remaining spaces
            .replace(/^(.)/, (match) => match.toLowerCase()); // Ensure the first letter is lowercase
    }
    get rows() {
        if (this._rows) {
            return this._rows.map((row, index) => {
                row.key = index;
                if (this.results[index]) {
                    row.result = this.results[index].id || this.results[index].error;
                }
                return row;
            })
        }
        return [];
    }
    createUnits2() {
        this.loading = true;
        if (this.hasFile) {
            console.log('INVENTORIES:: ', JSON.stringify(this.inventories));
            var jsonData = '{"inventories":' + JSON.stringify(this.inventories) + '}';
            console.log('DATA PASSED:: ' + jsonData);
            upsertInventories({ jsonData: jsonData, recordIds: this.recordId, operation : this.operationType }).then(result => {
                console.log(JSON.stringify(result));
                //   this.successreccount = result.noOfSuccessfulRecords;
                if (result.isSuccess == true) {
                    const evt = new ShowToastEvent({
                        title: 'Success',
                        message: 'Inventories uploaded successfully.',
                        variant: 'success',
                        mode: 'dismissable'
                    });
                    this.dispatchEvent(evt);

                    if (result.failedRecords.length > 0) {
                        this.havingErrors = true;
                        this.failedRecords = true;
                        this.countoffailedRecords = result.failedRecords.length;

                        for (let i = 0; i < result.failedRecords.length; i++) {
                            console.log('if ');
                            this.errorsInUpsert.push({
                                unitCode: result.failedRecords[i].unitCode,
                                fields: result.failedRecords[i].errorFields,
                                errorMessage: result.failedRecords[i].errorMessage
                            });
                        }
                    } else if (result.noOfFailedRecords == 0 && result.noOfSuccessfulRecords == 0) {
                        this.showErrorToast('There is some error with file/data, please provide valid data and try again', 'error', 'Error With File/Data');
                        this.loading = false;
                    } else {
                        console.log('elseeeeeeeeee');

                        this[NavigationMixin.Navigate]({
                            type: 'standard__recordPage',
                            attributes: {
                                recordId: this.recordId,
                                objectApiName: 'Building__c',
                                actionName: 'view'
                            }

                        });
                    }
                }
                else {
                    if (result.apexError != null || '' || undefined) {
                        console.log('error iss', +JSON.stringify(result.failedRecords));
                        this.showErrorToast(result.apexError, 'error', 'Error with data');
                        //   this.dispatchEvent(new CloseActionScreenEvent());
                        return;
                    }
                    this.havingErrors = true;
                    for (let i = 0; i < result.failedRecords.length; i++) {
                        this.errorsInUpsert.push({
                            unitCode: result.failedRecords[i].unitCode,
                            fields: result.failedRecords[i].errorFields,
                            errorMessage: result.failedRecords[i].errorMessage
                        });
                    }

                    if (this.errorsInUpsert.length > 0) { //The error table is not shown when there are failed records
                        this.failedRecords = true;
                        this.countoffailedRecords = this.errorsInUpsert.length;
                        const evt = new ShowToastEvent({
                            title: 'Toast Warning',
                            message: this.errorsInUpsert.length + ' records insertion failed',
                            variant: 'warning',
                            mode: 'dismissable'
                        });
                        this.dispatchEvent(evt);
                    }
                    if (result.noOfFailedRecords == 0 && result.noOfSuccessfulRecords == 0) {
                        this.showErrorToast('There is some error with file/data, please provide valid data and try again', 'error', 'Error With File/Data');
                        this.loading = false;
                    }
                    console.log('The sixe of failed records are ' + this.errorsInUpsert.length);
                    console.log('testing jscript ' + JSON.stringify(this.errorsInUpsert));
                    this.isFailed = true
                }
            }).then(() => this.loading = false).catch(error => {
                console.log(error.message);

            });
            this.template.querySelector('.createButton').disabled = 'true';
        } else {
            const evt = new ShowToastEvent({
                title: 'Error',
                message: 'Please Upload a file to proceed further',
                variant: 'error',
                mode: 'dismissable'
            });
            this.dispatchEvent(evt);
            this.loading = false;
        }
    }

    generateErrorsTable(data) {
        let table = '<p>There is error with below records<p></n><table>';
        table += '<tr><th>Unit Code</th><th>Fields</th></tr>';
        data.forEach(item => {
            table += `<tr><td>${item.unitCode}</td><td>${item.fields}</td></tr>`;
        });
        table += '</table>';
        return table;
    }

    showErrorToast(errorMessage, variant, title) {
        const event = new ShowToastEvent({
            title: title,
            message: errorMessage,
            variant: variant,
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }

}