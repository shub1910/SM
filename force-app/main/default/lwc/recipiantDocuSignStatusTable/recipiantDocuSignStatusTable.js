import { LightningElement, wire , api } from 'lwc';
import getRecipantList from '@salesforce/apex/RecipiantDocuSignStatusTableCntrller.getRecipantList';
import { getRecord } from 'lightning/uiRecordApi';
import {CurrentPageReference} from 'lightning/navigation';

const columns = [
    { label: 'Name', fieldName: 'Name' },
    { label: 'Status', fieldName: 'dfsle__Status__c' },
    { label: 'Completed date', fieldName: 'dfsle__Completed__c' ,
        type: "date",
        typeAttributes:{
            year: "numeric",
            month: "long",
            day: "2-digit",
            hour: "2-digit",
            minute: "2-digit"
        }
    },
    { label: 'Sent date', fieldName: 'dfsle__Sent__c',
        type: "date",
        typeAttributes:{
            year: "numeric",
            month: "long",
            day: "2-digit",
            hour: "2-digit",
            minute: "2-digit"
        }
    },
];

export default class RecipiantDocuSignStatusTable extends LightningElement {
    error;
    columns = columns;
    data;

    _recordId;

    @api set recordId(value) {
        this._recordId = value;

        // do your thing right here with this.recordId / value
        console.log(this._recordId);
        
    }

    get recordId() {
        return this._recordId;
    }

    @wire(getRecipantList, { 
        recId: '$_recordId',
        filterString: 'Booking Form' 
    })
    urrfData;

    @wire(getRecipantList, { 
        recId: '$_recordId',
        filterString: 'Sales and Purchase Agreement' 
    })
    spaData;
}