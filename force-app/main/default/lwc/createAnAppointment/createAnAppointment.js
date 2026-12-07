import { LightningElement, api, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord, getFieldValue } from "lightning/uiRecordApi";
import getAppointmentRecordTypeId from '@salesforce/apex/BookAnAppointmentHelper.getAppointmentRecordTypeId';
import getRelatedRecordDetails from '@salesforce/apex/BookAnAppointmentHelper.getRelatedRecordDetails';
import fetchSlots from '@salesforce/apex/BookAnAppointmentHelper.fetchSlots';
import createEventRecord from '@salesforce/apex/BookAnAppointmentHelper.createEventRecord';
import validaterequest from '@salesforce/apex/BookAnAppointmentHelper.validaterequest';
import updatecustomerUnit from '@salesforce/apex/BookAnAppointmentHelper.updatecustomerUnit';
import ACCOUNT_FIELD from "@salesforce/schema/Customer_Unit__c.Account__c";
import BUILDING_ID from "@salesforce/schema/Customer_Unit__c.Building__r.Id";
import APPOINTMENT_DAY from "@salesforce/schema/Customer_Unit__c.Project__r.Appointment_Days__c";
import APPOINTMENT_DATE from "@salesforce/schema/Customer_Unit__c.Project__r.Appointment_Date__c";
import PROJECTNAME from "@salesforce/schema/Customer_Unit__c.Project__r.Name";
import OTHERPROJECTAPPOINTMENT_DATE from "@salesforce/schema/Customer_Unit__c.Appointment_Allowed_From__c";
import getInitValues from '@salesforce/apex/BookAnAppointmentHelper.getInitValues';

const fields = [ACCOUNT_FIELD,BUILDING_ID,APPOINTMENT_DAY,APPOINTMENT_DATE,PROJECTNAME,OTHERPROJECTAPPOINTMENT_DATE,];
export default class CreateAnAppointment extends NavigationMixin(LightningElement) {

    @api recordId;
    @track slotList;
    @track disableSubmit = false;
    appointmentId;
    dateoappointment;
    /* @wire(getRecord, { recordId: '$recordId', fields: fields })
    customerUnit; */
    @track columns = ['','Process Name', 'Slots', 'Slots Remaining', 'Viewing executive'];
    @track bookedAppointmentsColumns = ['Process Name','Sub-Process Name', 'Slots'];
    @track error;
    @track unitId;
    serviceAppointmentID;
    subpurposeValues;
    startDate;
    slot;
    endDate;
    StartDateTime;
    appointmentDate;
    excepationchecked = false;
    ownerId;
    checkSlot = false;
    nonMTHN1 = false;
    recordTypeId = null;
    bookAppointmentDatefromLabel1;
    @track subProcess = 'Unit Snagging';

