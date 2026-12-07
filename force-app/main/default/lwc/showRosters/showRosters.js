import { LightningElement ,track,wire} from 'lwc';
import getRosters from "@salesforce/apex/ShowRosterController.getRosters";
import getPicklistFieldsValueset from "@salesforce/apex/ShowRosterController.getPicklistFieldsValueset";
import getPropertyConsultantPicklistValues from "@salesforce/apex/ShowRosterController.getPropertyConsultantPicklistValues";
import updateRostersStatus from "@salesforce/apex/ShowRosterController.updateRostersStatus";
import createRostersForSpecificUser from "@salesforce/apex/ShowRosterController.createRostersForSpecificUser";

import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { refreshApex } from '@salesforce/apex';

export default class ShowRosters extends LightningElement {


  @track columnDetails = [{'name': 'Property Consultant' , 'css': 'leadsTable'},
                            {'name': 'Name' , 'css': 'leadsTable'},
                            {'name': 'Country' , 'css': 'leadsTable'},
                            {'name': 'Start Date' , 'css': 'leadsTable'},
                            {'name': 'End Date' , 'css': 'leadsTable '},
                            {'name': 'Period' , 'css': 'leadsTable'},
                            {'name': 'Status' , 'css': 'leadsTable '},
                            {'name': 'Manager Name' , 'css': 'leadsTable'}];
                        

    @track userValueSet = [];
    @track managerValueSet = [];
    @track countryValueSet = [];

    showTable = false;
    userValue;
    managerValue;
    countryValue;
    periodValue;
    startDateValue;
    endDateValue;
    @track userData = [];
    @track managerOptions ;
    @track userOptions ;
    showSpinner = true;
    showRosterModal = false;

    @track newRosterUserValueSet = [];
    newRosterUserValue;
    disableRosterCreation =true;
    @track pickListValues;
    canCreateRoster;

    masterCheckBoxChecked =false;
    @track rosterRecords = []; 
    showdatable = false;
    changeStatusModalVisible =false;
    statusValue ='Available';
    isCmpLoadingFirstTime;
    disableStatusChange = true;

    showPaginationButtons =true;
    showReassignmentModal = false;
    currentPage = 1;
    itemsPerPage = 10;
    disablePrev = true;
    disableNext = false;

    mod_currentPage = 1;
    mod_itemsPerPage = 5;
    mod_disablePrev = true;
    mod_disableNext = false;
    mod_showPaginationButtons = false;

    selectedManagerRecordId;

  @track selectedRostersRecords = [];


    @track filterObj ={};
    statusValueSet = [{'label' :'Available' , 'value':'Available'},
                    {'label' :'Not Available' , 'value':'Not Available'}
                  ];

    get showNoRecordsMessage(){
        console.log('List length ', this.rosterRecords.length);
        if(this.isCmpLoadingFirstTime){
            return false;
        }
        if(this.showTable){
            return false;
        }else{
            return true;
        }
    }

    connectedCallback(){
      this.isCmpLoadingFirstTime = true;
  }

  onChangeManager(event){
    //this.selectedManagerRecordId = (JSON.stringify(event.detail.selectedRecord) != undefined && JSON.stringify(event.detail.selectedRecord) != '') ?  event.detail.selectedRecord.Id : '';
    //console.log('selectedManagerRecordId >  '+this.selectedManagerRecordId);
    this.filterValueChanged(event);
    getPropertyConsultantPicklistValues({ managerId : this.filterObj['Manager'] })
        .then((result) => {
            this.userValueSet = result;
            console.log('result ::::: '+ result);
        })
        .catch((error) => {
            console.log('error ::::: ', error);
        });
  }

  @wire(getPicklistFieldsValueset)
  getPickListValues(result) {
    console.log('Get pick list in action'+JSON.stringify(result));
    this.pickListValues = result;
      if (result.data) {
        let data = result.data;
        data.forEach((rec)=>{
          console.log('pick list ',rec.fieldLabel);
          if(rec.fieldLabel == 'Manager'){
            this.managerValueSet = rec.picklistValueSet;
          }
          /*if(rec.fieldLabel == 'User'){
            this.userValueSet = rec.picklistValueSet;
          }*/
          if(rec.fieldLabel == 'rosterUsers'){
            this.newRosterUserValueSet = rec.picklistValueSet;
            this.canCreateRoster = rec.picklistValueSet.length == 0;
          }
          if(rec.fieldLabel == 'country'){
            this.countryValueSet = rec.picklistValueSet;
          }
          this.showSpinner = false;
        });
      } else if (result.error) {
        let error = result.error;
        console.log('Error ',error);
      }
  }

