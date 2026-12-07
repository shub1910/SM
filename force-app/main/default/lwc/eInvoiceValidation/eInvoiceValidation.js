import { LightningElement } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getEligibleInvoices from '@salesforce/apex/EInvoiceValidationController.getEligibleInvoices';
import getEligibleCreditMemos from '@salesforce/apex/EInvoiceValidationController.getEligibleCreditMemos';
import getPendingCount from '@salesforce/apex/EInvoiceValidationController.getPendingCount';
import getAllSelectableRecordIds from '@salesforce/apex/EInvoiceValidationController.getAllSelectableRecordIds';
import queueValidation from '@salesforce/apex/EInvoiceValidationController.queueValidation';

const INVOICE_COLUMNS = [
    { label: 'Invoice', fieldName: 'invoiceUrl', type: 'url', typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' } },
    { label: 'Document Identifier', fieldName: 'Document_Identifier__c' },
    { label: 'Operating Unit', fieldName: 'Operating_Unit_Name__c' },
    { label: 'Project', fieldName: 'Project_Name__c' },
    { label: 'Category', fieldName: 'Invoice_Category__c' },
    { label: 'Invoice Item Type', fieldName: 'Invoice_Item_type__c' },
    { label: 'Description', fieldName: 'Invoice_Description__c', wrapText: true },
    { label: 'Due Date', fieldName: 'Invoice_Due_Date__c', type: 'date-local' },
    { label: 'Due Amount', fieldName: 'Due_Amount__c', type: 'number', cellAttributes: { alignment: 'left' } },
    { label: 'VAT Amount', fieldName: 'VAT_Amount__c', type: 'number', cellAttributes: { alignment: 'left' } },
    { label: 'Due Amount Including VAT', fieldName: 'Due_Amount_Inclusive_VAT__c', type: 'number', cellAttributes: { alignment: 'left' } },
    { label: 'Balance To Pay', fieldName: 'BalanceToPay__c', type: 'number', cellAttributes: { alignment: 'left' } }
];

const CREDIT_MEMO_COLUMNS = [
    { label: 'Credit Memo', fieldName: 'recordUrl', type: 'url', typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' } },
    { label: 'Invoice', fieldName: 'invoiceUrl', type: 'url', typeAttributes: { label: { fieldName: 'invoiceName' }, target: '_blank' } },
    { label: 'Document Identifier', fieldName: 'Document_Identifier__c' },
    { label: 'Operating Unit', fieldName: 'Operating_Unit_Name__c' },
    { label: 'Project', fieldName: 'Project_Name__c' },
    { label: 'Credit Memo Date', fieldName: 'Credit_Memo_Date__c', type: 'date-local' },
    { label: 'Credit Memo Type', fieldName: 'Credit_Memo_Type__c' },
    { label: 'Credit Memo Amount (Project Currency)', fieldName: 'Credit_Memo_Amount_Project_Currency__c', type: 'number', cellAttributes: { alignment: 'left' } },
    { label: 'Credit Amount', fieldName: 'Credit_Amount_Number__c', type: 'number', cellAttributes: { alignment: 'left' } },
    { label: 'VAT Amount', fieldName: 'VAT_Amount__c', type: 'number', cellAttributes: { alignment: 'left' } },
    { label: 'Credit Amount Including VAT', fieldName: 'Credit_Amount_inclusive_vat__c', type: 'number', cellAttributes: { alignment: 'left' } },
    { label: 'Status', fieldName: 'Status__c' }
];

export default class EInvoiceValidation extends LightningElement {
    selectedType = 'Invoice';
    typeOptions = [
        { label: 'Invoice', value: 'Invoice' },
        { label: 'Credit Memo', value: 'Credit Memo' }
    ];
    records = [];
    selectedRecordIds = [];
    isLoading = false;
    isProcessing = false;
    currentOffset = 0;
    pageSize = 50;
    totalCount = 0;
    hasMoreRecords = true;
    loadingLimitReached = false;

    get isBusy() {
        return this.isLoading || this.isProcessing;
    }

    get selectedRowIds() {
        const selected = new Set(this.selectedRecordIds);
        return this.records.filter(record => selected.has(record.Id)).map(record => record.Id);
    }

    get disabledRowIds() {
        if (this.isBusy) {
            return this.records.map(record => record.Id);
        } else {
            return [];
        }
    }

    connectedCallback() {
        this.loadRecords();
    }

    get isCreditMemo() {
        return this.selectedType === 'Credit Memo';
    }

    get columns() {
        if (this.isCreditMemo) {
            return CREDIT_MEMO_COLUMNS;
        } else {
            return INVOICE_COLUMNS;
        }
    }

    get hasRecords() {
        return this.records.length > 0;
    }

    get emptyMessage() {
        if (this.isCreditMemo) {
            return 'No credit memos are pending validation.';
        } else {
            return 'No invoices are pending validation.';
        }
    }

    get selectedCount() {
        return this.selectedRecordIds.length;
    }

    get isValidateDisabled() {
        return this.isBusy || this.selectedCount === 0;
    }

    async loadRecords() {
        this.isLoading = true;
        this.selectedRecordIds = [];
        this.records = [];
        this.currentOffset = 0;
        this.totalCount = 0;
        this.hasMoreRecords = true;
        this.loadingLimitReached = false;
        const tableContainer = this.template.querySelector('.table-container');
        if (tableContainer) {
            tableContainer.scrollTop = 0;
        }
        try {
            this.totalCount = await getPendingCount({ documentType: this.selectedType });
        } catch (error) {
            this.hasMoreRecords = false;
            this.showToast('Error', this.getErrorMessage(error), 'error');
            this.isLoading = false;
            return;
        }
        this.isLoading = false;
        return this.loadMoreRecords();
    }

    async loadMoreRecords() {
        if (this.isLoading || !this.hasMoreRecords) {
            return;
        }
        this.isLoading = true;
        let fetchRecords;
        if (this.isCreditMemo) {
            fetchRecords = getEligibleCreditMemos;
        } else {
            fetchRecords = getEligibleInvoices;
        }
        try {
            const data = await fetchRecords({ rowOffset: this.currentOffset, pageSize: this.pageSize });
            const existing = new Set(this.records.map(record => record.Id));
            this.records = [...this.records, ...data.filter(record => !existing.has(record.Id)).map(record => {
                let invoiceUrl;
                if (this.isCreditMemo) {
                    if (record.Invoice__c) {
                        invoiceUrl = '/' + record.Invoice__c;
                    } else {
                        invoiceUrl = null;
                    }
                } else {
                    invoiceUrl = '/' + record.Id;
                }
                let invoiceName;
                if (record.Invoice__r) {
                    invoiceName = record.Invoice__r.Name;
                } else {
                    invoiceName = '';
                }
                return {
                    ...record,
                    recordUrl: '/' + record.Id,
                    invoiceUrl: invoiceUrl,
                    invoiceName: invoiceName
                };
            })];
            this.currentOffset += data.length;
            this.hasMoreRecords = data.length === this.pageSize && this.records.length < this.totalCount;
            this.loadingLimitReached = this.hasMoreRecords && this.currentOffset > 2000;
            if (this.loadingLimitReached) {
                this.hasMoreRecords = false;
            }
        } catch (error) {
            this.hasMoreRecords = false;
            this.showToast('Error', this.getErrorMessage(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handleLoadMore() {
        if (!this.isBusy) {
            return this.loadMoreRecords();
        }
    }

    handleTypeChange(event) {
        if (this.isBusy) {
            return;
        }
        this.selectedType = event.detail.value;
        return this.loadRecords();
    }

    handleRowSelection(event) {
        if (this.isBusy) {
            return;
        }
        const action = event.detail.config && event.detail.config.action;
        if (action === 'selectAllRows') {
            return this.selectAllRecords();
        }
        if (action === 'deselectAllRows') {
            this.selectedRecordIds = [];
            return;
        }
        const selected = new Set(this.selectedRecordIds);
        if (action === 'rowSelect') {
            selected.add(event.detail.config.value);
        } else if (action === 'rowDeselect') {
            selected.delete(event.detail.config.value);
        } else {
            this.records.forEach(record => selected.delete(record.Id));
            event.detail.selectedRows.forEach(record => selected.add(record.Id));
        }
        if (selected.size > 50000) {
            this.showToast('Selection limit', 'You can select up to 50,000 records.', 'warning');
        }
        this.selectedRecordIds = [...selected].slice(0, 50000);
    }

    async selectAllRecords() {
        if (this.isBusy) {
            return;
        }
        this.isLoading = true;
        try {
            const ids = await getAllSelectableRecordIds({ documentType: this.selectedType });
            this.selectedRecordIds = [...new Set(ids)].slice(0, 50000);
            if (this.totalCount > 50000) {
                this.showToast('Selection limit', 'Selection is limited to the latest 50,000 pending records.', 'warning');
            } else {
                this.showToast('Selected', `${this.selectedCount} records selected.`, 'success');
            }
        } catch (error) {
            this.showToast('Error', this.getErrorMessage(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handleRefresh() {
        if (!this.isBusy) {
            return this.loadRecords();
        }
    }

    async handleValidate() {
        if (this.isValidateDisabled) {
            return;
        }
        this.isProcessing = true;
        try {
            const selectedCount = this.selectedCount;
            const jobId = await queueValidation({ documentType: this.selectedType, recordIds: this.selectedRecordIds });
            this.showToast('Queued for processing', `${selectedCount} selected record(s) queued for E-Invoice validation. Job: ${jobId}.`, 'success', 'sticky');
            await this.loadRecords();
        } catch (error) {
            this.showToast('Error', this.getErrorMessage(error), 'error');
        } finally {
            this.isProcessing = false;
        }
    }

    getErrorMessage(error) {
        return (error && error.body && error.body.message) || (error && error.message) || 'Unknown error';
    }

    showToast(title, message, variant, mode) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant, mode: mode || 'dismissable' }));
    }
}
