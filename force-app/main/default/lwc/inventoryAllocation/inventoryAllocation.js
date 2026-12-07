import { LightningElement, wire, track, api } from 'lwc';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getFieldValues from '@salesforce/apex/AllocateInventoryController.getValueSets';
import findBuildingValues from '@salesforce/apex/AllocateInventoryController.findBuildingList';
import findInventory from '@salesforce/apex/AllocateInventoryController.findInventory';
import updateSalesExecutive from '@salesforce/apex/AllocateInventoryController.updateSelectedInventories';
import getOperatingUnits from '@salesforce/apex/AllocateInventoryController.getOperatingUnits';
import markInventoriesUnreleased from '@salesforce/apex/AllocateInventoryController.markInventoriesUnreleased';
import getCountryValues from '@salesforce/apex/AllocateInventoryController.getCountryValues';
import getUserValues from '@salesforce/apex/AllocateInventoryController.getUserValues';
import getBrokerValues from '@salesforce/apex/AllocateInventoryController.getBrokerValues';
// import searchInventory from '@salesforce/apex/AllocateInventoryController.searchInventory';
// import findBuildingList from '@salesforce/apex/AllocateInventoryController.findBuildingList';
import getLoggedInUserRole from '@salesforce/apex/AllocateInventoryController.getLoggedInUserRole';
import updatePublishAllInventories from '@salesforce/apex/AllocateInventoryController.updatePublishAllInventories';
import updatePublishToWebsiteOnInventories from '@salesforce/apex/AllocateInventoryController.updatePublishToWebsiteOnInventories';
import updatePublishSpecificInventories from '@salesforce/apex/AllocateInventoryController.updatePublishSpecificInventories';
import updatePublishSpecificInventoriesWithSales from '@salesforce/apex/AllocateInventoryController.updatePublishSpecificInventoriesWithSales';
import deleteAllValuesFromInventories from '@salesforce/apex/AllocateInventoryController.deleteAllValuesFromInventories';
import getUserOntheBasisOfRolesCountries from '@salesforce/apex/AllocateInventoryController.getUserOntheBasisOfRolesCountries';
import updateMultipleOwnerVisibility from '@salesforce/apex/AllocateInventoryController.updateMultipleOwnerVisibility';
import updateSelectedInventoriesToGeneric from '@salesforce/apex/AllocateInventoryController.updateSelectedInventoriesToGeneric';
import updateSelectedInventoriesToAvailable from '@salesforce/apex/AllocateInventoryController.updateSelectedInventoriesToAvailable';
import updateSelectedInventoriesExtensionDateAndReason from '@salesforce/apex/AllocateInventoryController.updateSelectedInventoriesExtensionDateAndReason'; // mo change
import getUserValuesOfUserPropertyConsultants from '@salesforce/apex/AllocateInventoryController.getUserValuesOfUserPropertyConsultants';
import getUsersByProfiles from '@salesforce/apex/AllocateInventoryController.getUsersByProfiles';
import getUsersByProfilesNamesForRestriction from '@salesforce/apex/AllocateInventoryController.getUsersByProfilesNamesForRestriction';
import checkCurrentUserProfile from '@salesforce/apex/AllocateInventoryController.checkCurrentUserProfile';
import { getObjectInfo, getPicklistValues } from "lightning/uiObjectInfoApi";
import PROJECT_OBJECT from "@salesforce/schema/Project__c";
import COUNTRY_FIELD from "@salesforce/schema/Project__c.Country__c";
import ALLOCATION_HOURS from '@salesforce/label/c.Inventory_Allocation_default_hours';
import getMetadataRecords from '@salesforce/apex/AllocateInventoryController.getMetadataRecords'; //mo
import RESTRICTION_CATEGORY from "@salesforce/schema/Inventory__c.Restriction_Category__c"; // mo


export default class InventoryAllocation extends LightningElement {
    @track projectList = [];
    buildingList;
    project;
    building;
    newOwnerSelected;
    newOwnerId;

    showReleaseButton = false;
    showOtherButton = false;
    showExtentionButton = false;
    showSpinner = true;
    showTable = false;
    showPaginationButtons = false;
    showReassignmentModal = false;
    showDateExtendModal = false;
    currentPage = 1;
    itemsPerPage = 10;
    disablePrev = true;
    disableNext = false;
    disableReassign = true;
    disableExtendDateButton = true;
    @track selectedInventoryList;
    ra_currentPage = 1;
    ra_itemsPerPage = 5;
    ra_disablePrev = true;
    ra_disableNext = false;
    isCmpLoadingFirstTime;
    disableSave = true;
    disableSaveForExtenstion = true; // mo cahnge
    reasonForAssingment; // mo cahnge
    ReasonChangeCategory; // mo change
    ReasonChangeCategoryFilter; // mo change
    isAutoRelease = true;
    @track searchValue = '';
    //showAllButtons = false;

    @track assignments = [
    // { label: 'Generic Assignment', value: 'GenericAssignment' },
    // { label: 'Publish to Website', value: 'webSiteAssignment' },
    { label: 'Sales Team Assignment', value: 'SalesTeamAssignment' },
    { label: 'Broker Assignment', value: 'BrokerAssignment' }];

    @track assignmentss = [{ label: 'Sales Team Assignment', value: 'SalesTeamAssignmentHos' }];

    @track publishDropdowns = [{ label: 'Publish to All', value: 'publishAll' },
    { label: 'Publish to Specific Broker', value: 'specificBroker' },
    { label: 'Publish with Specific Sales Executive', value: 'specificSalesExecutive' }];

    @track columnDetails = [{ 'name': 'Inventory Name', 'css': 'inventoryTable shortWidth' },
    { 'name': 'Unit Code', 'css': 'inventoryTable shortWidth' },
    //{ 'name': 'Last Allocated Date', 'css': 'inventoryTable shortWidth' },
    //{ 'name': 'Building Name', 'css': 'inventoryTable shortWidth' },
    { 'name': 'Floor', 'css': 'inventoryTable shortWidth' },
    { 'name': 'Unit Area', 'css': 'inventoryTable shortWidth' },
    { 'name': 'Bedrooms', 'css': 'inventoryTable shortWidth' },
    { 'name': 'Inventory Status', 'css': 'inventoryTable shortWidth' },
    { 'name': 'Unit Type', 'css': 'inventoryTable shortWidth' },
    { 'name': 'Sales Person', 'css': 'inventoryTable shortWidth' },
    //{ 'name': 'Inventory Owner', 'css': 'inventoryTable shortWidth' },
    { 'name': 'Publish to Broker', 'css': 'inventoryTable shortWidth' },
    //{ 'name': 'Publish to Website', 'css': 'inventoryTable shortWidth' },
    { 'name': 'Broker Name', 'css': 'inventoryTable shortWidth' },
    { 'name': 'Restricted Reason', 'css': 'inventoryTable shortWidth' },
        //{'name': 'View Inventory' , 'css': 'inventoryTable shortWidth'}
    ];

