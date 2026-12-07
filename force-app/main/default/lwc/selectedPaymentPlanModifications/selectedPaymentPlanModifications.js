import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getScheduledPaymentPlans from '@salesforce/apex/InventoryBookingController.getScheduledPaymentPlans';
import discountCheckHandler from '@salesforce/apex/InventoryBookingController.discountCheckHandler';
import getSelectedMilestonesArabicName from '@salesforce/apex/InventoryBookingController.getSelectedMilestonesArabicName';
import getCriteriaBasedMilestones from '@salesforce/apex/InventoryBookingController.getCriteriaBasedMilestones';
import getAllActiveMilestones from '@salesforce/apex/InventoryBookingControllerBulk.getAllActiveMilestones';

export default class SelectedPaymentPlanModifications extends LightningElement {
    @api title
    @api recordId;
    @api inventoryId;
    @api selectedSppLineItems = [];
    @api unitPrice = 0;
    @api discountPercentage = 0;
    @api isView = false;
    @track isLoading = false;
    @track isApplyDisabled = true;
    @api isAppliedDLD = false;
    @track discountPrice = 0;
    @api headerLevelSelectedPaymentPlanId = '';
    @track emptyPPRecordToBeAdd = [];
    scheduledPPHeaders = ['Installment', 'Event Types', 'Due Date', 'Percent', 'Amount', 'Payment Milestone', 'Milestone Arabic'];
    @track scheduledPPHeaderLevelHeaders = ['Installment', 'Event Types', 'Due Date', 'Percent', 'Payment Milestone', 'Milestone Arabic'];
    @track scheduledPP = [];
    @track noRecordsFound = false;
    @track percentSum = 0;
    @track percentAmount = 0;

    dueDateBasedMS = [];
    constructionBasedMS = [];

    // @wire(getCriteriaBasedMilestones, {"selectedCriteria" : "Date Based"})
    // returnedMS ({error, data}) {
    //     if (error) {
    //         //console.log("Error fetching datebased milestones ==>", error);
    //     } else if (data) {
    //         this.dueDateBasedMS = data
    //         //console.log("dueDateBasedMS ==>", JSON.stringify(this.dueDateBasedMS));
    //     }
    // }

    // @wire(getCriteriaBasedMilestones, {"selectedCriteria" : "Construction Based"})
    // returnedMS ({error, data}) {
    //     if (error) {
    //         //console.log("Error fetching datebased milestones ==>", error);
    //     } else if (data) {
    //         this.constructionBasedMS = data;
    //         //console.log("constructionBasedMS ==>", JSON.stringify(this.constructionBasedMS));
    //     }
    // }

