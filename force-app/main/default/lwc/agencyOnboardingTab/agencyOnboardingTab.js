import { LightningElement, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

export default class AgencyOnboardingTab extends NavigationMixin(LightningElement) {

    @track filterName;

    handleOnClick(event) {
        let name = event.currentTarget.dataset.name;
        console.log('::::Name:::'+name);
        if (name == 'newReq') {
            
            this.filterName = 'All_Onboarding_Requests';
        }
        
        if (name == 'bankUpdate') {
            
            this.filterName = 'Bank_Detail_Update_Requests';
        }
        
        if (name == 'agentUpdate') {
            
            this.filterName = 'Agency_Detail_Update_Requests';
        }
        
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Agency_Onboarding__c',
                actionName: 'list'
            },
            state: {
                filterName: this.filterName 
            }
        });
    }

}