    @track invStatusList = [
        { label: 'None', value: null },
        { label: 'Unreleased', value: 'Unreleased' },
        { label: 'Retired', value: 'Retired' }, // mo change
        { label: 'Restricted', value: 'Restricted' },
        { label: 'Available', value: 'Available' },
        { label: 'Assigned', value: 'Assigned' }, // mo change
        { label: 'Cancelled Bin', value: 'Cancelled Bin' },

    ];
    invStatus = null; // mo change
    showDateExtendModal = false; //mo change
    isGenericInventoryQueue = false;
    @track operatingUnits = [];
    accountRecordTypeId;
    countryValues = [];
    reasonCategoryValues = []; //mo
    userRoleHeadOfSales = false;
    userRolesToShowView = false;
    @wire(getObjectInfo, { objectApiName: PROJECT_OBJECT })
    results({ error, data }) {
        if (data) {
            this.accountRecordTypeId = data.defaultRecordTypeId;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.accountRecordTypeId = undefined;
        }
    }
    loggedUserRole;
    @wire(getLoggedInUserRole, {})
    results({ error, data }) {
        if (data) {
            console.log('data for user ', JSON.stringify(data));
            this.loggedUserRole = data;

            if (this.loggedUserRole.includes('Head of Sales')) {
                this.userRoleHeadOfSales = true;
            }
        }
    }

    @wire(getPicklistValues, { recordTypeId: "$accountRecordTypeId", fieldApiName: COUNTRY_FIELD })
    picklistResults({ error, data }) {
        if (data) {
            this.countryValues = data.values;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.countryValues = undefined;
        }
    }

    @wire(getPicklistValues, { recordTypeId: "012000000000000AAA", fieldApiName: RESTRICTION_CATEGORY })
    picklistResults({ error, data }) {
        if (data) {
            this.reasonCategoryValues = data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.reasonCategoryValues = undefined;
        }
    }

    

    @wire(getFieldValues, { operatingUnit: null, country: null })
    projectResult({ error, data }) {
        if (data) {
            console.log('project result on load > ', JSON.stringify(this.projectList));
            data.forEach(element => {
                if (element.fieldLabel == 'Project') {
                    this.projectList = element.picklistValueSet;
                }
            });
            this.showSpinner = true;
            this.preparedInventoryListHandler();
        } else if (error) {
            this.error = error;
            this.projectList = undefined;
            this.showSpinner = false;
        }
    }

    // countryValue;
    // handleCountryChange(event){
    //     this.showSpinner = true;
    //     this.countryValue = event.target.value;
    //     let checkOperatingUnit = this.selectedUnit != null ? this.selectedUnit : null;
    //     getFieldValues({operatingUnit : checkOperatingUnit ,country : this.countryValue })
    //         .then((result) => {
    //             result.forEach(element => {
    //                 if(element.fieldLabel == 'Project'){
    //                     this.projectList = element.picklistValueSet;
    //                 }
    //             });
    //         })
    //         .catch((error) => {
    //         this.error = error;
    //         });
    //     this.showSpinner = false;
    // }

    selectedUnit;
    @wire(getOperatingUnits)
    getOperatingUnits({ error, data }) {
        if (data) {
            console.log('assignments ', JSON.stringify(this.assignments));
            data.forEach(element => {
                if (element.fieldLabel == 'OpratinngUnits') {
                    this.operatingUnits = element.picklistValueSet;
                }
            });
            this.showSpinner = false;
        } else if (error) {
            console.log('Error ::::: ', error);
        }
    }

    // handleUnitsChange(event){
    //     this.showSpinner = true;
    //     console.log('selected unit > ',event.target.value);
    //     this.selectedUnit = event.target.value;
    //     let checkCountry = this.countryValue != null ? this.countryValue : null;
    //     getFieldValues({operatingUnit : this.selectedUnit ,country : checkCountry })
    //         .then((result) => {
    //             result.forEach(element => {
    //                 if(element.fieldLabel == 'Project'){
    //                     this.projectList = element.picklistValueSet;
    //                 }
    //             });
    //         })
    //         .catch((error) => {
    //         this.error = error;
    //         });
    //     this.showSpinner = false;
    //     }

    @track rolesDropdown = [{ label: 'None', value: 'None' },
    { label: 'Sales Managers', value: 'Sales Managers' },
    { label: 'Sales Directors', value: 'Sales Directors' },
    { label: 'Property Consultants', value: 'Property Consultants' }];

    showUsersList = false;
    @track isNotSalesVP = true;
    showCountryList = false;
    newCountryValues = [];
    selectedAssignment;
    showRolesDropdown = false;
    hosUserDropdown = false;
    showRolesnCountry = false;
    ShowCategoryFilter = false;
    showUsersListForSalesTeam = false;
    @track countryPicklistValues = [];

    //@track rolesDropdown = [];
    handleAssignmentChange(event) {
        this.selectedAssignment = event.target.value;
        if (event.target.value == 'SalesTeamAssignmentHos') {
            if (this.loggedUserRole.includes('Head of Sales')) {
                this.showRolesDropdown = true;
                this.showRolesnCountry = true;
                this.showCountryList = true;
                this.showUsersList = false;
                this.showUsersListForSalesTeam = false;
                // getRoleValues({})
                // .then((result) => {
                //     result.forEach(element => {
                //         if(element.fieldLabel == 'role'){
                //             this.rolesDropdown = element.picklistValueSet;
                //         }
                //     });
                // })
                // .catch((error) => {
                // this.error = error;
                // });

                getCountryValues({})
                    .then((result) => {
                        console.log('selected assignments > ', JSON.stringify(result));
                        result.forEach(element => {
                            if (element.fieldLabel == 'Country') {
                                this.countryPicklistValues = element.picklistValueSet;
                            }
                        });
                    })
                    .catch((error) => {
                        this.error = error;
                    });
            }
        }
        else if (event.target.value == 'BrokerAssignment') {
            this.showPublishDropdowns = true;
            this.showCountryList = false;
            this.showUsersList = false;
            this.showBroker = false;
            this.showRolesnCountry = false;
            this.showUsersListForSalesTeam = false;
        }
        else if (event.target.value == 'SalesTeamAssignment') {
            this.showCountryList = false;
            this.showUsersList = false;
            this.showBroker = false;
            this.showPublishDropdowns = false;
            this.showRolesnCountry = false;
            this.showUsersListForSalesTeam = true;
            this.fetchUsersForSalesTeam();
            getCountryValues({})
                .then((result) => {
                    result.forEach(element => {
                        if (element.fieldLabel == 'Country') {
                            this.countryPicklistValues = element.picklistValueSet;
                        }
                    });
                })
                .catch((error) => {
                    this.error = error;
                });
        }
        else if (event.target.value == 'webSiteAssignment') {
            console.log('webSiteAssignment ');

        }
        else {
            this.showUsersList = false;
            this.showCountryList = false;
            this.showBroker = false;
            this.showPublishDropdowns = false;
        }
        this.disableSave = false;
    }