    filterValueChanged(event){
      this.filterObj[event.target.name] = event.target.value;
    }

  showFilteredRosters(){
      this.showSpinner = true;
      this.isCmpLoadingFirstTime = false;
      this.currentPage = 1;
      this.masterCheckBoxChecked =false;
      //this.currentPage = 1;
      this.disableStatusChange =true;

      this.currentPage = 1;
      this.itemsPerPage = 10;
      this.disablePrev = true;
      this.disableNext = false;

      console.log('getting data', JSON.stringify(this.filterObj));
      if(this.filterObj.hasOwnProperty("Period") && this.filterObj['Period'] != null){
        this.filterObj['Month'] = this.changeFormat(this.filterObj['Period']);
      }
      getRosters({'filterObj' : this.filterObj}).then((data)=>{
        console.log('got data');
        this.showTable = data.length > 0 ? true : false;
        if(this.showTable){
              this.rosterRecords = data.map((rec)=>{
              return {
                ...rec,
                'isChecked' : false,
                'redirectToRecord' : '/lightning/r/Roster__c/'+rec.Id+'/view'
              };
            });
            
        }
        this.showPaginationButtons = this.itemsPerPage < this.rosterRecords.length ? true : false ;

        this.showSpinner = false;
      }).catch((Error)=>{
        console.log('Error', error);
      });
  }

  changeFormat(period){
    let parts = period.split('-');
    let year = parts[0];
    let month = parseInt(parts[1]);    
    let formattedMonth = month + '/' + year;

    return formattedMonth;
  }

  clearAppliedFilters(){
    this.filterObj = {};
    /*const cc =  this.template.querySelectorAll('c-custom-lookup-l-w-c-component');
    cc.forEach(ff =>{
        ff.clear();
    })*/
  }
 
  checkboxValueChanged(event){
      if(event.target.name == 'masterCheckbox'){
        this.masterCheckBoxChecked = event.detail.checked;
        console.log('Check event ',this.masterCheckBoxChecked);
        if(event.detail.checked){
          this.rosterRecords.forEach((roster)=>{
            roster.isChecked = true;
          });
        }else{
          this.rosterRecords.forEach((roster)=>{
            roster.isChecked = false;
          });
        }
      }
      if(event.target.name == 'detailCheckBox'){
        let recId = event.target.dataset.id;
          this.rosterRecords.forEach((rec)=>{
              if(rec.Id == recId){
                  rec.isChecked = event.target.checked;
                  console.log('checked on sub', recId);
              }
          });
          let checkedRecList = this.rosterRecords.filter((rec)=>{
            return rec.isChecked;
          });
          this.masterCheckBoxChecked = checkedRecList.length == this.rosterRecords.length ? true : false;
      }

      this.selectedRostersRecords = this.rosterRecords.filter((ele)=>{
          return ele.isChecked;
        }); 
        this.disableStatusChange = this.selectedRostersRecords.length == 0 ? true : false;
  }

  changeStatus(event){
    this.changeStatusModalVisible = true;
    let selectedRostersList = this.rosterRecords.filter((rec)=>{
      return rec.isChecked;
    });

    selectedRostersList.forEach((ros)=>{
      console.log(ros.Name)
    });
    this.mod_showPaginationButtons = this.selectedRostersRecords.length > this.mod_itemsPerPage;
  }

  handleCancel(){
    this.changeStatusModalVisible = false;
    this.mod_currentPage = 1;
    this.mod_itemsPerPage = 5;
    this.mod_disablePrev = true;
    this.mod_disableNext = false;
  }

  handleSave(){
    //this.changeStatusModalVisible = false;
    this.handleCancel();
    let selectedRostersList = this.rosterRecords.filter((rec)=>{
      return rec.isChecked;
    });
    let roastersToUpdate = selectedRostersList.filter((rec)=>{
      return rec.Status__c != this.statusValue;
    });
    roastersToUpdate.forEach((rec)=>{
      rec['Status__c'] = this.statusValue;
    });
    updateRostersStatus({'lstRosters': roastersToUpdate}).then((result)=>{
      const evt = new ShowToastEvent({
        message: 'Status Updated',
        variant: 'Success',
      });
      this.dispatchEvent(evt);
      this.showFilteredRosters();
    }).catch((error)=>{
      console.log('Error ', error);
      const evt = new ShowToastEvent({
        message: 'Update Failed',
        variant: 'Error',
      });
      this.dispatchEvent(evt);
    });
    
  }

