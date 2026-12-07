import { LightningElement, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference } from 'lightning/navigation';
import { getRecord } from 'lightning/uiRecordApi';

import Id from '@salesforce/user/Id';
import UserNameFld from '@salesforce/schema/User.Name';

import getInventoryData from '@salesforce/apex/InventoryBookingController.getInventoryData';
import getFilteredUnits from '@salesforce/apex/InventoryBookingController.getFilteredUnits';
import getBuildingRecords from '@salesforce/apex/InventoryBookingController.getBuildingRecords';
import createSalesBookingUpdated from '@salesforce/apex/InventoryBookingController.createSalesBookingUpdated';
import addAttachment from '@salesforce/apex/InventoryBookingController.addAttachment';
import gerUserRoles from '@salesforce/apex/InventoryBookingController.fetchedUserRoles';
import getSalesAdmin from '@salesforce/apex/InventoryBookingController.getSalesAdmin';//added by harshal getSalesAdmin
import getDealSplitsRespectiveUsers from '@salesforce/apex/InventoryBookingController.getDealSplitsRespectiveUsers';
import getSelectedInventoriesData from '@salesforce/apex/InventoryBookingController.getSelectedInventoriesData';
import getScheduledPaymentPlans from '@salesforce/apex/InventoryBookingController.getScheduledPaymentPlans';
import getUnitTypes from '@salesforce/apex/InventoryBookingController.getUnitTypes';
import getDepositeAmount from '@salesforce/apex/InventoryBookingController.getDepositeAmount';
import checkSelectedInventoriesStatus from '@salesforce/apex/InventoryBookingController.checkSelectedInventoriesStatus';
import getUploadedFileSize from '@salesforce/apex/DocumentListUploadFileController.getUploadedFileSize';
import directlyCreateSO from '@salesforce/apex/GeneratePdfAndSendEmailController.directlyCreateSO';
import createSalesOfferRecordsWithoutLead from '@salesforce/apex/GeneratePdfAndSendEmailController.createSalesOfferRecordsWithoutLead';
import getPicklistValuesDynamically from '@salesforce/apex/InventoryBookingController.getPicklistValuesDynamically';//Added by Sujata
import getFloorForBuilding from '@salesforce/apex/InventoryBookingController.getFloorForBuilding';
import getEligibleDiscountForBuiling from '@salesforce/apex/DiscountController.getEligibleDiscountForBuiling';

import getSelectedInventory from '@salesforce/apex/InventoryBookingController.getSelectedInventory';
import getFinalPreviewInventoriesData from '@salesforce/apex/InventoryBookingController.getFinalPreviewInventoriesData';
import getPaymentPlan from '@salesforce/apex/InventoryBookingController.getPaymentPlan';
import discountCheckHandler from '@salesforce/apex/InventoryBookingController.discountCheckHandler';
import getTradeInAmount from '@salesforce/apex/InventoryBookingController.getTradeInAmount';
import getUploadedFilesSize from '@salesforce/apex/DocumentListUploadFileController.getUploadedFilesSize';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import getSalesOfferFileLink from '@salesforce/apex/InventoryBookingController.getSalesOfferFileLink';
//import createSalesBooking from '@salesforce/apex/InventoryBookingController.createSalesBooking';

export default class InventoryBookingPage extends NavigationMixin(LightningElement) {
    @wire(CurrentPageReference) pageRef;
    kmlURL = '';
    isBooking = true;
    isLoading = true;
    showLeadLookup = true;
    showLeadForm = false;
    @track showInventoryData = false;
    isLeadCreated = false;
    disablePayment = true;
    disableBuilding = true;
    disableFloor = true;
    disableUnitType = true;
    disableClassify = true;
    disableUnitView = true;
    isBookingPageNextButtonDisable = true;
    isSelectedPPModificationsView = false
    isSelectedPPModificationsEdit = false;
    isGenerateSOAndSOEmail = true;
    isDisplayEOISplit = true;
    propertyName = 'none';
    buildingName = 'none';
    unitTypeName = 'none';
    bedroomCount = 'All';
    leadRadioValue = 'existing';
    leadRecordId = '';
    paymentValue = 'none';
    isInventoryRecordNotFound = false
    selectedInventories = [];
    @track inventoryData = [];
    @track propertyOptions = [];
    @track buildingOptions = [];
    @track unitTypeOptions = [];
    @track userId = Id;
    @track currentUserName;
    @track defaultEOICheck = false;
    @track defaultPOPCheck = true;
    @track popRequiredCheck = false;
    @track searchedUnitCode = '';
    @track searchUnitDisabled = true;
    @track isSelectedInventoriesAvailable = false;
    @track displayHideSelectedInventory = false
    discountvalue = 'percentage';
    classificationOptions = [];//Added By sujata
    @track isDiscountModalOpen = false;
    @track appliedDiscount = '';
    floorOptions = [];
    floorValue = '';
    recordTypeId;
    unitViewOptions = [];
    isJVUnit = false;
    @track inventoryClassified = [];

    openDiscountModal() {
        this.isDiscountModalOpen = true;
    }

    closeDiscountModal() {
        this.isDiscountModalOpen = false;
    }

    get discountoptions() {
        return [
            { label: 'Amount', value: 'amount' },
            { label: 'Percentage', value: 'percentage' },

        ];
    }

    @wire(getRecord, { recordId: Id, fields: [UserNameFld] })
    userDetails({ error, data }) {
        if (data) {
            this.currentUserName = data.fields.Name.value;
            console.log('currentUserName ==> ', this.currentUserName);
        } else if (error) {
            this.error = error;
        }
    }

    //added by harshal
    @track invStatusList = [
        { label: 'Restricted', value: 'Restricted' },
        { label: 'Available', value: 'Available' },
        { label: 'Cancelled Bin', value: 'Cancelled Bin' },
        { label: 'Unreleased', value: 'Unreleased' }
    ];

    loggedInProfielIsSalesAdmin = false;
    @wire(getSalesAdmin)
    userDetails({ error, data }) {
        if (data) {
            this.loggedInProfielIsSalesAdmin = true;
            console.log('loggedInProfielIsSalesAdmin ==> ', data);
        } else if (error) {
            this.loggedInProfielIsSalesAdmin = false;
        }
    }

    invStatusValue = 'Available';
    handleInvStatusChange(event) {
        this.invStatusValue = event.detail.value;
        console.log('invStatusValue ', this.invStatusValue);
    }

    @track leadOptions = [
        { label: 'Choose Existing', value: 'existing' },
        { label: 'Create New', value: 'new' },
    ];
    get paymentMode() {
        return [
            { label: 'Cash', value: 'Cash' },
            { label: 'Bank Transfer', value: 'Bank Transfer' },
            { label: 'Credit Card', value: 'Credit Card' },
            { label: 'Cheque', value: 'Cheque' },
            { label: 'POS', value: 'POS' },
            { label: 'Wire Transfer', value: 'Wire Transfer' },
        ];
    }
    tableHeaders = ['Unit Code', 'No. of Bedrooms', 'Area (Sqft)', 'Currency', 'Unit Price', 'Token Amount', 'Unit Type', 'Project Name'];
    previewTableHeaders = ['Unit Code', 'Unit Price', 'Other Charges', 'Reg Fee', 'Selling Price', 'Net Amount', 'Token Amount', 'Apply Discount in %'];//,'Apply Discount in %'
    @track paymentPlanOptions = [{ label: 'None', value: 'none' }];
    @track searchData = { property: '', bedroom: 'All', startUnitArea: 0, endUnitArea: 0, startPrice: 0, endPrice: 0 };
    @track bedroomOptions = [{ label: 'All', value: 'All' },
    { label: '1', value: '1' },
    { label: '2', value: '2' },
    { label: '3', value: '3' },
    { label: '4', value: '4' },
    { label: '5', value: '5' }];

    async connectedCallback() {
        console.log('InventoryBookingPage ==> connectedCallback ==>');
        this.kmlURL = this.pageRef.state.c__kmlUrl;
        this.isLoading = true;
        let propertyValues = [{ label: 'None', value: 'none' }];
        let uniqueProjects = [];
        await this.getInventoryPicklistValues("Unit_View__c");
        await this.getInventoryPicklistValues("Classification__c");
        getInventoryData()
            .then(result => {
                if (result.length) {
                    result.forEach(i => {
                        if (!uniqueProjects.includes(i.Name)) {
                            propertyValues.push({ label: i.Name, value: i.Id });
                            uniqueProjects.push(i.Name);
                        }
                    })
                    this.propertyOptions = propertyValues;
                    this.isLoading = false;
                }
                else {
                    this.isLoading = false;
                }
            }).catch(error => {
                console.error(error);
                this.isLoading = false;
                this.showToast('error', JSON.stringify(error), 'error');
            })
    }

    @track inventoryDataListForSearch = [];
    handleShowResult() {
        console.log('this.searchData ==> ', JSON.stringify(this.searchData));
        this.isLoading = true;
        if (this.searchData.property != '' && this.propertyName != 'none') {
            if (this.searchData.building != '' && this.buildingName != 'none') {
                getFilteredUnits({ filterWrapper: this.searchData, invStatus: 'Available' })
                    .then(result => {
                        this.inventoryData = result;
                        this.inventoryClassified = this.createInventoryFloorClassification(this.inventoryData);
                        this.inventoryData.filter((inv) => {
                            inv.isChecked = false;
                            inv.defaultTokenAmount = inv?.Token_Amount_Number__c ? inv.Token_Amount_Number__c : 0;
                            inv.ownerName = inv?.User__r?.Name ? inv.User__r.Name : 'Generic Queue';
                        })
                        console.log('this.inventoryData inside else ====> ', JSON.stringify(this.inventoryData));
                        this.showPaginationButtonsForAvailableInventories = this.inventoryData.length > this.itemsPerPage ? true : false;
                        this.showInventoryData = this.inventoryData.length > 0 ? true : false;
                        this.isInventoryRecordNotFound = this.inventoryData.length == 0 ? true : false;
                        this.displaySelectedInventories = [];
                        this.searchUnitDisabled = this.inventoryData.length > 0 ? false : true;
                        this.inventoryDataListForSearch = this.inventoryData;
                        //this.selectedInventories = [];
                        this.displayPreview = false;
                        this.isLoading = false;
                    }).catch(error => {
                        console.error(error);
                        this.showInventoryData = false;
                        this.isLoading = false;
                        this.showToast('error', JSON.stringify(error), 'error');
                    })
            } else {
                this.inventoryData = [];
                this.showInventoryData = false;
                this.displaySelectedInventories = [];
                this.displayPreview = false;
                this.showToast('', 'Please select a building', 'error');
                this.isLoading = false;
            }
        } else {
            this.inventoryData = [];
            this.showInventoryData = false;
            this.displaySelectedInventories = [];
            this.displayPreview = false;
            this.showToast('', 'Please select a property', 'error');
            this.isLoading = false;
        }
    }
    @track selectedPaymentPlans = [];
    @track currentPaymentPlan = '';
    @track disableUnitType = true;
    changeFloorOrder = false;
    changeBedroomOrder = false;
    changeParkingOrder = false;
    changeUnitPriceOrder = false;
    changeUnitTypeOrder = false;
    changenventoryStatusOrder = false;
    changeClassificationOrder = false;
    @track sortedField = 'No_of_Bedrooms__c';
    @track sortedAscending = true;
    changeOrder(event) {
        event.preventDefault();
        let order = event.target.dataset.order;
        let field = event.target.dataset.field;
        console.log('field ', field);

        if (field == 'No_of_Bedrooms__c') {
            this.changeBedroomOrder = !this.changeBedroomOrder;
        }
        else if (field == 'Parking_slot__c') {
            this.changeParkingOrder = !this.changeParkingOrder;
        }
        else if (field == 'Unit_Price_Number__c') {
            this.changeUnitPriceOrder = !this.changeUnitPriceOrder;
        }
        else if (field == 'Unit_Type__c') {
            this.changeUnitTypeOrder = !this.changeUnitTypeOrder;
        }
        else if (field == 'Unit_Type__c') {
            this.changenventoryStatusOrder = !this.changenventoryStatusOrder;
        }
        else if (field == 'Classification__c') {
            this.changeClassificationOrder = !this.changeClassificationOrder;
        } else if(field == "Floor__c") {
            this.changeFloorOrder = !this.changeFloorOrder
        }

        if (order == 'ASC') {
            this.sortedField = field;
            this.sortedAscending = true;
        }
        else {
            this.sortedField = field;
            this.sortedAscending = false;
        }
        console.log('sorted > ', this.sortedField);
    }

    handlefilterChange(event) {
        this.inventoryData = [];
        this.showInventoryData = false;
        this.displaySelectedInventories = [];
        this.selectedInventories = [];
        this.displayPreview = false;
        let filterName = event.target.name;
        console.log('filterName ==> ', filterName);

        let val = event.target.value;
        console.log('val ====> ', val);
        if (filterName == 'property') {
            this.propertyName = val;
            this.buildingOptions = [{ label: 'None', value: 'none' }];
            this.buildingName = 'none';
            this.disableBuilding = val == 'none' ? true : false;
            if (val != 'none') {
                this.isLoading = true;
                this.getBuildings();
            } else {
                this.buildingOptions = [{ label: 'None', value: 'none' }];
                this.buildingName = 'none';
            }
        }
        if (filterName == 'building') {
            this.buildingName = val;
            this.disableFloor = this.disableClassify = this.disableUnitView = val == 'none' ? true : false;
            if (val != 'none') {
                this.isLoading = true;
                this.unitTypeName = 'none';
                this.getFloorForBuilding(val);
            } else {
                this.unitTypeOptions = [{ label: 'None', value: 'none' }];
                this.unitTypeName = 'none';
                this.disableUnitType = true;
            }
        }
        if (filterName == 'unitType') {
            this.unitTypeName = val;
        }
        if (filterName == 'payment') {
            this.paymentValue = val;
            console.log('selected payment is => ', val);
            this.currentPaymentPlan = val;
            if (val != 'none') {
                this.selectedPaymentPlans.push(val);
            } else {
                this.currentPaymentPlan = '';
            }
        }
        if (filterName == 'floor') {
            this.floorValue = val;
        }
        if (filterName == "jv_unit") {
            console.log("event check ==>", event.target.checked);
            val = this.isJVUnit = event.target.checked;
        }

        this.searchData[filterName] = val;
    }

