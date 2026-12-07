import { LightningElement, api, wire,track } from 'lwc';
import fetchLookupData from '@salesforce/apex/CustomLookupLwcController.fetchLookupData';
import fetchDefaultRecord from '@salesforce/apex/CustomLookupLwcController.fetchDefaultRecord';
const DELAY = 300;
export default class CustomLookupLWCComponent extends LightningElement {
    @api label = '';
    @api placeholder = 'search...';
    @api iconName = 'standard:account';
    @api sObjectApiName = 'Account';
    @api defaultRecordId = '';
    @api isManager = false;
    @api isSalesDirector = false;
    @api isDealsSplit = false;
    @api role = '';
    @api readOnly = false;
    @api isSalesExecutive = false;
    @api isRequired = false;
    @api projectId = '';
    @api leadId = '';
    @api recordfilter = '';
    @api eoiId = '';
    @api filterCondition;
    @api preventEvents = false;
    @api disabled = false;
    @api leadName; // Akshay
    @api eoiName; // Akshay
    @api tradeinId = ''; //Akshay
    @api tradeinName; // Akshay
    @api isDeleteDisabled = false;
    @api isSalesBooking = false; //Adarsh
    
    lstResult = [];
    hasRecords = true;
    searchKey = '';
    isSearchLoading = false;
    delayTimeout;
    selectedRecord = {};

    connectedCallback() {
        console.log('sobject name connectedcallback: ', this.sObjectApiName)
        console.log('recordfilter connectedcallback: ', this.recordfilter)
        console.log('leadId connectedcallback: ', this.leadId)
        console.log('leadId connectedcallback: ', this.readOnly)
        console.log('tradeinName ', this.tradeinName);
        console.log('leadName ', this.leadName);
        console.log('eoiName ', this.eoiName);

        if (this.role === 'HOS') {
            this.recordfilter = 'Profile.Name = \'Head of Sales\' AND IsActive = true';
        } 

        if (this.leadName) {
            this.searchKey = this.leadName;
        }
        if (this.eoiName) {
            this.searchKey = this.eoiName;
        }

        if (this.tradeinName) {
            this.searchKey = this.tradeinName;
        }

        this.disabled = this.readOnly == undefined ? false : this.readOnly;
        this.readOnly = this.readOnly == undefined ? false : this.readOnly;
        if (this.defaultRecordId != '') {
            fetchDefaultRecord({ recordId: this.defaultRecordId, 'sObjectApiName': this.sObjectApiName })
                .then((result) => {
                    console.log('fetchDefaultRecord Result==> ', result)
                    if (result != null) {
                        this.selectedRecord = result;
                        this.handelSelectRecordHelper(); // helper function to show/hide lookup result container on UI
                    }
                })
                .catch((error) => {
                    this.error = error;
                    this.selectedRecord = {};
                });
        }
        console.log('preventEvents: ', this.preventEvents)
    }
    
     handleKeyDown(event) {
        if (event.key === 'Enter') {
            event.preventDefault();
            console.log('Enter key pressed, but default form submission prevented.');
        }
    }
    get isRemovable() {
        return /* this.role === 'Sales Manager' ||  */!this.isDeleteDisabled;
    }
    

    get isSalesManagerReadOnly() {
        return this.role === 'Sales Manager';
    }

    @wire(fetchLookupData, { searchKey: '$searchKey', sObjectApiName: '$sObjectApiName', isManager: '$isManager', isDealsSplit: '$isDealsSplit', isSalesExecutive: '$isSalesExecutive', role: '$role', selectedProjectId: '$projectId', isSalesDirector: '$isSalesDirector', leadId: '$leadId', condition: '$recordfilter', isSalesBooking: '$isSalesBooking' })
    searchResult(value) {
        console.log('sobject: ' + this.sObjectApiName)
        console.log('recordfilter: ' + this.recordfilter)
        const { data, error } = value;
        this.isSearchLoading = false;
        if (data) {
            console.log('fetchLookupData ', data)
            this.hasRecords = data.length == 0 ? false : true;
            var tempData = [];
            data.filter((lookupData) => {
                var obj = JSON.parse(JSON.stringify(lookupData));
                var tempObj = {};
                tempObj.Id = lookupData.Id;
                tempObj.Name = (this.sObjectApiName === 'Staging_Batch__c') ? lookupData.Batch_Name__c 
                : (this.sObjectApiName === 'Lead')  ? lookupData.Lead_Id__c + " - " + lookupData.Name  : lookupData.Name;
                tempData.push(JSON.parse(JSON.stringify(tempObj)));
            })
            this.lstResult = tempData;
            console.log('data is 1111222 ===> ', JSON.stringify(this.lstResult));
        } else if (error) {
            console.log('(error---> ' + JSON.stringify(error));
        }
    };
    get focusOrBlurClass() {
        return this.preventEvents ? 'slds-form-element events-disabled' : 'slds-form-element';
    }

