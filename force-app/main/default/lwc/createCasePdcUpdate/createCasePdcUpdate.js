import { LightningElement, api, track, wire } from 'lwc';
import getSalesBookings from '@salesforce/apex/CreateCaseJsonController.getSalesBookings';
import getPDCRecords from '@salesforce/apex/CreateCaseJsonController.getPDCRecords';
import createSR from '@salesforce/apex/CreateCaseJsonController.createSR';
import searchPDCs from '@salesforce/apex/CreateCaseJsonController.searchPDCs';
import validateSR_Exists from '@salesforce/apex/CreateCaseJsonController.validateSR_Exists';
import fetchCRMDocumentDetails from '@salesforce/apex/CreateCaseJsonController.fetchCRMDocumentDetails';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import { NavigationMixin } from 'lightning/navigation';

export default class CreateCaseJson extends NavigationMixin(LightningElement) {
    @api accountId;
    @track salesBookingOptions = [];
    @track selectedSalesBooking;
    @track pdcRecords = [];
    @track SRCount = [];
    @track errormsg = '';
    @track buttonflag = true;
    @track isAllSelected = false;
    @track initialPdcRecords = [];

    //Document 
    @track doclistCOCD = [];
    @track mapSafeToSubmit = new Map();

    statusOptions = [
        { label: '--Select--', value: '' },
        //{ label: 'Return', value: 'Return' },
        { label: 'Withdraw', value: 'Withdrawable' },
        { label: 'Replace', value: 'Replaced' }, 
        { label: 'Hold', value: 'Hold' }
    ];

    // Fetch sales booking for account
    @wire(getSalesBookings, { accountId: '$accountId' })
    wiredBookings({ error, data }) {
        if (data) {
            this.salesBookingOptions = data.map(sb => ({
                label: sb.Name,
                value: sb.Id
            }));
        } else if (error) {
            console.error(error);
        }
    }

    handleSalesBookingChange(event) {
        this.SRCount = [];
        this.pdcRecords = [];
        this.errormsg = '';
        this.selectedSalesBooking = event.detail.value;
        this.fetchRecords();
        this.fetchDocuments();
    }
    async fetchRecords()
    {
        this.SRCount = await validateSR_Exists({ SalesBookingId: this.selectedSalesBooking });
        if(this.SRCount.length > 0)
        {
            this.errormsg = 'You can\'t create SR beacuse active SR already exist';
            return;
        }
        
        this.errormsg = '';
        this.buttonflag = false;
        
        await getPDCRecords({ salesBookingId: this.selectedSalesBooking })
            .then(result => {
                this.pdcRecords = result.map(rec => {
                    return {
                        ...rec,
                        recordUrl: '/' + rec.Id,
                        AccountId : rec.Customer_Unit__r.Account__c,
                        Account_Name : rec.Customer_Unit__r.Account__r.Name,
                        Sales_Booking__c : rec.Customer_Unit__r.Sales_Booking__c,
                        Sales_Booking_Name : rec.Customer_Unit__r.Sales_Booking__r.Name,
                        Cheque__c : rec.Cheque__c,
                        Cheque_Date__c : rec.Cheque_Date__c,
                        Cheque_Amount__c: rec.Cheque_Amount__c,    
                        Hold_till_date__c : rec.Hold_till_date__c,
                        Inventory_cheque_status__c : rec.Inventory_cheque_status__c,
                        Status: '', // UI only
                        Comment: '', // UI only
                        Cheque_replacement_copy__c: rec.Cheque_replacement_copy__c || '',
                        Cheque_replacement_copyName: rec.Cheque_replacement_copy__r ? rec.Cheque_replacement_copy__r.Name : '',
                        showDropdown: false,
                        isSelected:false,
                        holdDisabled:true,
                        chequeReplaceDisabled:true,
                        searchResults: []
                    };
                });
                
            })
            .catch(error => console.error(error));

            if(!this.pdcRecords || this.pdcRecords.length <= 0){
                this.errormsg = 'PDC(s) not found for selected Sales Booking';
                this.buttonflag = true;
                return;
            }
            else {
                this.initialPdcRecords = JSON.parse(JSON.stringify(this.pdcRecords));
                console.log('this.initialPdcRecords>>>>>>'+this.initialPdcRecords);
            }
    }

    fetchDocuments(){
        fetchCRMDocumentDetails()
        .then(result => {
            this.doclistCOCD = result;
            console.log('*****this.doclistCOCD: ', this.doclistCOCD);
        })
    }