    //get building records based on project selection
    getBuildings() {
        console.log('this.propertyName ==> ', this.propertyName);
        let buildingOptions = [{ label: 'None', value: 'none' }];
        getBuildingRecords({ projectId: this.propertyName }).then(result => {
            this.isLoading = false;
            console.log('result ==> ', JSON.stringify(result));
            if (result.length) {
                result.forEach(i => {
                    buildingOptions.push({ label: i.Name, value: i.Id });
                })
                this.buildingOptions = buildingOptions;
                this.isLoading = false;
                this.disableBuilding = false;
            }
            else {
                this.isLoading = false;
                this.disableBuilding = false;
            }
        }).catch(error => {
            this.isLoading = false;
            this.disableBuilding = true;
            this.showToast('error', JSON.stringify(error), 'error');
        })
    }

    getFloorForBuilding(buildingId) {
        // this.isLoading = false;
        getFloorForBuilding({ "buildingId": buildingId })
            .then(result => {
                console.log("result =>", result);
                let picklistOptions = [{ label: 'None', value: 'none' }];
                let floorOpts = result.map(record => ({
                    label: record.Name,
                    value: record.Id
                }));
                console.log("floorOpts ===>", floorOpts);
                this.floorOptions = [...picklistOptions, ...floorOpts];
                console.log("floorOptions ===>", this.floorOptions);
                this.getUnitTypes();
                // this.isLoading = true;
            })
            .catch(error => {
                this.isLoading = false;
                console.log("getFloorForBuilding error =>", error);
            })


    }
    getUnitTypes() {
        let unitType = [{ label: 'None', value: 'none' }];
        getUnitTypes()
            .then(result => {
                console.log('result ==> ', JSON.stringify(result));
                result.forEach(i => {
                    unitType.push({ label: i.label, value: i.value });
                })
                console.log('this.unitTypeOptions ==> ', JSON.stringify(unitType));
                this.unitTypeOptions = unitType;
                this.isLoading = false;
                this.disableUnitType = false;
            }).catch(error => {
                this.isLoading = false;
                this.disableUnitType = true;
                console.log('error ==> ', error);
            });
    }

    getInventoryPicklistValues(fieldAPIName) {
        getPicklistValuesDynamically({ "inventoryFieldName": fieldAPIName })
            .then(result => {
                console.log("get picklist for ", fieldAPIName, " ", result);
                let picklistOptions = [{ label: 'None', value: 'none' }];
                const classificationOptions = result.map(value => {
                    return { label: value, value: value };
                });
                if (fieldAPIName == "Unit_View__c") {
                    this.unitViewOptions = [...picklistOptions, ...classificationOptions];
                } else if (fieldAPIName == "Classification__c") {
                    this.classificationOptions = [...picklistOptions, ...classificationOptions];
                }
            })
            .catch(error => {
                console.log("get picklist Error for ", fieldAPIName, " error msg =>", error);
            })
    }

    searchClassificationHandler(event) {
        this.searchData.classification = event.detail.value;
    }

    removePreviewHandler(event) {
        console.log('event.currentTarget.dataset.id ==> ', event.currentTarget.dataset.id);
        this.displaySelectedInventories = this.removeSelectedObj(this.displaySelectedInventories, 'Id', event.currentTarget.dataset.id);
        this.showPaginationButtonsForSelectedInventories = this.displaySelectedInventories.length > this.itemsPerPageForSelectedInventories ? true : false;
        this.proceedSelectedInventoryData = this.removeSelectedProceedObj(this.proceedSelectedInventoryData, 'Id', event.currentTarget.dataset.id);
        this.displayPreview = this.proceedSelectedInventoryData.length > 0 ? true : false;
        this.isBookingPageNextButtonDisable = this.proceedSelectedInventoryData.length > 0 ? false : true;
        console.log('his.displaySelectedInventories after remove ==> ', JSON.stringify(this.displaySelectedInventories));
        console.log('this.proceedSelectedInventoryData after remove stringify ==> ', JSON.stringify(this.proceedSelectedInventoryData));

    }

    removeSelectedObj(arr, attr, value) {
        var i = arr.length;
        while (i--) {
            if (arr[i] && arr[i].selectedInventory.hasOwnProperty(attr) && (arguments.length > 2 && arr[i].selectedInventory.Id === value)) {
                arr.splice(i, 1);
            }
        }
        return arr;
    }

    removeSelectedProceedObj(arr, attr, value) {
        var i = arr.length;
        while (i--) {
            if (arr[i] && arr[i].inventory.hasOwnProperty(attr) && (arguments.length > 2 && arr[i].inventory.Id === value)) {
                arr.splice(i, 1);
            }
        }
        return arr;
    }

    handlePaymentChange(event) {
        this.paymentValue = event.target.value;
    }

    handleLeadChange(event) {
        this.leadRecordId = event.target.value;
        this.showLeadForm = this.leadRecordId != '' ? true : false;
        this.isLeadCreated = this.leadRecordId != '' ? true : false;
    }

    handleRadioChange(event) {
        let val = event.target.value;
        this.leadRadioValue = val;
        this.showLeadLookup = val == 'existing' ? true : false;
        this.showLeadForm = val != 'existing' ? true : false;
        if (val == 'new') {
            this.leadRecordId = '';
            this.isLeadCreated = true;
        }
    }

    handleBooking() {
        this.isLoading = true;
        if (!this.isLeadCreated) {
            this.isLoading = false;
            this.showToast('', 'Please create a lead', 'error');
        } else if (this.paymentValue == 'none') {
            this.isLoading = false;
            this.showToast('', 'Please select payment plan', 'error');
        } else if (this.selectedInventories.length) {
            this.template.querySelector('.leadRecordForm').submit();
        } else {
            this.isLoading = false;
            this.showToast('', 'Please select atleast 1 inventory', 'error');
        }
    }

    handleError(event) {
        console.log('error');
        this.isLoading = false;
    }

    handleReset() {
        this.showInventoryData = false;
        this.displayHideSelectedInventory = false;
        this.inventoryData = [];
        this.displaySelectedInventories = [];
        this.proceedSelectedInventoryData = [];
        this.selectedInventoriesFull = [];
        console.log('Display Selected reset ', this.displaySelectedInventories);
        this.searchData = { property: '', bedroom: 'All', startUnitArea: 0, endUnitArea: 0, startPrice: 0, endPrice: 0 };
        this.propertyName = 'none';
        this.buildingName = 'none';
        this.unitTypeName = 'none';
        this.searchClassification = 'none';
        this.bedroomCount = 'All';
        this.leadRadioValue = 'existing';
        this.showLeadLookup = true;
        this.showLeadForm = false;
        this.refs.endPrice.value = '';
        this.refs.startPrice.value = '';
        this.refs.endUnitArea.value = '';
        this.refs.startUnitArea.value = '';
        this.displayPreview = false;
        this.disablePayment = true;
        this.disableBuilding = true;
        this.disableUnitType = true;
        this.paymentValue = 'none';
        this.searchedUnitCode = '';
        this.searchUnitDisabled = true;
        this.isJVUnit = false;

    }

    handleMasterCheckbox(event) {
        let val = event.target.checked;
        this.inventoryData.filter((inv) => {
            inv.isChecked = event.target.checked;
        })
        if (val) {
            this.selectedInventories = [];
            this.selectedInventories = this.inventoryData.map(i => { return i.Id });
            this.template.querySelectorAll('.childCheckbox').forEach(i => {
                i.checked = true;
            });
        } else {
            this.selectedInventories = [];
            this.template.querySelectorAll('.childCheckbox').forEach(i => {
                i.checked = false;
            });
        }
        console.log('generate SO data in all select==> ', JSON.stringify(this.generateSOData));
    }

    get SelectedInvCount() {
        return !(Array.isArray(this.selectedInventories) && this.selectedInventories.length > 0);
    }

    @track generaSOData = [];
    @track selectedInventoriesFull = [];

    handleTableCheckbox(event) {
        let invId = event.target.name;
        let isChecked = event.target.checked;

        this.inventoryData.filter((inv) => {
            if (inv.Id == invId) {
                inv.isChecked = isChecked;
            }
        });

        const inventory = this.inventoryData.find(inv => inv.Id === invId);
        if (isChecked) {
            this.selectedInventories.push(invId);
            if (!this.selectedInventoriesFull.some(inv => inv.Id === invId)) {
                this.selectedInventoriesFull.push(inventory);
            }
            if (this.inventoryData.length == this.selectedInventories.length) {
                this.refs.masterCheckbox.checked = true;
            }
        } else {
            this.selectedInventoriesFull = this.selectedInventoriesFull.filter(
                inv => inv.Id !== invId
            );
            if (this.selectedInventories.includes(invId)) {
                let index = this.selectedInventories.indexOf(invId);
                this.selectedInventories.splice(index, 1);
                this.refs.masterCheckbox.checked = false;
            }
        }
        console.log("selectedInventoriesFull ===>", JSON.stringify(this.selectedInventoriesFull));
        console.log('generate SO data ==> ', JSON.stringify(this.generateSOData));

        // if (event.target.checked) {
        //     this.selectedInventories.push(invId);
        //     if (this.inventoryData.length == this.selectedInventories.length) {
        //         this.refs.masterCheckbox.checked = true;
        //     }
        // } else if (this.selectedInventories.includes(invId)) {
        //     let index = this.selectedInventories.indexOf(invId);
        //     this.selectedInventories.splice(index, 1);
        //     this.refs.masterCheckbox.checked = false;
        // }


    }

    // get isBulkInventories() {
    //     return this.displaySelectedInventories && this.displaySelectedInventories.length > 2 ? 'yes' : 'no';
    // }

    @track finalPreviewInventories = [];
    @track displayPreview = false;
    @track isDisabledHeaderLevelPaymentPlan = true;
    @track displayFinalPreviewInventory = [];
    @track displaySelectedInventories = [];
    @track proceedSelectedInventoryData = [];
    @track headerLevelPaymentPlanList = [];
    @track headerLevelSelectedPaymentPlan;
    @track isBulkInventories = false;
    mergeUniqueArraysSet = (array1, array2) => {
        const combinedArray = [...array1, ...array2];
        const uniqueIds = new Set();
        return combinedArray.filter(item => {
            if (item.Id && !uniqueIds.has(item.Id)) {
                uniqueIds.add(item.Id);
                return true;
            }
            return false;
        });
    };

    mergeUniqueArraySet = (array1, array2) => {
        const combinedArray = [...array1, ...array2];
        return [...new Set(combinedArray)];
    };

    filterArrayByKeys(arr, keySet) {
        return arr.filter(obj => {
            return Object.keys(obj).every(key => keySet.has(key));
        });
    }

    handleAddSelectedInventory() {
        console.log('selected inventories ==> ', JSON.stringify(this.selectedInventoriesFull));
        console.log('inventoryClassified ==> ', JSON.stringify(this.inventoryClassified));
        this.displayHideSelectedInventory = true;

        let additionalInventories = [];
        let setClassification = new Set();
        this.selectedInventoriesFull.forEach(element => {
            setClassification.add(element.Classification__c);
            if(element.Classification__c === "Floor Booking Only") {
                additionalInventories = [...additionalInventories, ...this.inventoryClassified[element.Classification__c][element.Floor__c]];
            } else if (element.Classification__c === "Floor Booking with Half Wing") {
                additionalInventories = [...additionalInventories, ...this.inventoryClassified[element.Classification__c][element.Floor__c]];
            } else if(element.Classification__c === "Half Wing -1") {
                additionalInventories = [...additionalInventories, ...this.inventoryClassified[element.Classification__c][element.Floor__c]];
            } else if(element.Classification__c === "Half Wing -2") {
                additionalInventories = [...additionalInventories, ...this.inventoryClassified[element.Classification__c][element.Floor__c]];
            } else if(element.Classification__c === "Half Wings Only") {
                additionalInventories = [...additionalInventories, ...this.inventoryClassified[element.Classification__c][element.Floor__c]];
            }
        });
        console.log('additionalInventories ==> ', JSON.stringify(additionalInventories)); 
        console.log("setClassification ==>", setClassification);

        let filteredArray = this.filterArrayByKeys(additionalInventories, setClassification);
        console.log("filteredArray ==>", JSON.stringify(filteredArray));

        const selectedInventories = this.mergeUniqueArraysSet(this.selectedInventoriesFull, additionalInventories);
        console.log('selectedInventories ==> ', JSON.stringify(selectedInventories));

        let selectedInvIdsSet = Array.from(new Set(selectedInventories.map(item => item.Id)));
        console.log("selectedInvIdsSet ==>", JSON.stringify(selectedInvIdsSet));

        const finalSelectedIds = this.mergeUniqueArraySet(this.selectedInventories, selectedInvIdsSet);
        console.log("finalSelectedIds ==>", JSON.stringify(finalSelectedIds));
        

        this.displaySelectedInventories = [];
        this.headerLevelPaymentPlanList = [];
        this.isLoading = true;
        getSelectedInventoriesData({ selectedInventoriesId: finalSelectedIds, selectedBuildingId: this.buildingName }).then(result => {
            console.log('result.selectedBuildingPaymentPlanList ==>', JSON.stringify(result.selectedBuildingPaymentPlanList));
            console.log('result.selectedInventoriesWrapper => ', JSON.stringify(result.selectedInventoriesWrapper));
            this.isDisabledHeaderLevelPaymentPlan = true;
            let tempObj = [];
            if (result.selectedBuildingPaymentPlanList != null) {
                result.selectedBuildingPaymentPlanList.forEach(pp => {
                    tempObj.push({ label: pp.Name, value: pp.Id });
                })
            } else {
                tempObj.push({ label: 'None', value: 'none' });
            }
            this.headerLevelPaymentPlanList = [...this.headerLevelPaymentPlanList, ...tempObj];
            console.log('this.headerLevelPaymentPlanList ==> ', JSON.stringify(this.headerLevelPaymentPlanList));
            this.displayPreview = result.selectedInventoriesWrapper.length > 0 ? true : false;
            this.displaySelectedInventories = result.selectedInventoriesWrapper;
            this.headerLevelSelectedPaymentPlan = (this.headerLevelPaymentPlanList.length > 0) ? this.headerLevelPaymentPlanList[0].value : 'none';
            this.preparingSelectedInventoriesWrapper(this.displaySelectedInventories)
            this.isDisabledHeaderLevelPaymentPlan = (this.headerLevelSelectedPaymentPlan != 'none') ? this.isDisabledHeaderLevelPaymentPlan = false : this.isDisabledHeaderLevelPaymentPlan = true;
            if (this.headerLevelSelectedPaymentPlan != 'none') {
                this.isLoading = true;
                this.getSelectedPaymentPlansItems();
            }
            this.isBookingPageNextButtonDisable = this.displaySelectedInventories.length > 0 ? false : true;
            this.showPaginationButtonsForSelectedInventories = this.displaySelectedInventories.length > this.itemsPerPageForSelectedInventories ? true : false;
            if (this.displaySelectedInventories.length > 0) {
                var listofPromotionApplicableInventories = '';
                var isPromotionDetected = false;
                this.displaySelectedInventories.filter((inv) => {
                    if (!inv.isApplicableForPromotion) {
                        listofPromotionApplicableInventories = listofPromotionApplicableInventories + inv.selectedInventory.Unit_Code__c + ' ,';
                        isPromotionDetected = true;
                    }
                })
                if (isPromotionDetected) {
                    this.showToast('', 'There is a promotion for the units : ' + listofPromotionApplicableInventories.substring(0, listofPromotionApplicableInventories.length - 1) + ' you can avail the benefits', 'warning');

                }
            }
            console.log('this.displaySelectedInventories.length: ', (this.displaySelectedInventories && this.displaySelectedInventories.length ? this.displaySelectedInventories.length : -1));
            if (this.displaySelectedInventories && this.displaySelectedInventories.length && this.displaySelectedInventories.length == 1) {
                if (this.displaySelectedInventories[0].selectedInventory && this.displaySelectedInventories[0].selectedInventory.Building__c) {
                    this.singleInventoryBuildingId = this.displaySelectedInventories[0].selectedInventory.Building__c;
                    getEligibleDiscountForBuiling({ buildingId: this.singleInventoryBuildingId, paymentPlanId: this.headerLevelSelectedPaymentPlan })
                        .then((result) => {
                            if (result && result.length && result.length == 1) {
                                this.appliedDiscount = result[0].Discount__r.Name;
                                this.appliedDiscountId = result[0].Id;
                                this.discountpercent = result[0].Total_Discount_Percent__c;
                                this.manageSelectedDiscount(
                                    {detail: {selectedDiscount: [{Name: this.appliedDiscount, Id: this.appliedDiscountId,Total_Discount_Percent__c: this.discountpercent}]}},
                                    'The Eligible Discount is not applicable as its going below minimum Selling Price',
                                    'warning'
                                );
                            } else {
                                this.appliedDiscount = null;
                                this.appliedDiscountId = null;
                            }
                        })
                        .catch((error) => {
                            console.error('error: ', error);
                        });
                }
            } else {
                this.singleInventoryBuildingId = null;
                this.appliedDiscount = null;
                this.appliedDiscountId = null;
                this.isBulkInventories = this.displaySelectedInventories && this.displaySelectedInventories.length > 2 ? 'yes' : 'no'; //true : false;
            }
            this.isLoading = false;
        }).catch(error => {
            console.log('error ==> ', JSON.stringify(error));
            this.isLoading = false;
        })
    }
    @track isAgencyAvailable = 'No';
    @track agencyWrapper = { 'agencyId': null, 'unregistredAgency': null, 'agencyOptions': [{ 'label': 'Yes', 'value': 'Yes' }, { 'label': 'No', 'value': 'No' }], 'isAgencyAvailable': 'No' };
    agencyAvailableCheckHandler(event) {

        if (event.target.name.includes('agencyAvailable')) {
            this.agencyWrapper.isAgencyAvailable = event.target.value;
        } else {
            this.agencyWrapper.unregistredAgency = (event.target.value.length > 0) ? event.target.value : null;
            this.template.querySelector('.unregistedAgency').setCustomValidity('');
            this.agencyWrapper.agencyId = null;
            this.template.querySelector('.unregistedAgency').reportValidity();
        }
        console.log('this.agencyWrapper ==> ', JSON.stringify(this.agencyWrapper));
    }


