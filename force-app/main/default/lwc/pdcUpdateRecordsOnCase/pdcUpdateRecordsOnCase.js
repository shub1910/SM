import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import JSON_FIELD from '@salesforce/schema/Case.JSON_Data__c';

const FIELDS = [JSON_FIELD];

export default class PDCUpdateRecords extends LightningElement {
    @api recordId;
    @api columnsToDisplay = ['Name', 'Status', 'Hold_till_date', 'Inventory_cheque_status__c', 'Cheque_Amount__c', 'Cheque_Date__c', 'Cheque_Account__c', 'Cheque_replacement_copyName', 'Comments'];

    @track data = [];
    @track columns = [];
    originalColumns = [];
    totalChequeAmount = 0;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredCase({ data, error }) {
        if (data) {
            try {
                const parsed = JSON.parse(data.fields.JSON_Data__c.value);
                this.initializeTable(parsed);
            } catch {
                this.resetTable();
            }
        } else {
            this.resetTable();
        }
    }

    initializeTable(parsedJson) {
        if (Array.isArray(parsedJson) && parsedJson.length) {
            this.data = parsedJson.map(row => ({ ...row, Name_URL: `/${row.Id}` }));
            this.originalColumns = this.createColumns(parsedJson[0]);
            this.applyColumnFilter();
            this.calculateTotal();
        } else {
            this.resetTable();
        }
    }

    resetTable() {
        this.data = [];
        this.columns = [];
        this.totalChequeAmount = 0;
    }

    createColumns(sampleRow) {
        return Object.keys(sampleRow).map(key => {
            if (key === 'Name') {
                return {
                    label: 'Name',
                    fieldName: 'Name_URL',
                    type: 'url',
                    typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' },
                    sortable: false,
                    hideDefaultActions: true
                };
            }
            const type = typeof sampleRow[key] === 'number' ? 'currency' : 'text';
            return {
                label: this.formatLabel(key),
                fieldName: key,
                type,
                sortable: false,
                hideDefaultActions: true
            };
        });
    }

    formatLabel(key) {
        return key.replace(/__c$/, '').replace(/_/g, ' ').replace(/\b\w/g, c => c.toUpperCase());
    }

    applyColumnFilter() {
        //console.log('this.columnsToDisplay = ' + JSON.stringify(this.columnsToDisplay));
        //console.log('this.originalColumns = ' + JSON.stringify(this.originalColumns));

        if (this.columnsToDisplay.length) {
            const allowed = new Set(this.columnsToDisplay);
            this.columns = this.originalColumns.filter(col =>
                col.fieldName === 'Name_URL'
                    ? allowed.has('Name')
                    : allowed.has(col.fieldName)
            );

            // Venkatesh
            (this.columns || []).forEach((item, index) => {
                
                if(item.label == 'Inventory Cheque Status')
                item.label = 'Current Status';
                if(item.label == 'Status')
                item.label = 'Requested Status';
                if(item.label == 'Cheque Replacement CopyName')
                item.label = 'Replacement Cheque';
            });
        } else {
            this.columns = [...this.originalColumns];
        }
    }

    calculateTotal() {
        this.totalChequeAmount = this.data.reduce((sum, row) =>
            sum + (typeof row.Cheque_Amount__c === 'number' ? row.Cheque_Amount__c : 0), 0
        );
    }

    @api
    refreshColumns(newCols) {
        this.columnsToDisplay = Array.isArray(newCols) ? newCols : [];
        this.applyColumnFilter();
    }

    get recordCount() {
        return this.data.length;
    }
}