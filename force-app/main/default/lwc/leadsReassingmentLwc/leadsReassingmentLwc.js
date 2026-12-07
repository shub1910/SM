import { LightningElement, wire, track } from 'lwc';
//import getPicklistFieldsValueset from '@salesforce/apex/LeadReassignmentController.getPicklistFieldsValueset';
import getPicklistFieldsSet from '@salesforce/apex/LeadReassignmentApexClass.getPicklistFieldsValueset';
// import getFilteredList from '@salesforce/apex/LeadReassignmentController.getFilteredList';
import getFilteredList from '@salesforce/apex/LeadReassignmentApexClass.getFilteredList';
import updateLeadsOwner from '@salesforce/apex/LeadReassignmentController.updateLeadsOwner';
import { ShowToastEvent } from "lightning/platformShowToastEvent";


export default class LeadsReassingmentLwc extends LightningElement {

    @track leadSourceValueSet;
    @track ratingValueSet;
    @track userValueSet;
    @track queueValueSet;
    @track nationalityValueSet;
    @track cntryOfResidenceValueSet;
    @track PreferredLangValueSet;
    @track priorityValueSet;
    @track leadStatusValueSet;
    @track SubStatusValueSet;
    @track duplicateLeadValueSet = [{ 'label': 'Yes', 'value': 'true' },
    { 'label': 'No', 'value': 'false' }
    ];
    @track platformSourceValueSet;
    @track timelineValueSet = [
        { 'label': 'Today', 'value': 'Today' },
        { 'label': 'This Week', 'value': 'This_Week' },
        { 'label': 'Previous Week', 'value': 'LAST_N_WEEKS:1' },
        { 'label': 'This Month', 'value': 'This_Month' },
        { 'label': 'Previous Month', 'value': 'LAST_N_MONTHS:1' },
        { 'label': 'This Year', 'value': 'THIS_YEAR' },
        { 'label': 'Previous Year', 'value': 'LAST_N_YEARS:1' }
    ];

    leadSourceValue;
    ratingValue;
    nationalityValue;
    countryOfResidenceValue;
    PreferredLangValue;
    fromDateValue;
    toDateValue;
    ownerTypeValue = 'User';
    ownerValue;
    priorityValue;
    platformSourceValue;
    timelineValue;
    newOwnerTypeValue = 'User';
    duplicateLeadValue;
    leadStatusValue;
    SubStatusValue;
    newOwnerId;
    masterCheckBoxChecked = false;
    projectValue = null;
    leadIdValue;
    assignedDateValue = null;
    campaignValue = null;
    showSpinner = true;
    showPaginationButtons = false;
    showReassignmentModal = false;
    currentPage = 1;
    itemsPerPage = 10;
    disablePrev = true;
    disableNext = false;
    showTable = false;
    disableReassign = true;
    @track selectedLeadsList;
    ra_currentPage = 1;
    ra_itemsPerPage = 5;
    ra_disablePrev = true;
    ra_disableNext = false;
    rating;
    user;
    group;
    isCmpLoadingFirstTime;
    disableSave = true;
    Duplicate_Queue;
    disableReassignment = false;
    reassignReason = '';

    @track leadList = [];

    filterDetails = { 'Leadsource': '', 'Rating': '', 'Owner': '' };
    ownerTypeValueSet = [{ label: 'User', value: 'User' }, { label: 'Queue', value: 'Queue' }];

    //  @track tableColumns = ['Name', 'LeadSource', 'Rating', 'Email', 'Mobile','Duplicate', 'Broker Name', 'Preferred Language','Status','Owner']; 
    @track tableColumns = ['Id', 'CreatedDate', 'Name', 'LeadSource', 'Project', 'Email', 'Mobile', 'Campaign', 'Broker Name', 'PreferredLanguage', 'Nationality', 'Owner', 'Status'];
    @track columnDetails = [{ 'name': 'Lead Id', 'css': 'leadsTable' },
    { 'name': 'Created Date', 'css': 'leadsTable' },
    { 'name': 'Name', 'css': 'leadsTable' },
    { 'name': 'Lead Source', 'css': 'leadsTable ' },
    //{'name': 'Rating' , 'css': 'leadsTable shortWidth'},//Changes done by Arundhati on 03-Sep-2024
    { 'name': 'Project', 'css': 'leadsTable shortWidth' },
    { 'name': 'Email', 'css': 'leadsTable' },
    { 'name': 'Mobile', 'css': 'leadsTable' },
    //{'name': 'Duplicate' , 'css': 'leadsTable shortWidth'},//Changes done by Arundhati on 03-Sep-2024
    { 'name': 'Campaign', 'css': 'leadsTable shortWidth' },
    { 'name': 'Broker Name', 'css': 'leadsTable' },
    { 'name': 'Preferred Language', 'css': 'leadsTable fixedWidth' },
    { 'name': 'Status', 'css': 'leadsTable' },//v1.Changes done by Arundhati on 03-Sep-2024 excluded status
    //v2.Changes done by Arundhati on 05-Sep-2024 included status
    { 'name': 'Nationality', 'css': 'leadsTable' },
    //{'name': 'Assigned Date' , 'css': 'leadsTable'},//Changes done by Arundhati on 03-Sep-2024
    { 'name': 'Owner', 'css': 'leadsTable' }
    ];
    get showUsers() {
        console.log('showUsers called');
        return this.ownerTypeValue == 'User' ? true : false;
    }