    // agencyLookupChangeHandler(event) {
    //     console.log('JSON.stringify(event.detail.selectedRecord) ==> ', JSON.stringify(event.detail.selectedRecord));
    //     if (JSON.stringify(event.detail.selectedRecord) != undefined) {
    //         console.log('selected agency is ==> ', event.detail.selectedRecord.Id);
    //         this.agencyWrapper.agencyId = event.detail.selectedRecord.Id;
    //     } else {
    //         this.agencyWrapper.agencyId = null;
    //     }
    //     console.log('this.agencyWrapper ==> ', JSON.stringify(this.agencyWrapper));
    // }

     agencyLookupChangeHandler(event) {
        console.log('JSON.stringify(event.detail.selectedRecord) ==> ', JSON.stringify(event.detail.selectedRecord));
        if (event.detail.selectedRecord) {
            console.log('selected agency is ==> ', event.detail.selectedRecord.Id);
    
            // Set the Agency field value
            this.agencyWrapper.agencyId = event.detail.selectedRecord.Id;
    
            // Clear the Unregistered Agency field
            this.agencyWrapper.unregistredAgency = null;
    
            // Clear the Unregistered Agency input field in the UI
            const unregisteredInput = this.template.querySelector('.unregistedAgency');
            if (unregisteredInput) {
                unregisteredInput.value = '';
                unregisteredInput.disabled = true;
            }
        } else {
            this.agencyWrapper.agencyId = null;
        }
        const unregisteredInput = this.template.querySelector('.unregistedAgency');
            if (unregisteredInput) {
                unregisteredInput.disabled = event.detail.selectedRecord;
            }
        console.log('this.agencyWrapper ==> ', JSON.stringify(this.agencyWrapper));
    }

    get unregisteredagencydisabled() {
        return this.agencyWrapper && this.agencyWrapper.isAgencyAvailable == 'No';
    }
    get showAgencyInputs() {
        return this.agencyWrapper.isAgencyAvailable == 'Yes';
    }
    @track singleInventoryBuildingId;
    @track isAppliedDLD = false;
    getSelectedPaymentPlansItems() {
        getScheduledPaymentPlans({ paymentPlanId: this.headerLevelSelectedPaymentPlan }).then(result => {
            this.headerLevelAmendPaymentPlanLineItems = result;
            this.displaySelectedInventories.filter((inventory) => {
                inventory.schedulePPLineItemsRowLevel = [];
                result.filter((ppLineItems) => {
                    var tempObj = { ...ppLineItems };
                    this.isAppliedDLD = inventory.isAppliedDLD;
                    if (tempObj.index == 1) {
                        if (inventory.isAppliedDLD) {
                            tempObj.percentAmount = (inventory.sellingPrice * tempObj.SPPercent) / 100;
                        } else {
                            tempObj.percentAmount = (inventory.sellingPrice * tempObj.SPPercent) / 100;
                        }
                    } else {
                        tempObj.percentAmount = (inventory.sellingPrice * tempObj.SPPercent) / 100;
                    }
                    inventory.schedulePPLineItemsRowLevel.push(tempObj);
                });
            });
            this.preparingSelectedInventoriesWrapperToBeUpdate(this.displaySelectedInventories);
            this.isLoading = false;
            console.log('this.displaySelectedInventories ==> ', JSON.stringify(this.displaySelectedInventories));
        }).catch(error => {
            console.log('error ==> ', error.message);
            console.log('error line number ==> ', error.lineNumber);
            this.isLoading = false
        });
    }

    preparingSelectedInventoriesWrapper(displaySelectedInventories) {
        this.proceedSelectedInventoryData = [];
        if (displaySelectedInventories.length > 0) {
            for (var i = 0; i < displaySelectedInventories.length; i++) {
                var assignedSelectedDataToProceedDate = new Object();
                assignedSelectedDataToProceedDate.inventory = displaySelectedInventories[i].selectedInventory;
                assignedSelectedDataToProceedDate.newTokenAmount = displaySelectedInventories[i].selectedInventory.Token_Amount_Number__c;
                assignedSelectedDataToProceedDate.selectedPaymentPlan = (this.headerLevelSelectedPaymentPlan != 'none') ? this.headerLevelSelectedPaymentPlan : null;
                assignedSelectedDataToProceedDate.actualPaymentPlan = (this.headerLevelSelectedPaymentPlan != 'none') ? this.headerLevelSelectedPaymentPlan : null;;
                assignedSelectedDataToProceedDate.otherCharges = displaySelectedInventories[i].otherCharges;
                assignedSelectedDataToProceedDate.regisFees = displaySelectedInventories[i].regisFees;
                assignedSelectedDataToProceedDate.originalRegisFees = displaySelectedInventories[i].originalRegisFees;
                assignedSelectedDataToProceedDate.regisFeesPercentage = displaySelectedInventories[i].regisFeesPercentage;
                assignedSelectedDataToProceedDate.sellingPrice = displaySelectedInventories[i].sellingPrice;
                assignedSelectedDataToProceedDate.discountAmount = displaySelectedInventories[i].discountAmount;
                assignedSelectedDataToProceedDate.netAmount = displaySelectedInventories[i].netAmount;
                assignedSelectedDataToProceedDate.isDiscountApplied = displaySelectedInventories[i].isDiscountApplied;
                assignedSelectedDataToProceedDate.vatAmount = displaySelectedInventories[i].vatAmount;
                assignedSelectedDataToProceedDate.vatRate = displaySelectedInventories[i].vatRate;
                assignedSelectedDataToProceedDate.vatUsageType = displaySelectedInventories[i].vatUsageType;
                assignedSelectedDataToProceedDate.regFeesVatRate = displaySelectedInventories[i].regFeesVatRate;
                assignedSelectedDataToProceedDate.regFeesWithVatRate = displaySelectedInventories[i].regFeesWithVatRate;
                assignedSelectedDataToProceedDate.listOfOtherCharges = displaySelectedInventories[i].listOfOtherCharges;
                this.proceedSelectedInventoryData = this.proceedSelectedInventoryData.concat(assignedSelectedDataToProceedDate);
            }
        }
        this.projectIdForEOIReference = (this.proceedSelectedInventoryData.length > 0) ? this.proceedSelectedInventoryData[0].inventory.Project__c : '';
        console.log('this.proceedSelectedInventoryData ==> ', JSON.stringify(this.proceedSelectedInventoryData));
    }

    preparingSelectedInventoriesWrapperToBeUpdate(displaySelectedInventories) {
        try {
            displaySelectedInventories.filter((selectedInventoryData) => {
                this.proceedSelectedInventoryData.filter((proceedDate) => {
                    if (selectedInventoryData.selectedInventory.Id == proceedDate.inventory.Id) {
                        proceedDate.scheduledPPLineItemsData = selectedInventoryData.schedulePPLineItemsRowLevel;
                        proceedDate.isChangedScheduledPPLineItems = this.isChangedPaymentPlanLineItems;
                        proceedDate.isAppliedDLD = selectedInventoryData.isAppliedDLD;
                        proceedDate.isDiscountApplied = selectedInventoryData.isDiscountApplied;
                        proceedDate.selectedPaymentPlan = this.headerLevelSelectedPaymentPlan;
                        proceedDate.actualPaymentPlan = this.headerLevelSelectedPaymentPlan;
                        proceedDate.otherCharges = selectedInventoryData.otherCharges;
                        proceedDate.regisFees = selectedInventoryData.regisFees;
                        proceedDate.originalRegisFees = selectedInventoryData.originalRegisFees;
                        proceedDate.regisFeesPercentage = selectedInventoryData.regisFeesPercentage;
                        proceedDate.vatAmount = selectedInventoryData.vatAmount;
                        proceedDate.vatRate = selectedInventoryData.vatRate;
                        proceedDate.vatUsageType = selectedInventoryData.vatUsageType;
                        proceedDate.regFeesVatRate = selectedInventoryData.regFeesVatRate;
                        proceedDate.regFeesWithVatRate = selectedInventoryData.regFeesWithVatRate;
                        proceedDate.listOfOtherCharges = selectedInventoryData.listOfOtherCharges;
                        proceedDate.sellingPrice = selectedInventoryData.sellingPrice;
                        proceedDate.netAmount = selectedInventoryData.netAmount
                        proceedDate.promotionList = selectedInventoryData.promotionList;
                        proceedDate.discountAmount = selectedInventoryData.discountAmount;
                    }
                })
            })
            console.log('this.proceedSelectedInventoryData after append paymentPlan ==> ', JSON.stringify(this.proceedSelectedInventoryData));
        } catch (error) { console.log('error in preparingSelectedInventoriesWrapperToBeUpdate ==> ', error) }
    }

    headerLevelPaymentPlanChangeHandler(event) {
        console.log('selected payment plan is ==> ', event.target.value);
        this.headerLevelSelectedPaymentPlan = event.target.value;
        if (this.headerLevelSelectedPaymentPlan != 'none') {
            this.isDisabledHeaderLevelPaymentPlan = false;
            this.isLoading = true;
            getEligibleDiscountForBuiling({ paymentPlanId: this.headerLevelSelectedPaymentPlan })
                .then((result) => {
                    if (result && result.length && result.length == 1) {
                        this.appliedDiscount = result[0].Discount__r.Name;
                        this.appliedDiscountId = result[0].Id;
                        this.discountpercent = result[0].Total_Discount_Percent__c;
                        this.manageSelectedDiscount(
                            {detail: {selectedDiscount: [{Name: this.appliedDiscount, Id: this.appliedDiscountId,Total_Discount_Percent__c: this.discountpercent}]}},
                            'The Discount from Payment Plan not applicable as its going below minimum Selling Price',
                            'warning'
                        );
                    } else {
                        this.appliedDiscount = null;
                        this.appliedDiscountId = null;
                        this.discountpercent = null;
                    }
                })
                .catch((error) => {
                    console.error('error: ', error);
                });
            this.getSelectedPaymentPlansItems();
        } else {
            this.isDisabledHeaderLevelPaymentPlan = true;
        }
    }

    handleApplyDiscountTypeChangeHandler(event) {
        this.displaySelectedInventories.filter((data) => {
            if (data.selectedInventory.Id == event.currentTarget.dataset.id) {
                data.discountTypeDefaultValue = event.target.value;
                if (data.discountTypeDefaultValue.includes('Percentage') && (data.discountPercentAndAmountValue != null && data.discountPercentAndAmountValue != '' && data.discountPercentAndAmountValue != undefined && data.discountPercentAndAmountValue > 100)) {
                    this.showToast('error', 'discount percentage cannot be more than 100', 'error');
                    data.selectedInventory.Applicable_Discoount__c = 0//(data.discountTypeDefaultValue.includes('Percentage')) ? event.target.value : this.convertAmountToPercentage(parseFloat(event.target.value),data.selectedInventory.Unit_Price_Number__c);
                    data.isApplyBtnDisabled = true;
                } else if (!data.discountTypeDefaultValue.includes('Percentage') && (data.discountPercentAndAmountValue != null && data.discountPercentAndAmountValue != '' && data.discountPercentAndAmountValue != undefined && data.discountPercentAndAmountValue > data.selectedInventory.Unit_Price_Number__c)) {
                    var errMsg = 'discount amount cannot be more than unit price(' + data.selectedInventory.Unit_Price_Number__c + ').';
                    this.showToast('error', errMsg, 'error');
                    data.selectedInventory.Applicable_Discoount__c = 0//(data.discountTypeDefaultValue.includes('Percentage')) ? event.target.value : this.convertAmountToPercentage(parseFloat(event.target.value),data.selectedInventory.Unit_Price_Number__c);
                    data.isApplyBtnDisabled = true;
                } else {
                    data.selectedInventory.Applicable_Discoount__c = (data.discountTypeDefaultValue.includes('Percentage')) ? data.discountPercentAndAmountValue : this.convertAmountToPercentage(parseFloat(data.discountPercentAndAmountValue), data.selectedInventory.Unit_Price_Number__c);
                    data.isApplyBtnDisabled = false;
                }
            }
        });
        console.log('this.displaySelectedInventories ==> ', JSON.stringify(this.displaySelectedInventories));
    }

