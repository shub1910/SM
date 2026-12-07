import { LightningElement, api, wire, track } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { NavigationMixin } from 'lightning/navigation';

import Name from '@salesforce/schema/User.Name';
import UserId from '@salesforce/user/Id';
import ProfileName from '@salesforce/schema/User.Profile.Name';
import RoleName from '@salesforce/schema/User.UserRole.Name';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

import getCustomerUnits from '@salesforce/apex/CustomerUnitController.getCustomerUnits';
import getFilteredCustomerUnits from '@salesforce/apex/CustomerUnitController.getFilteredCustomerUnits';

import generateNotice from '@salesforce/apex/CustomerUnitController.generateNotice';

// import sendEmails from '@salesforce/apex/SendEmail.sendEmails';
import sendEmails from '@salesforce/apex/CustomerUnitController.sendEmails';
import prepareForGenerateNotice from '@salesforce/apex/CustomerUnitController.prepareForGenerateNotice';

export default class HandoverNoticeModule extends NavigationMixin(LightningElement) {
    @api customColor;
    displaySpinner = false;
    AllOtherBtnsVisible = true;

    ESignedOptions = false;
    GenerateNoticeOptions = false;
    SendEmailOptions = false;
    showConfirmationOption = false;

    disableNext = false;
    disablePrevious = true;
    selectedAll = false;
    PageNumber = 1;
    unitCount = 0;
    changeReminderNoticeSentDateOrder = false;
    selectedAll = false;
    changeNoticeSentDateOrder = false;
    @track visibleRecords = [];
    @track entries = "10";

    @track wiredData;
    @track unitDataList;
    @track recordSize = 10;
    startPosition = 0;

    @track searchName;
    @track buildingName = null;

    //Pick list value Set
    @track projNameValueSet = [];
    @track bldngNameValueSet = [];
    @track floorValueSet = [];
    @track snagCompletedValueSet = [{'label':'None', 'value':'None'},{'label':'All', 'value':''},
                                    {'label':'Yes', 'value' : 'true'},{'label':'No', 'value' : 'false'}
                                    ];

    @track noticeGenDateValueSet = [];  
    @track noticeReminderDateValueSet = [];  
    @track hnsDateValueSet = [];     
    @track paidPercentageValueSet = [];
    @track amountPaidValueSet = [];
    @track noticeTypeValueSet = [{'label':'None', 'value':'None'},{'label':'All', 'value':''},
                                    {'label':'Handover Notice', 'value' : 'Handover Notice'},{'label':'Early Handover Notice', 'value' : 'Early Handover Notice'}
                                    ];
    
    // filter functionality variables
    @track searchKey = null;
    @track projectValue='';
    @track building = '';
    @track snagCompleted = '';
    @track customerName = '';
    @track floorValue = '';
    @track noticeGeneratedDate ='';
    @track nrDate = '';
    @track hNSDate = '';
    @track paidPercentValue = '';
    @track amountPaid = '';
    @track noticeType='';
    
    // for checkboxes of rec selection
    selectedAll = false;
    selectedCUSet = new Set();

    cuMAP = new Map();

    projBldMap = new Map();
    projIdBuildIdSetMap = new Map(); // added by Rushda
    buildIdBuildingNameCodeMap = new Map(); // added by Rushda
    builIdFloorIdMap = new Map();     // added by Rushda    
    floorIdFloorCodeMap = new Map();    //added by Rushda                 
    @track showSpinner = false;

