import { api, wire, LightningElement, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getInitValues from '@salesforce/apex/CrmCreatePopSrController.getInitValues';
import caseInsertion from '@salesforce/apex/CrmCreatePopSrController.caseInsertion';
import popBankDetailsInsertion from '@salesforce/apex/CrmCreatePopSrController.popBankDetailsInsertion';
import customerUnitsInsertions from '@salesforce/apex/CrmCreatePopSrController.customerUnitsInsertions';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import fetchReceipts from '@salesforce/apex/CrmCreatePopSrController.fetchReceipts';
import High_Risk_Customer_Warning from '@salesforce/label/c.High_Risk_Customer_Warning';
import getComplianceWarnings from '@salesforce/apex/CrmCreatePopSrController.getComplianceWarnings'; 
import getCustomerUnit from '@salesforce/apex/CrmCreatePopSrController.getCustomerUnit'; 
import FINANCIAL_MSG from '@salesforce/label/c.Financial_Transaction_Restriction_Msg';
import USD_Rate from '@salesforce/label/c.USD_Rate';
import getSalesBookingDetails from '@salesforce/apex/MultipleAllocationController.getCustomerUnitDetails';

export default class CrmCreatePopSr extends NavigationMixin(LightningElement) {
    @api accId;
    cancel = false;
    isLoading = false;
    @track documentmap = new Map();
    CHEQUE_DOCS = [];
    BANK_TRANSFER_DOCS = [];
    CASH_DOCS = [];
    modeofpaymentOptions = [{"label":"Cheque","value":"Cheque"},{"label":"Cash","value":"Cash"}];
    cashPaymentOptions = [{"label":"Local","value":"Local"},{"label":"International","value":"International"}];
    chequeTypeOptions = [{"label":"Type 1","value":"Type1"},{"label":"Type 2","value":"Type2"}];
    currencyOptions = [{"label":"AED","value":"AED"},{"label":"GBR","value":"GBR"},{"label":"SAR","value":"SAR"},{"label":"USD","value":"USD"}];
    unitOptions = [];
	salesBookingOption = [];
    @track minDate
    allUnits;
    
    @track modeofpayment;
    chequeType;
    chequeNumber;
    popRemarks;
    @track cashPaymentType;

    currency = 'AED';
    @track showFinancialError = false;
    @track financialErrorMsg = FINANCIAL_MSG;
    referenceNumber;
    amount;
    dateOfPayment;
    bankName;
    disableSave = false;
    @track isCustomerPOA = false;
    @track selectedSalesBooking = [];
    @track selectedUnits = [];
    sno = 0;
    
    @track refnumber = 'Ref #';

    @track bankDetailsSelection = [];
    banksno = 0;

    @api documentList = [];
    originalDocumentList = [];

    showCheque = false;
	//mo changes for crypto POP fields
    showCryptoFields = false;
    walletNetwork;
    CryptoCurrency;
    WalletOwner;
    WalletOwnerValue;
    WalletNetworkvalue;
    CryptoCurrencyValue;
    TransferDateTimeValue;
    walletAddress;
    samanaWalletAddress;
    @track walletOptions = [];
    @track transactionHash;
    @track SplitAmount = false;
    USDTRateValue = USD_Rate;
    selectedUnitId;
    selectedSalesBookingId;
    unitAmt;
    USDTAmount;
    showOwnerCheckboxes = false;
    brokerAgentChecked = false;
    @track otherChecked = false;
    @track showOwnerCheckboxes = false; 
    @track brokerAgentChecked = false; 
    @track otherChecked = false;
    @track showInternalRemarks = false;
    @track internalRemarksValue = '';
    @track showSpecifyWalletOwner = false;
    //mo changes for crupto POP fields end
    showCash = false;
    @track
    isMultipleAllocation = false;
    handleMultipleAllocationChange(event) {
        this.isMultipleAllocation = event.detail.checked;
        if (this.isMultipleAllocation) this.addSalesBooking();
    }
    @track
    salesBookings = [];
    @track
    salesBookingIndex = 0;
    addSalesBooking() {
        this.salesBookingIndex++;
        this.salesBookings = [...this.salesBookings, {
            id: this.salesBookingIndex,
            salesBookingId: null,
            salesBookingName: '',
            outstandingAmount: '',
            amountToTransfer: null,
            accountName: '',
            selectedSB: '',
            disableAmount: true,
            customerUnitId: null,
            customerUnitName: '',
            isPrimary: false
        }];
    }
    handleFilterChanged(event) {
        const row = this.salesBookings.find(r => r.id == event.target.dataset.index);
        row.selectedSB = event.detail.recordId;
        const recordId = event.detail.recordId;
        row.disableAmount = !row.selectedSB;
        getSalesBookingDetails({ recordId })
            .then(data => {
                let customerUnit = data;
                row.outstandingAmount = customerUnit.Total_Outstanding_Amount__c;
                row.accountName = customerUnit?.Account__r?.Name ?? '';
                row.accountId = customerUnit?.Account__c;
                row.customerUnitId = customerUnit.Id;
                row.customerUnitName = customerUnit.Name
                row.salesBookingName = customerUnit?.Sales_Booking__r?.Name ?? '';
                row.salesBookingId = customerUnit?.Sales_Booking__c;
                if (customerUnit.Unit_Active__c != 'Yes') {
                    this.showToast('Warning!', 'The selected booking is inactive', 'warning');
                }
            });
    }
    handleAmountChange(event) {
        const index = event.target.dataset.index;
    let val = event.target.value;

    if (val.toString().includes('.')) {
        const parts = val.toString().split('.');
        if (parts[1].length > 2) {
            val = parts[0] + '.' + parts[1].substring(0, 2);
            event.target.value = val;
        }
    }
        const row = this.salesBookings.find(r => r.id == event.target.dataset.index);
        row.amountToTransfer = val;
    }
    handlePrimaryCheckboxChange(event) {
        this.salesBookings.forEach((sb) => {
            if (sb.id == event.target.dataset.index) sb.isPrimary = event.detail.checked;
            else sb.isPrimary = false;
        });
    }
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
    deleteSalesBooking(event) {
        const index = event.target.dataset.index;
        this.salesBookings = this.salesBookings.filter(r => r.id != index);
    }

    checkboxProps = {
        "isThirdParty": {"prop": "isThirdParty", "apiname": "Third_Party__c"},
        "isThirdPartyCompany": {"prop": "isThirdPartyCompany", "apiname": "Is_third_party_company__c"},
        "isBouncedCheque": {"prop": "isBouncedCheque", "apiname": "Bounce_cheqeue__c"}
    };
    checkboxValues = {};

    poaDoc = [{
        "docName": "Customer POA  - Document",
        "required": true
    }];

    // Additional required documents that should always be included
    additionalRequiredDocs = [
        /* {
            docName: "Additional Document",
            required: false,
            modeOfPayment: null // null means it's required for all payment modes
        }, */
       
    ];

    @track showBankingSection = false;

    filteredUnitOptions(){
        let usedCustomerUnits = [];
        this.selectedUnits.forEach((rec)=>{
            if(rec.unit){
                usedCustomerUnits.push(rec.unit);
            }
        });
        return usedCustomerUnits ? this.unitOptions.filter(item => !usedCustomerUnits.includes(item.value)) : this.unitOptions;
    }

    get addMoreCURowsDisabled(){
        let result = this.filteredUnitOptions();

        return result.length <= 0;
    }

    High_Risk_Customer_Warning;
    get showHighRiskCustomerWarning() {
        const anyUAEUnit = this.selectedUnits.some(unit => unit.onlyUAE);
        if(anyUAEUnit) {
            this.High_Risk_Customer_Warning = this.getComplianceError('Warning');
            return true;
        }
        return false;
    }
    
    @track high_Risk_Customer_Block_Message;

    get hghRiskInternationalblock() {
        if(this.showHighRiskCustomerWarning) {
            if (this.cashPaymentType === 'International') {
                this.high_Risk_Customer_Block_Message = this.getComplianceError('Error');
                return true;
            }    
        }
        return false;
    }

    get hghRiskLocalblock() {
        if(this.showHighRiskCustomerWarning) {
            const modOfPaymentList = ['Cash', 'Crypto', 'Wire transfer'];
            if (this.cashPaymentType === 'Local' && modOfPaymentList.includes(this.modeofpayment)) {
                this.high_Risk_Customer_Block_Message = this.getComplianceError('Error');
                return true;
            }    
        }
        return false;
    }
        
    getComplianceError(type) {
        if (!this.complianceWarnings || !this.modeofpayment) {
            return this.High_Risk_Customer_Warning;
        }
        const Record = this.complianceWarnings.find(
            rec => rec.Mode_of_Payment__c === this.modeofpayment
        );
        if (type === 'Error')
        return Record ? Record.Error__c ? Record.Error__c : High_Risk_Customer_Warning : High_Risk_Customer_Warning;
        if (type === 'Warning')
        return Record ? Record.Warnings__c ? Record.Warnings__c : High_Risk_Customer_Warning : High_Risk_Customer_Warning;
    }

    @track complianceWarnings = [];

    @wire(getComplianceWarnings)
    wiredCompliance({ error, data }) {
        if (data) {
            this.complianceWarnings = data;
        } else if (error) {
            console.error('Error fetching compliance warnings', error);
        }
    }
        get totalCryptoCalculatedAmt() {
        let total = (parseFloat(this.USDTAmount) || 0) * (parseFloat(this.USDTRateValue) || 0);
        return total.toFixed(2); 
    }

    @track cuIdToProjId = {};
    @track bankMasters = [];
    @track bankMastersMap = {};
    @track bankOptions = [];
    async connectedCallback(){
        const today = new Date();
        this.minDate = today.toISOString().split('T')[0]; 
        var data = { "accId": this.accId };
        const result = await getInitValues(data);
        this.modeofpaymentOptions = this.generateUIOptionsFromMap(result.modeOfPayment);
        this.cashPaymentOptions = this.generateUIOptionsFromMap(result.paymentTypes);
        this.chequeTypeOptions = this.generateUIOptionsFromMap(result.chequeTypes);
        this.currencyOptions = this.generateUIOptionsFromMap(result.currencies);
        this.unitOptions = this.generateUIOptionsFromMap(result.unitsMap, true);
        this.salesBookingOption = this.generateUIOptionsFromMap(result.salesBookingMap, true);
        this.walletNetwork = this.generateUIOptionsFromMap(result.walletNetwork);
        this.CryptoCurrency = this.generateUIOptionsFromMap(result.cryptoCurrency);
        this.WalletOwner = this.generateUIOptionsFromMap(result.WalletOwner);
        // if(this.unitOptions){
        //     this.selectedUnits.push(this.generateUnitSelection(this.sno, null, 0));
        // }

       
        if (result.walletList) {
    const todayStr = new Date().toISOString().split('T')[0]; 
        this.walletOptions = result.walletList
        .filter(rec => {
                   return rec.is_Active__c === true && 
                   rec.Start_Date__c <= todayStr && 
                   (rec.End_Date__c == null || rec.End_Date__c >= todayStr);
        })
        .map(rec => {
            return {
                label: rec.Address__c, 
                value: rec.Address__c 
            };
        });
}
        if (this.salesBookingOption) {
            this.selectedUnits.push(this.generateSalesBookingSelection(this.sno, null, 0));
        }
        this.bankDetailsSelection.push(this.generateBankSelection(this.banksno));
        this.originalDocumentList = result.docList;
        this.bankMasters = result.bankMasters;
        this.allUnits = result.units;

        let bankOptions = [];
        result.units.filter((unitItr) => {
            this.cuIdToProjId[unitItr.Id] = unitItr.Project__c;
        });
        console.log('this.cuIdToProjId: ',JSON.parse(JSON.stringify(this.cuIdToProjId)))
        this.bankMasters.filter((inv) => {
            if (inv.Account_Name__c) {
                if(!this.bankMastersMap[inv.Project__c]) this.bankMastersMap[inv.Project__c] = [];

                this.bankMastersMap[inv.Project__c].push({ label: inv.Account_Name__c, value: inv.Account_Name__c });
                bankOptions.push({ label: inv.Account_Name__c, value: inv.Account_Name__c });
                // bankOptions.push({ label: inv.Account_Name__c, value: inv.Id });
            }
        });
        console.log('bankOptions: ',bankOptions);
        
        this.bankOptions = bankOptions;
        this.updateDocumentList();
        debugger;
    }

    modeofpaymentChanged(event){
        this.modeofpayment  = event.detail.value;
        if(this.modeofpayment){
            this.manageModeChangeEvent(this.modeofpayment);
            this.updateDocumentList();
        }
    }

    @track receiptId;
    async fetchReceipt(event){
        console.log('fetch receipt');
        let index = event.currentTarget.dataset.id;
        if(!this.bankDetailsSelection || (!this.bankDetailsSelection.length && !this.bankDetailsSelection.size))
            return;
        try {
            let data = {};
            this.bankDetailsSelection.forEach(unitItr => {
                if(unitItr.key == index){
                    data.key = unitItr.reference;
                }
            });
            /* if(this.modeofpayment == 'Cheque'){
                this.bankDetailsSelection.forEach(unitItr => {
                    if(unitItr.key == index){
                        data.chequeNumber = unitItr.reference;
                    }
                });
            }else{
                this.bankDetailsSelection.forEach(unitItr => {
                    if(unitItr.key == index){
                        data.refNumber = unitItr.reference;
                    }
                });
            } */
            console.log('data: ',data);
            let result = await fetchReceipts(data);
            console.log('result: ',result);
            if(result && result.status == 'success'){
                this.bankDetailsSelection.forEach(unitItr => {
                    if(unitItr.key == index){
                        unitItr.receiptName = result.receipt.Name;
                        unitItr.receiptId = result.receipt.Id;
                        this.receiptId = result.receipt.Id;
                        unitItr.amount = result.receipt.Receipt_Amount_Number__c;
                    }
                });
            }else{
                this.showErrorMessage(result.payload);
                this.bankDetailsSelection.forEach(unitItr => {
                    if(unitItr.key == index){
                        unitItr.receiptName = null;
                        unitItr.receiptId = null;
                        this.receiptId = null;
                        unitItr.amount = 0;
                    }
                });
            }
        } catch (error) {
            console.log(error);
        }
    }
    @track isShowFetchReceipt = false;
    manageModeChangeEvent(newMode){
        this.showCheque = false;
		this.showCryptoFields = false;
        this.showCash= false;
        this.refnumber = 'Ref #';
        this.showBankingSection = false;

        if(newMode == 'Cheque'){
            this.showCheque = true;
            this.refnumber = 'Cheque Number';
        }else if(newMode == 'Cash'){
            this.showCash= true;
			} else if (newMode == 'Crypto') {
            this.showCryptoFields = true;
        }
        if(newMode === 'Bank Transfer'){
            this.isShowFetchReceipt = true;
            this.showBankingSection = true;
            this.refnumber = 'Ref # (Please make sure to fetch the Receipt before Proceeding)';
        }
        else    this.isShowFetchReceipt = false;
    }
    chequeTypeChanged(event){
        this.chequeType  = event.detail.value;
    }
    @track showchecqueNumber = true;
    chequeNumberChanged(event){
        this.chequeNumber  = event.detail.value;
    }

    chequeNumberBlur(event){
        if(!this.chequeNumber)  return;
        let str = this.chequeNumber;
        let numbersOnly = str.replace(/[^0-9]/g, '');

        console.log(numbersOnly); 
        this.chequeNumber  = numbersOnly;
        this.showchecqueNumber = false;

        setTimeout(() => {
            this.showchecqueNumber = true;
        }, 10);

    }

    popRemarksChanged(event){
        this.popRemarks  = event.detail.value;
        console.log('this.popRemarks>>'+this.popRemarks);
    }


    cashPaymentChanged(event){
        this.cashPaymentType  = event.detail.value;
    }
    currencyChanged(event){
        this.currency  = event.detail.value;
        this.cashPaymentType = event.detail.value=='AED'?'Local':''
    }
	 WalletNetworkChanged(event) {
        this.WalletNetworkvalue = event.detail.value;
    }
    CryptoCurrencyChanged(event) {
        this.CryptoCurrencyValue = event.detail.value;
    }
    WalletOwnerChanged(event) {
        this.WalletOwnerValue = event.detail.value;
        if (this.WalletOwnerValue == 'not Client')
            this.showOwnerCheckboxes = true
        else
            this.showOwnerCheckboxes = false;
            this.brokerAgentChecked = false;
            this.otherChecked = false;
            this.showSpecifyWalletOwner = false;
            this.specifyWalletOwnerValue = '';
    }
   brokerAgentChange(event) {
    const isChecked = event.detail.checked;
    this.brokerAgentChecked = isChecked;
    if (isChecked) {
        this.otherChecked = false;
        this.showSpecifyWalletOwner = false; 
        this.specifyWalletOwnerValue = '';
    }
    console.log('Brooker/Agent checked:', this.brokerAgentChecked);
   }
    otherChange(event) {
    const isChecked = event.detail.checked;
    this.otherChecked = isChecked;
    this.showSpecifyWalletOwner = isChecked;
    if (isChecked) {
        this.brokerAgentChecked = false;
        } else {
            this.specifyWalletOwnerValue = ''
    }
    console.log('Other checked:', this.otherChecked);
    }
    handleSpecifyWalletOwnerChange(event) {
        this.specifyWalletOwnerValue = event.detail.value;
    }
    TransferdateTimeChanged(event) {
        this.TransferDateTimeValue = event.detail.value;
    }
    walletAddressChanged(event) {
        this.walletAddress = event.detail.value;
    }
    samanaWalletAddressChanged(event) {
    this.samanaWalletAddress = event.detail.value;
}
    transactionHashChanged(event) {
        this.transactionHash = event.detail.value;
    }
    USDTAmountChanged(event) {
        let val = event.target.value;
    if (val.toString().includes('.')) {
        const parts = val.toString().split('.');
        if (parts[1].length > 2) {
            val = parts[0] + '.' + parts[1].substring(0, 2);
            event.target.value = val; 
        }
     }
        this.USDTAmount = val;
        const calculatedTotal = this.totalCryptoCalculatedAmt;
        console.log('ele -->' + this.selectedUnitId);
        if (this.selectedUnitId) {
            this.selectedUnits.forEach(unitItr => {
                if (unitItr.unit == this.selectedUnitId) {
            unitItr.amount = parseFloat((this.USDTAmount * this.USDTRateValue).toFixed(2));
                }
            });
        }
        // Added by Vikas Start
        if (this.selectedSalesBookingId) {
            this.selectedUnits = this.selectedUnits.map(unitItr => {
                if (unitItr.salesBooking == this.selectedSalesBookingId) {
                    if (this.USDTAmount) {
                        unitItr.amount = this.USDTAmount * this.USDTRateValue;
                    }
                }
                return unitItr;
            });
        }
    }
    SplitAmountChange(event) {
        this.SplitAmount = event.detail.checked;
        this.showInternalRemarks = this.SplitAmount;
        if (!this.SplitAmount) {
        this.internalRemarksValue = '';
    }
    }
    handleInternalRemarksChange(event) {
    this.internalRemarksValue = event.detail.value;
    }
/*         // Added by Vikas End

{
    "reference": undefined,
    "amount": 0,
    'dateofpayment': undefined,
    'bankname': undefined,
    "key": index
}
*/
    referenceNumberChanged(event){
        // this.referenceNumber  = event.detail.value;
        let referenceNumber  = event.detail.value;
        let index = event.currentTarget.dataset.id;
        this.updateObjectValues(index, referenceNumber, this.bankDetailsSelection, 'reference');
    }
    amountChanged(event){
        // this.amount  = event.detail.value;
        let amount  = event.detail.value;
        let index = event.currentTarget.dataset.id;
        this.updateObjectValues(index, amount, this.bankDetailsSelection, 'amount');
    }
    dateOfPaymentChanged(event){
        // this.dateOfPayment  = event.detail.value;
        let dateofpayment  = event.detail.value;
        let index = event.currentTarget.dataset.id;
        this.updateObjectValues(index, dateofpayment, this.bankDetailsSelection, 'dateofpayment');
    }
    bankNameChanged(event){
        // this.bankName  = event.detail.value;
        let bankname  = event.detail.value;
        let index = event.currentTarget.dataset.id;
        this.updateObjectValues(index, bankname, this.bankDetailsSelection, 'bankname');
    }

    updateObjectValues(index, data, objref, key){
        objref.forEach(unitItr => {
            if(unitItr.key == index){
                unitItr[key] = data
            }
        });
        console.log(data);
        console.log('bank details: ',JSON.stringify(objref));
    }

    handlebankOptionsChange(event){
        let bankname  = event.detail.value;
        let index = event.currentTarget.dataset.id;
        this.updateObjectValues(index, bankname, this.bankDetailsSelection, 'bankname');
    }
    
    unitChanged(event){
        let unitId  = event.detail.value;
        let elementId = event.currentTarget.dataset.id;


        let usedCustomerUnits = [];
        this.selectedUnits.forEach((rec)=>{
            if(rec.unit){
                usedCustomerUnits.push(rec.unit);
            }
        });


        this.selectedUnits.forEach(unitItr => {
            if(unitItr.key == elementId){
                if(unitItr.unit != unitId && !usedCustomerUnits.includes(unitId))
                    unitItr.unit = unitId
                else{
                    this.showErrorMessage('Customer Unit already selected elsewhere, Please select a different unit.');
                    unitItr.unit = unitItr.unit;
                }
            }
        });
        console.log(unitId);
        console.log(JSON.stringify(this.selectedUnits));
    }
    unitChangedd(event) {
        const unitId = event.detail.value; // The newly selected unit
         this.showFinancialError = false;
         this.disableSave = false;
     if (unitId) {
            getCustomerUnit({ cuId: unitId })
                .then(result => {
                    if (result.Block_Financial_Transactions__c === true) {
                        this.showFinancialError = true;
                        this.disableSave = true;
                        this.showErrorMessage(this.financialErrorMsg);
                    } else {
                        this.showFinancialError = false;
                        this.disableSave = false;
                    }
                })
                .catch(error => {
                    console.error('Error fetching CU:', error);
                });
        }
         
        const elementId = parseInt(event.currentTarget.dataset.id); // ID of the row being modified
    this.selectedUnitId = unitId;


        // Array to track already used units
        const usedCustomerUnits = this.selectedUnits.map(rec => rec.unit).filter(unit => unit);
        if(!usedCustomerUnits.includes(unitId)){
            usedCustomerUnits.push(unitId);
        }
        this.selectedUnits = this.selectedUnits.map(unitItr => {
            if (unitItr.key == elementId) {
                // Update the unit value for the changed row
                if (unitItr.unit != unitId) {
                    unitItr.unit = unitId;
                    const selectedUnitObj = this.allUnits.find(u => u.Id === unitId);
                    unitItr.onlyUAE = selectedUnitObj?.Sales_Booking__r?.Only_UAE_based_Bank_Transfer_Cheque__c || false;
					 if (this.USDTAmount)
                        unitItr.amount = this.USDTAmount * this.USDTRateValue;
                } else {
                    // Show error if the selected unit is already in use elsewhere
                    this.showErrorMessage(
                        'Customer Unit already selected elsewhere, please select a different unit.'
                    );
                    unitItr.unit = unitItr.unit; // Retain the previous value
                }
            }
    
            // Update unitOptions dynamically for all rows
            console.log(usedCustomerUnits);
            let newUnitOptions = this.unitOptions
            .filter(unitOption => {
                // Show units not selected in other rows OR the current row's existing value
                console.log(!usedCustomerUnits.includes(unitOption.value));
                let doesntInclude = !usedCustomerUnits.includes(unitOption.value);
                let sameelem = unitOption.value == unitItr.unit;
                return (
                    doesntInclude || sameelem
                );
            });
            
            unitItr.unitOptions = newUnitOptions;
    
            return unitItr;
        });
    

        this.syncBankOptions();
        console.log(unitId);
        console.log(JSON.stringify(this.selectedUnits));
    }
    salesBookingChangedd(event) {
        const salesBookingId = event.detail.value;
        console.log('salesBookingChangedd Triggered. SalesBookingId:', salesBookingId);

        this.showFinancialError = false;
        this.disableSave = false;

        if (salesBookingId) {
            getCustomerUnit({ salesBookingId: salesBookingId })
                .then(result => {
                    console.log('Apex getCustomerUnit Result (Stringified):', JSON.stringify(result));
                    if (result) {
                        console.log('Checking Block_Financial_Transactions__c flag:', result.Block_Financial_Transactions__c);

                        if (result.Block_Financial_Transactions__c) {
                            this.showFinancialError = true;
                            this.disableSave = true;
                            this.showErrorMessage(this.financialErrorMsg);
                        } else {
                            console.log('SUCCESS: Financial Transactions are NOT blocked.');
                        }
                    } else {
                        console.log('Apex returned null or undefined result.');
                    }
                })
                .catch(error => {
                    console.error('Error fetching Customer Unit:', error);
                    console.error('Error Details:', JSON.stringify(error));
                });
        }
        const elementId = parseInt(event.currentTarget.dataset.id); // ID of the row being modified
        this.selectedSalesBookingId = salesBookingId;
        console.log('selectedSalesBookingId 487 @@@@ >>>', this.selectedSalesBookingId);
        const usedSalesBookings = this.selectedUnits.map(rec => rec.salesBooking).filter(sb => sb);
        if (!usedSalesBookings.includes(salesBookingId)) {
            usedSalesBookings.push(salesBookingId);
        }
        this.selectedUnits = this.selectedUnits.map(unitItr => {
            if (unitItr.key === elementId) {
                // Update the salesBooking value for the changed row
                if (unitItr.salesBooking !== salesBookingId) {
                    unitItr.salesBooking = salesBookingId;
                    if (this.USDTAmount) {
                        unitItr.amount = this.USDTAmount * this.USDTRateValue;
                    }
                } else {
                    this.showErrorMessage(
                        'Sales Booking already selected elsewhere, please select a different one.'
                    );
                    unitItr.salesBooking = unitItr.salesBooking; // retain previous value
                }
                console.log('selectedSalesBookingId 509 @@@@ >>>', this.selectedSalesBookingId);
            }
            const newSalesBookingOptions = this.salesBookingOption.filter(option => {
                const notUsed = !usedSalesBookings.includes(option.value);
                const isSame = option.value === unitItr.salesBooking;
                return notUsed || isSame;
            });
            unitItr.salesBookingOption = newSalesBookingOptions;
            return unitItr;
       });
        this.syncBankOptions();
        console.log('salesBookingId:', salesBookingId);
        console.log('selectedUnits:', JSON.stringify(this.selectedUnits));
    }

    syncBankOptions(event){
        let bankOptions = [];
        this.selectedUnits.filter((unitItr) => {
            if (unitItr.unit) {
                let unitProject = this.cuIdToProjId[unitItr.unit];
                bankOptions = unitProject && this.bankMastersMap[unitProject]? [...bankOptions, ...this.bankMastersMap[unitProject]] : [...bankOptions];
            }
        });
        this.bankOptions = bankOptions;
    }

    unitamountChanged(event){
        let unitAmt  = event.detail.value;
        let elementId = event.currentTarget.dataset.id;
        if (unitAmt.toString().includes('.')) {
        const parts = unitAmt.toString().split('.');
        if (parts[1].length > 2) {
            unitAmt = parts[0] + '.' + parts[1].substring(0, 2);
            event.target.value = unitAmt;
        }
    }
        this.selectedUnits.forEach(unitItr => {
            if(unitItr.key == elementId){
                unitItr.amount = unitAmt ? parseFloat(unitAmt) : 0;
            }
        });
        console.log(unitAmt);
        console.log(JSON.stringify(this.selectedUnits));
    }
    /* 
        dummyUnitSelection = {
            unit: Customer_Unit_Id,
            amount: this.amount,
            key: index
        };
    */
    addBankRow(event){
        this.banksno++;
        this.bankDetailsSelection.push(this.generateBankSelection(this.banksno));
        console.log('bankDetailsSelection ',this.bankDetailsSelection);
    }

    get totalBankAmt(){
        let total = 0;
        this.bankDetailsSelection.forEach(itr => {
            if(itr.amount){
                total += (typeof itr.amount == 'string' ?  parseFloat(itr.amount) : itr.amount)
            }
        });
        return total.toFixed(2);
    }

    removeBankRow(event){
        let elementId = event.currentTarget.dataset.id;
        let newList = [];
        this.bankDetailsSelection.forEach(itr => {
            if(itr.key == elementId){
            }else{
                newList.push(itr);
            }
        });

        this.bankDetailsSelection = newList;

    }

    addRow(event){
        this.sno++;
        this.selectedUnits.push(this.generateUnitSelection(this.sno, null, 0));
        console.log('selectedUnits ',this.selectedUnits);
    }

    get totalUnitAmt(){
        let total = 0;
        if (this.isMultipleAllocation) {
            this.salesBookings.forEach(itr => {
                if (itr.amountToTransfer) {
                    total += (typeof itr.amountToTransfer == 'string' ? parseFloat(itr.amountToTransfer) : itr.amountToTransfer)
                }
            });
        } else {
        this.selectedUnits.forEach(itr => {
            if(itr.amount){
                total += (typeof itr.amount == 'string' ?  parseFloat(itr.amount) : itr.amount)
            }
        });
        }
        return total.toFixed(2);
    }
    removeRow(event) {
        const elementId = parseInt(event.currentTarget.dataset.id); // Row to be removed
        const usedCustomerUnits = []; // To track units in remaining rows
        const newList = []; // New list of remaining rows
    
        // Remove the selected row and update the list
        this.selectedUnits.forEach(unitItr => {
            if (unitItr?.key !== elementId) {
                usedCustomerUnits.push(unitItr.unit); // Keep track of units still in use
                newList.push(unitItr);
            }
        });
    
        // Update the main list
        this.selectedUnits = newList.map(unitItr => {
            // Filter `unitOptions` for each row
            unitItr.unitOptions = this.unitOptions.filter(unitOption => {
                let doesntInclude = !usedCustomerUnits.includes(unitOption.value);
                let sameelem = unitOption.value == unitItr.unit;
                return (
                    doesntInclude || sameelem
                );
            });
            return unitItr;
        });
        setTimeout(() => {
            this.syncBankOptions();
        }, 100);
    
        console.log('Updated selectedUnits:', JSON.stringify(this.selectedUnits));
    }
    generateUnitSelection(index, unitId, amount){
        let usedCustomerUnits = [];
        this.selectedUnits.forEach((rec)=>{
            if(rec.unit){
                usedCustomerUnits.push(rec.unit);
            }
        });
        return {
            "unit": unitId,
            "amount": amount,
            "unitOptions": usedCustomerUnits ? this.unitOptions.filter(item => !usedCustomerUnits.includes(item.value)) : this.unitOptions,
            "key": index
        }
    }
	  generateSalesBookingSelection(index, salesBookingId, amount) {
        let usedSalesBookingUnits = [];
        this.selectedUnits.forEach((rec) => {
            if (rec.unit) {
                usedSalesBookingUnits.push(rec.unit);
            }
        });
        return {
            "salesBooking": salesBookingId,
            "amount": amount,
            "salesBookingOption": usedSalesBookingUnits ? this.salesBookingOption.filter(item => !usedSalesBookingUnits.includes(item.value)) : this.salesBookingOption,
            "key": index
        }
    }
    generateBankSelection(index){
        return {
            "reference": undefined,
            "amount": 0,
            'dateofpayment': undefined,
            'bankname': undefined,
            "key": index
        }
    }

    generateUIOptionsFromMap(srcMap, addSelectOption){
        let result = [];
        if(srcMap && srcMap != undefined){
            // if(addSelectOption){
            //     result.push(
            //         {"label":'--SELECT--',"value":null}
            //     );
            // }
            for (const thelabel in srcMap) {
                console.log(thelabel,' ', srcMap[thelabel]);
                if (thelabel !== 'Wire transfer' && thelabel !== 'Wire Transfer') {
                result.push(
                    {"label":thelabel,"value":srcMap[thelabel]}
                );
                }
            }
        }
        return result;
    }

    validateFormFields(){
        const isInputsCorrect = [...this.template.querySelectorAll('lightning-input')]
            .reduce((validSoFar, inputField) => {
                inputField.reportValidity();
                return validSoFar && inputField.checkValidity();
            }, true);
        console.log(isInputsCorrect);
        
        if(!this.modeofpayment){
            this.showErrorMessage('Please select a Mode of Payment');
            return false;
        }
        if(this.showCheque && !this.chequeType){
            this.showErrorMessage('Please select Cheque Type');
            return false;
        }
        if(!this.currency){
            this.showErrorMessage('Please select a Currency');
            return false;
        }
        if(!this.cashPaymentType){
            this.showErrorMessage('Please select Payment Type');
            return false;
        }
        return isInputsCorrect;
    }

    get hasDocumentList(){
        return this.documentList && this.documentList.length > 0;
    }
    
    validateDocuments(){
        let hasDocument = false;
        let missingrequireddocs = false;
        console.log('documentList',JSON.stringify(this.documentList))
        console.log('documentmap',JSON.stringify(this.documentmap))
        if(this.isCustomerPOA){
            console.log('this.isCustomerPOA',this.isCustomerPOA)
            this.poaDoc.forEach((poaDocItem) => {
                if (poaDocItem.required) {
                    const matchingDoc = this.documentList.find(doc => doc.docName === poaDocItem.docName && doc.uploaded === true);
                    if (!matchingDoc) {
                        missingrequireddocs = true;
                        console.log('Missing required POA doc:', poaDocItem.docName);
                    }
                }
            });
        }
        if(!missingrequireddocs){
            this.documentList.forEach((doc) => {
                if (doc.required && !doc.uploaded) {
                    missingrequireddocs = true;
                    console.log('Missing required document:', doc.docName);
                }
            });
        }

        return missingrequireddocs;
    }

    validateBankDetails(){
        let missingbankdetails = false;
        
        this.bankDetailsSelection.forEach((rec)=>{
            if(!rec.reference || !rec.amount || !rec.dateofpayment /* || !rec.bankname */ || (this.isShowFetchReceipt && !rec.receiptId)){
                missingbankdetails = true;
            }
        });

        return missingbankdetails;
    }

    validateSelectedUnits(){
          if (this.isMultipleAllocation) return false;
        let missingSalesBooking = false;
        
        this.selectedUnits.forEach((rec)=>{
            if(!rec.salesBooking || !rec.amount){
                missingSalesBooking = true;
            }
        });

        return missingSalesBooking;
    }

  get isAllocationInvalid() {
        if (this.isMultipleAllocation) {
            return this.salesBookings.length < 2;
        }
        return false;
    }

   validateMultipleSalesBookings() {
        if (this.isMultipleAllocation) {
            if (this.salesBookings.length < 2) {
                this.showToast('Error', 'Please provide at least two units for multiple allocation.', 'error');
                return false;
            }
            const primaryRow = this.salesBookings.find((sb) => sb.isPrimary);
            
            if (!this.salesBookings.find((sb) => sb.isPrimary)) {
                this.showToast('Error', 'Please select a primary sales booking', 'error');
                return false;
            }

            if (this.salesBookings.find((sb) => !sb.selectedSB)) {
                this.showToast('Error', 'Please select the sales booking(s)', 'error');
                return false;
            }

            if (primaryRow.accountId && primaryRow.accountId != this.accId) {
            this.showToast('Error', 'Primary Sales Booking Must be of the same Account only.', 'error');
            return false;
        }

           const hasEmptyAmountInNonPrimary = this.salesBookings.some(sb =>!sb.isPrimary && (!sb.amountToTransfer || sb.amountToTransfer <= 0)
             );
             if (hasEmptyAmountInNonPrimary) {
             this.showToast('Error', 'Amount is mandatory for all non-primary units in Multiple Allocation.', 'error');
            return false;
         }

        /* if (hasEmptyAmount) {
            this.showToast('Error', 'Amount is mandatory for all selected units in Multiple Allocation.', 'error');
            return false;
         }*/

            if (this.showCryptoFields) {
                const usdt = parseFloat(this.USDTAmount) || 0;
                const rate = parseFloat(this.USDTRateValue) || 0;
                const expectedTotal = parseFloat((usdt * rate));
                const actualTotal = parseFloat(parseFloat(this.totalUnitAmt));

                if (Math.abs(actualTotal - expectedTotal) > 0.01) {
                    const formattedExpected = expectedTotal.toLocaleString(undefined, {
                        minimumFractionDigits: 2,
                        maximumFractionDigits: 2
                    });
                    this.showToast(
                        'Error',
                        `Total Amount To Transfer must be exactly equal to ${formattedExpected} (USDT Amount x USDT Rate)`,
                        'error'
                   );
                    return false;
                }
            }
        }
        return true;
    }
    validateNegativeAmounts() {
    let hasNegative = false;

    if (this.isMultipleAllocation) {
        hasNegative = this.salesBookings.some(sb => sb.amountToTransfer < 0);
    } 
    else {
        hasNegative = this.selectedUnits.some(unit => unit.amount < 0);
    }

    if (!hasNegative && this.bankDetailsSelection) {
        hasNegative = this.bankDetailsSelection.some(bank => bank.amount < 0);
    }

    if (hasNegative) {
        this.showErrorMessage('Amount cannot be negative. Please enter a valid value.');
        return false;
    }
    return true;
}

    async handleSubmitClick(event){
        if (!this.validateNegativeAmounts()) return;
          if (!this.validateMultipleSalesBookings()) return;
        // case insertion (Status: Submitted)
        // Bank details insertion
        // Selected Unit insertions
        if(this.hghRiskLocalblock){
            this.showErrorMessage(this.high_Risk_Customer_Block_Message);
            return;
        }
        if(this.hghRiskInternationalblock){
            this.showErrorMessage(this.high_Risk_Customer_Block_Message);
            return;
        }
        if(!this.validateFormFields())   return;
        let missingrequireddocs = this.validateDocuments();
        if(missingrequireddocs){
            this.showErrorMessage('Please Upload mandatory Documents.');
            this.hideSpinner();
            return;
        }
       /* if(this.showBankingSection){
            let missingbankdetails = this.validateBankDetails();
            if(missingbankdetails){
                this.showErrorMessage('Please make sure you have filled the Bank Details and Fetched their Receipts.');
                this.hideSpinner();
                return;
            }
            if(this.totalBankAmt != this.totalUnitAmt){
                this.showErrorMessage('Please make sure the amounts are equal.');
                this.hideSpinner();
                return;
            }
        }*/
        let missingunitselections = this.validateSelectedUnits();
        console.log('-missingunitselections--', missingunitselections);
        if(missingunitselections){
            this.showErrorMessage('Please make sure you have filled the Sales Booking details.');
            this.hideSpinner();
            return;
        }
		//crypto field validations 
       if (this.showCryptoFields) {
    console.log('walletNetwork' + this.walletNetwork);
    
    if (!this.samanaWalletAddress) {
        this.showErrorMessage('Samana Wallet Address is mandatory.');
        this.hideSpinner();
        return;
    }

       if (!this.WalletNetworkvalue || !this.CryptoCurrencyValue || !this.WalletOwnerValue) {
        this.showErrorMessage('Please Populate Required Fields.');
        this.hideSpinner();
        return;
    }
    if (this.WalletNetworkvalue == 'ERC' && this.transactionHash) {
        if (this.transactionHash.length < 66) {
            this.showErrorMessage('Transaction Hash cannot be less than 66 characters for ERC.');
            this.hideSpinner();
            return;
        }
        if (this.transactionHash.length > 66) {
            this.showErrorMessage('Transaction Hash cannot be more than 66 characters for ERC.');
            this.hideSpinner();
            return;
        }
    }
    if (this.WalletNetworkvalue == 'TRC' && this.transactionHash) {
        if (this.transactionHash.length < 64) {
            this.showErrorMessage('Transaction Hash cannot be less than 64 characters for TRC.');
            this.hideSpinner();
            return;
        }
        if (this.transactionHash.length > 64) {
            this.showErrorMessage('Transaction Hash cannot be more than 64 characters for TRC.');
            this.hideSpinner();
            return;
        }
    }
}
        let caseStatus = this.isCustomerPOA ? 'Pending with Legal Team' : 
		this.cryptoAmountMoreThan25k ? 'Pending for Finance Crypto Validation Approval' : 'Pending for Finance Approval';
        let result = await this.saveRecords(caseStatus);
        this.navigateToRecordPage(result, 'Case');
    }
	  get cryptoAmountMoreThan25k() {
        return this.showCryptoFields && this.USDTAmount >= 25000 && this.modeofpayment === 'Crypto';
    }
    async handleDraftClick(event){
        // case insertion (Status: Draft)
               if(this.totalBankAmt != this.totalUnitAmt){
            this.showErrorMessage('Please make sure the amounts are equal.');
            return;
        }
        let result = await this.saveRecords('Draft');
        this.navigateToRecordPage(result, 'Case');
    }
    handleCancelClick(event){
        this.navigateToRecordPage(this.accId, 'Account');
    }

    async saveRecords(caseStatus){
        this.showSpinner();
        let resultCaseInsertion = await this.caseInsertion(caseStatus);
        if(!resultCaseInsertion){
            this.hideSpinner();
            return;
        }
        let resultBankInsertion = await this.bankInsertion(resultCaseInsertion);
        if(!resultBankInsertion){
            this.hideSpinner();
            return;
        }
        /* let resultUnitInsertion = await this.unitInsertion(resultCaseInsertion);
        console.log('resultUnitInsertion: ',resultUnitInsertion); */
        this.hideSpinner();
        return resultCaseInsertion;
    }

    handleAddToMap(event){
        this.documentmap.set(event.detail.cdId, event.detail );
        //console.log('add to map in action', JSON.stringify(event.detail));
    }

    handleUpdateToMap(event){
        // console.log('update to map in action', JSON.stringify(event.detail));
        // console.log('event.detail.docName ==> ' , event.detail.docName , ' event.detail.document__c ==> ' , event.detail.document__c);
        // this.documentmap.set(event.detail.docName, event.detail.document__c);
        // console.log('this.mapSafeToSubmit ==> ' , this.documentmap);
        let olddata = this.documentmap.get(event.detail.cdId);
        let newdata = event.detail;
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;
        this.documentmap.set(event.detail.cdId, newdata );
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if(obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.documentList = uploadDocComp.getStatus().docList;
    }
    handleCheckboxChange(event){
        let propName = event.target.dataset.propName;
        this.checkboxValues[propName]  = event.detail.checked;
        console.log('this.checkboxValues: '+this.checkboxValues[propName]);
        console.log('this.checkboxValues: all ',this.checkboxValues);
        this.updateDocumentList();
    }

    
    updateDocumentList(){
        let newDocumentList = [];
        let showThirdPartydoc = false;
        let showThirdPartyCompanydoc = false;
        let showBouncedChequedoc = false;
        for (const key in this.checkboxProps) {
            if (Object.hasOwnProperty.call(this.checkboxProps, key)) {
                const objvalue = this.checkboxProps[key];
                const isChecked = this.checkboxValues[objvalue.prop];
                if(isChecked){
                    if(objvalue.prop == 'isThirdParty') showThirdPartydoc = true;
                    else if(objvalue.prop == 'isThirdPartyCompany') showThirdPartyCompanydoc = true;
                    else if(objvalue.prop == 'isBouncedCheque') showBouncedChequedoc = true;
                }
            }
        }

        this.originalDocumentList.forEach(docItr => {
            if(docItr.docName.toLowerCase() == 'Third party form'.toLowerCase() && showThirdPartydoc)
                newDocumentList.push(docItr);
            if(docItr.docName.toLowerCase() == 'trade license copy'.toLowerCase() && showThirdPartyCompanydoc)
                newDocumentList.push(docItr);
            if(this.modeofpayment && docItr.modeOfPayment && this.modeofpayment.toLowerCase() == docItr.modeOfPayment.toLowerCase()){
                newDocumentList.push(docItr);
            }
        });

        if(this.isCustomerPOA){
            newDocumentList.push(this.poaDoc[0]);
        }

        if(this.additionalRequiredDocs && this.additionalRequiredDocs.length) newDocumentList.push(this.additionalRequiredDocs[0]);

        this.documentList = newDocumentList;


    }


    

    handleCustomerPOAChange(event){
        this.isCustomerPOA  = event.detail.checked;
        // this.documentList = [...this.documentList];
        this.updateDocumentList();
    }
    
    
    // helper methods
    async caseInsertion(caseStatus){
        // this.finaldocuments = [];
        // for (let [key, value] of this.documentmap) {
        //     console.log(key, value);
        //     this.finaldocuments.push(value);
        // }

        let checboxmap = {};
        for (const key in this.checkboxValues) {
            if (Object.hasOwnProperty.call(this.checkboxValues, key)) {
                const boolvalue = this.checkboxValues[key];
                const apiname = this.checkboxProps[key].apiname;
                console.log('apiname: '+apiname+' = '+boolvalue);
                checboxmap[apiname] = boolvalue; 
            }
        }
        
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        console.log('uploadDocComp.getStatus() :::: '+ JSON.stringify(uploadDocComp.getStatus()));
        const isValid = true;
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

        if(!isValid){
            this.isLoading = false;
            this.showToast('Wait', 'Document upload in progress.','error');
            return;
        }
 // Added by Vikas 
        if (isValid) {
            let allRequiredUploaded = true;
            if (uploadDocComp) {        
            let obj = uploadDocComp.getStatus();
            console.log('uploadDocComp.getStatus() :::: '+ uploadDocComp.getStatus());
            obj.docList.forEach(obj => {
                obj.documentId = obj.document__c;
            });
			allRequiredUploaded = obj.allRequiredUploaded;
			}
            if(allRequiredUploaded) {
                let customerUnit = this.selectedUnits ? this.selectedUnits[0].unit : null;
                var data = {
                    "accountId": this.accId,
                    "modeofpayment": this.modeofpayment,
                    "chequeType": this.chequeType,
                    "chequeNumber": this.chequeNumber,
                    "cashPaymentType": this.cashPaymentType,
                    "selectedCurrency": this.currency,
                    "status": caseStatus,
                    "documents": this.finaldocuments,
                    "amount": this.totalUnitAmt,
                    "checkboxmap": checboxmap,
                    "isCustomerPOA": this.isCustomerPOA,
                    'customerUnit': customerUnit,
                    'remarks':this.popRemarks,
                    'receiptId': this.receiptId,
					'WalletNetworkvalue': this.WalletNetworkvalue,
                    'CryptoCurrencyValue': this.CryptoCurrencyValue,
                    'transactionHash': this.transactionHash,
                    'walletAddress': this.walletAddress,
                    'samanaWalletAddress': this.samanaWalletAddress,
                    'WalletOwnerValue': this.WalletOwnerValue,
                    'SplitAmount': this.SplitAmount,
                    'TransferDateTimeValue': this.TransferDateTimeValue,
                    'showCryptoFields': this.showCryptoFields,
                    'USDTAmount': this.USDTAmount,
                    'USDT_RateValue': this.USDTRateValue ? parseFloat(this.USDTRateValue) : null,
                    'otherChecked': this.otherChecked,
                    'brokerAgentChecked': this.brokerAgentChecked,
                    'salesBooking': this.isMultipleAllocation ? this.salesBookings.find((sb) => sb.isPrimary).selectedSB : this.selectedSalesBookingId,                   
                    'internalRemarks': this.internalRemarksValue,
                    'specifyWalletOwner': this.specifyWalletOwnerValue,
                    'isMultiAllocation': this.isMultipleAllocation
                };
                   if (this.isMultipleAllocation) {
                    data.jsonData = [];
                    this.salesBookings.forEach((sb) => {
                        if (!sb.isPrimary) {
                            data.jsonData.push({
                                "Sales_Booking__c": sb.salesBookingId,
                                "SalesBookingName": sb.salesBookingName,
                                "Customer_Unit__c": sb.customerUnitId,
                                "Unapplied_Amount__c": sb.outstandingAmount,
                                "amountToTransfer": sb.amountToTransfer
                            });
                        }
                    });
                    data.jsonData = JSON.stringify(data.jsonData);
                   }

                const result = await caseInsertion(data);
                if(result.status == 'success'){
                    let caseId=result.payload
                    this.showSuccessMessage('Case is submitted successfully!!');
                    if(cvids && cvids.length){
                        try{
                            let result2 = await associateCaseNContentVersions({caseId: caseId, documents: cvids});
                            console.log(result2);
                        }catch(error){
                            // this.hideSpinner();
                            console.log(error);
                            this.showErrorMessage(error.body.message);
                        };
                    }/* else{
                        this.showErrorMessage(result.payload);
                        return null;
                    } */
                    return caseId;
                }
            }
       
        }
    }
	        // Added by Vikas till here.


    async bankInsertion(caseId){
        let data = {
            "bankdetailsstr": JSON.stringify(this.bankDetailsSelection),
            "caseId": caseId
        }
        const result = await popBankDetailsInsertion(data);
        if(result.status == 'success'){
            // this.showSuccessMessage('Bank Details Saved Succesfully!!');
            return result.payload;
        }else{
            this.showErrorMessage(result.payload);
            return null;
        }
    }
    async unitInsertion(caseId){
        let data = {
            "unitdetailsstr": JSON.stringify(this.selectedUnits),
            "caseId": caseId
        }
        const result = await customerUnitsInsertions(data);
        if(result.status == 'success'){
            // this.showSuccessMessage('Unit Selection Saved Succesfully!!');
            return result.payload;
        }else{
            this.showErrorMessage(result.payload);
            return null;
        }

    }

    showSuccessMessage(message){
        const event = new ShowToastEvent({
            title: 'Success',
            message: message,
            variant: 'success',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }
    showErrorMessage(message){
        const event = new ShowToastEvent({
            title: 'Error',
            message: message,
            variant: 'error',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }

    showWarning(message){
        const event = new ShowToastEvent({
            title: 'Warning',
            message: message,
            variant: 'warning',
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }
    
    showSpinner(event){
        this.isLoading = true;
    }
    hideSpinner(event){
        this.isLoading = false;
    }
    customSpinnerHandler(event){
        this.isLoading = event.detail.isLoading;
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
}