    handleKeyChange(event) {
        this.isSearchLoading = true;
        // this.searchKey = this.leadName;
        window.clearTimeout(this.delayTimeout);
        const searchKey = event.target.value;
        this.delayTimeout = setTimeout(() => {
            this.searchKey = searchKey;
        }, DELAY);
    }

    // method to toggle lookup result section on UI 
    toggleResult(event) {
        const lookupInputContainer = this.template.querySelector('.lookupInputContainer');
        const clsList = lookupInputContainer.classList;
        const whichEvent = event.target.getAttribute('data-source');
        switch (whichEvent) {
            case 'searchInputField':
                clsList.add('slds-is-open');
                break;
            case 'lookupContainer':
                clsList.remove('slds-is-open');
                break;
        }
    }

    // method to clear selected lookup record  
    handleRemove(event) {
        //event.preventDefault()//Changes by Arundhati on 11/9/2024
        if (event) {
            event.preventDefault(); // Only prevent default if needed
        }
        this.searchKey = '';
        this.selectedRecord = {};
        this.lookupUpdatehandler(undefined); // update value on parent component as well from helper function 

        // remove selected pill and display input field again 
        const searchBoxWrapper = this.template.querySelector('.searchBoxWrapper');
        searchBoxWrapper.classList.remove('slds-hide');
        searchBoxWrapper.classList.add('slds-show');
        const pillDiv = this.template.querySelector('.pillDiv');
        pillDiv.classList.remove('slds-show');
        pillDiv.classList.add('slds-hide');
    }

    // method to update selected record from search result 
    handelSelectedRecord(event) {
        var objId = event.target.getAttribute('data-recid'); // get selected record Id 
        this.selectedRecord = this.lstResult.find(data => data.Id === objId); // find selected record from list 
        this.lookupUpdatehandler(this.selectedRecord); // update value on parent component as well from helper function 
        this.handelSelectRecordHelper(); // helper function to show/hide lookup result container on UI
    }

    /*COMMON HELPER METHOD STARTED*/
    handelSelectRecordHelper() {
        this.template.querySelector('.lookupInputContainer').classList.remove('slds-is-open');
        const searchBoxWrapper = this.template.querySelector('.searchBoxWrapper');
        searchBoxWrapper.classList.remove('slds-show');
        searchBoxWrapper.classList.add('slds-hide');
        const pillDiv = this.template.querySelector('.pillDiv');
        pillDiv.classList.remove('slds-hide');
        pillDiv.classList.add('slds-show');
    }


    // send selected lookup record to parent component using custom event
    lookupUpdatehandler(value) {
        const oEvent = new CustomEvent('lookupupdate',
            {
                'detail': { selectedRecord: value, isManager: this.isManager, isSalesExecutive: this.isSalesExecutive, role: this.role, isSalesDirector: this.isSalesDirector }
            }
        );
        this.dispatchEvent(oEvent);
    }



    @api clearSelectedValues() {
        console.log('Called from lead creation');
        this.handleRemove();
    }

    

    @api checkValidity() {
        if (this.isRequired && this.label == 'EOI Reference') {
            var inputComp = this.template.querySelector('.lookupInput');
            var value = inputComp.value;
            if (!value) {
                inputComp.setCustomValidity("EOI reference is required");
            } else {
                inputComp.setCustomValidity("");
            }
            inputComp.reportValidity();
        }
        if (this.isRequired && this.isDealsSplit && this.role == 'HOS') {
            // this.recordfilter = ' Profile.Name = \'Head of Sales\' ';
            var inputComp = this.template.querySelector('.lookupInput');
            var value = inputComp.value;
            if (!value) {
                inputComp.setCustomValidity("HOS is required");
            } else {
                inputComp.setCustomValidity("");
            }
            inputComp.reportValidity();
        }
        if (this.isRequired && this.isDealsSplit && this.role == 'Sales Manager') {
            var inputComp = this.template.querySelector('.lookupInput');
            var value = inputComp.value;
            if (!value) {
                inputComp.setCustomValidity("Sales manager is required");
            } else {
                inputComp.setCustomValidity("");
            }
            inputComp.reportValidity();
        }
        if (this.isRequired && this.isDealsSplit && this.role == 'Sales Executive 1') {
            var inputComp = this.template.querySelector('.lookupInput');
            var value = inputComp.value;
            if (!value) {
                inputComp.setCustomValidity("Sales executive 1 is required");
            } else {
                inputComp.setCustomValidity("");
            }
            inputComp.reportValidity();
        }
    }
}