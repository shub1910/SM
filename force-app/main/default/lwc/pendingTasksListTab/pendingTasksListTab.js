import { LightningElement, track } from 'lwc';
//Apex imports
import getUserTasksBasedOnTaskStatus from '@salesforce/apex/PendingTasksListTabController.getUserTasksBasedOnTaskStatus';
import bulkUpdateTheTask from '@salesforce/apex/PendingTasksListTabController.bulkUpdateTheTask';
//Other imports
import { displayToast } from 'c/utilityDisplayToast';

export default class PendingTasksListTab extends LightningElement {
    /***************************************varaiables Declarations************************************************************* */
    @track taskList = [];
    @track filteredTaskList = [];
    @track requestTypes = [];
    @track buildingList = [];
    @track projectList = [];
    @track bookingOwnerList = [];
    showSpinner;
    showBuildingOption;
    filterObj = {};

    @track isMassTaskUpdateModalOpen = false;
    @track selectedTaskStatus = 'Open';
    @track selectedSearch = '';
    @track selectedBookingOwner = '';
    @track selectedProjectName = '';
    @track selectedAge = '';

    bulkTaskStatus = '';
    bulkReasonOfStatusChange = '';
    bulkComments = '';

    /***************************************getter methods************************************************************* */
    //K1
    get isChangeStatusEnabled() {
        return this.filteredTaskList.some(eachTask => eachTask.isTaskSelected);
    }
    get uiStatusOptions() {
        return [
            { label: 'Open', value: 'Open' },
            { label: 'Not Started', value: 'Not Started' },
            { label: 'Awaiting', value: 'Awaiting' },
            { label: 'On Hold', value: 'On Hold' }
        ];
    }
    get bulkStatusOptions() {
        return [
            { label: 'Open', value: 'Open' },
            { label: 'Completed', value: 'Completed' },
            { label: 'Not Started', value: 'Not Started' },
            { label: 'Need More Information', value: 'Need More Information' },
            { label: 'Rejected', value: 'Rejected' },
            { label: 'Auto Rejected', value: 'Auto Rejected' },
            { label: 'Awaiting', value: 'Awaiting' },
            { label: 'Not Yet Realised in Bank', value: 'Not Yet Realised in Bank' },
            { label: 'On Hold', value: 'On Hold' },
            { label: 'Auto-Closed', value: 'Auto-Closed' },
        ];
    }
    get reasonOfStatusOptions() {
        return [
            { label: 'Unregistered project', value: 'Unregistered project' },
            { label: 'Management instructions', value: 'Management instructions' },
            { label: 'Others', value: 'Others' }
        ];
    }
    get isReasonOfStatusChangeRequired() {
        if (this.selectedTaskStatus == 'On Hold' && this.bulkTaskStatus == 'Open') {
            return false;
        } else {
            return true;
        }
    }
    //K1
    get agingOptions() {
        return [
            { label: 'All', value: 'All' },
            { label: '0-5', value: '0-5' },
            { label: '5-10', value: '5-10' },
            { label: '10-15', value: '10-15' },
            { label: '> 15', value: '15-1000' },
        ];
    }
    /***************************************Connected Callback************************************************************* */
    connectedCallback() {
        this.showSpinner = true;
        this.showBuildingOption = true;
        this.selectedSearch = '';
        this.selectedBookingOwner = '';
        this.selectedProjectName = '';
        this.selectedAge = 'All';
        getUserTasksBasedOnTaskStatus({ status: this.selectedTaskStatus }).then(result => {   //K1
            this.taskList = result.tasks;
            this.taskList = this.taskList.map(task => {
            return {...task, processDisplay: (task.caseRecordType && task.caseRecordType.trim()) ? task.caseRecordType: task.processName};});
            this.filteredTaskList = this.taskList;
            let requestTypes = [{ label: 'All', value: '' }];
            let uniqueRequestType = new Set();
            let tempBuildings = [{ label: 'All', value: '' }];
            let uniqueBuildingSet = new Set();
            let uniqueProjectSet = new Set();
            let tempProject = [{ label: 'All', value: '' }];
            let uniqueBookingOwnerSet = new Set();
            let tempBookingOwner = [{ label: 'All', value: '' }];
            this.taskList.forEach(task => {
                if (!uniqueRequestType.has(task.processName)) {
                    requestTypes.push({
                        label: task.processName,
                        value: task.processName
                    });
                    uniqueRequestType.add(task.processName);
                }
                /*if (!uniqueBuildingSet.has(task.buildingName) && task.buildingName) {
                    tempBuildings.push({
                        label : task.buildingName,
                        value : task.buildingName
                    });
                    uniqueBuildingSet.add(task.buildingName);
                }*/
                if (!uniqueProjectSet.has(task.projectName) && task.projectName) {
                    tempProject.push({
                        label: task.projectName,
                        value: task.projectName
                    });
                    uniqueProjectSet.add(task.projectName);
                }
                if (!uniqueBookingOwnerSet.has(task.salesBookingOwnerName) && task.salesBookingOwnerName) {
                    tempBookingOwner.push({
                        label: task.salesBookingOwnerName,
                        value: task.salesBookingOwnerName
                    });
                    uniqueBookingOwnerSet.add(task.salesBookingOwnerName);
                }
            });
            this.buildingList = null;// Added by Kirti
            this.requestTypes = requestTypes;
            this.projectList = tempProject;
            this.bookingOwnerList = tempBookingOwner;
        }).catch(error => {
            console.error(error);
        }).finally(final => {
            this.showSpinner = false;
        })
    }
    /***************************************Change Events************************************************************* */
    //K1
    handleTaskMultiSelect(event) {
        if (event.target.dataset.selectiontype == 'Select All') {
            this.filteredTaskList.forEach(eachTask => {
                eachTask.isTaskSelected = event.target.checked;
            })
        } else {
            this.filteredTaskList.forEach(eachTask => {
                if (eachTask.id == event.target.dataset.id) {
                    eachTask.isTaskSelected = event.target.checked;
                }
            })
        }
        console.log(JSON.stringify(this.filteredTaskList))
    }
    handleOpenBulkModal() {
        this.isMassTaskUpdateModalOpen = true;
    }
    handleCancel() {
        this.isMassTaskUpdateModalOpen = false;
        this.bulkTaskStatus = '';
        this.bulkReasonOfStatusChange = '';
        this.bulkComments = '';
    }
    handleBulkChange(event) {
        if (event.target.dataset.name == 'Task Status') {
            this.bulkTaskStatus = event.target.value;
        } else if (event.target.dataset.name == 'Reason') {
            this.bulkReasonOfStatusChange = event.target.value;
        } else if (event.target.dataset.name == 'Comments') {
            this.bulkComments = event.target.value;
        }
    }
    handleBulkUpdate() {
        if (this.selectedTaskStatus == 'On Hold' && this.bulkTaskStatus == '') {
            displayToast('Warning', 'Please fill the status and the required fields', null, 'warning', 'dismissible');
        } else if ((this.bulkTaskStatus == '' || this.bulkReasonOfStatusChange == '') && this.selectedTaskStatus != 'On Hold') {
            displayToast('Warning', 'Please fill the status and the required fields', null, 'warning', 'dismissible');
        } else {
            this.showSpinner = true;
            const taskIdList = this.filteredTaskList.filter(eachTask => eachTask.isTaskSelected).map(eachTask => eachTask.id);
            const params = {
                taskStatus: this.bulkTaskStatus,
                reasonOfChange: this.bulkReasonOfStatusChange,
                comments: this.bulkComments,
                taskIdLst: taskIdList,
            }
            bulkUpdateTheTask(params).then(result => {
                if (result) {
                    displayToast('Success', 'Bulk Updation Completed', null, 'success', 'dismissible');
                }
            }).catch(error => {
                let errStr = 'Error in handleBulkUpdate==' + error + '==' + JSON.stringify(error);
                console.log(errStr)
                let errorMessage = error?.body?.message;
                let uiDisplayErrr = errorMessage != null ? errorMessage : errStr;
                displayToast('Error', uiDisplayErrr, null, 'error', 'dismissible');
            }).finally(() => {
                setTimeout(() => {
                    this.handleCancel();
                    this.showSpinner = false;
                }, 300);
                this.connectedCallback();
            })
        }
    }

