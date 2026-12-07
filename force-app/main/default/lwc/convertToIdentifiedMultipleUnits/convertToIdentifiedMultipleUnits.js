import { LightningElement, wire, track, api } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecord } from 'lightning/uiRecordApi';
import getCustomerUnit from '@salesforce/apex/ConvertReceiptToIdentified.getCustomerUnit';
import createReceiptToIdentified from '@salesforce/apex/ConvertReceiptToIdentified.createReceiptToIdentified';
const FIELD = ['Receipt__c.Receipt_Amount_Number__c', 'Receipt__c.Receipt_Method_ID__c'];
export default class ConvertToIdentifiedMultipleUnits extends LightningElement {

    @api recordId;
    @track selectedCustomerUnits = []
    receiptAmount;
    receiptMethod
    keyIndex = 0;
    @track itemList = [
        {
            id: 0,
            disabled: true,
            receiptAmount: 0,
            displayName: false
        }
    ]

    @wire(getRecord, { recordId: '$recordId', fields: FIELD })
    wiredRecord({ error, data }) {
        if (data) {
            this.receiptAmount = data.fields.Receipt_Amount_Number__c.value
            this.receiptMethod = data.fields.Receipt_Method_ID__c.value
            //console.log('Receipt_Amount_Number__c',this.receiptAmount);
        } else if (error) {
            console.log(error);
        }
    }

    displayInfoForInventory = {
        primaryField: "Unit_Code__c",
        additionalFields: ["Unit_Type__c"],
    };

    matchingInfo = {
        primaryField: { fieldPath: "Unit_Code__c" },
        additionalFields: [{ fieldPath: "Unit_Type__c" }]
    };

    displayInfoForCustomerUnit = {
        primaryField: "Name",
        additionalFields: ["Sales_Booking__r.Name", "Unit_Type__c", "Customer_Unit_Code__c"],
    };

    filter = {
        criteria: [{
            fieldPath: 'Unit_Active__c',
            operator: 'eq',
            value: 'Yes',
        }]
    };

    handleCustomerUnitChange(event) {
        debugger
        this.customerUnitId = event.detail.recordId;
        let index = event.currentTarget.dataset.index;

        console.log('this.customerUnitId ::::: ' + this.customerUnitId);

        // Check if the customerUnitId is already selected
        if (this.selectedCustomerUnits.some(unit => unit.Id === this.customerUnitId)) {
            this.showToastAlert('error', 'This customer unit is already selected.');
            return;
        }

        if (!!this.customerUnitId) {
            this.fetchCustomerUnit(index);
        } else {
            this.customerName = '';
            this.errorMessage = '';
        }
    }

    fetchCustomerUnit(index) {
        getCustomerUnit({ 'customerUnitId': this.customerUnitId })
            .then((result) => {
                //console.log('result..' + JSON.stringify(result));
                if (result.Sales_Booking__r.Account__c) {
                    this.itemList[index].customerName = result.Sales_Booking__r.Account__r.Name;
                    //this.itemList[index].receiptMethod = this.receiptMethod;
                    this.itemList[index].displayName = true;
                    this.itemList[index].customerId = result.Id
                    this.itemList[index].customerUnitName = result.Name
                    this.itemList[index].disabled = false
                    this.selectedCustomerUnits.push(result)
                    console.log('this.selectedCustomerUnits..' + JSON.stringify(this.selectedCustomerUnits));
                    console.log('this.selectedCustomerUnits length..' + this.selectedCustomerUnits.length);
                }
                else {
                    this.itemList[index].displayName = false;
                    this.itemList[index].disabled = true
                    this.itemList[index].errorMessage = 'Customer is not present on this unit.'
                }
                console.log('this.itemList..' + JSON.stringify(this.itemList));

            })
            .catch((error) => {
                console.error(error);
            });
    }

    showToastAlert(type, msg) {
        const evt = new ShowToastEvent({
            message: msg,
            variant: type,
        });
        this.dispatchEvent(evt);
    }

    addRow() {
        ++this.keyIndex;
        let newItem = { id: this.keyIndex, disabled: true, receiptAmount: 0, displayName: false };
        this.itemList.push(newItem);
        console.log(JSON.stringify(this.itemList))
    }

