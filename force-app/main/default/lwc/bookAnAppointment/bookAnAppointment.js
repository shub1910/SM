import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord } from 'lightning/uiRecordApi';

// Field to retrieve from Case object
const FIELDS = ['Case.Existing_Customer_Unit__c'];

export default class BookAnAppointment extends NavigationMixin(LightningElement) {
    @api recordId;
    customerUnitId;
    
    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredCase({ error, data }) {
        if (data) {
            // Extract the Customer Unit Id from the Case record
            this.customerUnitId = data.fields.Existing_Customer_Unit__c.value;
            this.error = undefined;
            console.log('Customer Unit ID retrieved: ' + this.customerUnitId);
        } else if (error) {
            this.error = error;
            this.customerUnitId = undefined;
            console.error('Error loading case data:', error);
        }
    }

    @api invoke() {
        console.log("Hi, I'm an action.1");
        console.log( 'Record Id is ' + this.recordId );
        console.log('connectedcallback 1');
        var compDefinition = {
            componentDef: "c:createAnAppointment",
            attributes: {
                recordId: this.recordId/* this.customerUnitId, */ // Pass the Customer Unit ID instead of Case ID
                // caseId: this.recordId // Pass the Customer Unit ID instead of Case ID
            }
        };
        // Base64 encode the compDefinition JS object
        var encodedCompDef = btoa(JSON.stringify(compDefinition));
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: '/one/one.app#' + encodedCompDef
            }
        });
    }

}