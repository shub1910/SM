import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import ELIGIBLE_DISCOUNT_OBJECT from '@salesforce/schema/Eligible_Discount__c';
import getEligibleDiscountRecords from '@salesforce/apex/DiscountController.getEligibleDiscountRecords';
import getEligibleDiscountForBuilding from '@salesforce/apex/DiscountController.getEligibleDiscountForBuiling';

const COLUMNS = [
    { label: 'Name', fieldName: 'Name' },
    { label: 'Record Type', fieldName: 'recordType_Name' },
    { 
        label: 'Standard Discount', 
        fieldName: 'Standard_Discount_Percent__c', 
        type: 'percent',
        typeAttributes: { minimumFractionDigits: 1, maximumFractionDigits: 1 },
        cellAttributes: { alignment: 'right' }
    },
    { 
        label: 'Additional Discount', 
        fieldName: 'Additioanl_Discount_Percent__c', 
        type: 'percent',
        typeAttributes: { minimumFractionDigits: 1, maximumFractionDigits: 1 },
        cellAttributes: { alignment: 'right' }
    },
    { 
        label: 'Bulk Discount', 
        fieldName: 'Bulk_Discount_Percent__c', 
        type: 'percent',
        typeAttributes: { minimumFractionDigits: 1, maximumFractionDigits: 1 },
        cellAttributes: { alignment: 'right' }
    },
    { 
        label: 'Total Discount', 
        fieldName: 'Total_Discount_Percent__c', 
        type: 'percent',
        typeAttributes: { minimumFractionDigits: 1, maximumFractionDigits: 1 },
        cellAttributes: { alignment: 'right' }
    }
];

export default class DiscountSelector extends LightningElement {
    // Public properties
    @api buildingId;
    @api paymentPlanId;
    @api isBulk = false;
    @api selectedInventoryData = [];

    // Private reactive properties
    @track discountsList = [];
    @track selectedDiscounts = [];
    @track recordTypes = [];
    @track discountpercent;
    @track appliedDiscount;
    @track appliedDiscountId;

    // Non-reactive properties
    selectedRecordTypeId = '';
    isLoading = false;
    noRecordsFound = false;
    showDataTable = false;
    showInvTable = true;
    columns = COLUMNS;
    InventoryHeaders = ['Unit', 'Project', 'Unit Price', 'Other Charges', 'Regis Fees', 'Discount Amount', 'Selling Price', 'Net Amount'];
    
    // Pagination properties
    pageSize = 10;
    currentPage = 1;
    totalRecords = 0;
    paginatedDiscounts = [];

    // Computed properties
    get hideCheckboxColumn() {
        return false;
    }

    get showPagination() {
        return this.totalRecords > this.pageSize;
    }

    // Wire service for object info
    @wire(getObjectInfo, { objectApiName: ELIGIBLE_DISCOUNT_OBJECT })
    handleObjectInfo({ error, data }) {
        if (data) {
            this.processRecordTypes(data.recordTypeInfos);
        } else if (error) {
            this.handleError('Error loading record types', error);
        }
    }

    // Lifecycle hooks
    connectedCallback() {
        if (this.buildingId) {
            // this.loadBuildingDiscounts();
        }
    }

    // Record type processing
    processRecordTypes(recordTypeInfos) {
        if (!recordTypeInfos) return;
        
        this.recordTypes = Object.values(recordTypeInfos)
            .filter(rt => rt.available && rt.name !== 'Master')
            .filter(rt => this.isBulk ? 
                rt.name.toLowerCase().includes('bulk') : 
                !rt.name.toLowerCase().includes('bulk'))
            .map(rt => ({
                label: rt.name,
                value: rt.recordTypeId
            }));
    }

    // Data loading methods
    async loadBuildingDiscounts() {
        if (!this.buildingId) return;

        try {
            this.isLoading = true;
            const result = await getEligibleDiscountForBuilding({
                buildingId: this.buildingId,
                paymentPlanId: this.paymentPlanId
            });
            this.processDiscountRecords(result || []);
        } catch (error) {
            this.handleError('Error loading building discounts', error);
        } finally {
            this.isLoading = false;
        }
    }

