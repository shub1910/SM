import { LightningElement, wire, track, api } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import TOKEN_DUE_DATE_FIELD from '@salesforce/schema/Sales_Booking__c.Token_deposit_due_date__c';
import POP_FIELD from '@salesforce/schema/Sales_Booking__c.No_POP_EOI__c';
import DEAL_STATUS_FIELD from '@salesforce/schema/Sales_Booking__c.Deal_Status__c';
import managedLapsedTimer from '@salesforce/apex/DueDateTimerHandler.manageLapsedPayment';

export default class DueDateTimer extends LightningElement {
    @api recordId;
    data;
    error;

    deadline;
    timer = 'Timer to start !!';
    setTimeInterval;
    timerStyle;

    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: [TOKEN_DUE_DATE_FIELD, POP_FIELD, DEAL_STATUS_FIELD] 
    })
    wireMilestone({ data, error }) {
        if (data) {
            console.log('dueDate Log-->', data);
            this.deadline = data.fields.Token_deposit_due_date__c.value;
            clearInterval(this.setTimeInterval);
            this.setTimeInterval = setInterval(() => {
                let day = new Date(this.deadline);
                let ddate = day.getTime();
                let currentDateTime = new Date().getTime();
                let timeDifference = ddate - currentDateTime;
                debugger;
                if(data.fields.Deal_Status__c.value === 'Timed Out'){
                    clearInterval(this.setTimeInterval);
                    this.timer = 'Booking Timed Out !!!';
                    this.timerStyle = 'color:red';
                }
                else if (data.fields.No_POP_EOI__c.value === false) {
                    clearInterval(this.setTimeInterval);
                    this.timer = ' POP already uploaded!!!';
                    this.timerStyle = 'color:green';
                } else {
                    if (timeDifference < 0 && data.fields.Deal_Status__c.value !== 'Timed Out') {
                        clearInterval(this.setTimeInterval);
                        this.timer = ' Due Date Lapsed !!!';
                        this.timerStyle = 'color:red';
                        managedLapsedTimer({ "recordId": this.recordId })
                            .then(result => {
                                console.log("result ==>", result);
                            })
                            .catch(error => {
                                console.log("error ==>", error);
                            });
                    } else if (timeDifference > 0) {
                        let days = Math.floor(timeDifference / (1000 * 60 * 60 * 24));
                        let hours = Math.floor(
                            (timeDifference % (1000 * 60 * 60 * 24)) / (1000 * 60 * 60)
                        );
                        let minutes = Math.floor((timeDifference % (1000 * 60 * 60)) / (1000 * 60));
                        let seconds = Math.floor((timeDifference % (1000 * 60)) / 1000);
                        let dHours = hours + days * 24;
                        let textDays = days == 1 ? 'day ' : 'days ';
                        let testHours = hours == 1 ? 'hr ' : 'hrs ';
                        
                        if (days == 0) {
                            this.timer = hours + "hrs " + minutes + "mins " + seconds + "secs ";
                        } else {
                            this.timer = days + textDays + hours + testHours + minutes + "mins " + seconds + "secs ";
                        }

                        this.timerStyle = days >= 0 && dHours > 4 ? 'color:green' : 'color:red';
                    }
                }
            }, 1000);
        } else if (error) {
            this.error = error;
            this.ddate = undefined;
        }
    }
}