    fetchUsersForSalesTeam() {
        getUsersByProfiles()
            .then((result) => {
                this.userValueSetForSalesTeam = result.map(user => {
                    return { label: user.label, value: user.value };
                });
            })
            .catch((error) => {
                this.error = error;
                console.error('Error fetching users:', error);
                this.userValueSetForSalesTeam = [];
            });
    }

    handleNewOwnerSelection(event) {
        this.newOwnerId = event.target.value;
        this.disableSave = false;
        console.log('Selected User ID:', this.newOwnerId);
    }

    /* 
        Method : genericInventoryQueueCheckHandler()
        Added by : Rahul Salunke
        Created date : 28-6-24
        Desc : Display inventories with generic inventory queue
    */
    genericInventoryQueueCheckHandler(event) {
        this.isGenericInventoryQueue = event.target.checked;
        console.log('this.isGenericInventoryQueue ==> ', this.isGenericInventoryQueue);
    }
    selectedRole;
    @track userValueSetForHos = [];
    onSelectRoles(event) {
        this.selectedRole = event.target.value;
        getUserOntheBasisOfRolesCountries({ 'role': this.selectedRole, 'country': this.selectedNewCountry })
            .then((result) => {
                result.forEach(element => {
                    if (element.fieldLabel == 'userRole') {
                        this.showUsersList = true;
                        this.userValueSetForHos = element.picklistValueSet;
                    }
                });
            })
            .catch((error) => {
                this.error = error;
                this.userValueSetForHos = [];
            });
    }
    selectedNewCountry;
    selectedNewCountry1 = [];
    onMultipleCountrySelection(event) {
        this.selectedNewCountry = event.detail.value;
        this.selectedNewCountry1 = event.detail.value;
        //this.selectedNewCountry.push(...selectedCountry);
        console.log('selected countries > ', this.selectedNewCountry);
        var temp = this.selectedNewCountry;
        if (this.selectedAssignment == 'SalesTeamAssignmentHos') {
            getUserOntheBasisOfRolesCountries({ 'role': this.selectedRole, 'country': this.selectedNewCountry1 })
                .then((result) => {
                    result.forEach(element => {
                        if (element.fieldLabel == 'userRole') {
                            this.showUsersList = true;
                            this.userValueSetForHos = element.picklistValueSet;
                        }
                    });
                })
                .catch((error) => {
                    this.error = error;
                    this.userValueSetForHos = [];
                });
        }
    }

    selectedSingleCountry;
    userValueSet;
    onCountrySelection(event) {
        this.selectedSingleCountry = event.target.value;
        console.log('this.selectedSingleCountry > ', this.selectedSingleCountry);
        getUserValues({ 'userRole': this.selectedSingleCountry })
            .then((result) => {
                console.log('result > ', JSON.stringify(result));
                result.forEach(element => {
                    if (element.fieldLabel == 'HeadofSales') {
                        this.showUsersList = false;
                        this.userValueSetForSalesTeam = element.picklistValueSet;
                    }
                });
            })
            .catch((error) => {
                this.error = error;
                this.userValueSetForSalesTeam = null;
            });

    }
    selectedPublishValues;
    selectedBrokerValues;
    showBroker = false;
    @track brokerValues = [];
    @track inventoryIds = [];
    onSelectPublish(event) {
        this.selectedPublishValues = event.target.value;
        if (event.target.value == 'specificBroker') {
            console.log('selected > ', event.target.value);
            this.showBroker = true;
            this.showUsersList = false;
            this.showUsersListForSalesTeam = false;
            // getBrokerValues({})
            // .then((result) => {
            //     result.forEach(element => {
            //         if(element.fieldLabel == 'broker'){
            //             this.showBroker = true;
            //             this.showUsersList = false;
            //             this.showUsersListForSalesTeam = false;
            //             this.brokerValues = element.picklistValueSet;
            //         }
            //     });
            // })
            // .catch((error) => {
            // this.error = error;
            // });
        }
        else if (event.target.value == 'publishAll') {
            this.showBroker = false;
            this.showUsersList = false;
            this.showUsersListForSalesTeam = false;
        }
        else if (event.target.value == 'specificSalesExecutive') {
            this.showUsersList = true;
            this.showBroker = true;
            this.showUsersListForSalesTeam = false;
            // getBrokerValues({})
            // .then((result) => {
            //     result.forEach(element => {
            //         if(element.fieldLabel == 'broker'){
            //             this.showBroker = true;
            //             this.brokerValues = element.picklistValueSet;
            //             this.showUsersListForSalesTeam = false;
            //         }
            //     });
            // })
            // .catch((error) => {
            // this.error = error;
            // });
        }
    }
    @track multipleOwnerValues = [];
    onMultipleOwnerSelection(event) {
        this.multipleOwnerValues = event.detail.value;
    }

    onBrokerSelection(event) {
        this.selectedBrokerValues = (JSON.stringify(event.detail.selectedRecord) != undefined && JSON.stringify(event.detail.selectedRecord) != '') ? event.detail.selectedRecord.Id : '';
        console.log('selectedBrokerValues > ', this.selectedBrokerValues);
        //this.selectedBrokerValues = event.target.value;
    }

    @track inventoryList = [];
    @track inventoryListSearchedBackup = [];
    userValueSetForSalesTeam;
    userValueSetForRestrictionUser;
    dateMetaDataRecords = [];
    @wire(getUserValuesOfUserPropertyConsultants)
    getPropertyContasults({ error, data }) {
        if (data) {
            console.log('Data ::::: ', JSON.stringify(data));
            data.forEach(element => {
                if (element.fieldLabel == 'propertyConsultants') {
                    this.userValueSet = element.picklistValueSet;
                }
            });
            this.showSpinner = false;
        } else if (error) {
            console.log('Error ::::: ', error);
        }
    }

