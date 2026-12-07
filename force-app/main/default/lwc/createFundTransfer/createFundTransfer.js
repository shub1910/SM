import { LightningElement, api, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { createRecord } from 'lightning/uiRecordApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import CASE_OBJECT from '@salesforce/schema/Case';
import getReceiptDetails from '@salesforce/apex/CreateFundTransferController.getReceiptDetails';
import checkHeadOfSales from '@salesforce/apex/CreateFundTransferController.checkHeadOfSales';
import getInitValues from '@salesforce/apex/CreateFundTransferController.getInitValues';
import getOtherCharges from '@salesforce/apex/CreateFundTransferController.getOtherCharges';
import submitFT from '@salesforce/apex/CreateFundTransferController.submitFT';
import saveCaseNDocument from '@salesforce/apex/LWCUtilController.saveCaseNDocument';
import staticResourceURL from '@salesforce/resourceUrl/DG_CRF_Form_ENG';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import getCustomerUnit from '@salesforce/apex/CreateFundTransferController.getCustomerUnit';
import LightningConfirm from 'lightning/confirm';
import terminationRestrictionMsg from '@salesforce/label/c.Financial_Transaction_Restriction_Msg';
export default class CreateFundTransfer extends NavigationMixin(LightningElement) {
    @api fundtransferDoc = []
    allRequiredUploaded = false
    @api accountId; // Input from the parent component
    @track isLoading = false; // Track loading state
    @track rows = []; // Array to hold table rows
    @track errorMessage = ''; // To hold error messages
    @track unitOptions = []; // Options for the unit dropdown
    @track targetUnitOptions = [];
    @track targetUnitOptionsList =[];
    @track unitToUnappliedAmt = {}; // To store the unit to unapplied amount mapping
    @track totalUnappliedAmount = 0; // Total of unapplied amounts
    @track transferType ; // Hold the selected transfer type
    @track targetUnit;
    @track  receiptAmount
    @track otherChargesUnit;
    @track isDifferentUnits
    @track  sourceUnit
    @track checkamount = false
    @track checkUappliedamount = false
    @track  ReceiptToUnappliedAmt ={}
    onsubmitCaseStatus = 'Pending for HOD Sales Approval';
    @track isSalesHODPresent = true;
    showError = false;
    disableSave = false;
    comment;
    transferTypeOptions = [
        { label: 'Transfer against unit', value: 'Transfer against unit' },
       // { label: 'Transfer against Service change', value: 'Transfer against Service change' }
    ];
    @track otherChargeRows = []; // Store rows for other charges
    @track otherChargesOptions = []; // Options for other charges combobox

    @track caseObjectInfo;
    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    caseObjectInfo;
    getCaseRecordTypeId(recordTypeName) {
        // Returns a map of record type Ids
        const rtis = this.caseObjectInfo.data.recordTypeInfos;
        return Object.keys(rtis).find((rti) => rtis[rti].name === recordTypeName);
    }
    @track unitStatusTransferType = 'Active to Active';
    unitStatusTransferTypeOptions = [
        { label: 'Active to Active', value: 'Active to Active' },
        // { label: 'In-Active to In-Active', value: 'In-Active to In-Active' }//Commented for Time beign by Arundhati on 27-Nov-2024
    ];
    activestatus = 'Yes';
    handleUnitStatusTransferTypeChange(event) {
        this.unitStatusTransferType = event.detail.value;

        if (this.unitStatusTransferType == 'Active to Active') {
            this.activestatus = 'Yes';
        } else if (this.unitStatusTransferType == 'In-Active to In-Active') {
            this.activestatus = 'No';
        }

        this.getInitValuesJs();
    }

    connectedCallback(){
        if (this.unitStatusTransferType == 'Active to Active') {
            this.activestatus = 'Yes';
        }
      
        this.getInitValuesJs();
    }
    @track relationType 
    relationTypeOption = [
       
        {label: 'First Degree Relative', value :'First Degree Relative'},
        {label: 'others', value :'others'}
    ]
    handleRelationtypeChange(event){
        this.relationType =event.target.value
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
    generateUnitOptions(){
        const alreadyusedIds = [];
        this.rows.forEach(itr => {
            if(!alreadyusedIds.includes(itr.unitId))    alreadyusedIds.push(itr.unitId);
        });

        let filteredUnitOptions = this.unitOptions.filter(option => !alreadyusedIds.includes(option.value));
        
        return filteredUnitOptions;
    }
  //  targetUnitOption
    getTargetUnitOptions() {
        this.targetUnitOptions=this.targetUnitOptionsList
        console.log('this.unitOptions =====>',this.unitOptions)
        console.log('this.targetUnitOptions =====>',this.targetUnitOptions)
        this.targetUnitOptions = this.targetUnitOptions.filter(
            (option) => option.value !== this.sourceUnit
        );
        console.log('targetUnitsList===>', this.targetUnitOptions)
     
    }
    get isTransferAgainstUnit() {
        return this.transferType === 'Transfer against unit';
    }
    handleTransferTypeChange(event) {
        this.transferType = event.detail.value;
        this.targetUnit =''
          this.otherChargesUnit=''
        if (this.isTransferAgainstUnit) {
            this.serviceChangeRows = [{ id: 1, unitId: '', amountToAllocate: 0 }];
            this.otherChargeRows = []; // Clear the other charge rows if action 2 is selected
           
        } else if (this.isTransferAgainstServiceChange) {// Initialize the table for action 1
            this.otherChargeRows = [{ id: 1, unitId: '', otherChargeId: '', amountIncVAT: 0, amountToAllocate: 0 }];
            this.serviceChangeRows = []; // Clear the service change rows if action 1 is selected
           
        }
    }
    async fetchOtherCharges(unitId) {
        try {
            let result = await getOtherCharges({unitId: unitId});
            return result;
        } catch (error) {
            this.errorMessage = error.body.message;
            
        }
    }
    @track unitIdToOtherChargesMap = {};
    async handleOtherUnitChange(event) {
        const rowId = event.target.dataset.id;
        const selectedUnitId = event.detail.value;
        this.otherChargesUnit = event.detail.value
        if(this.otherChargesUnit == this.sourceUnit){
            this.showToast('Error', 'You cannot transfer Fund against Same Unit', 'error');
            console.log('I am Selected Twice')
        }
        console.log()
        let result = await this.fetchOtherCharges(selectedUnitId); // Call method to fetch other charges
        let chargeRow = this.otherChargeRows.find(row => row.id == rowId);
        chargeRow.otherChargesOptions = Object.keys(result).map(key => ({
            label: result[key].label,
            value: key
        }));
        chargeRow.unitId = selectedUnitId;

        let othercharges = [];
        for (const property in result) {
            console.log(`${property}: ${result[property]}`);
            othercharges.push(result[property]);
        }

        if(this.unitIdToOtherChargesMap[selectedUnitId]){
        }else{
            this.unitIdToOtherChargesMap[selectedUnitId] = [];
        }
        this.unitIdToOtherChargesMap[selectedUnitId].push(...othercharges);
        
        // Call Apex method to get other charges based on selected unitId
        // Implement your logic here...
    }
    otherChargesId
    handleOtherChargeChange(event) {
        const rowId = event.target.dataset.id;
        const selectedChargeId = event.detail.value;
        this.otherChargesId = event.detail.value;
        const chargeRow = this.otherChargeRows.find(row => row.id == rowId);
        chargeRow.otherChargeId = selectedChargeId;
        this.unitIdToOtherChargesMap[chargeRow.unitId].forEach(itr => {
            if(itr.id == selectedChargeId){
                chargeRow.amountIncVAT = itr.amountIncVAT;
            }
        });
        // Fetch the selected charge details and update the row accordingly
        // Implement your logic here...
    }

    handleAmountChange(event) {
        const rowId = event.target.dataset.id;
        const amountToAllocate = event.detail.value;
        if(event.detail.value <= 0){
            this.checkamount = false
          }else{
            this.checkamount = true
          }
        const chargeRow = this.otherChargeRows.find(row => row.id == rowId);
        chargeRow.amountToAllocate = amountToAllocate;

        // Update the amount to allocate in the corresponding row
        // Implement your logic here...
    }

    addOtherChargeRow() {
        const newRowId = this.otherChargeRows.length + 1;
        this.otherChargeRows = [...this.otherChargeRows, { id: newRowId, unitId: '', otherChargeId: '', amountIncVAT: 0, amountToAllocate: 0 }];
    }

    handleDeleteOtherChargeRow(event) {
        const rowId = event.target.dataset.id;
        this.otherChargeRows = this.otherChargeRows.filter(row => row.id !== parseInt(rowId));
    }

    get totalOtherChargeAmount() {
        return this.otherChargeRows.reduce((total, row) => total + parseFloat(row.amountIncVAT || 0), 0);
    }

    get formattedtotalOtherChargesAmount() {
       const totalOtherChargesAmount = this.totalOtherChargeAmount;
       if (totalOtherChargesAmount !== undefined && totalOtherChargesAmount !== null) {
            return new Intl.NumberFormat('en-US', { style: 'currency', currency: 'AED' }).format(totalOtherChargesAmount);
        }
        return ''; // Return empty string if undefined or null
    }
    get totalOtherAllocatedAmount(){
        return this.otherChargeRows.reduce((total, row) => total + parseFloat(row.amountToAllocate || 0), 0);
    }

    get formattedtotalOtherAllocatedChargesAmount() {
      
        const totalOtherAllocatedChargesAmount = this.totalOtherAllocatedAmount;
        if(this.totalOtherAllocatedAmount > this.totalUnappliedAmount){
                    this.showToast('Error','Allocated Amount to be less than Unapplied Amount.','error');
                }
        if (totalOtherAllocatedChargesAmount !== undefined && totalOtherAllocatedChargesAmount !== null) {
            return new Intl.NumberFormat('en-US', { style: 'currency', currency: 'AED' }).format(totalOtherAllocatedChargesAmount);
        }
        return ''; // Return empty string if undefined or null
    }
   
    getInitValuesJs(){
        this.showSpinner();
        getInitValues({ accountId: this.accountId, activestatus: this.activestatus })
            .then(result => {
                this.hideSpinner();
                this.processResult(result);
                this.initializeTable();
                this.documentList = [...this.originaldocumentList];
            })
            .catch(error => {
                this.hideSpinner();
                this.showToast('Error', error.body.message, 'error');
            });
    }

    processResult(result) {
        if (result.success) {
           
            this.unitOptions = Object.keys(result.unitIdToName).map(key => ({
                value: key,
                label: result.unitIdToName[key],
            }));
            if( this.unitOptions == null || this.unitOptions == 0){
                console.log('I am Called')
               // this.showToast('Error', 'Account Doesnot have Customer Units to Fund Transfer or have only one Customer Unit', 'error');
             
                const evt = new ShowToastEvent({
                    title: 'Error',
                    message: 'Account Doesnot have Customer Units to Fund Transfer or have only one Customer Unit',
                    variant: 'error',
                    mode : 'sticky'
                });
                this.dispatchEvent(evt);
            }
            console.log('this.unitOptionssize====>', JSON.stringify(this.unitOptions))
            this.targetUnitOptionsList = Object.keys(result.TargetunitIdToName).map(key => ({
                value: key,
                label: result.TargetunitIdToName[key],
            }));
            
            // Store the unit to unapplied amount mapping
            this.unitToUnappliedAmt = result.unitToUnappliedAmt;
             this.errorMessage = ''; // Clear any previous error messages
        } else {
            this.errorMessage = result.errorMessage; // Set error message if available
            this.showToast('Error', this.errorMessage, 'error');
        }
    }
    // processResultforReceipt(result) {
    //     if (result.success) {
    //         // Prepare unit options for the dropdown
    //         // this.unitOptions = Object.keys(result.unitIdToName).map(key => ({
    //         //     value: key,
    //         //     label: result.unitIdToName[key],
    //         // }));
    //         // // Store the unit to unapplied amount mapping
    //         // this.unitToUnappliedAmt = result.unitToUnappliedAmt;
    //         this.ReceiptToUnappliedAmt = result.ReceiptToUnappliedAmt;
    //         this.errorMessage = ''; // Clear any previous error messages
    //     } else {
    //         this.errorMessage = result.errorMessage; // Set error message if available
    //         this.showToast('Error', this.errorMessage, 'error');
    //     }
    // }

    initializeTable() {
        // Initialize the table with one row
        console.log('Table initialized')
        // unitId: this.unitOptions.length > 0 ? this.unitOptions[0].value : '',
        this.rows = [{
            id: 'row1',
            unitId: '',
            unitOptions: this.generateUnitOptions(),
            unappliedAmount: 0,
        }];
        this.calculateTotal();
    }

    @track serviceChangeRows = []; // Store rows for service changes
    
    addServiceChangeRow() {
        const newRowId = this.serviceChangeRows.length + 1;
        this.serviceChangeRows = [...this.serviceChangeRows, { id: newRowId, unitId: '', amountToAllocate: 0 }];
    }
    
    handleDeleteServiceChangeRow(event) {
        const rowId = event.target.dataset.id;
        this.serviceChangeRows = this.serviceChangeRows.filter(row => row.id !== parseInt(rowId));
    }
    
    handleServiceChangeUnitChange(event) {
        const rowId = event.target.dataset.id;
        const selectedUnitId = event.detail.value;
        this.targetUnit=event.detail.value;
        if(this.targetUnit == this.sourceUnit){
            this.showToast('Error', 'You cannot transfer Fund against the Same Unit', 'error');
            console.log('I am Selected Twice')
        }
        const serviceChangeRow = this.serviceChangeRows.find(row => row.id == rowId);
        console.log(serviceChangeRow)
        serviceChangeRow.unitId = selectedUnitId;
        // Handle unit change logic if needed
    }
    @track caseUnitAmount = 0;
    handleServiceChangeAmountChange(event) {
        this.caseUnitAmount = event.detail.value;;
        const rowId = event.target.dataset.id;
        const amountToAllocate = event.detail.value;
        if(event.detail.value <= 0){
          this.checkamount = false
        }else{
            this.checkamount = true
        }
       
        // Update the amount to allocate in the corresponding row
        const rowIndex = this.serviceChangeRows.findIndex(row => row.id === parseInt(rowId));
        if (rowIndex !== -1) {
            this.serviceChangeRows[rowIndex].amountToAllocate = amountToAllocate;
        }
    }
    
    get totalServiceChangeAmount() {
        return this.serviceChangeRows.reduce((total, row) => total + parseFloat(row.amountToAllocate || 0), 0);
    }
    get formattedTotalServiceChangeAmount() {
        // Use the calculated totalServiceChangeAmount and format it
        const totalAmount = this.totalServiceChangeAmount;
        if(this.totalUnappliedAmount != 0 && this.totalServiceChangeAmount != 0 ){
            if(this.totalServiceChangeAmount > this.totalUnappliedAmount){
                this.showToast('Error','Allocated Amount to be less than Unapplied Amount.','error');
            }
        }
       
        if (totalAmount !== undefined && totalAmount !== null) {
            return new Intl.NumberFormat('en-US', { style: 'currency', currency: 'AED' }).format(totalAmount);
        }
        return ''; // Return empty string if undefined or null
    }
    get isTransferAgainstServiceChange() {
        return this.transferType === 'Transfer against Service change';
    }
    
    get isSubmitDisabled(){
        console.log('this.otherChargesUnit ',this.otherChargesUnit )
        console.log('this.targetUnit',this.targetUnit)
        console.log('this.sourceUnit',this.sourceUnit)
      /*  let relation = false
        if(this.relationType != null){
            relation = true
        }*/
        const hasValidUnits = (this.targetUnit !== null && this.targetUnit !== undefined && this.targetUnit !== '') ||
                         (this.otherChargesUnit !== null && this.otherChargesUnit !== undefined && this.otherChargesUnit !== '') ;
        this.isDifferentUnits = (this.otherChargesUnit != this.sourceUnit) &&(this.targetUnit !=  this.sourceUnit) && (hasValidUnits )
        return ! (this.checkUappliedamount && this.checkamount && this.isDifferentUnits && ((this.isTransferAgainstUnit && this.totalServiceChangeAmount > 0 && this.totalServiceChangeAmount <= this.totalUnappliedAmount) || (this.isTransferAgainstServiceChange && this.totalOtherAllocatedAmount > 0 && this.totalOtherAllocatedAmount <= this.totalUnappliedAmount)))
    }



   
    handleUnitChange(event) {
        this.receiptValueSet = []
        const rowId = event.target.dataset.id;
        const unitId = event.detail.value;
        this.sourceUnit = event.detail.value;
         getCustomerUnit({ 'customerUnitId': this.sourceUnit })
            .then((result) => {
                console.log('check result', result);
                if(result.Block_Financial_Transactions__c) {
                    this.showError = true;
                    this.errorMessage = terminationRestrictionMsg;
                    console.log(' this.errorMessage>>'+ this.errorMessage);
                    this.disableSave = true;
                }
                else {
                    this.showError = false;
                    this.errorMessage = '';
                    this.disableSave = false; 
                    checkHeadOfSales({unitId:unitId})
                    .then(result => {
                        this.isSalesHODPresent = result != null ? result : false;
                        if(result != null && result == false){
                            this.showToast('Error','Please populate the "Head Of Sales" on Booking level for the selected unit to continue','error');
                        }
                        console.log('checkHeadOfSales==> ',this.isSalesHODPresent)
                        console.log('this.sourceUnit==> ',this.sourceUnit)
                    }).catch(error => {
                        this.showToast('Error',error.body.message,'error');
                    })
                    console.log('Unit Id ==>',unitId )
                    const rowIndex = this.rows.findIndex(row => row.id === rowId);
                    console.log('RowIndex ',rowIndex)
                    if (rowIndex > -1) {
                        this.rows[rowIndex].unitId = unitId;
                        this.rows[rowIndex].unappliedAmount = this.getUnappliedAmount(unitId);
                    }
                    this.calculateTotal();
                    this.getRelatedReceipts()
                    this.getTargetUnitOptions() 
                }
            }
            ).catch((error) => {
                console.log('error from ', error);
                this.showError = true;
                this.errorMessage = error;
                this.disableSave = true;
        });
    }

    getUnappliedAmount(unitId) {
        // Return unapplied amount based on unit ID, or 0 if not found
       const checkUnappliedAmount = this.unitToUnappliedAmt[unitId] ? this.unitToUnappliedAmt[unitId] : 0;
        if (checkUnappliedAmount <= 0) {
            this.checkUappliedamount =false
            this.showToast('Error','Please Select Receipt to Transfer Funds.','error');
        }else{
            this.checkUappliedamount = true
        }
        //return this.unitToUnappliedAmt[unitId] ? this.unitToUnappliedAmt[unitId] : 0;
        return checkUnappliedAmount;
    }

    addRow() {
        // unitId: this.unitOptions.length > 0 ? this.unitOptions[0].value : '',
        const newRow = {
            id: `row${this.rows.length + 1}`,
            unitId: '',
            unitOptions: this.generateUnitOptions(),
            unappliedAmount: 0,
        };
        this.rows = [...this.rows, newRow];
        this.calculateTotal();
    }

    handleDeleteRow(event) {
        const rowId = event.target.dataset.id;
        this.rows = this.rows.filter(row => row.id !== rowId);
        this.calculateTotal();
    }

    calculateTotal() {
        this.totalUnappliedAmount = this.rows.reduce((total, row) => total + row.unappliedAmount, 0);
    }

    get formattedTotalUnappliedAmount() {
        // Use the calculated totalUnappliedAmount and format it
        if (this.totalUnappliedAmount !== undefined && this.totalUnappliedAmount !== null) {
            return new Intl.NumberFormat('en-US', { style: 'currency', currency: 'AED' }).format(this.totalUnappliedAmount);
        }
        return ''; // Return empty string if totalUnappliedAmount is null or undefined
    }

    handleCancel() {
        // Logic for cancel action, e.g., reset form or navigate away
       // this.resetForm(); // Implement this method to reset your form if required
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.accountId,
                objectApiName: 'Account',
                actionName: 'view'
            },
        });
    }

    @track isCustomerPOA = false;
    
    handleCustomerPOAChange(event){
        this.isCustomerPOA  = event.detail.checked;
        this.documentList = [...this.originaldocumentList];
        if(this.isCustomerPOA){
            this.documentList.push(this.poaDoc[0]);
        }
    }
    
    poaDoc = [{
        "docName": "Customer POA  - Document",
        "required": true
    }]
    originaldocumentList = [
        {
            "docName": "Email Copy",
            "required": false
        },{
            "docName": "CRF Copy",
            "required": true
        },{
            "docName": "Passport Copy",
            "required": false
        },{
            "docName": "Others",
            "required": false
        }
    ];
    @track documentList = [];
    finaldocuments = [];
    @track documentmap = new Map();
    @track mapSafeToSubmit = new Map();
    @track setDlt = new Set();

    validateDocuments(){
        this.finaldocuments = [];
        let hasDocument = false;
        for (let [key, value] of this.documentmap) {
            hasDocument = true;
            console.log('Key----Value----',key, JSON.stringify(value));
            console.log('Key----Value----',key, value.cvId);
            this.finaldocuments.push(value.cvId);
        }
        let missingrequireddocs = false;
        if(this.isCustomerPOA){
            this.poaDoc.forEach((rec)=>{
                if(rec.required){
                    console.log('Map doc name ',this.mapSafeToSubmit.get(rec.docName))
                    missingrequireddocs = (this.mapSafeToSubmit.get(rec.docName) == undefined && this.mapSafeToSubmit.get('_'+rec.docName) == undefined) || (this.mapSafeToSubmit.get(rec.docName) == null && this.mapSafeToSubmit.get('_'+rec.docName) == null);
                }
            });
        }
        if(!missingrequireddocs){
            this.originaldocumentList.forEach((rec)=>{
                if(rec.required){
                    console.log('Map doc name ',this.mapSafeToSubmit.get(rec.docName))
                    missingrequireddocs = (this.mapSafeToSubmit.get(rec.docName) == undefined && this.mapSafeToSubmit.get('_'+rec.docName) == undefined) || (this.mapSafeToSubmit.get(rec.docName) == null && this.mapSafeToSubmit.get('_'+rec.docName) == null);
                }
            });
        }

        return missingrequireddocs;
    }

    handleAddToMap(event){
        console.log('add to map in action', JSON.stringify(event.detail));

        this.mapSafeToSubmit.set(event.detail.docUniqueName, event.detail.cdId );
        console.log('this.mapSafeToSubmit===>',this.mapSafeToSubmit)
      
        this.documentmap.set(event.detail.cdId, event.detail  );
        console.log('process done on updation ');
    }

    @track submitLoad = false;
    handleUpdateToMap(event){
        //changes done By Arundhati On 7-Nov-2024 for Document Upload
        console.log('check update to map clean end ', JSON.stringify(event.detail));
         this.mapSafeToSubmit.set(event.detail.docUniqueName, event.detail );
       console.log('Map while update doc',this.mapSafeToSubmit)
     
        console.log('process clean ended');
         let olddata = this.documentmap.get(event.detail.cdId);
        console.log('Old Data doc===>',olddata)
        let newdata = event.detail;
        console.log('New Data====>', newdata)
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
         this.documentmap.set(event.detail.cdId, newdata );
         console.log('documentmap===>',this.documentmap)
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if(obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.fundtransferDoc = uploadDocComp.getStatus().docList;
        console.log('Fund transfer Doc',JSON.stringify(this.fundtransferDoc))
    }
    addToDeleteList(event){
        console.log('check delete event ',JSON.stringify(event.detail));
        this.setDlt.add(event.detail.Id);
        console.log('added for deltion ', JSON.stringify(this.setDlt));
        this.setDlt.forEach((id)=>{
            console.log('check Id action >> ', id);
        });
    }
    async handleSubmit() {
        // Logic for submit action, e.g., validate and save data
        //chnages added by Arundhati on 7-Nov-2024 for document upload
        
            const confirmed = await LightningConfirm.open({
                message: `Do you want to continue?`,
                label: 'Confirm on case creation',
                variant: 'warning',
                theme: 'default',
            });
        if (confirmed) {
            // this.showSpinner()
            this.submitLoad = true;
            let checkValidFields = true
            const isValid = true;
            let cvids = [];
            this.mapSafeToSubmit.forEach((rec)=>{
                if(isValid){
                    if(rec.cvId && !cvids.includes(rec.cvId))
                    
                        cvids.push(rec.cvId);
                    if(!rec.safe){
                        isValid =false;
                    }
                }
            });
            //   if(this.otherChargesId == null || this.otherChargesId == '' || this.otherChargesId == undefined){
            
            //     this.showToast('Error', 'Please Fill Other Charges.', 'error');
            //     this.hideSpinner();
            
            //   }
        
            console.log('cvIdss===>',cvids)
            let recordTypeId = this.getCaseRecordTypeId("Fund_Transfer");
            recordTypeId = !recordTypeId ? this.getCaseRecordTypeId("Fund Transfer") : recordTypeId;
            let totalAmount = 0;
            this.serviceChangeRows.forEach(itr => {
                totalAmount += parseFloat(itr.amountToAllocate);
            });
            let selectedReceipts = this.receiptList
                .filter(obj => obj.Id == this.selectedReceipt)
                .map(obj => ({
                    Id: obj.Id,
                    Name: obj.Name,
                    Applied_Amount_Number__c: obj.Applied_Amount_Number__c,
                    Customer_Unit__c: obj.Customer_Unit__c,
                    Receipt_Amount_Number__c: obj.Receipt_Amount_Number__c,
                    Receipt_Date__c: obj.Receipt_Date__c,
                    Sales_Booking__c: obj.Sales_Booking__c,
                    Unapplied_Amount__c: obj.Unapplied_Amount__c,
                    amountToTransfer: totalAmount
                }));

            let selectedReceiptsJSON = JSON.stringify(selectedReceipts);
            const recordInsertInput = {
                "apiName": "Case",
                "fields": {
                    "AccountId": this.accountId,
                    "Origin": "Salesforce",
                    "Status": this.isCustomerPOA ? 'Pending for Legal Team' : this.onsubmitCaseStatus,
                    // "Status": this.isCustomerPOA ? 'Pending for Legal Team' : 'Pending with CRM Team',
                    // "Transfer_Type__c": this.transferType,
                    // "RecordTypeId": this.getCaseRecordTypeId("Penalty_Waiver"),
                    // "Request_Type__c": this.rebateType,
                    // "Amount__c": this.rebateAmount,
                    "Comments__c": this.comment,
                    "Amount__c" : totalAmount,
                    "Fund_To_Allocate__c" : this.totalServiceChangeAmount ,
                    // "Relation_Type__c" :this.relationType,
                    "Is_Customer_POA__c": this.isCustomerPOA,
                    "New_Customer_Unit__c": this.targetUnit,
                    "Existing_Customer_Unit__c" : this.sourceUnit,
                    "Receipt__c" : this.selectedReceipt,
                    "JSON_Data__c": selectedReceiptsJSON
                }
            };
            console.log('recordInsertInput ===>',recordInsertInput);
            recordInsertInput.fields.RecordTypeId = recordTypeId;
            let missingrequireddocs = this.validateDocuments();
            if(missingrequireddocs){
                this.showToast('Error', 'Please Upload mandatory Documents.', 'error');
                this.hideSpinner();
                this.submitLoad = false;
                return;
            }
            if(this.totalServiceChangeAmount && isValid){
                if(this.totalServiceChangeAmount > this.totalUnappliedAmount){
                    this.showToast('Error','Allocated Amount to be less than Unapplied Amount.','error');
                    isValid = false;
                    this.submitLoad = false;
                    return;
                }
            }
            try {
                // this.callCustomEvent();
        
                // Attempt to create the case record
                let caseResult = await createRecord(recordInsertInput);
                console.log('caseResult: ', caseResult);
                let caseId = caseResult.id;
        
                let sourceCustomerUnit = [];
        
                if (caseId) {
                    let srcCaseUnits = [];
                    this.rows.forEach(itr => {
                        sourceCustomerUnit.push(this.sourceUnit);
                        console.log('sourceCustomerUnit==>', sourceCustomerUnit);
                        srcCaseUnits.push({
                            Case__c: caseId,
                            Customer_Unit__c: this.sourceUnit,
                            Amount__c: this.caseUnitAmount,
                            Receipt__c: this.selectedReceipt
                        });
                    });
        
                    let caseUnits = [];
        
                    if (this.isTransferAgainstServiceChange) {
                        console.log('this.otherChargeRows ==>', this.otherChargeRows);
                        this.otherChargeRows.forEach(itr => {
                            caseUnits.push({
                                Case__c: caseId,
                                Customer_Unit__c: itr.unitId,
                                Source_Customer_Unit__c: sourceCustomerUnit[itr.id - 1],
                                Additional_Charges__c: itr.otherChargeId || null,
                                Amount__c: parseFloat(itr.amountToAllocate)
                            });
                        });
                    }
        
                    if (this.isTransferAgainstUnit) {
                        this.serviceChangeRows.forEach(itr => {
                            console.log('this.serviceChangeRows==>', itr);
                            caseUnits.push({
                                Case__c: caseId,
                                Customer_Unit__c: itr.unitId,
                                Source_Customer_Unit__c: sourceCustomerUnit[itr.id - 1],
                                Amount__c: parseFloat(itr.amountToAllocate)
                            });
                        });
                    }
        
                    let ftresult = await submitFT({
                        caseId: caseId,
                        caseUnits: caseUnits,
                        srcCaseUnits: srcCaseUnits
                    });
                    console.log('submitFT result:', ftresult);
        
                    // Document upload - optional
                    // let docsaveresult = await saveCaseNDocument({ documents: this.finaldocuments, caseId: caseId });
                    // console.log('docsaveresult:', docsaveresult);

                    //changes added by Arundhati on 7-Nov-2024 for Document upload
                    if (cvids && cvids.length) {
                        await associateCaseNContentVersions({ caseId: caseId, documents: cvids })
                            .then(result => {
                                console.log('associateCaseNContentVersions result: ', result);
                                this.showToast('Success', 'Fund Transfer created successfully.', 'success');
                                this.hideSpinner();
                                this.submitLoad = false;
                                this.navigateToRecordPage(caseId, 'Case');
                                this.message = false;
                                // this.callCustomEvent();
                            })
                            .catch(error => {
                                console.error('Error associating documents: ', JSON.stringify(error));
                                this.showToast('Error', 'Document association failed.', 'error');
                                this.hideSpinner();
                                this.submitLoad = false;
                            });
                    } else {
                        this.showToast('Success', 'Fund Transfer created successfully.', 'success');
                        this.hideSpinner();
                        this.submitLoad = false;
                        this.navigateToRecordPage(caseId, 'Case');
                        this.message = false;
                        // this.callCustomEvent();
                    }
        
                } else {
                    this.hideSpinner();
                    this.submitLoad = false;
                    this.showToast('Error', 'Case creation failed: No case ID returned.', 'error');
                }
        
            } catch (error) {
                this.hideSpinner();
                this.submitLoad = false;
                console.error('Error ==> ', JSON.stringify(error));
        
                let message = 'An unexpected error occurred.';
                if (error && error.body && Array.isArray(error.body.output?.errors) && error.body.output.errors.length) {
                    message = error.body.output.errors.map(e => e.message).join(', ');
                } else if (error && error.body && error.body.message) {
                    message = error.body.message;
                }
        
                this.showToast('Error', message, 'error');
            }
        }
        else {
            this.hideSpinner();
            this.submitLoad = false;
        }
    }
    




    showSpinner() {
        this.isLoading = true; // Set loading state to true
    }

    hideSpinner() {
        this.isLoading = false; // Set loading state to false
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(evt);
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
message = true
    callCustomEvent(){
        const evet = new CustomEvent('showspinner',{
            detail :{isLoading : this.message}
        })

        this.dispatchEvent(evet);
    }
    @track receiptValueSet = [{
        label: '--None--',
        value: ''
    }];
    @track receiptList = [];
    @track wrapperData = [];
    getRelatedReceipts() {
        this.loading = true;
        let receiptSet = [{
            label: '--None--',
            value: ''
        }];

        getReceiptDetails({ unitId: this.sourceUnit })
            .then((result) => {
                console.log('receiptDetails:', JSON.stringify(result));

                if (result.isSuccess === true && result.receiptDetails) {
                    this.receiptList = [];
                    this.wrapperData = [];

                    // Save wrapperData directly
                    this.wrapperData = result.receiptDetails;

                    // Extract and build receiptList
                    this.wrapperData.forEach(wrap => {
                        if (wrap.receipt) {
                            this.receiptList.push(wrap.receipt);

                            // Populate combobox options
                            if (wrap.receipt.Customer_Unit__c === this.sourceUnit) {
                                receiptSet.push({
                                    label: wrap.receipt.Name,
                                    value: wrap.receipt.Id
                                });
                            }
                        }
                    });

                    this.ReceiptToUnappliedAmt = result.ReceiptToUnappliedAmt || {};
                    this.receiptValueSet = receiptSet;
                    this.loading = false;
                } else {
                    this.loading = false;
                    this.showReceiptField = false;
                    this.showNoReceipt = true;
                }
            })
            .catch(error => {
                this.loading = false;
                console.error('receipt error occurred', JSON.stringify(error));
            });
    }


    @track selectedReceipt
    handleReceiptChange(event) {
        const rowId = event.target.dataset.id;
        const selectedReceiptId = event.target.value;
        this.selectedReceipt = selectedReceiptId;

        const rowIndex = this.rows.findIndex(row => row.id === rowId);
        if (rowIndex === -1) return;

        const selectedReceipt = this.receiptList.find(r => r.Id === selectedReceiptId);
        if (!selectedReceipt) return;

        const wrapper = this.wrapperData.find(w => w.receiptId === selectedReceiptId);
        const rawUnapplied = parseFloat(selectedReceipt.Unapplied_Amount__c || 0);
        const caseUnitAmount = parseFloat(wrapper?.totalCaseUnitAmount || 0);
        let adjustedUnapplied = rawUnapplied;
        let message = '';
        let messageType = '';

        // Message handling
        if (caseUnitAmount >= rawUnapplied) {
            adjustedUnapplied = 0;
            message = 'You cannot request Fund Transfer for this receipt as it has open fund transfer requests.';
            messageType = 'error';
            this.checkUappliedamount = false;
        } else if (caseUnitAmount > 0) {
            adjustedUnapplied = rawUnapplied - caseUnitAmount;
            message = `This receipt has open fund transfer cases. You can only request up to ${adjustedUnapplied}.`;
            messageType = 'info';
            this.checkUappliedamount = true;
        } else {
            this.checkUappliedamount = true;
        }

        this.rows[rowIndex].selectedReceipt = selectedReceiptId;
        this.rows[rowIndex].unappliedAmount = adjustedUnapplied;
        this.rows[rowIndex].message = message;
        this.rows[rowIndex].messageType = messageType;
        this.rows[rowIndex].messageClass = messageType === 'error' ? 'slds-text-color_error' : 'slds-text-color_weak';
        this.calculateTotal();
    }
    getUnappliedAmountForReceipt(receipt) {
        // Return unapplied amount based on unit ID, or 0 if not found
       const checkUnappliedAmount = this.ReceiptToUnappliedAmt[receipt] ? this.ReceiptToUnappliedAmt[receipt] : 0;
       console.log('checkUnappliedAmount ',checkUnappliedAmount)
        if (checkUnappliedAmount <= 0) {
            this.checkUappliedamount =false
            this.showToast('Error','The selected unit has no unapplied amount. Please select another unit.','error');
        }else{
            this.checkUappliedamount = true
        }
        //return this.unitToUnappliedAmt[unitId] ? this.unitToUnappliedAmt[unitId] : 0;
        return checkUnappliedAmount;
    }

    //mo change for adding comment
    handleCommentChange(event){
        this.comment = event.detail.value;
        console.log(this.comment);
    }
}