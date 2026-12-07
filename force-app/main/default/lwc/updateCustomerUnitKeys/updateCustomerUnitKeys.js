import { LightningElement, api, wire, track } from 'lwc';
import getCustomerUnit from '@salesforce/apex/UpdateCustomerUnitKeysController.getCustomerUnit';
import updateCustomerUnitAndCase from '@salesforce/apex/UpdateCustomerUnitKeysController.updateCustomerUnitAndCase';

import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import CUSTOMER_UNIT_OBJECT from '@salesforce/schema/Customer_Unit__c';
import OWNERS_MANUAL_FIELD from '@salesforce/schema/Customer_Unit__c.Owner_s_Manual__c';
import HANDOVER_PACK_FIELD from '@salesforce/schema/Customer_Unit__c.HandOver_Pack__c';
import KITCHEN_WARRANTY_FIELD from '@salesforce/schema/Customer_Unit__c.Kitchen_Appliance_Warranty__c';


import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';


export default class UpdateCustomerUnitKeys extends LightningElement {
    @api recordId;
    @track customerUnit;

    mainDoorKeys;
    accessCards;
    ownersManual;
    handOverPack;
    kitchenWarranty;

    ownersManualOptions = [];
    handOverPackOptions = [];
    kitchenWarrantyOptions = [];

    @wire(getCustomerUnit, { caseId: '$recordId' })
    wiredUnit({ data }) {
        if (data) {
            this.customerUnit = data;
            this.mainDoorKeys = data.Main_Door_Keys__c;
            this.accessCards = data.Access_Cards__c;
            this.ownersManual = data.Owner_s_Manual__c;
            this.handOverPack = data.HandOver_Pack__c;
            this.kitchenWarranty = data.Kitchen_Appliance_Warranty__c;
        }
    }

    @wire(getObjectInfo, { objectApiName: CUSTOMER_UNIT_OBJECT })
    objectInfo;

    @wire(getPicklistValues, {
        recordTypeId: '$objectInfo.data.defaultRecordTypeId',
        fieldApiName: OWNERS_MANUAL_FIELD
    })
    wiredPicklist({ data }) {
        if (data) {
            this.ownersManualOptions = data.values;
        }
    }

    @wire(getPicklistValues, {
    recordTypeId: '$objectInfo.data.defaultRecordTypeId',
    fieldApiName: HANDOVER_PACK_FIELD
})
wiredHandOverPackPicklist({ data }) {
    if (data) {
        this.handOverPackOptions = data.values;
    }
}

@wire(getPicklistValues, {
    recordTypeId: '$objectInfo.data.defaultRecordTypeId',
    fieldApiName: KITCHEN_WARRANTY_FIELD
})
wiredKitchenWarranty({ data }) {
    if (data) {
        this.kitchenWarrantyOptions = data.values;
    }
}

    handleMainDoorKeys(e) { this.mainDoorKeys = e.target.value; }
    handleAccessCards(e) { this.accessCards = e.target.value; }
    handleOwnersManual(e) { this.ownersManual = e.target.value; }
    handleHandOverPack(e) { this.handOverPack = e.target.value; }
    handleKitchenWarranty(e) { this.kitchenWarranty = e.target.value; }

  handleSave() {
    if (!this.ownersManual || !this.handOverPack || !this.kitchenWarranty) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Missing Required Fields',
                message: 'Please complete Owner’s Manual, Hand Over Pack, and Kitchen Appliance Warranty.',
                variant: 'error'
            })
        );
        return;
    }

    const unit = {
        Id: this.customerUnit.Id,
        Main_Door_Keys__c: this.mainDoorKeys,
        Access_Cards__c: this.accessCards,
        Owner_s_Manual__c: this.ownersManual,
        HandOver_Pack__c: this.handOverPack,
        Kitchen_Appliance_Warranty__c: this.kitchenWarranty
    };

    updateCustomerUnitAndCase({
        unit: unit,
        caseId: this.recordId
    })
    .then(() => {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: 'Customer Unit and Case updated successfully',
                variant: 'success'
            })
        );

        getRecordNotifyChange([{ recordId: this.recordId }]);
        this.dispatchEvent(new CloseActionScreenEvent());
    })
    .catch(error => {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message: error.body?.message || 'Unexpected error',
                variant: 'error'
            })
        );
    });
}

}