    @track milestoneOptions = {
        'ConstructionBased': [],
        'DateBased': [],
    }
    async connectedCallback() {
        //console.log('inventoryId == > ', this.inventoryId);
        //console.log('this.discountPercentage ==> ', this.discountPercentage);
        this.isLoading = true;

        this.isApplyDisabled = (this.discountPercentage != '' && this.discountPercentage != null && this.discountPercentage != 0) ? false : true;
        //console.log('SelectedPaymentPlanModifications ==>  connectedCallback ==> recordId ==> ', this.recordId, ' inventoryId ==> ', this.inventoryId, 'unitPrice ==> ', this.unitPrice, 'discountPercentage ==> ', this.discountPercentage);
        this.logtime('init');
        this.allMilestoneMap = await getAllActiveMilestones();
        this.logtime('allMilestoneMap');
        // this.dueDateBasedMS = await getCriteriaBasedMilestones({"selectedCriteria" : "Date Based"});
        // this.constructionBasedMS = await getCriteriaBasedMilestones({"selectedCriteria" : "Construction Based"});
        this.dueDateBasedMS = this.allMilestoneMap["Date Based"];
        this.constructionBasedMS = this.allMilestoneMap["Construction Based"];
        //console.log("this.dueDateBasedMS ==>", JSON.stringify(this.dueDateBasedMS));
        this.logtime('before schpplans');
        await this.getScheduledPaymentPlans();
        this.logtime('after schpplans');

        setTimeout(() => {
            this.isLoading = false;
        }, 100);
    }
    logtime(msg){
        console.log('timeLogger: ',msg,' ',new Date().toTimeString());
        
    }
    getScheduledPaymentPlans() {
        this.scheduledPP = [];
        this.isLoading = true;
        if (this.isView) {
            if (this.selectedSppLineItems != undefined && this.selectedSppLineItems != null) {
                const contacts = this.selectedSppLineItems.map((contact) => ({
                    ...contact,

                }));
                contacts.forEach((itr)=>{
                    console.log('paymentPlan.isDateDueType => ',itr.isDateDueType);
                    if(itr.DueType.toLowerCase().includes('date based')){
                        itr.isDateDueType = true;
                    }else{
                        itr.isDateDueType = false;
                    }
                });
                this.scheduledPP = contacts;

                this.noRecordsFound = this.scheduledPP.length > 0 ? false : true;
                this.isLoading = false;
                this.prepareMonthlyInstallmentPlan();

            } else {
                this.noRecordsFound = this.scheduledPP.length > 0 ? false : true;
            }
            this.percentSum = 0;
            this.percentAmount = 0;
            this.sumOfPercentage();
            this.sumOfPercentAmount();
        } else {
            if (this.selectedSppLineItems != undefined && this.selectedSppLineItems != null) {
                const contacts = this.selectedSppLineItems.map((contact) => ({
                    ...contact,

                }));
                this.scheduledPP = contacts;
                this.emptyPPRecordToBeAdd = this.scheduledPP[0];
                this.isLoading = false;
                //console.log('this.scheduledPP first time ==> ', JSON.stringify(this.scheduledPP));
                this.logtime('before prepareMonthlyInstallmentPlan');
                this.prepareMonthlyInstallmentPlan();
                this.logtime('after prepareMonthlyInstallmentPlan');
                //console.log('this.percentSum ==> ', this.percentSum);
                this.percentSum = 0;
                this.logtime('before sumOfPercentage');
                this.sumOfPercentage();
                this.logtime('after sumOfPercentage');
            } else {
                getScheduledPaymentPlans({ paymentPlanId: this.headerLevelSelectedPaymentPlanId }).then(result => {
                    //console.log('getScheduledPaymentPlans ==> result => ', JSON.stringify(result));
                    this.scheduledPP = result.filter((paymentPlan) => {
                        //console.log('payment plan instance ==> ', paymentPlan);
                        //  paymentPlan.SPDate = (paymentPlan.SPName == 'DP') ? new Date().toJSON().slice(0, 10) : null;
                        return paymentPlan;
                    });
                    this.emptyPPRecordToBeAdd = this.scheduledPP[0];
                    this.isLoading = false;
                    //console.log('this.emptyPPRecordToBeAdd ==> ', JSON.stringify(this.emptyPPRecordToBeAdd));
                }).catch(error => {
                    //console.log('error ==> ', error.message);
                    this.isLoading = false
                });
            }
        }
        //console.log('this.scheduledPP ===> ', JSON.stringify(this.scheduledPP));
        //console.log('isView ==> ', this.isView);
        this.isLoading = false;
    }

    prepareMonthlyInstallmentPlan() {
        var currentDate = null;
        this.scheduledPP.filter((paymentPlan) => {
            paymentPlan.listOfMileStones.filter((ms) => {
                if (paymentPlan.SPPayment_Milestone == ms.value && ms.label.includes('Immediate')) {
                    paymentPlan.SPDate = this.getCurrentDateFormatted();
                    currentDate = paymentPlan.SPDate;
                    //console.log('this.getCurrentDateFormatted() ==> ', this.getCurrentDateFormatted());
                }
                if (paymentPlan.isMonthlyInstallmentPlan) {
                    if (paymentPlan.SPPayment_Milestone == ms.value && ms.label.includes('Due On')) {
                        paymentPlan.SPDate = (currentDate == null) ? this.getCurrentDateFormatted() : this.getDateFormattedForDueDate(currentDate);
                        currentDate = paymentPlan.SPDate;
                        //console.log('currentDate ====> ', currentDate);
                    }
                }


            })
        })
    }

    sumOfPercentage() {
        this.scheduledPP.filter((paymentPlan) => {
            this.percentSum += (paymentPlan.SPPercent != undefined && paymentPlan.SPPercent != '') ? parseFloat(paymentPlan.SPPercent) : 0;
        });
    }

