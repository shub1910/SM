import { LightningElement, api, track, wire } from 'lwc';
import { getObjectInfo,getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import COMPLAINT_SUB_TYPE_FIELD from '@salesforce/schema/Case.Complaint_Sub_Type__c';
import COMPLAINT_TYPE_FIELD from '@salesforce/schema/Case.Complaint_Type__c';
import CASE_OBJECT from '@salesforce/schema/Case';
import createCase from '@salesforce/apex/CustomerDetailsSrController.createCaseForComplaint';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { NavigationMixin } from 'lightning/navigation';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';

export default class CustomerUnitComplaint extends NavigationMixin(LightningElement) {
    @api customerUnit;
    @track selectedRequestType='';
    @track selectedRequestSubtype='';
    @track typeOptions = [];
    @track subTypeOptions = [];
    @track subOptions = [];
    @track description = '';
    @api accId;
    @api doclistComplaint = [];
    @api requestType;
    @track isCustomerPOA = false;
    caseStatus;
    caseSuccessMessage = '';
    isLoading = false;
    caseId;
    cancel = false;
    @track documentmap = new Map();
    @track mapSafeToSubmit = new Map();
    @track recordTypeId='';
    @track complaintRecordTypeId = '';
    @track queryRecordTypeId = '';
    //@api isQueryType = false; //changes for hiding customer poa checkbox -amar mishra
    allRequiredUploaded = false;
     handleDescription(event){
        this.description = event.target.value;
    }
    //changes for hiding customer POA checkbox when case is query
    @api
    set isQueryType(value) {
        this._isQueryType = value;
        if (value === true) {
            this.customerPOA = false; 
        }
            this.selectedRequestType = '';
            this.selectedRequestSubtype = '';
            this.description = '';
    }
    get isQueryType() {
        return this._isQueryType;
    }

    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseObjectInfo({data, error}) {
        if(data) {
            const rtInfos = data.recordTypeInfos;
            let rtValues = Object.values(rtInfos);
            console.log('rtValues',rtValues)
            for(let i = 0; i < rtValues.length; i++) {
                console.log('recors  ',  rtValues[i]);
                console.log('rtValues[i].name',rtValues[i].name)
                if(rtValues[i].name=='Complaint' || rtValues[i].name=='Request'){
                    if(rtValues[i].name == this.requestType) {
                        this.selectedRequestType = '';
                        this.selectedRequestSubtype = '';
                        this.recordTypeId  = rtValues[i].recordTypeId;
                    }
                    console.log('recordType selected complaint')
                }
                else if(rtValues[i].name=='Query'){
                     this.queryRecordTypeId = rtValues[i].recordTypeId;
                      console.log('recordType selected query')
                }
                
            }
           this.recordTypeId = this.requestType === 'Query' ? this.queryRecordTypeId : this.recordTypeId;
            console.log('this.recordTypeId',this.recordTypeId);
        }else if(error) {
            window.console.log('Error'+JSON.stringify(error));
        }
    }
   

    // @wire(getPicklistValuesByRecordType, { objectApiName: CASE_OBJECT, recordTypeId: '$recordTypeId' })
    // picklistValues({ error, data }) {
    //     if (data) {
    //         console.log('data'+ JSON.stringify(data));
    //         if (data.picklistFieldValues.Complaint_Type__c) {
    //             //this.typeOptions = data.picklistFieldValues.Request_Type__c.values;

    //             this.typeOptions = [{label : '--None--', value : ''}];
    //             data.picklistFieldValues.Complaint_Type__c.values.forEach((rec)=>{
    //                 console.log('rec'+rec);
    //                 let temp = {};
    //                 temp['label'] = rec.label;
    //                 temp['value'] = rec.value;
    //                 this.typeOptions.push(temp);
    //             });
    //         }
    //         // if (data.picklistFieldValues.Complaint_Sub_Type__c) {
    //         //     //this.subTypeOptions = data.picklistFieldValues.Request_Sub_Type__c.values;

    //         //     this.subTypeOptions = [{label : '--None--', value : ''}];
    //         //     data.picklistFieldValues.Complaint_Sub_Type__c.values.forEach((rec)=>{
    //         //         console.log('rec'+rec);
    //         //         let temp = {};
    //         //         temp['label'] = rec.label;
    //         //         temp['value'] = rec.value;
    //         //         this.subTypeOptions.push(temp);
    //         //     });
    //         // }
    //     } else if (error) {
    //         console.log('Error fetching picklist values:', error);
    //     }
    // }

    @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: COMPLAINT_TYPE_FIELD })
    countryFieldInfo({ data, error }) {
        if (data) {
            console.log('Data typeOptions', JSON.stringify(data))
            this.typeOptions = data.values.map(ele => {
                return { label: ele.label, value: ele.value }
            });
            console.log('typeOptions', JSON.stringify(this.typeOptions))
        } else if (error) {
            console.log(error)
        }

    }


  @wire(getPicklistValues, { recordTypeId: '$recordTypeId', fieldApiName: COMPLAINT_SUB_TYPE_FIELD })
    if({ data, error }) {
        if (data) {
            this.subTypeOptions = data;
            console.log('this.subTypeOptions', JSON.stringify(this.subTypeOptions))
            // let key = this.subTypeOptions.controllerValues[this.selectedRequestType];
            // this.subOptions = this.subTypeOptions.values.filter(opt => opt.validFor.includes(key));
            console.log('subOptions', JSON.stringify(data.values))
        } else if (error) {
            console.log(error)
        }
    }
    
    handlePicklistChange(event) {
        const fieldName = event.target.name;
        const fieldValue = event.detail.value;

        console.log('fieldName = ' + fieldName);

        if (fieldName === 'ComplaintType') {
            this.selectedRequestType = fieldValue;
           
            let key = this.subTypeOptions.controllerValues[this.selectedRequestType];
            this.subOptions = this.subTypeOptions.values.filter(opt => opt.validFor.includes(key));
            console.log('subOptions', JSON.stringify(this.subOptions))
        } 
        if (fieldName === 'ComplaintSubType') {
            this.selectedRequestSubtype = fieldValue;
            console.log('selectedRequestSubtype', this.selectedRequestSubtype)
        }
        if(this.selectedRequestType != '' && this.selectedRequestSubtype != '') {
            this.disableButton = false;
        }
    }



    handleDescription(event){
        this.description = event.target.value;
    }

    saveCase(event){
        this.isLoading = true;
        console.log('this.textAreaValue ONE ::::: '+ this.textAreaValue);
        console.log('this.selectedRequestType ONE ::::: '+ this.selectedRequestType);
        console.log('this.selectedRequestSubtype ONE ::::: '+ this.selectedRequestSubtype);
        if(!!this.description && !!this.selectedRequestType && !!this.selectedRequestSubtype) {
            const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
            console.log('uploadDocComp.getStatus() :::: '+ JSON.stringify(uploadDocComp.getStatus()));
            const isValid = true;
            this.documentmap.forEach((rec)=>{
                if(isValid){
                    if(!rec.safe){
                        isValid =false;
                    }
                }
            });

            if(!isValid){
                this.isLoading = false;
                this.showToast('Wait ', 'Document upload in progress','error');
                return;
            }

            let cvids = [];
            this.mapSafeToSubmit.forEach((rec)=>{
                if(rec.cvId && !cvids.includes(rec.cvId))
                    cvids.push(rec.cvId);
            });

            if (uploadDocComp && isValid) {
                let obj = uploadDocComp.getStatus();
                console.log('uploadDocComp.getStatus() :::: '+ uploadDocComp.getStatus());
                obj.docList.forEach(obj => {
                    obj.documentId = obj.document__c;
                });
                if(obj.allRequiredUploaded) {
                    this.isLoading = true;
                    console.log(console.log('---||| ' ,event.target.name));
                    if(event.target.name == 'Submit'){
                        this.status = this.requestType === 'Query' ? 'Closed' : 'Submitted';
                    }else if(event.target.name == 'SaveAsDraft'){
                        this.status = 'Draft';
                    }
                    createCase({accountId:this.accId,existingUnit:this.customerUnit,description:this.description,requestType:this.selectedRequestType,requestSubType:this.selectedRequestSubtype,status : this.status,docList:obj.docList,isCustomerPOA:this.isCustomerPOA,recordTypeName:this.requestType})
                        .then(result=>{
                            if(result.status == 'Success') {
                                this.caseId = result.cs.Id;
                                console.log('result ',result);
                                let caseNumber = result.CaseNumber;
                                this.caseSuccessMessage = 'The Case has been created Successfully';
                                console.log(this.caseSuccessMessage);
                                console.log(result);
                                //this.successNotification();
                                if(cvids && cvids.length){
                                    associateCaseNContentVersions({caseId: this.caseId, documents: cvids})
                                    .then(filesassociation=>{
                                        console.log('filesassociation: ',filesassociation);
                                        this.isLoading = false;
                                        this.navigatingToCase();
                                        this.showToast('Success',this.caseSuccessMessage,'success');
                                    })
                                    .catch(err=>{
                                        this.isLoading = false;
                                        console.log('Error', err);
                                    });
                                }else{
                                this.isLoading = false;
                                this.navigatingToCase();
                                this.showToast('Success',this.caseSuccessMessage,'success');
                                }

                            } else {
                                this.isLoading = false;
                                this.showToast('Error', result.status,'error');
                            }
                            
                    }).catch(error=>{
                        this.isLoading = false;
                            // this.errorNotification();
                        console.log(error);
                    })
                } else{
                    this.isLoading = false;
                    console.log('obj.allRequiredUploaded---'+obj.allRequiredUploaded);
                    if(!obj.allRequiredUploaded) {
                        //this.showToast('Error', 'Required Documents not Uploaded','error');
                        this.showToast('Error', 'all required files not uploaded.','error');
                    } 
                    console.log('all required files not uploaded');
                }
            }
        } else {
            if(this.description == undefined || this.description == '' || this.description == null){
                console.log('this.textAreaValue ::::: '+ this.textAreaValue);
                let elm1 = this.template.querySelector('.descriptionClass');
                elm1.setCustomValidity('Please enter Description.');
                elm1.reportValidity();
                //this.isLoading = false;
            }
            if(this.selectedRequestType  == undefined || this.selectedRequestType == '' || this.selectedRequestType == null){
                console.log('this.selectedRequestType ::::: '+ this.selectedRequestType);
                debugger;
                let elm2 = this.template.querySelector('.requestTypeClass');
                elm2.setCustomValidity('Please enter Request Type.');
                elm2.reportValidity();
                //this.isLoading = false;
            }
            if(this.selectedRequestSubtype  == undefined || this.selectedRequestSubtype == '' || this.selectedRequestSubtype == null){
                console.log('this.selectedRequestSubtype ::::: '+ this.selectedRequestSubtype);
                let elm3 = this.template.querySelector('.requestSubTypeClass');
                elm3.setCustomValidity('Please enter Request sub type.');
                elm3.reportValidity();
                //this.isLoading = false;
            }
            this.isLoading = false;
        }
    }

    showToast(title,message,variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
            mode: 'dismissible'
        });
        this.dispatchEvent(evt);
    }

    errorNotification(){
        const evt = new ShowToastEvent({
        title: 'error',
        message: 'The Case Creation is UnSuccessful',
        variant: 'error',
        mode : dismissible
        });
        this.dispatchEvent(evt);

    }

    navigatingToCase(){
        console.log('this.caseId---'+this.caseId);
        this[NavigationMixin.Navigate]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: this.caseId,
                        objectApiName: 'Case',
                        actionName: 'view'
                    }
                });
    }

    handleCancel(){
        this.cancel = !this.cancel;
        const cancelEvent = new CustomEvent("cancel", { detail: true });
        // Dispatches the event.
        this.dispatchEvent(cancelEvent);
    }
    isCustomerPOAHandler(event){
        this.isCustomerPOA = event.detail.checked;
        console.log('this.doclistComplaint ONE ::::: '+ JSON.stringify(this.doclistComplaint));
        let tempList = JSON.parse(JSON.stringify(this.doclistComplaint));
        tempList.forEach((rec)=>{
            if(rec.docName === 'Customer POA'){
                rec.required = event.detail.checked;
            }
        });
        this.doclistComplaint = tempList;
    }
     handleUpdateToMap(event){
        this.documentmap.set(event.detail.cdId, event.detail );
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        console.log('uploadDocComp.getStatus() :::: '+ JSON.stringify(uploadDocComp.getStatus()));
        if(obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.doclistComplaint = uploadDocComp.getStatus().docList;


        let olddata = this.mapSafeToSubmit.get(event.detail.cdId);
        let newdata = event.detail;
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.mapSafeToSubmit.set(event.detail.cdId, newdata );
    }
    handleAddToMap(event){
        console.log('add to map in action', JSON.stringify(event.detail));

        this.documentmap.set(event.detail.cdId, event.detail.cdId );

        this.mapSafeToSubmit.set(event.detail.cdId, event.detail );
        console.log('process done on updation ');
    }
    spinnerHandler(event){
        this.isLoading = event.detail.isLoading;
    }
    get enableSubmit() {
        console.log('this.description---'+this.description);
        /*if(this.selectedRequestType != undefined && this.selectedRequestType != '' && 
            this.selectedRequestSubtype != undefined && this.selectedRequestSubtype != '' && 
            this.description != undefined && this.description &&
            (this.allRequiredUploaded || (this.customerUnit == undefined || this.customerUnit == ''))) {*/
            return false;
        /*} else {
            return true;
        }*/
    }
}