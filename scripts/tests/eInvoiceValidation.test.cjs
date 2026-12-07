// Tests component state and Apex interactions without a Salesforce browser runtime.
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');

function setup(invoiceCount = 120, creditMemoCount = 60) {
    const calls = [], toasts = [];
    const rows = {
        Invoice: Array.from({ length: invoiceCount }, (_, i) => ({ Id: `inv${i}`, Name: `INV-${i}` })),
        'Credit Memo': Array.from({ length: creditMemoCount }, (_, i) => ({ Id: `cm${i}`, Name: `CM-${i}`, Invoice__c: `inv${i}`, Invoice__r: { Name: `INV-${i}` } }))
    };
    const state = { failFetch: false, failSelect: false, failQueue: false };
    const fetchPage = async (type, args) => {
        calls.push({ method: 'fetch', type, ...args });
        if (state.failFetch) throw new Error('Fetch failed');
        return rows[type].slice(args.rowOffset, args.rowOffset + args.pageSize);
    };
    const context = {
        LightningElement: class {
            template = { querySelector: () => null };
            dispatchEvent(event) { toasts.push(event.detail); }
        },
        ShowToastEvent: class { constructor(detail) { this.detail = detail; } },
        getEligibleInvoices: args => fetchPage('Invoice', args),
        getEligibleCreditMemos: args => fetchPage('Credit Memo', args),
        getPendingCount: async ({ documentType }) => rows[documentType].length,
        getAllSelectableRecordIds: async ({ documentType }) => {
            if (state.failSelect) throw new Error('Selection failed');
            calls.push({ method: 'selectAll', type: documentType });
            return rows[documentType].slice(0, 50000).map(row => row.Id);
        },
        queueValidation: async args => {
            if (state.failQueue) throw new Error('Queue failed');
            calls.push({ method: 'queue', ...args });
            return 'job123';
        }
    };
    const filename = path.join(__dirname, '../../force-app/main/default/lwc/eInvoiceValidation/eInvoiceValidation.js');
    const source = fs.readFileSync(filename, 'utf8')
        .replace(/^import .*;\r?\n/gm, '')
        .replace('export default class EInvoiceValidation', 'class EInvoiceValidation');
    vm.runInNewContext(source + '\nglobalThis.Component = EInvoiceValidation;', context);
    return { page: new context.Component(), calls, toasts, rows, state };
}

test('loads 50 invoices then appends the next page with OFFSET 50', async () => {
    const { page, calls } = setup();
    await page.loadRecords();
    assert.equal(page.selectedType, 'Invoice');
    assert.equal(page.records.length, 50);
    assert.equal(page.totalCount, 120);
    await page.handleLoadMore();
    assert.equal(page.records.length, 100);
    assert.equal(calls.filter(call => call.method === 'fetch')[1].rowOffset, 50);
    await page.handleLoadMore();
    assert.equal(page.records.length, 120);
    assert.equal(page.hasMoreRecords, false);
});

test('Select All selects unloaded IDs and row deselection preserves the other IDs', async () => {
    const { page } = setup(30000);
    await page.loadRecords();
    await page.handleRowSelection({ detail: { config: { action: 'selectAllRows' } } });
    assert.equal(page.records.length, 50);
    assert.equal(page.selectedCount, 30000);
    assert.equal(page.selectedRowIds.length, 50);
    page.handleRowSelection({ detail: { config: { action: 'rowDeselect', value: 'inv5' } } });
    assert.equal(page.selectedCount, 29999);
    assert.equal(page.selectedRowIds.includes('inv5'), false);
    await page.handleLoadMore();
    assert.equal(page.selectedRowIds.length, 99);
    page.handleRowSelection({ detail: { config: { action: 'deselectAllRows' } } });
    assert.equal(page.selectedCount, 0);
});