    sumOfPercentAmount() {
        this.scheduledPP.filter((paymentPlan) => {
            this.percentAmount += (paymentPlan.percentAmount != undefined && paymentPlan.percentAmount != '') ? parseFloat(paymentPlan.percentAmount) : 0;
        });
    }
    getDateFormattedForDueDate(passedDate) {
        var monthNames = ["January", "February", "March", "April", "May", "June","July", "August", "September", "October", "November", "December"];
        var currentDate = new Date(passedDate);
        var day = currentDate.getDate() + 1;
        var monthIndex = currentDate.getMonth() + 1;
        var year = currentDate.getFullYear();
        //console.log('monthIndex ====> ', monthIndex);
        var indMonths = (!monthNames.includes(monthNames[monthIndex])) ? monthNames[0] : monthNames[monthIndex];
        year = (!monthNames.includes(monthNames[monthIndex])) ? year + 1 : year;
        //console.log('indMonths ===> ', indMonths);
        var formattedDate = day + ' ' + indMonths + ' ' + year;
        //console.log('formattedDate ====> ', formattedDate);
        return this.formatDateToYYYYMMDD(formattedDate);//Date.parse(formattedDate);
    }

    getCurrentDateFormatted() {
        var monthNames = ["January", "February", "March", "April", "May", "June","July", "August", "September", "October", "November", "December"];
        var currentDate = new Date();
        var day = currentDate.getDate() + 1;
        var monthIndex = currentDate.getMonth();
        var year = currentDate.getFullYear();
        var formattedDate = day + ' ' + monthNames[monthIndex] + ' ' + year;
        return this.formatDateToYYYYMMDD(formattedDate);//Date.parse(formattedDate);
    }

    formatDateToYYYYMMDD(dateString) {
        var monthNames = ["January", "February", "March", "April", "May", "June","July", "August", "September", "October", "November", "December"];
        var parts = dateString.split(' ');
        var day = parseInt(parts[0], 10); // Convert day to integer
        var monthIndex = monthNames.indexOf(parts[1]); // Get the index of the month name
        var year = parseInt(parts[2], 10); // Convert year to integer
        var dateObject = new Date(year, monthIndex, day);
        var formattedDate = dateObject.toISOString().split('T')[0];
        return formattedDate;
    }

    removescheduledPlanHandler(event) {
        //console.log('index is => ', event.currentTarget.dataset.id);
        this.scheduledPP = this.removeObjectFromListfunction(this.scheduledPP, 'index', parseInt(event.currentTarget.dataset.id));
        // this.noRecordsFound = this.scheduledPP.length > 0 ? false : true;
        //console.log('removescheduledPlanHandler ==> scheduledPP ==> ', JSON.stringify(this.scheduledPP));
        this.isChangedPaymentPlan = true;
        this.percentSum = 0;
        this.sumOfPercentage();
        this.prepareMonthlyInstallmentPlan();
    }

    removeObjectFromListfunction(arr, attr, value) {
        var index = arr.length;
        var i = arr.length;
        while (i--) {
            if (arr[i]
                && arr[i].hasOwnProperty(attr)
                && (arguments.length > 2 && arr[i][attr] === value)) {
                arr.splice(i, 1);
            } else {
                let tempInd = --index;
                arr[i].index = tempInd;
                arr[i].SPName = (tempInd == 1) ? 'DP' : (tempInd > 10) ? 'I00' + (tempInd - 1) : 'I000' + (tempInd - 1);
                //console.log('tempInd =? ', tempInd, ' arr[i].SPName => ', arr[i].SPName);
            }
        }
        return arr;
    }

    editscheduledPlanHandler(event) {
        var recId = parseInt(event.currentTarget.dataset.id);
        try {
            this.scheduledPP.filter((paymentPlan) => {
                //console.log('paymentPlan.index ==> ', paymentPlan.index, 'isDisabled type of ==> ', typeof paymentPlan.isDisabled, ' paymentPlan ==> ', JSON.stringify(paymentPlan));
                if (paymentPlan.index == recId) {
                    paymentPlan.listOfMileStones.filter((ms) => {
                        if (paymentPlan.SPPayment_Milestone == ms.value && !ms.label.includes('Immediate')) {
                            paymentPlan.isImmediateMilestone = false;
                        }
                    })
                    paymentPlan.isDisabled = false;
                }
            });
        } catch (error) {
            //console.log('error 33 ==> ', error.message);
        }
    }