    get showNewUsers() {
        console.log('showNewUsers called');
        return this.newOwnerTypeValue == 'User' ? true : false;
    }

    get showNoRecordsMessage() {
        console.log('showNoRecordsMessage called');
        console.log('List length ', this.leadList.length);
        if (this.isCmpLoadingFirstTime) {
            return false;
        }
        if (this.leadList.length > 0) {
            return false;
        } else {
            return true;
        }
    }

    connectedCallback() {
        this.isCmpLoadingFirstTime = true;
    }

    @wire(getPicklistFieldsSet)
    getPickListvalues({ error, data }) {
        if (data) {
            console.log('chek values', data);
            data.forEach(element => {

                if (element.fieldLabel == 'LeadSource') {
                    this.leadSourceValueSet = element.picklistValueSet;
                } else if (element.fieldLabel == 'Preferred Language') {
                    this.PreferredLangValueSet = element.picklistValueSet;
                }
                //  Changes commented by arundhati on 2/9/2024
                //else if(element.fieldLabel == 'Rating'){
                //     this.ratingValueSet = element.picklistValueSet;
                // }else
                //  Changes commented by arundhati on 2/9/2024
                else if (element.fieldLabel == 'User') {
                    this.userValueSet = element.picklistValueSet;
                    console.log('User List', this.userValueSet);
                } else if (element.fieldLabel == 'Queue') {
                    this.queueValueSet = element.picklistValueSet;
                    let dq = element.picklistValueSet.filter((q) => q.label == 'Duplicate Queue');
                    this.Duplicate_Queue = dq.length > 0 ? dq[0] : null;
                } else if (element.fieldLabel == 'Nationality') {
                    this.nationalityValueSet = element.picklistValueSet;
                } else if (element.fieldLabel == 'Status') {
                    this.leadStatusValueSet = element.picklistValueSet;
                }
                //else if(element.fieldLabel == 'Sub Status'){
                //  Changes commented by arundhati on 2/9/2024
                //else if(element.fieldLabel == 'CountryOfResidence'){
                //     this.cntryOfResidenceValueSet = element.picklistValueSet;
                // }else if(element.fieldLabel == 'PlatformSource'){
                //     this.platformSourceValueSet = element.picklistValueSet;
                // }else if(element.fieldLabel == 'Priority'){
                //     this.priorityValueSet = element.picklistValueSet;
                // }else if(element.fieldLabel == 'Status'){
                //     this.leadStatusValueSet = element.picklistValueSet;
                // }else if(element.fieldLabel == 'Sub Status'){
                //     this.SubStatusValueSet = element.picklistValueSet;
                // }
                //  Changes commented by arundhati on 2/9/2024
            });
            this.showSpinner = false;
        } else if (error) {
            console.log('Error ', error);
        }
    }

    leadSourceChanged(event) {
        this.leadSourceValue = event.detail.value;
    }
    //  Changes commented by arundhati on 2/9/2024
    // ratingChanged(event){
    //     this.ratingValue = event.detail.value;
    // }
    //  Changes commented by arundhati on 2/9/2024
    ownerTypeChanged(event) {
        this.ownerTypeValue = event.detail.value;
        this.ownerValue = [];
    }

    PreferredLangValueChanged(event) {
        this.PreferredLangValue = event.detail.value;
    }

    ownerChanged(event) {
        this.ownerValue = event.detail.value;
    }

    nationalityChanged(event) {
        this.nationalityValue = event.detail.value;
    }


    leadStatusChanged(event) {
        this.leadStatusValue = event.target.value;
    }


    newOwnerTypeChanged(event) {
        this.newOwnerTypeValue = event.detail.value;
        this.newOwnerId = null;
        this.disableSave = true;
    }

    newOwnerSelected(event) {
        this.newOwnerId = event.detail.value;
        this.disableSave = false;
    }

    handleProjectValue(event) {
        console.log('custom lookup value >> ', JSON.stringify(event.detail.selectedRecord));
        if (event.detail.selectedRecord != null && event.detail.selectedRecord != undefined) {
            this.projectValue = event.detail.selectedRecord.Id;
        }
    }