    /* Added By Rahul Salunke on 13 Jan 2025 */
    @wire(getRelatedRecordDetails, {sObjectId: '$recordId'}) 
    CasesRelatedList(par) {
        this.isLoading = true;
        //this.parameter = par;
        let {error, data} = par;
        if(data != '' && data != null){
            console.log('data stringify==> ' , JSON.stringify(data));
            console.log('data without stringify==> ' , data);
            if(data.sobjectName == 'Calling_List__c'){
                this.unitId = data.sobjectRecord.Customer_Unit__c;
                this.accountId = data.sobjectRecord.Customer_Unit__r.Account__c;
                this.buildingName = data.sobjectRecord.Customer_Unit__r.Building__c;
                this.projectName = data.sobjectRecord.Customer_Unit__r.Project__c;
                this.bookAppointmentDays = (data.sobjectRecord.Customer_Unit__c != null && data.sobjectRecord.Customer_Unit__r.Project__c != null && data.sobjectRecord.Customer_Unit__r.Project__r.Appointment_Days__c != null) ? data.sobjectRecord.Customer_Unit__r.Project__r.Appointment_Days__c : 0;
                this.bookAppointmentDatefromLabelMTHN = (data.sobjectRecord.Customer_Unit__c != null && data.sobjectRecord.Customer_Unit__r.Project__c != null && data.sobjectRecord.Customer_Unit__r.Project__r.Appointment_Date__c != null) ? data.sobjectRecord.Customer_Unit__r.Project__r.Appointment_Date__c : new Date();
                this.appointmentotherprojectdate = (data.sobjectRecord.Customer_Unit__c != null && data.sobjectRecord.Customer_Unit__r.Project__c != null && data.sobjectRecord.Customer_Unit__r.Appointment_Allowed_From__c != null) ? data.sobjectRecord.Customer_Unit__r.Appointment_Allowed_From__c : new Date();
            }else if(data.sobjectName == 'Case'){
                this.unitId = data.sobjectRecord.Existing_Customer_Unit__c;
                this.accountId = data.sobjectRecord.Existing_Customer_Unit__r.Account__c;
                this.buildingName = data.sobjectRecord.Existing_Customer_Unit__r.Building__c;
                this.projectName = data.sobjectRecord.Existing_Customer_Unit__r.Project__c;
                this.bookAppointmentDays = (data.sobjectRecord.Existing_Customer_Unit__c != null && data.sobjectRecord.Existing_Customer_Unit__r.Project__c != null && data.sobjectRecord.Existing_Customer_Unit__r.Project__r.Appointment_Days__c != null) ? data.sobjectRecord.Existing_Customer_Unit__r.Project__r.Appointment_Days__c : 0;
                this.bookAppointmentDatefromLabelMTHN = (data.sobjectRecord.Existing_Customer_Unit__c != null && data.sobjectRecord.Existing_Customer_Unit__r.Project__c != null && data.sobjectRecord.Existing_Customer_Unit__r.Project__r.Appointment_Date__c != null) ? data.sobjectRecord.Existing_Customer_Unit__r.Project__r.Appointment_Date__c : new Date();
                this.appointmentotherprojectdate = (data.sobjectRecord.Existing_Customer_Unit__c != null && data.sobjectRecord.Existing_Customer_Unit__r.Appointment_Allowed_From__c != null) ? data.sobjectRecord.Existing_Customer_Unit__r.Appointment_Allowed_From__c : new Date();
            }
            this.isLoading = false;
        }else if(error) {
            console.log('error ===> ' , JSON.stringify(error));
            this.error = error
            this.isLoading = false;
           // this.showToast('error', error, 'error');
                
        }
    }
    /* get accountId() {
        return getFieldValue(this.customerUnit.data, ACCOUNT_FIELD);
    }

    get buildingName() {
        console.log('Building Id',getFieldValue(this.customerUnit.data, BUILDING_ID));
        return getFieldValue(this.customerUnit.data, BUILDING_ID);
    }
    get projectName() {
        return getFieldValue(this.customerUnit.data, PROJECTNAME);
    }
    get bookAppointmentDays() {
        return getFieldValue(this.customerUnit.data, APPOINTMENT_DAY);
    }
    get bookAppointmentDatefromLabelMTHN() {
        return getFieldValue(this.customerUnit.data, APPOINTMENT_DATE);
    }
    get appointmentotherprojectdate() {
        return getFieldValue(this.customerUnit.data, OTHERPROJECTAPPOINTMENT_DATE);
    } */
    isLoading = false;
    @track hasBooking = false;
    async connectedCallback() {
        /* console.log(' this. this.appointmentDat' + this.bookAppointmentDatefromLabel);
        console.log(' this. this.appointmentDate' + this.accountId);
        console.log(' this. this.appointmentDate' + JSON.stringify(this.customerUnit.data)); */
        /*  Added by    : Rahul Salunke
            Date        : 26/7/24
            Desc        : fetching appointmentList record type id 
        */
        try {
            let result = await getInitValues({recordId: this.recordId});
            this.recordTypeId = result.recordTypeId;
            this.hasBooking = result.hasBooking;
            if(this.hasBooking){
                this.showToastMessage('Error', 'This case already have Booked Appointment.', 'error');
            }
        } catch (error) {
            console.log('error ==> ', JSON.stringify(error));
        }
        // Set up the StartDateTime
        var today = new Date("1990-01-01 00:00:00");
        var someDate = new Date(today.getTime()); //added 90 days to todays date
        this.StartDateTime = someDate.toISOString();
    }
    subProcessChangeHandler(event){
        this.subProcess = event.target.value;
        const customEvent = {target : { value : this.appointmentDate}}
        this.handleDate(customEvent);
    }
    @track isCallingListAvailable = false;
    @track listOfCallingList = [];
    @track isAvailableSlotsBooked = false;
    handleDate(event) {
        this.nonMTHN1 = false;
        this.isCallingListAvailable = false;
        this.listOfCallingList = [];
        this.isAvailableSlotsBooked = false;
        this.isLoading = true;
        if (this.projectName != 'MTHN1') {
            this.bookAppointmentDatefromLabel = this.appointmentotherprojectdate;
            afterdays = new Date(this.bookAppointmentDatefromLabel);
        } else {
            this.bookAppointmentDatefromLabel = this.bookAppointmentDatefromLabelMTHN;
        }
        console.log(' this. this.appointmentDat' + this.bookAppointmentDatefromLabel);
        console.log('projectName' + this.projectName);
        this.checkSlot = false;
        this.appointmentDate = event.target.value;

        this.slotList = '';
        console.log(' this. this.appointmentDate' + this.appointmentDate);

        //this.startDate = str;
        let dayscount = this.bookAppointmentDays - 1;
        let today = new Date();
        let date = new Date();
        console.log('currentDate1' + date);
        console.log('dayscount' + dayscount);

        // date.setDate(date.getDate() +  Number(dayscount));

        today = date;

        let dd = String(today.getDate()).padStart(2, '0');
        let mm = String(today.getMonth() + 1).padStart(2, '0'); //January is 0!
        let yyyy = today.getFullYear();

        today = yyyy + '-' + mm + '-' + dd;
        console.log('this.bookAppointmentDatefromLabel' + this.bookAppointmentDatefromLabel);
        console.log('this.today' + today);
        console.log('this.bookAppointmentDatefromLabel' + (this.bookAppointmentDatefromLabel >= today));
        console.log('this.bookAppointmentDatefromLabel' + (this.bookAppointmentDatefromLabel < today));
        console.log('currentDate1' + (this.appointmentDate <= today));
        var afterdays = new Date(this.bookAppointmentDatefromLabel);
        var daystoadd;
        if (this.bookAppointmentDatefromLabel >= today) {
            daystoadd = Number(dayscount);
            afterdays.setDate(afterdays.getDate() + daystoadd);
        } else if (this.projectName != 'MTHN1' && (this.appointmentotherprojectdate == null || this.appointmentotherprojectdate == undefined || this.appointmentotherprojectdate == '')) {
            daystoadd = Number(dayscount);//+1
            afterdays = new Date();
            console.log('afterdays 11' + afterdays);
            afterdays.setDate(afterdays.getDate() + daystoadd);
            console.log('afterdays 22' + afterdays);
        } else {
            daystoadd = Number(dayscount);//+1
            afterdays = new Date();
            console.log('afterdays44' + afterdays);
            afterdays.setDate(afterdays.getDate() + daystoadd);
        }
        console.log('afterdays33' + afterdays);
        let ddd = String(afterdays.getDate()).padStart(2, '0');
        let mmm = String(afterdays.getMonth() + 1).padStart(2, '0'); //January is 0!
        let yyyyy = afterdays.getFullYear();
        afterdays = yyyyy + '-' + mmm + '-' + ddd;
        var messsagedate = ddd + '-' + mmm + '-' + yyyyy;
        console.log('Condition ' + (this.bookAppointmentDatefromLabel < today) && this.appointmentDate <= (afterdays));
        if ((this.bookAppointmentDatefromLabel >= today) && this.appointmentDate <= (afterdays) && !this.excepationchecked) {
            console.log('console in 1st cindition');
            this.showToastMessage('Error', 'Past dates are not allowed. Please select the current date or a future date.', 'error');
            // this.showToastMessage('Error', 'Please select a date after ' + messsagedate + ' as all time slots have been booked.', 'error');
        } else if ((this.bookAppointmentDatefromLabel < today) && this.appointmentDate <= (afterdays) && !this.excepationchecked) {
            console.log('this.bookAppointmentDatefromLabel ==> ' , this.bookAppointmentDatefromLabel , ' today ==> ', today , ' this.appointmentDate ==> ', this.appointmentDate , ' afterdays ==> ' , afterdays);
            console.log('console in 2nd cindition');
            this.showToastMessage('Error', 'Past dates are not allowed. Please select the current date or a future date.', 'error');
            // this.showToastMessage('Error', 'Please select a date after ' + messsagedate + ' as all time slots have been booked.', 'error');

        } else if ((this.projectName != 'MTHN1') && this.appointmentDate <= (afterdays) && !this.excepationchecked) {
            console.log('console in 3rd cindition');
            this.showToastMessage('Error', 'Past dates are not allowed. Please select the current date or a future date.', 'error');
        } else if (!this.excepationchecked) {
            if (this.appointmentDate != null)
                console.log('this.appointmentDate ==> ', this.appointmentDate , 'this.subProcess => ', this.subProcess , 'this.buildingName ==> ', this.buildingName);
                fetchSlots({
                    dateOfAppointment: this.appointmentDate,
                    buildingName: this.buildingName,
                    projectName: this.projectName,
                    subProcess : this.subProcess
                })
                    .then(result => {
                        if (result != null) {
                            this.disableSubmit = false;
                            this.slotList = result.appointmentDetailList;
                            console.log('this.slotList stringify' + JSON.stringify(this.slotList));
                            let appointmentCount = result.appointmentCount;
                            if(this.slotList.length > 0){
                                this.slotList = this.slotList.map(slot => {
                                    let tmpSlot = {...slot, isHavingServiceAgreement: false};
                                    if(slot.userName){
                                        tmpSlot.userlink = '/'+slot.userId;
                                    }
                                    tmpSlot.remaining = appointmentCount[slot.appointmentId];
                                    if (!tmpSlot.remaining || tmpSlot.remaining <= 0) {
                                        return {
                                            ...tmpSlot,
                                            classToApply: 'greyOut',
                                            isHavingServiceAgreement: true
                                        };
                                    }
                                    return tmpSlot;
                                });
                                this.isCallingListAvailable = this.slotList[0].isCallingListAvailable;
                                this.listOfCallingList = this.slotList[0].listOfCallingList;
                                // this.isAvailableSlotsBooked = this.slotList[0].isCallingListAvailable;
                                // this.isAvailableSlotsBooked = this.slotList[0].isHavingServiceAgreement;
                                console.log('this.slotList' + result);
                                /* if(this.isCallingListAvailable){
                                    this.disableSubmit = true;
                                    this.showToastMessage('Error', 'We cant allow more than one request if one is already in progress !!', 'error');
                                } */
                            }
                            
                        }
                    })
                    .catch(error => {
                        console.log('error non stringify' + error);
                        console.log('error' + JSON.stringify(error));
                    });
        }
        this.isLoading = false;
    }

