import { api, LightningElement, track, wire } from 'lwc';
import getAvailableCampaigns from '@salesforce/apex/CampaignPageController.getAvailableCampaigns';
import getCampaignById from '@salesforce/apex/CampaignPageController.getCampaignById';
import USER_ID from '@salesforce/user/Id';

export default class CampaignSearch extends LightningElement {

    @api label = 'Select Campaign';
    @api required = false;
    @api isDisabled = false;
    @api recordId;
    @api filter = 'All';

    @track allOptions = [];
    @track filteredOptions = [];
    @track selectedValue;
    @track selectedLabel;
    @track searchKey = '';
    @track isLoading = true;
    @track showDropdown = false;
    @track errorMessage = '';

    get comboboxClass() {
        return `slds-combobox slds-dropdown-trigger slds-dropdown-trigger_click${this.showDropdown ? ' slds-is-open' : ''}${this.errorMessage ? ' slds-has-error' : ''}`;
    }

    get hasFilteredOptions() {
        return this.filteredOptions && this.filteredOptions.length > 0;
    }

    connectedCallback() {
        this.loadCampaigns();
    }

    async loadCampaigns() {
        this.isLoading = true;
        try {
            const campaigns = await getAvailableCampaigns({ userId: USER_ID, filter: this.filter });

            this.allOptions = campaigns.map(c => ({
                label: c.Name,
                value: c.Id,
                secondLabel: this.generateSecondLabel(c)
            }));

            this.isDisabled = this.isDisabled || this.allOptions.length === 0;

        } catch (error) {
            console.error('Error loading campaigns', error);
        } finally {
            this.isLoading = false;
        }
    }

    generateSecondLabel(campaign) {
        const startDate = campaign.Start_Date__c ? new Date(campaign.Start_Date__c).toLocaleDateString('en-GB') : '';
        const endDate = campaign.End_Date__c ? new Date(campaign.End_Date__c).toLocaleDateString('en-GB') : '';
        const type = campaign.Type__c ? '('+campaign.Type__c +')' : '';


        if (startDate && endDate) {
            return `${startDate} - ${endDate} ${type}`;
        } else if (startDate) {
            return `Start Date: ${startDate} ${type} `;
        } else if (endDate) {
            return `End Date: ${endDate} ${type} `;
        }
        return `${type}`;
    }

    handleSearch(event) {
        this.searchKey = event.target.value;

        if (!this.searchKey) {
            this.filteredOptions = [];
            this.showDropdown = false;
            return;
        }

        const searchLower = this.searchKey.toLowerCase();
        this.filteredOptions = this.allOptions.filter(option =>
            option.label.toLowerCase().includes(searchLower)
        );

        this.showDropdown = true;
    }

    handleFocus() {
        if (!this.isDisabled) {
            this.filteredOptions = this.searchKey
                ? this.allOptions.filter(option =>
                      option.label.toLowerCase().includes(this.searchKey.toLowerCase())
                  )
                : [...this.allOptions]; 
            this.showDropdown = true;
        }
    }

    handleBlur() {
        setTimeout(() => {
            this.showDropdown = false;
        }, 150);
    }

    @track isManualChange = false;

    handleSelect(event) {
        const value = event.currentTarget.dataset.value;
        const label = event.currentTarget.dataset.label;
        this.isManualChange = true; 

        this.selectedValue = value;
        this.selectedLabel = label;
        this.searchKey = '';
        this.filteredOptions = [];
        this.showDropdown = false;

        this.errorMessage = ''; // clear error on selection

        this.dispatchEvent(
            new CustomEvent('campaignchange', {
                detail: { campaignId: value }
            })
        );
    }

    removeSelection() {
        this.isManualChange = true; 
        this.selectedValue = null;
        this.selectedLabel = null;
        this.searchKey = '';
        this.showDropdown = false;

        this.errorMessage = ''; // clear error on removal

        this.dispatchEvent(
            new CustomEvent('campaignchange', {
                detail: { campaignId: null }
            })
        );

        this.isDisabled = false;
    }

    @api
    reportValidity() {
        if (this.required && !this.selectedValue) {
            this.errorMessage = 'Please select a campaign.';
            return false;
        }
        this.errorMessage = '';
        return true;
    }

    @wire(getCampaignById, { recordId: '$recordId' })
    wiredCampaign({ data, error }) {
        if (this.isManualChange) {
            this.isManualChange  = false;
            return;
        }

        if (data) {
            this.isDisabled = true;
            this.selectedValue = data.Id;
            this.selectedLabel = `${data.Name}`;
    
            this.dispatchEvent(
                new CustomEvent('campaignchange', {
                    detail: { campaignId: data.Id }
                })
            );
        } else if (error) {
            console.error('Error fetching campaign by recordId', error);
            this.selectedValue = null;
            this.selectedLabel = null;
        } else {
            this.selectedValue = null;
            this.selectedLabel = null;
            this.isDisabled = false;

        }
    }
    
}