    handleApplyDiscountChange(event) {
        console.log('inventory id is => ', event.currentTarget.dataset.id, 'dicount percentage is ==> ', event.target.value);
        this.displaySelectedInventories.filter((data) => {
            if (data.selectedInventory.Id == event.currentTarget.dataset.id) {
                if (event.target.value != '' && parseFloat(event.target.value) > 0) {
                    if (data.discountTypeDefaultValue.includes('Percentage') && event.target.value > 100) {
                        this.showToast('error', 'discount percentage cannot be more than 100', 'error');
                        data.discountPercentAndAmountValue = event.target.value
                        data.selectedInventory.Applicable_Discoount__c = 0
                        data.isApplyBtnDisabled = true;
                    } else if (!data.discountTypeDefaultValue.includes('Percentage') && event.target.value > data.selectedInventory.Unit_Price_Number__c) {
                        var errMsg = 'discount amount cannot be more than unit price(' + data.selectedInventory.Unit_Price_Number__c + ').';
                        this.showToast('error', errMsg, 'error');
                        data.discountPercentAndAmountValue = event.target.value
                        data.selectedInventory.Applicable_Discoount__c = 0
                        data.isApplyBtnDisabled = true;
                    } else {
                        data.discountPercentAndAmountValue = parseFloat(event.target.value);
                        data.selectedInventory.Applicable_Discoount__c = (data.discountTypeDefaultValue.includes('Percentage')) ? event.target.value : this.convertAmountToPercentage(parseFloat(event.target.value), data.selectedInventory.Unit_Price_Number__c);
                        data.isApplyBtnDisabled = false;
                    }

                } else if (event.target.value != '' && parseFloat(event.target.value) < 0) {
                    this.showToast('error', 'Invalid value', 'error');
                    data.discountPercentAndAmountValue = event.target.value;
                    data.selectedInventory.Applicable_Discoount__c = 0
                    data.isApplyBtnDisabled = true;
                }
            }
        })
        console.log('this.displaySelectedInventories after discount amount entered ==> ', JSON.stringify(this.displaySelectedInventories));
    }

    convertAmountToPercentage(amount, unitPrice) {
        return parseFloat((amount / unitPrice) * 100);
    }

    discountApplyHandler(event) {
        console.log('discount applied inventory id is ==> ', event.currentTarget.dataset.id);
        // this.isLoading = true;
        this.displaySelectedInventories.filter((data, index) => {
            if (data.selectedInventory.Id == event.currentTarget.dataset.id) {
                console.log('applied discount is ==> ', data.selectedInventory.Applicable_Discoount__c);
                if (parseFloat(data.selectedInventory.Applicable_Discoount__c) <= 0) {
                    let elm = this.template.querySelectorAll('.discountClass')[index];
                    elm.setCustomValidity('Please enter a valid amount.');
                    elm.reportValidity();
                    elm.scrollIntoView({ behavior: 'smooth', block: 'start' });
                } else {

                    this.showToast('success', 'Discount Applied', 'success');
                    data.discountAmount = (data.selectedInventory.Unit_Price_Number__c * data.selectedInventory.Applicable_Discoount__c) / 100;
                    data.sellingPrice = data.selectedInventory.Unit_Price_Number__c - data.discountAmount;
                    if (data.sellingPrice < data.minsellingPrice) {
                        this.showToast('error', 'Selling price cannot be less than the Minimum Selling Price. 1', 'error');
                        return;
                    }
                    data.netAmount = this.calulateNetAmountWithDiscountedOtherCharges(data);//data.sellingPrice + data.otherCharges + data.regFeesWithVatRate + data.vatAmount;
                    data.isDiscountApplied = true;
                    this.selectedInventoryId = event.target.name;

                    data.schedulePPLineItemsRowLevel.filter((ppLineItems) => {
                        ppLineItems.percentAmount = (data.sellingPrice * ppLineItems.SPPercent) / 100;
                    });
                }
            }
        });
        this.preparingSelectedInventoriesWrapperToBeUpdate(this.displaySelectedInventories);
    }

    calulateNetAmountWithDiscountedOtherCharges(data) {
        console.log('data =====> ', JSON.stringify(data));
        var totalOtherCharges = 0;
        try {
            if (data.listOfOtherCharges != null && data.listOfOtherCharges != undefined) {
                data.listOfOtherCharges.filter((oc) => {
                    console.log('oc ==> ', JSON.stringify(oc));
                    if (oc.chargesType.includes('Percentage')) {
                        oc.chargesAmount = (oc.chargesPercentageRate != 0) ? (oc.chargesPercentageRate * data.sellingPrice) / 100 : oc.chargesAmount;
                        oc.chargesAmount += (oc.chargesVatRate != 0) ? (oc.chargesAmount * oc.chargesVatRate) / 100 : oc.chargesAmount;
                    }
                    totalOtherCharges += oc.chargesAmount;
                })
                data.otherCharges = totalOtherCharges;
            }

            if (data.regisFeesPercentage != null && data.regisFeesPercentage > 0) {
                data.regisFees = (data.regisFeesPercentage * data.sellingPrice) / 100;
                data.regFeesWithVatRate = (data.regFeesVatRate != null && data.regFeesVatRate != 0) ? data.regisFees + (data.regisFees * data.regFeesVatRate) / 100 : data.regisFees;
            }
            if (data.vatRate != null && data.vatRate > 0) {
                data.vatAmount = (data.sellingPrice * data.vatRate) / 100;
            }
            console.log('data after charges prepared=====> ', JSON.stringify(data));
            return data.sellingPrice + data.otherCharges + data.regFeesWithVatRate + data.vatAmount;
        } catch (error) { console.log('error ==>', error.message) }

    }

    @track isView = true;
    handleAmendPaymentPlan() {
        this.isSelectedPPModificationsView = false;
        this.isSelectedPPModificationsEdit = true;
        this.isView = false;
    }

    handleTokenAmountChangeValidation(event) {
        let elemname = event.target.name;
        let inputvalue = parseInt(event.target.value);
        
        let abc = this.proceedSelectedInventoryData.filter((data) => {
            if (data.inventory.Id == event.currentTarget.dataset.id) {
                let thresholdValue = data.inventory.Token_Amount_Number__c;
                console.log("thresholdValue ==> ", thresholdValue);
                // if (elemname == 'tokenamount') data.newTokenAmount = (event.target.value != '' && event.target.value != null && event.target.value != undefined) ? parseInt(event.target.value) : 0;
                if (elemname == 'jvamount') {
                    if ((inputvalue != '' && inputvalue != null && inputvalue != undefined)) {
                        console.log('data.inventory.Min_Selling_Price__c: ', data.inventory.Min_Selling_Price__c);
                        if (inputvalue >= data.inventory.Min_Selling_Price__c) {
                            data.newjvamount = parseInt(event.target.value);
                        } else {
                            this.showToast('error', 'JV Amount should be more than the Minimum Selling Price.', 'error');
                            data.newjvamount = parseInt(event.target.value);
                        }
                    }
                } 

                if(elemname == "tokenamount") {
                    if(inputvalue > 0 && inputvalue >= thresholdValue) {
                        data.newTokenAmount = inputvalue;
                    } else {
                        if(thresholdValue != undefined){
                            this.showToast('error', `Token Amount should be greater than ${thresholdValue}`, 'error');
                            data.newTokenAmount = inputvalue;
                        }
                        
                    }
                }

            }
            return data;
        });
    }

    handleTokenAmountChange(event) {
        console.log('inventory id is => ', event.currentTarget.dataset.id, ' new token amount is ==> ', event.target.value);
        let elemname = event.target.name;
        let inputvalue = parseInt(event.target.value);
        let inventoryId = event.currentTarget.dataset.id

        this.proceedSelectedInventoryData = this.proceedSelectedInventoryData.filter((data) => {
            let thresholdValue = data.inventory.Token_Amount_Number__c;
            
            if (data.inventory.Id == inventoryId) {
                if (elemname == 'tokenamount') data.newTokenAmount = (event.target.value != '' && event.target.value != null && event.target.value != undefined) ? parseInt(event.target.value) : 0;
                if (elemname == 'jvamount') {
                    if ((event.target.value != '' && event.target.value != null && event.target.value != undefined)) {
                        console.log('data.inventory.Min_Selling_Price__c: ', data.inventory.Min_Selling_Price__c);
                        data.newjvamount = parseInt(event.target.value);
                        if (event.target.value >= data.inventory.Min_Selling_Price__c) {
                            data.newjvamount = parseInt(event.target.value);
                        } else {
                            // this.showToast('error', 'JV Amount should be more than the Minimum Selling Price.', 'error');
                            data.newjvamount = parseInt(event.target.value);
                            // data.newjvamount = data.inventory.Min_Selling_Price__c;
                        }
                    }
                }

                if(elemname == "tokenamount") {
                    data.newTokenAmount = inputvalue;
                    data.defaultTokenAmount = thresholdValue;
                }

            }
            return data;
        });
        this.displaySelectedInventories = this.displaySelectedInventories.filter((data) => {
            console.log("display selected Inv Data ==>", JSON.stringify(data));
            if (data.selectedInventory.Id == event.currentTarget.dataset.id) {
                if (elemname == 'tokenamount') data.newTokenAmount = inputvalue;
                if (elemname == 'jvamount') data.newjvamount = inputvalue; 
            }
            return data;
        });
        this.buyerProceedHandler();
        console.log('this.proceedSelectedInventoryData after update => ', JSON.stringify(this.proceedSelectedInventoryData));
    }

    handleFinalPaymentPlan(event) {
        console.log('inventory id is => ', event.currentTarget.dataset.id, ' new selected plan is ==> ', event.target.value);
        this.proceedSelectedInventoryData = this.proceedSelectedInventoryData.filter((data) => {
            if (data.inventory.Id == event.currentTarget.dataset.id) {
                data.selectedPaymentPlan = event.target.value;
            }
            return data;
        });
        this.displayFinalPreviewInventory = this.displayFinalPreviewInventory.filter((data) => {
            if (data.inventory.Id == event.currentTarget.dataset.id) {
                data.selectedOption = event.target.value;
            }
            return data;
        });
        console.log('this.proceedSelectedInventoryData after update => ', JSON.stringify(this.proceedSelectedInventoryData));
        console.log('this.displayFinalPreviewInventory after update => ', JSON.stringify(this.displayFinalPreviewInventory));
    }

    handlePrevieeCancel() {
        this.displayPreview = false;
    }

    handlePreviewInventory() {
        this.displayPreview = true;
        console.log('finalPreviewInventories => Preview 11', JSON.stringify(this.finalPreviewInventories));
        for (var i = 0; i < this.finalPreviewInventories.length; i++) {
            console.log('this.finalPreviewInventories[i] ==> 11', this.finalPreviewInventories[i]);
        }
    }

