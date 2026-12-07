import { LightningElement, wire, track } from 'lwc';
import getPDCsDueTodayOrPast from '@salesforce/apex/ConvertPDCToCDCController.getPDCsDueTodayOrPast';
import convertToCDC from '@salesforce/apex/ConvertPDCToCDCController.convertToCDC';
import getFilteredPDCRecords from '@salesforce/apex/ConvertPDCToCDCController.getFilteredPDCRecords';
import getPDCStatusOptions from '@salesforce/apex/ConvertPDCToCDCController.pickListValueDynamically';
import saveUpdatedPDCs from '@salesforce/apex/ConvertPDCToCDCController.saveUpdatedPDCs';
import getReceiptMethods from '@salesforce/apex/ConvertPDCToCDCController.getReceiptMethods';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import PDC_OBJECT from '@salesforce/schema/PDC__c';
import BOUNCE_REASON_FIELD from '@salesforce/schema/PDC__c.Bounce_Reason__c';
import getUnitName from '@salesforce/apex/ConvertPDCToCDCController.getUnitName'; 
import getBatchNumbersBySalesBooking from '@salesforce/apex/ConvertPDCToCDCController.getBatchNumbersBySalesBooking';
import getPdcIdsByBatch from '@salesforce/apex/ConvertPDCToCDCController.getPdcIdsByBatch';


export default class PdcList extends LightningElement {
    @track pdcList = [];
    @track pdcListCopy = [];
    @track selectedPdcIds = [];
    isLoading = false;
    @track showPrintModal = false;
    @track batchOptions = [];
    @track selectedBatchForPrint = '';

    @track filterObj = {};
    selectedGlDate ;
    resetRecPick = true;
    glDateVisibility = false;
    showBounceReason = false;
    showDepoistBlock = false;
    selectedReason4Bounce = '';
    OthershowBounceReason = false;
    OtherReason4BounceValue = '';
    selectedChequeStatus = '';
    selectedEscrowMethod = '';
    selectedEscrowLabel = '';
    selectedCorporateMethod = '';
    selectedCorporateLabel = '';
    @track isAllSelected = false;
    mutipleProjSeleclted = false;


    columns = [
        {
            label: 'Name', fieldName: 'recordLink', type: 'url',
            typeAttributes: { label: { fieldName: 'Name' }, target: '_blank' }
        },
        { label: 'PDC Batch Number', fieldName: 'PDC_QR_Print_Batch__c', type: 'text' }, //Added by Vikas
        { label: 'Receipt Method', fieldName: 'receiptMethodName', type: 'text' },
        { label: 'Cheque Amount', fieldName: 'Cheque_Amount__c', type: 'number', sortable: true, typeAttributes: { minimumFractionDigits: 1, maximumFractionDigits: 1 } },
        { label: 'Customer Unit', fieldName: 'customerUnitLink', type: 'url', typeAttributes: { label: { fieldName: 'customerUnitName' }, target: '_blank' } },
        { label: 'Sales Booking', fieldName: 'sbLink', type: 'url', typeAttributes: { label: { fieldName: 'sbNumber' }, target: '_blank' } },
        { label: 'Cheque #', fieldName: 'Cheque__c', type: 'text' },
        { label: 'Cheque Date', fieldName: 'chequeDate', type: 'text', sortable: true },
        { label: 'Inventory cheque status', fieldName: 'Inventory_cheque_status__c', type: 'text', sortable: true },
        { label: 'Receipt', fieldName: 'ReceiptLink', type: 'url', typeAttributes: { label: { fieldName: 'ReceiptName' }, target: '_blank' } },
        { label: 'Remarks', fieldName: 'Remarks__c', type: 'text', editable: true }
    ];

    displayInfo = {
        primaryField: 'Name',
        additionalFields: ['Customer_Unit_Code__c'],
    };

    matchingInfo = {
        primaryField: { fieldPath: 'Name', mode: 'startsWith' },
        additionalFields: [{ fieldPath: 'Customer_Unit_Code__c' }],
    };