    @api isChangedPaymentPlan = false;
    schedulePPLineItemsChangeHandler(event) {
        //console.log('name =>', event.target.name, ' value => ', event.target.value, ' index => ', event.currentTarget.dataset.id);
        if (event.target.name != 'date') {
            this.isChangedPaymentPlan = true;
        }
        this.scheduledPP.filter((paymentPlan) => {
            if (paymentPlan.index == event.currentTarget.dataset.id) {
                if (event.target.name == 'percentage') {

                    paymentPlan.SPPercent = (event.target.value != undefined && event.target.value != '') ? parseInt(event.target.value) : 0;
                    this.percentSum = 0;
                    this.sumOfPercentage();
                }
                if (event.target.name == 'date') {
                    paymentPlan.SPDate = event.target.value
                    this.pastDateCheckHandler(paymentPlan);
                } else if (event.target.name == 'percentage') {
                    return paymentPlan.SPPercent = event.target.value, paymentPlan.percentAmount = (parseInt(this.unitPrice) * parseInt(event.target.value) / 100), paymentPlan.amountAfterDiscount = (parseInt(this.discountPrice) * parseInt(event.target.value) / 100), paymentPlan
                } else if (event.target.name == 'milestone') {
                    paymentPlan.listOfMileStones.filter((ms) => {
                        if (event.target.value == ms.value && !ms.label.includes('Immediate')) {
                            //console.log('ms.label.includes inside if ===> ', ms.label);
                            paymentPlan.isImmediateMilestone = false;
                        } else if (event.target.value == ms.value && ms.label.includes('Immediate')) {
                            //console.log('ms.label.includes inside else===> ', ms.label);
                            paymentPlan.isImmediateMilestone = true;
                            paymentPlan.SPDate = this.getCurrentDateFormatted();
                        }

                    })
                    this.isLoading = true;
                    paymentPlan.SPPayment_Milestone = event.target.value;
                    getSelectedMilestonesArabicName({ selectedMilestoneId: event.target.value }).then(result => {
                        //console.log('result => ', result);
                        paymentPlan.MilestoneArabicName = result;
                        this.isLoading = false;

                    }).catch(error => { this.isLoading = false; //console.log('error => ', error); 
                    });

                } else if (event.target.name == 'DueType') {
                    this.isLoading = true;
                    paymentPlan.DueType = event.target.value;
                    if(event.target.value.toLowerCase().includes('date based')){
                        paymentPlan.isDateDueType = true;
                    }else{
                        paymentPlan.isDateDueType = false;
                    }
                    /* getCriteriaBasedMilestones({ selectedCriteria: event.target.value }).then(result => {
                        this.isLoading = false;
                        paymentPlan.listOfMileStones = result;
                    }).catch(error => {
                        this.isLoading = false;
                        console.log('error ==> ', error.message);
                    }) */
                }
            } else {
                return paymentPlan
            }
        });
        //console.log('this.scheduledPP after change => ', JSON.stringify(this.scheduledPP));
    }

    getSelectedMilestonesArabicName(recordId) {
        getSelectedMilestonesArabicName({ selectedMilestoneId: recordId }).then(result => {
            //console.log('result => ', result);
            this.isLoading = false;
            return result;
        }).catch(error => { this.isLoading = false; //console.log('error => ', error);
        });
    }

    discountChangeHandler(event) {
        this.discountPercentage = (event.target.value != '') ? event.target.value : 0;
        //console.log('this.discountPercentage ==> ', this.discountPercentage);
        this.isApplyDisabled = (this.discountPercentage != '' && this.discountPercentage != null && this.discountPercentage != 0) ? false : true;
        this.discountPrice = this.unitPrice;
        this.discountPrice = (this.discountPercentage != '') ? this.discountPrice - (this.discountPrice * event.target.value) / 100 : this.unitPrice;
        //console.log('this.discountPrice ==> ', this.discountPrice);
    }

    applyDiscountHandler(event) {
        this.isLoading = true;
        discountCheckHandler({
            discountPercentage: parseInt(this.discountPercentage), inventoryId: this.inventoryId
        }).then(result => {
            //console.log('result after applied discount is ==> ', result);
            if (result != null) {
                if (parseInt(this.discountPercentage) <= result) {
                    this.showToast('success', 'Discount Applied', 'success');
                    this.scheduledPP = this.scheduledPP.filter((paymentPlan) => {
                        return paymentPlan.amountAfterDiscount = (parseInt(this.discountPrice) * parseInt(paymentPlan.SPPercent) / 100), paymentPlan
                    });
                    this.isChangedPaymentPlan = true;
                } else {
                    this.showToast('error', 'Maximum discount eligibility is ' + result + '%', 'error');
                }
            } else {
                this.showToast('error', 'Discount eligibility not applicable.', 'error');
            }

            this.isLoading = false;
        }).catch(error => {
            this.showToast('error', error, 'error');
            this.isLoading = false;
        });
    }

