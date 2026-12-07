import { LightningElement, track, wire, api } from 'lwc';
import getOperatingUnits from '@salesforce/apex/DependentPicklistController.getOperatingUnits';
import getProjectsByOperatingUnit from '@salesforce/apex/DependentPicklistController.getProjectsByOperatingUnit';
import updateAgencyRecord from '@salesforce/apex/DependentPicklistController.updateAgencyRecord';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { refreshApex } from '@salesforce/apex';
import { FlowNavigationFinishEvent } from 'lightning/flowSupport';


export default class AgencyDependentPicklist extends LightningElement {
    @api availableActions = [];
    @track operatingUnits = [];
    @track projects = [];
    @track selectedOperatingUnit = '';
    @track selectedOperatingName = '';
    @api recordId;
    isLoading = true;
    @api packageId; // Accepts the package ID as a public property
    @api deploymentId;
    @track showCloseMsg = false;

    columns = [
        { label: 'Project Name', fieldName: 'Name', type: 'text' },
        { label: 'Project Code', fieldName: 'Project_Code__c', type: 'text' }
    ];

    @wire(getOperatingUnits)
    wiredOperatingUnits({ error, data }) {
        if (data) {
            this.operatingUnits = data.map(unit => ({
                label: unit.Name,
                value: unit.Id
            }));
            this.isLoading = false;
        } else if (error) {
            this.isLoading = false;
            this.showToast('Error', 'Error fetching Operating Units', 'error');
        }
    }

    handleOperatingUnitChange(event) {
        debugger
        this.isLoading = true;
        this.selectedOperatingUnit = event.detail.value;
        const selectedUnit = this.operatingUnits.find(unit => unit.value === this.selectedOperatingUnit);
        this.selectedOperatingName = selectedUnit.label;

        this.fetchProjects();
    }

    fetchProjects() {
        debugger
        getProjectsByOperatingUnit({ operatingUnitId: this.selectedOperatingUnit })
            .then(result => {

                this.projects = JSON.parse(JSON.stringify(result));
                this.isLoading = false;
                this.showCloseMsg = false;
            })
            .catch(error => {
                this.isLoading = false;
                this.showToast('Error', 'Error fetching Projects', 'error');
                this.showCloseMsg = false;
            });
    }


    handleSubmit() {
        debugger
        this.isLoading = true;
        var selectedRecords = this.template.querySelector("lightning-datatable").getSelectedRows();
        // console.log('selectedProjects-->', JSON.stringify(selectedRecords))
        try {
            updateAgencyRecord({
                selectedProjects: selectedRecords,
                selectedOperatingUnit: this.selectedOperatingName,
                agencyId: this.recordId
            })
                .then(result => {
                    this.isLoading = false;
                    debugger
                    this.closePopup();
                    // this.refreshRecordView();
                    // this.dispatchEvent(new CloseActionScreenEvent());
                    this.showToast('Success', 'Agency NOC is generated Successfully! Please click on Finish button', 'success');
                    this.showCloseMsg = true;
                })
                .catch(error => {
                    this.isLoading = false;
                    console.log('error==>', error)
                    this.showToast('Error', 'Error Generating Agency NOC', 'error');
                    this.showCloseMsg = false;
                });
        } catch (error) {
            console.log('exceptopn =>', error);
        }
    }

    // refreshRecordView() {
    //     // Refresh the current record view
    //     eval("$A.get('e.force:refreshView').fire();");
    // }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
    closePopup() {
        const navigateFinishEvent = new FlowNavigationFinishEvent();
        this.dispatchEvent(navigateFinishEvent);
    }
}