    matchingInfoSalesBooking = {
        primaryField: { fieldPath: 'Name', mode: 'startsWith' },
        //additionalFields: [{ fieldPath: 'Customer_Unit_Code__c' }],
    };

    displayInfoSalesBooking = {
        primaryField: 'Name'
    };

    displayInfoRecMethod = {
        primaryField: 'Name',
        additionalFields: ['Receipt_Method_ID__c'],
    };

    matchingInfoRecMethod = {
        primaryField: { fieldPath: 'Name', mode: 'startsWith' },
        additionalFields: [{ fieldPath: 'Receipt_Method_ID__c' }],
    };

    displayInfoProject = {
        primaryField: 'Name',
        additionalFields: ['Project_Code__c'],
    };

    matchingInfoProject = {
        primaryField: { fieldPath: 'Name', mode: 'startsWith' },
        additionalFields: [{ fieldPath: 'Project_Code__c' }],
    };


    defaultSortDirection = 'asc';
    @track sortBy;
    @track sortDirection;
    @track selectedCU;
    @track selectedSB;
    @track selectedRecMethod;

    @track pickListOptions;
    @track selectedBatchNo = '';
    @track searchByBatchMode = false;

    connectedCallback() {
        this.getStatusOptions();
        this.getFilteredRecs();
    }

    @track BounceReasonOptions = [];
    recordTypeId;

    // Get default record type Id
    @wire(getObjectInfo, { objectApiName: PDC_OBJECT })
    objectInfoHandler({ data, error }) {
        if (data) {
            this.recordTypeId = data.defaultRecordTypeId;
        }
    }
    // Fetch picklist values
    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: BOUNCE_REASON_FIELD })
    picklistValuesHandler({ data, error }) {
        if (data) {
            this.BounceReasonOptions = data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        }
    }

    get disablePrint() {
       // const isSelected = this.pdcList.some(pdc => pdc.isSelected === true);
        const hasSelectedCU = this.selectedCU != null && this.selectedCU != '' && this.selectedCU != undefined;
        //const hasSelectedSB = this.selectedSB != null && this.selectedSB != '' && this.selectedSB != undefined;
        //return !(hasSelectedCU && isSelected && !this.sbChanged);
        return !(hasSelectedCU  && !this.cuChanged);
    }
    /*handlePrintPDCs() {
        let ids = []
        this.pdcList.forEach(pdc => {
            if (pdc.isSelected && !ids.includes(pdc.Id)) {
                ids.push(pdc.Id);
            }
        })

        const encodedIds = JSON.stringify(ids);
        const url = `/apex/PrintPDCs?recordIds=${encodedIds}`;
        console.log('ids==>', ids)
        console.log('url==>', url)
        window.open(url, '_blank');
    }*/ 

 //Start by vikas
    openPrintModal() {
    if (this.selectedSB) {
        this.isLoading = true;
        getBatchNumbersBySalesBooking({ sbId: this.selectedSB })
            .then(result => {
                this.batchOptions = result.map(batch => {
                    return { label: batch, value: batch };
                });
                this.showPrintModal = true;
            })
            .catch(error => {
                this.showToast('Error', 'Failed to fetch batches', 'error');
            })
            .finally(() => { this.isLoading = false; });
      }
    }

    closePrintModal() {
        this.showPrintModal = false;
        this.selectedBatchForPrint = '';
    }

    handleBatchChange(event) {
        this.selectedBatchForPrint = event.detail.value;
    }

    get isPrintActionDisabled() {
        return !this.selectedBatchForPrint;
    }

    // Final Print logic
    handleFinalPrint() {
        this.isLoading = true;
        getPdcIdsByBatch({ 
            batchNumber: this.selectedBatchForPrint, 
            sbId: this.selectedSB 
        })
        .then(ids => {
            if (ids && ids.length > 0) {
                const encodedIds = JSON.stringify(ids);
                const url = `/apex/PrintPDCs?recordIds=${encodedIds}`;
                window.open(url, '_blank');
                this.closePrintModal();
            } else {
                this.showToast('Info', 'No records found for this batch', 'info');
            }
        })
        .catch(error => {
            this.showToast('Error', 'Printing failed', 'error');
        })
        .finally(() => { this.isLoading = false; });
    }