    handleCampaignValue(event) {
        console.log('custom lookup value >> ', JSON.stringify(event.detail.selectedRecord));
        if (event.detail.selectedRecord != null && event.detail.selectedRecord != undefined) {
            this.campaignValue = event.detail.selectedRecord.Id;
        }
        console.log('Campaign Value >> ', this.campaignValue);

    }

    leadIdValueChange(event) {
        this.leadIdValue = event.detail.value;
    }

    showFilteredLeads() {

        this.isCmpLoadingFirstTime = false;
        this.showSpinner = true;
        this.currentPage = 1;
        this.masterCheckBoxChecked = false;
        var filter = {
            'Leadsource': this.leadSourceValue,
            'Owners': this.ownerValue,
            'Nationality': this.nationalityValue,
            'PreferredLanguage': this.PreferredLangValue,
            'Status': this.leadStatusValue,
            'Project': this.projectValue,
            'LeadId': this.leadIdValue,
            'Campaign': this.campaignValue,
        };

        getFilteredList({ 'filterObj': filter })
            .then((result) => {
                console.log('getFilteredList result =>', result);
                this.leadList = result.map((lead) => {
                    return {
                        ...lead,
                        'OwnerName': lead?.Owner?.Name,
                        'Broker': lead.Agency__c == null ? lead.Unregistered_Broker_Name__c : lead?.Agency__r?.Name,
                        'isChecked': false,
                        'redirectToRecord': '/lightning/r/Lead/' + lead.Id + '/view',
                        'reason': null,
                        'isNotReasonable': false, //lead.Owner?.Name == 'Duplicate Queue' ? false : true,
                    };
                });
                this.showPaginationButtons = this.leadList.length > this.itemsPerPage;
                this.showTable = this.leadList.length > 0;
                this.showSpinner = false;
            }).catch((error) => {
                console.log('Error ', error);
                this.showToastAlert('error', error.body.message);
                this.showSpinner = false;
            });

    }

    clearAppliedFilters() {
        console.log('clearing filters');
        this.leadSourceValue = null;
        this.nationalityValue = null;
        this.countryOfResidenceValue = null;
        this.ownerValue = []; //null;
        this.leadStatusValue = null;
        this.projectValue = null;
        this.leadIdValue = null;
        this.campaignValue = null;
        this.showTable = false;
        this.showSpinner = false;
        this.isCmpLoadingFirstTime = false;
        this.PreferredLangValue = null;
        this.showPaginationButtons = false;

        //this.showFilteredLeads(); //Adarsh | 22-10-2025 | when clearing the filters we should not call the showFilteredLeads method
        let querySelectorValue = this.template.querySelectorAll('c-custom-lookup-l-w-c-component');
        console.log('querySelectorValue', querySelectorValue);
        querySelectorValue.forEach(element => {
            element.clearSelectedValues();
        })

        this.isCmpLoadingFirstTime = true;
        this.showNoRecordsMessage();
    }

    handleNext() {
        try {
            if (this.currentPage < Math.ceil(this.leadList.length / this.itemsPerPage)) {
                this.currentPage++;
                this.disablePrev = false;
            }
            this.disableNext = this.currentPage >= Math.ceil(this.leadList.length / this.itemsPerPage);
        } catch (error) {
            console.log('handle next Leads error', error);
        }
    }

    handlePrevious() {
        if (this.currentPage > 1) {
            this.currentPage--;
            this.disableNext = false;
        }
        this.disablePrev = this.currentPage == 1;
    }

    get paginatedLeadList() {
        try {
            const start = (this.currentPage - 1) * this.itemsPerPage;
            const end = start + this.itemsPerPage;
            return this.leadList.slice(start, end);
        } catch (error) {
            console.log('paginatedLeadList error =>', error);
        }

    }

    get startRecord() {
        console.log('startRecord called');
        return (this.currentPage - 1) * this.itemsPerPage + 1;
    }

    get endRecord() {
        console.log('endRecord called');
        return Math.min(this.currentPage * this.itemsPerPage, this.leadList.length);
    }

    checkboxValueChanged(event) {
        console.log(event.detail.checked);
        console.log(event.target.name);

        if (event.target.name == 'masterCheckbox') {
            this.masterCheckBoxChecked = event.detail.checked;
            this.leadList.forEach((lead) => {
                lead.isChecked = event.detail.checked;
            });
            event.detail.checked ? this.selectedLeadsList = this.leadList : this.selectedLeadsList = [];
        } else {
            let selectedRec = this.leadList.find(item => item.Id == event.target.name);
            selectedRec.isChecked = event.detail.checked;

            let lstCheckedRecs = this.leadList.filter((ele) => {
                return ele.isChecked;
            });
            this.selectedLeadsList = lstCheckedRecs;
            this.masterCheckBoxChecked = lstCheckedRecs.length == 0 ? false : this.masterCheckBoxChecked;

        }
        this.disableReassign = this.selectedLeadsList.length == 0 ? true : false;
    }