test('type switch resets pages and selection and maps CM and Invoice links', async () => {
    const { page } = setup();
    await page.loadRecords();
    await page.selectAllRecords();
    await page.handleTypeChange({ detail: { value: 'Credit Memo' } });
    assert.equal(page.selectedCount, 0);
    assert.equal(page.records.length, 50);
    assert.equal(page.currentOffset, 50);
    assert.equal(page.records[0].recordUrl, '/cm0');
    assert.equal(page.records[0].invoiceUrl, '/inv0');
    assert.equal(page.records[0].invoiceName, 'INV-0');
    assert.equal(page.columns[0].label, 'Credit Memo');
});

test('Validate alone queues the full selection and then clears selection and reloads', async () => {
    const { page, calls, toasts } = setup(30000);
    await page.loadRecords();
    await page.selectAllRecords();
    assert.equal(calls.some(call => call.method === 'queue'), false);
    const promise = page.handleValidate();
    assert.equal(page.isProcessing, true);
    await promise;
    const queued = calls.find(call => call.method === 'queue');
    assert.equal(queued.documentType, 'Invoice');
    assert.equal(queued.recordIds.length, 30000);
    assert.equal(page.selectedCount, 0);
    assert.equal(page.records.length, 50);
    assert.equal(page.isBusy, false);
    assert.match(toasts.at(-1).message, /queued.*job123/i);
});

test('CM Validate queues only CM IDs', async () => {
    const { page, calls } = setup();
    page.selectedType = 'Credit Memo';
    await page.loadRecords();
    page.handleRowSelection({ detail: { config: { action: 'rowSelect', value: 'cm0' } } });
    await page.handleValidate();
    const queued = calls.find(call => call.method === 'queue');
    assert.equal(queued.documentType, 'Credit Memo');
    assert.equal(JSON.stringify(queued.recordIds), '["cm0"]');
});

test('Select All caps selection at 50,000 and warns without fetching more details', async () => {
    const { page, toasts } = setup(50001);
    await page.loadRecords();
    await page.selectAllRecords();
    assert.equal(page.selectedCount, 50000);
    assert.equal(page.records.length, 50);
    assert.equal(toasts.at(-1).variant, 'warning');
    assert.equal(page.selectedRowIds.length, 50);
    page.handleRowSelection({ detail: { config: { action: 'deselectAllRows' } } });
    assert.equal(page.selectedCount, 0);
});

test('stops at the OFFSET boundary but Select All still includes all pending IDs', async () => {
    const { page } = setup(2100);
    await page.loadRecords();
    while (page.hasMoreRecords) await page.handleLoadMore();
    assert.equal(page.records.length, 2050);
    assert.equal(page.loadingLimitReached, true);
    await page.selectAllRecords();
    assert.equal(page.selectedCount, 2100);
});

test('failed selection or queue releases controls and preserves selection for retry', async () => {
    const { page, state, toasts } = setup();
    await page.loadRecords();
    state.failSelect = true;
    await page.selectAllRecords();
    assert.equal(page.isBusy, false);
    assert.equal(toasts.at(-1).message, 'Selection failed');
    page.handleRowSelection({ detail: { config: { action: 'rowSelect', value: 'inv0' } } });
    state.failQueue = true;
    await page.handleValidate();
    assert.equal(page.isBusy, false);
    assert.equal(page.selectedCount, 1);
    assert.equal(toasts.at(-1).message, 'Queue failed');
});

test('empty results and failed fetch stop infinite loading', async () => {
    const { page, state, toasts } = setup(0);
    await page.loadRecords();
    assert.equal(page.hasRecords, false);
    assert.equal(page.hasMoreRecords, false);
    assert.equal(page.isValidateDisabled, true);
    state.failFetch = true;
    await page.loadRecords();
    assert.equal(page.hasMoreRecords, false);
    assert.equal(page.isBusy, false);
    assert.equal(toasts.at(-1).message, 'Fetch failed');
});

test('concurrent loading requests fetch only one page and controls stay disabled', async () => {
    const { page, calls } = setup();
    await page.loadRecords();
    const first = page.handleLoadMore();
    assert.equal(page.isBusy, true);
    assert.equal(page.isValidateDisabled, true);
    await page.handleLoadMore();
    await first;
    assert.equal(calls.filter(call => call.method === 'fetch').length, 2);
});