    get showNoRecordsMessage() {
        console.log('List length ', this.inventoryList.length);
        if (this.isCmpLoadingFirstTime) {
            return false;
        }
        if (this.inventoryList.length > 0) {
            return false;
        } else {
            return true;
        }
    }

    constructor() {
        super();
        console.log('In Constructor ::::: ');
    }

    connectedCallback() {
        this.isCmpLoadingFirstTime = true;
        this.invStatus = null;
        checkCurrentUserProfile()
        .then(result=>{
            this.isNotSalesVP = result == true ? false : true;
            this.isNotSalesVP = false; //FOR TESTING
        }) .catch(error=>{
            console.log('error with checkCurrentUserProfile ==>',error)
        })
        this.setRelevantButtonBooleans(this.invStatus);
        getMetadataRecords()
        .then(result=>{
            this.dateMetaDataRecords = result;
            console.log('metadata-->'+JSON.stringify(this.dateMetaDataRecords));
            
        }) .catch(error=>{
            console.log('error with getMetadataRecords ==>',error)
        })
        console.log('In Connected Callback ::::: ');
    }

    disconnectedCallback() {
        console.log('IN Disconnected Callback ::::: ');
    }

    renderedCallback() {
        //debugger;
        console.log('IN Rendered Callback ::::: ');
    }

    handleProjectChange(event) {
        this.project = event.detail.value;
        console.log('this.project ::::: ' + this.project);
        findBuildingValues({ projectId: this.project })
            .then((result) => {
                this.buildingList = result;
                console.log('result ::::: ' + result);
            })
            .catch((error) => {
                console.log('error ::::: ', error);
            });
    }

    handleBuildingChange(event) {
        this.building = event.detail.value;
        console.log('this.building ::::: ' + this.building);
    }
    showUnreleasedButton = false;
    handleInvStatusChange(event) {
        this.invStatus = event.detail.value;
        if(this.invStatus == 'Restricted'){
            this.ShowCategoryFilter = true;
        }
        else this.ShowCategoryFilter = false;

        this.setRelevantButtonBooleans(this.invStatus);
        this.searchInventoryChangeHandler({ target: { value: this.searchValue } }); // Trigger search with updated filters
        if (this.invStatus == 'Available') {
            this.showUnreleasedButton = true;
            //this.showExtentionButton = true;//mo change
        }
        else if (this.invStatus == 'Unreleased') {
            this.showUnreleasedButton = false;
            this.showOtherButton = false;
            this.showReleaseButton = true;
            //this.showExtentionButton = false;//mo change
        }
        else if(this.invStatus == 'Assigned'){//mo change
            //this.showExtentionButton = true;
            this.showOtherButton = true;
        }//mo change
        else {
            this.showUnreleasedButton = false;
            //this.showExtentionButton = false; //mo change
        }
    }

    unreleasedHandler(event) {
        var selInventoryList = this.selectedInventoryList.map((inventory) => {
            return {
                'Id': inventory.Id
            };
        });

        markInventoriesUnreleased({ 'Ids': selInventoryList })
            .then((result) => {
                console.log('unrelease result', result);
                if (result == 'success') {
                    console.log('published ');
                    this.showToastAlert('success', 'Inventory Unrelease successful');
                    this.showInventory();
                    this.disableReassign = true;
                    this.disableExtendDateButton =true;
                    this.showSpinner = false;
                }
                else {
                    this.showToastAlert('error', 'Please select Inventories to update.');
                }
            });

    }

    setRelevantButtonBooleans(invStat) {
        if (invStat == 'Restricted' || invStat == 'Cancelled Bin') {
            this.showReleaseButton = true;
            this.showOtherButton = false;
        } else if (invStat == 'Available') {
            this.showOtherButton = true;
            this.showReleaseButton = false;
        }
    }

    showInventory() {
        this.componentReload = true;
        this.isCmpLoadingFirstTime = false;
        this.showSpinner = true;
        this.disableReassign = true;
        this.disableExtendDateButton = true;
        this.masterCheckBoxChecked = false;
        this.itemsPerPage = 10;
        this.currentPage = 1;
        this.disablePrev = true;
        this.disableNext = false;
        if (this.invStatus == 'Available') {
            this.showUnreleasedButton = true;
        }
        if (this.invStatus == 'Assigned') {
            this.showExtentionButton = true;
        }
        else{
            this.showExtentionButton = false;
        }
        /* 
            Method : preparedInventoryListHandler()
            Added by : Rahul Salunke
            Created date : 28-6-24
            Desc : seperated this method to prepare inventoryList
        */
        this.preparedInventoryListHandler();
        //remove project not null check and commented below code
        /* if(this.project =='' ||  this.project == undefined){
            this.showToastAlert('error', 'Please select a Project ');
            this.showSpinner = false;
        }
        else{
            this.preparedInventoryListHandler();
        } */

    }
    preparedInventoryListHandler() {
        console.log('inside preparedInventoryListHandler method ==>' + this.ReasonChangeCategoryFilter);
        var filter = {
            'Project': this.project,
            'Building': this.building,
            'InvStatus': this.invStatus,
            'isGenericInv': this.isGenericInventoryQueue,
            'RestrictionCategory' : this.ReasonChangeCategoryFilter
        };

        findInventory({ filterRec: filter })
            .then((result) => {
                this.inventoryList = result.map((inventory) => {
                    console.log('result > ', inventory.Last_Allocated_Date__c);
                    return {
                        ...inventory,
                        'isChecked': false,
                        'redirectToRecord': '/lightning/r/Inventory__c/' + inventory.Id + '/view',
                        'SalesExecutive': (inventory.User__c != undefined && inventory.User__c != null) ? inventory.User__r.Name : '',
                        'BuildingName': (inventory.Building__c != undefined && inventory.Building__c != null) ? inventory.Building__r.Name : '',
                        'FloorName': (inventory.Floor__c != undefined && inventory.Floor__c != null) ? inventory.Floor__r.Name : '',
                        'OwnerName': (inventory.OwnerId != undefined && inventory.OwnerId != null) ? inventory.Owner.Name : '',
                        'BrokerName': (inventory.Broker_Name__c != undefined && inventory.Broker_Name__c != null) ? inventory.Broker_Name__r.Name : '',
                    };
                });

                this.showPaginationButtons = this.inventoryList.length > this.itemsPerPage;
                this.inventoryListSearchedBackup = (this.inventoryList.length > 0) ? this.inventoryList : [];
                this.showTable = this.inventoryList.length > 0;
                this.showSpinner = false;
                console.log('this.inventoryListSearchedBackup ==> ', JSON.stringify(this.inventoryListSearchedBackup));
            }).catch((error) => {
                console.log('Error Occurred ::::: ' + error.message);
                this.showSpinner = false;
            });

    }
    searchInventoryChangeHandler(event) {
        console.log('searched value is ==> ', event.target.value);
        this.searchValue = event.target.value;
        this.currentPage = 1;
        this.disablePrev = true;
        this.disableNext = false;
        try {
            this.inventoryList = this.inventoryListSearchedBackup.filter((inventory) => {
                if ((inventory.Unit_Name__c != undefined && inventory.Unit_Name__c.toUpperCase().includes(event.target.value.toUpperCase())) || ( inventory.Unit_Name__c != undefined && inventory.Name.toUpperCase().includes(event.target.value.toUpperCase()))) {
                    return inventory;
                }
            });
            this.showPaginationButtons = this.inventoryList.length > this.itemsPerPage;
            this.showTable = this.inventoryList.length > 0;
        } catch (error) {
            console.log('error ==> ', error.message);
        }
    }


