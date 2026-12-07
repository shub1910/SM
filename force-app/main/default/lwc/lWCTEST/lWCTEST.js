import { LightningElement } from 'lwc';
import getInventoryData from '@salesforce/apex/PaymentServiceTesting.makeCallout';

export default class LWCTEST extends LightningElement {
connectedCallback() {
                getInventoryData()
            .then(result =>{
               console.log('result'+result);
                
            }).catch(error =>{
                console.log('error ===> ', error);
            })  
}
}