    uploadDocument(leadId) {
        console.log(leadId);
        addAttachment({ recordId: leadId, docId: this.docId })
            .then(data => {
                console.log('uploaded');
            })
            .catch(error => {
                console.log(error);
                this.showToast('error', JSON.stringify(error), 'error');
            })
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant, mode: 'dismissible' })
        );
    }

    @track docName = '';
    handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        console.log(uploadedFiles);
        this.docId = uploadedFiles[0].documentId;
        this.docName = uploadedFiles[0].name;
        console.log(this.docName);
    }

    showLeadScreen = false;
    showSalesBookingScreen = true;
    @track sumOfAllTokenAmount = 0
    handleNextLead() {
        let isRequiredDetected = false;
        let unAvailableStatusDetected = false;
        let invalidJVamt = false;
        if (this.validateInventorySelection()) return;
        this.proceedSelectedInventoryData.filter((data, index) => {
            console.log('index ==> ', index);
            console.log('data ==> ', JSON.stringify(data));
            if (data.newjvamount) {
                if (data.newjvamount < data.inventory.Min_Selling_Price__c) {
                    this.showToast('error', 'JV Amount should be more than the Minimum Selling Price.', 'error');
                    invalidJVamt = true;
                    let elm = this.template.querySelectorAll('.newjvClass')[index];
                    elm.setCustomValidity('JV Amount should be more than the Minimum Selling Price.');
                    elm.reportValidity();
                    elm.scrollIntoView({ behavior: 'smooth', block: 'start' });
                    isRequiredDetected = true;
                }
            }
            if (data.sellingPrice < data.inventory.Min_Selling_Price__c) {
                this.showToast('error', 'Selling price cannot be less than the Minimum Selling Price. 2', 'error');
                isRequiredDetected = true;
            }
            if (data.newTokenAmount != null && data.newTokenAmount != undefined && data.newTokenAmount != '' && data.newTokenAmount != NaN) {
                if (data.newTokenAmount <= 0) {
                    console.log('minus value detected if');
                    let elm = this.template.querySelectorAll('.newTokenClass')[index];
                    elm.setCustomValidity('Please enter a valid amount.');
                    elm.reportValidity();
                    elm.scrollIntoView({ behavior: 'smooth', block: 'start' });
                    isRequiredDetected = true;
                } else {
                    console.log('minus value detected else');
                    let elm = this.template.querySelectorAll('.newTokenClass')[index];
                    elm.setCustomValidity('');
                    elm.reportValidity();
                }

            } 
            if(parseInt(data.newTokenAmount) < parseInt(data.defaultTokenAmount)) {
                let elm = this.template.querySelectorAll('.newTokenClass')[index];
                elm.setCustomValidity(`Token amount should be greater than ${data.defaultTokenAmount}`);
                elm.reportValidity();
                isRequiredDetected = true;
            }
            if (this.isJVUnit && data.newjvamount != null && data.newjvamount != undefined && data.newjvamount != '' && data.newjvamount != NaN) {
                if (data.newjvamount <= 0) {
                    console.log('minus value detected if');
                    let elm = this.template.querySelectorAll('.newjvClass')[index];
                    elm.setCustomValidity('Please enter a valid amount.');
                    elm.reportValidity();
                    elm.scrollIntoView({ behavior: 'smooth', block: 'start' });
                    isRequiredDetected = true;
                } else {
                    console.log('minus value detected else');
                    let elm = this.template.querySelectorAll('.newjvClass')[index];
                    elm.setCustomValidity('');
                    elm.reportValidity();
                }

            } else if (this.isJVUnit) {
                let elm = this.template.querySelectorAll('.newjvClass')[index];
                elm.setCustomValidity('Token amount should not be 0 or blank');
                elm.reportValidity();
                isRequiredDetected = true;
            }
            console.log('data.newTokenAmount ==> ', data.newTokenAmount);
            console.log('data ==> ', JSON.stringify(data));
            console.log('status ==> ' + data.inventory.Inventory_Status__c);
            if (!data.inventory.Inventory_Status__c.includes('Available')) {
                console.log('unavailable found ==> ' + data.inventory.Inventory_Status__c);
                unAvailableStatusDetected = true;
            }
        });
        if (unAvailableStatusDetected) {
            this.showToast('error', 'You cannot proceed with the Non Available Inventories.', 'error');
        }
        if (!isRequiredDetected && !unAvailableStatusDetected) {
            this.showLeadScreen = true;
            this.showSalesBookingScreen = false;
            this.buyerProceedHandler();
        }
    }

    CLASSIFICATIONS = {
        BULK_BOOKING: 'Bulk Booking',
        FLOOR_BOOKING: 'Floor Booking Only',
        STANDARD: 'Standard',
        FLOOR_WITH_HALF_WING: 'Floor Booking with Half Wing',
        HALF_WING_ONLY: 'Half Wings Only',
        HALF_WING_1: 'Half Wing -1',
        HALF_WING_2: 'Half Wing -2'
    };

    validateInventorySelection() {
        console.log("inventory List ==>", JSON.stringify(this.inventoryData));
        let hasError = false;
        const bulkBookingInventories = [];
        const floorBookingInventories = [];
        const stdBookingIv = [];
        let groupedInventory = this.createInventoryFloorClassification(this.inventoryData);

        console.log("groupedInventory ==>", JSON.stringify(groupedInventory));
        this.proceedSelectedInventoryData.forEach(inv => {
            console.log("inv ==>", inv.inventory.Classification__c)
            if (inv.inventory.Classification__c === this.CLASSIFICATIONS.BULK_BOOKING) {
                bulkBookingInventories.push(inv);
            } else if (inv.inventory.Classification__c === this.CLASSIFICATIONS.FLOOR_BOOKING) {
                floorBookingInventories.push(inv);
            } else if (inv.inventory.Classification__c === this.CLASSIFICATIONS.STANDARD) {
                stdBookingIv.push(inv)
            }
        });
        const areAllSelectedBulkBooking = (inventory) => inventory.Classification__c === this.CLASSIFICATIONS.BULK_BOOKING;

        console.log("is All Sales booking ==>", this.proceedSelectedInventoryData.every(areAllSelectedBulkBooking));
        console.log("this.proceedSelectedInventoryData ==>", JSON.stringify(this.proceedSelectedInventoryData));
        console.log("bulkBookingInventories ==>", JSON.stringify(bulkBookingInventories));
        let bulkCount = bulkBookingInventories.length;
        console.log('bulkCount ==>', bulkCount);

        if ((bulkCount > 0 && bulkCount < 2 && !(this.proceedSelectedInventoryData.every(areAllSelectedBulkBooking)))) {
            hasError = true;
            this.showToast('error', 'Bulk Booking is allowed for More than 2 Bulk Classified Inventories Only', 'error');
        }
        return hasError;
    }


    createInventoryFloorClassification(inventorydata) {
        console.log('inventorydata ==>', inventorydata);
        const groupedInventory = {};
        inventorydata.forEach((inventory) => {
            const { Classification__c, Floor__c } = inventory;
            if (!groupedInventory[Classification__c]) {
                groupedInventory[Classification__c] = {};
            }
            const floorKey = Floor__c || "Unassigned";
            if (!groupedInventory[Classification__c][floorKey]) {
                groupedInventory[Classification__c][floorKey] = [];
            }
            groupedInventory[Classification__c][floorKey].push(inventory);
        });
        return groupedInventory;
    }



    jvname;
    handleJVNameChange(event) {
        this.jvname = event.target.value;
    }

    displayPreviousHandler(event) {
        this.showLeadScreen = !event.detail;
        this.showSalesBookingScreen = event.detail;
        console.log('parent previous handler event => ', event.detail);
    }

    @track tokenPaymentDetail = new Object();
    buyerProceedHandler() {
        this.sumOfAllTokenAmount = 0;
        this.proceedSelectedInventoryData.filter((data) => {
            console.log('data.newTokenAmount ===> ', data.newTokenAmount);
            let tokenamount = (data.newTokenAmount != '' && data.newTokenAmount != undefined) ? data.newTokenAmount : 0;
            this.sumOfAllTokenAmount = this.sumOfAllTokenAmount + tokenamount;
        });
        this.tokenPaymentDetail.sumOfAllTokenAmount = this.sumOfAllTokenAmount;
        console.log('this.sumOfAllTokenAmount => ', this.sumOfAllTokenAmount);
    }

    @track selectedPaymentMode;
    handlePaymentMode(event) {
        this.selectedPaymentMode = event.target.value;
        if (this.selectedPaymentMode.includes('Cash')) {
            this.popRequiredCheck = false;
        } else {
            this.popRequiredCheck = true;
        }
        this.tokenPaymentDetail.selectedPaymentMode = this.selectedPaymentMode
        console.log('this.selectedPaymentMode ==> ', this.selectedPaymentMode);
        this.template.querySelector(".paymentMode").setCustomValidity('');
        this.template.querySelector(".paymentMode").reportValidity();
    }

    @track fileData = [];
    @track isPOPUploaded = false;

    async openfileUpload(event) {
        var isGreaterSizeDetected = false;
        const uploadedFiles = event.detail.files;
        console.log(' files  : ' + uploadedFiles);
        console.log(' files  : ' + JSON.stringify(uploadedFiles));
        this.fileData = [];
        const cvIds = [];
        uploadedFiles.forEach(itr => {
            cvIds.push(itr.contentVersionId);
        });
        try {
            let resultSizes = await getUploadedFilesSize({ contentVersionIds: cvIds });
            uploadedFiles.forEach((upfile) => {
                let result = resultSizes[upfile.contentVersionId];
                console.log('uploaded file size is ==> ', result);
                if (result.includes('MB')) {
                    console.log('inside mb');
                    var size = result.split(' ')[0];
                    console.log('size ==> ', size, ' size type ==> ', typeof parseFloat(size));
                    if (parseFloat(size) > 6) {

                        this.showToast('error', 'Cannot accept file with size more than 6MB.', 'error');
                        isGreaterSizeDetected = true;
                    } else {
                        isGreaterSizeDetected = false;
                        this.fileData.push({
                            'filename': upfile.name,
                            'fileType': upfile.mimeType,
                            'contentVersionId': upfile.contentVersionId,
                        });
                        this.isPOPUploaded = (this.fileData != null && this.fileData.length) ? true : false;
                        this.tokenPaymentDetail.fileData = this.fileData;
                        if (this.tokenPaymentDetail.fileData != undefined && this.tokenPaymentDetail.fileData != null && this.tokenPaymentDetail.fileData.length) {
                            let popFileUplead = this.template.querySelector(".popFileUplead");
                            if (popFileUplead) {
                                popFileUplead.setCustomValidity('');
                                popFileUplead.reportValidity();
                            }
                        }
                    }
                } else {
                    isGreaterSizeDetected = false;
                    this.fileData.push({
                        'filename': upfile.name,
                        'fileType': upfile.mimeType,
                        'contentVersionId': upfile.contentVersionId,
                    });
                    this.isPOPUploaded = (this.fileData != null && this.fileData.length) ? true : false;
                    this.tokenPaymentDetail.fileData = this.fileData;
                    if (this.tokenPaymentDetail.fileData != undefined && this.tokenPaymentDetail.fileData != null && this.tokenPaymentDetail.fileData.length) {
                        let popFileUplead = this.template.querySelector(".popFileUplead");
                        if (popFileUplead) {
                            popFileUplead.setCustomValidity('');
                            popFileUplead.reportValidity();
                        }
                    }
                }
            });
        } catch (error) {
            console.log('error ==> ', JSON.stringify(error));
        }

    }

    popDeleteHandler() {
        this.fileData = [];
        this.tokenPaymentDetail.fileData = null;
        this.isPOPUploaded = false;
    }
    @track availableDepositedAmount = 0;
    isShowAvailableAmount = false;

    handleEOIReferenceNumber(event) {
        console.log('event.detail.selectedRecord', JSON.stringify(event.detail.selectedRecord));
        //this.tokenPaymentDetail.eoiReferenceNumber = event.target.value;
        this.tokenPaymentDetail.eoiReferenceNumber = (JSON.stringify(event.detail.selectedRecord) != undefined) ? event.detail.selectedRecord.Id : null;
        console.log('this.tokenPaymentDetail.eoiReferenceNumber ==> ', this.tokenPaymentDetail.eoiReferenceNumber);
        if (this.tokenPaymentDetail.eoiReferenceNumber != null) {
            this.isLoading = true;
            getDepositeAmount({ eoiId: this.tokenPaymentDetail.eoiReferenceNumber }).then(result => {
                console.log('available deposited amount is ==> ', result);
                this.availableDepositedAmount = (result != null && result != '') ? result : 0;
                this.isLoading = false;
                this.isShowAvailableAmount = true;
            }).catch(error => {
                console.log('error ==> ', error);
                this.isLoading = false;
            })
        } else {
            this.isShowAvailableAmount = false;
            this.availableDepositedAmount = 0;
        }
    }

    eoidepositHandler(event) {
        console.log('deposite handler unit name ==> ', event.currentTarget.dataset.id);
        this.eoiSplitData.filter((eoi, index) => {
            if (eoi.UnitName == event.currentTarget.dataset.id) {
                eoi.amount = parseInt(event.target.value);
                let elm = this.template.querySelectorAll('.eoiDeposite')[index];
                elm.setCustomValidity("");
                elm.reportValidity();
            }
        })
        console.log('this.eoiSplitData after update amount ==> ', JSON.stringify(this.eoiSplitData));
    }

    popdepositHandler(event) {
        this.eoiSplitData.filter((eoi, index) => {
            if (eoi.UnitName == event.currentTarget.dataset.id) {
                eoi.popAmount = parseInt(event.target.value);
                let elm = this.template.querySelectorAll('.popDeposite')[index];
                elm.setCustomValidity("");
                elm.reportValidity();
            }
        })
        console.log('this.eoiSplitData after update amount ==> ', JSON.stringify(this.eoiSplitData));
    }

    @track listOfBuyers = [];
    proceedSalesBookingCreation() {
        this.isLoading = true;
        var eoiSum = 0;
        var popSum = 0;
        var tradeinAmount = 0;
        var isErrorDetected = false;
        console.log('this.defaultEOICheck: ' + this.defaultEOICheck);
        if (this.defaultEOICheck) {
            if ((this.tokenPaymentDetail.eoiReferenceNumber == '' || this.tokenPaymentDetail.eoiReferenceNumber == undefined || this.tokenPaymentDetail.eoiReferenceNumber == null)) {
                this.isLoading = false;
                isErrorDetected = true;
                this.template.querySelectorAll("c-custom-lookup-l-w-c-component").forEach(element => {
                    element.checkValidity();
                });
            } else {
                console.log('inside this.tokenPaymentDetail.eoiReferenceNumber ==> ', this.tokenPaymentDetail.eoiReferenceNumber);
                this.isLoading = false;
                this.eoiSplitData.filter((eoi, index) => {
                    if (eoi.amount < 0) {
                        isErrorDetected = true;
                        let elm = this.template.querySelectorAll('.eoiDeposite')[index];
                        elm.setCustomValidity("Please enter a valid amount.");
                        elm.reportValidity();
                    } else {
                        var tempeoi = (eoi.amount != '' && eoi.amount != null) ? eoi.amount : 0;
                        eoiSum = eoiSum + tempeoi;
                        console.log('eoiSum ==> ', eoiSum, ' eoi.amount ==> ', eoi.amount);
                    }
                });
            }
        }
        console.log('this.defaultPOPCheck: ' + this.defaultPOPCheck);
        if (this.defaultPOPCheck) {
            if (this.tokenPaymentDetail.selectedPaymentMode == undefined || this.tokenPaymentDetail.selectedPaymentMode == null || this.tokenPaymentDetail.selectedPaymentMode == '') {
                isErrorDetected = true;
                console.log('inside payment mode blank detected ==> this.tokenPaymentDetail.selectedPaymentMode ==> ', this.tokenPaymentDetail.selectedPaymentMode);
                this.template.querySelector(".paymentMode").setCustomValidity('Payment mode is required');
                this.template.querySelector(".paymentMode").reportValidity();
                this.isLoading = false;
            } else {
                this.isLoading = false;
                this.eoiSplitData.filter((eoi, index) => {
                    if (eoi.popAmount < 0) {
                        isErrorDetected = true;
                        let elm = this.template.querySelectorAll('.popDeposite')[index];
                        elm.setCustomValidity("Please enter a valid amount.");
                        elm.reportValidity();
                    } else {
                        var tempPop = (eoi.popAmount != '' && eoi.popAmount != null) ? eoi.popAmount : 0;
                        popSum = popSum + tempPop;
                        console.log('popSum ==> ', popSum, ' eoi.popAmount ==> ', eoi.popAmount, ' tempPop ==> ', tempPop);
                    }
                });
            }
        }
        console.log('this.defaultEOICheck: ' + this.defaultEOICheck);
        if (this.defaultTradeInCheck) {
            if ((this.tokenPaymentDetail.tradeinReferenceNumber == '' || this.tokenPaymentDetail.tradeinReferenceNumber == undefined || this.tokenPaymentDetail.tradeinReferenceNumber == null)) {
                this.isLoading = false;
                isErrorDetected = true;
                this.template.querySelectorAll("c-custom-lookup-l-w-c-component").forEach(element => {
                    element.checkValidity();
                });
            } else {
                console.log('inside this.tokenPaymentDetail.tradeinReferenceNumber ==> ', this.tokenPaymentDetail.tradeinReferenceNumber);
                this.isLoading = false;
                this.eoiSplitData.filter((eoi, index) => {
                    if (eoi.tradeinAmount < 0) {
                        isErrorDetected = true;
                        let elm = this.template.querySelectorAll('.eoiDeposite')[index];
                        elm.setCustomValidity("Please enter a valid amount.");
                        elm.reportValidity();
                    } else {
                        var tempeoi = (eoi.tradeinAmount != '' && eoi.tradeinAmount != null) ? eoi.tradeinAmount : 0;
                        tradeinAmount = tradeinAmount + tempeoi;
                        console.log('tradeinAmount ==> ', tradeinAmount, ' eoi.amount ==> ', eoi.tradeinAmount);
                    }
                });
            }
        }
        /* if (this.defaultEOICheck && (this.tokenPaymentDetail.eoiReferenceNumber == '' || this.tokenPaymentDetail.eoiReferenceNumber == undefined || this.tokenPaymentDetail.eoiReferenceNumber == null)) {
            this.isLoading = false;
            isErrorDetected = true;
            this.template.querySelectorAll("c-custom-lookup-l-w-c-component").forEach(element => {
                element.checkValidity();
            });
        } else if (this.defaultEOICheck && (this.tokenPaymentDetail.eoiReferenceNumber != '' && this.tokenPaymentDetail.eoiReferenceNumber != undefined && this.tokenPaymentDetail.eoiReferenceNumber != null)) {
            console.log('inside this.tokenPaymentDetail.eoiReferenceNumber ==> ', this.tokenPaymentDetail.eoiReferenceNumber);
            this.isLoading = false;
            this.eoiSplitData.filter((eoi, index) => {
                if (eoi.amount < 0) {
                    isErrorDetected = true;
                    let elm = this.template.querySelectorAll('.eoiDeposite')[index];
                    elm.setCustomValidity("Please enter a valid amount.");
                    elm.reportValidity();
                } else {
                    var tempeoi = (eoi.amount != '' && eoi.amount != null) ? eoi.amount : 0;
                    eoiSum = eoiSum + tempeoi;
                    console.log('eoiSum ==> ', eoiSum, ' eoi.amount ==> ', eoi.amount);
                }
            })
        } */
        /* if (this.defaultPOPCheck && (this.tokenPaymentDetail.selectedPaymentMode == undefined || this.tokenPaymentDetail.selectedPaymentMode == null || this.tokenPaymentDetail.selectedPaymentMode == '')) {
            isErrorDetected = true;
            console.log('inside payment mode blank detected ==> this.tokenPaymentDetail.selectedPaymentMode ==> ', this.tokenPaymentDetail.selectedPaymentMode);
            this.template.querySelector(".paymentMode").setCustomValidity('Payment mode is required');
            this.template.querySelector(".paymentMode").reportValidity();
            this.isLoading = false;

        } else if (this.defaultEOICheck && (this.tokenPaymentDetail.selectedPaymentMode != undefined && this.tokenPaymentDetail.selectedPaymentMode != null && this.tokenPaymentDetail.selectedPaymentMode != '')) {
            this.isLoading = false;
            this.eoiSplitData.filter((eoi, index) => {
                if (eoi.popAmount < 0) {
                    isErrorDetected = true;
                    let elm = this.template.querySelectorAll('.popDeposite')[index];
                    elm.setCustomValidity("Please enter a valid amount.");
                    elm.reportValidity();
                } else {
                    var tempPop = (eoi.popAmount != '' && eoi.popAmount != null) ? eoi.popAmount : 0;
                    popSum = popSum + tempPop;
                    console.log('popSum ==> ', popSum, ' eoi.popAmount ==> ', eoi.popAmount, ' tempPop ==> ', tempPop);
                }
            })
        } */
        if (!this.dealsData || !this.dealsData.length) {
            // if (((this.dealsData[2].selectedManagerId == '' || this.dealsData[2].selectedManagerId == undefined || this.dealsData[2].selectedManagerId == null) || (this.dealsData[0].selectedManagerId == '' || this.dealsData[0].selectedManagerId == undefined || this.dealsData[0].selectedManagerId == null) || (this.isPropertyConsultant && (this.dealsSplitData[0].salesExecutiveId == '' || this.dealsSplitData[0].salesExecutiveId == undefined || this.dealsSplitData[0].salesExecutiveId == null)))) {
            this.template.querySelector(".paymentMode").setCustomValidity('');
            this.template.querySelector(".paymentMode").reportValidity();
            this.isLoading = false;
            isErrorDetected = true;
            this.template.querySelectorAll("c-custom-lookup-l-w-c-component").forEach(element => {
                element.checkValidity();
            });
        } else {
            console.log('inside else 11111');
            if (!isErrorDetected && this.defaultEOICheck) {//&& this.availableDepositedAmount != 0
                console.log('this.tokenPaymentDetail.eoiReferenceNumber ==> ', this.tokenPaymentDetail.eoiReferenceNumber);
                if (eoiSum > this.availableDepositedAmount) {
                    isErrorDetected = true;
                    this.showToast('error', 'The total allocated amount must not exceed the available amount.', 'error');
                } else {
                    //this.availableDepositedAmount = this.availableDepositedAmount - eoiSum;
                }
                this.isLoading = false;
            }
            if (!isErrorDetected && this.defaultTradeInCheck) {//&& this.availableDepositedAmount != 0
                console.log('this.tokenPaymentDetail.eoiReferenceNumber ==> ', this.tokenPaymentDetail.eoiReferenceNumber);
                if (tradeinAmount > this.availableTradeinAmount) {
                    isErrorDetected = true;
                    this.showToast('error', 'The total allocated amount must not exceed the available amount.', 'error');
                } else {
                    //this.availableDepositedAmount = this.availableDepositedAmount - eoiSum;
                }
                this.isLoading = false;
            }
            var eoiAndPOPSum = eoiSum + popSum + tradeinAmount;
            console.log('eoiSum ==> ', eoiSum, ' popSum ==> ', popSum, 'this.availableDepositedAmount ==> ', this.availableDepositedAmount, 'eoiAndPOPSum ==> ', eoiAndPOPSum, 'this.sumOfAllTokenAmount ==> ', this.sumOfAllTokenAmount);

            if (!isErrorDetected && (this.defaultEOICheck || this.defaultPOPCheck) && eoiAndPOPSum < this.sumOfAllTokenAmount) {// && this.tokenPaymentDetail.selectedPaymentMode != null  && this.tokenPaymentDetail.fileData != null
                isErrorDetected = true;
                this.showToast('error', 'Total amount allocated should be more or equals to total token amount.', 'error');
                this.isLoading = false;
            }
            console.log('this.defaultPOPCheck ==> ', this.defaultPOPCheck, ' this.defaultEOICheck ==> ', this.defaultEOICheck);
            /* if (!this.defaultPOPCheck && !this.defaultEOICheck) {
                isErrorDetected = true;
                this.showToast('error', 'We are unable to proceed until you provide the allocated token amount.', 'error');
                this.isLoading = false;
            } */
            console.log('this.agencyWrapper.isAgencyAvailable before if==> ', this.agencyWrapper.isAgencyAvailable);
            if (this.agencyWrapper.isAgencyAvailable == 'Yes') {
                if (this.agencyWrapper.unregistredAgency == null && this.agencyWrapper.agencyId == null) {
                    isErrorDetected = true;
                    this.isLoading = false;
                    this.template.querySelectorAll("c-custom-lookup-l-w-c-component").forEach(element => {
                        element.checkValidity();
                    });
                    this.template.querySelector('.unregistedAgency').setCustomValidity('Unregistered agency is required.');
                    this.template.querySelector('.unregistedAgency').reportValidity();
                }
            } else {
                console.log('this.agencyWrapper.isAgencyAvailable inside else ==> ', this.agencyWrapper.isAgencyAvailable);
                /* this.template.querySelectorAll("c-custom-lookup-l-w-c-component").forEach(element => {
                    element.checkValidity();
                }); */
                this.template.querySelector('.unregistedAgency')?.setCustomValidity('');
                this.template.querySelector('.unregistedAgency')?.reportValidity();
            }
            if (!isErrorDetected) {
                if (!this.isSelectedInventoriesAvailable) {
                    console.log('this.proceedSelectedInventoryData ===> inside this.isSelectedInventoriesAvailable check ==> ', JSON.stringify(this.proceedSelectedInventoryData));
                    var selectedInventoriesId = [];
                    this.proceedSelectedInventoryData.filter((inv) => {
                        selectedInventoriesId.push(inv.inventory.Id);
                    })
                    if (selectedInventoriesId.length > 0) {
                        console.log('selectedInventoriesId ==> ', JSON.stringify(selectedInventoriesId));
                        this.isLoading = true;
                        checkSelectedInventoriesStatus({
                            selectedInventoriesId: selectedInventoriesId
                        }).then(result => {
                            if (result != null) {
                                this.showToast('error', 'Inventories ' + JSON.stringify(result) + ' are no longer available for booking, Please go for other inventories', 'error');
                                this.isSelectedInventoriesAvailable = false;
                                this.isLoading = false;
                            } else {
                                this.isSelectedInventoriesAvailable = true;
                                this.proceedBookingAfterStatusCheck();
                            }

                        }).catch(error => {
                            this.showToast('error', JSON.stringify(error), 'error');
                            this.isLoading = false;
                        });
                    }

                }

            }
        }
    }

    proceedBookingAfterStatusCheck() {
        this.isLoading = true;
        if (!this.defaultPOPCheck) {
            this.tokenPaymentDetail.selectedPaymentMode = null;
            this.tokenPaymentDetail.fileData = null;
        }
        if (!this.defaultEOICheck) {
            this.tokenPaymentDetail.eoiReferenceNumber = null;
        }
        this.proceedSelectedInventoryData.filter((inventory) => {
            this.eoiSplitData.filter((eoi) => {
                if (eoi.UnitName == inventory.inventory.Unit_Name__c) {
                    inventory.eoiAmount = this.defaultEOICheck && (eoi.amount != null && eoi.amount != undefined) ? parseInt(eoi.amount) : 0;
                    inventory.popAmount = this.defaultPOPCheck && (eoi.popAmount != null && eoi.popAmount != undefined) ? parseInt(eoi.popAmount) : 0;
                    inventory.tradeinAmount = this.defaultTradeInCheck && (eoi.tradeinAmount != null && eoi.tradeinAmount != undefined) ? parseInt(eoi.tradeinAmount) : 0;
                }
            })
        })
        createSalesBookingUpdated({
            leadId: this.leadId,
            inventoryList: this.proceedSelectedInventoryData,
            listOfPromotions: this.listOfPromotions,
            tokenPaymentDetails: this.tokenPaymentDetail,
            listOfBuyers: this.listOfBuyers,
            dealSplitDetails: this.dealsData,
            salesExecutiveDealsSplitData: this.dealsSplitData,
            availableDepositedAmount: this.availableDepositedAmount,
            eligibleDiscountId: this.appliedDiscountId,
            agencyWrapperParam: this.agencyWrapper,
            iseoipopcheckoff: (!this.defaultEOICheck && !this.defaultPOPCheck),
            jvname: this.isJVUnit ? this.jvname : ''
        }).then(result => {
            console.log('result ==> ', result);
            this.showToast('success', 'Sales booking created successfully', 'success');
            const cvIds = [];

            this.fileData.forEach(itr => {
                cvIds.push(itr.contentVersionId);
            });

            if (cvIds && cvIds.length) {
                associateCaseNContentVersions({ caseId: result, documents: cvIds })
                    .then((res) => {
                        this[NavigationMixin.Navigate]({
                            type: 'standard__recordPage',
                            attributes: {
                                recordId: result,
                                actionName: 'view'
                            }
                        });
                        this.isLoading = false;
                    })
                    .catch((error) => {
                        this.showToast('error', error.body.message, 'error');
                        this[NavigationMixin.Navigate]({
                            type: 'standard__recordPage',
                            attributes: {
                                recordId: result,
                                actionName: 'view'
                            }
                        });
                        this.isLoading = false;
                    });
            } else {
                this[NavigationMixin.Navigate]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: result,
                        actionName: 'view'
                    }
                });
                this.isLoading = false;
            }
        }).catch(error => {
            console.log('error => ', JSON.stringify(error));
            this.isLoading = false;
            this.showToast('error', error.body.message, 'error');
            this.isSelectedInventoriesAvailable = false;
        });
    }
    @track defaultTradeInCheck = false;
    @track availableTradeinAmount;
    @track isShowTradeinAvailableAmount;
    defaultTradeInCheckHandler(event) {
        this.defaultTradeInCheck = event.target.checked;
    }
    handleTradeInRefChange(event) {
        console.log('event.detail.selectedRecord', JSON.stringify(event.detail.selectedRecord));
        this.tokenPaymentDetail.tradeinReferenceNumber = (JSON.stringify(event.detail.selectedRecord) != undefined) ? event.detail.selectedRecord.Id : null;
        console.log('this.tokenPaymentDetail.tradeinReferenceNumber ==> ', this.tokenPaymentDetail.tradeinReferenceNumber);
        if (this.tokenPaymentDetail.tradeinReferenceNumber != null) {
            this.isLoading = true;
            getTradeInAmount({ eoiId: this.tokenPaymentDetail.tradeinReferenceNumber }).then(result => {
                console.log('available deposited amount is ==> ', result);
                this.availableTradeinAmount = (result != null && result != '') ? result : 0;
                this.isLoading = false;
                this.isShowTradeinAvailableAmount = true;
            }).catch(error => {
                console.log('error ==> ', error);
                this.isLoading = false;
            })
        } else {
            this.isShowTradeinAvailableAmount = false;
            this.availableTradeinAmount = 0;
        }
    }
    tradeindepositHandler(event) {
        console.log('deposite handler unit name ==> ', event.currentTarget.dataset.id);
        this.eoiSplitData.filter((eoi, index) => {
            if (eoi.UnitName == event.currentTarget.dataset.id) {
                eoi.tradeinAmount = parseInt(event.target.value);
                let elm = this.template.querySelectorAll('.tradeinDeposite')[index];
                elm.setCustomValidity("");
                elm.reportValidity();
            }
        })
    }

    @track isTokenPaymentDetails = false;
    leadId = '';
    @track dealsSplitManagers = [];
    @track eoiSplitData = [];
    @track projectIdForEOIReference = '';
    @track isPropertyConsultant = false;
    @track eoirecordId;
    tokenPaymentDetailsHandler(event) {
        this.leadInfo = event.detail.entireLeadInfo;
        this.buyersList = event.detail.listOfBuyers;
        this.backToFileUpload = true;
        this.showSalesBookingScreen = false;
        this.showLeadScreen = false;
        console.log('project id is ==> ', this.projectIdForEOIReference);
        console.log(' List Of buyers ==> ', JSON.stringify(event.detail.listOfBuyers), ' LeadId ==> ', event.detail.LeadId);
        this.eoirecordId = event.detail.eoiId;
        if (this.eoirecordId) {
            this.defaultEOICheck = true;
            this.tokenPaymentDetail.eoiReferenceNumber = this.eoirecordId;
            this.handleEOIReferenceNumber({ detail: { selectedRecord: { Id: this.eoirecordId } } });
        }
        this.leadId = event.detail.LeadId;
        this.listOfBuyers = event.detail.listOfBuyers;
        this.isLoading = true;
        getDealSplitsRespectiveUsers().then(result => {
            this.dealsSplitManagers = result;
            this.isPropertyConsultant = this.dealsSplitManagers.isPCUser;
            console.log('this.isPropertyConsultant ==> ', this.isPropertyConsultant);
            console.log('this.dealsSplitManagers ==> ', JSON.stringify(this.dealsSplitManagers));
            this.dealsData.filter((elm) => {
                if (elm.index == 0) {
                    elm.actualManagerId = this.dealsSplitManagers.salesManagerId;
                    elm.selectedManagerId = this.dealsSplitManagers.salesManagerId;
                } else if ((elm.index == 1) && this.dealsSplitManagers.isSalesDirector) {
                    if (this.dealsSplitManagers.isSalesDirector) {
                        elm.isVisibleSalesDirector = !this.dealsSplitManagers.isSalesDirector;
                        elm.actualManagerId = this.dealsSplitManagers.salesDirectorId;
                        elm.selectedManagerId = this.dealsSplitManagers.salesDirectorId;
                    }
                } else {
                    elm.actualManagerId = this.dealsSplitManagers.headOfSalesId;
                    elm.selectedManagerId = this.dealsSplitManagers.headOfSalesId;
                }
            });
            this.isTokenPaymentDetails = event.detail.isTokenPaymentDetails;

            if (this.isTokenPaymentDetails) {
                var tempUnitList = [];
                this.proceedSelectedInventoryData.forEach((inv) => {
                    var tempUnit = {};
                    tempUnit.ProjectName = inv.inventory.Project__r.Name;
                    tempUnit.UnitName = inv.inventory.Unit_Name__c;
                    tempUnit.amount = 0;
                    tempUnit.popAmount = 0;
                    tempUnit.tokenAmount = inv.newTokenAmount;
                    tempUnitList.push(tempUnit);

                })
                this.eoiSplitData = [];
                this.eoiSplitData = [...tempUnitList];

                console.log('eoi units for the split data this.eoiSplitData==> ', JSON.stringify(this.eoiSplitData));
            }
            this.isLoading = false;
            console.log('this.dealsData ==> ', JSON.stringify(this.dealsData));
            this.dealsSplitData.filter((elm) => {
                if (elm.index == 0) {
                    elm.salesExecutiveId = this.dealsSplitManagers.salesExecutiveId;
                }
            });
            console.log('this.dealsSplitData ==> ', this.dealsSplitData);
        }).catch(error => {
            console.log('getDealSplitsRespectiveUsers ==> error ==> ', error.message);
            this.isLoading = false;
        });
    }
    leadInfo = {};
    buyersList = [];
    backToFileUpload = false;
    proceedPreviousFileUpload() {
        this.showLeadScreen = true;
        this.isTokenPaymentDetails = false;
        this.backToFileUpload = true;
        const child = this.template.querySelectorAll('[data-id="childComponent"]');
        console.log(" Child Component ==> ", child);
        console.log("this.buyersList ==>", JSON.stringify(this.buyersList));
    }

    redirectToUnitHandler(event) {
        console.log('redirectToUnitHandler => selected unit id is => ', event.currentTarget.dataset.id);
        this[NavigationMixin.GenerateUrl]({
            type: "standard__recordPage",
            attributes: {
                recordId: event.currentTarget.dataset.id,
                actionName: 'view'
            }
        }).then(url => {
            window.open(url, "_blank");
        });
    }

    @track isGeneratePDF = false;
    @track isGeneratePDFandEmail = false;

    // changes by amay
    @wire(directlyCreateSO)
    createSODirectly;

    @track salesOffersIds;
    get isViewSOButtonDisable() {
        return !this.salesOffersIds || !this.salesOffersIds;
    }
    @track isViewGeneratedSO = false;
    async viewSOHandler(event) {
        console.log('view generated SO handler');

        if (this.generaSOData.length > 0) {
            this.isViewGeneratedSO = true;
        } else {
            this.isViewGeneratedSO = false;
            this.showToast('', 'You cannot preview as the sales offer has not been generated.', 'error');
        }
        console.log('this.generaSOData ==> ', JSON.stringify(this.generaSOData));
        /* try {
            let result = await getSalesOfferFileLink({salesOfferId: this.soId});
            if(!result) console.log('no result returned, no sales offer found...', result);
            else{
                this[NavigationMixin.GenerateUrl]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: result,
                        actionName: 'view',
                    },
                }).then(url => {
                    window.open(url, "_blank");
                });
            }
        } catch (error) {
            console.log('error >> ', error);
        } */
    }

    viewSOCloseHandler(event) {
        this.isViewGeneratedSO = !event.detail.isClose;
    }

    generatePDFHandler(event) {
        console.log('proceed data before preparing generate so data ==> ' + JSON.stringify(this.proceedSelectedInventoryData));
        let buttonName = event.target.name;
        console.log('buttonName ==> ', buttonName);
        if (buttonName == 'Generate PDF') {
            this.isGeneratePDF = true;
            this.preparedGenerateSOData(this.proceedSelectedInventoryData);
            console.log('Generate PDF triggered');
        }

        this.showToast('', 'Sales Offer creation started', 'Success');
        console.log('check >>>> ', this.createSODirectly.data);
        let temp = {};
        temp.inventory = this.generaSOData;
        createSalesOfferRecordsWithoutLead({ 'SalesOfferWrapperJSON': JSON.stringify(temp) }).then((data) => {
            if (data) {
                this.salesOffersIds = data;
            }
        }).catch((error) => {
            console.log('error >> ', error);
        });

        // code to divert to a new page
        // var compDefinition = {
        //     componentDef: "c:generatePdf",
        //     attributes: {
        //         recordId: this.recordId,
        //         salesOfferWrapperObjList: this.generaSOData
        //     }
        // };
        // var encodedCompDef = btoa(JSON.stringify(compDefinition));

        // if (this.createSODirectly.data) {
        // } else {
        //     window.open('/one/one.app#' + encodedCompDef);
        // }
    }

    @track generaSOData = [];
    preparedGenerateSOData(generateSOData) {
        this.generaSOData = [];
        generateSOData.filter((data) => {
            var tempObj = {}
            tempObj.itemCode = data.inventory.Unit_Code__c;
            tempObj.itemId = data.inventory.Id;
            tempObj.noOfBedroom = data.inventory.No_of_Bedrooms__c;
            tempObj.areaSqft = data.inventory.Saleable_Area_sq_ft__c;
            tempObj.price = data.inventory.Unit_Price_Number__c;
            tempObj.tokenAmount = data.newTokenAmount;
            tempObj.unitType = data.inventory.Unit_Type__c;
            tempObj.selectedPaymentPlanId = data.selectedPaymentPlan;
            tempObj.projectName = data.inventory.Project__r.Name;
            tempObj.projectId = data.inventory.Project__r.Id;
            tempObj.paymentLines = [];
            if (data.scheduledPPLineItemsData != null && data.scheduledPPLineItemsData != undefined) {
                data.scheduledPPLineItemsData.filter((scheduledItems) => {
                    var tempObj2 = {}
                    tempObj2.installmentName = scheduledItems.SPName;
                    tempObj2.dueDate = (scheduledItems.SPDate != undefined && scheduledItems.SPDate != null) ? scheduledItems.SPDate : null;
                    tempObj2.milestoneName = scheduledItems.SPPayment_Milestone;
                    tempObj2.percent = scheduledItems.SPPercent;
                    tempObj.paymentLines.push(tempObj2);
                });
            } else {
                tempObj.paymentLines = null;
            }
            this.generaSOData.push(tempObj);
        })
        console.log('this.generaSOData ===> ', JSON.stringify(this.generaSOData));
    }

    closeModal(event) {
        let buttonName = event.target.name;
        if (buttonName == 'Generate PDF') {
            this.isGeneratePDF = false;
        } else if (buttonName == 'Generate PDF & Email') {
            this.isGeneratePDFandEmail = false;
        }
    }
    @track selectedPPId = '';
    @track selectedInventoryId = '';
    @track selectedPaymentPlanLineItems = [];
    @track unitPriceOfSelectedPP = 0;
    @track discountedPercentage = 0;
    @track isShowPromotion = false;
    @track selectedInventoryIdForPromotion = '';
    @track selectedInventoryWrapper = {};
    selectedPaymentPlanModalHandler(event) {
        this.selectedPaymentPlanLineItems = [];
        this.isView = true;
        this.selectedPPId = event.currentTarget.dataset.id;
        this.selectedInventoryId = event.target.name;
        this.displaySelectedInventories.filter((inventory) => {
            console.log('inventory.schedulePPLineItemsRowLevel ==> ', JSON.stringify(inventory.schedulePPLineItemsRowLevel));
            if (inventory.selectedInventory.Id == this.selectedInventoryId) {
                this.selectedPaymentPlanLineItems = inventory.schedulePPLineItemsRowLevel;
                console.log('inventory.schedulePPLineItemsRowLevel matched ==> ', JSON.stringify(inventory.schedulePPLineItemsRowLevel));
            }
        })
        this.isSelectedPPModificationsView = true;
        this.isSelectedPPModificationsEdit = false;
        console.log('this.selectedPaymentPlanLineItems ==> ', JSON.stringify(this.selectedPaymentPlanLineItems));
    }

    promotionApplicationHandler(event) {
        this.selectedInventoryIdForPromotion = event.currentTarget.dataset.id;
        this.isShowPromotion = true;
        this.displaySelectedInventories.filter((inventory) => {
            if (inventory.selectedInventory.Id == event.currentTarget.dataset.id) {
                this.selectedInventoryWrapper = inventory;
            }
        })
    }

    @track listOfPromotions;
    promotionProceedHandler(event) {
        console.log('proceed handler called');
        console.log('event.detail.selectedInventoryData ==> ', JSON.stringify(event.detail.selectedInventoryData));
        try {
            this.listOfPromotions = event.detail.promotionData;
            console.log('this.listOfPromotions: ',JSON.stringify(this.listOfPromotions));
            // this.displaySelectedInventories.forEach((itr)=>{
            //     console.log(itr);
            // });
            
            var tempdisplaySelectedInventories = [...this.displaySelectedInventories];
            var tempdisplaySelectedInventoriesToUpdate = [];
            tempdisplaySelectedInventories.filter((inventoryObj) => {
                var inventory = { ...inventoryObj };
                event.detail.selectedInventoryData.forEach((itr)=>{
                    if (inventory.selectedInventory.Id == itr.selectedInventory.Id) {
                        inventory = {}
                        inventory = { ...itr };
                        inventory.listOfOtherCharges = [...itr.listOfOtherCharges];
                        inventory.promotionList = [...event.detail.promotionData];
                        tempdisplaySelectedInventoriesToUpdate.push(inventory);
                    }
                });
            })
            this.isShowPromotion = false;
            this.displaySelectedInventories = [];
            this.displaySelectedInventories = [...tempdisplaySelectedInventoriesToUpdate];
            console.log('after promotion proceed ==> ', JSON.stringify(this.displaySelectedInventories));
            this.preparingSelectedInventoriesWrapperToBeUpdate(this.displaySelectedInventories);
            

        } catch (error) { console.log('error ====> ', JSON.stringify(error)); }

    }

    promotionCloseHandler(event) {
        this.isShowPromotion = false;
    }

    selectedPPModCompHandler(event) {
        this.isSelectedPPModificationsView = !event.detail;
        this.isSelectedPPModificationsEdit = !event.detail;
    }

    @track headerLevelAmendPaymentPlanLineItems;
    @track isChangedPaymentPlanLineItems = false
    scheduledPPLineItemsHandler(event) {
        this.isSelectedPPModificationsView = !event.detail.isCloseModal;
        this.isSelectedPPModificationsEdit = !event.detail.isCloseModal;
        console.log('event.details ==> ', JSON.stringify(event.detail));
        console.log('this.displaySelectedInventories ==> 1195 ==> ', JSON.stringify(this.displaySelectedInventories));
        this.displaySelectedInventories.filter((inventory) => {
            inventory.schedulePPLineItemsRowLevel = [];
            event.detail.schedulePPLineItemsWrapper.filter((ppLineItems) => {
                var tempObj = { ...ppLineItems };
                this.isAppliedDLD = inventory.isAppliedDLD;
                if (tempObj.index == 1) {
                    if (inventory.isAppliedDLD) {
                        tempObj.percentAmount = ((inventory.sellingPrice * tempObj.SPPercent) / 100);
                    } else {
                        tempObj.percentAmount = (inventory.sellingPrice * tempObj.SPPercent) / 100;
                    }
                } else {
                    tempObj.percentAmount = (inventory.sellingPrice * tempObj.SPPercent) / 100;
                }
                inventory.schedulePPLineItemsRowLevel.push(tempObj);
            });
            this.isChangedPaymentPlanLineItems = event.detail.isChangedSPP;
            console.log('Inventory after append payment plans ==> ', JSON.stringify(inventory));
        });
        this.preparingSelectedInventoriesWrapperToBeUpdate(this.displaySelectedInventories);
        this.headerLevelAmendPaymentPlanLineItems = event.detail.schedulePPLineItemsWrapper;
    }

    // Added on 19/Dec
    modalCloseGeneratePDF(event) {
        this.isGeneratePDF = event.detail;
    }

    modalCloseGeneratePDFEmail(event) {
        this.isGeneratePDFandEmail = event.detail;
    }
    /* deals split methods and properies start here */
    @track dealsData = [{ index: 0, roles: 'Sales Manager', actualManagerId: '', selectedManagerId: '', deleteDisabled: true, isManager: true, isDealsSplit: true, isRequired: true, isVisibleSalesDirector: false, isSalesDirector: false }, { index: 1, roles: 'Sales Director', actualManagerId: '', selectedManagerId: '', deleteDisabled: false, isManager: false, isDealsSplit: true, isRequired: false, isVisibleSalesDirector: true, isSalesDirector: true }, { index: 2, roles: 'HOS', actualManagerId: '', selectedManagerId: '', deleteDisabled: false, isManager: false, isDealsSplit: true, isRequired: false, isVisibleSalesDirector: false, isSalesDirector: false }];
    @track dealsSplitData = [{ index: 0, roles: 'Sales Executive 1', salesExecutive: '', isDealsSplit: true, isSalesExecutive: true, salesExecutiveId: '', isDisabled: true, isRequired: true }];//,{index : 1 ,roles : 'Sales Executive 2' , salesExecutive : '' , isDealsSplit : true,isSalesExecutive : true, salesExecutiveId : '' , isDisabled : false , isRequired : false},{index : 2 ,roles : 'Sales Executive 3' , salesExecutive : '' , isDealsSplit : true,isSalesExecutive : true, salesExecutiveId : '' , isDisabled : false , isRequired : false}
    @track dealsRolesOptions = [];
    @track dealsIndex = 0;
    @track SelectedManager;
    @wire(gerUserRoles)
    userRoles({ error, data }) {
        console.log('data ==> ', JSON.stringify(data));
        if (data) {
            this.SelectedManager = 'Manager';
            for (let i = 0; i < data.length; i++) {
                this.dealsRolesOptions.push({ 'label': data[i].Name, 'value': data[i].Id });
            }
        } else if (error) {
            this.error = error;
            console.log('error ==> ', JSON.stringify(error));
        }
    }

    addDeals() {
        this.dealsSplitData.push({ index: this.dealsSplitData.length, roles: 'Sales Executive ' + (this.dealsSplitData.length + 1), salesExecutive: '', isDealsSplit: true, isSalesExecutive: true, salesExecutiveId: '' });
        this.isHOSDisplay = this.dealsSplitData.length < 3 ? false : true;
    }

    lookupChangeHandler(event) {
        if (JSON.stringify(event.detail.selectedRecord) != undefined) {
            if (event.detail.isManager) {
                this.dealsData[0].selectedManagerId = event.detail.selectedRecord.Id;
            } else if (event.detail.isManager == false && event.detail.isSalesExecutive == false && event.detail.isSalesDirector == true) {
                this.dealsData[1].selectedManagerId = event.detail.selectedRecord.Id;
            } else if (event.detail.isManager == false && event.detail.isSalesExecutive == false && event.detail.isSalesDirector == false) {
                this.dealsData[2].selectedManagerId = event.detail.selectedRecord.Id;
            } else if (event.detail.isManager == false && event.detail.isSalesExecutive == true && event.detail.role == 'Sales Executive 1') {
                this.dealsSplitData[0].salesExecutiveId = event.detail.selectedRecord.Id;
            } else if (event.detail.isManager == false && event.detail.isSalesExecutive == true && event.detail.role == 'Sales Executive 2') {
                this.dealsSplitData[1].salesExecutiveId = event.detail.selectedRecord.Id;
            } else if (event.detail.isManager == false && event.detail.isSalesExecutive == true && event.detail.role == 'Sales Executive 3') {
                this.dealsSplitData[2].salesExecutiveId = event.detail.selectedRecord.Id;
            }
        } else {
            if (event.detail.isManager) {
                this.dealsData[0].selectedManagerId = '';
            } else if (event.detail.isManager == false && event.detail.isSalesExecutive == false && event.detail.isSalesDirector == true) {
                this.dealsData[1].selectedManagerId = '';
            } else if (event.detail.isManager == false && event.detail.isSalesExecutive == false && event.detail.isSalesDirector == false) {
                this.dealsData[2].selectedManagerId = '';
            } else if (event.detail.isManager == false && event.detail.isSalesExecutive == true && event.detail.role == 'Sales Executive 2') {
                this.dealsSplitData[1].salesExecutiveId = '';
            } else if (event.detail.isManager == false && event.detail.isSalesExecutive == true && event.detail.role == 'Sales Executive 3') {
                this.dealsSplitData[2].salesExecutiveId = '';
            }
        }
        console.log('this.dealsData => ', JSON.stringify(this.dealsData));
    }

    saveHandler(event) {
        console.log('save index id ==> ', event.currentTarget.dataset.id);
    }

    editDealsHandler(event) {
        console.log('editDealsHandler index id ==> ', event.currentTarget.dataset.id);
    }

    @track isHOSDisplay = false;
    removeDealsHandler(event) {
        //this.isHOSDisplay = false;
        this.dealsSplitData.splice(-1)
        this.isHOSDisplay = this.dealsSplitData.length < 3 ? false : true;
    }

    removeObjectFromListfunction(arr, attr, value) {
        var index = arr.length;
        var i = arr.length;
        while (i--) {
            if (arr[i]
                && arr[i].hasOwnProperty(attr)
                && (arguments.length > 2 && arr[i][attr] === value)) {

                arr.splice(i, 1);

            }
            else {
                let tempInd = --index;
                arr[i].index = tempInd;

            }
            console.log('arr ==> ', JSON.stringify(arr));
        }
        return arr;
    }

    handleRoleChange(event) {
        console.log('selected role id ==> ', event.target.value);
    }
    /* deals split methods and properies end here */
    /* pagination methods and properties for available invemtories start here */
    currentPage = 1;
    itemsPerPage = 10;
    disablePrev = true;
    disableNext = false;
    showPaginationButtonsForAvailableInventories = false;

    get pageSizes() {
        const maxRecords = this.inventoryData.length;
        const validPageSizes = [];
        for (let pageSize = 10; pageSize <= maxRecords; pageSize += 10) {
            validPageSizes.push({ label: String(pageSize), value: pageSize });
        }
        validPageSizes.push({ label: String(this.inventoryData.length), value: this.inventoryData.length });
        return validPageSizes;
    }

    get startRecord() {
        return (this.currentPage - 1) * this.itemsPerPage + 1;
    }

    get endRecord() {
        return Math.min(this.currentPage * this.itemsPerPage, this.inventoryData.length);
    }

    get paginatedAvailableInventoryList() {
        /* const start = (this.currentPage - 1) * this.itemsPerPage;
        const end = start + this.itemsPerPage;
        return this.inventoryData.slice(start, end); */

        let sortedData = [...this.inventoryData];
        console.log('this.sortedField ==> ', this.sortedField);
        console.log('this.sortedAscending ==> ', this.sortedAscending);
        /* console.log('aaaa ',a[this.sortedField]);
        console.log('bbbb ',b[this.sortedField]); */
        sortedData.sort((a, b) => {
            if (a[this.sortedField] === null || a[this.sortedField] === undefined) return -1;
            if (b[this.sortedField] === null || b[this.sortedField] === undefined) return 1;
            if (['Unit_Type__c', 'Classification__c'].includes(this.sortedField)) {
                if (a[this.sortedField] < b[this.sortedField]) { return this.sortedAscending ? -1 : 1; }
                if (a[this.sortedField] > b[this.sortedField]) { return this.sortedAscending ? 1 : -1; }
                return 0;
            } else {
                const fieldA = parseFloat(a[this.sortedField]);
                const fieldB = parseFloat(b[this.sortedField]);
                return this.sortedAscending ? fieldA - fieldB : fieldB - fieldA;
            }
        });
        console.log('this.searchedUnitCode ==> ', this.searchedUnitCode);
        const start = (this.currentPage - 1) * this.itemsPerPage;
        const end = start + this.itemsPerPage;
        return sortedData.slice(start, end);
    }

    handlePrevious() {
        if (this.currentPage > 1) {
            this.currentPage--;
            this.disableNext = false;
        }
        this.disablePrev = this.currentPage == 1;
    }

    handleNext() {
        if (this.currentPage < Math.ceil(this.inventoryData.length / this.itemsPerPage)) {
            this.currentPage++;
            this.disablePrev = false;
        }
        this.disableNext = this.currentPage >= Math.ceil(this.inventoryData.length / this.itemsPerPage);
    }

    handlePageSizeChange(event) {
        this.itemsPerPage = parseInt(event.detail.value, 10);
        this.currentPage = 1;
        this.disablePrev = this.currentPage === 1;
        this.disableNext = this.currentPage >= Math.ceil(this.inventoryData.length / this.itemsPerPage);
    }

    currentPageForSelectedInventories = 1;
    itemsPerPageForSelectedInventories = 10;
    disablePrevForSelectedInventories = true;
    disableNextForSelectedInventories = false;
    showPaginationButtonsForSelectedInventories = false;
    get pageSizesForSelectedInventies() {
        const maxRecords = this.displaySelectedInventories.length;
        const validPageSizes = [];
        for (let pageSize = 10; pageSize <= maxRecords; pageSize += 10) {
            validPageSizes.push({ label: String(pageSize), value: pageSize });
        }
        validPageSizes.push({ label: String(this.displaySelectedInventories.length), value: this.displaySelectedInventories.length });
        return validPageSizes;
    }

    get startRecordForSelectedInventies() {
        return (this.currentPageForSelectedInventories - 1) * this.itemsPerPageForSelectedInventories + 1;
    }

    get endRecordForSelectedInventies() {
        return Math.min(this.currentPageForSelectedInventories * this.itemsPerPageForSelectedInventories, this.displaySelectedInventories.length);
    }

    get paginatedForSelectedInventiesList() {
        const start = (this.currentPageForSelectedInventories - 1) * this.itemsPerPageForSelectedInventories;
        const end = start + this.itemsPerPageForSelectedInventories;
        return this.displaySelectedInventories.slice(start, end);
    }

    handlePreviousForSelectedInventies() {
        if (this.currentPageForSelectedInventories > 1) {
            this.currentPageForSelectedInventories--;
            this.disableNextForSelectedInventories = false;
        }
        this.disablePrevForSelectedInventories = this.currentPageForSelectedInventories == 1;
    }

    handleNextForSelectedInventies() {
        if (this.currentPageForSelectedInventories < Math.ceil(this.displaySelectedInventories.length / this.itemsPerPageForSelectedInventories)) {
            this.currentPageForSelectedInventories++;
            this.disablePrevForSelectedInventories = false;
        }
        this.disableNextForSelectedInventories = this.currentPageForSelectedInventories >= Math.ceil(this.displaySelectedInventories.length / this.itemsPerPageForSelectedInventories);
    }

    handlePageSizeChangeForSelectedInventies(event) {
        this.itemsPerPageForSelectedInventories = parseInt(event.detail.value, 10);
        this.currentPageForSelectedInventories = 1;
        this.disablePrevForSelectedInventories = this.currentPageForSelectedInventories === 1;
        this.disableNextForSelectedInventories = this.currentPageForSelectedInventories >= Math.ceil(this.displaySelectedInventories.length / this.itemsPerPageForSelectedInventories);
    }

    /* pagination methods and properties for selected inventories ends here */
    defaultEOICheckHandler(event) {
        this.defaultEOICheck = event.target.checked;
    }

    defaultPOPCheckHandler(event) {
        this.defaultPOPCheck = event.target.checked;
    }

    searchedUnitCodeChangeHandler(event) {
        this.searchedUnitCode = event.target.value;
        if (this.inventoryDataListForSearch.length > 0) {
            if (this.searchedUnitCode != '') {
                this.inventoryData = [];
                this.currentPage = 1;
                this.inventoryDataListForSearch.filter((inv) => {
                    if (inv.Unit_Code__c.includes(this.searchedUnitCode)) {
                        this.inventoryData.push(inv);
                    }
                    if ((this.inventoryData.length > 0) && this.inventoryData.length == this.selectedInventories.length) {
                        this.refs.masterCheckbox.checked = true;
                    } else {
                        this.refs.masterCheckbox.checked = false;
                    }
                })
                this.showPaginationButtonsForAvailableInventories = this.inventoryData.length > this.itemsPerPage ? true : false;
            } else {
                this.inventoryData = this.inventoryDataListForSearch;
                this.currentPage = 1;
                this.showPaginationButtonsForAvailableInventories = this.inventoryData.length > this.itemsPerPage ? true : false;
                if ((this.inventoryData.length > 0) && this.inventoryData.length == this.selectedInventories.length) {
                    this.refs.masterCheckbox.checked = true;
                } else {
                    this.refs.masterCheckbox.checked = false;
                }
            }

        }

        console.log('this.searchedUnitCode ==> ', this.searchedUnitCode);
    }

    get isAppliedDiscount(){
        return this.appliedDiscount && this.appliedDiscount.length > 1;
    }
    get isAppliedPromotion(){
        let isToDiabled = false;
        if(this.listOfPromotions && this.listOfPromotions.length){
            this.listOfPromotions.forEach((itr)=>{
                if(itr.isAppliedPromotion){
                    isToDiabled = true;
                }
            });
        }
        return isToDiabled;
    }


    appliedDiscountId;
    discountpercent = 0;
    manageSelectedDiscount(event, minimumSellingPricemsg, toastType) {
        console.log("apply Discount Call =>", JSON.stringify(event.detail));
        this.discountpercent = event.detail.selectedDiscount[0].Total_Discount_Percent__c;
        this.appliedDiscount = event.detail.selectedDiscount[0].Name;
        this.appliedDiscountId = event.detail.selectedDiscount[0].Id;
        this.displaySelectedInventories.forEach(data => {
            let newdiscountAmount = (data.selectedInventory.Unit_Price_Number__c * this.discountpercent) / 100;
            let newsellingPrice = data.selectedInventory.Unit_Price_Number__c - newdiscountAmount;

            if (newsellingPrice < data.minsellingPrice) {
                this.showToast(toastType ? toastType : 'error', minimumSellingPricemsg ? minimumSellingPricemsg : 'Selling price cannot be less than the Minimum Selling Price.', toastType ? toastType : 'error');
                this.discountpercent = null;
                this.appliedDiscount = null;
                this.appliedDiscountId = null;
                return;
            } else {
                data.selectedInventory.Applicable_Discoount__c = this.discountpercent;
                data.discountAmount = (data.selectedInventory.Unit_Price_Number__c * this.discountpercent) / 100;
                data.sellingPrice = data.selectedInventory.Unit_Price_Number__c - data.discountAmount;
                data.netAmount = this.calulateNetAmountWithDiscountedOtherCharges(data);//data.sellingPrice + data.otherCharges + data.regFeesWithVatRate + data.vatAmount;
                data.isDiscountApplied = true;
                data.schedulePPLineItemsRowLevel.filter((ppLineItems) => {
                    ppLineItems.percentAmount = (data.sellingPrice * ppLineItems.SPPercent) / 100;
                });
            }
        });
        this.preparingSelectedInventoriesWrapperToBeUpdate(this.displaySelectedInventories);
        this.closeDiscountModal();
    }
}