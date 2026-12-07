import { LightningElement, track, api } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import PARSER from '@salesforce/resourceUrl/PapaParse';
import getFloorIds from '@salesforce/apex/InventoryUploadController.getFloorIds';
import getFieldName from '@salesforce/apex/InventoryUploadController.getFieldName';
import upsertInventories from '@salesforce/apex/InventoryUploadController.upsertInventories';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
export default class UploadUnitsToBuilding extends NavigationMixin(LightningElement) {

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


    downloadSampleFile() {
        // alert(window.location.origin);
        //  let url =      'https://data-site-5944--dardev.sandbox.lightning.force.com/resource/Inventory_Upload_Sample_Format';
        let url = window.location.origin + '/resource/Inventory_Upload_Sample_Format';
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
            this.fileName = event.target.files[0].name;
            this.loading = true;
            if (this.fileName.endsWith('.csv')) {
                console.log('csvvvvv');
                Papa.parse(file, {
                    quoteChar: '"',
                    header: 'true',
                    complete: (results) => {
                        this._rows = (results.data.filter(row => Object.values(row).some(cell => cell !== null && cell.trim() !== '')));

                        this.floorNames = this._rows.map((item) => {
                            return item.FloorName;
                        })
                        console.log('UPDATED RESULT DATA:: ', JSON.stringify(results.data));
                        try {
                            this.columnsFromFile = JSON.stringify((results.meta.fields));

                        } catch (err) { console.log(err.message) }
                        console.log(this.columnsFromFile);
                        var columnsFromFileArr = this.columnsFromFile.replaceAll('"', '').replaceAll('[', ' ').replaceAll(']', '').replace(' ', '');
                        console.log('UPDATED STRING:: ', columnsFromFileArr);
                        var columnsFromFileArray = columnsFromFileArr.split(',');
                        var rowsArray = JSON.stringify(results.data);
                        var fieldLabelsMap = {};
                        console.log('COLUMNS:: ', JSON.stringify(columnsFromFileArray));
                        getFieldName({ columns: JSON.stringify(columnsFromFileArray) }).then(result => {
                            console.log('FINAL:: ', result);
                            fieldLabelsMap = result;
                            for (let i = 0; i < (columnsFromFileArray.length); i++) {
                                if (result[columnsFromFileArray[i]] != undefined) {
                                    console.log('result[Inventory Unit Code]', result['Inventory Unit Code']);
                                    this.columnNamesFromFile.push(result[columnsFromFileArray[i]]);
                                }
                            }

                        }).then(() => {
                            this.hasFile = true;
                            console.log('ARRAY:: ', JSON.stringify(this.columnNamesFromFile));
                            for (let i = 0; i < columnsFromFileArray.length; i++) {
                                if (fieldLabelsMap[columnsFromFileArray[i]] != undefined) {
                                    rowsArray = rowsArray.replaceAll(columnsFromFileArray[i], fieldLabelsMap[columnsFromFileArray[i]]);
                                }

                            }

                            let jsonData = JSON.parse(rowsArray);
                            this.inventories = jsonData.map(row => {
                                Object.keys(row).forEach(key => {
                                    if (key.trim() === "") {
                                        delete row[key];
                                    }
                                });
                                return row;
                            })
                                .filter(row => {
                                    return Object.values(row).some(value => value.trim() !== "");
                                });
                            console.log('ROWS ARRAY:: ', this.inventories);

                        }).catch(error => {

                            console.log(error.message);
                        });

                        setTimeout(() => {
                            this.loading = false;
                            this.isFileLoaded = true;
                        }, 5000);

                    },
                    error: (error) => {
                        console.error(error);
                        this.loading = false;
                    }
                })
            }
            else {
                this.showErrorToast('Please Upload csv file (comma separated values) ', 'error', 'Error with File');
                this.loading = false;
            }
        }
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
            upsertInventories({ jsonData: jsonData, recordIds: this.recordId }).then(result => {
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

                    if (this.errorsInUpsert.length > 1) {
                        this.failedRecords = true;
                        this.countoffailedRecords = this.errorsInUpsert.length;
                        const evt = new ShowToastEvent({
                            title: 'Toast Warning',
                            message: this.errorsInUpsert.length + 'records insertion failed',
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