    handleInputChange(event) {
        const recId = event.target.dataset.id;
        const field = event.target.type === 'date' ? 'Hold_till_date__c' :
                    event.target.type === 'text' ? 'Comment' :
                    event.target.type === 'search' ? 'Cheque_replacement_copy__c' : 'Status';
        console.log(event.target.value);
        console.log(field);
        this.pdcRecords = this.pdcRecords.map(r => {
            console.log('r>>'+JSON.stringify(r));
            console.log('this.initialPdcRecords>>'+JSON.stringify(this.initialPdcRecords));
            if (r.Id === recId) {
                //let updatedRecord = { ...r, [field]: event.detail.value };
                let updatedRecord = { ...r };
                if (field === 'Status') {
                    // Find the initial/original record
                    const original = this.initialPdcRecords.find(init => init.Id === recId);
                    console.log('original>>'+JSON.stringify(original));
                    if (original) {
                        // Reset to original values first
                        updatedRecord = { ...original };
                        updatedRecord.isSelected = r.isSelected;
                        updatedRecord.Comment = r.Comment;
                    }
                    else {
                        console.log('record not found>>');
                    }
                    console.log('updatedRecord>>'+JSON.stringify(updatedRecord));
                    // Update only the Status field
                    updatedRecord[field] = event.detail.value;
                    updatedRecord.holdDisabled = event.detail.value !== 'Hold';
                    updatedRecord.chequeReplaceDisabled = event.detail.value !== 'Replaced';
                    console.log('updatedRecord>>'+JSON.stringify(updatedRecord));
                }
                else {
                    updatedRecord[field] = event.detail.value;
                }         
                return updatedRecord;
            }
            return r;
        });
    }

    sendJson() {
        this.buttonflag = false;
        const StatusUpdated = false;
        const missingDocs = this.doclistCOCD.filter(
            (doc) => doc.required && !doc.uploaded
        );
        let cvids = [];
        let isValid = true;

        this.mapSafeToSubmit.forEach((rec) => {
            if (isValid) {
                if (rec.cvId && !cvids.includes(rec.cvId)) cvids.push(rec.cvId);
                if (!rec.safe) {
                    isValid = false;
                }
            }
        });

        const todayISOString = new Date().toISOString().slice(0, 10);
        const selectedRecords = this.pdcRecords.filter(row => row.isSelected);
        console.log('selectedRecords>>'+JSON.stringify(selectedRecords));
        if (selectedRecords.length === 0) {
            // Optional: show an error or toast
            this.errormsg = 'Please select at least one PDC record.';
            return;
        }

        let updatedRows = selectedRecords.filter(r => r.Status || r.Comment || r.Hold_till_date__c || r.Cheque_replacement_copy__c);
        console.log('updatedRows>>'+JSON.stringify(updatedRows));
        // --- Validations ---
        if (updatedRows.length === 0) {
            this.errormsg = 'Error : There are no modified PDC data found';
            return;
        }
        
        for (let row of updatedRows) {
            console.log(JSON.stringify(row));
            if(row.Status){
                this.StatusUpdated = true;
            }
            if (row.Inventory_cheque_status__c === row.Status) {
                this.errormsg = row.Name + ' : Status (requsted) can\'t be same as Inventory Cheque Status';
                return;
            }
            if (row.Status === 'Hold' && (!row.Hold_till_date__c || row.Hold_till_date__c < todayISOString)) {
                this.errormsg = row.Name + ': Hold till Date (future) value is required when status is Hold';
                return;
            }
            if (row.Status === 'Replaced' && !row.Cheque_replacement_copy__c) {
                this.errormsg = row.Name + ': Cheque replacement copy value is required when status is Replace ';
                return;
            }
             if (row.Status === 'Replaced' && row.Cheque_replacement_copy__c && row.Cheque_replacement_copy__c == row.Id) {
                this.errormsg = row.Name + ': Cheque replacement copy value cannot be same as original PDC ';
                return;
            }
        }

        if(!this.StatusUpdated){
            this.errormsg = 'Error : At least 1 row must have Status value';
            return;
        }
        if (missingDocs.length > 0) {
            this.errormsg = 'Error : Please upload all required document(s)';
            return;
        }

        this.buttonflag = true;
        //const pdcRecordsJson = this.pdcRecords.map(rec => ({
        const pdcRecordsJson = this.pdcRecords
        .filter(rec => rec.Status) 
        .map(rec => ({
                Id: rec.Id,
                Name: rec.Name,
                AccountId : rec.AccountId,
                Account_Name : rec.AccountName,
                Sales_Booking__c : rec.Sales_Booking__c, 
                Sales_Booking_Name : rec.Sales_Booking_Name,
                Cheque__c: rec.Cheque__c,
                Cheque_Date__c : rec.Cheque_Date__c,
                Inventory_cheque_status__c: rec.Inventory_cheque_status__c,
                Status : rec.Status,
                Hold_till_date : rec.Hold_till_date__c,
                Cheque_replacement_copy: rec.Cheque_replacement_copy__c || '',
                Cheque_replacement_copyName: rec.Cheque_replacement_copyName,
                Comments : rec.Comment,
                Cheque_Amount__c: rec.Cheque_Amount__c
            }));

        let jsonString = JSON.stringify(pdcRecordsJson);
        console.log('jsonString>>'+jsonString);
        createSR({ jsonStr: jsonString, accId: this.accountId, SalesBookingId : this.selectedSalesBooking  })
            .then((result) => {
                 this.buttonflag = true;
                //pass case id
                if (cvids && cvids.length) {
                    associateCaseNContentVersions({ caseId: result, documents: cvids })
                    .then((res) => {
                        console.log('associateCaseNContentVersions result ==>', res);
                    })
                    .catch((err) => {
                        console.log('associateCaseNContentVersions error ==>', err);
                    });
                }
                this.navigateToCase(result);
                this.buttonflag = false;
            })
            .catch(error => console.error(error));
    }

