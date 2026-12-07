import { LightningElement, wire, track, api } from 'lwc';
import getRecordsByStatus from '@salesforce/apex/InventoryApprovalController.getRecordsByStatus';
import callServerSideApproval from '@salesforce/apex/InventoryApprovalController.serverApprovalAction';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import SobjectName from '@salesforce/schema/TabDefinition.SobjectName';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';


export default class
    extends LightningElement {
    @track inventoryRecords = [];
    @track error;
    @track selectedRecordIds = [];
    @track isLoading = false;
    @track PendingInventoryRecords = {}
    @track workItemIds = []
    @track wiredResult = []
    @track apexRecords = []
    @track inputComments;
    @track isCommentRequired = false;
    @track isApprovalButtonClicked = false;
    @track isShowModal = false;
    @api sObject
    @api showFileUploadButton
    @track projectId = ''
    @track buildingId = ''
    @track floorId = ''
    @track rcdType = ''
    @track statusVal = 'Pending'
    @track isPending = true;
    @track isPaymentPlan = false;
    @track isSalesBooking = false;


    @track columns = [];
    @track statusOptions = [
        { label: "Pending", value: "Pending" },
        { label: "Approved", value: "Approved" },
        { label: "Rejected", value: "Rejected" }
    ]
    @track gridData = [];

    @track gridColumns = [
        {
            label: '',
            type: 'checkbox',
            // fieldName: 'selectable',  // This will control the checkbox behavior
            typeAttributes: {
                disabled: { fieldName: 'disableCheckbox' } // Checkbox will be disabled for child records
            },
            cellAttributes: {
                alignment: 'center' // Align checkbox in the center
            }
        },
        { label: 'Name', fieldName: 'Name', type: 'text' },
        { label: 'Installment', fieldName: 'Installment__c', type: 'text' },
        { label: 'Percent', fieldName: 'Percent__c', type: 'number' },
        { label: 'Milestone Event', fieldName: 'Milestone_Event__c', type: 'text' },
        { label: 'Due Type', fieldName: 'Due_Type__c', type: 'text' },
        { label: 'Approval Status', fieldName: 'Status', type: 'text' },
        { label: 'Building', fieldName: 'Building_Name', type: 'text' },
        { label: 'Project', fieldName: 'Project_Name', type: 'text' },
        { label: 'Marketing Name', fieldName: 'Marketing_Name__c', type: 'text', wrapText: true },
        { label: 'Marketing Description', fieldName: 'Marketing_Description__c', type: 'text', wrapText: true }
    ];

    totalItems = 0;
    pageSize = 100;
    currentPage = 1;
    paginatedData = [];
    onLoad = false
    @track hideButtons = true


    connectedCallback() {
        this.checkSObjectType();
        this.onLoad = true;
        if (this.sObject == 'Inventory__c') {
            this.columns = [
                { label: 'Name', fieldName: 'Name' },
                { label: 'Project Name', fieldName: 'Project_Name' },
                { label: 'Building', fieldName: 'Building_Name' },
                { label: 'Floor', fieldName: 'Floor_Name' },
                { label: 'Reason For Approval', fieldName: 'Approval_Process_For__c' },
                { label: 'Approval Status', fieldName: 'Status' },
                { label: 'Unit Code', fieldName: 'Unit_Code__c' },
                { label: 'Unit Price', fieldName: 'Unit_Price_Number__c' },
                { label: 'Old Unit Price', fieldName: 'Old_Unit_Price__c' },
                { label: 'Minimum Selling Price', fieldName: 'Min_Selling_Price__c' },
                { label: 'Old Minimum Selling Price', fieldName: 'Old_Minimum_Selling_Price__c' },
                { label: 'Status', fieldName: 'Inventory_Status__c' },
                { label: 'Generic Inventory', fieldName: 'Generic_Inventory__c' },
                { label: 'Gross Area(Sq. Ft.)', fieldName: 'Gross_Area__c' },
                { label: 'Built Up Area(Sq. Ft.)', fieldName: 'Built_Up_area_sqft__c' },
                { label: 'Parking Allocation', fieldName: 'Parking_slot__c' },
            ];
        } else if (this.sObject == 'Payment_Plan__c') {
            this.columns = [
                { label: 'Name', fieldName: 'Name' },
                { label: 'Project Name', fieldName: 'Project_Name' },
                { label: 'Building', fieldName: 'Building_Name' },
                { label: 'Floor', fieldName: 'Floor_Name' },
                { label: 'Inventory', fieldName: 'Invetory_Name' },
                { label: 'Approval Status', fieldName: 'Status' },
                // { label: 'Status', fieldName: 'Status__c' },
                { label: 'Payment Plan Type', fieldName: 'Payment_Plan_Type__c' },
                { label: 'End Date', fieldName: 'End_Date__c' },
                { label: 'Start Date', fieldName: 'Start_Date__c' }
            ];
        } else if (this.sObject == 'Discounts__c') {
            this.columns = [
                { label: 'Project Name', fieldName: 'Project_Name' },
                { label: 'Building', fieldName: 'Building_Name' },
                { label: 'Name', fieldName: 'Name' },
                { label: 'Record Type', fieldName: 'recType' },
                { label: 'Standard Discount', fieldName: 'Standard_Discount_Percent__c' },
                { label: 'Additional Discount', fieldName: 'Additioanl_Discount_Percent__c' },
                { label: 'Bulk Discount Percentage', fieldName: 'Bulk_Discount_Percent__c' },
                { label: 'Total Discount Percentage', fieldName: 'Total_Discount_Percent__c' },
                { label: 'Allow Plan Amendment', fieldName: 'Allow_Plan_Amendment__c' },
                { label: 'Discount Description', fieldName: 'Discount_Description__c' },
                { label: 'Approval Status', fieldName: 'Status' },
            ];
        }else if (this.sObject == 'Eligible_Discount__c') {
            this.columns = [
                { label: 'Eligible Discount Name', fieldName: 'Name' },
                { label: 'Project', fieldName: 'Eligible_project_name' },
                { label: 'Building', fieldName: 'Building_Name' },
                { label: 'Discount', fieldName: 'Eligible_discount_name' },
                { label: 'Inventory', fieldName: 'Invetory_Name' },
                { label: 'Floor', fieldName: 'Floor_Name' },
                { label: 'Additioanl Discount Percent', fieldName: 'Additioanl_Discount_Percent__c' },
                { label: 'Bulk Discount Percent', fieldName: 'Bulk_Discount_Percent__c' },
                { label: 'Standard Discount Percent', fieldName: 'Standard_Discount_Percent__c' },
                { label: 'Total Discount Percent', fieldName: 'Total_Discount_Percent__c' },
                { label: 'Approval Status', fieldName: 'Approval_Status__c' },
            ];
            // this.getRecordTypes();
        }
        // Sales booking.
        else if (this.sObject == 'Sales_Booking__c') {
            this.columns = [
                { label: 'Name', fieldName: 'Name' },
                { label: 'Project Name', fieldName: 'Project_Name' },
                { label: 'Booking Number', fieldName: 'Sales_Booking_Number__c' },
                { label: 'Mode Of Payament', fieldName: 'Mode_of_Payment__c' },
                { label: 'Rejection Reason', fieldName: 'Rejection_Reason__c' },
                { label: 'Rejection Status', fieldName: 'Rejection_Status__c' },
                { label: 'No of Booking Units', fieldName: 'No_of_Booked_Units__c' },
            ];
            // this.getRecordTypes();
        }

        else if (this.sObject == 'Promotion_Application__c') {
            this.columns = [
                { label: 'Name', fieldName: 'Name' },
                { label: 'Project Name', fieldName: 'Project_Name' },
                { label: 'Status', fieldName: 'Approval_Status__c' },
            ];
            // this.getRecordTypes();
        }

        this.isPaymentPlan = this.sObject == 'Payment_Plan__c' ? true : false;
        if (this.sObject == 'Payment_Plan__c') {
            this.getPaymentPlanRecs()
        } else {
            this.getRecordsByFilters();
        }
    }
    // getRecordTypes(){

    // }

    checkSObjectType() {
        if (this.sObject === 'Sales_Booking__c') {
            this.isSalesBooking = true;
        } else {
            this.isSalesBooking = false;
        }
    }

    @track lstRecordTypes =[];
    @wire(getObjectInfo, { objectApiName: '$sObject' })
    
    getObjectInfo({ error, data }) {
        if (data) {
            this.lstRecordTypes = [];
            this.lstRecordTypes.push({ value: '', label: '--None--'});
            for (let key in data.recordTypeInfos) {
                if(data.recordTypeInfos[key].name !== 'Master' && data.recordTypeInfos[key].name !== 'Promotions'){

                    this.lstRecordTypes.push({ value: key, label:data.recordTypeInfos[key].name});
                }
            }
            this.rcdType=this.lstRecordTypes[0].value;
        }
        else if (error) {
            console.log('Error while get record types');
            this.lstRecordTypes = [];
        }
    }

    @track filter = {
        criteria: [
            {
                fieldPath: 'Active_Property__c',
                operator: 'eq',
                value: true,
            },
            {
                fieldPath: 'End_Date__c',
                operator: 'eq',
                value: null,
            },
            {
                fieldPath: 'End_Date__c',
                operator: 'eq',
                value: '',
            },
            {
                fieldPath: 'End_Date__c',
                operator: 'gt',
                value: { value: new Date().toISOString().slice(0, 10) },
            },
        ],
        filterLogic: '1 AND (2 OR 3)',
    };

    finalCondition = '(Active_Property__c = true) AND (End_Date__c = Null OR End_Date__c > TODAY)'
    get buildingCondition(){
        return this.projectId ? 'Project__c=\''+ this.projectId+'\'' : '';
    }
    get floorCondition(){
        return this.buildingId ? 'Building__c=\''+ this.buildingId+'\'' : '';
    }
    get checkProjectId(){
        return this.projectId ? false : true;
    }
    get chcekBuildingId(){
        return this.buildingId ? false : true;
    }
    get checkElgDiscount(){
        return this.sObject === 'Eligible_Discount__c' ? true : false;
    }

    handlePageChange(event) {
        this.currentPage = event.detail.currentPage;
        this.updatePaginatedData();
    }
    clearFilters(){
        debugger;
        // this.template.querySelector('c-custom-lookup-l-w-c-component').handleRemove();
        // Query all instances of the child component by the 'data-id' attributes
        const lookup1 = this.template.querySelector('[data-id="projectLookup"]');
        const lookup2 = this.template.querySelector('[data-id="buildingLookup"]');
        const lookup3 = this.template.querySelector('[data-id="floorLookup"]');
        // Call the public method to clear selected values
        lookup1.clearSelectedValues();
        lookup2.clearSelectedValues();
        lookup3.clearSelectedValues();
        this.projectId='';
        this.buildingId='';
        this.floorId='';
        this.rcdType='';
        this.statusVal='Pending';
        this.isPending = true;
        this.isLoading = true;
        this.paginatedData = [];
        if (this.sObject == 'Payment_Plan__c') {
            this.getPaymentPlanRecs()
        } else {
            this.getRecordsByFilters();
        }
    }
    updatePaginatedData() {
        const start = (this.currentPage - 1) * this.pageSize;
        const end = start + this.pageSize;
        this.paginatedData = this.sObject == 'Payment_Plan__c' ? this.gridData.slice(start, end) : this.inventoryRecords.slice(start, end);
    }

    handleStatusChange(event) {
        this.onLoad = true;
        this.statusVal = event.target.value
        this.isPending = this.statusVal == 'Pending' ? true : false
        // if (this.sObject == 'Payment_Plan__c') {
        //     this.getPaymentPlanRecs()
        // } else {
        //     this.getRecordsByFilters();
        // }
    }

    lookupProjectRecord(event) {
        this.onLoad = true;
        console.log('id...' + event?.detail?.selectedRecord?.Id + '.....')
        this.projectId = event?.detail?.selectedRecord?.Id != undefined ? event?.detail?.selectedRecord?.Id : '';
        // let buildincondition=this.projectId ? ('Project__c=\''+ this.projectId+'\'') : '';
        // this.template.querySelector('c-custom-lookup-l-w-c-component').clearSelection(buildincondition);
        // console.log('id.....' + this.projectId)
        // if (this.projectId != '') {
        //     if (this.sObject == 'Payment_Plan__c') {
        //         this.getPaymentPlanRecs();
        //     } else {
        //         this.getRecordsByFilters();
        //     }
        // } else {
        //     if (this.sObject == 'Payment_Plan__c') {
        //         this.getPaymentPlanRecs();
        //     } else {
        //         this.getRecordsByFilters();
        //     }
        // }

    }
    lookupBuildingRecord(event){
        this.onLoad = true;
        console.log('id...' + event?.detail?.selectedRecord?.Id + '.....')
        this.buildingId = event?.detail?.selectedRecord?.Id != undefined ? event?.detail?.selectedRecord?.Id : '';
        console.log('id.....' + this.projectId)
    }
    lookupFloorRecord(event){
        this.onLoad = true;
        console.log('id...' + event?.detail?.selectedRecord?.Id + '.....')
        this.floorId = event?.detail?.selectedRecord?.Id != undefined ? event?.detail?.selectedRecord?.Id : '';
        console.log('id.....' + this.projectId)
    }
    handleRcdTypeChange(event){
        this.rcdType=event.target.value;

    }
    applyFilters(){
        if (this.sObject == 'Payment_Plan__c') {
            this.getPaymentPlanRecs()
        } else {
            this.getRecordsByFilters();
        }
    }
    getRecordsByFilters() {
        this.isLoading = true;
        getRecordsByStatus({ sObjectName: this.sObject, projectId: this.projectId,buildingId: this.buildingId, floorId: this.floorId,rcdType: this.rcdType, statusValue: this.statusVal })
            .then(result => {
                this.wiredResult = result;
                console.log("result ==>", JSON.stringify(result));

                if (result.DataList && result.DataList.length > 0) {
                    console.log("inventoryList ==>", JSON.stringify(result.DataList));
                    this.PendingInventoryRecords = result;
                    this.error = undefined;
                    console.log("result.data.DataList ==>", JSON.stringify(result.DataList));

                    let inventoryList = result?.DataList;
                    let invWithWorkItemIdMap = result?.invWithWorkItemIdMap;
                    let workItemMap = result?.workItemMap;
                    let approvalStatus = ''
                    let recordType = ''
                    let eligible_project = ''
                    let eligible_discount = ''

                    if (invWithWorkItemIdMap && workItemMap) {
                        this.inventoryRecords = inventoryList.map(record => {
                            const workItemId = invWithWorkItemIdMap[record.Id];
                            if (workItemId && workItemMap[workItemId]) {
                                approvalStatus = this.statusVal == 'Pending' ? 'Pending' : workItemMap[workItemId].StepStatus;
                                recordType = this.sObject == 'Discounts__c' ? record.RecordType.Name : ''
                                eligible_project = this.sObject == 'Eligible_Discount__c' ? record?.Building__r?.Project__r?.Name : ''
                                eligible_discount = this.sObject == 'Eligible_Discount__c' ? record?.Discount__r?.Name : ''
                                // if (status && !newStatusOptions.find(option => option.value === status)) {
                                //     approvalStatus = status;
                                // }
                            }

                            return {
                                ...record,
                                Project_Name: record.Project__r ? record.Project__r.Name : '',
                                Building_Name: record.Building__r ? record.Building__r.Name : '',
                                Floor_Name: record.Floor__r ? record.Floor__r.Name : '',
                                Invetory_Name: record.Inventory__r ? record.Inventory__r.Name : '',
                                Status: approvalStatus,
                                recType: recordType,
                                Eligible_project_name : eligible_project,
                                Eligible_discount_name : eligible_discount

                            };
                        });
                        console.log("this.inventoryRecords ==>", JSON.stringify(this.inventoryRecords));
                        this.totalItems = this.inventoryRecords.length;
                        // this.hideButtons = this.totalItems == 0 ? true : false;
                        this.updatePaginatedData();
                    }
                } else {
                    // If DataList is empty or doesn't exist, make this.inventoryRecords empty
                    this.inventoryRecords = [];
                    this.updatePaginatedData();
                    console.log("this.inventoryRecords else ==>", JSON.stringify(this.inventoryRecords));
                }
                this.isLoading = false;
            })
            .catch(error => {
                this.isLoading = false;
                console.log('error =====>' + error);
                this.inventoryRecords = [];
                this.updatePaginatedData();
                console.log("this.inventoryRecords  catch ==>", JSON.stringify(this.inventoryRecords));
            });

    }

    getPaymentPlanRecs() {
        getRecordsByStatus({ sObjectName: this.sObject, projectId: this.projectId,buildingId: this.buildingId, floorId: this.floorId,rcdType: this.rcdType, statusValue: this.statusVal })
            .then(result => {
                this.apexRecords = result;
                if (result.DataList && result.DataList.length > 0) {
                    console.log('gridData before ===>', JSON.stringify(result.DataList))
                    let inventoryList = result?.DataList;
                    let invWithWorkItemIdMap = result?.invWithWorkItemIdMap;
                    let workItemMap = result?.workItemMap;
                    let approvalStatus = ''

                    this.PendingInventoryRecords = result;

                    // Prepare data for tree grid with child records
                    this.gridData = inventoryList.map(record => {
                        console.log('Grid data each element ==>', record);
                        let children = [];
                        const workItemId = invWithWorkItemIdMap[record.Id];
                        if (workItemId && workItemMap[workItemId]) {
                            approvalStatus = this.statusVal == 'Pending' ? 'Pending' : workItemMap[workItemId].StepStatus;
                        }

                        // Format the child records (Payment_Schedules__r) and add to children array
                        if (record.Payment_Schedules__r) {
                            children = record.Payment_Schedules__r.map(schedule => ({
                                Name: schedule.Name,
                                Due_Type__c: schedule.Due_Type__c, // Map Due Type
                                Installment__c: schedule.Installment__c, // Map Installment
                                Milestone_Event__c: schedule.Milestone_Event__c, // Map Milestone Event
                                Percent__c: schedule.Percent__c, // Map Percent
                                selectable: false, // Disable checkbox for child records
                                disableCheckbox: true // Disable checkbox for child records
                            }));
                        }

                        return {
                            ...record,
                            Building_Name: record.Building__r ? record.Building__r.Name : '',
                            Project_Name: record.Building__r ? record.Building__r.Project__r.Name : '', // Adding Project Name field
                            Status: approvalStatus,
                            selectable: true, // Only Payment Plan (parent) can be selected
                            disableCheckbox: false, // Disable checkbox for non-payment plan records
                            _children: children // Assign children for tree structure
                        };
                    });
                    this.totalItems = this.gridData.length;
                    // this.hideButtons = this.totalItems == 0 ? true : false;
                    this.updatePaginatedData();

                } else {
                    this.gridData = [];
                    this.updatePaginatedData();
                }
                console.log('this.gridData ====>', JSON.stringify(this.gridData));
                this.isLoading = false;
            })
            .catch(error => {
                console.error('Error fetching records:', error);
                this.gridData = [];
                this.updatePaginatedData();
                this.isLoading = false;
            });
    }
    

    onCommentsChange(event) {
        this.inputComments = event.target.value
    }

    handleRowSelection2(event) {
        const selectedRows = event.detail.selectedRows;

        selectedRows.forEach(row => {
            const inventoryId = row.Id;
            const workItemId = this.PendingInventoryRecords.invWithWorkItemIdMap[inventoryId];

            if (workItemId && !this.workItemIds.includes(workItemId)) {
                this.workItemIds.push(workItemId);
            }
        });

        const currentSelectedRecordIds = this.selectedRecordIds;
        this.selectedRecordIds = selectedRows.map(row => row.Id);

        currentSelectedRecordIds.forEach(id => {
            if (!this.selectedRecordIds.includes(id)) {
                const workItemId = this.PendingInventoryRecords.invWithWorkItemIdMap[id];
                const index = this.workItemIds.indexOf(workItemId);

                if (index !== -1) {
                    this.workItemIds.splice(index, 1);
                }
            }
        });

        console.log('Selected work item IDs:', JSON.stringify(
            
        ));
        this.hideButtons = this.workItemIds.length > 0 ? false : true;
    }

    handleRowSelection(event) {

        const selectedRows = event.detail.selectedRows;

        selectedRows.forEach(row => {
            const inventoryId = row.Id;
            const workItemId = this.PendingInventoryRecords.invWithWorkItemIdMap[inventoryId];

            if (workItemId && !this.workItemIds.includes(workItemId)) {
                this.workItemIds.push(workItemId);
            }
        });

        const currentSelectedRecordIds = this.selectedRecordIds;
        this.selectedRecordIds = selectedRows.map(row => row.Id);

        currentSelectedRecordIds.forEach(id => {
            if (!this.selectedRecordIds.includes(id)) {
                const workItemId = this.PendingInventoryRecords.invWithWorkItemIdMap[id];
                const index = this.workItemIds.indexOf(workItemId);

                if (index !== -1) {
                    this.workItemIds.splice(index, 1);
                }
            }
        });
        this.hideButtons = this.workItemIds.length > 0 ? false : true;
        console.log('Selected work item IDs:', JSON.stringify(this.workItemIds));
    }

    handleApproval(event) {
        console.log("event.target.Name ==>", event.target.name);
        this.isApprovalButtonClicked = event.target.name == "Approve Button";
        console.log("this.isApprovalButtonClicked ==>", this.isApprovalButtonClicked);
        if (this.selectedRecordIds.length === 0) {
            if (this.isApprovalButtonClicked) {
                this.showToast('Warning', 'Please select at least one record to approve', 'warning');
            } else {
                this.showToast('Warning', 'Please select at least one record to reject', 'warning');
            }
        } else {
            this.isShowModal = true;
            if (this.isApprovalButtonClicked) {
                this.isCommentRequired = false;
            } else {
                this.isCommentRequired = true;
            }
        }
    }

    hideModalBox() {
        this.isShowModal = false;
    }


    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant
        }));
    }


    onSubmitComments() {
        let actionType = '';
        if (this.isApprovalButtonClicked) {
            actionType = 'Approval';
            this.callApprovalAction(actionType);
        } else {
            actionType = 'Rejection';
            if (this.inputComments) {
                this.callApprovalAction(actionType);
            } else {
                this.showToast('Error', 'Rejection Comments are required', 'error');
            }
        }
    }


    callApprovalAction(approvalAction) {
        let approvalResult
        this.isLoading = true;
        callServerSideApproval({ "workItemIds": this.workItemIds, "comment": this.inputComments, "actionType": approvalAction })
            .then(result => {
                console.log('after approval==>',result);
                this.isShowModal = false;
                let message = approvalAction == "Approval" ? 'Records Approved Successfully' : 'Records Rejected!';
                this.showToast('Success', message, 'success');
                if (this.sObject == 'Payment_Plan__c') {
                    this.getPaymentPlanRecs();
                } else {
                    this.getRecordsByFilters();
                }
                this.workItemIds = [];
                approvalResult = result
                this.inputComments = ''
                this.isLoading = flase;
            })
            .catch(error => {
                this.isShowModal = false;
                this.isLoading = false;
                console.log("Approval Error ==>", error);
                if(approvalResult!='Success'){
                    this.showToast('Error', '!!! Error observed. Please reach out to System Administrator', 'error');
                }
            })
    }

}