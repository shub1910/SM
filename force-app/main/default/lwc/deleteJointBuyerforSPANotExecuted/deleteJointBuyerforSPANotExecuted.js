import { api, track, LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { createRecord } from 'lightning/uiRecordApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import CASE_OBJECT from '@salesforce/schema/Case';
import isSalesAdmin from '@salesforce/apex/DeleteJointBuyerforSPANotExecutedContro.isSalesAdmin';
import getSalesBookingSPAStatus from '@salesforce/apex/DeleteJointBuyerforSPANotExecutedContro.getSalesBookingSPAStatus';

import getJointBuyerForUnit from '@salesforce/apex/DeleteJointBuyerforSPANotExecutedContro.getJointBuyerForUnit';
import insertJointBuyer from '@salesforce/apex/DeleteJointBuyerforSPANotExecutedContro.insertJointBuyer';
import saveCaseNDocument from '@salesforce/apex/DeleteJointBuyerforSPANotExecutedContro.saveCaseNDocument';
import staticResourceURL from '@salesforce/resourceUrl/DG_CRF_Form_ENG';
import associateCaseNContentVersions from '@salesforce/apex/DeleteJointBuyerforSPANotExecutedContro.associateCaseNContentVersions';
import getOQOODDetails from '@salesforce/apex/DeleteJointBuyerforSPANotExecutedContro.getOQOODDetails';
export default class DeleteJointBuyerforSPANotExecuted extends NavigationMixin(LightningElement) {
    @api cuDetails = { 'Project__r': {}, 'Sales_Booking__r': {}, 'Inventory__r': {}, 'Building__r': {}, 'Payment_Plan__c': {} };;
    @api canProceed;
    @api accountId;
    @api unitId;
    unitPresent = false
    @track isAdmin = false;
    @api recordId;
    @track isCustomerPoaCheck = false
    @track oldUnitId;
    @api listOfBuyers;
    @api isCustomerPoa = false;
    @api deleteJointBuyerDoc = []
    @track mapSafeToSubmit = new Map();
    salesBookingId;
    originalBuyerOwnerShip = {};
    isDraftVisibility = false;
    @api buyersToDelete = [];
    customerUnitId
    tableHeaders = ['Name', 'Email', 'Ownership Percentage'];
    onsubmitCaseStatus = 'Submitted';
    @track totalOwnership = 0;
    @track loading = false;
    @track missingDocs = []
    toDeleteBuyerIds = [];
    @track documentmap = new Map();
    finaldocuments = [];
    docList = [];
    parentForDoc = 'Case';
    @track isOqoodCopy = false
    @track isBuyerChecked = true
    @track caseObjectInfo;
    salesBookingId=''
    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseObjectInfo;
    get isCustomerPoa() {
        return this.isCustomerPoaCheck;
    }
     @wire(isSalesAdmin)
        wiredIsSalesAdmin({ error, data }) {
            if (data !== undefined) {
                this.isAdmin = data;
                console.log('User is Sales Admin:', this.isAdmin);
            } else if (error) {
                console.error('Error fetching profile:', error);
            }
        }

    set isCustomerPoa(value) {
        if (value !== this.isCustomerPoaCheck) {
            this.isCustomerPoaCheck = value;
            this.handlePoaChange(value); // Call method to handle the change
        }
    }

    fetchCustomerUnitData(){
        console.log(this.salesBookingId + 'salesBookingId ');
        getOQOODDetails({'salesBookingId' : this.salesBookingId}).then((data)=>{
            console.log('check buyer data ', data);
            if(data){
                console.log('Data to be entered'+data);
                this.isOqoodCopy = data;
              
        }
        });

    }
    validateDocuments() {

        console.log("docList in validateDocs ==>", JSON.stringify(this.docList));
        let missingrequireddocs = false;
        let requiredDocs = [];
        requiredDocs = this.docList.filter(element => {
            return element.required;
        });
        console.log("requiredDocs ==>", JSON.stringify(requiredDocs));

        let mySet = new Set();
        if (requiredDocs.length === 0) {
            missingrequireddocs = false;
        } else {
            requiredDocs.forEach(element => {
                mySet.add(this.parentForDoc + "_" + element.docName);
            });
        }

        console.log("mySet ==>", mySet);

        for (const element of mySet) {
            console.log('element ==>', element);
            if(!this.mapSafeToSubmit.has(element)) {
                missingrequireddocs = true;
                break;
            }
        }

        if(missingrequireddocs) {
            return missingrequireddocs;
        }

 
        // this.finaldocuments = [];
        // this.missingDocs = [];
        // let hasDocument = false;
        // for (let [key, value] of this.documentmap) {
        //     hasDocument = true;
        //     console.log('Key----Value----', key, JSON.stringify(value));
        //     console.log('Key----Value----', key, value.cvId);
        //     this.finaldocuments.push(value.cvId);
        // }
        // let missingrequireddocs = false;
        // if (this.isCustomerPOA) {
        //     this.docList.forEach((rec) => {
        //         if (rec.required) {

        //             missingrequireddocs = (this.mapSafeToSubmit.get(rec.docName) == undefined && this.mapSafeToSubmit.get('Case_' + rec.docName) == undefined) || (this.mapSafeToSubmit.get(rec.docName) == null && this.mapSafeToSubmit.get('Case_' + rec.docName) == null);
        //         }
        //     });
        // }
        // if (!missingrequireddocs) {
        //     this.docList.forEach((rec) => {
        //         // console.log('Required doc',rec)
        //         if (rec.required) {
        //             console.log('Required doc', rec)
        //             console.log('I am required')
        //             console.log('doc list===>', this.docList)
        //             console.log('Map doc name ', this.mapSafeToSubmit.get(rec.docName))
        //             missingrequireddocs = (this.mapSafeToSubmit.get(rec.docName) == undefined && this.mapSafeToSubmit.get('Case_' + rec.docName) == undefined) || (this.mapSafeToSubmit.get(rec.docName) == null && this.mapSafeToSubmit.get('Case_' + rec.docName) == null);
        //             console.log('missingRequiredDocs--->', missingrequireddocs)
        //         }
        //     });

        // }
    }

    isOqoodCopyHandler(event){
       this.isOqoodCopy =  event.detail.checked;
        console.log('this.isOqoodCopy --->',this.isOqoodCopy)
        let temp = JSON.parse(JSON.stringify(this.docList));
        console.log('JSON.parse(JSON.stringify(this.docList));',JSON.parse(JSON.stringify(this.docList)))
        this.docList = [];
       
        temp.forEach((rec)=>{
          
            let temp ={};
           temp['docName'] = rec.docName;
            temp['required'] = rec.docName == 'Oqood Copy' ? this.isOqoodCopy : rec.required;
          // temp['docName'] = 'Oqood Copy';
          // temp['required'] = this.isOqoodCopy 
            console.log('check additional docs ', rec);
            this.docList.push(temp);
            console.log('Populating additinal documents');
        });
       

        
    }
    handleCustomerPOAChanged(event){
        // let propName = event.target.dataset.propName;
        console.log('is Checked'+this.isCustomerPoaCheck);
        this.isCustomerPoaCheck  = event.detail.checked;
        this.handlePoaChange(this.isCustomerPoaCheck); // Added by Kirti

    }
    handlePoaChange(isPoa) {

        console.log('POA  called ')
        var tempList = this.docList;
        this.docList = [];
        for (var i = 0; i < tempList.length; i++) {
            var tempRec = tempList[i];
            if (tempRec['docName'] == 'Customer POA') {
                tempRec['required'] = this.isCustomerPoaCheck;
            }
            this.docList.push(tempRec);
        }
        console.log('docList===>', this.docList)

    }
    getCaseRecordTypeId(recordTypeName) {
        // Returns a map of record type Ids
        const rtis = this.caseObjectInfo.data.recordTypeInfos;
        return Object.keys(rtis).find((rti) => rtis[rti].name === recordTypeName);
    }

    get totalOwnershipPercentage() {
        return this.totalOwnership / 100;
    }
    get unitId() {
        return this.oldUnitId;
    }
    set unitId(value) {
        // Only trigger fetch if the accountId has actually changed
        if (this.oldUnitId !== value) {
            this.oldUnitId = value;
            console.log('old UnitId', this.oldUnitId)
            this.getBuyersDetails();
            // this.fetchAccountData(value); // Fetch data when accountId changes
        }
    }
    getUrlParamValue(url, key) {
        return new URL(url).searchParams.get(key);
    }
    connectedCallback() {
        console.log('recordId ===> ',this.recordId)
        const param = 'salesBookingId';
        console.log('window.location.href ::::: '+ window.location.href);
        this.strRecordId = this.getUrlParamValue(window.location.href, param);
        this.salesBookingId = this.getUrlParamValue(window.location.href, 'salesBookingId');
        this.accountId = this.getUrlParamValue(window.location.href, 'accountId');
        console.log('recordId ===> ',this.strRecordId)
        console.log('recordId ===> ',this.salesBookingId)
        if (this.canProceed) {
            console.log('UNITId:=', this.unitId);
        }
        this.showSpinner();
        this.getBuyersDetails();
        console.log(this.unitId + 'UnitId');
        this.fetchCustomerUnitData();
        getSalesBookingSPAStatus({ 'salesBookingRecId': this.salesBookingId }).then((data) => {
            console.log('getSalesBookingSPAStatus====>', data);
            if(data){
                this.unitPresent = true
            }
        })
        .catch(error => {
            console.error('Error: ', error);
            this.unitPresent = false;
            this.hideSpinner();
        });
    }
    handleCustomerPOAChange(event){
        // let propName = event.target.dataset.propName;
        this.isCustomerPOA  = event.detail.checked;

    }

    handleUpdateToMap(event) {
        
        
        console.log('handleUpdateToMap ', JSON.stringify(event.detail));
        console.log("handleUpdateToMap contentDocId", event.detail.cdId);
        this.mapSafeToSubmit.set(event.detail.docUniqueName, event.detail.cdId);
        console.log('handleUpdateToMap this.mapSafeToSubmit', (this.mapSafeToSubmit))
        
        let olddata = this.documentmap.get(event.detail.cdId);
        console.log('Old Data doc===>', JSON.stringify(olddata))

        let newdata = event.detail;
        console.log('New Data====>', JSON.stringify(newdata));

        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        
        this.documentmap.set(event.detail.cdId, newdata);
        
        
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if (obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.deleteJointBuyerDoc = uploadDocComp.getStatus().docList;
        console.log('DocList ==>', JSON.stringify(this.deleteJointBuyerDoc))
    }

    handleAddToMap(event) {
        console.log('add to map in action1 ==>', (JSON.stringify(event.detail)));
        let dataset = event.detail;
        let docUniqueName = event.detail.docUniqueName;
        let contentId = event.detail.cdId;
        console.log("docUniqueName ==>", docUniqueName, ", contentId ==> ", contentId);

        this.mapSafeToSubmit.set(docUniqueName, contentId);
        const mapAsObject = Object.fromEntries(this.mapSafeToSubmit);
        console.log('mapSafeToSubmit ==>', JSON.stringify(mapAsObject));

        this.documentmap.set(contentId, dataset);
        const mapAsObject1 = Object.fromEntries(this.documentmap);
        console.log('documentmap ==>', JSON.stringify(mapAsObject1));
    }

    customSpinnerHandler(event) {
        this.loading = event.detail.isLoading;
    }
    @track setDlt = new Set();
    addToDeleteList(event) {
        console.log('check delete event ', JSON.stringify(event.detail));
        this.setDlt.add(event.detail.Id);
        console.log('added for deltion ', JSON.stringify(this.setDlt));
        this.setDlt.forEach((id) => {
            console.log('check Id action >> ', id);
        });
    }

    getBuyersDetails() {
        getJointBuyerForUnit({
            'salesBookingId':
                this.salesBookingId
        }).then((data) => {
            console.log('Buyers Details', JSON.stringify(data));
            this.docList = data.docList;
            this.docList = data.docList.map(element => {
                return {
                    ...element,
                    docId: ''
                }
            })
            console.log("docList ==>", this.docList)
            this.listOfBuyers = data.buyers;
            this.totalOwnership = 0;
            this.salesBookingId = data.salesBookingId;
            data.buyers.forEach(itr => {
                this.originalBuyerOwnerShip[itr.buyerId] = parseFloat(itr.OwnershipPercent);
                this.totalOwnership += parseFloat(itr.OwnershipPercent);
            });
            this.listOfBuyers.forEach(itr => {
               
                if (itr.isPrimary == true && itr.isUAEResident == true) {
                    console.log('BuyerName==> ', itr.Name)
                    var tempList = this.docList;
                    this.docList = [];
                    for (var i = 0; i < tempList.length; i++) {
                        var tempRec = tempList[i];
                        if (tempRec['docName'] == 'Passport') {
                            tempRec['required'] = false;
                        } else if (tempRec['docName'] == 'National ID') {
                            tempRec['required'] = true;
                        }
                        if (tempRec['docName'] == 'Oqood Copy') {
                            tempRec['required'] = this.isOqoodCopy
                        } 
                        this.docList.push(tempRec);
                    }
                    console.log('docList===>', this.docList)
                } else if (itr.isPrimary == true && itr.isUAEResident == false) {
                    var tempList = this.docList;
                    this.docList = [];
                    for (var i = 0; i < tempList.length; i++) {
                        var tempRec = tempList[i];
                        if (tempRec['docName'] == 'Passport') {
                            tempRec['required'] = true
                        } else if (tempRec['docName'] == 'National ID') {
                            tempRec['required'] = false;
                        }
                        if (tempRec['docName'] == 'Oqood Copy') {
                            tempRec['required'] = this.isOqoodCopy
                        } 
                        this.docList.push(tempRec);
                    }
                    console.log('docList===>', this.docList)

                }


            })
            this.hideSpinner();
        }).catch((error) => {
            console.log('Error ', error);
            if(this.unitPresent){
                this.showErrorMessage(error.body.message);
            }
            this.unitPresent = false;
            this.hideSpinner();
        });
    }
    handleCRFFormClick(){
        // Create a link element
        const link = document.createElement('a');
        link.href = staticResourceURL;
        link.target = '_blank';
        link.download = 'CRF_Form.pdf'; // Set the desired file name
      // link.download = 'CRF_Form.docx'; // Set the desired file name
        // Append the link to the body (necessary for Firefox)
        document.body.appendChild(link);
 
        // Programmatically click the link to trigger the download
        link.click();
 
        // Remove the link from the document
        document.body.removeChild(link);
    }
    listofBuyertocheckOwnershiPercentage = []
    handleDeleteBuyerChange(event) {
        let propBuyer = event.target.dataset.propBuyer;
        const value = event.detail.checked;
        this.isBuyerChecked = !value
        console.log('buyer to delete ', event.target.dataset.propBuyer)
        this.totalOwnership = 0;
        // this.toDeleteBuyerIds = [];
        this.listOfBuyers.forEach(itr => {
            if (itr.buyerId == propBuyer) {
                itr.isDisabled = value;
                if (value) {
                    this.toDeleteBuyerIds.push(itr.buyerId);
                    console.log('deleting Ids Included ===> ', this.toDeleteBuyerIds)
                    itr.OwnershipPercent = 0;
                    // this.listofBuyertocheckOwnershiPercentage = this.listOfBuyers
                    // .filter(buyer => !this.toDeleteBuyerIds.includes(buyer.buyerId))
                    // .map(buyer => buyer.buyerId);
                    // console.log('this.listofBuyertocheckOwnershiPercentage ==>',this.listofBuyertocheckOwnershiPercentage)
                } else {
                    itr.OwnershipPercent = this.originalBuyerOwnerShip[itr.buyerId];
                    this.toDeleteBuyerIds = this.toDeleteBuyerIds.filter(id => id !== propBuyer);
                    console.log('deleting Ids removed ===> ', this.toDeleteBuyerIds)
                }
            }

        });
        this.listOfBuyers.forEach(itr => {
            if (!this.toDeleteBuyerIds.includes(itr.buyerId)) this.totalOwnership += parseFloat(itr.OwnershipPercent);
        });

    }
    IsPercentZero
    primaryBuyerIdForDoc
    ownershipPercentChanged(event) {
        let percentageVal = event.detail.value;
        this.IsPercentZero = event.detail.value
        let buyerId = event.currentTarget.dataset.id;
        console.log('listOfBuyers before: ', JSON.stringify(this.listOfBuyers));
        this.totalOwnership = 0;
        this.listOfBuyers.forEach(buyer => {
            if (buyer.buyerId == buyerId) {
                buyer.OwnershipPercent = percentageVal;
            }
            if ( buyer.isPrimary == true) {
               console.log('Found Primary Buyer===>'+buyer.buyerId)
               this.primaryBuyerIdForDoc = buyer.buyerId

               console.log('primaryBuyerIdForDoc==>',this.primaryBuyerIdForDoc)
            }
            if (!this.toDeleteBuyerIds.includes(buyer.buyerId)) this.totalOwnership += parseFloat(buyer.OwnershipPercent);
        });
        console.log('listOfBuyers after: ', JSON.stringify(this.listOfBuyers));
        
        let recType = this.getCaseRecordTypeId("Deletion of Joint Buyer")
        console.log('recType: ', recType);
        console.log('IsPercentZero', this.IsPercentZero)
        if (this.IsPercentZero == 0) {
            console.log('Entered Zero')
        }
    }

    deleteBuyerFromUnit(event) {

    }

    updateBuyersToDelete(event) {
        console.log('buyer selected');
        try {
            this.buyersToDelete.push(event.detail.value);
            console.log('buyers to delete' + this.buyersToDelete);
        } catch (err) {
            console.log('ERROR:', err);
        }
    }

    handleCancelClick(event) {
        // redirect back to account
        this.navigateToRecordPage( this.salesBookingId, 'Sales_Booking__c');
    }

    checkOwnershiPercentforEachBuyer() {

    }

    handleSubmitClick(event) {
      //  this.showSpinner();
        const isValid = true;
        debugger
         //const isValid = true;
        let cvids = [];
        this.documentmap.forEach((rec)=>{
            if(isValid){
                if(rec.cvId && !cvids.includes(rec.cvId))
                   
                    cvids.push(rec.cvId);
                if(!rec.safe){
                    isValid =false;
                }
            }
        });
        console.log('cvIdss===>',cvids)
        const recordInsertInput = {
            "apiName": "Case",
            "fields": {
                "AccountId": this.accountId,
                //"Origin": "Salesforce",//Commented by Arundhati on 3-feb-2025
                "Status": this.isCustomerPoa ? 'Pending for POA Validation' : 'Pending for CRM Queue Approval',
                "RecordTypeId": this.getCaseRecordTypeId("Deletion of Joint Buyer"),
                "Existing_Customer_Unit__c": this.unitId,
                "Sales_Booking__c": this.salesBookingId,
                "Is_Customer_POA__c": this.isCustomerPoa,
                "Is_Oqood_uploaded__c" : this.isOqoodCopy
            }
        };

        let missingrequireddocs = this.validateDocuments();
        console.log("missingDocCheck ==>", missingrequireddocs);
        if (missingrequireddocs) {
            this.showErrorMessage('Please Upload mandatory Documents.');
            this.hideSpinner();
            return;
        }

        console.log(recordInsertInput);
        let jointBuyerInfo = [];
        console.log('this.toDeleteBuyerIds===>', this.toDeleteBuyerIds)
        console.log('originalBuyerOwnerShip: ', JSON.stringify(this.originalBuyerOwnerShip));
        let totalPercentage = 0;
        this.listOfBuyers.forEach(buyer => {
            const buyerObj = {
                "buyerId": buyer.buyerId,
                "ownershipPercent": buyer.OwnershipPercent,
                /* "isAdded":      parseFloat(buyer.OwnershipPercent) > this.originalBuyerOwnerShip[buyer.buyerId],
                "isRetained":   parseFloat(buyer.OwnershipPercent) == this.originalBuyerOwnerShip[buyer.buyerId], */
                "isRetained": true,
                "isDeleted": this.toDeleteBuyerIds.includes(buyer.buyerId)
            }
            totalPercentage += parseFloat(buyer.OwnershipPercent);
            /*Added by Arundhati on 28-Nov-2024 to make action type of joint buyer deletion*/
            if (buyerObj.isDeleted) {
                console.log(' Is deleted true')
                buyerObj.isRetained = false;
            }
            /*Added by Arundhati on 28-Nov-2024 to make action type of joint buyer deletion*/
            jointBuyerInfo.push(buyerObj);
        });

        if (totalPercentage != 100) {
            this.showErrorMessage('The Ownership Percentage should be 100');
            this.hideSpinner();
            return;
        }

        const invalidBuyers = this.listOfBuyers.filter(
            buyer =>
                !this.toDeleteBuyerIds.includes(buyer.buyerId) &&
                (buyer.OwnershipPercent == 0 || buyer.OwnershipPercent == null || buyer.OwnershipPercent === '')
        );

        if (invalidBuyers.length > 0) {
            console.error('Error: Non-selected buyers cannot have OwnershipPercent of 0!');
            // console.log('Invalid Buyers:', invalidBuyers);
            this.showErrorMessage('The Ownership Percentage cannot be 0');
            this.hideSpinner();
            return;

        }
        console.log('jointBuyerInfo: ', jointBuyerInfo);
        console.log('jointBuyerInfo: ', JSON.stringify(jointBuyerInfo));
        insertJointBuyer({ "buyerInfoStr": JSON.stringify(jointBuyerInfo) })
        .then(jbresult => {
            if (jbresult.status == 'success') {
                console.log('Sucess');
                console.log('jbresult====>',jbresult)
                console.log('payload =====>',jbresult.payload)
               
            if(cvids && cvids.length){
                    associateCaseNContentVersions({caseId: this.primaryBuyerIdForDoc, documents: cvids})
                   .then(docresult => {
                       console.log(docresult);
                   })
                   .catch(error => {
                       this.hideSpinner();
                       this.showErrorMessage(error.body.message);
                   });
                }
                this.navigateToRecordPage(this.salesBookingId, 'Sales_Booking__c');
                this.toDeleteBuyerIds = [];
                this.showSuccessMessage('Buyer updated Successfully!!')
            }

            else {
                console.log('Sucess error');
                this.showErrorMessage(jbresult.payload);
            }
        })
        .catch(error => {
            console.log('Error',error);
            this.hideSpinner();
            this.showErrorMessage(error.body.message());
        });
        // this.finaldocuments = [];
        // let hasDocument = false;
        // for (let [key, value] of this.documentmap) {
        //     hasDocument = true;
        //     console.log(key, value);
        //     this.finaldocuments.push(value);
        // }
        // if(this.isCustomerPoa && !hasDocument){
        //     this.showErrorMessage('Please Upload a Document.');
        //     this.hideSpinner();
        //     return;
        // }
      /*  createRecord(recordInsertInput)
            .then(response => {
                console.log('caseresult-->', response)
                let caseId = response.id;
                console.log("caseId ==>", caseId);
                // if(this.finaldocuments && this.finaldocuments.length){
                //saveCaseNDocument({"documents": this.finaldocuments, "caseId": caseId})
                if(cvids && cvids.length){
                     associateCaseNContentVersions({caseId: caseId, documents: cvids})
                    .then(docresult => {
                        console.log(docresult);
                    })
                    .catch(error => {
                        this.hideSpinner();
                        this.showErrorMessage(error.body.message);
                    });
                 }

                insertJointBuyer({ "buyerInfoStr": JSON.stringify(jointBuyerInfo), "caseId": caseId })
                    .then(jbresult => {
                        if (jbresult.status == 'success') {
                            this.navigateToRecordPage(caseId, 'Case');
                            this.toDeleteBuyerIds = [];
                        }

                        else {
                            this.showErrorMessage(jbresult.payload);
                        }
                    })
                    .catch(error => {
                        this.hideSpinner();
                        this.showErrorMessage(error.body.message);
                    });
                this.showSuccessMessage('Case created Successfully!!')
            })
            .catch(error => {
                console.log("error ==>", error);
                this.hideSpinner();
                this.showErrorMessage(error.body.message);
            });*/
    }
    navigateToRecordPage(recordId, objectAPIName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: objectAPIName,
                actionName: 'view'
            }
        });
    }
   //commented by Arundhati for Timebeing
    showSuccessMessage(message) {
        const event = new ShowToastEvent({
            title: 'Success',
            message: message,
            variant: 'success',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }
    showErrorMessage(message) {
        const event = new ShowToastEvent({
            title: 'Error',
            message: message,
            variant: 'error',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }

    showSpinner(event) {
        this.loading = true;
    }
    hideSpinner(event) {
        this.loading = false;
    }





}