    reassignLeadsHandler(event) {
        this.disableReassignment = false;
        this.showReassignmentModal = true;
        this.ra_showPaginationButtons = this.selectedLeadsList.length > this.ra_itemsPerPage;
        this.selectedLeadsList.forEach((lead) => {
            if ((lead.LeadSource == null || lead.LeadSource == '') ||
                (lead.Mobile_Number_Masked__c == null || lead.Mobile_Number_Masked__c == '') ||
                (lead.Mobile_Country_Code__c == null || lead.Mobile_Country_Code__c == '')
            ) {
                this.disableReassignment = true;
            }
        });

    }

    closeModal() {
        this.showReassignmentModal = false;
        this.ra_currentPage = 1;
        this.ra_disableNext = false;
        this.ra_disablePrev = true;

    }

    updateLeads() {
        console.log('Update lead in action');
        let showWarning = this.reassignReason == null || this.reassignReason.trim() == '';
        console.log('showWarning ==>', showWarning);

        if (showWarning) {
            this.showToastAlert('error', 'Reason required');
        } else {
            this.selectedLeadsList.forEach((lead) => {
                lead.reason = this.reassignReason;
                console.log('in loop');
            });
            updateLeadsOwner({ 'lstLeadWrapper': this.selectedLeadsList, 'newOwnerId': this.newOwnerId })
            .then((result) => {
                console.log('check true', result);
                this.selectedLeadsList = null;
                this.newOwnerId = null;
                this.showFilteredLeads();
                this.disableReassign = true;
                this.reassignReason = ''; //For clearing Reason field after successful reassignment
            })
            .catch((error) => {
                console.log('error from ', error);
            });
            this.ra_currentPage = 1;
            this.ra_disableNext = false;
            this.ra_disablePrev = true;
            this.closeModal();
        }
    }


    ra_handleNext() {
        if (this.ra_currentPage < Math.ceil(this.selectedLeadsList.length / this.ra_itemsPerPage)) {
            this.ra_currentPage++;
            this.ra_disablePrev = false;
        }
        this.ra_disableNext = this.ra_currentPage >= Math.ceil(this.selectedLeadsList.length / this.ra_itemsPerPage);
    }

    ra_handlePrevious() {
        if (this.ra_currentPage > 1) {
            this.ra_currentPage--;
            this.ra_disableNext = false;
        }
        this.ra_disablePrev = this.ra_currentPage == 1;
    }

    get ra_paginatedLeadList() {
        console.log('ra_paginatedLeadList called');
        const start = (this.ra_currentPage - 1) * this.ra_itemsPerPage;
        const end = start + this.ra_itemsPerPage;
        return this.selectedLeadsList.slice(start, end);
    }

    get ra_startRecord() {
        console.log('ra_startRecord called');
        return (this.ra_currentPage - 1) * this.ra_itemsPerPage + 1;
    }

    get ra_endRecord() {
        console.log('ra_startRecord called');
        return Math.min(this.ra_currentPage * this.ra_itemsPerPage, this.selectedLeadsList.length);
    }

    get pageSizes() {
        console.log('pageSizes called');
        try {
            const maxRecords = this.leadList.length;
            const validPageSizes = [];
            for (let pageSize = 10; pageSize <= maxRecords; pageSize += 10) {
                validPageSizes.push({ label: String(pageSize), value: pageSize });
            }
            validPageSizes.push({ label: String(this.leadList.length), value: this.leadList.length });
            return validPageSizes;
        } catch (error) {
            console.log('pageSizes ==>', error);
        }


    }

    handlePageSizeChange(event) {
        this.itemsPerPage = parseInt(event.detail.value, 10);
        this.currentPage = 1;
        this.disablePrev = this.currentPage === 1;
        this.disableNext = this.currentPage >= Math.ceil(this.leadList.length / this.itemsPerPage);
    }

    handleReasonChange(event) {
        // var id = event.target.dataset.id;
        // var val = event.target.value.trim() == '' ? null : event.target.value;
        // let lead = this.selectedLeadsList.filter((rec) => rec.Id == id);
        // lead[0].reason = val;
        this.reassignReason = event.target.value.trim() == '' ? null : event.target.value;
        console.log('this.reassignReason ==>', this.reassignReason);
    }

    showToastAlert(type, msg) {
        const evt = new ShowToastEvent({
            title: 'Alert',
            message: msg,
            variant: type,
        });
        this.dispatchEvent(evt);
    }

    handleCancel() {
        this.selectedLeadsList.forEach((lead) => {
            lead.reason = null;
        });
        this.newOwnerTypeValue = 'User';
        this.newOwnerId = null;
        this.disableSave = true;
        this.closeModal();
    }
}