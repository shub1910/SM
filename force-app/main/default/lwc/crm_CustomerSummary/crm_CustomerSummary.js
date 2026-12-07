import { LightningElement, api, track } from 'lwc';
import profileImage from "@salesforce/resourceUrl/ProfilePicture";

export default class Crm_CustomerSummary extends LightningElement {

    @track localAccountDetails;

    @api set accountDetails(obj){
        let temp = JSON.parse(JSON.stringify(obj));
        console.log((JSON.stringify(obj)));
        let addArray = [];
        console.log('setting address');
        if(obj.Address_Line_1__c){
            addArray.push(obj.Address_Line_1__c);
        }
        if(obj.Address_Line_2__c){
            addArray.push(obj.Address_Line_2__c);
        }
        if(obj.Address_Line_3__c){
            addArray.push(obj.Address_Line_3__c);
        }
        if(obj.Address_Line_4__c){
            addArray.push(obj.Address_Line_4__c);
        }
        temp['address'] = addArray.join(', ');
        this.localAccountDetails =  temp;
    }

    get accountDetails(){
        return this.localAccountDetails;
    }
    
    @track userProfileImage;

    connectedCallback(){
        this.userProfileImage = profileImage;

    }
}