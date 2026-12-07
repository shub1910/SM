import { LightningElement, track, api } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import PARSER from '@salesforce/resourceUrl/PapaParse';
import upsertPDCs from '@salesforce/apex/BulkPDCsUploadController2.upsertPDCs';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import SHEETJS from '@salesforce/resourceUrl/SheetJS';
import { NavigationMixin } from 'lightning/navigation';
export default class BulkPDCsUpload extends NavigationMixin(LightningElement) {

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
    @track PDCs;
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
    @track showPDCUpload = false
    @track labelType = ''
    @track operationTypes = [{
        label: 'PDC Upload',
        value: 'Insert'
    },
    {
        label: 'PDC/Pricing Update',
        value: 'Update'
    }]
    handleOperation(event) {
        this.operationType = event.target.value;
        this.labelType = event.target.value == 'Update' ? 'PDC/Pricing Update' : 'PDC Upload';
        this.showPDCUpload = true;
        this.isInsert = event.target.value == 'Insert' ? true : false;
    }


    downloadSampleFile(event) {
        // alert(window.location.origin);
        //  let url =      'https://data-site-5944--dardev.sandbox.lightning.force.com/resource/PDC_Upload_Sample_Format';
        // const fileName = ;
        let url = window.location.origin + '/resource/Bulk_PDCs_Upload_Sample';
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
        this.PDCs = null;
        this.isFileLoaded = false;
        this.isFailed = false;
        this.hasFile = false;
        this.template.querySelector('.createButton').disabled = false;
        this.failedRecords = false;
        this.errorsInUpsert = [];
        this.isSuccess = false;
        this.noOfSuccessRecords = null;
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
                    this.showErrorToast('Please upload a valid CSV file', 'error', 'Error with File');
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

                // Convert Excel serial number to date for any 'date' column
                if (col.toLowerCase().includes('date') && !isNaN(cellValue) && cellValue > 30000 && cellValue < 50000) {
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
        try {
            // Step 1: Filter out completely empty rows
            this._rows = data.filter(row => 
                Object.values(row).some(cell => (cell !== null && cell !== undefined && String(cell).trim() !== ''))
            );

            // Step 2: Extract floor names (if needed)
            this.floorNames = this._rows.map(item => item.FloorName);

            console.log('UPDATED RESULT DATA:: ', JSON.stringify(this._rows));
            console.log('JSON.stringify(columns):: ', JSON.stringify(columns));
            this.columnsFromFile = JSON.stringify(columns);

            // Step 3: Clean each row by removing keys with blank/empty/null values
            this.PDCs = this._rows.map(row => {
                const cleanedRow = {};
                Object.entries(row).forEach(([key, value]) => {
                    const cleanedValue = value !== undefined && value !== null ? String(value).trim() : '';

                    if (cleanedValue !== '') {
                        const cleanedKey = key
                            .split(' ')              // Split by spaces
                            .map((word, index) => 
                                index === 0 
                                    ? word.charAt(0).toUpperCase() + word.slice(1) 
                                    : word.charAt(0).toUpperCase() + word.slice(1).toLowerCase()
                            )
                            .join('');               // Join into PascalCase

                        cleanedRow[cleanedKey] = cleanedValue;
                    }
                });
                return cleanedRow;
            }).filter(row => Object.keys(row).length > 0); // Optional: remove completely empty cleaned rows

            console.log('FINAL CLEANED DATA:: ', JSON.stringify(this.PDCs));

            let isValid = true;
            let error = '';
            // iterate this.PDCs
            (this.PDCs || []).forEach((item, index) => {
                if(item.ThirdPartyCheque?.toLowerCase() == 'yes' && (!item.ThirdPartyCustomerName || item.ThirdPartyCustomerName == '')) {
                    error = 'Third Party Customer Name is required if Third Party Cheque is YES';
                    isValid = false;
                }

                const regex = /^\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$/;
                if(!regex.test(item.MaturityDate)) {
                    error = 'Maturity Date format should be in YYYY-MM-DD';
                    isValid = false;
                }
            });
            
            if(!isValid) {
                const evt = new ShowToastEvent({
                    title: 'Error',
                    message: error,
                    variant: 'error',
                    mode: 'dismissable'
                });
                this.dispatchEvent(evt);
            } else {
                // Final setup
                this.hasFile = true;
                this.isFileLoaded = true;
            }
            this.loading = false;
            
        } catch (error) {
            this.loading = false;
            console.error('Error in processFileData:', error);

            const evt = new ShowToastEvent({
                title: 'Error',
                message: 'There was an error while processing the file: ' + error.message,
                variant: 'error',
                mode: 'dismissable'
            });
            this.dispatchEvent(evt);
        }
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
    @track isSuccess = false;
    @track noOfSuccessRecords = null;
    createUnits2() {
        this.loading = true;
        if (this.hasFile) {
            console.log('PDCs:: ', JSON.stringify(this.PDCs));
            var jsonData = '{"PDCs":' + JSON.stringify(this.PDCs) + '}';
            console.log('DATA PASSED:: ' + jsonData);

            upsertPDCs({ jsonData: jsonData, operation: this.operationType })
            .then(result => {
                    this.loading = false;
                    console.log('Apex Result:', JSON.stringify(result));
                    this.isSuccess = result?.isSuccess ? result.isSuccess : false;
                    if (result.noOfSuccessRecords > 0 || result.isSuccess == true) {
                        this.noOfSuccessRecords = result.noOfSuccessRecords;
                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: 'Success',
                                message: `${result.noOfSuccessRecords} PDC(s) Uploaded Successfully.`,
                                variant: 'success',
                                mode: 'dismissable'
                            })
                        );
                    }
                    this.errorsInUpsert = result.failedRecords?.map((err, outerIndex) => {
                        return {
                            unitCode: err.unitCode,
                            errorMessage: err.errorMessage,
                            errorFields: (err.errorFields || []).map((field, innerIndex) => {
                                return {
                                    fieldName: field,
                                    key: `field-${outerIndex}-${innerIndex}`
                                };
                            })
                        };
                    }) || [];
                    this.countoffailedRecords = result.noOfFailedRecords;
                    this.isFailed = this.errorsInUpsert.length > 0;

                    

                    if (this.isFailed) {
                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: 'Some records failed',
                                message: `${this.countoffailedRecords} record(s) failed. Please check below.`,
                                variant: 'warning',
                                mode: 'dismissable'
                            })
                        );
                    }
                })
                // .then(result => {
                //     this.loading = false;
                //     console.log('result==> ',JSON.stringify(result));

                //     const evt = new ShowToastEvent({
                //         title: 'Success',
                //         message: 'PDCs Uploaded Successfully.',
                //         variant: 'success',
                //         mode: 'dismissable'
                //     });
                //     this.dispatchEvent(evt);

                //     // this[NavigationMixin.Navigate]({
                //     //     type: 'standard__recordPage',
                //     //     attributes: {
                //     //         recordId: this.recordId,
                //     //         objectApiName: 'Building__c',
                //     //         actionName: 'view'
                //     //     }
                //     // });
                // })
                .catch(error => {
                    this.loading = false;
                    console.error('Error caught from Apex:', error);

                    let errorMessage = 'Unknown error occurred while processing.';
                    // Safely extract error message
                    if (error && error.body) {
                        if (Array.isArray(error.body)) {
                            errorMessage = error.body.map(e => e.message).join(', ');
                        } else if (error.body.message) {
                            errorMessage = error.body.message;
                        }
                    } else if (error && error.message) {
                        errorMessage = error.message;
                    }

                    const evt = new ShowToastEvent({
                        title: 'Error',
                        message: errorMessage.includes('Apex CPU time limit exceeded') ?
                            'Error: CPU Time Limit Exceeded — Try uploading fewer records.(ex:150/200)' :
                            errorMessage,
                        variant: 'error',
                        mode: 'dismissable'
                    });
                    this.dispatchEvent(evt);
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