    // }

    // searchInventoryChangeHandler(event) {
    //     this.searchValue = event.target.value;
    //     if (this.searchValue && this.searchValue.trim().length > 0) {
    //         this.showSpinner = true;
    
    //         searchInventory({ 
    //             searchText: this.searchValue, 
    //             projectId: this.project 
    //         })
    //             .then(result => {
    //                 this.inventoryList = result.map(inventory => ({
    //                     ...inventory,
    //                     isChecked: false,
    //                     redirectToRecord: `/lightning/r/Inventory__c/${inventory.Id}/view`
    //                 }));
    //                 this.showPaginationButtons = this.inventoryList.length > this.itemsPerPage;
    //                 this.showTable = this.inventoryList.length > 0;
    //                 this.showSpinner = false;
    //             })
    //             .catch(error => {
    //                 console.error('Error fetching inventory:', error);
    //                 this.showSpinner = false;
    //             });
    //     } else {
    //         // Handle case where search is cleared
    //         this.inventoryList = this.inventoryListSearchedBackup;
    //         this.showTable = this.inventoryList.length > 0;
    //         this.showPaginationButtons = this.inventoryList.length > this.itemsPerPage;
    //     }
    // }

    // searchInventoryChangeHandler(event) {
    //     this.searchValue = event.target.value;
    //     if (this.searchValue && this.searchValue.trim().length > 0) {
    //         this.showSpinner = true;
    
    //         searchInventory({ 
    //             searchText: this.searchValue, 
    //             projectId: this.project, 
    //             inventoryStatus: this.invStatus 
    //         })
    //             .then(result => {
    //                 this.inventoryList = result.map(inventory => ({
    //                     ...inventory,
    //                     isChecked: false,
    //                     redirectToRecord: `/lightning/r/Inventory__c/${inventory.Id}/view`
    //                 }));
    //                 this.showPaginationButtons = this.inventoryList.length > this.itemsPerPage;
    //                 this.showTable = this.inventoryList.length > 0;
    //                 this.showSpinner = false;
    //             })
    //             .catch(error => {
    //                 console.error('Error fetching inventory:', error);
    //                 this.showSpinner = false;
    //             });
    //     } else {
    //         // Handle case where search is cleared
    //         this.inventoryList = this.inventoryListSearchedBackup;
    //         this.showTable = this.inventoryList.length > 0;
    //         this.showPaginationButtons = this.inventoryList.length > this.itemsPerPage;
    //     }
    // }


    // handleProjectChange(event) {
    //     this.project = event.detail.value; // Update selected project
    //     this.buildingList = []; // Clear building list
    //     this.showSpinner = true;
    
    //     findBuildingList({ projectId: this.project })
    //         .then(result => {
    //             this.buildingList = result.map(building => ({
    //                 label: building.label,
    //                 value: building.value
    //             }));
    //             this.showSpinner = false;
    //         })
    //         .catch(error => {
    //             console.error('Error fetching buildings:', error);
    //             this.showSpinner = false;
    //         });
    // }

    clearAppliedFilters() {
        this.showSpinner = true;
        this.project = null;
        this.building = null;
        this.invStatus = null;
        this.selectedUnit = null;
        this.searchValue = '';
        this.countryValue = null;
        this.showPaginationButtons = false;
        this.isGenericInventoryQueue = false;
        this.RestrictionCategory = null;
        this.ShowCategoryFilter = false;
        getFieldValues({ 'operatingUnit': null, 'country': null }).then((result) => {
            console.log('project result on load > ', JSON.stringify(this.projectList));
            result.forEach(element => {
                if (element.fieldLabel == 'Project') {
                    this.projectList = element.picklistValueSet;
                }
            });
            this.preparedInventoryListHandler();
        }).catch(error => {
            console.log('error at clearAppliedFilters ==> ', error);
            this.showSpinner = false;
        });
        this.inventoryList = [];
        this.selectedInventoryList = [];
        this.showTable = false;
    }




    handleNext() {
        if (this.currentPage < Math.ceil(this.inventoryList.length / this.itemsPerPage)) {
            this.currentPage++;
            this.disablePrev = false;
        }
        this.disableNext = this.currentPage >= Math.ceil(this.inventoryList.length / this.itemsPerPage);
    }

    handlePrevious() {
        if (this.currentPage > 1) {
            this.currentPage--;
            this.disableNext = false;
        }
        this.disablePrev = this.currentPage == 1;
    }

    get paginatedInventoryList() {
        const start = (this.currentPage - 1) * this.itemsPerPage;
        const end = start + this.itemsPerPage;
        return this.inventoryList.slice(start, end);
    }


    get startRecord() {
        return (this.currentPage - 1) * this.itemsPerPage + 1;
    }

    get endRecord() {
        return Math.min(this.currentPage * this.itemsPerPage, this.inventoryList.length);
    }

    get pageSizes() {
        const maxRecords = this.inventoryList.length;
        const validPageSizes = [];
        for (let pageSize = 10; pageSize <= maxRecords; pageSize += 10) {
            validPageSizes.push({ label: String(pageSize), value: pageSize });
        }
        validPageSizes.push({ label: String('All'), value: this.inventoryList.length });
        return validPageSizes;
    }

