import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import getUnitDetails from '@salesforce/apex/EarlySettlementDiscountController.getUnitDetails';
import getInstallmentDetails from '@salesforce/apex/EarlySettlementDiscountController.getInstallmentDetails';
import createEarlySettlementCase from '@salesforce/apex/EarlySettlementDiscountController.createEarlySettlementCase';
import getReceiptsByCustomerUnit from '@salesforce/apex/EarlySettlementDiscountController.getReceiptsByCustomerUnit';
import getPaymentPlansWithLineItems from '@salesforce/apex/EarlySettlementDiscountController.getPaymentPlansWithLineItems';
//import createReceipt from '@salesforce/apex/EarlySettlementDiscountController.createReceipt';
import linkReceiptsToCase from '@salesforce/apex/EarlySettlementDiscountController.linkReceiptsToCase';
import linkContentDocumentToCase from '@salesforce/apex/EarlySettlementDiscountController.linkContentDocumentToCase';


export default class EarlySettlementDiscount extends NavigationMixin(LightningElement) {
    @api accId;
    //@api customerUnit;
    //changes for reactivity
    _customerUnit;
    @api
    get customerUnit() {
        return this._customerUnit;
    }
    set customerUnit(val) {
        //const changed = this._customerUnit !== val && !!val;
        const changed = val !== this._customerUnit;
        this._customerUnit = val;
        if (changed) {
            this.handleCustomerUnitChanged();
        }
    }
    handleCustomerUnitChanged(){
        //guard for first-time or empty customer unit
        if (!this._customerUnit) {
            this.resetStateForNewCU();
            return;
        }
        this.resetStateForNewCU();
        this.isLoading = true;
        this.loadUnitDetails()
        .then(() => {
            // Only load these if unit details loaded successfully
            if (this.isEligible && this.salesBookingId) {
                return Promise.all([
                    this.loadInstallments(),
                    this.loadPaymentPlans()
                ]);
            }
            return Promise.resolve();
        })
        .catch(error => {
            console.error('Error loading data:', error);
            this.showToast('Error', 'Failed to load unit details', 'error');
        })
        .finally(() => {
            this.isLoading = false;
        });
    }
    resetStateForNewCU(){
        // Clear “header”/figures
        this.bookingDetails = {};
        this.isEligible = false;
        this.salesBookingId = null;

        this.sellingPrice = 0;
        this.totalCollection = 0;
        this.paidPercentage = 0;
        this.totalInstallmentDue = 0;
        this.balanceDue = 0;
        this.totalPenaltyAmount = 0;
        this.collectionAmount = 0;
        this.bookingNumber = '';
        this.projectName = '';
        this.unitName = '';
        this.accountName = '';
        this.jointBuyerAccount = '';

        // Clear lists and selections
        this.installments = [];
        this.paymentPlans = [];
        this.selectedInstallmentIds = [];
        this.selectedLineItemIds = [];
        this.selectedLineItemsByPlan = {};
        this.totalDueAmount = 0;
        this.totalSelectedAmount = 0;
        this.calculatedPeriod = '';

        // Discount related
        this.selectedDiscountType = 'percentage';
        this.discountPercentage = 0;
        this.discountAmount = 0;
        this.totalEligibleAmount = 0;
        this.amountToBePaid = 0;
        this.bcpesValue = false;
        this.paymentMonthValue = '';
        this.remarksValue = '';

        // Documents for this CU/case flow
        this.caseCreated = false;
        this.caseId = null;
        this.caseNumber = null;
        this.mapSafeToSubmit = new Map();
        // Keep the static documentlistForES “template”; reset uploaded flags
        this.documentlistForES = this.documentlistForES.map(d => ({...d, uploaded: false, cvId: null}));

        // Receipts (wired method will re-run due to $customerUnit)
        this.selectedReceiptIds = [];
        this.receiptOptions = [];
        this.filteredReceiptOptions = [];
        this.selectedReceiptId = null;
        this.selectedReceiptName = '';
    }

    @track calculatedPeriod = ''; //this is for period calculated 
    @api requestType;
    @api documentlistForES = [
        {
            cdId: 'doc1',                      
            docName: 'Current SOA Attachment', 
            required: true,                    
            uploaded: false,                   
            cvId: null                        
        },
        {
            cdId: 'doc2',
            docName: 'Exception Approval Attachment',
            required: false,
            uploaded: false,
            cvId: null
        },
        {
             cdId: 'doc3',
            docName: 'Calculation Amount Derived Attachment',
            required: true,
            uploaded: false,
            cvId: null
        },
        {
             cdId: 'doc4',
            docName: 'Policy Attachment',
            required: true,
            uploaded: false,
            cvId: null
        },
    ]; //for required document - early Settlement discount
    @track documentmap = new Map();      
     
    handleAddToMap(event) {
        
        const detail = event.detail;
        if (detail && detail.cdId) {
            // Preserve cvId if missing in new detail
            const oldData = this.mapSafeToSubmit.get(detail.cdId);
            const newData = { ...detail };
            newData.cvId = newData.cvId ? newData.cvId : (oldData ? oldData.cvId : null);
            this.mapSafeToSubmit.set(detail.cdId, newData);

            const docIndex = this.documentlistForES.findIndex(doc => doc.cdId === detail.cdId);
            if (docIndex >= 0) {
                this.documentlistForES[docIndex].uploaded = !!detail.safe;
                this.documentlistForES = [...this.documentlistForES]; // Force refresh
            }
        }
    }
    
    handleCheckboxChange(event)
    {
        this.bcpesValue = event.target.checked;
        console.log('****bcpesValue : ', this.bcpesValue);
    }

    spinnerHandler(event) {
        // Handle loading spinner state
        this.isLoading = event.detail.isLoading;
    }