  statusChanged(event){
    this.statusValue = event.detail.value;
  }

  handleNext(){
    if (this.currentPage < Math.ceil(this.rosterRecords.length / this.itemsPerPage)) {
        this.currentPage++;
        this.disablePrev = false;
    }
    this.disableNext = this.currentPage >= Math.ceil(this.rosterRecords.length / this.itemsPerPage);
}

handlePrevious(){
    if (this.currentPage > 1) {
        this.currentPage--;
        this.disableNext = false;
    }
    this.disablePrev = this.currentPage == 1;
}

get paginatedRosterList() {
    const start = (this.currentPage - 1) * this.itemsPerPage;
    const end = start + this.itemsPerPage;
    //this.showPaginationButtons = this.itemsPerPage < this.rosterRecords.length ? true : false ;
    return this.rosterRecords.slice(start, end);
}

get startRecord() {
    return (this.currentPage - 1) * this.itemsPerPage + 1;
}

get endRecord() {
    return Math.min(this.currentPage * this.itemsPerPage, this.rosterRecords.length);
}

get pageSizes() {
  const maxRecords = this.rosterRecords.length; 
  const validPageSizes = [];
  for (let pageSize = 10; pageSize <= maxRecords; pageSize += 10) {
      validPageSizes.push({ label: String(pageSize), value: pageSize });
  }
  validPageSizes.push({ label: String(this.rosterRecords.length), value: this.rosterRecords.length });
  return validPageSizes;
}

handlePageSizeChange(event) {
  this.itemsPerPage = parseInt(event.detail.value, 10);
  this.currentPage = 1;
  this.disablePrev = this.currentPage === 1;
  this.disableNext = this.currentPage >= Math.ceil(this.rosterRecords.length / this.itemsPerPage);
}

mod_handleNext(){
  if (this.mod_currentPage < Math.ceil(this.selectedRostersRecords.length / this.mod_itemsPerPage)) {
      this.mod_currentPage++;
      this.mod_disablePrev = false;
  }
  this.mod_disableNext = this.mod_currentPage >= Math.ceil(this.selectedRostersRecords.length / this.mod_itemsPerPage);
}

mod_handlePrevious(){
  if (this.mod_currentPage > 1) {
      this.mod_currentPage--;
      this.mod_disableNext = false;
  }
  this.mod_disablePrev = this.mod_currentPage == 1;
}

get mod_paginatedLeadList() {
  const start = (this.mod_currentPage - 1) * this.mod_itemsPerPage;
  const end = start + this.mod_itemsPerPage;
  return this.selectedRostersRecords.slice(start, end);
}

get mod_startRecord() {
  return (this.mod_currentPage - 1) * this.mod_itemsPerPage + 1;
}

get mod_endRecord() {
  return Math.min(this.mod_currentPage * this.mod_itemsPerPage, this.selectedRostersRecords.length);
}

openRosterCreationModal(){
  this.showRosterModal = true;
}

closeRosterModal(){
  this.showRosterModal =false;
  this.newRosterUserValue = '';
  this.disableRosterCreation = true;
  //this.mod_currentPage = 1;
}
createRosters(){
  if(this.newRosterUserValue != '' && this.newRosterUserValue != undefined){
    this.showSpinner = true;
    createRostersForSpecificUser({'userId' : this.newRosterUserValue}).then((result)=>{
      if(result){
        this.showRosterModal =false;
        this.showSpinner = false;
        this.filterObj = {'User' : this.newRosterUserValue}
        refreshApex(this.pickListValues);
        this.showFilteredRosters();
        const evt = new ShowToastEvent({
          message: 'Rosters Created',
          variant: 'Success',
        });
        this.dispatchEvent(evt);
      }
    }).catch((error)=>{
      console.log('Error ',error);
    });
  }
}

handleNewRosterValueCHanged(event){
  this.newRosterUserValue = event.detail.value;
  this.disableRosterCreation = false;
}
}