//Vikas change end
    getStatusOptions() {
        getPDCStatusOptions({ customObjInfo: 'PDC__C', selectPicklistApi: 'Inventory_cheque_status__c' })
            .then((result) => {
                console.log('getStatusOptions result:', result);
                let options = [];
                if (result) {
                    result.forEach(r => {
                        options.push({
                            label: r.custFldlabel,
                            value: r.custFldvalue,
                        });
                    });
                }
                this.pickListOptions = options;
            })
            .catch((error) => {
                console.log('getStatusOptions error:', error);
            });


    }

    resetModalData() {
        this.selectedChequeStatus = '';
        this.selectedRemarks = '';
        //this.selectedGlDate = '';
        this.selectedReason4Bounce = '';
        this.OthershowBounceReason = false;
        this.OtherReason4BounceValue = '';
        this.showBounceReason = false;
        this.showDepoistBlock = false;
        this.selectedEscrowMethod = '';
        this.selectedCorporateMethod = '';
        this.selectedEscrowLabel = '';
        this.selectedCorporateLabel = '';
        this.selectedDepositDate = null;
        this.selectedGLDate = null;
    }


    getFilteredRecs() {
        this.selectedPdcIds = [];
        this.isLoading = true;
        getFilteredPDCRecords({ 'obj': this.filterObj })
            .then(data => {
                console.log('Fetched PDCs: ', data);
                this.pdcList = data.map((rec) => {
                    let temp = { ...rec };
                    temp.recordLink = `/lightning/r/PDC__c/${rec.Id}/view`;
                    temp.receiptMethodName = rec.Receipt_Method_Name__c ? rec.Receipt_Method_Name__c : '-';
                    temp.qrBatch = rec.PDC_QR_Print_Batch__c ? rec.PDC_QR_Print_Batch__c : '-'; //Added by Vikas
                    temp.customerUnitLink = rec.Customer_Unit__c ? `/lightning/r/Customer_Unit__c/${rec.Customer_Unit__c}/view` : null;
                    temp.sbLink = rec.Customer_Unit__c ? `/lightning/r/Sales_Booking__c/${rec.Customer_Unit__r.Sales_Booking__c}/view` : null;
                    temp.customerUnitName = rec.Customer_Unit__r ? rec.Customer_Unit__r.Name : '';
                    temp.sbNumber = rec.Customer_Unit__r ? rec.Customer_Unit__r.Sales_Booking__r.Name : '';
                    temp.ReceiptName = rec.Receipt__c != null && rec.Receipt__c != undefined ? rec.Receipt__r.Name : '';
                    temp.ReceiptLink = rec.Receipt__c ? `/lightning/r/Receipt__c/${rec.Receipt__c}/view` : null;
                    temp.chequeDate = rec.Cheque_Date__c ? rec.Cheque_Date__c.split('-').reverse().join('-') : '';
                    temp.projectId = rec.Customer_Unit__c ? rec.Customer_Unit__r.Project__c : '';
                    temp.isSelected = false;
                    temp.isDisabled = false;

                    if (rec.PDC_Receipt_status_mapping__c) {
                        const idx = rec.PDC_Receipt_status_mapping__c.indexOf('-');
                        temp.PDC_Receipt_status_mapping__c = rec.PDC_Receipt_status_mapping__c.substring(0, idx);
                    }
                    return temp;
                });
                // this.pdcListCopy=[...this.pdcList];
                this.pdcListCopy = JSON.parse(JSON.stringify(this.pdcList));
                this.cuChanged = false;
                this.sbChanged = false;

            })
            .catch(error => {
                console.error('Error fetching PDCs: ', error);
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleStatusFilterChange(event) {
        console.log('Status:', event.detail.value);
        this.statusValue = event.detail.value;
        this.filterObj[event.target.name] = event.detail.value;
    }

    @track showUpdateSelectedModal = false;
    handleUpdateSelected(event) {
        this.isLoading = true;
        this.resetModalData();
        getFilteredPDCRecords({ 'obj': this.filterObj })

        console.log('In handleUpdateSelected......');
        const mutipleProjSelecltedIds = new Set();
        this.pdcList.forEach(r => {
            if (r.isSelected == true) {
                if (r.Customer_Unit__r?.Project__c) {
                    mutipleProjSelecltedIds.add(r.Customer_Unit__r.Project__c);
                }
            }
        });
        this.mutipleProjSeleclted = (mutipleProjSelecltedIds.size > 1) ? true : false;
        if (this.mutipleProjSeleclted) {
            this.showToast('Error', 'You are only allowed to select the PDC\'s of single unit', 'error');
            this.isLoading = false;
            return;
        }

        console.log('mutipleProjSelecltedIds.values().next().value>>' + mutipleProjSelecltedIds.values().next().value);
        // this.showUpdateSelectedModal = true;
        this.getReceiptMethods(mutipleProjSelecltedIds.values().next().value);
        //this.handleSave();
        console.log('Out handleUpdateSelected......');
        this.glDateVisibility = false;
    }

    @track escrowRecMethodOptions = [];
    @track corporateRecMethodOptions = [];
    getReceiptMethods(projectId) {
        getReceiptMethods({ 'projectId': projectId })
            .then(data => {
                this.showUpdateSelectedModal = true;
                console.log('projectId: ' + projectId);
                console.log('data getReceiptMethods: ' + JSON.stringify(data));
                if (data.escrowReceiptMethods.length > 0) {
                    this.escrowRecMethodOptions = [
                        { label: '--None--', value: '' },  // Add default option first
                        ...data.escrowReceiptMethods.map(item => ({
                            label: item.Name,
                            value: item.Id
                        }))
                    ];
                }
                if (data.corporateReceiptMethods.length > 0) {
                    this.corporateRecMethodOptions = [
                        { label: '--None--', value: '' },  // Add default "--None--" option
                        ...data.corporateReceiptMethods.map(item => ({
                            label: item.Name,
                            value: item.Id
                        }))
                    ];
                }
            })
            .catch(error => {
                console.error('Error fetching PDCs: ', error);
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleSelectedInventoryStatusChange(event) {
        this.selectedChequeStatus = event.detail.value;
        if (this.selectedChequeStatus === 'Cleared and Posted') {
            this.glDateVisibility = true;
            this.selectedGlDate = new Date().toISOString().split('T')[0]; 
        } else {
            this.glDateVisibility = false;
        }
        console.log('selectedChequeStatus......>' + this.selectedChequeStatus);
        if (this.selectedChequeStatus == 'Cleared and Bounced' || this.selectedChequeStatus == 'Bounced') {
            this.showBounceReason = true;
            this.showDepoistBlock = false;
        } else if (this.selectedChequeStatus == 'Deposited') {
            this.showBounceReason = false;
            this.showDepoistBlock = true;
        } else {
            this.showDepoistBlock = false;
            this.showBounceReason = false;
        }

    }
    depositDate;
    glDate;
    handleDateChange(event) {
        console.log('handleDateChange......>' + event.detail.value);
        if (event.target.name === 'depositField') {
            this.depositDate = event.target.value;
        } else if (event.target.name === 'glField') {
            this.glDate = event.target.value;
        }
    }

    handleSelectedRemarkChange(event) {
        this.selectedRemarks = event.detail.value;
    }

    handleSelectedGlDateChange(event) {
        this.selectedGlDate = event.detail.value;
    }
    handleselectedReason4BounceChange(event) {
        this.selectedReason4Bounce = event.detail.value;
        console.log('this.selectedReason4Bounce>>' + this.selectedReason4Bounce);
        if (this.selectedReason4Bounce == 'Others') {
            this.OthershowBounceReason = true;
        } else {
            this.OthershowBounceReason = false;
            this.OtherReason4BounceValue = '';
        }

    }
    handleOtherReason4BounceChange(event) {
        this.OtherReason4BounceValue = event.detail.value;
    }


    handleUpdateSelectedCancel(event) {
        this.showUpdateSelectedModal = false;
        this.isLoading = false;
        this.resetModalData();
        getFilteredPDCRecords({ 'obj': this.filterObj })

    }

    handleEscrowMethodChange(event) {
        // console.log('escrow change data: '+JSON.stringify(event));
        console.log(event.detail.value);
        this.selectedEscrowMethod = event.detail.value;
        let selectedEscrow = this.escrowRecMethodOptions.find(item => item.value === this.selectedEscrowMethod);
        this.selectedEscrowLabel = selectedEscrow.label;
    }

    handleCorporateMethodChange(event) {
        // console.log('corporate change data: '+JSON.stringify(event));
        console.log(event.detail.value);
        this.selectedCorporateMethod = event.detail.value;
        let selectedCorporate = this.corporateRecMethodOptions.find(item => item.value == this.selectedCorporateMethod);
        this.selectedCorporateLabel = selectedCorporate.label;

    }
    pdcListCopy = [];
    handleUpdateSelectedSubmit(event) {
        this.isLoading = true;
        // this.pdcListCopy.push(...this.pdcList);
        this.pdcList.forEach(r => {
            if (r.isSelected) {
                r.Inventory_cheque_status__c = this.selectedChequeStatus;
                r.Remarks__c = this.selectedRemarks;
                r.Bounce_Reason__c = this.selectedReason4Bounce;
                r.Bounce_Reason_Other__c = this.OtherReason4BounceValue;
            }
        });
        // this.showUpdateSelectedModal = false;
        // added by jay
        this.handleSave();
    }

    get isUpdateSelectedDisabled() {
        this.pdcList.forEach(r => {
            if (r.isSelected) {
                return false;
            }
        });
        return true;
    }

    handleRowSelection(event) {
        console.log('Row target:', event.target.dataset.id);
        console.log('Row target checked:', event.target.checked);
        let dataId = event.target.dataset.id;
        console.log('Before this.selectedPdcIds:', this.selectedPdcIds);
        this.selectedPdcIds = [];
        this.pdcList.forEach(r => {
            if (dataId == r.Id) {
                console.log('Row r:', r);
                r.isSelected = event.target.checked;
            }
            if (r.isSelected == true) {
                this.selectedPdcIds.push(r.Id);
            }
        });
        console.log('After this.selectedPdcIds:', JSON.stringify(this.selectedPdcIds));
    }

    handleSelectAll(event) {
        console.log('handleSelectAll target checked:', event.target.checked);
        this.isAllSelected = event.target.checked;
        console.log('Before this.selectedPdcIds:', this.selectedPdcIds);
        this.selectedPdcIds = [];
        this.pdcList.forEach(r => {
            r.isSelected = event.target.checked;
            if (r.isSelected == true) {
                this.selectedPdcIds.push(r.Id);
            }
        });
        console.log('handleSelectAll After this.selectedPdcIds:', this.selectedPdcIds);
    }

    handleRowInventoryStatusChange(event) {
        console.log('handleRowInventoryStatusChange event.detail.value:', event.detail.value);
        console.log('handleRowInventoryStatusChange event.target.dataset.id:', event.target.dataset.id);
        console.log('Before handleRowInventoryStatusChange this.pdcList:', this.pdcList);
        let dataId = event.target.dataset.id;
        this.pdcList.forEach(r => {
            if (dataId == r.Id) {
                console.log('Row r:', r);
                r.Inventory_cheque_status__c = event.detail.value;
            }
        });
        console.log('After handleRowInventoryStatusChange this.pdcList:', this.pdcList);
    }

    handleRowRemarkChange(event) {
        console.log('handleRowRemarkChange event.detail.value:', event.detail.value);
        console.log('handleRowRemarkChange event.target.dataset.id:', event.target.dataset.id);
        console.log('Before handleRowRemarkChange this.pdcList:', this.pdcList);
        let dataId = event.target.dataset.id;
        this.pdcList.forEach(r => {
            if (dataId == r.Id) {
                console.log('Row r:', r);
                r.Remarks__c = event.detail.value;
            }
        });
        console.log('After handleRowRemarkChange this.pdcList:', this.pdcList);
    }

    @track columnSortObj = {
        showChequeNoIcon: true,
        showChequeNoUpIcon: false, showChequeNoDownIcon: false,
        showChequeDateIcon: true,
        showChequeDateUpIcon: false, showChequeDateDownIcon: false
    };

    handleColumnNameClick(event) {
        //console.log('event.currentTarget.dataset.name = ' + event.currentTarget.dataset.name);
        let name = event.currentTarget.dataset.name;

        if (this.columnSortObj?.name == name)
            this.columnSortObj.order = (this.columnSortObj.order == 'asc' ? 'desc' : 'asc');
        else
            this.columnSortObj.order = 'asc';
        this.columnSortObj.name = name;

        this.columnSortObj.showChequeNoIcon = true;
        this.columnSortObj.showChequeDateIcon = true;

        if (this.columnSortObj.name == 'Cheque__c') {
            this.columnSortObj.showChequeNoIcon = false;

            this.columnSortObj.showChequeNoUpIcon = (this.columnSortObj.order == 'asc');
            this.columnSortObj.showChequeNoDownIcon = (this.columnSortObj.order != 'asc');
            this.columnSortObj.showChequeDateUpIcon = false;
            this.columnSortObj.showChequeDateDownIcon = false;
        } else if (this.columnSortObj.name == 'chequeDate') {
            this.columnSortObj.showChequeDateIcon = false;

            this.columnSortObj.showChequeNoUpIcon = false;
            this.columnSortObj.showChequeNoDownIcon = false;
            this.columnSortObj.showChequeDateUpIcon = (this.columnSortObj.order == 'asc');
            this.columnSortObj.showChequeDateDownIcon = (this.columnSortObj.order != 'asc');
        }
        console.log('this.columnSortObj' + JSON.stringify(this.columnSortObj));

        this.sortData(this.columnSortObj.name, this.columnSortObj.order);
    }

    doSorting(event) {
        this.sortBy = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;
        this.sortData(this.sortBy, this.sortDirection);
    }

    sortData(fieldname, direction) {
        console.log('inside sortData');
        let parseData = JSON.parse(JSON.stringify(this.pdcList));
        // Return the value stored in the field
        let keyValue = (a) => {
            return a[fieldname];
        };
        // cheking reverse direction
        let isReverse = direction === 'asc' ? 1 : -1;
        console.log('Check field Name ', fieldname);
        if (fieldname == 'chequeDate') {
            parseData.sort((x, y) => {
                if (keyValue(x)) {
                    let [day, month, year] = keyValue(x).split('-');
                    x = new Date(year, month - 1, day);
                } else {
                    x = '';
                }

                if (keyValue(y)) {
                    let [day, month, year] = keyValue(y).split('-');
                    y = new Date(year, month - 1, day);
                } else {
                    y = '';
                }
                //  x = keyValue(x) ? keyValue(x) : ''; // handling null values
                //  y = keyValue(y) ? keyValue(y) : '';
                // sorting values based on direction
                return isReverse * ((x > y) - (y > x));
            });
            this.pdcList = parseData;
        } else {
            // sorting data
            parseData.sort((x, y) => {
                x = keyValue(x) ? keyValue(x) : ''; // handling null values
                y = keyValue(y) ? keyValue(y) : '';
                // sorting values based on direction
                return isReverse * ((x > y) - (y > x));
            });
            this.pdcList = parseData;
        }
    }
    @track cuChanged = false;
    @track sbChanged = false;
    handleFilterChanged(event) {
        console.log('check target name', event.target.name);
        console.log('Id>>>> ', event.detail.recordId);

        if (event.target.name == 'cuId') {
            this.selectedCU = event.detail.recordId;
            this.cuChanged = true;
            this.filterObj[event.target.name] = event.detail.recordId;
        } 
        else if (event.target.name == 'sbId') {
            this.selectedSB = event.detail.recordId;
            this.sbChanged = true;
            this.filterObj[event.target.name] = event.detail.recordId;
            getUnitName({ salesBookingId: this.selectedSB })
            .then(result => {
                console.log('::::result::::' + JSON.stringify(result));
                if (result != null) {
                    this.selectedCU = result;
                    console.log('::::this.selectedCU::::' + this.selectedCU);
                }else {
                    this.selectedCU = null;
                    this.resetRecPick = false;
                    setTimeout(() => {
                        this.resetRecPick = true;
                    }, 10);
                    console.log('No Customer Unit found for this Sales Booking');
                }
            })
            .catch(err => {
                console.log('::Error:::' + JSON.stringify(err));
            });
        } 
        else if (event.target.name == 'recMethodId') {
            this.selectedRecMethod = event.detail.recordId;
            this.filterObj[event.target.name] = event.detail.recordId;
        } else if (event.target.name == 'projectId') {
            this.selectedProject = event.detail.recordId;
            this.filterObj[event.target.name] = event.detail.recordId;
        } else if (event.target.name == 'batchNo') {
            this.filterObj[event.target.name] = event.detail.value;
        }else {
            this.filterObj[event.target.name] = event.detail.value;
        }
    }

    applyFilter() {
        console.log('Check filter obj ', JSON.stringify(this.filterObj));
        this.isAllSelected = false;
        this.getFilteredRecs();
    }
    clearFilter() {
        this.selectedCU = null;
        this.selectedSB = null;
        this.selectedRecMethod = '';
        this.selectedProject = '';
        console.log('Clearing selection');
        this.resetRecPick = false;
        this.filterObj = {};
        //this.resetRecPick = true;
        setTimeout(() => {
        this.resetRecPick = true;
        }, 10);
        this.getFilteredRecs();
        this.isAllSelected = false;
        this.cuChanged = true;
        this.sbChanged = true;
    }

    getSelectedRows(event) {
        const selectedRows = event.detail.selectedRows;
        this.selectedPdcIds = selectedRows.map(row => row.Id);
        console.log('selectedRows: ', selectedRows);
    }
    async handleConvertToCDC() {
        if (!this.selectedPdcIds.length) {
            this.showToast('Error', 'No PDCs selected for conversion.', 'error');
            return;
        }
        this.isLoading = true;
        try {
            console.log('Check pdcs', JSON.stringify(this.selectedPdcIds));
            await convertToCDC({ pdcIds: this.selectedPdcIds });
            this.showToast('Success', 'Cheque Status Updated successfully.', 'success');
            this.selectedPdcIds = [];
            this.getFilteredRecs();
        } catch (error) {
            this.showToast('Error', error.body.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async handleSave() {
        if (!this.selectedPdcIds.length) {
            this.showToast('Error', 'No PDCs selected for updation.', 'error');
            this.isLoading = false
            return;
        }
        console.log('selectedPdcIds: ', JSON.stringify(this.selectedPdcIds));
        console.log('pdcList: ', JSON.stringify(this.pdcList));
        if (!this.validateChequeDates(this.selectedPdcIds, this.pdcList)) {
            return;
        }
        console.log('showDepoistBlock: ' + this.showDepoistBlock);
        console.log('selectedEscrowMethod: ' + this.selectedEscrowMethod);
        console.log('selectedCorporateMethod: ' + this.selectedCorporateMethod);
        console.log('depositDate: ' + this.depositDate);
        console.log('glDate: ' + this.glDate);
        if (this.showDepoistBlock) {
            if ((this.selectedEscrowMethod == '' && this.selectedCorporateMethod == '') || (this.selectedEscrowMethod != '' && this.selectedCorporateMethod != '')) {
                this.showToast('Error', 'Select any one from Escrow or Corporate Bank Account', 'error');
                this.isLoading = false
                return;
            }
            // if(this.depositDate == undefined || this.depositDate == null || this.glDate == undefined || this.glDate == null){
            if (this.depositDate == undefined || this.depositDate == null) {
                this.showToast('Error', 'Missing Deposit Date', 'error');
                this.isLoading = false
                return;
            }
        }
        // this.isLoading = true;
        console.log('handleSave Checked pdcs', JSON.stringify(this.selectedPdcIds));
        console.log('handleSave this.pdcList', this.pdcList);
        let pdcsToUpdate = [];
        this.pdcList.forEach(r => {
            if (r.isSelected == true) {
                let pdcRec = {};
                pdcRec.pdcId = r.Id;
                pdcRec.inventoryStatus = r.Inventory_cheque_status__c;
                pdcRec.remarks = r.Remarks__c;
                pdcRec.PDCReceiptStatusMapping = r.PDC_Receipt_status_mapping__c;
                console.log('**pdcRec.PDCReceiptStatusMapping :', pdcRec.PDCReceiptStatusMapping);
                pdcRec.bounceReason = r.Bounce_Reason__c;
                pdcRec.OtherbounceReason = r.Bounce_Reason_Other__c;
                pdcRec.receiptMethodId = (this.selectedEscrowMethod != '') ? this.selectedEscrowMethod : this.selectedCorporateMethod;
                pdcRec.receiptMethodName = (this.selectedEscrowLabel != '') ? this.selectedEscrowLabel : this.selectedCorporateLabel;
                pdcRec.depositeDate = this.depositDate;
                //pdcRec.glDate = this.glDate;
                pdcRec.selectedGlDate = this.selectedGlDate;

                pdcsToUpdate.push(pdcRec);
            }
        });
        console.log('handleSave pdcsToUpdate', pdcsToUpdate);

        try {
            debugger;
            this.showUpdateSelectedModal = false;
            console.log('Checked pdcs', JSON.stringify(this.selectedPdcIds));
            await saveUpdatedPDCs({ pdcsReceivedToUpdate: pdcsToUpdate });
            this.showToast('Success', 'Cheque Status Updated successfully.', 'success');
            this.selectedPdcIds = [];
            this.selectedEscrowMethod = '';
            this.selectedCorporateMethod = '';
            this.depositDate = null;
            this.glDate = null;
            this.getFilteredRecs();
            console.log('try invoked');
        } catch (error) {
            this.selectedPdcIds = [];
            this.selectedEscrowMethod = '';
            this.selectedCorporateMethod = '';
            this.depositDate = null;
            this.glDate = null;
            // this.pdcList= [...this.pdcListCopy]
            this.pdcList = JSON.parse(JSON.stringify(this.pdcListCopy));
            // this.getFilteredRecs();
            console.log('try invoked');
            console.log('error.body ', error.body);
            console.log('error.body pageErrors ', error.body.pageErrors);
            if (error.body.pageErrors != null) {
                this.showToast('Error', error.body.pageErrors[0].message, 'error');
            } else {
                this.showToast('Error', error.body.message, 'error');
            }

            console.log('catch invoked');
        } finally {
            this.isLoading = false;
            console.log('finally invoked');

        }
    }

    statusOptions = ['Replaced', 'Withdrawable', 'Hold'];
    validateChequeDates(idsArray, recordsArray) {
        /* Suggested by Jay to disable 25th July 2025
        const today = new Date();
    
        for (let id of idsArray) {
            const record = recordsArray.find(rec => rec.Id === id);
    
            if (record && record.Cheque_Date__c) {
                const chequeDate = new Date(record.Cheque_Date__c);
    
                if (chequeDate > today) {
                    if(!this.statusOptions.includes(this.selectedChequeStatus)){
                        this.showToast('Error', `Future Dated Cheques status cannot be ${this.selectedChequeStatus}`, 'error');
                        this.isLoading=false;
                        return false; 
                    }
                }
            }
        }
        */
        return true;
    }

    get isSaveDisabled() {
        return this.selectedPdcIds.length === 0;
    }
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}