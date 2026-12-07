import { LightningElement, track, api } from 'lwc';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import getCustomerUnitById from '@salesforce/apex/NewReceiptPageController.getCustomerUnitById';
import getReceiptMethod from '@salesforce/apex/NewReceiptPageController.getReceiptMethod';
import {CloseActionScreenEvent} from "lightning/actions";
import {ShowToastEvent} from 'lightning/platformShowToastEvent';
import ID_FIELD from "@salesforce/schema/Receipt__c.Id";
import CUSTOMER_UNIT_FIELD from "@salesforce/schema/Receipt__c.Customer_Unit__c";
import RECEIPT_METHOD_ID_FIELD from "@salesforce/schema/Receipt__c.Receipt_Method_ID__c";
import RECEIPT_METHOD_NAME_FIELD from "@salesforce/schema/Receipt__c.Receipt_Method_Name__c";
import { updateRecord } from "lightning/uiRecordApi";
export default class ConvertEOIReceipt extends LightningElement {
    @api
    recordId;
    customerUnitId;
    @track receiptMethodList = [{label : '--None--', value : ''}];
    opValue;
    receiptMethodValue;
    receiptMethodName;

    filter = {
        criteria: [{
                fieldPath: 'Unit_Active__c',
                operator: 'eq',
                value: 'Yes',
        }]
    };

    displayInfoForCustomerUnit = {
        primaryField: "Name",
        additionalFields: ["Sales_Booking__r.Name", "Unit_Type__c", "Customer_Unit_Code__c"],
    };

    handleCustomerUnitChange(event){
        this.customerUnitId = event.detail.recordId;
        //this.customerName = event.target.value;
        console.log('this.customerUnitId ::::: '+ this.customerUnitId);
        if(!!this.customerUnitId){
           this.getOperatingUnitRelateToCustomer();
        }
    }

    getOperatingUnitRelateToCustomer(){
        getCustomerUnitById({ 'cusId' : this.customerUnitId }).then((result) =>{
            console.log('opValueRelatedToCus ',result.unitRecordList[0].Project__r.Operating_Unit__c);
            if(result.responseMsg == 'success'){
                if(result.unitRecordList.length > 0 && result.unitRecordList.length == 1 && result.unitRecordList[0].Project__r.Operating_Unit__c != null ){
                    this.opValue = result.unitRecordList[0].Project__r.Operating_Unit__c;
                    console.log('OpValueAssigned ',this.opValue);
                    this.getReceiptMethodDetails();
                }
            }

        }).catch ((error)=>{
                console.log('error from ',error);
        });
    }

    getReceiptMethodDetails(){
        console.log('insideReceiptMethodOpValue ',this.opValue);
        this.receiptMethodList = [];
        getReceiptMethod({ 'operatingUnit' : this.opValue })
            .then((result)=>{
                console.log('check result', result);
                if(result.responseMsg == 'success'){
                    console.log('result :::::'+ JSON.stringify(result));
                    if(result.receiptMethods.length == 1){
                        this.receiptMethodList.push({
                            label : result.receiptMethods[0].Name__c,
                            value : result.receiptMethods[0].Receipt_Method_ID__c
                        });
                        this.receiptMethodValue =  result.receiptMethods[0].Receipt_Method_ID__c; //[{label : result.receiptMethods[0].Name, value : result.receiptMethods[0].Id} ];
                    } else{
                        this.receiptMethodList = [{label : '--None--', value : ''}];
                        result.receiptMethods.forEach((method)=>{
                            this.receiptMethodList.push({
                                label : method.Name__c,
                                value : method.Receipt_Method_ID__c
                            });
                        })
                    }
                } else{
                    console.log('error > ',result);
                }
            }
            ).catch((error)=>{
                console.log('error from ',error);
            });
    }

    handleReceiptMethodChange(event){
        this.receiptMethodValue = event.target.value;
        this.receiptMethodName = event.target.name;
    }

    validateEOIFields(){
        const isInputsCorrect = [...this.template.querySelectorAll('.validate')]
            .reduce((validSoFar, inputField) => {
                inputField.reportValidity();
                return validSoFar && inputField.checkValidity();
            }, true);
        console.log(isInputsCorrect);
        return isInputsCorrect;
    }

    handleSave(){
        if(!this.validateEOIFields())   return;
        const fields = {};

        fields[ID_FIELD.fieldApiName] = this.recordId;
        fields[CUSTOMER_UNIT_FIELD.fieldApiName] = this.customerUnitId;
        fields[RECEIPT_METHOD_ID_FIELD.fieldApiName] = this.receiptMethodValue;
        fields[RECEIPT_METHOD_NAME_FIELD.fieldApiName] = this.receiptMethodName;

        updateRecord({fields})
            .then(()=>{
                console.log('record updated successfully');
                this.showToast('','Receipt converted successfully.', 'success');
                notifyRecordUpdateAvailable([{recordId: this.recordId}]);
                this.closeHandler();
            }).catch((error)=>{
                this.showToast('',JSON.stringify(error), 'error');
                console.log('error from ',error);
                this.closeHandler();
            })

   }

   closeHandler(){
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title,message,variant,mode : 'dismissible'})
        );
    }

}