    async handleRecordTypeChange(event) {
        if (!event || !event.target) return;
        
        const selectedValue = event.target.value;
        if (!selectedValue) {
            this.selectedRecordTypeId = '';
            this.processDiscountRecords([]);
            return;
        }
        console.log('selectedValue', selectedValue);
        console.log('this.buildingId', this.buildingId);
        console.log('this.paymentPlanId', this.paymentPlanId);
        
        try {
            this.isLoading = true;
            this.selectedRecordTypeId = selectedValue;
            const result = await getEligibleDiscountRecords({
                buildingId: this.buildingId,
                paymentPlanId : this.paymentPlanId,
                recordType: this.selectedRecordTypeId
            });
            this.processDiscountRecords(result || []);
        } catch (error) {
            this.handleError('Error loading discounts', error);
        } finally {
            this.isLoading = false;
        }
    }

    // Data processing methods
    processDiscountRecords(records) {
        if (!Array.isArray(records)) {
            records = [];
        }

        this.discountsList = records.map(rec => ({
            ...rec,
            Name: rec.Discount__r?.Name || '',
            Allow_Plan_Amendment__c: rec.Discount__r?.Allow_Plan_Amendment__c || false,
            recordType_Name: rec.RecordType?.Name || '',
            Standard_Discount_Percent__c: (rec.Standard_Discount_Percent__c || 0) / 100,
            Additioanl_Discount_Percent__c: (rec.Additioanl_Discount_Percent__c || 0) / 100,
            Bulk_Discount_Percent__c: (rec.Bulk_Discount_Percent__c || 0) / 100,
            Total_Discount_Percent__c: (rec.Total_Discount_Percent__c || 0) / 100,
            isApplied: false
        }));
        
        this.totalRecords = this.discountsList.length;
        this.noRecordsFound = this.totalRecords === 0;
        this.updatePagination();
    }

    // Data processing methods
    processDiscountRecords(records) {
        this.discountsList = records.map(rec => ({
            ...rec,
            Name: rec.Discount__r.Name,
            recordType_Name: rec.RecordType.Name,
            Standard_Discount_Percent__c: rec.Standard_Discount_Percent__c / 100,
            Additioanl_Discount_Percent__c: rec.Additioanl_Discount_Percent__c / 100,
            Bulk_Discount_Percent__c: rec.Bulk_Discount_Percent__c / 100,
            Total_Discount_Percent__c: rec.Total_Discount_Percent__c / 100,
            isApplied: false
        }));
        
        this.totalRecords = this.discountsList.length;
        this.noRecordsFound = this.totalRecords === 0;
        this.updatePagination();
    }

    // Pagination methods
    handlePagination(event) {
        this.currentPage = event.detail.currentPage;
        this.updatePagination();
    }

    updatePagination() {
        const start = (this.currentPage - 1) * this.pageSize;
        const end = Math.min(start + this.pageSize, this.totalRecords);
        this.paginatedDiscounts = this.discountsList.slice(start, end);
        this.showDataTable = this.paginatedDiscounts.length > 0;
    }

    // Selection handling
    handleSelection(event) {
        const selectedRow = event.detail.selectedRows[0];
        if (selectedRow) {
            this.selectedDiscounts = [selectedRow];
            this.discountpercent = selectedRow.Total_Discount_Percent__c * 100;
            this.appliedDiscount = selectedRow.Discount__r?.Name;
            this.appliedDiscountId = selectedRow.Discount__r?.Id;
            this.manageSelectedDiscount(undefined, 'warning');
        } else {
            this.selectedDiscounts = [];
        }
    }