    get allRequiredUploaded() {
        
        return this.documentlistForES.every(doc => {
            const uploadedDoc = this.mapSafeToSubmit.get(doc.cdId);
            return !doc.required || (uploadedDoc && uploadedDoc.safe);
        });
    }

    @track selectedReceiptId = null; //for receipt lookup
    @track receiptOptions = []; //for receipt lookup
    
    //preparing document 
    @track receiptSearchKey = '';
    @track filteredReceiptOptions = [];
    @track selectedReceiptName = '';
    @track isNewReceiptModalOpen = false;
    @track newReceiptName = '';

    @track uploadedFiles = [];

    //changes for trying upload of the document through component
    @track caseCreated = false;
    @track caseId;
    @track caseNumber;
    // @track documentList = [];
    @track mapSafeToSubmit = new Map();
    @track isDocumentSectionVisible = false;

    //@track contentFileIds = [];
    @track contentFileId;

    //handle receipt search change
    handleReceiptSearchChange(event){
        this.receiptSearchKey = event.target.value.toLowerCase();
        this.filterReceipts();
    }
    //filter receipts options based on search key
    filterReceipts(){
        if (!this.receiptSearchKey) {
            this.filteredReceiptOptions = [...this.receiptOptions];
        }else{
            this.filteredReceiptOptions = this.receiptOptions.filter(opt => 
                opt.label.toLowerCase().includes(this.receiptSearchKey));
        }
    }
    //receipt selection from the lookup 
    handleReceiptSelect(event){
        const selectedId = event.currentTarget.dataset.id;
        const selectedOption = this.receiptOptions.find(opt => opt.value === selectedId);
        if (selectedOption) {
            this.selectedReceiptId = selectedOption.value;
            this.selectedReceiptName = selectedOption.label;
            this.filteredReceiptOptions = [];
            this.receiptSearchKey = '';
        }

    }
    //modal for new receipt
    openNewReceiptModal(){
        this.isNewReceiptModalOpen = true;
        this.newReceiptName = '';
    }

