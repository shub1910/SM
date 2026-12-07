import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent } from 'lightning/actions';
//--Added by Suresh
import { getRecord } from 'lightning/uiRecordApi';

import generatHandoverKeyLetter from '@salesforce/apex/HandoverKeyLetterController.generatHandoverKeyLetter';

 //--Added by Suresh
    const REQUIRED_FIELDS = [
        'Case.Existing_Customer_Unit__r.Main_Door_Keys__c',
        'Case.Existing_Customer_Unit__r.Access_Cards__c',
        'Case.Existing_Customer_Unit__r.Owner_s_Manual__c',
        'Case.Existing_Customer_Unit__r.HandOver_Pack__c',
        'Case.Existing_Customer_Unit__r.Kitchen_Appliance_Warranty__c'
    ];

export default class GenerateHandoverKeyLetter extends LightningElement {

    _recordId;
    missingFields = [];
    isLoading = true;


    @api
    set recordId(value) {
        this._recordId = value;
    }

    get recordId() {
        return this._recordId;
    }

    @wire(getRecord, { recordId: '$_recordId', fields: REQUIRED_FIELDS })
    wiredApplication({ data }) {
        if (data) {
            this.missingFields = [];

            this.validateField(
                data,
                'Existing_Customer_Unit__r.Main_Door_Keys__c',
                'Main Door Keys',
                'number'
            );

            this.validateField(
                data,
                'Existing_Customer_Unit__r.Access_Cards__c',
                'Access Cards',
                'number'
            );

            this.validateField(
                data,
                'Existing_Customer_Unit__r.Owner_s_Manual__c',
                'Owner’s Manual',
                'picklist'
            );

            this.validateField(
                data,
                'Existing_Customer_Unit__r.HandOver_Pack__c',
                'Hand Over Pack',
                'picklist'
            );
            this.validateField(
                data,
                'Existing_Customer_Unit__r.Kitchen_Appliance_Warranty__c',
                'Kitchen Appliance Warranty',
                'picklist'
            );


            if (!this.showMissingFieldCard) {
                this.generateNotice();
            } else {
                this.isLoading = false;
            }
        }
    }


   validateField(record, fieldPath, label, type) {
    let value;

    const [parent, field] = fieldPath.split('.');
    value = record.fields[parent]?.value?.fields?.[field]?.value;

    if (type === 'number') {
        if (value === null || value === undefined || value === 0) {
            this.missingFields.push(label);
        }
    }

    if (type === 'picklist') {
       
        if (!value) {
            this.missingFields.push(label);
        }
    }
}


    get showMissingFieldCard() {
        return this.missingFields.length > 0;
    }

    //--Commented by Suresh

   /* @api set recordId(value) {
        console.log('recordId setter called with:', value);
        this._recordId = value;
        if (this._recordId) {
            this.generateNotice();
        } else {
            this.showToastAlert('error', 'Record Id is not available.');
        }
    }

    get recordId() {
        return this._recordId;
    }
    */

    //-----------END-------------

           /* @api stopSpinner = false;
        
            @wire(handoverKeyLetterController, {'caseId' : '$recordId'})
            createHandoverNotice({ error, data }) {
                console.log('data :::::' + data);
                if (data == 'success') {
                    this.showToastAlert('success', 'Notice Generation is in process. Please check document section after a while.');
                } else { //if (error) {
                    this.showToastAlert('error', 'Notice Generation failed.');
                    this.closeAction();
                }
                this.closeAction();
            }
        
            showToastAlert(type, msg){
                const evt = new ShowToastEvent({
                    message: msg,
                    variant: type,
                  });
                  this.dispatchEvent(evt);
            }
        
            closeAction() {
                this.dispatchEvent(new CloseActionScreenEvent());
             }*/

             /*connectedCallback() {
                console.log('recordId:', this.recordId);
                if(this.recordId){
                    this.generateNotice();
                    //this.showToastAlert('error', 'Record Id is not available.');
                }else{
                    this.showToastAlert('error', 'Record Id is not available.');
                    this.closeAction();
                }
                
            }*/

            generateNotice() {
                    generatHandoverKeyLetter({ caseId: this.recordId })
                        .then(result => {
                            if (result === 'success') {
                                this.showToastAlert('success', 'Notice Generation is in process. Please check document section after a while.');
                            } else {
                                this.showToastAlert('error', 'Notice Generation failed.');
                            }
                            this.closeAction();
                        })
                        .catch(error => {
                            this.showToastAlert('error', 'Error: ' + error.body.message);
                            this.closeAction();
                        });
                }

                showToastAlert(type, msg) {
                    const evt = new ShowToastEvent({
                        message: msg,
                        variant: type,
                    });
                    this.dispatchEvent(evt);
                }

                closeAction() {
                    this.dispatchEvent(new CloseActionScreenEvent());
                }
        }