    handlePageSizeChange(event) {
        console.log('Inside handlePageSizeChange :::::');
        this.itemsPerPage = parseInt(event.detail.value, 10);
        this.currentPage = 1;
        this.disablePrev = this.currentPage === 1;
        this.disableNext = this.currentPage >= Math.ceil(this.inventoryList.length / this.itemsPerPage);
    }

    checkboxValueChanged(event) {
        if (event.target.name == 'masterCheckbox') {
            this.masterCheckBoxChecked = event.detail.checked;
            this.inventoryList.forEach((inventory) => {
                inventory.isChecked = event.detail.checked;
            });
            event.detail.checked ? this.selectedInventoryList = this.inventoryList : this.selectedInventoryList = [];
        }
        else {
            let selectedRec = this.inventoryList.find(item => item.Id == event.target.name);
            selectedRec.isChecked = event.detail.checked;
            let lstCheckedRecs = this.inventoryList.filter((ele) => {
                return ele.isChecked;
            });
            this.selectedInventoryList = lstCheckedRecs;
            this.masterCheckBoxChecked = lstCheckedRecs.length == 0 ? false : this.masterCheckBoxChecked;
            //     try{
            //         this.inventoryList.filter((ele)=>{
            //             if(ele.Id == event.target.name){
            //                 ele.isChecked = event.target.checked;
            //             }
            //             return ele;
            //         });
            //     } 
            //     catch(e){
            //         console.log('error > ',e.message);
            //     }

            // }        
            // console.log('inventoryList > ',JSON.stringify(this.inventoryList));
        }
        console.log('selectedRec > ', JSON.stringify(this.selectedInventoryList));
        this.disableReassign = this.selectedInventoryList.length == 0 ? true : false;
        this.disableExtendDateButton = this.selectedInventoryList.length == 0 ? true : false;
    }


    genericCheckboxValueChanged(event) {
        console.log('called checkbox ', event.target.checked);
        this.selectedInventoryList.filter((ele) => {
            if (ele.Id == event.target.name) {
                ele.Generic_Inventory__c = event.target.checked;
            }
            return ele;
        });

        console.log(' genericCheckboxValueChanged ::: ', JSON.stringify(this.selectedInventoryList));
    }

    @track startDatetime;
    @track endDatetime;
    endDatetimePopUp;
    endDatetimeRestricted;
    endDateChangeReason;
    allocateInventoryHandler(event) {
        this.showReassignmentModal = true;
        this.ra_showPaginationButtons = this.selectedInventoryList.length > this.ra_itemsPerPage;
        const now = new Date();
        this.startDatetime = now.toISOString();

        let defaultHours;
        if(this.dateMetaDataRecords){
            this.dateMetaDataRecords.forEach(record => {
                if (record.DeveloperName === 'Assigned') {
                    defaultHours = record.hours__c;
                }
            });
        }
        
        const twoDaysLater = new Date(now.getTime() + defaultHours * 60 * 60 * 1000); // 48 hours later
        this.endDatetime = twoDaysLater.toISOString();
    }

    handleStartDateChange(event) {
        this.startDatetime = event.target.value;
    }

    handleEndDateChange(event) {
        this.endDatetime = event.target.value;
    }

    ra_handleNext() {
        if (this.ra_currentPage < Math.ceil(this.selectedInventoryList.length / this.ra_itemsPerPage)) {
            this.ra_currentPage++;
            this.ra_disablePrev = false;
        }
        this.ra_disableNext = this.ra_currentPage >= Math.ceil(this.selectedInventoryList.length / this.ra_itemsPerPage);
    }

    ra_handlePrevious() {
        if (this.ra_currentPage > 1) {
            this.ra_currentPage--;
            this.ra_disableNext = false;
        }
        this.ra_disablePrev = this.ra_currentPage == 1;
    }

    get ra_paginatedInventoryList() {
        const start = (this.ra_currentPage - 1) * this.ra_itemsPerPage;
        const end = start + this.ra_itemsPerPage;
        return this.selectedInventoryList.slice(start, end);
    }

    get ra_startRecord() {
        return (this.ra_currentPage - 1) * this.ra_itemsPerPage + 1;
    }

    get ra_endRecord() {
        return Math.min(this.ra_currentPage * this.ra_itemsPerPage, this.selectedInventoryList.length);
    }

    closeModal() {
        this.showReassignmentModal = false;
        this.showDateExtendModal = false;
        this.ra_currentPage = 1;
        this.ra_disableNext = false;
        this.ra_disablePrev = true;

    }

    showToastAlert(type, msg) {
        const evt = new ShowToastEvent({
            message: msg,
            variant: type,
        });
        this.dispatchEvent(evt);
    }

    handleCancel() {
        this.newOwnerTypeValue = 'User';
        this.newOwnerId = null;
        this.disableSave = true;
        this.showUsersList = false;
        this.showBroker = false;
        this.showPublishDropdowns = false;
        this.showCountryList = false;
        this.showRolesnCountry = false;
        this.showRestrictReasonPopup = false;
        this.closeModal();
    }