    buildingId;
    projectId;
    @track showProjectNdBuilding = true;
    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            this.buildingId = currentPageReference.state?.c__buildingId;
            this.projectId = currentPageReference.state?.c__projectId;
            console.log('Received buildingId:', this.building);
            console.log('Received projectId:', this.projectValue);
            // You can now use this.buildingId for processing
        }
    }

    async connectedCallback(){
        if(this.projectId && this.buildingId){
            // this.showProjectNdBuilding = false;
            // this.showSpinner = true;
            setTimeout(() => {
                this.building = this.buildingId;
                this.projectValue = this.projectId;
                // this.showProjectNdBuilding = true;
                // this.showSpinner = false;
            }, 500);
        }
    }

    get tableHeight() {
        if (this.recordSize == 'All') {
            return 'height:500px';
        } else if (this.recordSize == '5') {
            return 'height:300px';
        } else if (this.recordSize == '10') {
            return 'height:500px';
        } else if (this.recordSize == '15') {
            return 'height:500px';
        } else if (this.recordSize == '20') {
            return 'height:500px';
        }
        return 'height:500px';
    }

    get entiresOpions() {
        return [
            { label: '5', value: '5' },
            { label: '10', value: '10' },
            { label: '15', value: '15' },
            { label: '20', value: '20' },
            { label: 'All', value: 'All' },

        ]
    }

    //Refresh Page Data
    async refresh() {
        console.log('refresh called..');
        this.showSpinner = true;
        await setTimeout(() => {
            refreshApex(this.wiredData);
              this.showSpinner = false;
        }, 2000);

    }

    showToast(title, message, variant, mode = 'dismissible') {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant, // success, error, warning, info
            mode: mode // dismissible, pester, sticky
        });
        this.dispatchEvent(event);
    }

    async generateNotices() {
        console.log('check selected unit');
        this.selectedCUSet.forEach((rec)=>{
            console.log('>>>> ', rec);
        });

        let cuIdLst = Array.from(this.selectedCUSet);
        
        // Validation: Check if units are selected
        if(cuIdLst.length == 0){
            this.showToast('Selection Required','No Customer Unit Selected', 'error');
            return;
        }

        // Validation: Check if notices already exist
        for(let i = 0; i < cuIdLst.length; i++){
            if(!this.cuMAP.get(cuIdLst[i])){
                this.showToast('Validation Error','Notice already exists for one or more selected units', 'error');
                return;
            }
        }

        this.displaySpinner = true;

        try {
            // Step 1: Prepare for notice generation (validate prerequisites)
            console.log('Preparing for notice generation...');
            let prepareResult = await prepareForGenerateNotice({'cuIds' : cuIdLst});
            
            /*if(!prepareResult || prepareResult !== 'success'){
                throw new Error('Failed to prepare units for notice generation');
            }*/

            console.log('Preparation successful, starting notice generation...');
            
            // Step 2: Generate notices
            let generateResult = await generateNotice({ 'buildingId': this.buildingId, 'cuIds' : cuIdLst});
            
            //-- Commented by Suresh
            /*
            if(!generateResult || generateResult !== 'success'){
                throw new Error('Failed to initiate notice generation process');
            }
            */

            if (generateResult === 'success') {
                this.showToast('Success',
                    'Notice generation started successfully. Please refresh in 2-3 minutes to see the results.',
                    'success');

                setTimeout(() => {
                    this.refresh();
                }, 2000);

            } else {
                this.showToast('Information', generateResult, 'warning');
            }

        } catch (error) {
            console.error('Error in generateNotices:', error);
            
            let errorMessage = 'An unexpected error occurred during notice generation.';
            
            if (error.body) {
                // Handle Apex errors
                if (error.body.message) {
                    errorMessage = error.body.message;
                } else if (error.body.pageErrors && error.body.pageErrors.length > 0) {
                    errorMessage = error.body.pageErrors[0].message;
                } else if (error.body.fieldErrors) {
                    // Handle field-specific errors
                    const fieldErrors = Object.values(error.body.fieldErrors).flat();
                    if (fieldErrors.length > 0) {
                        errorMessage = fieldErrors[0].message;
                    }
                }
            } else if (error.message) {
                errorMessage = error.message;
            }

            this.showToast('Notice Generation Failed', errorMessage, 'error');
        } finally {
            this.displaySpinner = false;
        }
    }

    async showSendEmails() {
        let cuIdLst = Array.from(this.selectedCUSet);
        console.log('showSendEmails cuIdLst : ' + JSON.stringify(cuIdLst));
        
        // Validation: Check if units are selected
        if (cuIdLst.length === 0) {
            this.showToast('Selection Required','Please select units before sending emails', 'error');
            return;
        }

        // Show confirmation dialog for bulk email sending
        if (cuIdLst.length > 10) {
            const confirmed = await this.showConfirmationDialog(
                `You are about to send emails for ${cuIdLst.length} units. Do you want to continue?`
            );
            if (!confirmed) {
                return;
            }
        }

        this.displaySpinner = true;

        try {
            console.log('Initiating email sending process...');
            
            const result = await sendEmails({ unitIds: cuIdLst });
            
            console.log('showSendEmails result:', result);
            
            // Handle different result scenarios
            if (result === 'success') {
                this.showToast('Success', 
                    `Notice emails initiated successfully for ${cuIdLst.length} unit${cuIdLst.length > 1 ? 's' : ''}. Emails will be sent shortly.`, 
                    'success'
                );
                
                // Clear selections after successful email sending
                this.selectedCUSet.clear();
                this.selectedAll = false;
                this.updateCheckboxStates();
                
                // Refresh data to reflect changes
                setTimeout(() => {
                    this.refresh();
                }, 1500);
                
            } else if (result && result.includes('already released')) {
                this.showToast('Information', result, 'warning');
            } else if (result && result.includes('No documents found')) {
                this.showToast('Document Missing', 
                    'Handover notice documents are missing for selected units. Please generate notices first.', 
                    'error'
                );
            } else if (result && result.includes('No email addresses')) {
                this.showToast('Email Missing', 
                    'Email addresses are missing for some selected units. Please update customer email addresses.', 
                    'error'
                );
            } else {
                // Generic error case
                this.showToast('Partial Success', 
                    result || 'Some emails may not have been sent. Please check the results and try again for failed units.', 
                    'warning'
                );
            }

        } catch (error) {
            console.error('showSendEmails error:', error);
            
            let errorMessage = 'Failed to send notice emails due to an unexpected error.';
            
            if (error.body) {
                if (error.body.message) {
                    errorMessage = error.body.message;
                } else if (error.body.pageErrors && error.body.pageErrors.length > 0) {
                    errorMessage = error.body.pageErrors[0].message;
                }
            } else if (error.message) {
                errorMessage = error.message;
            }

            this.showToast('Email Sending Failed', errorMessage, 'error');
            
        } finally {
            this.displaySpinner = false;
        }
    }

    updateCheckboxStates() {
        if (this.unitDataList && this.unitDataList.length > 0) {
            this.unitDataList.forEach((rec) => {
                if (this.selectedCUSet.has(rec.Id)) {
                    rec.IsCheck = true;
                } else {
                    rec.IsCheck = false;
                }
            });
        }
    }

    async showConfirmationDialog(message) {
        // Implementation depends on your confirmation dialog component
        // This is a placeholder - replace with your actual confirmation dialog
        return confirm(message);
    }

    

    //Navigate to home page
    navigateToHomePage() {
        this[NavigationMixin.Navigate]({
            type: 'standard__namedPage',
            attributes: {
                pageName: 'home'
            },
        });
    }

    // method for getting picklist value set
    @wire(getCustomerUnits, {})
    getUnitData(result) {

        this.wiredData1 = result;
        if (result.data) {

            let tempData = JSON.parse(JSON.stringify(result.data));
            let unitName = [];
            let pnValueSet = new Set();
            let projIdProjNameMap = new Map(); // added by Rushda
            let bldngIdSet = new Set(); // added by Rushda
            let bldngValueSet = new Set();
            let customerNameSet = new Set();
            let floorSet = new Set();
            let unitNameSet = new Set();
            let noticeGenDateSet = new Set();
            let firstNoticeDateSet = new Set();
            let noticeReminderDateSet = new Set();
            let paidPercentageSet = new Set();
            let amountPaidSet = new Set();

            tempData.forEach((rec, indx)=>{
                rec= this.getWrapper(rec, indx);
                //unitName.push('label' : ''rec., 'value':);
                unitNameSet.add(rec.Name);
                if(rec.Handover_Notice_Sent_Date__c){
                    firstNoticeDateSet.add(rec.First_Notice_Date__c);
                }
                if(rec.Notice_Generated_Date__c){
                   var val1 =  this.getFormatedNotice_Generated_Date(rec.Notice_Generated_Date__c);
                    noticeGenDateSet.add(val1);
                }
                if(rec.Reminder1_Notice_Date__c){
                    noticeReminderDateSet.add(rec.Reminder1_Notice_Date__c);
                }
                if(rec.Project__r){
                    //pnValueSet.add(rec.Project__r.Name);
                    //this.projBldMap.set(rec.Project__r.Name, new Set());
                    projIdProjNameMap.set(rec.Project__c, rec.Project__r.Name);
                }
                if(rec.Building__c){
                    //bldngValueSet.add(rec.Building_Name__c);
                    if(rec.Building__r.BCC_Issue_Date__c){
                        bldngIdSet.add(rec.Building__c);
                        this.buildIdBuildingNameCodeMap.set(rec.Building__c,rec.Building__r.Name+' - '+rec.Building__r.Building_Code__c);
                    }else if(rec.Inventory__r.Building__r.BCC_Issue_Date__c){
                        debugger;
                        bldngIdSet.add(rec.Inventory__r.Building__c);
                        this.buildIdBuildingNameCodeMap.set(rec.Inventory__r.Building__c,rec.Inventory__r.Building__r.Name+' - '+rec.Inventory__r.Building__r.Building_Code__c);
                    }
                    if(rec.Project__r && this.projIdBuildIdSetMap.size > 0 && this.projIdBuildIdSetMap.has(rec.Project__c)){
                        this.projIdBuildIdSetMap.get(rec.Project__c).add(rec.Building__c);
                    }else{
                        this.projIdBuildIdSetMap.set(rec.Project__c, new Set([rec.Building__c]));
                    }
                    /*if(rec.Project__c && this.projBldMap.has(rec.Project__c)){
                        let tempSet = this.projBldMap.get(rec.Project__r.Name);
                        tempSet.add(rec.Building_Name__c);
                        //this.projBldMap.get(rec.Project__r.Name);
                    }*/
                    
                }
                if(rec.Account__r){
                    customerNameSet.add(rec.Account__r.Name);
                }
                if(rec.Floor_Code__c){
                    floorSet.add(rec.Floor_Code__c);
                    this.floorIdFloorCodeMap.set(rec.Inventory__r.Floor__c,rec.Floor_Code__c);
                    if(rec.Building__c && this.builIdFloorIdMap.size > 0 && this.builIdFloorIdMap.has(rec.Building__c)){
                        this.builIdFloorIdMap.get(rec.Building__c).add(rec.Inventory__r.Floor__c);
                    }else{
                        this.builIdFloorIdMap.set(rec.Building__c, new Set([rec.Inventory__r.Floor__c]));
                    }
                    
                }
                if(rec.Paid_Percentage__c){
                    paidPercentageSet.add((rec.Paid_Percentage__c).toString());
                }
                if(rec.Paid_Amount__c){
                    amountPaidSet.add((rec.Paid_Amount__c).toString());
                }

            });

            this.paidPercentageValueSet =  [];
            this.paidPercentageValueSet.push({'value' : "None", 'label' : "None"});
            this.paidPercentageValueSet.push({'value' : "", 'label' : "All"});
            paidPercentageSet.forEach((val)=>{
                this.paidPercentageValueSet.push({'value' : val, 'label' : val});
            });
            this.amountPaidValueSet =  [];
            this.amountPaidValueSet.push({'value' : "None", 'label' : "None"});
            this.amountPaidValueSet.push({'value' : "", 'label' : "All"});
            amountPaidSet.forEach((val)=>{
                this.amountPaidValueSet.push({'value' : val, 'label' : val});
            });


            this.projNameValueSet =  [];
            this.projNameValueSet.push({'value' : "None", 'label' : "None"});
            this.projNameValueSet.push({'value' : "", 'label' : "All"});
            /*pnValueSet.forEach((val)=>{
                this.projNameValueSet.push({'value' : val, 'label' : val});
            });*/
            console.log('check projId Map ',projIdProjNameMap);
            for (let [key, value] of projIdProjNameMap) {
                console.log('inside proj Map loop');
                console.log(key, value);
                this.projNameValueSet.push({'value' : key, 'label' : value});
            }

            this.bldngNameValueSet =  [];
            this.bldngNameValueSet.push({'value' : "None", 'label' : "None"});
            this.bldngNameValueSet.push({'value' : "", 'label' : "All"});
            /*bldngValueSet.forEach((val)=>{
                this.bldngNameValueSet.push({'value' : val, 'label' : val});
            });*/
            console.log('check bld name Code Map ',this.buildIdBuildingNameCodeMap);
            bldngIdSet.forEach((val)=>{
                this.bldngNameValueSet.push({'value' : val, 'label' : this.buildIdBuildingNameCodeMap.get(val)});
            })
            
            this.customerNameValueSet = [];
            this.customerNameValueSet.push({'value' : "None", 'label' : "None"});
            this.customerNameValueSet.push({'value' : "", 'label' : "All"});
            customerNameSet.forEach((val)=>{
                this.customerNameValueSet.push({'value' : val, 'label' : val});
            });
            
            this.floorValueSet = [];
            this.floorValueSet.push({'value' : "None", 'label' : "None"});
            this.floorValueSet.push({'value' : "", 'label' : "All"});
            /*floorSet.forEach((val)=>{
                this.floorValueSet.push({'value' : val, 'label' : val});
            });*/
            console.log('check floorId Map ',this.floorIdFloorCodeMap);
            for (let [key, value] of this.floorIdFloorCodeMap) {
                console.log('inside floorId Map loop');
                console.log(key, value);
                this.floorValueSet.push({'value' : key, 'label' : value});
            }

            this.unitNameValueSet = [];
            this.unitNameValueSet.push({'value' : "None", 'label' : "None"});
            this.unitNameValueSet.push({'value' : "", 'label' : "All"});
            unitNameSet.forEach((val)=>{
                this.unitNameValueSet.push({'value' : val, 'label' : val});
            });

            this.noticeGenDateValueSet = [];
            this.noticeGenDateValueSet.push({'value' : "None", 'label' : "None"});
            this.noticeGenDateValueSet.push({'value' : "", 'label' : "All"});
            
            noticeGenDateSet.forEach((val)=>{
               // let val1 = this.getFormatedNotice_Generated_Date(val);
                  this.noticeGenDateValueSet.push({'value' : val, 'label' : val});
                
            });
                
        

            this.noticeReminderDateValueSet = [];
            this.noticeReminderDateValueSet.push({'value' : "None", 'label' : "None"});
            this.noticeReminderDateValueSet.push({'value' : "", 'label' : "All"});
            noticeReminderDateSet.forEach((val)=>{
                let val1 = this.getFormatedDate(val);
                //if(!this.noticeReminderDateValueSet.has(val1)){
                    this.noticeReminderDateValueSet.push({'value' : val1, 'label' : val1});
                //}
            });

            this.hnsDateValueSet =[];
            this.hnsDateValueSet.push({'value' : "None", 'label' : "None"});
            this.hnsDateValueSet.push({'value' : "", 'label' : "All"});
            firstNoticeDateSet.forEach((val)=>{
                let val1 = this.getFormatedDate(val);
                this.hnsDateValueSet.push({'value' : val1, 'label' : val1});
            });

            console.log('check bld names ',JSON.stringify(this.bldngNameValueSet));
            console.log('check bld projId Map ',this.projIdBuildIdSetMap);
            console.log('check bld floorId Map ',this.builIdFloorIdMap);
            console.log('check projList',JSON.stringify(this.projNameValueSet));

        }else if (result.error) {

            this.error = result.error;
            this.unitDataList = undefined;
        }
            
    }

    get getBldForProj(){
        //bldngNameValueSet
        let bldList = [];
        bldList.push({'value' : "None", 'label' : "None"});
        bldList.push({'value' : "", 'label' : "All"});
        console.log('check all >> ',JSON.stringify(this.projectValue));
        if(this.projectValue != ''){
            if(this.projIdBuildIdSetMap.has(this.projectValue)){
                let tempSet = this.projIdBuildIdSetMap.get(this.projectValue);
                tempSet.forEach((rec)=>{
                    if(rec != '' && rec != undefined && rec != null){
                        bldList.push({'value' : rec, 'label' : this.buildIdBuildingNameCodeMap.get(rec)});
                    }
                });
                console.log('buildingBasedOnProject >>> ', JSON.stringify(bldList));
                return bldList;
            }
        }else{
            console.log('Stringify >>> ', JSON.stringify(this.bldngNameValueSet));
            return this.bldngNameValueSet;
        }
    }

    //added by Rushda
    get getFloorBasedOnProjectBuilding(){
        let floorList = [
            { 'value': "None", 'label': "None" },
            { 'value': "", 'label': "All" }
        ];
        console.log('check all proj Value ff>> ',JSON.stringify(this.projectValue));
        console.log('check all build Value ff>> ',JSON.stringify(this.building));
        if(this.projectValue && !this.building){
            if(this.projIdBuildIdSetMap.has(this.projectValue)){
                let tempSet = this.projIdBuildIdSetMap.get(this.projectValue);
                if(tempSet.size > 0){
                    tempSet.forEach((rec)=>{
                        if(this.builIdFloorIdMap.has(rec)){
                            let floorIdSet = this.builIdFloorIdMap.get(rec);
                            if(floorIdSet.size > 0){
                                floorIdSet.forEach((value) => {
                                    console.log('floorIdValue ',value);
                                    if(this.floorIdFloorCodeMap.has(value)){
                                        floorList.push({'value' : value, 'label' : this.floorIdFloorCodeMap.get(value)});
                                    }
                                });
        
                            }
                        }
                        //bldList.push({'value' : rec, 'label' : this.buildIdBuildingNameCodeMap.get(rec)});
                    });
                }
                console.log('FloorBasedonProjectandBuilding >>> ', JSON.stringify(floorList));
                return floorList;
            }
        }else if(this.projectValue && this.building){
            if(this.builIdFloorIdMap.has(this.building)){
                let floorIdSet = this.builIdFloorIdMap.get(this.building);
                if(floorIdSet.size > 0){
                    floorIdSet.forEach((value) => {
                        console.log('floorIdValue ',value);
                        if(this.floorIdFloorCodeMap.has(value)){
                            floorList.push({'value' : value, 'label' : this.floorIdFloorCodeMap.get(value)});
                        }
                    });

                }
                return floorList;
            }
        }
        else{
            console.log('Stringify >>> floorValueSet ', JSON.stringify(this.floorValueSet));
            return this.floorValueSet;
        }
    }

    @wire(getCustomerUnits, {})
    getCustomerUnitData(result) {
        console.log('getting data');
        this.showSpinner = true;
        this.wiredData = result;
        this.visibleRecords = result.data;
        console.log('check for arrived data ', JSON.stringify(result.data));
        let temp;
        if(result.data != undefined){
            temp = JSON.parse(JSON.stringify(result.data));
            temp.forEach((rec, indx)=>{
            rec = this.getWrapper(rec, indx);
        });
        this.visibleRecords = temp;
        this.unitDataList = JSON.parse(JSON.stringify(temp));
        console.log('the data arrived ', JSON.stringify(this.visibleRecords));
        }
        this.showSpinner = false;

       

        if (result.data) {
            this.tempRecords = temp;//this.getMapOfResultData(JSON.parse(JSON.stringify(result.data)));
            this.unitDataList = JSON.parse(JSON.stringify(this.tempRecords));
            this.error = undefined;
            this.unitDataList2 = this.unitDataList;
            this.visibleRecords = this.unitDataList;
            this.startPosition = 0; //new addition
            if (this.unitDataList != undefined) {
                if (this.recordSize != 'All') {
                    this.disableNext = false;
                    this.visibleRecords = this.unitDataList2.slice(0, this.recordSize);
                } else {
                    this.disableNext = true;
                    this.visibleRecords = this.unitDataList2;
                }
            }
            console.log('getCustomerUnitData called2--> ');
            if (this.unitDataList.length <= this.recordSize) {
                console.log('getCustomerUnitData called 3--> ');
                this.disableNext = true;
                this.disablePrevious = true;
            }
            this.unitCount = this.unitDataList.length;
            console.log('getCustomerUnitData len ' + this.unitDataList.length);
            this.showSpinner = false;

        } else if (result.error) {
            this.showSpinner = false;
            console.log('Error' + JSON.stringify(result.error));
            this.error = result.error;
            this.unitDataList = undefined;
        }
    }

    getWrapper(rec, indx){
        console.log('get wrapper in action');
        rec.className = rec.First_Notice_Date__c ? 'showGrey fixFirstTwoCol' : 'showwhite fixFirstTwoCol',
        rec.Rowindex = indx;
        rec.cuLink = '/' + rec.Id; 
        rec.projectLink = '/' + rec.Project__c;
        rec.accLink = '/' + rec.Account__c;
        rec.IsCheck =false;
        rec.Notice_Generated_Date__frmtd = this.getFormatedNotice_Generated_Date(rec.Notice_Generated_Date__c);
        rec.allowNoticeGeneration = (rec.First_Notice_Date__c != undefined && rec.First_Notice_Date__c != null && rec.First_Notice_Date__c !='') ? false : true;
        this.cuMAP.set(rec.Id, rec.allowNoticeGeneration);
        return rec;
    }

    getFormatedNotice_Generated_Date(DateToFormat) {
        var DateFinal = null;
        var Notice_GeneratedDate = DateToFormat;
        var DateFormat = new Date(Notice_GeneratedDate);
        DateFinal = (("0" + DateFormat.getDate()).slice(-2)) + '-' + (("0" + (DateFormat.getMonth() + 1)).slice(-2)) + '-' + DateFormat.getFullYear() ;//+ ' ' + DateFormat.getHours() + ':' + DateFormat.getMinutes();
        return DateFinal;
    }

    getFormatedDate(DateToFormat) {
        var DateFinal = null;
        var DateFormat = new Date(DateToFormat);
        DateFinal = (("0" + DateFormat.getDate()).slice(-2)) + '-' + (("0" + (DateFormat.getMonth() + 1)).slice(-2)) + '-' + DateFormat.getFullYear();
        return DateFinal;
    }

    getMapOfResultData(ResultData) {
        this.Rowindex = -1;
        return ResultData.map(row => {
            console.log('DATE ::::: '+ this.getFormatedDate(row.Handover_Notice_Sent_Date__c.setDate(row.Handover_Notice_Sent_Date__c.getDate() + 30)));
            return {
                row, Rowindex: this.increaseIndex(),
                Name: row.Unit_Code__c,//Name,
                className: row.Handover_Notice_Sent_Date__c ? 'showGrey fixFirstTwoCol' : 'showwhite fixFirstTwoCol', Floor__c: row.Floor__c,
                IsCheck: this.checkForSelection(row.Id),
                Project_Name__c: row.Project_Name__c, Tower__c: row.Tower__c,
                Snags_Completed__c: row.Snags_Completed__c ? 'Yes' : 'No', Unit_Price__c: row.Unit_Price__c,
                Handover_Notice_Sent_Date__c: row.Handover_Notice_Sent_Date__c != undefined ? this.getFormatedDate(row.Handover_Notice_Sent_Date__c) : null,
                DLP_Start_Date__c: row.Handover_Notice_Sent_Date__c != undefined ? this.getFormatedDate(row.Handover_Notice_Sent_Date__c.setDate(row.Handover_Notice_Sent_Date__c.getDate() + 30)) : null,
                DLP_End_Date__c: row.Handover_Notice_Sent_Date__c != undefined ? this.getFormatedDate(row.Handover_Notice_Sent_Date__c.setDate(row.Handover_Notice_Sent_Date__c.getDate() + 395)) : null,
                Notice_Reminder1_Date__c: row.Notice_Reminder1_Date__c != undefined ? this.getFormatedDate(row.Notice_Reminder1_Date__c) : null,
                Snag1_Email_Date__c: row.Snag1_Email_Date__c ? row.Snag1_Email_Date__c : '',
                Snag2_Email_Date__c: row.Snag2_Email_Date__c ? row.Snag2_Email_Date__c : '',
                Handover_Date__c: row.Handover_Date__c != undefined ? this.getFormatedDate(row.Handover_Date__c) : null,
                Customer_Name__c: row.Customer_Name__c, Building__c: row.Building__c != undefined ? row.Building__r.Name : '',
                Documents_Size__c: row.Documents_Size__c, Hold_Reason__c: row.Hold_Reason__c,
                TOC_Issued__c: row.TOC_Issued__c ? 'Yes' : 'No',
                Batch_Number__c: row.Batch_Number__c != undefined ? row.Batch_Number__c : null,
                OK_to_serve_notice_HO_team__c: row.OK_to_serve_notice_HO_team__c ? 'Yes' : 'Not Ready',
                Payment_Cleared__c: row.Payment_Cleared__c ? 'Yes' : 'No',
                Document_Status__c: row.Document_Status__c != undefined ? row.Document_Status__c : '',
                Generate_Notice_Status__c: row.Generate_Notice_Status__c != undefined ? row.Generate_Notice_Status__c : '',
                Handover_Clearance__c: row.Handover_Clearance__c ? 'Yes' : 'No',
                Temporary_Handover__c: row.Temporary_Handover__c ? 'Yes' : 'No',
                Supporting_Doc_Status__c: row.Supporting_Doc_Status__c != undefined ? row.Supporting_Doc_Status__c : '',
                Appointment_Booked__c: row.Appointment_Booked__c != undefined ? this.getFormatedDate(row.Appointment_Booked__c) : null,
                Projects_Readiness__c: row.Projects_Readiness__c, Notice_Generated_Date: row.Notice_Generated_Date__c,
                Appointment_Status: row.Service_Appointments_del__r != undefined ? row.Service_Appointments_del__r[0].Appointment_Status__c : '',
                Notice_Generated_Date__c: row.Notice_Generated_Date__c != undefined ? this.getFormatedNotice_Generated_Date(row.Notice_Generated_Date__c) : null,
                recordLink: "/" + row.Id, customerRecordLink: "/" + row.Account__c, projectRecordLink: "/" + row.Project__c, buildingRecordLink: "/" + row.Building__c,

            };
        });
    }

    handlePaginations(event) {
        this.PageNumber = 1;
        this.recordSize = event.target.value;
        this.entries = this.recordSize;
        if (this.recordSize != 'All') {

            this.visibleRecords = this.unitDataList.slice(0, this.recordSize);
            this.startPosition = parseInt(this.recordSize);
            this.disablePrevious = true;
            this.disableNext = false;
        } else {
            ///this.recordSize = 0;
            //this.startPosition = 0;
            this.disablePrevious = true;
            this.disableNext = true;
            this.visibleRecords = this.unitDataList;
        }


    }

    nextPage(event) {
        console.log('startPosition-->' + this.startPosition);
        console.log('recordSize-->' + this.recordSize);
        this.startPosition = parseInt(this.startPosition);
        this.recordSize = parseInt(this.recordSize);
        //console.log('nextPage called' + (this.startPosition + this.recordSize));
        this.disablePrevious = false;
        if (this.recordSize != 'All') {
            this.next();
            this.PageNumber = this.PageNumber + 1;
           // this.selectedAll = false;
            console.log('next end');
        }
    }

    next() {
        console.log('Check row index ',this.visibleRecords[this.visibleRecords.length - 1].Rowindex);
        console.log('this.recordSize ',this.recordSize);

        let LastRecordPosition = this.visibleRecords[this.visibleRecords.length - 1].Rowindex + 1 + this.recordSize;
         console.log('Start position for next rowIndx >> '+LastRecordPosition);
        // console.log('LastRecordPosition'+LastRecordPosition);
        if (LastRecordPosition < this.unitDataList.length) {
            this.visibleRecords = this.unitDataList.slice(this.visibleRecords[this.visibleRecords.length - 1].Rowindex + 1, LastRecordPosition);
        } else {
            this.disableNext = true;
            this.visibleRecords = this.unitDataList.slice(this.visibleRecords[this.visibleRecords.length - 1].Rowindex + 1, this.unitDataList.length);
        }
        console.log('Handle Next finished clean');
    }

    previousPage(event) {
        this.startPosition = parseInt(this.startPosition);
        this.recordSize = parseInt(this.recordSize);
        this.disableNext = false;
        if (this.recordSize != 'All') {
            this.previous();
        }
    }

    previous() {
        let startPosition = this.visibleRecords[0].Rowindex - this.recordSize;
        let lastIndex = this.visibleRecords[0].Rowindex;
        if (startPosition > 0) {
            this.visibleRecords = this.unitDataList.slice(startPosition, lastIndex);
            this.recordSize = parseInt(this.entries);
            this.PageNumber = this.PageNumber - 1; //(this.PageNumber - 1)<1?1:
            //this.selectedAll = false;
        } else {
            this.disablePrevious = true;
            this.visibleRecords = this.unitDataList.slice(0, lastIndex);
            this.PageNumber = this.PageNumber - 1; //(this.PageNumber - 1)<1?1:
            this.selectedAll = false;
        }
    }

     /************ Methods for handling Main Search/Filter ****************/

     handleSearch(event) {
        console.log('event.target.value ' + event.target.value);
        this.searchName = event.target.value;
        if (this.searchName != null || this.searchName != '') {
            this.searchKey = this.searchName;
        } else {
            this.searchKey = null;
        }
        console.log('Search String is ' + this.searchKey);

    }

    handlebuildings(event) {
        this.buildings = event.detail.value;
        this.buildingName = this.buildings;

        if (this.buildingName != 'Buildings Name' && this.buildingName != null) {
            this.searchKey = null;
            this.buildingCheck = this.buildingName;
            // this.handleNoticeCount();
            // this.handleRemainingNoticeCount();
            // this.handleHandedOverCount();
        } else {
            this.buildingCheck = null;
        }

    }

    /************************* Table Filter Get Options *******************************/
    //Unit Name Options
    get options() {

        if (this.optionsArray != '') {
            var lookupObject = {};
            let tempOpt = [];
            for (var i in this.optionsArray) {
                lookupObject[this.optionsArray[i]["value"]] = this.optionsArray[i];
            }
            for (var key in lookupObject) {
                if (!tempOpt.includes(lookupObject[key])) {
                    tempOpt.push(lookupObject[key]);
                }
            }
            return tempOpt;
        } else {
            return this.optionsArray;
        }
    }

    handleChange(event) {
        if (event.target.type == 'checkbox') {
            let unitId = event.target.dataset.id;
            let rowindex = parseInt(event.target.dataset.rowindex);
            this.unitDataList[rowindex].IsCheck = event.target.checked;
            if (event.target.checked) {
              /*  if (!this.unitIds.includes(unitId)) this.unitIds.push(unitId);
                if (!this.listOfIds.includes(unitId)) this.listOfIds.push(unitId);
                if (!this.unitIdsForEmail.includes(unitId)) this.unitIdsForEmail.push(unitId);
                if (!this.hoTeamUnitIds.includes(unitId)) this.hoTeamUnitIds.push(unitId);
                if (!this.holdFieldUnitId.includes(unitId)) this.holdFieldUnitId.push(unitId);*/
            } else {
                this.selectedAll = false;
              /*  let index = this.unitIds.indexOf(unitId);
                if (index > -1) {
                    this.unitIds.splice(index, 1);
                    this.listOfIds.splice(index, 1);
                    this.unitIdsForEmail.splice(index, 1);
                }*/
            }
            console.log('unitIds** ' + JSON.stringify(this.unitIds));
           // this.disableGenerateDoc = this.unitIds.length <= 0;
          //  this.disableEmailService = this.unitIdsForEmail.length <= 0;
            
        }
    }

    handleCUCheckbox(event){
        if(event.target.checked){
            let id = event.target.dataset.id;
            this.selectedCUSet.add(id);
        }else{
            let id = event.target.dataset.id;
            this.selectedCUSet.delete(id);
        }
        if(this.unitDataList.length > 0 ){
            let selectedRec = event.target.dataset.id;
            this.unitDataList.forEach((rec)=>{
                if(rec.Id == selectedRec){
                    rec.IsCheck = event.target.checked;
                }
            });
        }
        console.log('check Ids');
        this.selectedCUSet.forEach((rec)=>{
            console.log('>>>>> ', rec);
        });
    }

    handleMasterCheckbox(event){
        this.selectedAll = event.target.checked;

        if(this.unitDataList.length > 0 ){
            this.unitDataList.forEach((rec)=>{
                    rec.IsCheck = event.target.checked;
                    if(this.selectedAll){
                        this.selectedCUSet.add(rec.Id);
                    }else{
                        this.selectedCUSet.delete(rec.Id);
                    }
                    
            });
        }
    }


    allSelected(event) {
        this.selectedAll = event.target.checked;
        let isChecked = event.target.checked;

        if (this.visibleRecords.length <= 0) {
            return;
        }
        let startPosition = 0;
        let EndPosition = 10;
        startPosition = this.visibleRecords[0].Rowindex;
        EndPosition = this.visibleRecords[this.visibleRecords.length - 1].Rowindex;

        for (let i = startPosition; i <= EndPosition; i++) {
            this.unitDataList[i].IsCheck = isChecked;
            let UnitID = this.unitDataList[i].Id;
            // console.log('UnitID-->'+UnitID);
            if (isChecked) {
             /*   if (UnitID != null && UnitID != undefined) {
                    if (!this.unitIds.includes(UnitID)) this.unitIds.push(UnitID);
                    if (!this.listOfIds.includes(UnitID)) this.listOfIds.push(UnitID);
                    if (!this.unitIdsForEmail.includes(UnitID)) this.unitIdsForEmail.push(UnitID);
                    if (!this.hoTeamUnitIds.includes(UnitID)) this.hoTeamUnitIds.push(UnitID);
                    if (!this.holdFieldUnitId.includes(UnitID)) this.holdFieldUnitId.push(UnitID);
                }*/
            } else {
               /* if (this.unitIds.length > 0) this.unitIds = [];
                if (this.listOfIds.length > 0) this.listOfIds = [];
                if (this.unitIdsForEmail.length > 0) this.unitIdsForEmail = [];
                if (this.hoTeamUnitIds.length > 0) this.hoTeamUnitIds = [];
                if (this.holdFieldUnitId.length > 0) this.holdFieldUnitId = [];*/
            }
        }

        console.log('unitIdsForEmail ALl ' + JSON.stringify(this.unitIdsForEmail));
       // this.disableGenerateDoc = !event.target.checked;
       // this.disableEmailService = !event.target.checked;
    }

    handleFilterChanged(event){
        let varName = event.target.dataset.vname;
        console.log('check variable name ',varName);
        this[varName] = event.detail.value;
    }

    @wire(getFilteredCustomerUnits, {
        'keySearch' : '$searchKey',
        'projectName' : '$projectValue',
        'building' : '$building',
        'snagCompleted' : '$snagCompleted',
        'customerName' : '$customerName',
        'floorValue' : '$floorValue',
        'noticeGenDate' : '$noticeGeneratedDate',
        'nrDate' : '$nrDate',
        'hNSDate' : '$hNSDate',
        'paidPercent' : '$paidPercentValue',
        'amountPaid' : '$amountPaid',
        'noticeType' :'$noticeType'
    })
    getFilteredUnitData(result) {
        console.log('getting data');
        this.showSpinner = true;
        this.wiredData = result;
        this.visibleRecords = result.data;
        console.log('check for arrived data ', JSON.stringify(result.data));
        let temp;
        if(result.data != undefined){
            temp = JSON.parse(JSON.stringify(result.data));
            temp.forEach((rec, indx)=>{
            rec = this.getWrapper(rec, indx);

            /*rec.Rowindex = indx;
            rec.cuLink = '/' + rec.Id; 
            rec.projectLink = '/' + rec.Project__c;
            rec.className= true/*rec.Handover_Notice_Sent_Date__c*/ /*? 'showGrey fixFirstTwoCol' : 'showwhite fixFirstTwoCol';*/
        });
        this.visibleRecords = temp;
        this.unitDataList = JSON.parse(JSON.stringify(temp));
        console.log('the data arrived ', JSON.stringify(this.visibleRecords));
        }
        this.showSpinner = false;

       

        if (result.data) {
            this.tempRecords = temp;//this.getMapOfResultData(JSON.parse(JSON.stringify(result.data)));
            this.unitDataList = JSON.parse(JSON.stringify(this.tempRecords));
            this.error = undefined;
            this.unitDataList2 = this.unitDataList;
            this.visibleRecords = this.unitDataList;
            this.startPosition = 0; //new addition
            if (this.unitDataList != undefined) {
                if (this.recordSize != 'All') {
                    this.disableNext = false;
                    this.visibleRecords = this.unitDataList2.slice(0, this.recordSize);
                } else {
                    this.disableNext = true;
                    this.visibleRecords = this.unitDataList2;
                }
            }
            console.log('getCustomerUnitData called2--> ');
            if (this.unitDataList.length <= this.recordSize) {
                console.log('getCustomerUnitData called 3--> ');
                this.disableNext = true;
                this.disablePrevious = true;
            }
            this.unitCount = this.unitDataList.length;
            console.log('getCustomerUnitData len ' + this.unitDataList.length);
            this.showSpinner = false;

        } else if (result.error) {
            this.showSpinner = false;
            console.log('Error' + JSON.stringify(result.error));
            this.error = result.error;
            this.unitDataList = undefined;
        }
    }

    reset(){
        this.searchKey = '';
        this.projectValue = '';
        this.building='';
        this.snagCompleted ='';
        this.customerName= '';
        this.floorValue ='';
        this.noticeGeneratedDate = '';
        this.nrDate = '';
        this.hNSDate = '';
        this.amountPaid = '';
        this.paidPercentValue = '';
        this.noticeType='';
        console.log('Done reset');
    }

    async changeOrder(event) {
        let order = event.target.dataset.order;
        let field = event.target.dataset.field;
        console.log('changeOrder called 2...order--->' + order + 'Field --->' + field);
        // console.log('before Sorting-->'+JSON.stringify(this.visibleRecords));
        let cloneData = [...this.visibleRecords];
        if (order == 'ASC')
            await cloneData.sort((a, b) => {
                var dateA = new Date(a[+'\'' + field + '\''] ? a[+'\'' + field + '\''] : null);
                var dateB = new Date(b[+'\'' + field + '\''] ? b[+'\'' + field + '\''] : null);
                return dateA > dateB ? 1 : -1;

            });
        else
            await cloneData.sort((a, b) => {
                var dateA = new Date(a[+'\'' + field + '\''] ? a[+'\'' + field + '\''] : null);
                var dateB = new Date(b[+'\'' + field + '\''] ? b[+'\'' + field + '\''] : null);
                return dateA < dateB ? 1 : -1;
            });

        if (field == 'Notice_Generated_Date__c')
            this.changeNoticeGeneratedDateOrder = !this.changeNoticeGeneratedDateOrder;
        else if (field == 'Handover_Notice_Sent_Date__c')
            this.changeNoticeSentDateOrder = !this.changeNoticeSentDateOrder;
        else if (field == 'Notice_Reminder1_Date__c')
            this.changeReminderNoticeSentDateOrder = !this.changeReminderNoticeSentDateOrder;
        else if (field == 'Handover_Date__c')
            this.changeDefaultHODateSentDateOrder = !this.changeDefaultHODateSentDateOrder;
        this.visibleRecords = cloneData;
    }

}