    handleException(event) {
        this.slotList = '';
        this.excepationchecked = event.target.value;
        this.dateoappointment = '';
        this.slot = '';
        console.log('this.excepationchecked' + this.excepationchecked)
    }

    changeslots(event) {
        this.checkSlot = true;
        this.slot = event.target.value;
        let startDatetoUpdate = this.appointmentDate + 'T' + this.slot.substr(0, this.slot.indexOf('-')) + ':00.000Z';
        this.startDate = startDatetoUpdate.replaceAll(/\s/g, '');
        console.log('this.startDate' + this.startDate)
        let n = this.slot.lastIndexOf('-');
        let endtime = this.slot.substring(n + 1);
        let EndDatetoUpdate = this.appointmentDate + 'T' + endtime + ':00.000Z';
        this.endDate = EndDatetoUpdate.replaceAll(/\s/g, '');
        console.log('this.startDate' + this.startDate);
        console.log('this.endDate' + this.endDate)
    }

    handleCheckboxChange(event) {
        this.checkSlot = true;
        console.log('Id' + event.target.dataset.id)
        this.appointmentId = event.target.dataset.id;
        this.ownerId = event.target.dataset.ownerid;
        console.log('This' + this.ownerId);
        this.slot = event.target.dataset.name;

        const str1 = '2022-10-04T14:30:00.GMT+01:00';//'2022-10-30T06:40:00.000Z';
        let startDatetoUpdate = this.appointmentDate + 'T' + this.slot.substr(0, this.slot.indexOf('-')) + ':00.000Z';
        this.startDate = startDatetoUpdate.replaceAll(/\s/g, '');
        console.log('this.startDate' + this.startDate)
        let n = this.slot.lastIndexOf('-');
        let endtime = this.slot.substring(n + 1);
        let EndDatetoUpdate = this.appointmentDate + 'T' + endtime + ':00.000Z';
        this.endDate = EndDatetoUpdate.replaceAll(/\s/g, '');
        console.log('this.startDate' + this.startDate);
        console.log('this.endDate' + this.endDate)
    }