    updateInventoryRecords() {
        var selInventoryList = this.selectedInventoryList.map((inventory) => {
            return {
                'Id': inventory.Id
            };
        });
        console.log("selInventoryList ==>", selInventoryList);
        let dates = {
            'startDatetime': this.startDatetime,
            'endDatetime': this.endDatetime
        };

        console.log('dates: ', dates);
        if (this.selectedPublishValues == 'publishAll') {
            this.inventoryIds = [...selInventoryList];
            updatePublishAllInventories({ 'Ids': selInventoryList})
                .then((result) => {
                    if (result == 'success') {
                        console.log('published ');
                        this.showToastAlert('success', 'Inventory allocation successful');
                        this.showInventory();
                        this.disableReassign = true;
                        this.disableExtendDateButton = true;
                        this.showSpinner = false;
                    }
                });
        }
        if (this.selectedPublishValues == 'specificBroker') {
            if (this.selectedBrokerValues != '' && this.selectedBrokerValues != undefined) {
                updatePublishSpecificInventories({ 'Ids': selInventoryList, 'broker': this.selectedBrokerValues})
                    .then((result) => {
                        if (result == 'success') {
                            console.log('published ');
                            this.showToastAlert('success', 'Inventory allocation successful');
                            this.showInventory();
                            this.disableReassign = true;
                            this.disableExtendDateButton = true;
                            this.showSpinner = false;
                        } else {
                            // console.log('result ',result);
                            // console.log('error publishing...',result.substring(result.indexOf(','),result.length-2));
                            // if(result.includes('failed')){
                            //     this.showToastAlert('error','Selected Broker does not have a User associated.')
                            //     //this.showToastAlert('error',result.substring(result.indexOf(':'),result.length-2));
                            // }
                            // else{
                            this.showToastAlert('error', 'Selected Broker does not have a User associated.');
                            //}
                            this.showInventory();
                            this.disableReassign = true;
                            this.disableExtendDateButton = true;
                            this.showSpinner = false;
                        }
                    });
            }
        }
        if (this.selectedPublishValues == 'specificSalesExecutive') {
            console.log('selectedBrokerValues > ', this.selectedBrokerValues);
            console.log('newOwnerId > ', this.newOwnerId);
            if (this.selectedBrokerValues != '' && this.selectedBrokerValues != undefined && this.newOwnerId != '' && this.newOwnerId != null) {
                updatePublishSpecificInventoriesWithSales({ 'Ids': selInventoryList, 'broker': this.selectedBrokerValues, 'user': this.newOwnerId, 'dates': dates })
                    .then((result) => {
                        if (result == 'success') {
                            console.log('published ');
                            this.showToastAlert('success', 'Inventory allocation successful');
                            this.showInventory();
                            this.disableReassign = true;
                            this.disableExtendDateButton = true;
                            this.showSpinner = false;
                        }
                        else {
                            this.showToastAlert('error', 'Please select Inventories to update.');
                        }
                    });
            }
        }
        console.log("this.multipleOwnerValues ==>", this.multipleOwnerValues);
        if (this.selectedAssignment == 'SalesTeamAssignmentHos' && this.multipleOwnerValues.length > 0) {
            updateMultipleOwnerVisibility({ 'Ids': selInventoryList, 'userIds': this.multipleOwnerValues, 'dates': dates })
                .then((result) => {
                    if (result == 'success') {
                        console.log('published ');
                        this.showToastAlert('success', 'Inventory allocation successful');
                        this.showInventory();
                        this.disableReassign = true;
                        this.disableExtendDateButton = true;
                        this.showSpinner = false;
                    } else {
                        this.showToastAlert('error', 'Please select Inventories to update.');
                    }
                });
        }
        this.showSpinner = true;
        console.log('selectedInventoryList ::::: ' + JSON.stringify(this.selectedInventoryList));
        console.log('assignment values ', this.selectedAssignment);
        var selInventoryList = this.selectedInventoryList.map((inventory) => {
            return {
                'Id': inventory.Id,
                'SalesExecutive': inventory.User__c
            };
        });
        if (this.selectedAssignment == 'SalesTeamAssignment' || this.selectedAssignment == 'GenericAssignment') {
            //mo change
            if(this.selectedAssignment == 'SalesTeamAssignment' && !this.reasonForAssingment){
                this.showToastAlert('error', 'Please Enter the Reason For Assignment');
                return;
            }
            else if(this.endDatetime < this.startDatetime){
                this.showToastAlert('error', 'End Date cannot be in the past.');
                return;
            }
            //mo change
            console.log('newOwnerIdd > ', this.newOwnerId);
            updateSalesExecutive({ 'inventoryWrapperList': selInventoryList, 'salesExecutive': this.newOwnerId, 'assignment': this.selectedAssignment, 'dates': dates ,
                isAutoReleased : this.isAutoRelease, reasonForAssignment : this.reasonForAssingment
            })
                .then((result) => {
                    console.log('check result', result, result == 'error');
                    if (result == 'success') {
                        this.selectedInventoryList = null;
                        this.newOwnerSelected = null;
                        this.showInventory();
                        this.disableReassign = true;
                        this.disableExtendDateButton = true;
                        this.showSpinner = false;
                        console.log('After Success ::::: ' + result);
                        this.showToastAlert('success', 'Inventory allocation successful');
                    } else {
                        console.log('Error > ', result);
                        this.showSpinner = false;
                        this.showInventory();
                        this.showToastAlert('error', 'Inventory allocation unsuccessful');
                    }
                }
                ).catch((error) => {
                    console.log('error from ', error);
                });
        }
        if (this.selectedAssignment == 'webSiteAssignment') {
            updatePublishToWebsiteOnInventories({ 'Ids': selInventoryList})
                .then((result) => {
                    if (result == 'success') {
                        console.log('published ');
                        this.showToastAlert('success', 'Inventories are published.');
                        this.showInventory();
                        this.disableReassign = true;
                        this.disableExtendDateButton = true;
                        this.showSpinner = false;
                    }
                    else {
                        this.showToastAlert('error', 'Please select Inventories to update.');
                    }
                });
        }

        this.ra_currentPage = 1;
        this.ra_disableNext = false;
        this.ra_disablePrev = true;
        this.showUsersList = false;
        this.showCountryList = false;
        this.showBroker = false;
        this.showPublishDropdowns = false;
        this.showUsersList = false;
        this.showUsersListForSalesTeam = false;
        this.newOwnerId = null;
        this.selectedSingleCountry = null;
        this.closeModal();
    }

    onNewOwnerSelection(event) {
        console.log('Its working');
        this.newOwnerId = event.target.value;
        this.disableSave = false;
        console.log('test ', this.newOwnerId);
        console.log('disableSave ::::: ' + this.disableSave);
    }

    @track restrictionDropdown = [{ label: 'Legal Issues', value: 'Legal Issues' },
    { label: 'Under Redesign', value: 'Under Redesign' },
    { label: 'Unmatched Requirement', value: 'Unmatched Requirement' }];
    showRestrictReasonPopup = false;
    showRestrictReasonHandler() {
        //mo
        getUsersByProfilesNamesForRestriction()
        .then((result) => {
            this.userValueSetForRestrictionUser = result.map(user => {
                return { label: user.label, value: user.value };
            });
        })
        .catch((error) => {
            this.error = error;
            console.error('Error fetching users:', error);
            this.userValueSetForRestrictionUser = [];
        });

        const now = new Date();
        this.startDatetime = now.toISOString();

        let defaultHours;
        if(this.dateMetaDataRecords){
            this.dateMetaDataRecords.forEach(record => {
                if (record.DeveloperName === 'Restricted') {
                    defaultHours = record.hours__c;
                }
            });
        }
        
        const twoDaysLater = new Date(now.getTime() + defaultHours * 60 * 60 * 1000); // 48 hours later
        this.endDatetimeRestricted = twoDaysLater.toISOString();

        
        //mo
        if (this.selectedInventoryList == undefined || this.selectedInventoryList.length == 0) {
            this.showToastAlert('error', 'Please select Inventory records to restrict.');
            this.showRestrictReasonPopup = false;
        }
        else {
            console.log('showRestrictReasonPopup', this.showRestrictReasonPopup);
            this.showRestrictReasonPopup = true;
        }
    }

