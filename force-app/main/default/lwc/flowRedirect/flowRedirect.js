import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

export default class FlowRedirect extends NavigationMixin(LightningElement) {

    @api flowFinished = false; // optional input

    connectedCallback() {
        // Redirect immediately when component loads
        this.navigateToMyOpenLeads();
    }

    navigateToMyOpenLeads() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Lead',
                actionName: 'list' // this opens a list view
            },
            state: {
                filterName: 'MyUnreadLeads' 
            }
        });
    }
}