    handlePdcSearch(event) {
    const recId = event.target.dataset.id;
    const searchKey = event.target.value;

     if (!searchKey || searchKey.length < 2) {
        this.updateRow(recId, { 
            showDropdown: false,
            searchResults: [],
            Cheque_replacement_copy__c: '',    
            Cheque_replacement_copyName: ''     
        });
        return;
    }

    if (!searchKey || searchKey.length < 2) {
        this.updateRow(recId, { showDropdown: false });
        return;
    }

    searchPDCs({ salesBookingId: this.selectedSalesBooking, searchTerm: searchKey })
        .then(results => {
                this.updateRow(recId, {
                    showDropdown: true,
                    searchResults: results,
                    Cheque_replacement_copyName: searchKey
                });
            })
            .catch(error => console.error(error));
    }

    handlePdcSelect(event) {
        const recId = event.currentTarget.dataset.id;
        const selectedId = event.currentTarget.dataset.value;
        const selectedName = event.currentTarget.dataset.label;

        this.updateRow(recId, {
            Cheque_replacement_copy__c: selectedId,
            Cheque_replacement_copyName: selectedName,
            showDropdown: false
        });
    }

    updateRow(rowId, changes) {
        this.pdcRecords = this.pdcRecords.map(r => {
            if (r.Id === rowId) {
                return { ...r, ...changes };
            }
            return r;
        });
    }

    navigateToCase(caseId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: caseId,
                objectApiName: 'Case',
                actionName: 'view'
            },
        });
    }

    //Documents
    @track allRequiredUploaded = false;
    handleUpdateToMap(event) {
        let olddata = this.mapSafeToSubmit.get(event.detail.cdId);
        let newdata = event.detail;
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.mapSafeToSubmit.set(event.detail.cdId, newdata);
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if (obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.doclistCOCD = uploadDocComp.getStatus().docList;
        console.log("doclistCOCD ==>", JSON.stringify(this.doclistCOCD));
    }
    handleAddToMap(event) {
        let cdId = event.detail.cdId;
        console.log('****cdId : ', cdId);
        let datanew = JSON.parse(JSON.stringify(event.detail));
        console.log("datanew ==>", JSON.stringify(datanew));
        this.mapSafeToSubmit.set(cdId, datanew);
        console.log("mapSafeToSubmit ==>", this.mapSafeToSubmit);
    }
    spinnerHandler(event) {
        this.isLoading = event.detail.isLoading;
    }

    isHoldDisabled(status) {
        console.log('status>>>'+status);
        console.log('status>>>'+status !== 'Hold');
        return status !== 'Hold';
    }

    isChequeDisabled(status) {
        return status !== 'Replace';
    }

    // Handle checkbox toggle
    handleCheckboxChange(event) {
        const recordId = event.target.dataset.id;
        const isChecked = event.target.checked;

        this.pdcRecords = this.pdcRecords.map(row => {
            if (row.Id === recordId) {
                return { ...row, isSelected: isChecked };
            }
            return row;
        });
    }

    handleSelectAll(event) {
        const isChecked = event.target.checked;
        this.isAllSelected = isChecked;
        this.pdcRecords = this.pdcRecords.map(r => {
            r.isSelected = isChecked;
            return r;
        });

    }
}