    restrictionReasonValue;
    showErrorPtag = false;
    restrictionReasonHandler(event) {
        console.log('restrictionReasonValue > ', event.target.value);
        this.restrictionReasonValue = event.target.value;
    }

    deleteInventoryHandler(event) {
        console.log('restrictionReasonValue > ', this.restrictionReasonValue);
        /*if (this.restrictionReasonValue == '' || this.restrictionReasonValue == undefined) {
            //this.showErrorPtag = true;
            this.showToastAlert('error', 'Please enter reason to restrict the Inventories.');
            event.stopPropagation();
        }
        else*/ if(this.ReasonChangeCategory == '' || this.ReasonChangeCategory == undefined){
            //this.showErrorPtag = true;
            this.showToastAlert('error', 'Please Enter a Restriction Category.');
            event.stopPropagation();
        }
        else if(this.restrictedByUser == '' || this.restrictedByUser == undefined){
            this.showToastAlert('error', 'Please Select Restricted By User');
            event.stopPropagation();
        }
        else if(this.endDatetimeRestricted < this.startDatetime){
            this.showToastAlert('error', 'End Date cannot be in the past.');
            event.stopPropagation();
        }
        else {

            let dates = {
                'startDatetime': this.startDatetime,
                'endDatetime': this.endDatetimeRestricted
            };
            this.showErrorPtag = false;
            var selInventoryList = this.selectedInventoryList.map((inventory) => {
                return {
                    'Id': inventory.Id
                };
            });
            deleteAllValuesFromInventories({ 'Ids': selInventoryList, 'restrictionReason': this.restrictionReasonValue , 
                'dates' : dates , 'ristrictionCategory' : this.ReasonChangeCategory , 'restrictedByUser' : this.restrictedByUser
            })
                .then((result) => {
                    if (result == 'success') {
                        this.selectedInventoryList = null;
                        this.showToastAlert('success', 'selected inventories have been Restricted.');
                        this.showRestrictReasonPopup = false;
                        this.showInventory();
                        this.handleNext();
                        this.handlePrevious();
                        this.restrictionReasonValue = '';
                    }
                });
        }
    }

    releaseAsGenericHandler() {
        if (this.selectedInventoryList == undefined || this.selectedInventoryList.length == 0) {
            this.showToastAlert('error', 'Please select Inventory records to be mark as Generic.');
        }
        else {
            console.log('clicked');
            var selInventoryList = this.selectedInventoryList.map((inventory) => {
                return {
                    'Id': inventory.Id
                };
            });
            updateSelectedInventoriesToGeneric({ 'Ids': selInventoryList })
                .then((result) => {
                    if (result == 'success') {
                        this.selectedInventoryList = null;
                        this.showToastAlert('success', 'selected inventories have been marked as Generic.');
                        this.showInventory();
                        this.handleNext();
                        this.handlePrevious();
                    }
                });
        }
    }

    releaseInventoryHandler() {
        if (this.selectedInventoryList == undefined || this.selectedInventoryList.length == 0) {
            this.showToastAlert('error', 'Please select Inventory records to be mark as Available.');
        }
        else {
            var selInventoryList = this.selectedInventoryList.map((inventory) => {
                return {
                    'Id': inventory.Id
                };
            });
            updateSelectedInventoriesToAvailable({ 'Ids': selInventoryList })
                .then((result) => {
                    if (result == 'success') {
                        this.selectedInventoryList = null;
                        this.showToastAlert('success', 'selected inventories have been marked as Available.');
                        this.showInventory();
                        this.handleNext();
                        this.handlePrevious();
                    }
                });
        }
    }

    showPopup = false;
    passInventoryAllocationId;
    handlePreview(event) {
        console.log('clicked ', event.currentTarget.dataset.id);
        this.showPopup = true;
        this.passInventoryAllocationId = event.currentTarget.dataset.id;
    }

    hidePopup(event) {
        this.showPopup = event.detail;
    }

    //mo change
    ExtendAllocateEndDateHandler(){
        this.showDateExtendModal = true;
        //this.ra_showPaginationButtons = this.selectedInventoryList.length > this.ra_itemsPerPage;
    }

    updateInventoryRecordsForDateExtension(){

        var selInventoryList = this.selectedInventoryList.map((inventory) => {
            return {
                'Id': inventory.Id
            };
        });
        updateSelectedInventoriesExtensionDateAndReason({ 
            'Ids': selInventoryList , 
            'endDateTime' : this.endDatetimePopUp , 
            'reasonForExtension' :  this.endDateChangeReason

        })
        .then((result) => {
                if (result == 'success') {
                    this.selectedInventoryList = null;
                    this.showToastAlert('success', 'selected inventories have been Updated.');
                    this.disableSaveForExtenstion = true;
                    this.handleCancel();
                    //this.handleNext();
                    //this.handlePrevious();
                }
            });
    }

    handleEndDateChangePopUp(event){
        this.endDatetimePopUp = event.target.value;

        if(this.endDatetimePopUp && this.endDateChangeReason)
            this.disableSaveForExtenstion = false;
        else 
            this.disableSaveForExtenstion = true;
    }

    handleEndDateReasonChange(event){
        this.endDateChangeReason = event.target.value;
        if(this.endDateChangeReason && this.endDatetimePopUp)
            this.disableSaveForExtenstion = false;
        else 
            this.disableSaveForExtenstion = true;
    }

    handleReasonOfAssignmentChange(event){
        this.reasonForAssingment = event.target.value;
    }

    handleIsAutoReleaseChange(event){
        console.log(JSON.stringify(event.target.checked));
        this.isAutoRelease = event.target.checked;
    }

    handleEndDateRestrcitedChange(event){
        this.endDatetimeRestricted = event.target.value;
    }
    
    handleReasonCategoryChange(event){
        this.ReasonChangeCategory = event.target.value;
    }

    handleReasonCategoryChangeFilter(event){
        this.ReasonChangeCategoryFilter = event.target.value;
    }

    handleRestrictedByUser(event){
        this.restrictedByUser = event.target.value;
    }
    //mo change end
}