    removeRow(event) {
        if (this.itemList.length > 1) {
            const indexToRemove = parseInt(event.currentTarget.dataset.index);
            const customerIdToRemove = this.itemList[indexToRemove].customerId;
            this.itemList = this.itemList.filter((item) => item.id !== indexToRemove);
            this.itemList = this.itemList.map((item, index) => {
                item.id = index;
                return item;
            });
            this.keyIndex = this.itemList.length - 1;
            this.selectedCustomerUnits = this.selectedCustomerUnits.filter((unit) => unit.Id !== customerIdToRemove);
            console.log(JSON.stringify(this.itemList));
        }
    }

    recepitAmountHandler(event) {
        let index = event.currentTarget.dataset.index;
        const input = event.target;
        const value = parseFloat(input.value);

        if (isNaN(value) || value <= 0 || !/^\d+(\.\d{1,3})?$/.test(input.value)) {
            input.setCustomValidity('Amount must be greater than 0 & accepted 3 decimals');
        } else {
            input.setCustomValidity('');
            this.itemList[index].receiptAmount = value;
        }

        input.reportValidity();
    }

    glDateHandler(event) {
        let index = event.currentTarget.dataset.index;
        const input = event.target;
        const selectedDate = new Date(input.value);
        const today = new Date();
        today.setHours(0, 0, 0, 0); // Remove time part for comparison

        if (selectedDate < today) {
            input.setCustomValidity('GL Date cannot be less than today.');
        } else {
            input.setCustomValidity('');
            this.itemList[index].glDate = input.value;
        }

        input.reportValidity();
    }

handleMultipleUnits() {
    if (this.itemList.length < 1) {
        this.showToastAlert('error', 'You must select more than one customer unit.');
        return;
    }

    let isValid = true;
    let totalAmount = 0;
    const customerAmountMap = new Map();
    const accountNames = new Map();
    const projectIds = new Set();

    this.itemList.forEach(item => {
        const amount = Number(item.receiptAmount);
        if (!item.displayName || amount < 1 || item.receiptAmount === '' || isNaN(amount) || !item.glDate) {
            isValid = false;
        }
        totalAmount += amount;

        // Update customerAmountMap to store receiptAmount and glDate
        customerAmountMap.set(item.customerId, { receiptAmount: amount, glDate: item.glDate });

        if (item.customerName) {
            if (!accountNames.has(item.customerName)) {
                accountNames.set(item.customerName, []);
            }
            accountNames.get(item.customerName).push(item.customerUnitName);
        }
          if (item.projectId) {
            projectIds.add(item.projectId);
        }
    });

      // Check if there are multiple project IDs
    if (projectIds.size > 1) {
        const differentProjects = Array.from(projectIds).join(', ');
        this.showToastAlert('error', `The selected customer units belong to different projects: ${differentProjects}`);
        return;
    }

    if (accountNames.size > 1) {
        const differentAccounts = Array.from(accountNames.entries())
            .map(([account, units]) => `${account}: ${units.join(', ')}`)
            .join('; ');
        this.showToastAlert('error', `The selected customer units belong to different accounts: ${differentAccounts}`);
        return;
    }

    if (isValid) {
        if (totalAmount === this.receiptAmount) {
            const customerUnitMapJson = JSON.stringify(Array.from(customerAmountMap.entries()).map(([key, value]) => ({
                id: key,
                receiptAmount: value.receiptAmount,
                glDate: value.glDate
            })));

            createReceiptToIdentified({ receiptId: this.recordId, customerUnitsRec: this.selectedCustomerUnits, customerUnitMapJson: customerUnitMapJson })
                .then((result) => {
                    if (result.responseMsg == 'success'){
                    this.showToastAlert('success', result.successOrErrorMsg);
                    //this.dispatchEvent(new CloseActionScreenEvent());
                    this.dispatchEvent(new CustomEvent('colsemodal', {
                            detail: true
                        }));
                    }
                    
                }).catch(error => {
                    console.log(error);
                    this.showToastAlert('error', result.successOrErrorMsg);
                });
        } else {
            this.showToastAlert('error', `The sum of the amounts does not equal the receipt amount of ${this.receiptAmount}`);
        }
    } else {
        this.showToastAlert('error', 'All amounts must be greater than 1 and all records must have a GLDate.');
    }

    console.log(JSON.stringify(this.selectedCustomerUnits));
    console.log('customerUnitMapJson', customerUnitMapJson);
}

}