    closeNewReceiptModal(){
        this.isNewReceiptModalOpen = false;
        this.newReceiptName = '';
    }
    handleNewReceiptNameChange(event){
        this.newReceiptName = event.target.value;
    }
    get isSaveDisabled(){
        return !this.newReceiptName || this.newReceiptName.trim() === '';
    }
    saveNewReceipt(){
        if (!this.newReceiptName) {
            this.showToast('Error', 'Receipt Name is required', 'error');
            return;
        }
        this.isLoading = true;
        createReceipt({ customerUnitId: this.customerUnit, receiptName: this.newReceiptName})
            .then(newReceipt => {
                this.showToast('Success', 'Receipt created successfully', 'success');
                this.isNewReceiptModalOpen = false;
                this.newReceiptName = '';
                return getReceiptsByCustomerUnit({ customerUnitId: this.customerUnit });
            })
            .then(receipts => {
                this.receiptOptions = receipts.map(rec => ({ label: rec.Name, value: rec.Id }));
                this.filterReceipts();
                // Select the newly created receipt
                if (receipts.length > 0) {
                    const newReceipt = receipts.find(r => r.Name === this.newReceiptName);
                    if (newReceipt) {
                        this.selectedReceiptId = newReceipt.Id;
                        this.selectedReceiptName = newReceipt.Name;
                    }
                }
            })
            .catch(error => {
                this.showToast('Error', 'Failed to create receipt', 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    @track isLoading = false;
    @track cancel = false;
    @track isEligible = false;
    @track bookingDetails = {};
    @track installments = [];
    @track selectedInstallmentIds = [];
    @track paymentPlans = [];
    @track selectedLineItemIds = [];
    @track selectedInstallments = [];
    @track isCustomerPOA = false;
    @track comments = '';
    @track documentmap = new Map();
   
    
    // Discount related properties
    @track selectedDiscountType = 'percentage';
    @track discountPercentage = 0;
    @track discountAmount = 0;
    @track totalEligibleAmount = 0;
    @track totalOverdue = 0;
    @track totalDueWithin15Days = 0;
    @track amountToBePaid = 0;
    @track bcpesValue = false;
    @track paymentMonthValue = '';
    @track remarksValue = '';
    @track totalSelectedAmount = 0;
    @track salesBookingId;
    @track selectedReceiptIds = [];
    //Due amount calculation
    @track totalDueAmount = 0;
    @track selectedLineItemsByPlan = {};

    //new changes for updated value
    @track sellingPrice = 0;
    @track totalCollection = 0;
    @track paidPercentage = 0;
    @track totalInstallmentDue = 0;
    @track balanceDue = 0;
    @track totalPenaltyAmount = 0;
    @track collectionAmount = 0;
    @track bookingNumber = '';
    @track projectName = '';
    @track unitName = '';
    @track accountName = '';
    @track jointBuyerAccount = '';

    columns = [
        { label: 'Installment Name', fieldName: 'name', type: 'text' },
        { label: 'Due Date', fieldName: 'dueDate', type: 'date' },
        { label: 'Amount', fieldName: 'amount', type: 'currency' },
        { label: 'Status', fieldName: 'status', type: 'text' }
    ];
        lineItemColumns = [
            { label: 'Name', fieldName: 'name', type: 'text' },
            { label: 'Payment Date', fieldName: 'paymentDate', type: 'date' },
            { label: 'Due Amount', fieldName: 'dueAmount', type: 'currency' },
            { label: 'Balance to Pay', fieldName: 'balanceToPay', type: 'currency' },
            { label: 'Total Amount Incl VAT', fieldName: 'totalAmountInclVAT', type: 'currency' },
            {label: 'Installment', fieldName: 'installment', type: 'text'},
        ];

    discountTypeOptions = [
        { label: 'Percentage(To be used in total amount)', value: 'percentage' },
        { label: 'Fixed Amount', value: 'amount' }
    ];

    connectedCallback() {
        //this.isLoading = true;
        //this.loadUnitDetails();
        //this.documentList = [];
        //this.loadReceipts();
        if (this.customerUnit) {
            this.handleCustomerUnitChanged();
        }
    }
    //pruthvi
//  Prevent typing more than 2 decimals
// Prevent typing invalid chars or more than 2 decimals (applied on keypress for typing only)
restrictDecimals(event) {
    const input = event.target;
    const value = input.value;
    const key = event.key;
    // Allow control/navigation keys
    const allowedKeys = ['Backspace', 'Delete', 'ArrowLeft', 'ArrowRight', 'Tab', 'Home', 'End', 'Enter'];
    if (allowedKeys.includes(key)) return;
    // Allow only digits and one decimal point
    if (!/[0-9.]/.test(key)) {
        event.preventDefault();
        return;
    }
    // Prevent multiple decimals
    if (key === '.' && value.includes('.')) {
        event.preventDefault();
        return;
    }
    // Block typing more than 2 decimals
    const decimalIndex = value.indexOf('.');
    if (decimalIndex >= 0) {
        const decimals = value.substring(decimalIndex + 1);
        if (decimals.length >= 2 && input.selectionStart > decimalIndex) {
            event.preventDefault();
        }
    }
}

// Allow pasting but automatically trim to 2 decimals
// Handle paste (Ctrl+V or right-click) and trim to 2 decimals before input updates
handleBeforeInput(event) {
    if (event.type === 'beforeinput' && event.inputType === 'insertFromPaste') {
        setTimeout(() => {
            const input = event.target;
            let value = input.value;
            // Remove non-numeric chars except dot
            value = value.replace(/[^\d.]/g, '');
            if (value.includes('.')) {
                const [whole, decimals] = value.split('.');
                if (decimals && decimals.length > 2) {
                    value = `${whole}.${decimals.substring(0, 2)}`;
                }
            }
            // Ensure valid number
            if (isNaN(value) || value === '') {
                value = '';
            }
            input.value = value;
            // Update tracked property and trigger change for reactivity
            this.totalEligibleAmount = parseFloat(value) || 0;
            input.dispatchEvent(new Event('change', { bubbles: true }));
            // Re-validate after paste
            this.handleTotalEligibleAmountChange({ target: input });
        }, 0);
    }
}

//pruthvi
    //changes for eligible amount
    handleTotalEligibleAmountChange(event) {
    const inputValue = parseFloat(event.target.value);
    this.totalEligibleAmount = inputValue;
    event.target.classList.remove('slds-has-error');

    if (isNaN(inputValue) || inputValue < 0) {
        this.totalEligibleAmount = 0;
        event.target.setCustomValidity('Value cannot be negative or empty');
        event.target.reportValidity();
        return;
    }

    // ✅ FIX: Round both values to 2 decimal places to prevent float errors
    const roundedInput = parseFloat(inputValue.toFixed(2));
    const roundedDue = parseFloat((this.totalDueAmount || 0).toFixed(2));

    if (roundedInput > roundedDue) {
        event.target.setCustomValidity(`Value cannot exceed Total Due amount (${roundedDue})`);
        event.target.reportValidity();
        event.target.classList.add('slds-has-error');
    } else {
        event.target.setCustomValidity('');
        event.target.reportValidity();
        event.target.classList.remove('slds-has-error');
    }
}



    handleReceiptMultiSelectChange(event) {
        this.selectedReceiptIds = event.detail.value; // array of selected receipt Ids
    }

    //new changes for settled amount - Jay's suggestion
    get totalDiscountedAmount() {
        let discountValue = 0;
        if (this.selectedDiscountType === 'percentage') {
            discountValue = (this.discountPercentage / 100) * this.totalEligibleAmount;
        } else if (this.selectedDiscountType === 'amount') {
            discountValue = this.discountAmount;
        }
        return this.totalEligibleAmount - discountValue;
    }
    get calculatedDiscountAmount(){
        if (this.selectedDiscountType === 'percentage') {
            return (this.discountPercentage / 100) * this.totalEligibleAmount;
        }
        return 0;
    }

    //end of changes for eligible amount
    //changes for new receipt field
    /*loadReceipts() {
        getReceiptsByCustomerUnit({ customerUnitId: this.customerUnit })
            .then(data => {
                this.receiptOptions = data.map(rec => ({
                    label: rec.Name,
                    value: rec.Id
                }));
            })
            .catch(error =>{
                this.showToast('Error', 'Failed to load receipts', 'error');
            });
    }
    handleReceiptChange(event) {
        this.selectedReceiptIds = event.detail.value; // array of selected receipt Ids
    }
    openNewReceiptModal() {
        this.isNewReceiptModalOpen = true;
    }
    closeNewReceiptModal() {
        this.isNewReceiptModalOpen = false;
        this.newReceiptName = '';
    }

    handleNewReceiptNameChange(event) {
        this.newReceiptName = event.target.value;
    }
    get isSaveDisabled() {
        return !this.newReceiptName;
    }
    saveNewReceipt() {
        if (!this.newReceiptName) {
            this.showToast('Error', 'Receipt Name is required', 'error');
            return;
        }
        this.isLoading = true;
        createReceipt({ customerUnitId: this.customerUnit, receiptName: this.newReceiptName })
            .then(newReceipt => {
                this.showToast('Success', 'Receipt created successfully', 'success');
                this.isNewReceiptModalOpen = false;
                this.newReceiptName = '';
                return getReceiptsByCustomerUnit({ customerUnitId: this.customerUnit });
            })
            .then(receipts => {
                this.receiptOptions = receipts.map(rec => ({ label: rec.Name, value: rec.Id }));
                // Add newly created receipt to selected list
                if (receipts.length > 0) {
                    const newReceiptId = receipts[0].Id;
                    this.selectedReceiptIds = [...this.selectedReceiptIds, newReceiptId];
                }
            })
            .catch(error => {
                this.showToast('Error', 'Failed to create receipt', 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }
    showToast(title, message, variant) {
        this.dispatchEvent( new ShowToastEvent({title,message,variant})); 
    }*/
    

    /*loadUnitDetails() {
        this.isLoading = true;
        getUnitDetails({ customerUnitId: this.customerUnit })
            .then(result => {
                if (result.isSuccess) {
                    console.log('Unit details result:', JSON.stringify(result));
                    this.bookingDetails = result.unitDetails;
                    this.isEligible = result.isDownPaymentPaid;
                    this.salesBookingId = result.unitDetails.salesBookingId;
                    //setting values from customer unit
                    if (result.customerUnit) {
                        this.sellingPrice = result.unitDetails.Selling_Price_In_AED__c || 0;
                        this.totalCollection = result.customerUnit.Realise_Collection__c || 0;
                        this.paidPercentage = result.customerUnit.Paid_Percentage__c || 0;
                        this.totalInstallmentDue = result.calculatedTotalInstallmentDue || 0;
                        this.balanceDue = result.customerUnit.Balance_to_Pay__c || 0;
                        this.totalPenaltyAmount = result.customerUnit.Penalty_Amount__c || 0;
                        this.collectionAmount = result.customerUnit.Collected_Amount__c || 0;

                        //setting other fields from the response
                        this.bookingNumber = result.unitDetails.bookingNumber || '';
                        this.projectName = result.unitDetails.project || '';
                        this.unitName = result.unitDetails.unitName || '';
                        this.accountName = result.unitDetails.accountName || '';

                        // Handle joint buyers
                        if (result.jointBuyers && result.jointBuyers.length > 0) {
                            this.jointBuyerAccount = result.jointBuyers.map(buyer => buyer.Account__r?.Name || '').join(', ');
                        } else {
                            this.jointBuyerAccount = 'None';
                        }
                        // Financial details
                        this.sellingPrice = result.unitDetails.sellingPrice || 0;
                        this.totalCollection = result.unitDetails.totalCollection || 0;
                        this.paidPercentage = result.unitDetails.totalCollectionPercentage ? result.unitDetails.totalCollectionPercentage / 100 : 0;
                        this.totalInstallmentDue = result.unitDetails.totalInstallmentDue || 0;
                        this.balanceDue = result.unitDetails.balanceDueCollection || 0;
                        this.totalPenaltyAmount = result.unitDetails.totalPenaltyAmount || 0;
                    }
                    //loading installments and payment Plans
                    this.loadInstallments();
                    this.loadPaymentPlans();
                    
                } else {
                    this.showToast('Error', result.message, 'error');
                }
                this.isLoading = false;
            })
            .catch(error => {
                this.handleError(error);
            });
        
    }
     */

    @track unitResult;

    loadUnitDetails() {
        return new Promise((resolve, reject) => {
            getUnitDetails({ customerUnitId: this.customerUnit })
                .then(result => {
                    if (result.isSuccess) {
                        this.unitResult = result;
                        this.bookingDetails = result.unitDetails;
                        this.isEligible = result.isDownPaymentPaid;
                        this.salesBookingId = result.unitDetails.salesBookingId;

                        if (!this.salesBookingId) {
                            this.isEligible = false;
                            this.showToast('Error', 'This unit has a cancelled sales booking and is not eligible for early settlement.', 'error');
                            resolve(); // Resolve but don't continue with other data loading
                            return;
                        }
                        
                        // Set all the tracked properties
                        this.bookingNumber = result.unitDetails.bookingNumber || '';
                        this.projectName = result.unitDetails.project || '';
                        this.unitName = result.unitDetails.unitName || '';
                        this.accountName = result.unitDetails.accountName || '';
                        this.jointBuyerAccount = result.unitDetails.jointBuyerAccount || '';
                        
                        // Financial details
                        this.sellingPrice = result.unitDetails.sellingPrice || 0;
                        this.totalCollection = result.unitDetails.totalCollection || 0;
                        this.paidPercentage = result.unitDetails.totalCollectionPercentage ? result.unitDetails.totalCollectionPercentage / 100 : 0;
                        this.totalInstallmentDue = result.unitDetails.totalInstallmentDue || 0;
                        this.balanceDue = result.unitDetails.balanceDueCollection || 0;
                        this.totalPenaltyAmount = result.unitDetails.totalPenaltyAmount || 0;
                        
                        resolve();
                    } else {
                        this.showToast('Error', result.message, 'error');
                        reject(new Error(result.message));
                    }
                })
                .catch(error => {
                    console.error('Error in loadUnitDetails:', error);
                    reject(error);
                });
        });
    }
    
    loadInstallments() {
        return new Promise((resolve, reject) => {
            getInstallmentDetails({ customerUnitId: this.customerUnit })
                .then(result => {
                    if (result.isSuccess) {
                        this.installments = result.installments.map(item => {
                            return {
                                id: item.id,
                                name: item.name,
                                dueDate: item.dueDate,
                                amount: item.amount,
                                status: item.status,
                                isSelectable: item.status === 'Unpaid' || item.status === 'Partially Paid'
                            };
                        });
                        resolve();
                    } else {
                        this.showToast('Error', result.message, 'error');
                        reject(new Error(result.message));
                    }
                })
                .catch(error => {
                    console.error('Error in loadInstallments:', error);
                    reject(error);
                });
        });
    }
    allLineItemsMap = new Map();
    
    loadPaymentPlans() {
        return new Promise((resolve, reject) => {
            getPaymentPlansWithLineItems({ customerUnitId: this.customerUnit, salesBookingId: this.salesBookingId })
                .then(result => {
                    this.paymentPlans = result.map(plan => ({
                        id: plan.Id, 
                        name: plan.Name, 
                        totalDueAmount: plan.Total_Due_Amount__c,
                        selectedRows: [], 
                        lineItems: (plan.Payment_Line_Items__r || []).map(item => ({ 
                            id: item.Id,
                            name: item.Name, 
                            paymentDate: item.Payment_Date__c,
                            dueAmount: item.Due_Amount_Number__c, 
                            balanceToPay: item.Balance_to_Pay__c,
                            paid: item.Paid__c, 
                            totalAmountInclVAT: item.Total_Amount_Incl_VAT__c, 
                            installment: item.Installment__c
                        }))
                    }));
                    
                    this.allLineItemsMap = new Map();
                    this.paymentPlans.forEach(plan => {
                        plan.lineItems.forEach(item => {
                            this.allLineItemsMap.set(item.id, item);
                        });
                    });
                    resolve();
                })
                .catch(error => {
                    console.error('Error in loadPaymentPlans:', error);
                    this.showToast('Error', 'Failed to load payment plans', 'error');
                    reject(error);
                });
        });
    }

    handleInstallmentSelection(event) {
        const selectedRows = event.detail.selectedRows;
        this.selectedInstallmentIds = selectedRows.map(row => row.id);
        this.selectedInstallments = selectedRows;
        
        // Calculate total selected amount
        this.totalSelectedAmount = selectedRows.reduce((total, row) => total + row.amount, 0);
        
        // Update max discount amount
        this.maxDiscountAmount = this.totalSelectedAmount;
        
        // Recalculate amount to be paid
        this.calculateAmountToBePaid();
    }
    getSelectedRowsForPlan(planId) {
        return this.selectedLineItemsByPlan && this.selectedLineItemsByPlan[planId] ? this.selectedLineItemsByPlan[planId] : [];
    }
    //Handle line item selection changes
    handleLineItemSelection(event) {
        const planId = event.target.dataset.planId;
        console.log('Plan id>>>>>' +planId);
        const selectedRows = event.detail.selectedRows;
        console.log('selected Rows>>>>>' +selectedRows);

        //find the plan index
        const planIndex = this.paymentPlans.findIndex(plan => plan.id === planId);
        console.log('Plan Index>>>>' +planIndex);
        if (planIndex !== -1) {
            // Update selected rows for this plan
            this.paymentPlans[planIndex].selectedRows = selectedRows.map(row => row.id);
            this.paymentPlans = [...this.paymentPlans];
        }
        //calculating total due amount for all selected rows across all plans
        let totalDue = 0;
        this.paymentPlans.forEach(plan => {
            if (plan.selectedRows && plan.selectedRows.length > 0) {
                plan.selectedRows.forEach(selectedId => {
                    const item = plan.lineItems.find(lineItem => lineItem.id === selectedId);
                    if (item) {
                        totalDue += Number(item.totalAmountInclVAT) || 0;
                    }
                });
            }
        });
        this.totalDueAmount = totalDue;
        this.validateEligibleAmount();

        let allSelectedIds = [];
        this.paymentPlans.forEach(plan => {
            if (plan.selectedRows && plan.selectedRows.length > 0) {
                allSelectedIds = allSelectedIds.concat(plan.selectedRows);
            }
        });
        this.selectedLineItemIds = allSelectedIds;
        // Calculate the period
        this.calculatePeriod();

        //new changes for calculate total amount from all selected line items

        let totalSelected = 0;
        this.paymentPlans.forEach(plan => {
            if (plan.selectedRows && plan.selectedRows.length > 0) {
                plan.selectedRows.forEach(selectedId => {
                    const item = plan.lineItems.find(lineItem => lineItem.id === selectedId);
                    if(item){
                        totalSelected += Number(item.dueAmount) || 0;
                    }
                });
            }
        });
        this.totalSelectedAmount = totalSelected;
    }
    calculatePlanDueAmount(plan) {
        let total = 0;
        if (plan.selectedRows && plan.selectedRows.length > 0) {
            plan.selectedRows.forEach(selectedId => {
                const item = plan.lineItems.find(lineItem => lineItem.id === selectedId);
                if (item) {
                    total += Number(item.dueAmount) || 0;
                }
            });
        }
        return total.toFixed(2);
    }
    //getters for discount field
    get isPercentageDiscount() {
        return this.selectedDiscountType === 'percentage';
    }
    get isAmountDiscount() {
        return this.selectedDiscountType === 'amount';
    }
    //end of changes for getter
    handleDiscountTypeChange(event) {
        this.selectedDiscountType = event.detail.value;
        this.calculateAmountToBePaid();
    }
    //added the changes for period calculated
   
        validateEligibleAmount() {
        // Use data-key for querySelector
        const inputEl = this.template.querySelector('lightning-input[data-key="totalEligibleAmount"]');
        if (!inputEl) return;

        try {
   
        const inputValue = parseFloat(inputEl.value);

        // Reset previous validation
        inputEl.setCustomValidity('');

        if (inputValue > this.totalDueAmount) {
            inputEl.setCustomValidity(`Value cannot exceed Total Due amount (${this.totalDueAmount})`);
            inputEl.reportValidity();
            inputEl.classList.add('slds-has-error');
        }else{
             inputEl.setCustomValidity('');
             inputEl.reportValidity();
             inputEl.classList.remove('slds-has-error');
        }
                 
        } catch (error) {
            console.error('Error in validateEligibleAmount:', error);
        }
    }

    calculatePeriod() {
        let selectedLineItems = [];

        this.paymentPlans.forEach(plan => {
            if (plan.selectedRows && plan.selectedRows.length > 0) {
                plan.selectedRows.forEach(selectedId => {
                    const item = plan.lineItems.find(lineItem => lineItem.id === selectedId);
                    if (item && item.paymentDate) {
                        selectedLineItems.push(item);
                    }
                });
            }
        });

        if (selectedLineItems.length === 0) {
            this.calculatedPeriod = '';
            return;
        }

        // Sort by payment date
        selectedLineItems.sort((a, b) => new Date(a.paymentDate) - new Date(b.paymentDate));

        const earliestDate = new Date(selectedLineItems[0].paymentDate);
        const latestDate = new Date(selectedLineItems[selectedLineItems.length - 1].paymentDate);

        const options = { year: 'numeric', month: 'short', day: 'numeric' };
        const earliestFormatted = earliestDate.toLocaleDateString('en-US', options);
        const latestFormatted = latestDate.toLocaleDateString('en-US', options);

        // Calculate months difference inclusive
        const monthsDiff = (latestDate.getFullYear() - earliestDate.getFullYear()) * 12 +
                        (latestDate.getMonth() - earliestDate.getMonth()) + 1;

        this.calculatedPeriod = `${earliestFormatted} - ${latestFormatted} (${monthsDiff} months)`;
        // Optionally add total installments count:
        this.calculatedPeriod += ` (Total: ${selectedLineItems.length} installments)`;
    }

        //calculating months between
        /*const monthsDiff = (latestDate.getFullYear() - earliestDate.getFullYear()) * 12 + 
                       (latestDate.getMonth() - earliestDate.getMonth());
        //Set the calculated period
        this.calculatedPeriod = `${earliestFormatted} - ${latestFormatted} (${monthsDiff} months)`;
    }*/
    handleDiscountChange(event) {
        const fieldName = event.target.name;
        const value = parseFloat(event.target.value) || 0;
         event.target.setCustomValidity('');
        event.target.reportValidity();

        event.target.classList.remove('slds-has-error');

        if (fieldName === 'discountPercentage') {
            this.discountPercentage = value;
            if (value > 100) {
                this.discountPercentage = 100;
                this.showToast('Warning', 'Discount percentage cannot exceed 100%', 'warning');
                 event.target.classList.add('slds-has-error');
                event.target.setCustomValidity('Discount percentage cannot exceed 100%');
                event.target.reportValidity();

            }
        } else if (fieldName === 'discountAmount') {
            this.discountAmount = value;
            /*if (value > this.totalSelectedAmount) {
                this.discountAmount = this.totalSelectedAmount;
                this.showToast('Warning', 'Discount amount cannot exceed the selected installment amount', 'warning');
            }*/
            if (value > this.totalEligibleAmount) {
                this.discountAmount = this.totalEligibleAmount;
                this.showToast('Warning', 'Discount amount cannot exceed the Total Eligible Amount', 'warning');
                event.target.setCustomValidity('Discount amount cannot exceed the Total Eligible Amount');
                     event.target.classList.add('slds-has-error');
            }else{
                this.discountAmount = value;
                event.target.setCustomValidity('');
            }
            event.target.reportValidity();
        }
        
        this.calculateAmountToBePaid();
    }

    calculateAmountToBePaid() {
        let discountValue = 0;
        
        if (this.selectedDiscountType === 'percentage') {
            discountValue = (this.discountPercentage / 100) * this.totalSelectedAmount;
        } else {
            discountValue = this.discountAmount;
        }
        
        this.amountToBePaid = this.totalSelectedAmount - discountValue;
    }

    handleCustomerPOAChange(event) {
        this.isCustomerPOA = event.detail.checked;
        
        // Update document requirements based on POA status
        let tempList = JSON.parse(JSON.stringify(this.documentList));
        tempList.forEach(doc => {
            if (doc.docName === 'Customer POA') {
                doc.required = this.isCustomerPOA;
            }
        });
        this.documentList = tempList;
    }

    handleCommentsChange(event) {
        this.comments = event.detail.value;
    }

    handleCancel() {

        this.cancel = true;
        this.resetState();
        this.dispatchEvent(new CustomEvent('cancel', { detail: true }));
    }

    validateErrors() {
        const inputFields = this.template.querySelectorAll('lightning-input');
        let hasError = false;

        // Existing input field validations
        for (const field of inputFields) {
            if (!field.reportValidity() && field.classList.contains('slds-has-error')) {
                if (!hasError) {
                    field.scrollIntoView({ behavior: 'smooth', block: 'center' });
                }
                hasError = true;
            }
        }


        
        // Discount validation using data-key
        let discountInput;
        if (this.selectedDiscountType === 'percentage') {
    discountInput = this.template.querySelector('lightning-input[data-key="isPercentageDiscount"]');

    // ✅ FIX: Allow 0% as valid; only block negative values
    if (this.discountPercentage < 0) {
        if (discountInput) {
            discountInput.setCustomValidity('Discount percentage cannot be negative.');
            discountInput.reportValidity();
            discountInput.classList.add('slds-has-error');
            if (!hasError) discountInput.scrollIntoView({ behavior: 'smooth', block: 'center' });
        }
        hasError = true;
    } else if (discountInput) {
        discountInput.setCustomValidity('');
        discountInput.reportValidity();
        discountInput.classList.remove('slds-has-error');
    }

} else if (this.selectedDiscountType === 'amount') {
    discountInput = this.template.querySelector('lightning-input[data-key="isAmountDiscount"]');

    // ✅ FIX: Allow 0 AED as valid; only block negative values
    if (this.discountAmount < 0) {
        if (discountInput) {
            discountInput.setCustomValidity('Discount amount cannot be negative.');
            discountInput.reportValidity();
            discountInput.classList.add('slds-has-error');
            if (!hasError) discountInput.scrollIntoView({ behavior: 'smooth', block: 'center' });
        }
        hasError = true;
    } else if (discountInput) {
        discountInput.setCustomValidity('');
        discountInput.reportValidity();
        discountInput.classList.remove('slds-has-error');
    }
}

        return !hasError;
    }

    handleRemarksChange(event){

        this.remarksValue = event.detail.value;
        console.log('*****handle remarksValue : ' , this.remarksValue);
    }

     handleMonthChange(event) {
        const inputElement = event.target;
        let value = inputElement.value;
        let cleanValue = value.replace(/[^\d]/g, '');
        const isValid = /^(0[1-9]|1[0-2])\/\d{4}$/.test(value);
        
        if (isValid) {
            const month = cleanValue.substring(0, 2);
            const year = cleanValue.substring(2, 6);
            this.paymentMonthValue = `${month}/${year}`;
            inputElement.setCustomValidity(''); 
        } else {
            inputElement.setCustomValidity('Please enter the month in MM/YYYY format. Example 01/1990');
        }

        inputElement.reportValidity();
    }


    async handleSubmit() {
        
            if (!this.validateErrors()) {
                return; 
            }

            console.log('Submit clicked');
            console.log('documentlistForES:', JSON.stringify(this.documentlistForES));
            console.log('mapSafeToSubmit:', Array.from(this.mapSafeToSubmit.entries()));
            
            const requiredDocs = this.documentlistForES.filter(doc => doc.required);
            const safeDocuments = Array.from(this.mapSafeToSubmit.values()).filter(doc => doc.safe);

            /*if (safeDocuments.length < requiredDocs.length) {
                this.showToast('Error', 'Please upload all required documents before submitting.', 'error');
                return; // Stop submission
            }*/
            console.log('Required docs:', JSON.stringify(requiredDocs));
            const missingDocs = [];
            for (const doc of requiredDocs) {
                if (!doc.uploaded) {
                    missingDocs.push(doc.docName);
                }
            }
            console.log('Missing docs:', missingDocs);
            if (missingDocs.length > 0) {
                this.showToast('Error', `Please upload the following required documents: ${missingDocs.join(', ')}`, 'error');
                return; // Stop submission
            }
            /*if (!this.allRequiredUploaded) {
                this.showToast('Error', 'Please upload all required documents before submitting.', 'error');
                return; // Stop submission
            }*/
            if (!this.validateForm()) {
                return; // Stop submission if validation fails
            }
            
            this.isLoading = true;
            console.log('*****remarksValue : ', this.remarksValue);

            try {
                // Prepare case data
                const caseData = {
                    accountId: this.accId,
                    customerUnitId: this.customerUnit,
                    salesBookingId: this.salesBookingId,
                    selectedInstallmentIds: this.selectedLineItemIds,
                    discountType: this.selectedDiscountType,
                    discountPercentage: this.discountPercentage,
                    discountAmount: this.discountAmount,
                    totalSelectedAmount: this.totalSelectedAmount,
                    bcpesValue : this.bcpesValue,
                    paymentMonthValue : this.paymentMonthValue,
                    remarksValue : this.remarksValue,
                    amountToBePaid: this.amountToBePaid,
                    TotalDueWithin15Days: this.unitResult.totalDueWithin15Days,
                    isCustomerPOA: this.isCustomerPOA,
                    comments: this.comments,
                    selectedReceiptIds: this.selectedReceiptIds,
                    totalEligibleAmount: this.totalEligibleAmount,
                    eligibleDiscountPercentage: this.selectedDiscountType === 'percentage' ? this.discountPercentage : null,
                    eligibleDiscountAmount: this.selectedDiscountType === 'amount' ? this.discountAmount : null,
                    settledAmount: this.totalDiscountedAmount,
                    calculatedPeriod: this.calculatedPeriod
                };
                
                // Create the case
                const result = await createEarlySettlementCase({ caseData: JSON.stringify(caseData) });
                
                if (result.isSuccess) {
                    const caseId = result.caseId;
                    
                    // Link receipts to case if needed
                    if (this.selectedReceiptIds && this.selectedReceiptIds.length > 0) {
                        try {
                            await linkReceiptsToCase({ 
                                caseId: caseId,
                                receiptIds: this.selectedReceiptIds 
                            });
                            console.log('Receipts linked successfully to case:', caseId);
                        } catch (receiptError) {
                            console.error('Error linking receipts:', receiptError);
                            // Continue with the process even if receipt linking fails
                        }
                    }


                    const contentDocumentIds = Array.from(this.mapSafeToSubmit.values())
                        .filter(doc => doc.safe)
                        .map(doc => doc.cdId);

                    for (const cdId of contentDocumentIds) {
                        try {
                            await linkContentDocumentToCase({
                                contentDocumentId: cdId,
                                caseId: caseId
                            });
                            console.log(`Linked document ${cdId} to case ${caseId}`);
                        } catch (docLinkError) {
                            console.error(`Error linking document ${cdId}:`, docLinkError);
                        }
                    }
                            /*try{
                        /*await linkContentDocumentToCase({
                            contentDocumentId: this.contentFileId,
                            caseId: caseId
                        });*/

                   /* }catch (error) {
                        console.error('Error case content:', error);
                    }*/
                    
                    // Show success message
                    this.showToast('Success', `Case ${result.caseNumber} created successfully`, 'success');
                    
                    // Reset state and navigate to the case
                    this.resetState();
                    this.navigateToCase(caseId);
                } else {
                    this.showToast('Error', result.message || 'Failed to create case', 'error');
                }
            } catch (error) {
                console.error('Error in handleSubmit:', error);
                let errorMessage = 'An unexpected error occurred';
                
                if (error.body && error.body.message) {
                    errorMessage = error.body.message;
                } else if (error.message) {
                    errorMessage = error.message;
                }
                
                this.showToast('Error', errorMessage, 'error');
            } finally {
                this.isLoading = false;
            }
        }
                
    resetState() {
        this.isLoading = false;
        this.uploadedFiles = [];
        this.selectedReceiptId = null;
        this.selectedLineItemIds = [];
        this.selectedDiscountType = 'percentage';
        this.discountPercentage = 0;
        this.discountAmount = 0;
        this.totalSelectedAmount = 0;
        this.amountToBePaid = 0;
        this.comments = '';
    
    }
    navigateToCase(caseId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: caseId,
                objectApiName: 'Case',
                actionName: 'view'
            }
        });
    }

    handleSuccessfulSubmission(result) {
        this.showToast('Success', `Case ${result.caseNumber} created successfully`, 'success');
        this.isLoading = false;
        
        // Navigate to the case record
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: result.caseId,
                objectApiName: 'Case',
                actionName: 'view'
            }
        });
    }
    //receipt change handler
    handleReceiptChange(event) {
        this.selectedReceiptId = event.detail.value; //array of selected receipt Ids
    }
    
    @wire(getReceiptsByCustomerUnit, { customerUnitId: '$customerUnit' })
    wiredReceipts({ error, data }) {
        if (data) {
            this.receiptOptions = data.map(rec => ({
                label: rec.Name,
                value: rec.Id
            }));
        } else if (error) {
            this.showToast('Error', 'Failed to load receipts', 'error');
        }
    }

    /*//receipt lookup
    handleReceiptChange(event) {
        this.selectedReceiptId = event.target.value;
    }
    handleReceiptSelect(event) {
        // This event fires on form success, you can handle if needed
        const receiptId = event.detail.id;
        this.selectedReceiptId = receiptId;
    }*/
    //receipt lookup changed end
    
    validateForm() {
        // Check if installments are selected
        if (this.selectedLineItemIds.length === 0) {
            this.showToast('Error', 'Please select at least one installment', 'error');
            return false;
        }
        
        // Check if total eligible amount is entered and valid
        // Modified to allow zero values if needed
        if (this.totalEligibleAmount <= 0) {
            this.showToast('Error', 'Total Eligible Discount Amount must be greater than zero', 'error');
            return false;
        }
        
        // Validate discount values based on selected type
        if (this.selectedDiscountType === 'percentage') {
            if (this.discountPercentage < 0 || this.discountPercentage > 100) {
                this.showToast('Error', 'Discount percentage must be between 0 and 100', 'error');
                return false;
            }
        } else {
            if (this.discountAmount < 0 || this.discountAmount > this.totalSelectedAmount) {
                this.showToast('Error', 'Discount amount must be between 0 and the total selected amount', 'error');
                return false;
            }
            if (this.discountAmount > this.totalEligibleAmount) {
                this.showToast('Error', 'Discount amount cannot exceed the Total Eligible Amount', 'error');
                return false;
            }
        }
        
        // Check if at least one receipt is selected
        if (!this.selectedReceiptIds || this.selectedReceiptIds.length === 0) {
            this.showToast('Error', 'Please select at least one receipt', 'error');
            return false;
        }
        
        return true;
    }

    handleAddToMap(event) {
        const detail = event.detail;
        if (detail && detail.cdId) {
            this.mapSafeToSubmit.set(detail.cdId, detail);
        }
    }

     handleUpdateToMap(event) {
        const detail = event.detail;
        if (detail && detail.cdId) {
            this.mapSafeToSubmit.set(detail.cdId, detail);
            const docIndex = this.documentlistForES.findIndex(doc => doc.cdId === detail.cdId);
            if (docIndex >= 0) {
                this.documentlistForES[docIndex].uploaded = !!detail.safe;
                this.documentlistForES = [...this.documentlistForES]; // Force refresh
            }
        }
     }
    
    handleUpdateRefList(event){
        const { index, val } = event.detail;
        this.documentlistForES[index] = val;
        this.documentlistForES = [...this.documentlistForES];
        /*const detail = event.detail;
        if (detail && detail.ref === 'caseDocuments' && detail.val) {
            const index = detail.index;
            if (this.documentList[index]) {
                this.documentList[index] = detail.val;
                this.documentList = [...this.documentList]; // Force refresh
            }
        }*/
        if (val.uploaded && val.cdId) {
            if (!this.mapSafeToSubmit.has(val.cdId)) {
                this.mapSafeToSubmit.set(val.cdId, {
                    cdId: val.cdId,
                    safe: true,
                    cvId: val.cvId
                });
            }
        }
    }

    spinnerHandler(event) {
        this.isLoading = event.detail.isLoading;
    }
    //changes for trying upload of the document through component
    get submitButtonLabel() {
        return "Submit";
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }

    handleError(error) {
        console.error('Error:', error);
        this.showToast('Error', 'An unexpected error occurred', 'error');
        this.isLoading = false;
    }

    get isPercentageDiscount() {
        return this.selectedDiscountType === 'percentage';
    }

    get isAmountDiscount() {
        return this.selectedDiscountType === 'amount';
    }

    get maxDiscountAmount() {
        return this.totalSelectedAmount;
    }

    get isSubmitDisabled() {
        return this.selectedLineItemIds.length === 0;
    }
    handleFileUploadFinished(event){
        const detail = event.detail; // Expecting an array or object with uploaded file info
        // Example: detail = [{ cdId, fileName, documentType }, ...]
        if (Array.isArray(detail)) {
            detail.forEach(file => {
                if (file.cdId) {
                    this.uploadedFiles.push({
                        contentDocumentId: file.cdId,
                        fileName: file.fileName || '',
                        documentType: file.documentType || 'General Document'
                    });
                }
            });
        }else if (detail.cdId) {
            this.uploadedFiles.push({
                contentDocumentId: detail.cdId,
                fileName: detail.fileName || '',
                documentType: detail.documentType || 'General Document'
            });
        }
    }
}