    addNewScheduleItem() {
        //console.log('this.scheduledPP[this.scheduledPP.length] ==> ', JSON.stringify(this.scheduledPP[this.scheduledPP.length - 1]));
        var newScheduleItem = {};
        if (this.scheduledPP.length > 0) {
            newScheduleItem.index = this.scheduledPP.length + 1;
            newScheduleItem.SPName = (this.scheduledPP.length > 9) ? 'I00' + (this.scheduledPP.length) : 'I000' + (this.scheduledPP.length);//'I00'+ (this.scheduledPP.length);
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
            //console.log('newScheduleItem ==> ', JSON.stringify(newScheduleItem));
        } else {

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

    proceedScheduledPlanHandler() {
        var passedArray = [];
        var percentageCounter = 0;
        this.scheduledPP.filter((spplineItem) => {
            let tempObj = {}
            tempObj.SPDate = (spplineItem.SPDate != null && spplineItem.SPDate != undefined && spplineItem.SPDate != '') ? spplineItem.SPDate : null;
            tempObj.SPPayment_Milestone = (spplineItem.SPPayment_Milestone != null && spplineItem.SPPayment_Milestone != undefined && spplineItem.SPPayment_Milestone != '') ? spplineItem.SPPayment_Milestone : null;
            tempObj.DueType = (spplineItem.DueType != null && spplineItem.DueType != undefined && spplineItem.DueType != '') ? spplineItem.DueType : null;
            tempObj.SPPercent = (spplineItem.SPPercent != null && spplineItem.SPPercent != undefined && spplineItem.SPPercent != '') ? spplineItem.SPPercent : null;
            passedArray.push(tempObj);
            let tempPercentageCounter = (spplineItem.SPPercent != null && spplineItem.SPPercent != undefined && spplineItem.SPPercent != '') ? parseFloat(spplineItem.SPPercent) : 0;
            percentageCounter += parseFloat(tempPercentageCounter);
            //console.log('percentageCounter ==> ', percentageCounter, ' spplineItem.SPPercent ==> ', spplineItem.SPPercent);
        })
        var mainPassedWrapper = new Object();
        mainPassedWrapper = passedArray;
        //let elements = this.template.querySelectorAll('.spDateClass');
        //console.log('prepared passed wrapper ==> ', JSON.stringify(mainPassedWrapper), ' percentageCounter => ', percentageCounter);
        if (percentageCounter != 100) {
            this.showToast('error', 'Percentage sum must equal 100.', 'error');
        } else if (this.scheduledPP.length > 0) {
            var isErrorDetected = false;
            this.scheduledPP.filter((paymentPlan) => {
                //checking date field required bases on the on or before milestone
                paymentPlan.listOfMileStones.filter((milestones) => {
                    if ((milestones.label.includes('On or Before') || milestones.label.includes('Due On')) && (paymentPlan.SPPayment_Milestone == milestones.value) && (paymentPlan.SPDate == '' || paymentPlan.SPDate == undefined || paymentPlan.SPDate == null)) {
                        paymentPlan.isDisabled = false;
                        paymentPlan.isImmediateMilestone = false;
                        let elm = this.template.querySelectorAll('.spDateClass')[paymentPlan.index - 1];
                        elm.setCustomValidity('Date field is required');
                        elm.reportValidity();
                        isErrorDetected = true;
                    }
                });
                //checking date field required based on the Date based due type
                //console.log('paymentPlan.DueType ==> ', paymentPlan.DueType);
                if (paymentPlan.DueType == undefined) {
                    paymentPlan.isDisabled = false;
                    paymentPlan.isImmediateMilestone = false;
                    let elm = this.template.querySelectorAll('.spDueType')[paymentPlan.index - 1];
                    elm.setCustomValidity('Due Type is required');
                    elm.reportValidity();
                    isErrorDetected = true;
                } else {
                    let elm = this.template.querySelectorAll('.spDueType')[paymentPlan.index - 1];
                    elm.setCustomValidity('');
                    elm.reportValidity();
                }
                //checking milestone should not be blank
                if (paymentPlan.SPPayment_Milestone == undefined) {
                    paymentPlan.isDisabled = false;
                    paymentPlan.isImmediateMilestone = false;
                    let elm = this.template.querySelectorAll('.spMilestone')[paymentPlan.index - 1];
                    elm.setCustomValidity('Milestone is required');
                    elm.reportValidity();
                    isErrorDetected = true;
                } else {
                    let elm = this.template.querySelectorAll('.spMilestone')[paymentPlan.index - 1];
                    elm.setCustomValidity('');
                    elm.reportValidity();
                }
                if (paymentPlan.SPDate != '' && paymentPlan.SPDate != undefined && paymentPlan.SPDate != null) {
                    const tempDate = new Date(paymentPlan.SPDate);
                    const currentDate = new Date();
                    const firstYear = tempDate.getFullYear();
                    const firstMonth = tempDate.getMonth();
                    const firstDay = tempDate.getDate();
                    const secondYear = currentDate.getFullYear();
                    const secondMonth = currentDate.getMonth();
                    const secondDay = currentDate.getDate();
                    //console.log('tempDate ==> ', tempDate);
                    if (firstYear < secondYear || (firstYear === secondYear && firstMonth < secondMonth) || (firstYear === secondYear && firstMonth === secondMonth && firstDay < secondDay)) {
                        //console.log('currentDate ==>', currentDate);
                        //console.log('less date detected');
                        paymentPlan.isDisabled = false;
                        paymentPlan.isImmediateMilestone = false;
                        let elm = this.template.querySelectorAll('.spDateClass')[paymentPlan.index - 1];
                        elm.setCustomValidity('Please select a date that is not in the past');
                        elm.reportValidity();
                        isErrorDetected = true;
                    } else {
                        //  paymentPlan.isDisabled = true;
                        let elm = this.template.querySelectorAll('.spDateClass')[paymentPlan.index - 1];
                        elm.setCustomValidity('');
                        elm.reportValidity();
                        // isErrorDetected = false;
                    }
                }

                if (!isErrorDetected) {
                    paymentPlan.isDisabled = true;
                    paymentPlan.isImmediateMilestone = true;
                }
            });
            if (!isErrorDetected) {

                this.showToast('', 'Changes Applied', 'success');
                this.dispatchEvent(new CustomEvent('scheduledpaymentplanlineitems', { detail: { inventoryId: this.inventoryId, schedulePPLineItemsWrapper: this.scheduledPP, isCloseModal: true, isChangedSPP: this.isChangedPaymentPlan, discountedPercentage: this.discountPercentage } }))
            }
        }
        /* else{
            this.showToast('success','Proceed', 'success');
            this.dispatchEvent(new CustomEvent('scheduledpaymentplanlineitems' , {detail : {inventoryId : this.inventoryId , schedulePPLineItemsWrapper : this.scheduledPP , isCloseModal : true , isChangedSPP : this.isChangedPaymentPlan , discountedPercentage : this.discountPercentage}}))
        } */

    }
    pastDateCheckHandler(paymentPlan) {
        if (paymentPlan.SPDate != '' && paymentPlan.SPDate != undefined && paymentPlan.SPDate != null) {
            const tempDate = new Date(paymentPlan.SPDate);
            const currentDate = new Date();
            const firstYear = tempDate.getFullYear();
            const firstMonth = tempDate.getMonth();
            const firstDay = tempDate.getDate();
            const secondYear = currentDate.getFullYear();
            const secondMonth = currentDate.getMonth();
            const secondDay = currentDate.getDate();
            //console.log('tempDate ==> ', tempDate);
            if (firstYear < secondYear || (firstYear === secondYear && firstMonth < secondMonth) || (firstYear === secondYear && firstMonth === secondMonth && firstDay < secondDay)) {
                //console.log('currentDate ==>', currentDate);
                //console.log('less date detected');
                paymentPlan.isDisabled = false;
                paymentPlan.isImmediateMilestone = false;
                let elm = this.template.querySelectorAll('.spDateClass')[paymentPlan.index - 1];
                elm.setCustomValidity('Please select a date that is not in the past');
                elm.reportValidity();
            } else {
                let elm = this.template.querySelectorAll('.spDateClass')[paymentPlan.index - 1];
                elm.setCustomValidity('');
                elm.reportValidity();
            }
        }
    }
    closeModal() {
        this.dispatchEvent(new CustomEvent('clodemodal', { detail: true }));
    }
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant, mode: 'dismissible' })
        );
    }
}