import { LightningElement,api,track} from 'lwc';
import getAggregatedPaymentLineItems from '@salesforce/apex/createSRForAOPTController.getAggregatedPaymentLineItems';
import getSelectedMilestonesArabicName from '@salesforce/apex/PaymentPlanModificationsController.getSelectedMilestonesArabicName';
import getCriteriaBasedMilestones from '@salesforce/apex/PaymentPlanModificationsController.getCriteriaBasedMilestones';
import {ShowToastEvent} from 'lightning/platformShowToastEvent';
export default class aggregatedLineItemsModificationComponent extends LightningElement {
    @api bookingId;
    @api selectedUnitIds;
    @api isEditable;
    @api bypassValidation;
    @api selectedPaymentPlanAndItsRevisedInstallments;
    @api isDraftVisibility;
    @api isUndeletable;
    @api isOnlySingleRowEditable = false;
    @api editMode = 'All';
    @api hideMilestone = false;
    recordsNotFound = false;
    isLoading = false;
    @api scheduledAggregatedLineItems;
    percentSum = 0;
    @track emptyPPRecordToBeAdd = [];
    @track editCounter = 0;
    @track aggregatedLineItemsHeader = ['Installment','Event Types','Date','Percent','Payment Milestone','Milestone Arabic'];
    editModeCheck = {"All": "All", "1":"DueType", "2":"Date", "3":"Percentage", "4":"Milestone"}
    connectedCallback(){
        console.log('this.bookingId ==> ' , this.bookingId , 'this.isEditable type ==> ' , typeof this.isEditable);
        console.log('this.selectedPaymentPlanAndItsRevisedInstallments on load ==>' , JSON.stringify(this.selectedPaymentPlanAndItsRevisedInstallments));
        if (this.hideMilestone) {
            this.aggregatedLineItemsHeader = this.aggregatedLineItemsHeader.filter(item => 
                item !== 'Payment Milestone' && item !== 'Milestone Arabic'
            );
        }
        this.fetchedAggregatedLineItems();
    }
    get deletionAllowed(){
        return !this.isUndeletable;
    }
    get editingAllowed(){
        return !this.isOnlySingleRowEditable || (this.isOnlySingleRowEditable && this.editCounter < 1);
    }
    get isDueTypeEditAllowed(){
        return this.isEditable && (this.editMode == 'All' || this.editMode == '1' || this.editMode.includes('1'));
    }
    get isDateEditable(){
        return this.isEditable && (this.editMode == 'All' || this.editMode == '2' || this.editMode.includes('2'));
    }
    get isPercentageEditable(){
        return this.isEditable && (this.editMode == 'All' || this.editMode == '3' || this.editMode.includes('3'));
    }
    get isMilestoneEditable(){
        return this.isEditable && (this.editMode == 'All' || this.editMode == '4' || this.editMode.includes('4'));
    }
    get isAddAllowed(){
        return this.isEditable && (this.editMode == 'All' || this.editMode == '5' || this.editMode.includes('5'));
    }
    fetchedAggregatedLineItems(){
        
        console.log('this.scheduledAggregatedLineItems ==> ' , JSON.stringify(this.scheduledAggregatedLineItems));
        if(!(JSON.stringify(this.scheduledAggregatedLineItems) != '[]' && this.scheduledAggregatedLineItems != null && this.scheduledAggregatedLineItems != undefined)){
            this.isLoading = true;
            getAggregatedPaymentLineItems({bookingId : this.bookingId}).then(result =>{
                this.listOfAggregatedPaymentLineItems = [];
                this.isLoading = false;
                if(result != null){
                    console.log('JSON.stringify(result)' , JSON.stringify(result));
                    this.recordsNotFound = false;
                    this.scheduledAggregatedLineItems = result;
                    this.emptyPPRecordToBeAdd = result[0];
                    this.percentSum = 0;
                    this.sumOfPercentage();
                }else{
                    console.log('found null');
                    this.recordsNotFound = true;
                }
            }).catch(error =>{
                this.isLoading = false;
            })
        }else if(this.scheduledAggregatedLineItems.length > 0){
            this.listOfAggregatedPaymentLineItems = [];
            this.recordsNotFound = false;
            
            this.emptyPPRecordToBeAdd = this.scheduledAggregatedLineItems[0];
            this.percentSum = 0;
            this.sumOfPercentage();
        }
    }
    pastDateCheckHandler(paymentPlan){
        if(paymentPlan.SPDate != '' && paymentPlan.SPDate != undefined && paymentPlan.SPDate != null){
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
                console.log('currentDate ==>' , currentDate);
                console.log('less date detected');
                paymentPlan.isDisabled = false;
                paymentPlan.isImmediateMilestone = false;
                let elm = this.template.querySelectorAll('.spDateClass')[paymentPlan.index-1];
                elm.setCustomValidity('Please select a date that is not in the past');
                elm.reportValidity();
            }else{
                let elm = this.template.querySelectorAll('.spDateClass')[paymentPlan.index-1];
                elm.setCustomValidity('');
                elm.reportValidity();
            }
        }
    }
    sumOfPercentage(){
        this.scheduledAggregatedLineItems.filter((paymentPlan) =>{
            this.percentSum += (paymentPlan.SPPercent != undefined && paymentPlan.SPPercent != '') ? parseFloat(paymentPlan.SPPercent) : 0;
        });
        this.percentSum = parseFloat(this.percentSum.toPrecision(4));
        console.log('percent sum deciml ',Math.round(this.percentSum * 100) / 100);
        console.log('percent sum deciml precision ',parseFloat(this.percentSum.toPrecision(4)));
    }
    editscheduledPlanHandler(event){
        try{
             var tempSPPList = [];
             this.scheduledAggregatedLineItems.filter((paymentPlan) => {
                 console.log('paymentPlan.index ==> ', paymentPlan.index ,'isDisabled type of ==> ', typeof paymentPlan.isDisabled ,' paymentPlan ==> ', JSON.stringify(paymentPlan));
                 let tempObj = {...paymentPlan};
                 if(tempObj.index == event.currentTarget.dataset.id){
                     console.log('aggregatedPaymentLineItemId ==> ' , event.currentTarget.dataset.id , '')
                     tempObj.isDisabled = false;
                 }
 
                 tempSPPList.push(tempObj);
             });
             console.log('tempSPPList ==> ', JSON.stringify(tempSPPList));
             this.scheduledAggregatedLineItems = [];
             this.scheduledAggregatedLineItems = tempSPPList;
             this.editCounter += 1;
         }catch(error){
                 console.log('error 33 ==> ', error.message);
         }
     }
     removescheduledPlanHandler(event){
        console.log('index is => ', event.currentTarget.dataset.id);
        this.scheduledAggregatedLineItems = this.removeObjectFromListfunction(this.scheduledAggregatedLineItems , 'index' , parseInt(event.currentTarget.dataset.id));
       // this.noRecordsFound = this.scheduledAggregatedLineItems.length > 0 ? false : true;
        console.log('removescheduledPlanHandler ==> scheduledAggregatedLineItems ==> ', JSON.stringify(this.scheduledAggregatedLineItems));
        this.isChangedPaymentPlan = true;
        this.percentSum = 0;
        this.sumOfPercentage();
        if(this.isDraftVisibility){
            this.selectedPaymentPlanAndItsRevisedInstallments = this.deepCopy(this.selectedPaymentPlanAndItsRevisedInstallments);
            this.selectedPaymentPlanAndItsRevisedInstallments.filter((selectedPaymentPlan) => {
                selectedPaymentPlan.scheduledPPLineItems = this.removeDraftedPPLineItems(selectedPaymentPlan.scheduledPPLineItems , 'index' , parseInt(event.currentTarget.dataset.id))
            });
            console.log('this.selectedPaymentPlanAndItsRevisedInstallments after removed ==>' , JSON.stringify(this.selectedPaymentPlanAndItsRevisedInstallments));
        }
    }
    removeDraftedPPLineItems(arr, attr, value){
        try {
            var tempList = [];
            for (var i = 0; i < arr.length; i++) {
                var tempObj = Object.assign({}, arr[i]); // Create a copy of the object
                if (tempObj && tempObj.hasOwnProperty(attr) && tempObj[attr] === value) {
                    // Skip the object if the attribute matches the value
                    continue;
                } else {
                    // Otherwise, adjust the properties as needed
                    tempObj.index = i+1;
                    tempObj.SPName = (tempObj.index == 1) ? 'DP' : (tempObj.index > 10) ? 'I00'+ i :  'I000' + i;
                    tempList.push(tempObj); // Add the modified object to the new array
                }
            }
            // Replace the original array with the modified one
            arr = [];
            arr = tempList;
            
            console.log('arr ==> ', JSON.stringify(arr));
            return arr;
        } catch (error) {
            console.log('error ==> ', error.message);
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
                        console.log('tempInd =? ', tempInd , ' arr[i].SPName => ', arr[i].SPName);
                }
            }catch(error){
                console.log('error ==> ' , error.message);
            }
           
        }
        return arr;
    }
    /* removeObjectFromListfunction(arr, attr, value){
        try {
            var tempList = [];
            for (var i = 0; i < arr.length; i++) {
                var tempObj = Object.assign({}, arr[i]); // Create a copy of the object
                if (tempObj && tempObj.hasOwnProperty(attr) && tempObj[attr] === value) {
                    // Skip the object if the attribute matches the value
                    continue;
                } else {
                    // Otherwise, adjust the properties as needed
                    tempObj.index = i+1;
                    tempObj.SPName = (tempObj.index == 1) ? 'DP' : (tempObj.index > 10) ? 'I00'+ i :  'I000' + i;
                    tempList.push(tempObj); // Add the modified object to the new array
                }
            }
            // Replace the original array with the modified one
            arr = tempList;
            this.scheduledAggregatedLineItems = [];
            console.log('arr ==> ', JSON.stringify(arr));
            return arr;
        } catch (error) {
            console.log('error ==> ', error.message);
        }
    } */
    addNewScheduleItem(){
        console.log('this.scheduledAggregatedLineItems[this.scheduledAggregatedLineItems.length] ==> ', JSON.stringify(this.scheduledAggregatedLineItems[this.scheduledAggregatedLineItems.length - 1]));
        var newScheduleItem = {};
        if(this.scheduledAggregatedLineItems.length > 0){
            newScheduleItem.index = this.scheduledAggregatedLineItems.length+1;
            newScheduleItem.SPName = (this.scheduledAggregatedLineItems.length > 9) ? 'I00'+ (this.scheduledAggregatedLineItems.length) : 'I000'+ (this.scheduledAggregatedLineItems.length);
            newScheduleItem.isDisabled = false;
            newScheduleItem.SPDate = this.scheduledAggregatedLineItems[this.scheduledAggregatedLineItems.length - 1].SPDate;
            newScheduleItem.SPPercent = this.scheduledAggregatedLineItems[this.scheduledAggregatedLineItems.length - 1].SPPercent;
            newScheduleItem.listOfMileStones = this.scheduledAggregatedLineItems[this.scheduledAggregatedLineItems.length - 1].listOfMileStones;
            newScheduleItem.listOfDueTypes = this.scheduledAggregatedLineItems[this.scheduledAggregatedLineItems.length - 1].listOfDueTypes;
            newScheduleItem.DueType = this.scheduledAggregatedLineItems[this.scheduledAggregatedLineItems.length - 1].DueType;
            newScheduleItem.milestoneDays = this.scheduledAggregatedLineItems[this.scheduledAggregatedLineItems.length - 1].milestoneDays;
        }else{
            
            newScheduleItem.index = 1;
            newScheduleItem.SPName = 'DP';
            newScheduleItem.isDisabled = false;
            newScheduleItem.SPDate = this.emptyPPRecordToBeAdd.SPDate;
            newScheduleItem.SPPercent = this.emptyPPRecordToBeAdd.SPPercent;
            newScheduleItem.listOfMileStones = this.emptyPPRecordToBeAdd.listOfMileStones;
            newScheduleItem.listOfDueTypes = this.emptyPPRecordToBeAdd.listOfDueTypes;
            newScheduleItem.DueType = this.emptyPPRecordToBeAdd.DueType;
            newScheduleItem.milestoneDays = this.emptyPPRecordToBeAdd.milestoneDays;
        }
        
        this.scheduledAggregatedLineItems = this.scheduledAggregatedLineItems.concat(newScheduleItem);
        this.noRecordsFound = this.scheduledAggregatedLineItems.length > 0 ? false : true;
        this.isChangedPaymentPlan = true;
        this.percentSum = 0;
        this.sumOfPercentage();
        if(this.isDraftVisibility){
            this.addDraftedPPLineItem();
        }
    }
    async schedulePPLineItemsChangeHandler(event){
        /* console.log('this.isChangedPaymentPlan before=>', this.isChangedPaymentPlan);
        console.log('name =>', event.target.name , ' value => ', event.target.value , ' index => ', event.currentTarget.dataset.id); */
        if(event.target.name != 'date'){
            this.isChangedPaymentPlan = true;
        }
        console.log('this.isChangedPaymentPlan =>', this.isChangedPaymentPlan);
        
        var tempscheduledAggregatedLineItemsList = [...this.scheduledAggregatedLineItems];
        tempscheduledAggregatedLineItemsList = tempscheduledAggregatedLineItemsList.filter(async (paymentPlan) => {
            if(paymentPlan.index == event.currentTarget.dataset.id){
                if(event.target.name == 'percentage'){
                    paymentPlan.SPPercent =  (event.target.value != undefined && event.target.value != '') ? parseFloat(event.target.value) : 0;
                    this.percentSum = 0;
                    this.sumOfPercentage();
                }
                if(event.target.name == 'date'){
                    paymentPlan.SPDate = event.target.value;
                    this.pastDateCheckHandler(paymentPlan);
                }else if(event.target.name == 'percentage'){
                    return paymentPlan.SPPercent = parseFloat(event.target.value) , paymentPlan.percentAmount = (parseInt(this.unitPrice) * parseInt(event.target.value)/100),paymentPlan.amountAfterDiscount = (parseInt(this.discountPrice) * parseInt(event.target.value)/100), paymentPlan
                }else if(event.target.name == 'milestone'){
                    this.isLoading = true;
                    paymentPlan.SPPayment_Milestone = event.target.value;
                    var result = await getSelectedMilestonesArabicName({'selectedMilestoneId' : event.target.value});
                    paymentPlan.MilestoneArabicName = result;
                    this.isLoading = false;
                }else if(event.target.name == 'DueType'){
                    try{
                        console.log('event.target.name =>', event.target.name);
                        this.isLoading = true;
                        paymentPlan.DueType = event.target.value;
                        console.log('paymentPlan.DueType 111111=>', paymentPlan.DueType);
                        var result = await getCriteriaBasedMilestones({'selectedCriteria' : event.target.value});
                        
                        paymentPlan.listOfMileStones = result;
                        paymentPlan.SPPayment_Milestone = '';
                        this.isLoading = false;
                        
                    }catch(e){
                        console.log('e ======>' , e);
                        this.isLoading = false;
                    }
                    return paymentPlan;
                }
            }else{
                return paymentPlan
            } 
        });
        this.scheduledAggregatedLineItems = [];
        this.scheduledAggregatedLineItems = [...tempscheduledAggregatedLineItemsList];
        console.log('this.scheduledAggregatedLineItems after change => ', JSON.stringify(this.scheduledAggregatedLineItems));
        if(this.isDraftVisibility){
            console.log('inside this.isDraftVisibility ==> ' , this.isDraftVisibility);
            this.preparingDraftedPaymentLineItems(event.currentTarget.dataset.id,event.target.name,event.target.value);
        }
    }
    
    deepCopy(obj) {
        return JSON.parse(JSON.stringify(obj));
    }
    preparingDraftedPaymentLineItems(index, changedPropertyName, changedValue) {
        console.log('index ==> ', index, ' changedPropertyName ==> ', changedPropertyName, ' changedValue ==> ', changedValue);
            this.selectedPaymentPlanAndItsRevisedInstallments = this.deepCopy(this.selectedPaymentPlanAndItsRevisedInstallments);
            this.selectedPaymentPlanAndItsRevisedInstallments.filter((selectedPaymentPlan) => {
                
            var tempObj = {...this.scheduledAggregatedLineItems[index-1]};
            let paymentPlanId = selectedPaymentPlan.scheduledPPLineItems[index-1]['paymentPlanLineItemId'];
            selectedPaymentPlan.scheduledPPLineItems[index-1] = this.cloneWithoutParameter(tempObj);// {...this.scheduledAggregatedLineItems[index-1]}
            selectedPaymentPlan.scheduledPPLineItems[index-1]['paymentPlanLineItemId'] = paymentPlanId;
        });
        
        console.log('this.selectedPaymentPlanAndItsRevisedInstallments stringify 111==> ', JSON.stringify(this.selectedPaymentPlanAndItsRevisedInstallments));
    }
    cloneWithoutParameter(originalObject) {
        let clonedObject = { ...originalObject };
        delete clonedObject['paymentPlanLineItemId'];
        return clonedObject;
    }
    addDraftedPPLineItem(){
        this.selectedPaymentPlanAndItsRevisedInstallments = this.deepCopy(this.selectedPaymentPlanAndItsRevisedInstallments);
        this.selectedPaymentPlanAndItsRevisedInstallments.filter((selectedPaymentPlan) => {
            selectedPaymentPlan.scheduledPPLineItems.push(this.scheduledAggregatedLineItems[this.scheduledAggregatedLineItems.length-1]);
        });
        console.log('after add ==> ', JSON.stringify(this.selectedPaymentPlanAndItsRevisedInstallments));
    }
    
    @api proceedScheduledPlan(){
        if(this.isEditable){
            this.proceedScheduledPlanHandler();
        }else{
            this.dispatchEvent(new CustomEvent('aggregatedppchange' , {detail : {aggregatedPPs : this.scheduledAggregatedLineItems , isEditable : this.isEditable}}));
        }
    }
    proceedScheduledPlanHandler(){
        var percentageCounter = 0;
        this.scheduledAggregatedLineItems.filter((spplineItem) =>{
            let tempPercentageCounter = (spplineItem.SPPercent != null && spplineItem.SPPercent != undefined && spplineItem.SPPercent != '') ? parseFloat(spplineItem.SPPercent) : 0;
            percentageCounter += parseFloat(tempPercentageCounter);
        })
        console.log('percentageCounter=='+percentageCounter);
        if(!this.bypassValidation && percentageCounter != 100){
            this.showToast('error','Percentage sum must equal 100.', 'error');
        }else if(this.scheduledAggregatedLineItems.length > 0){
            var isErrorDetected = false;
            try{
                var paymentPlanList = [];
                this.scheduledAggregatedLineItems.filter((paymentPlanObj) => {
                    var paymentPlan = {...paymentPlanObj};
                    paymentPlan.listOfMileStones.filter((milestones) =>{
                        if((milestones.label.includes('On or Before') || milestones.label.includes('Immediate')) && (paymentPlan.SPPayment_Milestone == milestones.value) && (paymentPlan.SPDate == '' || paymentPlan.SPDate == undefined || paymentPlan.SPDate == null)){
                            paymentPlan.isDisabled = false;
                            let elm = this.template.querySelectorAll('.spDateClass')[paymentPlan.index-1];
                            elm.setCustomValidity('Date field is required');
                            elm.reportValidity();
                            isErrorDetected = true;
                            this.remarksModal = false;
                        }
                    });
                    if(paymentPlan.DueType == undefined){
                        paymentPlan.isDisabled = false;
                        let elm = this.template.querySelectorAll('.spDueType')[paymentPlan.index-1];
                            elm.setCustomValidity('Due Type is required');
                            elm.reportValidity();
                            isErrorDetected = true;
                            this.remarksModal = false;
                    }else{
                        let elm = this.template.querySelectorAll('.spDueType')[paymentPlan.index-1];
                        elm.setCustomValidity('');
                        elm.reportValidity();
                    }
                    if(!this.hideMilestone){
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
                        }
                    }
                    if(paymentPlan.SPDate != '' && paymentPlan.SPDate != undefined && paymentPlan.SPDate != null){
                        console.log('date type ==> ' , typeof paymentPlan.SPDate);
                        const tempDate = new Date(paymentPlan.SPDate);
                        const currentDate = new Date();
                        const firstYear = tempDate.getFullYear();
                        const firstMonth = tempDate.getMonth();
                        const firstDay = tempDate.getDate();
                        const secondYear = currentDate.getFullYear();
                        const secondMonth = currentDate.getMonth();
                        const secondDay = currentDate.getDate();
                        if(!this.bypassValidation && !paymentPlan.isInvoiceGenerated && (firstYear < secondYear || (firstYear === secondYear && firstMonth < secondMonth) || (firstYear === secondYear && firstMonth === secondMonth && firstDay < secondDay))){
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
                
                    }
                    if(!isErrorDetected){
                        paymentPlan.isDisabled = true;
                    }
                    paymentPlanList.push(paymentPlan);
                });
                this.scheduledAggregatedLineItems = [...paymentPlanList];
                if(!isErrorDetected){
                    this.dispatchEvent(new CustomEvent('aggregatedppchange' , {detail : {aggregatedPPs : this.scheduledAggregatedLineItems , isEditable : this.isEditable , selectedPaymentPlanAndItsRevisedInstallments : this.selectedPaymentPlanAndItsRevisedInstallments}}));
                }
            }catch(error){
                console.log('error ==> ', JSON.stringify(error));
            }
            
            
        }
    }
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title,message,variant,mode : 'dismissible'})
        );
    }
}