    handleStatusChange(event) {
        this.selectedTaskStatus = event.target.value;
        this.connectedCallback();
    }
    //K1
    handleChange(event) {
        debugger;
        this.filterObj[event.target.name] = event.target.value;
        var selectedColumn = event.target.name;
        console.log(event.target.name);
        if (selectedColumn == 'projectName') {  //K1
            this.selectedProjectName = event.target.value;
        } else if (selectedColumn == 'age') {
            this.selectedAge = event.target.value;
        }  //K1
        if (!event.target.value) {
            delete this.filterObj[event.target.name];
        }
        console.log('this.bookingOwnerList' + this.bookingOwnerList);
        if (selectedColumn == 'projectName') {
            let tempBuildings = [{ label: 'All', value: '' }];
            this.buildingList = null;
            let buildingSet = new Set();
            if (Object.keys(this.filterObj).length > 0) {
                for (let i = 0; i < this.taskList.length; i++) {
                    if (this.taskList[i].projectName == event.target.value && !buildingSet.has(this.taskList[i].buildingName)) {
                        buildingSet.add(this.taskList[i].buildingName);
                        tempBuildings.push({
                            label: this.taskList[i].buildingName,
                            value: this.taskList[i].buildingName
                        });
                    }
                }
                this.buildingList = tempBuildings;
                console.log(tempBuildings);
            }


        }
        /*this.showBuildingOption = false;
        if(this.buildingList != null ){
            if(this.buildingList.length > 0){
                console.log(this.buildingList);
                this.showBuildingOption = false;
            }
        }*/
        if (Object.keys(this.filterObj).length > 0) {
            let tempSet = new Set();
            this.filteredTaskList = this.taskList.filter(item => {
                if (!tempSet.has(item.id)) {
                    for (var key in this.filterObj) {
                        if (!item[key] === undefined || item[key] != this.filterObj[key]) {
                            return false;
                        }
                    }
                    tempSet.add(item.id);
                    return true;
                }
            });
        }
        else {
            this.filteredTaskList = this.taskList;
        }
        console.log(this.buildingList);
    }