    // Discount calculation methods
    manageSelectedDiscount(minimumSellingPricemsg, toastType) {
        const updatedInventoryData = this.selectedInventoryData.map(data => {
            const mutableData = JSON.parse(JSON.stringify(data));
            const newDiscountAmount = (mutableData.selectedInventory.Unit_Price_Number__c * this.discountpercent) / 100;
            const newSellingPrice = mutableData.selectedInventory.Unit_Price_Number__c - newDiscountAmount;

            if (newSellingPrice < mutableData.minsellingPrice) {
                this.showToast(
                    toastType || 'error',
                    minimumSellingPricemsg || 'Selling price cannot be less than the Minimum Selling Price.',
                    toastType || 'error'
                );
                this.resetDiscountValues();
                return data;
            }

            return this.calculateUpdatedInventoryData(mutableData, newDiscountAmount, newSellingPrice);
        });

        this.selectedInventoryData = updatedInventoryData;
    }

    resetDiscountValues() {
        this.discountpercent = null;
        this.appliedDiscount = null;
        this.appliedDiscountId = null;
    }

    calculateUpdatedInventoryData(data, discountAmount, sellingPrice) {
        data.selectedInventory.Applicable_Discoount__c = this.discountpercent;
        data.discountAmount = discountAmount;
        data.sellingPrice = sellingPrice;
        data.netAmount = this.calculateNetAmountWithDiscountedOtherCharges(data);
        data.isDiscountApplied = true;

        if (data.schedulePPLineItemsRowLevel) {
            data.schedulePPLineItemsRowLevel.forEach(ppLineItems => {
                ppLineItems.percentAmount = (data.sellingPrice * ppLineItems.SPPercent) / 100;
            });
        }

        return data;
    }

    calculateNetAmountWithDiscountedOtherCharges(data) {
        try {
            let totalOtherCharges = 0;

            if (data.listOfOtherCharges) {
                data.listOfOtherCharges.forEach(oc =>{
                    if (oc.chargesType.includes('Percentage')) {
                        oc.chargesAmount = oc.chargesPercentageRate !== 0 ? 
                            (oc.chargesPercentageRate * data.sellingPrice) / 100 : 
                            oc.chargesAmount;
                        oc.chargesAmount += oc.chargesVatRate !== 0 ? 
                            (oc.chargesAmount * oc.chargesVatRate) / 100 : 
                            oc.chargesAmount;
                    }
                    totalOtherCharges += oc.chargesAmount;
                });
                data.otherCharges = totalOtherCharges;
            }

            if (data.regisFeesPercentage > 0) {
                data.regisFees = (data.regisFeesPercentage * data.sellingPrice) / 100;
                data.regFeesWithVatRate = data.regFeesVatRate ? 
                    data.regisFees + (data.regisFees * data.regFeesVatRate) / 100 : 
                    data.regisFees;
            }

            if (data.vatRate > 0) {
                data.vatAmount = (data.sellingPrice * data.vatRate) / 100;
            }

            return data.sellingPrice + data.otherCharges + data.regFeesWithVatRate + data.vatAmount;
        } catch (error) {
            console.error('Error calculating net amount:', error);
            return 0;
        }
    }

    // Action handlers
    handleApplyDiscount() {
        if (!this.selectedDiscounts?.length) {
            this.showToast('Error', 'Please select a discount to apply', 'error');
            return;
        }
    
        const selectedDiscount = this.selectedDiscounts[0];
        const discountToApply = {
            Id: selectedDiscount.Id,
            Name: selectedDiscount.Name,
            Allow_Plan_Amendment__c: selectedDiscount.Discount__r?.Allow_Plan_Amendment__c,
            Total_Discount_Percent__c: selectedDiscount.Total_Discount_Percent__c * 100,
            recordType_Name: selectedDiscount.recordType_Name
        };
    
        this.dispatchEvent(new CustomEvent('discountselection', {
            detail: {
                selectedDiscount: [discountToApply]
            }
        }));
        this.closeModal();
    }

    closeModal() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    // Error handling
    handleError(message, error) {
        console.error(message, error);
        this.showToast('Error', message, 'error');
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant,
                mode: 'dismissible'
            })
        );
    }
}