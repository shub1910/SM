import { LightningElement,api,track,wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import {CloseActionScreenEvent} from "lightning/actions";
import {ShowToastEvent} from 'lightning/platformShowToastEvent';
import getCriteriaBasedMilestones from '@salesforce/apex/PaymentPlanModificationsController.getCriteriaBasedMilestones';
import discountCheckHandler from '@salesforce/apex/InventoryBookingController.discountCheckHandler';
import getSelectedMilestonesArabicName from '@salesforce/apex/PaymentPlanModificationsController.getSelectedMilestonesArabicName';
import getPaymentPlanLineItems from '@salesforce/apex/PaymentPlanModificationsController.getPaymentPlanLineItemsOnLoad';
import getPaymentPlanLineItemsTwo from '@salesforce/apex/PaymentPlanModificationsController.getPaymentPlanLineItemsOnRefresh';
import updatePaymentLineItem from '@salesforce/apex/PaymentPlanModificationsController.updatePaymentLineItem';
import reSubmitForApprovalHandler from '@salesforce/apex/PaymentPlanModificationsController.reSubmitForApprovalHandler';
import getListOfBuildingPlansForSelectedBooking from '@salesforce/apex/PaymentPlanModificationsController.getListOfBuildingPlansForSelectedBooking';
import getScheduledPaymentPlans from '@salesforce/apex/InventoryBookingController.getScheduledPaymentPlans';
import submitForApproval from '@salesforce/apex/PaymentPlanModificationsController.submitForApproval';
import { refreshApex } from '@salesforce/apex';
import { CurrentPageReference } from 'lightning/navigation';
import { fireEvent } from 'c/pubsub';
import { loadStyle } from 'lightning/platformResourceLoader';
import customStyles from '@salesforce/resourceUrl/customStyles';
export default class SelectedPaymentPlanModificationsAtSalesBooking extends NavigationMixin(LightningElement) {

    @wire(CurrentPageReference) pageRef;
    @api recordId;
    @track noRecordsFound = false;
    @track scheduledPP = [];
    @track isChangedPaymentPlan = false;
    @api inventoryId; // needs to
    @api selectedSppLineItems = [];
    @api unitPrice = 0;
    @api discountPercentage = 0;
    @track isLoading = false;
    @track isApplyDisabled = true;
    @track isAppliedDLD = false;
    @track discountPrice = 0;
    @track emptyPPRecordToBeAdd = [];
    @track displayPreview = false;
    @track isRequestForCorrection = false;
    changeList=[]//added by navneet
    @track bookedUnitList = [];
    @track previewTableHeaders = ['Name','Unit Price','Other Charges','Reg Fee','Discount Amount','Selling Price','Net Amount','Project Name','Token Amount','Apply Discount in %'];//,'Apply Discount in %'
    @track scheduledPPHeaderLevelHeaders = ['Installment','Event Types','Date','Percent','Payment Milestone','Milestone Arabic'];
    @track parameter;
    @track percentSum = 0;
    @track amendChecked = true;
    @track changePlanChecked = false;
    @track isDisplayPPLITable = false;
    @track listOfPaymentPlans = [];
    @track invoiceGeneratedFound = false;
    @wire(getPaymentPlanLineItems, {salesBookingID: '$recordId'}) 
    PaymentPlanLineItems(par) {
        this.isLoading = true;
        this.parameter = par;
        let {error, data} = par;
        if(data){
            this.bookedUnitList = [];
            console.log('data ==> ' , JSON.stringify(data));
            if(data.scheduledPPForSelectedPaymentPlanWrapper.length > 0){
                this.noRecordsFound = false
                this.scheduledPP = data.scheduledPPForSelectedPaymentPlanWrapper;
                this.emptyPPRecordToBeAdd = data.scheduledPPForSelectedPaymentPlanWrapper[0];
                this.percentSum = 0;
                this.sumOfPercentage();
                this.isDisplayPPLITable = true;
                this.scheduledPP.filter((pp) =>{
                    if(pp.isInvoiceGenerated){
                        this.invoiceGeneratedFound = true;
                    }
                })
                console.log('this.isDisplayPPLITable inside wire ==> ' + this.isDisplayPPLITable);
            }else{
                this.noRecordsFound = true;
            }
            if(data.bookedUnitWrapper.length > 0){
                this.displayPreview = true;
                this.bookedUnitList = data.bookedUnitWrapper;
            }
            console.log('this.bookedUnitList ==> ' , JSON.stringify(this.bookedUnitList));
            this.isRequestForCorrection = data.isRequestForCorrection;
            console.log('data.scheduledPPForSelectedPaymentPlanWrapper stringify ==> ', JSON.stringify(data.scheduledPPForSelectedPaymentPlanWrapper));
            
            this.isLoading = false;
            
            
           
            
        }else if(error) {
            console.log('error ===> ' , JSON.stringify(error));
            this.error = error ;
            this.isLoading = false;
            this.showToast('error', error, 'error');
                
        }
    }
    connectedCallback() {
        loadStyle(this, customStyles)
            .then(() => {
                console.log('Styles loaded successfully');
            })
            .catch(error => {
                console.error('Error loading styles', error);
            });
    }
    sumOfPercentage(){
        this.scheduledPP.forEach((paymentPlan) =>{
            this.percentSum += (paymentPlan.SPPercent != undefined && paymentPlan.SPPercent != '') ? parseFloat(paymentPlan.SPPercent) : 0.0;
        });
        this.percentSum = parseFloat(this.percentSum.toPrecision(4));
        console.log('percent sum deciml ',Math.round(this.percentSum * 100) / 100);
        console.log('percent sum deciml precision ',parseFloat(this.percentSum.toPrecision(4)));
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
    async radioChangeHandler(event){
        this.isLoading = true;
        this.invoiceGeneratedFound = false;
        this.amendChecked = (event.currentTarget.dataset.id.includes('AmendPlan')) ? true : false;
        this.changePlanChecked = (event.currentTarget.dataset.id.includes('ChangePlan')) ? true : false;
        if(this.amendChecked){
            this.handleRefresh();
            //this.isDisplayPPLITable = true;
        }
        if(this.changePlanChecked){
            this.isLoading = true;
            this.listOfPaymentPlans = await getListOfBuildingPlansForSelectedBooking({salesBookingId : this.recordId});
            this.isDisplayPPLITable = false;
            this.isLoading = false;
        }
    }
    async handleRefresh() {
        try {
            const result = await getPaymentPlanLineItemsTwo({ salesBookingID: this.recordId });
            
            if (result.scheduledPPForSelectedPaymentPlanWrapper.length > 0) {
                this.noRecordsFound = false;
                this.scheduledPP = result.scheduledPPForSelectedPaymentPlanWrapper;
                this.emptyPPRecordToBeAdd = result.scheduledPPForSelectedPaymentPlanWrapper[0];
                this.percentSum = 0;
                this.sumOfPercentage();
                this.isDisplayPPLITable = true;
                //this.invoiceGeneratedFound = this.scheduledPP.some(pp => pp.isInvoiceGenerated);
                
                console.log('this.isDisplayPPLITable inside wire ==> ' + this.isDisplayPPLITable);
            } else {
                this.noRecordsFound = true;
            }
        } catch (error) {
            this.isLoading = false;
            console.log('error ==> ', error);
        } finally {
            console.log('inside finally');
            this.isLoading = false;
        }
    }
    
    @track selectedPPId = '';
    paymentPlanChangeHanler(event){
        console.log('selected payment plan ==> ' , event.target.value);
        this.selectedPPId = event.target.value;
        this.isLoading = true;
        getScheduledPaymentPlans({paymentPlanId : this.selectedPPId}).then(result =>{
            console.log('result is ==> ' , JSON.stringify(result));
            if(result.length > 0){
                this.noRecordsFound = false
                this.scheduledPP = result;
                this.emptyPPRecordToBeAdd = result[0];
                this.percentSum = 0;
                this.sumOfPercentage();
                this.isDisplayPPLITable = true;
                this.preparePPLIData();
                console.log('this.isDisplayPPLITable inside wire ==> ' + this.isDisplayPPLITable);
            }else{
                this.noRecordsFound = true;
            }
            this.isLoading = false;
        }).catch(error =>{
            console.log('error ==> ' , error);
            this.isLoading = false;
        })
    }
    preparePPLIData(){
        try{
            this.scheduledPP = JSON.parse(JSON.stringify(this.scheduledPP));
            var currentDate = null;
            this.scheduledPP.filter((paymentPlan) =>{
                paymentPlan.listOfMileStones.filter((ms) =>{
                    if(paymentPlan.SPPayment_Milestone == ms.value && ms.label.includes('Immediate')){
                        paymentPlan.SPDate = (paymentPlan.SPDate != null && paymentPlan.SPDate != '') ? paymentPlan.SPDate : this.getCurrentDateFormatted();
                        currentDate = paymentPlan.SPDate;
                    }
                    if(paymentPlan.isMonthlyInstallmentPlan){
                        if(paymentPlan.SPPayment_Milestone == ms.value && ms.label.includes('Due On')){
                            paymentPlan.SPDate = (currentDate == null) ? this.getCurrentDateFormatted() : this.getDateFormattedForDueDate(currentDate);
                            currentDate = paymentPlan.SPDate;
                        }
                    }
                })
            })
        }catch(error){
            console.log('error in preparePPLIData ==> ' , error.message);
        }
    }
    getDateFormattedForDueDate(passedDate){
        // Define month names array
        var monthNames = ["January", "February", "March", "April", "May", "June",
                          "July", "August", "September", "October", "November", "December"];
    
        // Get current date
        var currentDate = new Date(passedDate);
        
        // Get day, month, and year
        var day = currentDate.getDate()+1;
        var monthIndex = currentDate.getMonth()+1;
        var year = currentDate.getFullYear();
        // Format the date
        var indMonths = (!monthNames.includes(monthNames[monthIndex])) ? monthNames[0] : monthNames[monthIndex];
        year = (!monthNames.includes(monthNames[monthIndex])) ? year + 1 : year;
        var formattedDate = day + ' ' + indMonths +' ' + year;
        return  this.formatDateToYYYYMMDD(formattedDate);//Date.parse(formattedDate);
    }
    //formatted date function
    getCurrentDateFormatted() {
        // Define month names array
        var monthNames = ["January", "February", "March", "April", "May", "June",
                          "July", "August", "September", "October", "November", "December"];
    
        // Get current date
        var currentDate = new Date();
    
        // Get day, month, and year
        var day = currentDate.getDate()+1;
        var monthIndex = currentDate.getMonth();
        var year = currentDate.getFullYear();
    
        // Format the date
        var formattedDate = day + ' ' + monthNames[monthIndex] + ' ' + year;
    
        return  this.formatDateToYYYYMMDD(formattedDate);//Date.parse(formattedDate);
    }
    formatDateToYYYYMMDD(dateString) {
        // Define month names array
        var monthNames = ["January", "February", "March", "April", "May", "June",
                          "July", "August", "September", "October", "November", "December"];
    
        // Split the date string into day, month, and year
        var parts = dateString.split(' ');
        var day = parseInt(parts[0], 10); // Convert day to integer
        var monthIndex = monthNames.indexOf(parts[1]); // Get the index of the month name
        var year = parseInt(parts[2], 10); // Convert year to integer
    
        // Create a new Date object
        var dateObject = new Date(year, monthIndex, day);
    
        // Format the date as YYYY-MM-DD
        var formattedDate = dateObject.toISOString().split('T')[0];
    
        return formattedDate;
    }
    handleTokenAmountChange(event){
        console.log('event.currentTarget.dataset.id ==> ' , event.currentTarget.dataset.id , 'parseInt(event.target.value) ==> ', parseInt(event.target.value));
        try{
            var tempUnitList = [];
            this.bookedUnitList.filter((unit) => {
                var data = {...unit};
                if(data.selectedUnit.Id == event.currentTarget.dataset.id){
                    data.newTokenAmount = parseInt(event.target.value);
                }
                tempUnitList.push(data);
            });
            this.bookedUnitList = [];
            this.bookedUnitList = [...tempUnitList];
            console.log('this.proceedSelectedInventoryData after update => ', JSON.stringify(this.bookedUnitList));
        }catch(error){
            console.log('error ==> ', error.message);
        }
        
    }
    handleApplyDiscountTypeChangeHandler(event){
        this.bookedUnitList = JSON.parse(JSON.stringify(this.bookedUnitList));
        this.bookedUnitList.filter((data) =>{
            if(data.selectedUnit.Id == event.currentTarget.dataset.id){
                data.discountTypeDefaultValue = event.target.value;
                if(data.discountTypeDefaultValue.includes('Percentage') && (data.discountPercentAndAmountValue != null && data.discountPercentAndAmountValue != '' && data.discountPercentAndAmountValue != undefined && data.discountPercentAndAmountValue > 100)){
                    this.showToast('error','discount percentage cannot be more than 100', 'error');
                    data.selectedUnit.Discount__c = 0//(data.discountTypeDefaultValue.includes('Percentage')) ? event.target.value : this.convertAmountToPercentage(parseFloat(event.target.value),data.selectedUnit.Unit_Price_Number__c);
                    data.isApplyBtnDisabled = true;
                }else if(!data.discountTypeDefaultValue.includes('Percentage') && (data.discountPercentAndAmountValue != null && data.discountPercentAndAmountValue != '' && data.discountPercentAndAmountValue != undefined && data.discountPercentAndAmountValue > data.selectedUnit.Unit_Price_Number__c)){
                    var errMsg  = 'discount amount cannot be more than unit price('+data.selectedUnit.Unit_Price_Number__c+').';
                    this.showToast('error',errMsg, 'error');
                    data.selectedUnit.Discount__c = 0//(data.discountTypeDefaultValue.includes('Percentage')) ? event.target.value : this.convertAmountToPercentage(parseFloat(event.target.value),data.selectedUnit.Unit_Price_Number__c);
                    data.isApplyBtnDisabled = true;
                }else{
                    data.selectedUnit.Discount__c = (data.discountTypeDefaultValue.includes('Percentage')) ? data.discountPercentAndAmountValue : this.convertAmountToPercentage(parseFloat(data.discountPercentAndAmountValue),data.selectedUnit.Unit_Price_Number__c);
                    data.isApplyBtnDisabled = false;
                }
            }
        });
        console.log('this.displaySelectedInventories ==> ' , JSON.stringify(this.bookedUnitList));
    }
    convertAmountToPercentage(amount,unitPrice){
        return parseFloat((amount/unitPrice) * 100);
    }
    handleApplyDiscountChange(event){
        console.log('inventory id is => ', event.currentTarget.dataset.id , 'dicount percentage is ==> ' , event.target.value);
        this.bookedUnitList = JSON.parse(JSON.stringify(this.bookedUnitList));
        this.bookedUnitList.filter((data) =>{
            if(data.selectedUnit.Id == event.currentTarget.dataset.id){
                if(event.target.value != '' && parseFloat(event.target.value) > 0){
                    if(data.discountTypeDefaultValue.includes('Percentage') && event.target.value > 100){
                        this.showToast('error','discount percentage cannot be more than 100', 'error');
                        data.discountPercentAndAmountValue = event.target.value//parseFloat(event.target.value);
                        data.selectedUnit.Discount__c = 0//(data.discountTypeDefaultValue.includes('Percentage')) ? event.target.value : this.convertAmountToPercentage(parseFloat(event.target.value),data.selectedUnit.Unit_Price_Number__c);
                        data.isApplyBtnDisabled = true;
                    }else if(!data.discountTypeDefaultValue.includes('Percentage') && event.target.value > data.selectedUnit.Unit_Price_Number__c){
                        var errMsg  = 'discount amount cannot be more than unit price('+data.selectedUnit.Unit_Price_Number__c+').';
                        this.showToast('error',errMsg, 'error');
                        data.discountPercentAndAmountValue = event.target.value//parseFloat(event.target.value);
                        data.selectedUnit.Discount__c = 0//(data.discountTypeDefaultValue.includes('Percentage')) ? event.target.value : this.convertAmountToPercentage(parseFloat(event.target.value),data.selectedUnit.Unit_Price_Number__c);
                        data.isApplyBtnDisabled = true;
                    }else{
                        data.discountPercentAndAmountValue = parseFloat(event.target.value);
                        data.selectedUnit.Discount__c = (data.discountTypeDefaultValue.includes('Percentage')) ? event.target.value : this.convertAmountToPercentage(parseFloat(event.target.value),data.selectedUnit.Unit_Price_Number__c);
                        data.isApplyBtnDisabled = false;
                    }
                }else if(event.target.value != '' && parseFloat(event.target.value) < 0){
                    this.showToast('error','Invalid value', 'error');
                    data.discountPercentAndAmountValue = event.target.value//parseFloat(event.target.value);
                    data.selectedUnit.Discount__c = 0//(data.discountTypeDefaultValue.includes('Percentage')) ? event.target.value : this.convertAmountToPercentage(parseFloat(event.target.value),data.selectedInventory.Unit_Price_Number__c);
                    data.isApplyBtnDisabled = true;
                }
            }
        })
        console.log('this.displaySelectedInventories after discount amount entered ==> ' , JSON.stringify(this.bookedUnitList));
    }
    discountApplyHandler(event){
        console.log('discount applied inventory id is ==> ' , event.currentTarget.dataset.id);
        //this.isLoading = true;
        var tempObjList = [];
        this.bookedUnitList.filter((data) =>{
            var tempObj = {...data};
            
            if(data.selectedUnit.Id == event.currentTarget.dataset.id){
                console.log('applied discount is ==> ', data.selectedUnit.Discount__c , 'data.selectedUnit inventory is ==> ', data.selectedUnit.Inventory__c);
                if(parseFloat(data.selectedUnit.Discount__c) <= 0){
                    let elm = this.template.querySelectorAll('.discountClass')[index];
                    elm.setCustomValidity('Please enter a valid amount.');
                    elm.reportValidity();
                    elm.scrollIntoView({ behavior: 'smooth', block: 'start' }); 
                }else{
                    this.showToast('success','Discount Applied', 'success');
                    tempObj.discountAmount = (tempObj.selectedUnit.Unit_Price_Number__c * parseFloat(tempObj.selectedUnit.Discount__c))/100;
                    tempObj.sellingPrice = tempObj.selectedUnit.Unit_Price_Number__c - tempObj.discountAmount;
                    tempObj.netAmount = this.calulateNetAmountWithDiscountedOtherCharges(tempObj);//tempObj.sellingPrice + tempObj.otherCharges;
                    tempObj.isDiscountApplied = true;
                }
            }
            tempObjList.push(tempObj);
        }); 
        this.bookedUnitList = [];
        this.bookedUnitList = [...tempObjList];
        console.log('after discount apply ==> this.bookedUnitList ==> ' , JSON.stringify(this.bookedUnitList));
    }
    calulateNetAmountWithDiscountedOtherCharges(data){
        console.log('data =====> ' , JSON.stringify(data));
        var totalOtherCharges = 0;
        try{
            if(data.listOfOtherCharges != null && data.listOfOtherCharges != undefined){
                data.listOfOtherCharges.filter((oc) =>{
                    if(oc.chargesType.includes('Percentage')){
                        oc.chargesAmount = (oc.chargesPercentageRate != 0) ? (oc.chargesPercentageRate * data.sellingPrice)/100 : oc.chargesAmount;
                        oc.chargesAmount += (oc.chargesVatRate != 0) ? (oc.chargesAmount * oc.chargesVatRate)/100 : oc.chargesAmount;
                    }
                    if(!oc.chargesName.includes('Registration Fees')){
                        totalOtherCharges += oc.chargesAmount;
                    }
                    if(oc.chargesName.includes('Registration Fees')){
                        data.regisFeesPercentage = oc.chargesPercentageRate;
                        data.regFeesVatRate = oc.chargesVatRate;
                    }
                })
                data.otherCharges = totalOtherCharges;
            }
            
            if(data.regisFeesPercentage != null && data.regisFeesPercentage > 0){
                data.regisFees = (data.regisFeesPercentage * data.sellingPrice)/100;
                data.regFeesWithVatRate =  (data.regFeesVatRate != null && data.regFeesVatRate != 0) ? data.regisFees + (data.regisFees * data.regFeesVatRate)/100 : data.regisFees;
            }
            if(data.vatRate != null && data.vatRate > 0){
                data.vatAmount = (data.sellingPrice * data.vatRate)/100;
            }
            console.log('data after charges prepared=====> ' , JSON.stringify(data));
            return data.sellingPrice + data.otherCharges + data.regFeesWithVatRate + data.vatAmount;
        }catch(error){console.log('error ==>' , error.message)}
        
    }
    schedulePPLineItemsChangeHandler(event){
        console.log('this.isChangedPaymentPlan before=>', this.isChangedPaymentPlan);
        console.log('name =>', event.target.name , ' value => ', event.target.value , ' index => ', event.currentTarget.dataset.id);
        if(event.target.name != 'date'){
            this.isChangedPaymentPlan = true;
        }
        console.log('this.isChangedPaymentPlan =>', this.isChangedPaymentPlan);
        var tempScheduledPPList = [...this.scheduledPP];
        tempScheduledPPList.filter((paymentPlan) => {
            if(paymentPlan.index == event.currentTarget.dataset.id){
                if(event.target.name == 'percentage'){
                    console.log('inside first if ',event.target.value);
                    paymentPlan.SPPercent =  (event.target.value != undefined && event.target.value != '') ? parseFloat(event.target.value) : 0;
                    this.percentSum = 0;
                    this.sumOfPercentage();
                }
                if(event.target.name == 'date'){
                    paymentPlan.SPDate = event.target.value;
                    this.preparingDueOnDatesBasedOnCurrentDateSelected(paymentPlan);
                }else if(event.target.name == 'percentage'){
                    console.log('inside second if ',event.target.value);
                    //console.log('inside second if 2 decimals ',event.target.value.toFixed(2));
                    return paymentPlan.SPPercent = event.target.value , paymentPlan.percentAmount = (parseInt(this.unitPrice) * parseInt(event.target.value)/100),paymentPlan.amountAfterDiscount = (parseInt(this.discountPrice) * parseInt(event.target.value)/100), paymentPlan
                }else if(event.target.name == 'milestone'){
                    this.isLoading = true;
                    paymentPlan.SPPayment_Milestone = event.target.value;
                    getSelectedMilestonesArabicName({selectedMilestoneId : event.target.value}).then(result =>{
                        console.log('result => ' , result);
                        paymentPlan.MilestoneArabicName = result;
                        this.isLoading = false;
                    }).catch(error =>{
                        this.isLoading = false;
                        console.log('error => ', error);
                    });
                }else if(event.target.name == 'DueType'){
                    console.log('event.target.name =>', event.target.name);
                    this.isLoading = true;
                    paymentPlan.DueType = event.target.value;
                    getCriteriaBasedMilestones({selectedCriteria : event.target.value}).then(result =>{
                        this.isLoading = false;
                        paymentPlan.listOfMileStones = result;
                        paymentPlan.SPPayment_Milestone = '';
                    }).catch(error =>{
                        this.isLoading = false; 
                        console.log('error ==> ', error.message);
                    })
                    
                }
            }else{
                return paymentPlan
            } 
        });
        this.scheduledPP = [...tempScheduledPPList];
        console.log('this.scheduledPP after change => ', JSON.stringify(this.scheduledPP));
    }
    preparingDueOnDatesBasedOnCurrentDateSelected(paymentPlan){
        console.log('preparingDueOnDatesBasedOnCurrentDateSelected ==> ' , JSON.stringify(paymentPlan));
        var currentDate = paymentPlan.SPDate;
        try{
            paymentPlan.listOfMileStones.filter((milestones) =>{
                if(paymentPlan.SPPayment_Milestone == milestones.value){
                    if(milestones.label.includes('Due On')){
                        for(var i=paymentPlan.index ; i<this.scheduledPP.length;i++){
                            if(this.scheduledPP[i].SPPayment_Milestone == milestones.value){
                                this.scheduledPP[i].SPDate = this.getDateFormattedForDueDate(currentDate);
                                currentDate = this.scheduledPP[i].SPDate;
                            }
                        }
                    }
                }
            })
        }catch(error){
            console.log('error ==>' , error.message);
        }
    }
    getSelectedMilestonesArabicName(recordId){
        getSelectedMilestonesArabicName({selectedMilestoneId : recordId}).then(result =>{
             console.log('result => ' , result);
             this.isLoading = false;
             return result;
         }).catch(error =>{this.isLoading = false;console.log('error => ', error);});
         
    }

    discountChangeHandler(event){
        this.discountPercentage = (event.target.value != '') ? event.target.value : 0;
        console.log('this.discountPercentage ==> ', this.discountPercentage);
        this.isApplyDisabled = (this.discountPercentage != '' && this.discountPercentage != null && this.discountPercentage != 0) ? false : true;
        this.discountPrice = this.unitPrice;
        this.discountPrice = (this.discountPercentage != '') ? this.discountPrice - (this.discountPrice * event.target.value)/100 : this.unitPrice;
        console.log('this.discountPrice ==> ' , this.discountPrice);
        
    }
    
    closeHandler(){
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    //added by Shoeb
    addNewScheduleItem(){
        console.log('this.scheduledPP[this.scheduledPP.length] ==> ', JSON.stringify(this.scheduledPP[this.scheduledPP.length - 1]));
        var newScheduleItem = {};
        if(this.scheduledPP.length > 0){
            newScheduleItem.index = this.scheduledPP.length+1;
            newScheduleItem.SPName = (this.scheduledPP.length > 9) ? 'I00'+ (this.scheduledPP.length) : 'I000'+ (this.scheduledPP.length);
            newScheduleItem.isDisabled = false;
            newScheduleItem.SPDate = this.scheduledPP[this.scheduledPP.length - 1].SPDate;
            newScheduleItem.SPPercent = this.scheduledPP[this.scheduledPP.length - 1].SPPercent;
        // newScheduleItem.percentAmount = this.scheduledPP[this.scheduledPP.length - 1].percentAmount;
            newScheduleItem.amountAfterDiscount = this.scheduledPP[this.scheduledPP.length - 1].amountAfterDiscount;
            newScheduleItem.listOfMileStones = this.scheduledPP[this.scheduledPP.length - 1].listOfMileStones;
            newScheduleItem.listOfDueTypes = this.scheduledPP[this.scheduledPP.length - 1].listOfDueTypes;
          //  newScheduleItem.SPPayment_Milestone = this.scheduledPP[this.scheduledPP.length - 1].SPPayment_Milestone;
            newScheduleItem.DueType = this.scheduledPP[this.scheduledPP.length - 1].DueType;
            newScheduleItem.milestoneDays = this.scheduledPP[this.scheduledPP.length - 1].milestoneDays;
        //    newScheduleItem.MilestoneArabicName = this.scheduledPP[this.scheduledPP.length - 1].MilestoneArabicName;
            console.log('newScheduleItem ==> ', JSON.stringify(newScheduleItem));
        }else{
            
            newScheduleItem.index = 1;
            newScheduleItem.SPName = 'DP';
            newScheduleItem.isDisabled = false;
            newScheduleItem.SPDate = this.emptyPPRecordToBeAdd.SPDate;
            newScheduleItem.SPPercent = this.emptyPPRecordToBeAdd.SPPercent;
        // newScheduleItem.percentAmount = this.scheduledPP[this.scheduledPP.length - 1].percentAmount;
            newScheduleItem.amountAfterDiscount = this.emptyPPRecordToBeAdd.amountAfterDiscount;
            newScheduleItem.listOfMileStones = this.emptyPPRecordToBeAdd.listOfMileStones;
            newScheduleItem.listOfDueTypes = this.emptyPPRecordToBeAdd.listOfDueTypes;
           // newScheduleItem.SPPayment_Milestone = this.emptyPPRecordToBeAdd.SPPayment_Milestone;
            newScheduleItem.DueType = this.emptyPPRecordToBeAdd.DueType;
            newScheduleItem.milestoneDays = this.emptyPPRecordToBeAdd.milestoneDays;
         //   newScheduleItem.MilestoneArabicName = this.emptyPPRecordToBeAdd.MilestoneArabicName;
        }
        
        this.scheduledPP = this.scheduledPP.concat(newScheduleItem);
        this.noRecordsFound = this.scheduledPP.length > 0 ? false : true;
        this.isChangedPaymentPlan = true;
        this.percentSum = 0;
        this.sumOfPercentage();
    }

    
    removescheduledPlanHandler(event){
        
        try{
            this.isLoading = true;
            console.log('index is => ', event.currentTarget.dataset.id);
            this.scheduledPP = this.removeObjectFromListfunction(this.scheduledPP , 'index' , parseInt(event.currentTarget.dataset.id));
            this.isChangedPaymentPlan = true;
            this.percentSum = 0;
            this.sumOfPercentage();
           // this.preparePPLIData();
        }catch(error){
            console.log('error at removescheduledPlanHandler ==> ' , error.message);
            this.isLoading = false;
        }finally{
            console.log('inside finally this.isLoading==> ' , this.isLoading);
            this.isLoading = false;
        }
        
    }

    removeObjectFromListfunction(arr, attr, value){
        arr = JSON.parse(JSON.stringify(arr));
        var index = arr.length;
        var i = arr.length;
        while(i--){
            try{
                if( arr[i] 
                    && arr[i].hasOwnProperty(attr) 
                    && (arguments.length > 2 && arr[i][attr] === value ) ){ 
            
                    arr.splice(i,1);
            
                }else{
                        let tempInd = --index;
                        arr[i].index = tempInd;
                        arr[i].SPName = (tempInd == 1) ? 'DP' : (tempInd > 10) ? 'I00'+ (tempInd-1) : 'I000'+ (tempInd-1);
                }
            }catch(error){
                console.log('error ==> ' , error.message);
            }
           
        }
        return arr;
    }
    

    editscheduledPlanHandler(event){
       try{
            var tempSPPList = [];
            this.scheduledPP.filter((paymentPlan) => {
                console.log('paymentPlan.index ==> ', paymentPlan.index ,'isDisabled type of ==> ', typeof paymentPlan.isDisabled ,' paymentPlan ==> ', JSON.stringify(paymentPlan));
                let tempObj = {...paymentPlan};
                if(tempObj.index == event.currentTarget.dataset.id){
                    console.log('aggregatedPaymentLineItemId ==> ' , event.currentTarget.dataset.id , '')
                    tempObj.isDisabled = false;
                }

                tempSPPList.push(tempObj);
            });
            console.log('tempSPPList ==> ', JSON.stringify(tempSPPList));
            this.scheduledPP = [];
            this.scheduledPP = tempSPPList;
        }catch(error){
                console.log('error 33 ==> ', error.message);
        }
    }
    proceedScheduledPlan(){
        this.proceedScheduledPlanHandler(false,false);
    }
    proceedScheduledPlanHandler(flag,isResubmit){
        var passedArray = [];
        var percentageCounter = 0;
        let aggPaymentIDs=[]
        this.scheduledPP.filter((spplineItem) =>{
            let tempPercentageCounter = (spplineItem.SPPercent != null && spplineItem.SPPercent != undefined && spplineItem.SPPercent != '') ? parseFloat(spplineItem.SPPercent) : 0;
            percentageCounter += parseFloat(tempPercentageCounter);
            console.log('percentageCounter ==> ' ,  percentageCounter , ' spplineItem.SPPercent ==> ' ,  spplineItem.SPPercent);
        })
        percentageCounter = parseFloat(percentageCounter.toPrecision(4));
        if(percentageCounter != 100){
            this.showToast('error','Percentage sum must equal 100.', 'error');
        }else if(this.scheduledPP.length > 0){
            var isErrorDetected = false;
            try{
                var paymentPlanList = [];
                this.scheduledPP.filter((paymentPlanObj) => {
                    //checking date field required bases on the on or before milestone
                    var paymentPlan = {...paymentPlanObj};
                    paymentPlan.listOfMileStones.filter((milestones) =>{
                        if((milestones.label.includes('On or Before') || milestones.label.includes('Immediate')) && (paymentPlan.SPPayment_Milestone == milestones.value) && (paymentPlan.SPDate == '' || paymentPlan.SPDate == undefined || paymentPlan.SPDate == null)){
                            console.log('on or before or immediate detected ==> ' , milestones.label);
                            paymentPlan.isDisabled = false;
                            let elm = this.template.querySelectorAll('.spDateClass')[paymentPlan.index-1];
                            elm.setCustomValidity('Date field is required');
                            elm.reportValidity();
                            isErrorDetected = true;
                            this.remarksModal = false;
                        }
                    });
                    //checking date field required based on the Date based due type
                    console.log('paymentPlan.DueType ==> ' , paymentPlan.DueType);
                    if(paymentPlan.DueType == undefined){
                        paymentPlan.isDisabled = false;
                        let elm = this.template.querySelectorAll('.spDueType')[paymentPlan.index-1];
                            elm.setCustomValidity('Due Type is required');
                            elm.reportValidity();
                            isErrorDetected = true;
                            this.remarksModal = false;
                    }else{
                        //  paymentPlan.isDisabled = true;
                        let elm = this.template.querySelectorAll('.spDueType')[paymentPlan.index-1];
                        elm.setCustomValidity('');
                        elm.reportValidity();
                        //   isErrorDetected = false;
                    }
                    //checking milestone should not be blank
                    console.log('paymentPlan.SPPayment_Milestone ==> ' , paymentPlan.SPPayment_Milestone);
                    if(paymentPlan.SPPayment_Milestone == undefined || paymentPlan.SPPayment_Milestone == '' || paymentPlan.SPPayment_Milestone == null){
                        paymentPlan.isDisabled = false;
                        let elm = this.template.querySelectorAll('.spMilestone')[paymentPlan.index-1];
                            elm.setCustomValidity('Milestone is required');
                            elm.reportValidity();
                            isErrorDetected = true;
                            this.remarksModal = false;
                    }else{
                        let elm = this.template.querySelectorAll('.spMilestone')[paymentPlan.index-1];
                            elm.setCustomValidity('');
                            elm.reportValidity();
                        //    isErrorDetected = false;
                    }
                    /* if(paymentPlan.SPDate != '' && paymentPlan.SPDate != undefined && paymentPlan.SPDate != null){
                        console.log('date type ==> ' , typeof paymentPlan.SPDate);
                        const tempDate = new Date(paymentPlan.SPDate);
                        const currentDate = new Date();
                        const firstYear = tempDate.getFullYear();
                        const firstMonth = tempDate.getMonth();
                        const firstDay = tempDate.getDate();
                        const secondYear = currentDate.getFullYear();
                        const secondMonth = currentDate.getMonth();
                        const secondDay = currentDate.getDate();
                        console.log('tempDate ==> ', tempDate);
                        if(firstYear < secondYear || (firstYear === secondYear && firstMonth < secondMonth) || (firstYear === secondYear && firstMonth === secondMonth && firstDay < secondDay)){
                            console.log('less date detected');
                            paymentPlan.isDisabled = false;
                            let elm = this.template.querySelectorAll('.spDateClass')[paymentPlan.index-1];
                            elm.setCustomValidity('Please select a date that is not in the past');
                            elm.reportValidity();
                            isErrorDetected = true;
                            this.remarksModal = false;
                        }else{
                            let elm = this.template.querySelectorAll('.spDateClass')[paymentPlan.index-1];
                            elm.setCustomValidity('');
                            elm.reportValidity();
                        }
                
                    } */
                    console.log('isErrorDetected =====> ', isErrorDetected);
                    if(!isErrorDetected){
                        paymentPlan.isDisabled = true;
                    }
                    paymentPlanList.push(paymentPlan);
                });
                this.scheduledPP = [...paymentPlanList];
                //start of chage 
                if (!isErrorDetected && !flag) {
                    this.isLoading = true;
                    updatePaymentLineItem({
                        updatedPaymentPlanLineItems: this.scheduledPP,
                        salesbookingId: this.recordId,
                        updatedUnitList: this.bookedUnitList,
                        isChangePaymentPlan: this.isChangedPaymentPlan,
                        isAmendPlan: this.amendChecked,
                        selectedPPId: this.selectedPPId
                    })
                    .then(result => {
                        if (result === 'success') {
                            // Submit for approval after successful update
                            return submitForApproval({
                                salesBookingId: this.recordId,
                                remarks: 'Payment Plan Amendment'
                            });
                        }
                        return Promise.reject(new Error('Failed to update payment line items'));
                    })
                    .then(approvalResult => {
                        if (approvalResult === 'success') {
                            this.showToast('', 'Payment plan updated and submitted for approval successfully', 'success');
                        } else {
                            this.showToast('error', 'Failed to submit for approval', 'error');
                        }
                        fireEvent(this.pageRef, 'refreshmanageapproval', true);
                        this.dispatchEvent(new CloseActionScreenEvent());
                        return refreshApex(this.parameter);
                    })
                    .catch(error => {
                        this.showToast('error', error.body?.message || 'Error processing request', 'error');
                        console.error('Error:', error);
                    })
                    .finally(() => {
                        this.isLoading = false;
                    });
                }//end of chage 
                if(!isErrorDetected && flag){
                    this.remarksModal = true;
                    console.log('resubmit if called');
                }
                if(!isErrorDetected && !flag && isResubmit){
                    console.log('submit for approval is called');
                    //this.isLoading = true;
                    var tempRec = true;
                    this.isLoading = true;
                   // fireEvent(this.pageRef, 'refreshmanageapproval', tempRec);
                    reSubmitForApprovalHandler({correctionValue : this.correctionValue , salesbookingId : this.recordId}).then(result=>{
                        if(result == 'success'){
                            console.log('success');
                            this.showToast('','payment plan resubmitted for approval successfully', 'success');
                        }else{
                            console.log('inside error');
                        }
                        console.log('outside if else');
                        this.remarksModal = false;
                        this.dispatchEvent(new CloseActionScreenEvent());
                        refreshApex(this.parameter);
                        this.isLoading = false;
                        fireEvent(this.pageRef, 'refreshManageApproval', true);
                    }).catch(error=>{
                        console.log('inside catch error' , JSON.stringify(error));
                        this.showToast('error',error.body.message,'error');
                        this.isLoading = false;
                    })
                }
            }catch(error){
                console.log('error ==> ', JSON.stringify(error));
            }
            
            
        }
    }
    @track remarksModal = false;
    @track correctionValue = '';
    @track resubmitForApprovalFlag = false;
    correctionRemarksHandler(event){
        this.correctionValue = event.target.value;
        let correctionRemarksCmp = this.template.querySelector(".correction");
        correctionRemarksCmp.setCustomValidity("");
        correctionRemarksCmp.reportValidity();
    }
    resubmitForApproval(){
        
        this.proceedScheduledPlanHandler(true,true);
    }
    finalCorrectionHandler(){
        let correctionRemarksCmp = this.template.querySelector(".correction");
        if (this.correctionValue == '') {
            correctionRemarksCmp.setCustomValidity("Remarks is required.");
        }else{
            correctionRemarksCmp.setCustomValidity("");
            this.remarksModal = false;
            this.proceedScheduledPlanHandler(false,true);
            //this.closeHandler();
            //this.submitForApproveORReject(this.recordId , 'Correction' , this.correctionValue);
        }
        correctionRemarksCmp.reportValidity();
    }
    remarkCloseHandler(){
        this.remarksModal = false;
    }
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title,message,variant,mode : 'dismissible'})
        );
    }

    
}