    async handleSuccess(event) {
        this.serviceAppointmentID = event.detail.id;
        console.log(' this.serviceAppointmentID' + this.serviceAppointmentID);
        var eventRecord = await createEventRecord({'callingListId' : this.serviceAppointmentID});
        console.log('eventRecord ====> ' , JSON.stringify(eventRecord));
        updatecustomerUnit({
            recordId: this.unitId,
            dateofappoitnment: this.appointmentDate,
            slots: this.slot
        })
        .then(() => {
            console.log('SUCCESS');
        }).catch(error => {
            window.console.log('Unable to add approval' + error.body.message);
        });
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.serviceAppointmentID,
                objectApiName: 'ServiceAppointment',
                actionName: 'view'
            }
        });
    }
    
    handlerror(event) {
        console.log('ERROR1 ==>',event.detail.message);
        console.log('ERROR2 ==>',event.detail);
    }

    handleSubmit(event) {
        console.log('e.handleSubmit => ' + this.checkSlot);
        this.dateoappointment = this.appointmentDate;
        if (this.checkSlot) {
            this.isLoading = true;
            try {
                var isVal = true;
                this.template.querySelectorAll('lightning-input-field').forEach(element => {
                    isVal = isVal && element.reportValidity();
                    console.log('e.isVal1 => ' + isVal);
                    console.log('e.isVal2 => ' + element.field);
                });
                console.log('e.isVal3 => ' + isVal);
                if (isVal) {
                    console.log('e.isVal4 => ');
                    validaterequest({
                        UnitId: this.recordId
                    })
                        .then(result => {
                            if (result != null) {
                                if (result == 'No') {
                                    this.template.querySelectorAll('lightning-record-edit-form').forEach(element => {
                                        element.submit();
                                    });
                                    console.log('e.isVal5 => ');
                                } else {
                                    console.log('e.isVal6 => ');
                                    this.showToastMessage('Error', 'We cant allow more than one request if one is already in progress !!', 'error');
                                    this.isLoading = false;
                                }
                            }
                        })
                } else {
                    this.isLoading = false;
                }
            } catch (e) {
                this.isLoading = false;
                console.log('Error message =>', e);
            }
        } else {
            this.showToastMessage('Error', 'Please select slot', 'error');
        }
    }
    
    handlecancle() {
        console.log('handlecancle');
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'Customer_Unit__c',
                actionName: 'view'
            }
        });
    }

    showToastMessage(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }

}