    handleBookingOwnerChange(event) {
        console.log('INside handleBookingOwnerChange :::::');
        this.selectedBookingOwner = event.target.value;//K1
        if (event.target.value && event.target.value.length > 0) {
            this.filteredTaskList = this.taskList.filter(task => task.salesBookingOwnerName == event.target.value);
        } else {
            this.filteredTaskList = this.taskList;
        }
        console.log('filteredTaskList ::::: ' + this.filteredTaskList);
        this.filterRecord(this.filteredTaskList);
    }

    handleAgingChange(event) {
        this.selectedAge = event.target.value; //K1
        if (event.target.value && event.target.value.length > 0) {
            this.filteredTaskList = this.taskList.filter(task => task.aging >= event.target.value.split('-')[0] && task.aging < event.target.value.split('-')[1]);
        } else {
            this.filteredTaskList = this.taskList;
        }
        this.filterRecord(this.filteredTaskList);
    }

    handleUnitNumberChange(event) {
        //debugger;
        let searchString = event.target.value;
        this.filteredTaskList = [];
        //console.log('searchValue ::::: '+ event.target.value);
        if (!searchString) {
            console.log('inside ifff');
            this.filteredTaskList = this.taskList;
            this.filterRecord(this.filteredTaskList);
            return;
        }
        //console.log('this.taskList ::::: '+ JSON.stringify(this.taskList));
        for (var i = 0; i < this.taskList.length; i++) {
            if (this.taskList[i].relatedToUnits.includes(searchString)) {

                this.filteredTaskList.push(this.taskList[i]);
            }
        }
        //console.log('this.filteredTaskList ==> ' , this.filteredTaskList);
        //this.filteredTaskList = this.taskList.filter(task=> (task.relatedToUnits.toLowerCase()).includes(searchString.toLowerCase()));
        //console.log('filteredTaskList ::::: '+ JSON.stringify(this.filteredTaskList));
        this.filterRecord(this.filteredTaskList);
    }

    handleSearch(event) {
        let searchValue = event.target.value;
        this.selectedSearch = event.target.value; //K1
        if (!searchValue) {
            this.filteredTaskList = this.taskList;
            this.filterRecord(this.filteredTaskList);
            return;
        }
        this.filteredTaskList = this.taskList.filter(task => (task.relatedToName.toLowerCase()).includes(searchValue.toLowerCase()) || (task.subject.toLowerCase()).includes(searchValue.toLowerCase()));
        //|| (task.relatedToUnits).includes(searchValue.toUpperCase()));
        this.filterRecord(this.filteredTaskList);
    }

    filterRecord(listToFilter) {
        if (Object.keys(this.filterObj).length > 0) {
            let tempSet = new Set();
            this.filteredTaskList = listToFilter.filter(item => {
                if (!tempSet.chas(item.id)) {
                    for (var key in this.filterObj) {
                        if (!item[key] === undefined || item[key] != this.filterObj[key]) {
                            return false;
                        }
                    }
                    tempSet.add(item.id);
                    return true;
                }
            });
        }
    }
    handleSort(event) {
        var sortBy = event.target.name;
        var sortIcon = event.target.iconName.includes('arrowdown') ? 'asc' : 'dsc';
        var data = this.filteredTaskList;
        //function to return the value stored in the field
        var key = function (a) {
            return a[sortBy];
        }
        var reverse = sortIcon == 'asc' ? 1 : -1;

        // to handel number/currency type fields 
        if (sortBy == 'caseNumber') {
            data.sort(function (a, b) {
                var a = key(a) ? key(a) : '';
                var b = key(b) ? key(b) : '';
                return reverse * ((a > b) - (b > a));
            });
        } else if (sortBy == 'createdDate') {
            data.sort(function (a, b) {
                var date1 = key(a).split(',')[1].trim();
                var date2 = key(b).split(',')[1].trim();
                var dateA = date1.split('/')[1] + '/' + date1.split('/')[0] + '/' + date1.split('/')[2];
                var dateB = date2.split('/')[1] + '/' + date2.split('/')[0] + '/' + date2.split('/')[2];
                return sortIcon != 'asc' ? new Date(dateB) - new Date(dateA) : new Date(dateA) - new Date(dateB);
            });
        }
        else {// to handel text type fields 
            data.sort(function (a, b) {
                var a = key(a) ? key(a).toLowerCase() : '';//To handle null values , uppercase records during sorting
                var b = key(b) ? key(b).toLowerCase() : '';
                return reverse * ((a > b) - (b > a));
            });
        }
        this.filteredTaskList = data;
        event.target.iconName = event.target.iconName.includes('arrowdown') ? 'utility:arrowup' : 'utility:arrowdown';
    }
}