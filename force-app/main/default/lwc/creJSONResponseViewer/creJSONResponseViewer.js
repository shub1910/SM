/*import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';

const FIELDS = [
    'Commission_Detail__c.CRE_JSON_Response__c'
];

export default class creJSONResponseViewer extends LightningElement {
    @api recordId;

    jsonData;
    error;
    payables = [];

    @wire(getRecord, {
        recordId: '$recordId',
        fields: FIELDS
    })
    wiredRecord({ data, error }) {
        if (data) {
            try {
                const jsonString =
                    data.fields.CRE_JSON_Response__c.value;

                if (!jsonString) {
                    this.error = 'No JSON response available.';
                    return;
                }

                this.jsonData = JSON.parse(jsonString);

                this.payables = (this.jsonData.payables || []).map(
                    (item, index) => {
                        return {
                            id: index,
                            supplierType: item.supplierType,
                            commissionAmount: item.commissionAmount,
                            commissionPercent: item.commissionPercent,
                            finalAmount: item.finalAmount,
                            adjustments:
                                item.adjustment &&
                                item.adjustment.length
                                    ? item.adjustment
                                    : []
                        };
                    }
                );

                this.error = null;
            } catch (e) {
                this.error = 'Invalid JSON format.';
                this.jsonData = null;
            }
        } else if (error) {
            this.error = error.body?.message;
        }
    }

    get hasData() {
        return this.jsonData && !this.error;
    }

    get hasPayables() {
        return this.payables.length > 0;
    }
}*/

import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';

import COMMISSION_DETAIL_OBJECT from '@salesforce/schema/Commission_Detail__c';
import COMMISSION_PAYABLE_OBJECT from '@salesforce/schema/CommissionPayable__c';

import CD_JSON_FIELD from '@salesforce/schema/Commission_Detail__c.CRE_JSON_Response__c';
import CP_JSON_FIELD from '@salesforce/schema/CommissionPayable__c.CRE_JSON_Response__c';

export default class creJSONResponseViewer extends LightningElement {
    @api recordId;

    jsonData;
    error;
    payables = [];

    objectApiName;
    fieldToRead;

    @wire(getObjectInfo, { objectApiName: COMMISSION_DETAIL_OBJECT })
    commissionDetailInfo;

    @wire(getObjectInfo, { objectApiName: COMMISSION_PAYABLE_OBJECT })
    commissionPayableInfo;

    connectedCallback() {
        this.determineObjectType();
    }

    determineObjectType() {
        if (!this.recordId) {
            return;
        }

        const prefix = this.recordId.substring(0, 3);

        if (this.commissionDetailInfo?.data?.keyPrefix === prefix) {
            this.objectApiName = 'Commission_Detail__c';
            this.fieldToRead = CD_JSON_FIELD;

        } else if (this.commissionPayableInfo?.data?.keyPrefix === prefix) {
            this.objectApiName = 'CommissionPayable__c';
            this.fieldToRead = CP_JSON_FIELD;
        }
    }

    get fields() {
        return this.fieldToRead ? [this.fieldToRead] : [];
    }

    @wire(getRecord, {recordId: '$recordId', fields: '$fields'})
    wiredRecord({ data, error }) {
        if (data) {
            try {
                const jsonString = getFieldValue(data, this.fieldToRead);

                this.processJson(jsonString);
            } catch (e) {
                this.error = 'Invalid JSON format.';
                this.jsonData = null;
            }
        } else if (error) {
            this.error = error.body?.message;
        }
    }

    processJson(jsonString) {
        if (!jsonString) {
            this.error = 'No JSON response available.';
            this.jsonData = null;
            return;
        }

        this.jsonData = JSON.parse(jsonString);

        this.payables = (this.jsonData.payables || []).map(
            (item, index) => ({
                id: index,
                supplierType: item.supplierType,
                commissionAmount: item.commissionAmount,
                commissionPercent: item.commissionPercent,
                finalAmount: item.finalAmount,
                adjustments:
                    item.adjustment?.length
                        ? item.adjustment
                        : []
            })
        );

        this.error = null;
    }

    get hasData() {
        return this.jsonData && !this.error;
    }

    get hasPayables() {
        return this.payables.length > 0;
    }
}