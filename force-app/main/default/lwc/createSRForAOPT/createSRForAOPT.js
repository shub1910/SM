import { LightningElement,api, track,wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getAllActiveProjects from '@salesforce/apex/createSRForAOPTController.getAllActiveProjects';
import getCaseDraftDetails from '@salesforce/apex/createSRForAOPTController.getCaseDraftDetails';
import getBookingsForSelectedProject from '@salesforce/apex/createSRForAOPTController.getBookingsForSelectedProject';
import getCustomerUnitsForSelectedBooking from '@salesforce/apex/createSRForAOPTController.getCustomerUnitsForSelectedBooking';
import getAggregatedPaymentLineItems from '@salesforce/apex/createSRForAOPTController.getAggregatedPaymentLineItems';
import {ShowToastEvent} from 'lightning/platformShowToastEvent';
import staticResourceURL from '@salesforce/resourceUrl/DG_CRF_Form_ENG';
import getAOPTsDocumentsList from '@salesforce/apex/createSRForAOPTController.getAOPTsDocumentsList';
import createSR from '@salesforce/apex/createSRForAOPTController.createSR';
import generateSOA from '@salesforce/apex/SOAController.generateSOA';
import checkUnitPaymentPlanCountAndGetPaymentLineItems from '@salesforce/apex/createSRForAOPTController.checkUnitPaymentPlanCountAndGetPaymentLineItems';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';

export default class CreateSRForAOPT extends NavigationMixin(LightningElement) {
    @api accountId;
    @api caseId;
    @track isLoading = false;
    @track listOfProjects;
    @track listOfBookings;
    @track listOfUnits;
    @track projectsNotFound = true;
    @track bookingNotFound = true;
    @track unitNotFound = true;
    @track recordsNotFound = false;
    @track projectName;
    @track bookingName;
    @track unitName;
    @track isEditableFirstTable = false;
    @track isEditableSecondTable = true;
    @track selectedUnits = [];
    @track isDisabledProceedHandler = true;
    @track originalAggregatedPPs = [];
    @track revisedAggregatedPPs = [];
    @track scheduledAggregatedLineItemsOnload = [];
    @track isBuyerPOA = false;
    @track isDisable = false;
    @track documentListForAOPT = [];
    @track mapSafeToSubmit = new Map();
    @track documentIdsToBeUpdate = [];
    @track documentIdsToBeRemove = [];
    @track requiredUnUploadedDocuments = [];
    @track isDraft = false;
    @track isDraftVisibility = false;
    @track selectedPaymentPlanAndItsRevisedInstallments = [];
    tableHeaders = ['Customer Unit Name','Payment Plan Name','Selling Price','Paid Amount','Outstanding Amount','Unit Status'];
    connectedCallback(){
      //  this.getInitialData();
        this.fetchAOPTsDocuments();
        if(this.caseId != null && this.caseId != undefined){
            this.isDraftVisibility = true;
           // this.isDisable = true;
            this.isDisplayAggregatedLineItems = true;
            this.isDisabledProceedHandler = true;
        }
        
    }
    @wire(getAllActiveProjects, {recordId: '$accountId'}) 
    getInitialData(par) {
        this.parameter = par;
        let {data , error} = par;
        try{
            console.log('data ==> ' , JSON.stringify(data));
            if(data != null){
                this.listOfProjects = data;
                this.projectsNotFound = false;
                this.recordsNotFound = false;
                if(this.caseId != null && this.caseId != undefined){
                    this.getExistingCaseDetails(this.caseId);
                }
            }else{
                //this.projectsNotFound = true;
                this.recordsNotFound = true;
            }
            
        }catch(error){
            this.isLoading = false;
            console.log('error stringify ==> ', JSON.stringify(error));
        }
    }
   /*  getInitialData(){
        console.log('case id ==> ' , this.caseId);
        this.isLoading = true;
        getAllActiveProjects({accountId : this.accountId}).then(result =>{
            console.log('result ==> ' , JSON.stringify(result));
            if(result != null){
                this.listOfProjects = result;
                this.projectsNotFound = false;
                this.recordsNotFound = false;
                if(this.caseId != null && this.caseId != undefined){
                    this.getExistingCaseDetails(this.caseId);
                }
            }else{
                //this.projectsNotFound = true;
                this.recordsNotFound = true;
            }
            this.isLoading = false;
        }).catch(error =>{
            console.log('error ==> ' , JSON.stringify(error));
            this.isLoading = false;
        })
    } */
    spinnerHandler(event){
        this.isLoading = event.detail.isLoading;
    }
    getExistingCaseDetails(caseId){
        this.isLoading = true;
        getCaseDraftDetails({caseId : caseId}).then(result =>{
            if(result){
                console.log('createSRForAOPT ==> getExistingCaseDetails ==> result ==> ', result);
                this.projectName = result.draftedCase.Sales_Booking__r.Project__c;
                this.listOfUnits = result.listOfUnits;
                this.selectedUnits = result.draftedUnitIds;
                this.listOfUnits.filter((unit) =>{
                    this.selectedUnits.filter((unitId) =>{
                        if(unit.customerUnit.Id == unitId){
                            unit.isChecked = true;
                        }
                    })
                })
                this.isBuyerPOA = result.draftedCase.Is_Customer_POA__c;
                this.originalAggregatedPPs = result.selectedPaymentPlanAndItsOriginalInstallments[0].scheduledPPLineItems;
                this.revisedAggregatedPPs = result.selectedPaymentPlanAndItsRevisedInstallments[0].scheduledPPLineItems;
                this.scheduledAggregatedLineItemsOnload = this.revisedAggregatedPPs;
                this.selectedPaymentPlanAndItsRevisedInstallments = result.selectedPaymentPlanAndItsRevisedInstallments;
                this.documentListForAOPT = this.prepareDocumentListWrapper(result.aoptUploadedDocuments);
                if(result.customePOADocument != null){
                    this.buyerPOADocList = this.prepareDocumentListWrapper(result.customePOADocument);
                }
                
                /* 
                let temp ={};
                    temp['docName'] = rec.Document_Type__c;
                    temp['required'] = rec.Is_Required__c;
                    this.documentListForAOPT.push(temp);
                */
                /* if(this.listOfUnits.length == this.selectedUnits.length){
                    this.template.querySelector('.masterCheckbox').checked = true;
                } */
                this.recordsNotFound = false;
                this.unitNotFound = false;
                this.isDisabledProceedHandler = this.selectedUnits.length > 0 ? false : true;
            }else{
                this.unitNotFound = true;
                this.recordsNotFound = true;
            }
            this.isLoading = false;
        }).catch(error =>{
            console.log('createSRForAOPT ==> getExistingCaseDetails ==> error ==> ', JSON.stringify(error));
            this.isLoading = false;
        })
    }
    prepareDocumentListWrapper(docList){
        var tempDocList = [];
        docList.filter((doc) =>{
            let temp ={};
            temp['docName'] = doc.Document_Type__c;
            temp['required'] = true;
            temp['uploaded'] = true;
            temp['disabled'] = false;
            temp['document__c'] = doc.Id;
            temp['view'] = true;
            temp['rec'] = doc;
            tempDocList.push(temp);
        })
        return tempDocList;
    }
    handleProjectChange(event){
        this.originalAggregatedPPs = [];
        this.revisedAggregatedPPs = [];
        this.scheduledAggregatedLineItemsOnload = [];
        this.selectedUnits = [];
        this.documentIdsToBeUpdate = [];
        this.documentIdsToBeRemove = [];
        this.requiredUnUploadedDocuments = [];
        this.selectedPaymentPlanAndItsRevisedInstallments = [];
        this.isDisabledProceedHandler = true;
        this.projectName = event.target.value;
        
        this.isDisplayAggregatedLineItems = false;
        console.log('this.projectName ==> ' , this.projectName);
        this.isLoading = true;
        getCustomerUnitsForSelectedBooking({accountId : this.accountId , projectId : this.projectName , caseId : this.caseId}).then(result =>{
            if(result != null){
                console.log('result ==> ' , JSON.stringify(result));
                this.listOfUnits = result;
                this.recordsNotFound = false;
                this.unitNotFound = false;
            }else{
                this.unitNotFound = true;
                this.recordsNotFound = true;
            }
            this.isLoading = false;
        }).catch(error =>{
            console.log('error ==> ' , JSON.stringify(error));
            this.isLoading = false;
        })
        
    }
    handleMasterCheckbox(event){
        let val = event.target.checked;
        this.listOfUnits.filter((unit) =>{
            unit.isChecked = event.target.checked;
        })
        if(val){
            this.selectedUnits = [];
            this.selectedUnits = this.listOfUnits.map(i=> {return i.customerUnit.Id});
            this.template.querySelectorAll('.childCheckbox').forEach(i=>{
                i.checked = true;
            });
        }
        else{
            this.selectedUnits = [];
            this.template.querySelectorAll('.childCheckbox').forEach(i=>{
                i.checked = false;
            });
        }
        this.isDisabledProceedHandler = this.selectedUnits.length > 0 ? false : true;
        console.log('handleMasterCheckbox ==> ' , event.target.checked , 'this.selectedUnits ==> ' , JSON.stringify(this.selectedUnits));
    }
    handleTableCheckbox(event){
        let invId = event.target.name;
        this.listOfUnits.filter((unit) =>{
            if(unit.customerUnit.Id == invId){
                unit.isChecked = event.target.checked;
            }else if(event.target.checked){
                unit.isChecked = !event.target.checked;
            }
        });
        this.selectedUnits = [];
        if(event.target.checked){
            this.selectedUnits.push(invId);
            if(this.listOfUnits.length == this.selectedUnits.length){
                // this.template.querySelector('.masterCheckbox').checked = true;
            }

        }
        else if(this.selectedUnits.includes(invId)){
            let index = this.selectedUnits.indexOf(invId);
            this.selectedUnits.splice(index,1);
            // this.template.querySelector('.masterCheckbox').checked = false;
        }
        this.isDisabledProceedHandler = this.selectedUnits.length > 0 ? false : true;
        console.log('handleTableCheckbox ==> ' , event.target.checked , 'this.selectedUnits ==> ' , JSON.stringify(this.selectedUnits));
    }
    proceedHandler(){
        var bookingIds = [];
        this.listOfUnits.filter((unit) =>{
            console.log('unit ==> ' , JSON.stringify(unit));
            if(this.selectedUnits.includes(unit.customerUnit.Id)){
                console.log('found ==> ' , unit.customerUnit.Sales_Booking__c);
                bookingIds.push(unit.customerUnit.Sales_Booking__c);
            }
        })
        console.log('bookingIds ==> ' , JSON.stringify(bookingIds));
        if(bookingIds.every(id => id === bookingIds[0])){
            console.log('selected units from the same bookings');
            this.showToast('success','Proceed','success');
            this.proceedForPaymentLineItems();
        }else{
            console.log('selected units from the different bookings');
            this.showToast('warning','Please select the units from the same booking','warning');
        }
    }
    customerUnitPaymentPlanIds = '';
    customerUnitsBookingId = '';
    isDisplayAggregatedLineItems = false;
    async proceedForPaymentLineItems(){
        var ppId = ''
        var bookingId = '';
        this.listOfUnits.filter((unit) =>{
            if(this.selectedUnits.includes(unit.customerUnit.Id)){
                console.log('found ==> ' , unit.paymentPlan.Id);
                console.log('booking Id ==> ' , unit.customerUnit.Sales_Booking__c);
                ppId = unit.paymentPlan.Id;
                bookingId = unit.customerUnit.Sales_Booking__c;
            }
        })
        this.customerUnitPaymentPlanIds = ppId;
        this.customerUnitsBookingId = bookingId;
        console.log('this.selectedUnits ::::: '+ this.selectedUnits);
        if(this.customerUnitsBookingId != ''){
            //here we will check for the selected units do we have more than one selected payment plans?
            var result = await checkUnitPaymentPlanCountAndGetPaymentLineItems({selectedUnitIds : this.selectedUnits});
            if(result != null){
                console.log('inside iffff');
                this.originalAggregatedPPs = result;
                this.revisedAggregatedPPs = result;
                this.scheduledAggregatedLineItemsOnload = this.revisedAggregatedPPs;
                this.isDisplayAggregatedLineItems = true;
            }else{
                console.log('inside else');
                this.isDisplayAggregatedLineItems = true;
            }
        }
        console.log('this.customerUnitPaymentPlanIds ==>' , this.customerUnitPaymentPlanIds);
        console.log('this.customerUnitsBookingId ==>' , this.customerUnitsBookingId);
    }


    @track documentmap = new Map();
    handleAddToMap(event){
        console.log('add to map in action', JSON.stringify(event.detail));
        this.documentmap.set(event.detail.docUniqueName, event.detail.cdId );
        // this.documentmap.set(event.detail.docName, event.detail.document__c );
        this.mapSafeToSubmit.set(event.detail.cdId, event.detail );
    }

    handleUpdateToMap(event){
        console.log('update to map in action', JSON.stringify(event.detail));
        console.log('event.detail.docName ==> ' , event.detail.docName , ' event.detail.document__c ==> ' , event.detail.document__c);
        this.documentmap.set(event.detail.docName, event.detail.document__c);
        console.log('this.documentmap ==> ' , this.documentmap);

        let olddata = this.mapSafeToSubmit.get(event.detail.cdId);
        let newdata = event.detail;
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.mapSafeToSubmit.set(event.detail.cdId, newdata );
    }
    redirectToUnitHandler(event){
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
    cancelHandler(){
        console.log('redirectToUnitHandler => selected unit id is => ', event.currentTarget.dataset.id);
        this[NavigationMixin.GenerateUrl]({
            type: "standard__recordPage",
            attributes: {
                recordId: this.accountId,
                actionName: 'view'
            }
        }).then(url => {
            window.location.href = url;
        });
    }
    proceedPaymentPlansHandler(){
        this.template.querySelectorAll("c-aggregated-line-items-modification-component").forEach(element => {
            element.proceedScheduledPlan();
        });
    }
    _2ndScreenproceedHandler(event){
        console.log('this.selectedUnits serialize ==> ' , JSON.stringify(this.selectedUnits));
        let submitType = event.currentTarget.dataset.name;
        this.isDraft = (submitType.includes('Submit')) ? false : true;
        console.log('isDraft' , this.isDraft);
        this.requiredUnUploadedDocuments = [];
        this.template.querySelectorAll('.ReqDocument').forEach(doc =>{
            var statuses = doc.getStatus();
            statuses.docList.forEach(status =>{
                //console.log('status ==> ' , JSON.stringify(status) , ' docName ==> ' , status.docName , ' is uploaded ==> ' , status.uploaded);
                if(!status.uploaded && status.required){
                    this.requiredUnUploadedDocuments.push(status.docName);
                }
            })
        });
        if(this.requiredUnUploadedDocuments.length > 0){
            let errorMSG = 'Please upload the required documents : '+ JSON.stringify(this.requiredUnUploadedDocuments);
            this.showToast('error' , errorMSG , 'error');
        }else{
            console.log('this.isBuyerPOA ==> ' , this.isBuyerPOA);
            this.documentIdsToBeUpdate = [];
            for (let [key, value] of this.documentmap) {
                console.log(key, value);
                this.documentIdsToBeUpdate.push(value);
            }


            let cvids = [];
            this.mapSafeToSubmit.forEach((rec)=>{
                if(rec.cvId && !cvids.includes(rec.cvId))
                    cvids.push(rec.cvId);
            });

            console.log('this.revisedAggregatedPPs ==> ' , JSON.stringify(this.revisedAggregatedPPs));
            console.log('this.documentIdsToBeUpdate ==> ' , JSON.stringify(this.documentIdsToBeUpdate));
            console.log('this.documentIdsToBeRemove ==> ' , JSON.stringify(this.documentIdsToBeRemove));
            this.isLoading = true;
            createSR({
                revisedAggregatedPPs    : this.revisedAggregatedPPs,
                documentIdsToBeUpdate   : this.documentIdsToBeUpdate,
                documentIdsToBeRemove   : this.documentIdsToBeRemove,
                isBuyerPOA              : this.isBuyerPOA,
                selectedUnit            : this.selectedUnits,
                accountId               : this.accountId,
                isDraft                 : this.isDraft,
                isResumeDraft           : this.isDraftVisibility,
                revisedPPLineItems      : this.selectedPaymentPlanAndItsRevisedInstallments,
                caseId                  : this.caseId
                
            }).then(result =>{
                console.log('result ==> ' , result);

                let caseId = result;
                if(cvids && cvids.length){
                    associateCaseNContentVersions({caseId: caseId, documents: cvids})
                    .then((filesassociation) => {
                        console.log('filesassociation: ',filesassociation);
                        this.showToast('success','Service request created successfully','success');
                        this[NavigationMixin.Navigate]({
                            type: 'standard__recordPage',
                            attributes: {
                                recordId: caseId,
                                actionName: 'view'
                            }
                        });
                        this.isLoading = false;
                    })
                    .catch((error) => {
                        console.log('error ==> ' , JSON.stringify(error));
                        this.showToast('error',error,'error');
                        this.isLoading = false;
                    });
                }else{
                    this.showToast('success','Service request created successfully','success');
                    this[NavigationMixin.Navigate]({
                        type: 'standard__recordPage',
                        attributes: {
                            recordId: result,
                            actionName: 'view'
                        }
                    });
                    this.isLoading = false;
                }
                
            }).catch(error =>{
                console.log('error ==> ' , JSON.stringify(error));
                this.showToast('error',error,'error');
                this.isLoading = false;
            })
        }
    }
    _2ndScreenPreviousHandler(){
        this.checkUploadedDocumentsStatus();
        this.isDisable = false;
        console.log('this.isDisable ==> ' , this.isDisable);
       /*  if(this.isDraftVisibility){
            this.isDisable = true;
        }else{
            this.isDisable = false;
        } */
        

    }
    updatedAggregatedPlansHandler(event){
        console.log('event called ==> event.detail from the child component ==> ' , JSON.stringify(event.detail));
        if(event.detail.isEditable){
            this.revisedAggregatedPPs = event.detail.aggregatedPPs;
            this.scheduledAggregatedLineItemsOnload = event.detail.scheduledAggregatedLineItemsOnload;
            this.isDisable = true;
            if(this.isDraftVisibility){
                this.selectedPaymentPlanAndItsRevisedInstallments = [];
                this.selectedPaymentPlanAndItsRevisedInstallments = [...event.detail.selectedPaymentPlanAndItsRevisedInstallments];
                console.log('this.selectedPaymentPlanAndItsRevisedInstallments after event update ==> ' , JSON.stringify(this.selectedPaymentPlanAndItsRevisedInstallments));
            }
        }else{
            this.originalAggregatedPPs = event.detail.aggregatedPPs;
        }
        
    }
    
    checkUploadedDocumentsStatus(){
        this.documentListForAOPT = []
        this.buyerPOADocList = [];
        /* this.documentIdsToBeUpdate = [];
        for (let [key, value] of this.documentmap) {
            this.documentIdsToBeUpdate.push(value);
        }
        console.log('this.documentIdsToBeUpdate ==> ' , JSON.stringify(this.documentIdsToBeUpdate)); */
        this.template.querySelectorAll('.aoptDocs').forEach(doc =>{
            var statuses = doc.getStatus();
            statuses.docList.forEach(status =>{
                console.log('status aoptDocs==> ' , JSON.stringify(status));
                this.documentListForAOPT.push(status);
            })
        });
        if(this.isBuyerPOA){
            this.template.querySelectorAll('.buyerDoc').forEach(doc =>{
                var statuses = doc.getStatus();
                statuses.docList.forEach(status =>{
                    console.log('status buyerDoc==> ' , JSON.stringify(status));
                    this.buyerPOADocList.push(status);
                })
            });
        }
    }
    fetchAOPTsDocuments(){
        getAOPTsDocumentsList().then(result =>{
            if(result != null){
                result.forEach((rec)=>{
                    let temp ={};
                    temp['docName'] = rec.Document_Type__c;
                    temp['required'] = rec.Is_Required__c;
                    if(temp.docName != "Additional Document"){
                        this.documentListForAOPT.push(temp);
                    }
                });
            }
            console.log('documentListForAOPT ==> ' , JSON.stringify(this.documentListForAOPT));
        }).catch(error =>{
            console.log('error ==> ' , JSON.stringify(error));
        })
    }
    @track buyerPOADocList = [];
    isBuyerPOAHandler(event){
        this.buyerPOADocList = [];
        this.isBuyerPOA = event.target.checked;
        if(this.isBuyerPOA){
            let temp ={};
            temp['docName'] = 'Customer POA';
            temp['required'] = true;
            this.buyerPOADocList.push(temp);
        }else{
            if(this.documentmap.has('Customer POA')){
                this.documentIdsToBeRemove.push(this.documentmap.get('Customer POA'));
                this.documentmap.delete('Customer POA');
            }
            console.log('this.documentmap after removing Customer POA==> ' , this.documentmap);
            console.log('this.documentIdsToBeRemove ==>' , JSON.stringify(this.documentIdsToBeRemove));
        }
    }
    handleCRFFormClick(){
        // Create a link element
        const link = document.createElement('a');
        link.href = staticResourceURL;
        link.target = '_blank';
        link.download = 'CRF_Form.pdf'; // Set the desired file name

        // Append the link to the body (necessary for Firefox)
        document.body.appendChild(link);

        // Programmatically click the link to trigger the download
        link.click();

        // Remove the link from the document
        document.body.removeChild(link);
    }
    /* handleClick(event){
        console.log('selected unit id ==> ' , event.currentTarget.dataset.id , ' name ==> ' , event.currentTarget.dataset.name);
    } */
    handleClick(event) {
        console.log('selected unit id ==> ' , event.currentTarget.dataset.id , ' name ==> ' , event.currentTarget.dataset.name);
        let downloadedFileName = event.currentTarget.dataset.name +'_'+ 'SOA.pdf';
        generateSOA({
            customerUnitId: event.currentTarget.dataset.id
        }).then(content => {
                console.log('Inside then SOA Content!');
                this.downloadSOA(content, downloadedFileName);
                console.log('Successfully downloaded SOA!');
            })
            .catch(error => {
                console.log('Inside Catch Block handleGenerateSOA ');
                console.error('Error:--> ', JSON.stringify(error));
            });
    }

    downloadSOA(content, fileName) {
        console.log('In crm_cu_details--> '+content);
        var binaryString = window.atob(content);
        var bytes = new Uint8Array(binaryString.length);
        for (var i = 0; i < binaryString.length; i++) {
            bytes[i] = binaryString.charCodeAt(i);
        }
        var blob = new Blob([bytes], {type: 'application/pdf'});
        var link = document.createElement('a');
        link.href = window.URL.createObjectURL(blob);
        link.download = fileName; //'SOA.pdf';
        link.click();
    }
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title,message,variant,mode : 'dismissible'})
        );
    }
}