import { LightningElement,track ,api} from 'lwc';
import getOtherChargesData from '@salesforce/apex/OtherChargesController.getOtherChargesData';

export default class Otherchargestable extends LightningElement {
    tableHeaders = ['Other Charges Name','Charges Name','Calculation Type','Rate','Amount'];//'Unit Name','Net Price'
    @api recordId;
    @track otherchargeData=[];
    connectedCallback(){
        let propertyValues = [{label : 'None',value : 'none'}];
        let uniqueProjects = [];
        getOtherChargesData({salesbookingId : this.recordId})
        .then(result => {
            this.otherchargeData = result;
         
            
        }).catch(error => {
            console.error(error);
        })
    }
}