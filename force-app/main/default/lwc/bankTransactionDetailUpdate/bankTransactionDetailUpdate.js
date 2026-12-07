import { LightningElement, track, api, wire } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import PARSER from '@salesforce/resourceUrl/PapaParse';
import getFieldName from '@salesforce/apex/BankTransactionDetailUpdateController.getFieldName';
import upsertBankTransactions from '@salesforce/apex/BankTransactionDetailUpdateController.upsertBankTransactions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import SHEETJS from '@salesforce/resourceUrl/SheetJS';
import { NavigationMixin } from 'lightning/navigation';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import BANK_TRANSACTION_OBJECT from '@salesforce/schema/Bank_Transaction__c';
import TRANSACTION_TYPE_FIELD from '@salesforce/schema/Bank_Transaction__c.Transaction_Type__c';

const CSV_FIELD_ALIASES = {
    thirdpartycheque: 'thirdPartyCheque',
    thirdpartycustomername: 'thirdPartyCustomerName',
    payagainst: 'payAgainst'
};

export default class BankTransactionDetailUpdate extends NavigationMixin(LightningElement) {

    parserInitialized = false;
    @track countoffailedRecords = '';
    @track countofSuccessRecords = '';
    @track failedRecords = false;
    loading = false;
    @track _results;
    @track _rows;
    @track floorNames;
    @api recordId;
    @track floorIdObject;
    @track columnsFromFile;
    @track bankTransaction;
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
    @track operationType = '';
    @track showInventoryUpload = false;
    @track labelType = '';
    @track mapRmErrData = [];
    @track selectedType = '';
    @track typeOptions = [];

    @wire(getObjectInfo, { objectApiName: BANK_TRANSACTION_OBJECT })
    objectInfo;

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: TRANSACTION_TYPE_FIELD })
    wiredPicklistValues({ data, error }) {
        if (data) {
            this.typeOptions = data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        } else if (error) {
            console.error('Error fetching picklist values:', error);
        }
    }

    get showBankTransactionButtons() {
        return this.selectedType !== null && this.selectedType !== '';
    }

    handleTypeChange(event) {
        this.selectedType = event.detail.value;
    }

    downloadSampleFile(event) {
        let url = window.location.origin + '/resource/Bank_Transaction_Upload_Sample_Format';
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
        this.bankTransaction = null;
        this.isFileLoaded = false;
        this.isFailed = false;
        this.hasFile = false;
        this.template.querySelector('.createButton') && (this.template.querySelector('.createButton').disabled = false);
        this.failedRecords = false;
        this.errorsInUpsert = [];
        this.mapRmErrData = [];
        this.selectedType = '';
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

    @track fileData = [];
    handleInputChange(event) {
        if (event.target.files.length > 0) {
            this.fileData = event.target.files[0];
            const file = event.target.files[0];
            this.fileName = file.name;
            this.loading = true;

            loadScript(this, SHEETJS).then(() => {
                if (this.fileName.endsWith('.csv')) {
                    this.handleCSVFile(file);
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

    processFileData(data, columns) {
        this._rows = data.filter(row => Object.values(row).some(cell => cell !== null && cell.trim() !== ''));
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

                this.bankTransaction = this._rows.map(row => {
                    let cleanedRow = {};
                    Object.keys(row).forEach(key => {
                        const cleanedKey = this.getWrapperFieldName(key);
                        cleanedRow[cleanedKey] = row[key];
                    });
                    return cleanedRow;
                }).filter(row => Object.values(row).some(value => value.trim() !== ''));

                console.log('FINAL CLEANED DATA:: ', JSON.stringify(this.bankTransaction));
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

    excelSerialToDate(serial) {
        const excelEpoch = new Date(1899, 11, 30);
        const date = new Date(excelEpoch.getTime() + serial * 86400000);
        return date.toISOString().split('T')[0];
    }

    toLowerCaseString(str) {
        return str
            .replace(/[^a-zA-Z0-9]/g, ' ')
            .replace(/\s+/g, ' ')
            .replace(/\s/g, '')
            .trim()
            .toLowerCase();
    }

    getWrapperFieldName(csvHeader) {
        const normalizedHeader = this.toLowerCaseString(csvHeader);
        return CSV_FIELD_ALIASES[normalizedHeader] || normalizedHeader;
    }

    get rows() {
        if (this._rows) {
            return this._rows.map((row, index) => {
                row.key = index;
                if (this.results[index]) {
                    row.result = this.results[index].id || this.results[index].error;
                }
                return row;
            });
        }
        return [];
    }

    createBankTransactions() {
        this.loading = true;
        if (this.hasFile) {
            console.log('bankTransactions:: ', JSON.stringify(this.bankTransaction));
            var jsonData = '{"bankTransactions":' + JSON.stringify(this.bankTransaction) + '}';
            console.log('DATA PASSED:: ' + jsonData);

            // Calls BankTransactionDetailUpdateController.upsertBankTransactions
            upsertBankTransactions({ jsonData: jsonData, transactionType: this.selectedType })
                .then(result => {
                    console.log(JSON.stringify(result));
                    if (result.isSuccess == true) {
                        const evt = new ShowToastEvent({
                            title: 'Success',
                            message: 'Bank Transactions uploaded successfully.',
                            variant: 'success',
                            mode: 'dismissable'
                        });
                        this.dispatchEvent(evt);

                        this.countoffailedRecords = result.noOfFailedRecords;
                        this.countofSuccessRecords = result.noOfSuccessfulRecords;

                        if (result.failedRecords && result.failedRecords.length > 0) {
                            this.havingErrors = true;
                            this.failedRecords = true;
                            this.countoffailedRecords = result.noOfFailedRecords;
                            for (let i = 0; i < result.failedRecords.length; i++) {
                                this.errorsInUpsert.push({
                                    STATEMENT_LINE_ID: result.failedRecords[i].STATEMENT_LINE_ID,
                                    PaymentReference: result.failedRecords[i].PaymentReference,
                                    unitCode: result.failedRecords[i].unitCode,
                                    fields: result.failedRecords[i].errorFields,
                                    errorMessage: result.failedRecords[i].errorMessage
                                });
                            }
                        }

                        if (result.noOfFailedRecords == 0 && result.noOfSuccessfulRecords == 0) {
                            this.showErrorToast('There is some error with file/data, please provide valid data and try again', 'error', 'Error With File/Data');
                            this.loading = false;
                        }
                    } else {
                        if (result.apexError != null || '' || undefined) {
                            console.log('error is', JSON.stringify(result));
                            this.showErrorToast(result.apexError, 'error', 'Error with data');
                            return;
                        }
                        this.havingErrors = true;
                        if (result.failedRecords) {
                            for (let i = 0; i < result.failedRecords.length; i++) {
                                this.errorsInUpsert.push({
                                    STATEMENT_LINE_ID: result.failedRecords[i].STATEMENT_LINE_ID,
                                    PaymentReference: result.failedRecords[i].PaymentReference,
                                    unitCode: result.failedRecords[i].unitCode,
                                    fields: result.failedRecords[i].errorFields,
                                    errorMessage: result.failedRecords[i].errorMessage
                                });
                            }
                        }

                        if (this.errorsInUpsert.length > 1) {
                            this.failedRecords = true;
                            this.countoffailedRecords = result.noOfFailedRecords;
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
                        this.isFailed = true;
                    }
                })
                .then(() => this.loading = false)
                .catch(error => {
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