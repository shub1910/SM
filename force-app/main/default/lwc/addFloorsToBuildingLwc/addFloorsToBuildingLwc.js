import { LightningElement, wire, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { createRecord } from 'lightning/uiRecordApi';
import getValidRecordTypeOfFloor from '@salesforce/apex/AddFloorsToBuildingLwcController.getValidRecordTypeOfFloor';
import {FlowAttributeChangeEvent, FlowNavigationNextEvent} from 'lightning/flowSupport';

export default class AddFloorsToBuildingLwc extends NavigationMixin(LightningElement) {
    @api recordId;
    @track floorList = [];
    showLoader = false;

    @track validRecordType;
    showSpinner = true;
    showConfigurPanel = false;

    connectedCallback() {
        console.log('Add floor');
        const param = 'recordId';
        this.recordId = this.getUrlParamValue(window.location.href, param);
        console.log('recordId ' + this.recordId);
        if (this.recordId) {
            getValidRecordTypeOfFloor({ 'buildingId': this.recordId })
                .then(data => {
                    console.log('result ==>', data);
                    this.validRecordType = data;
                    this.showSpinner = false;
                    this.handleAddFloor();
                }).catch(error => {
                    console.log('error ==>', error);
                });
        } else {
            this.dispatchEvent(new ShowToastEvent({
                title: "Error",
                message: "Error in creating floor. Please reach out system admin",
                variant: "error"
            }));
        }
    }

    getUrlParamValue(url, key) {
        return new URL(url).searchParams.get(key);
    }

    createConfiguredFloors() {
        let allFloorsValid = true;
        for (let i = 0; i < this.floorList.length; i++) {
            if (this.floorList[i].Name == null || this.floorList[i].Name.trim() == '' || this.floorList[i].Floor_Code__c == null || this.floorList[i].Floor_Code__c.trim() == '') {
                allFloorsValid = false;
                break;
            }
        }
        if (allFloorsValid) {
            this.showLoader = true;
            let fields = {};
            let count = 1;
            this.floorList.forEach((floor) => {
                fields['Name'] = floor.Name;
                fields['Floor_Code__c'] = floor.Floor_Code__c;
                fields['Start_Date__c'] = floor.Start_Date__c;
                fields['End_Date__c'] = floor.End_Date__c;
                fields['Building__c'] = this.recordId;
                fields['RecordTypeId'] = this.validRecordType.recTypeId;
                fields['Alias__c'] = floor.Alias__c;
                let floorObj = { 'apiName': 'Floor__c', fields };

                createRecord(floorObj).then(() => {
                    if (count == this.floorList.length) {
                        this.showLoader = false;
                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: 'Success',
                                message: 'Floor created',
                                variant: 'success',
                            }),
                        );
                        this.navigateToRecord();
                    }
                    count++;
                }).catch((error) => {
                    let errorMessage = ''
                    if(error?.body?.output?.errors[0]?.errorCode == 'DUPLICATE_VALUE'){
                        errorMessage =  'This Floor Code is already exist'
                    }else if(error.body.message !=''){
                        errorMessage = 'An error occurred while trying to update the record. Please contact system admin.'
                    }else{
                         errorMessage = 'Error observed. Please contact system admin.'
                    }
                    
                    this.dispatchEvent(new ShowToastEvent({
                        title: "Error",
                        message:errorMessage,
                        variant: "error"
                    }));
                    console.log('Error ', error);
                });
            });
        } else {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Required field missing',
                    variant: 'Error',
                }),
            );
        }
    }

    navigateToRecord() {
        console.log('navigate to rec in action', this.recordId);
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                actionName: 'view'
            }
        });
    }

    handleAddFloor(event) {
        let floor = {
            'Name': null,
            'Start_Date__c': null,
            'End_Date__c': null,
            'Index': this.floorList.length
        };

        this.floorList.push(floor);
        this.showConfigurPanel = true;
    }

    handleFloorValueChange(event) {
        let indx = event.target.dataset.id;
        this.floorList[indx][event.target.name] = event.detail.value;
        console.log("floorList ==>", JSON.stringify(this.floorList));
    }

    deleteFloor(event) {
        let indx = event.target.dataset.id;
        this.floorList.splice(indx, 1);
        this.showConfigurPanel = this.floorList.length > 0 ? true : false;
    }

    addFloorBelow(event) {
        let indx = event.target.dataset.id;
        console.log('check index', indx);
        let floor = {
            'Name': null,
            'Start_Date__c': null,
            'End_Date__c': null,
            'Index': Number(indx) + 1
        };
        this.floorList.splice(Number(indx) + 1, 0, floor);
        this.showConfigurPanel = true;
    }

    goToBuilding() {
        this.navigateToRecord();
    }
}