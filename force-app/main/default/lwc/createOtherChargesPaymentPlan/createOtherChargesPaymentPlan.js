import { LightningElement, track, api, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { loadStyle, loadScript } from 'lightning/platformResourceLoader';
import pickListValueDynamically from '@salesforce/apex/OtherChargesPaymentPlanController.pickListValueDynamically';
import getPaymentEvents from '@salesforce/apex/OtherChargesPaymentPlanController.getPaymentEvents';
import getArabicPaymentEvents from '@salesforce/apex/OtherChargesPaymentPlanController.getArabicPaymentEvents';
import insertRecords from '@salesforce/apex/OtherChargesPaymentPlanController.insertRecords';
import { RefreshEvent } from 'lightning/refresh';

import customStyles from '@salesforce/resourceUrl/customStyles';
export default class CreateOtherChargesPaymentPlan extends LightningElement {
    @api recordId;
@track showSpinner = false;
@track paymentEventEngOptions = [];
@track paymentEventArabicOptions = [];
@track eventsMapData = {};
@track milestoneArabic;
@track milestoneEng;
@track paymentPlanToInsert = {};
@track keyIndex = 0;
@track deleteButton = false;
@track listofPayments;
@track monthlyPaymentPlanObj;
@track installmentOptions = [];
@track dueTypeOptions = [];
@track arabicLabel = '';
@track defaultPaymentSchedule = {};
defaultPaymentPlan;
isCorrect = true;
isPercent = false;
@track milestoneMap = new Map();
@wire(CurrentPageReference)
getStateParameters(currentPageReference) {
    if (currentPageReference) {
        let buildingId = currentPageReference.state.recordId;
        if (buildingId != null && buildingId != undefined) {
            this.recordId = buildingId;
        }
    }
}
 duetypeparam='';
@wire(getPaymentEvents,{duetype:'$duetypeparam'})
getPaymentEvents({ data, error }) {
    if (data) {
    
        this.processMilestones(data);
        /* let mileStoneValueSet = [];
        data.forEach((mile)=>{
            mileStoneValueSet.push({'label' : mile.Milestone_Event__c , 'value' : mile.Name });
            this.eventsMapData[mile.Name] = mile.Id
        });
        this.defaultPaymentSchedule.listOfMilestones = mileStoneValueSet;
        this.paymentEventEngOptions = mileStoneValueSet; */
        /* console.log('inside if ==>');
        let modal = document.querySelectorAll(".slds-modal__container");
        modal[0].style.minWidth = "90rem"; */
        
    } else if (error) {
        console.log('inside else ==>', error);
        //console.log('::Error::' + JSON.stringify(error));
    }
}
processMilestones(milestones) {
    console.log('milestones stringify ==> ', JSON.stringify(milestones));
    milestones.forEach((mile) => {
        let milestoneEntry = { 'label': mile.Milestone_Event__c, 'value': mile.Name };
        this.eventsMapData[mile.Name] = mile.Id;
        
        if (this.milestoneMap.has(mile.Type__c)) {
            console.log('milestoneEntry ==> ', JSON.stringify(milestoneEntry));
            this.milestoneMap.get(mile.Type__c).push(milestoneEntry);
        } else {
            this.milestoneMap.set(mile.Type__c, [milestoneEntry]);
        }
    });
    this.defaultPaymentSchedule.listOfMilestones =  this.milestoneMap.get('Date Based');
    const dateBasedMilestones = this.milestoneMap.get('Date Based');
    const immediateMilestone = dateBasedMilestones.find(milestone => milestone.label === 'Immediate');
    this.defaultPaymentSchedule['Payment_Milestone__c'] = this.eventsMapData[immediateMilestone.value];
    this.defaultPaymentSchedule['Milestone_Event_Arabic__c'] = this.paymentEventArabicOptions[immediateMilestone.value];
    this.defaultPaymentSchedule.Forecast_Payment_Date__c = null;
    this.defaultPaymentSchedule.forcastDateDisable = true;
    
    console.log('this.defaultPaymentSchedule ==> ', JSON.stringify(this.defaultPaymentSchedule));
}
@wire(getArabicPaymentEvents)
getArabicPaymentEvents({ data, error }) {
    if (data) {
        //console.log(':::::DATA::' + JSON.stringify(data));
        //this.eventsMapData = data;
        /*let arabicEvts = [];
        for (var key in data) {
            arabicEvts.push({ 'label': key, 'value': key });
        }*/

        this.paymentEventArabicOptions = data;

    } else if (error) {
        //console.log('::Error::' + JSON.stringify(error));
    }
}

connectedCallback() {
    //console.log('::building Id' + this.recordId);
    this.getPicklistValues({ 'sobjectType': 'Other_Charges_Payment_Plan__c' }, 'Payment_Plan_Type__c');
    this.getPicklistValues({ 'sobjectType': 'Other_Charges_Payment_Schedule__c' }, 'Installment__c');
    this.getPicklistValues({ 'sobjectType': 'Other_Charges_Payment_Schedule__c' }, 'Due_Type__c');
    let listofPayments = [];
    this.createRow(listofPayments);
    this.listofPayments = listofPayments;

    this.defaultPaymentSchedule.Name = null;
    this.defaultPaymentSchedule.Installment__c = 'OC0001';
    this.defaultPaymentSchedule.Due_Type__c = 'Date Based';
    this.defaultPaymentSchedule.Percent__c = null;
    this.defaultPaymentSchedule.Milestone_Event__c = 'Immediate';
    
    //this.defaultPaymentSchedule.Milestone_Event_Arabic__c = this.paymentEventArabicOptions['Immediate'];
    this.monthlyPaymentPlanObj = {'IsMonthlyIsntallmentPlan' : false , 'NumberOfMonths' : 0 , 'PercentForMonthlyInstallment' : 0 , 'IsProceedDisabled' : true};
    /* added modal popup width from external css */
    loadStyle(this, customStyles)
    .then(() => {
        console.log('Styles loaded successfully');
    })
    .catch(error => {
        console.error('Error loading styles', error);
    });
}

createRow(listofPayments) {
    let paymentStructure = {};
    if (listofPayments.length > 0) {
        paymentStructure.index = listofPayments[listofPayments.length - 1].index + 1;
    } else {
        paymentStructure.index = 1;
    }
    paymentStructure.Name = null;
    paymentStructure.Percent__c = null;
    paymentStructure.Milestone_Event__c = null;
    paymentStructure.Milestone_Event_Arabic__c = null;
    paymentStructure.Forecast_Payment_Date__c = null;
    paymentStructure.forcastDateDisable = true;
    listofPayments.push(paymentStructure);
}

addNewRow() {
    this.createRow(this.listofPayments);
}

removeRow(event) {
    let toBeDeletedRowIndex = event.target.name;
    let listofPayments = [];
    for (let i = 0; i < this.listofPayments.length; i++) {
        let tempRecord = Object.assign({}, this.listofPayments[i]); //cloning object
        if (tempRecord.index !== toBeDeletedRowIndex) {
            listofPayments.push(tempRecord);
        }
    }
    for (let i = 0; i < listofPayments.length; i++) {
        listofPayments[i].index = i + 1;
    }
    this.listofPayments = listofPayments;
}

getPicklistValues(objName, fieldName) {
    pickListValueDynamically({ customObjInfo: objName, selectPicklistApi: fieldName })
        .then(result => {
            //console.log('===>result' + JSON.stringify(result));
            if (fieldName == 'Installment__c') {
                this.installmentOptions = result;
            }
            if (fieldName == 'Due_Type__c') {
                this.dueTypeOptions = result;
            }
        })
        .catch(err => {
            //console.log(':::error in picklist' + JSON.stringify(err));
        });
}
// handleMonthlyInstallmentPlan(event){
//     if(event.target.name == 'monthlyInstallment'){
//         this.monthlyPaymentPlanObj.IsMonthlyIsntallmentPlan = event.target.checked;
//         //console.log('monthly installment check clicked');
//     }
//     if(event.target.name == 'numberOfMonths'){
//         this.monthlyPaymentPlanObj.NumberOfMonths = event.target.value;
//         //console.log('numberOfMonths clicked');
//     }
//     if(event.target.name == 'monthlyPercentage'){
//         this.monthlyPaymentPlanObj.PercentForMonthlyInstallment = event.target.value;
//         //console.log('monthlyPercentage clicked');
//     }
//     if(this.monthlyPaymentPlanObj.IsMonthlyIsntallmentPlan && this.monthlyPaymentPlanObj.NumberOfMonths > 0 && this.monthlyPaymentPlanObj.PercentForMonthlyInstallment > 0){
//         this.monthlyPaymentPlanObj.IsProceedDisabled = false;
//     }else{
//         this.monthlyPaymentPlanObj.IsProceedDisabled = true;
//     }
// }
proceedMonthlyInstallment(){
    //console.log('proceed clicked');
    this.listofPayments = [];
    for(var i=0 ; i< this.monthlyPaymentPlanObj.NumberOfMonths ; i++){
        this.createRowForMonthlyInstallments();
    }

}
createRowForMonthlyInstallments(){
    let paymentStructure = {};
    if (this.listofPayments.length > 0) {
        paymentStructure.index = this.listofPayments[this.listofPayments.length - 1].index + 1;
    } else {
        paymentStructure.index = 1;
    }
    let installmentLength = parseInt(this.listofPayments.length)+1;
    paymentStructure.Name = null;
    paymentStructure.Installment__c = (installmentLength > 0 && installmentLength < 10)? 'OC000'+(parseInt(this.listofPayments.length)+1) : 'OC00'+(parseInt(this.listofPayments.length)+1);
    paymentStructure.Due_Type__c = 'Date Based';
    paymentStructure.Percent__c = this.monthlyPaymentPlanObj.PercentForMonthlyInstallment;
    paymentStructure.listOfMilestones =  this.milestoneMap.get('Date Based');
    paymentStructure.Milestone_Event__c = 'Due On';
    paymentStructure.Forecast_Payment_Date__c = null;
    paymentStructure.forcastDateDisable = true;
    paymentStructure.Milestone_Event_Arabic__c = this.paymentEventArabicOptions['Due On'];
    this.listofPayments.push(paymentStructure);
}
handleDefaultPaymentChange(event) {
    console.log('inside handleDefaultPaymentChange');
    let value = event.target.value;
    let fieldName = event.target.name;
    this.defaultPaymentSchedule[fieldName] = value;
    if (fieldName == 'Milestone_Event__c') {
        this.defaultPaymentSchedule['Payment_Milestone__c'] = this.eventsMapData[value];
        this.defaultPaymentSchedule['Milestone_Event_Arabic__c'] = this.paymentEventArabicOptions[value];
    }
    
   if(fieldName == 'Due_Type__c') {
        this.defaultPaymentSchedule.listOfMilestones = this.milestoneMap.has(value) ? this.milestoneMap.get(value) : null;
        this.defaultPaymentSchedule.forcastDateDisable = (value.includes('Date Based')) ? true : false;
        let elm = this.template.querySelector('.ImmediateforcastDate');
        elm.reportValidity();
    }

  /*  if (fieldName == 'Percent__c' ) {
        const enteredValue = event.target.value;
       
        if (/^\d+$/.test(enteredValue)) {
            const numericValue = parseInt(enteredValue, 10);

            if (!isNaN(numericValue) && numericValue <= 100 ) {
                
                this.defaultPaymentSchedule.Percent__c = numericValue;
                
                event.target.setCustomValidity('');
            } else {
                
                event.target.setCustomValidity('Please enter a number not exceeding 100.');
                
                // this.defaultPaymentSchedule.Percent__c = 0;
            }
        } else {
            
            event.target.setCustomValidity('Please enter a valid number.');
            
            //this.defaultPaymentSchedule.Percent__c = 0;
        }

        
        event.target.reportValidity();

    } */
}

handlePaymentChange(event) {

    let index = event.target.dataset.id;
    let fieldName = event.target.name;
    let value = event.target.value;
    if (fieldName == 'Due_Type__c') {
    //console.log('due type'+event.target.value);
        //this.duetypeparam=event.target.value;
        this.listofPayments.filter((item) =>{
            if(item.index === parseInt(index)){
                console.log('index found ==> ' , item.index);
                this.listofPayments[parseInt(index)-1].listOfMilestones =  this.milestoneMap.has(value) ? this.milestoneMap.get(value) : null;
                this.listofPayments[parseInt(index)-1].forcastDateDisable = (value.includes('Date Based')) ? true : false;
            }
        })
    }
    for (let i = 0; i < this.listofPayments.length; i++) {
        if (this.listofPayments[i].index === parseInt(index)) {
            this.listofPayments[i][fieldName] = value;
            if (fieldName == 'Milestone_Event__c') {
                this.listofPayments[i]['Payment_Milestone__c'] = this.eventsMapData[value];
                this.listofPayments[i]['Sequence__c'] = i+1;
                this.listofPayments[i]['Milestone_Event_Arabic__c'] = this.paymentEventArabicOptions[value];
            }
           
        }
    }
    console.log(':::payments::' + JSON.stringify(this.listofPayments));
}

handleChange(event) {
    //console.log('::inside handleChange:::');
    let fieldName = event.target.name;
    let fieldValue = event.target.value;
    console.log('ActivePaymentPlan ::::: '+ this.ActivePaymentPlan);
    this.paymentPlanToInsert['sobjectType'] = 'Other_Charges_Payment_Plan__c';
    this.paymentPlanToInsert['Other_Charge__c'] = this.recordId;    
    
    //this.paymentPlanToInsert['Active__c'] = true;
    if(this.defaultPaymentPlan === 'on' || this.defaultPaymentPlan == true){
        this.paymentPlanToInsert['Default_Plan__c'] = true;
    } else {
        this.paymentPlanToInsert['Default_Plan__c'] = false;
    }
    if(fieldName != 'Default_Plan__c'){
        this.paymentPlanToInsert[fieldName] = fieldValue;
    }
    console.log('paymentPlanToInsert > ',JSON.stringify(this.paymentPlanToInsert));
}

handleDefaultChange(event){
    this.defaultPaymentPlan = event.target.checked;
    console.log('this.defaultPaymentPlan '+this.defaultPaymentPlan);
    this.handleChange(event);
}
ActivePaymentPlan = false;
handleActiveChange(event){
    this.ActivePaymentPlan = event.target.checked;
    this.paymentPlanToInsert['Active__c'] = event.target.checked;
    console.log('this.ActivePaymentPlan '+this.ActivePaymentPlan);
    //this.handleChange(event);
}
removeTempObj(tempObj){
    delete tempObj.listOfMilestones;
    delete tempObj.forcastDateDisable;
    return tempObj;
}
handleSave() {
    if(this.defaultPaymentPlan == true && this.ActivePaymentPlan == false){
        const event = new ShowToastEvent({
            title: 'Error',
            message: 'Please Mark Active True.',
            variant: 'error'
        });
        this.dispatchEvent(event);
    }
    else{
        console.log('::this.paymentPlanToInsert::', JSON.stringify(this.paymentPlanToInsert));
        console.log('this.validateFields() ==> ' , this.validateFields() , ' this.validatePercentValue() ==> ' , this.validatePercentValue() , ' this.validateForcastDate() ==> ' ,this.validateForcastDate());
    if (this.validateFields() && this.validatePercentValue() && this.validateForcastDate()) {
        console.log('inside handle save if');
        console.log('before insert this.listofPayments ==> ' , JSON.stringify(this.listofPayments));
        let tempListOfPaymentRecords = [];
        tempListOfPaymentRecords = this.listofPayments.map(record => {
            let newRecord = { ...record };
            delete newRecord.listOfMilestones;
            delete newRecord.forcastDateDisable;
            return newRecord;
        });
        console.log('after remove tempListOfPaymentRecords 11==> ' , JSON.stringify(tempListOfPaymentRecords));
        console.log('before insert this.defaultPaymentSchedule ==> ' , JSON.stringify(this.defaultPaymentSchedule));
        let tempObj =  {...this.defaultPaymentSchedule};
        tempObj = this.removeTempObj(tempObj);
        console.log('temp obj ==> ' , JSON.stringify(tempObj));
        tempListOfPaymentRecords.push(tempObj);
        console.log('after remove tempListOfPaymentRecords 22==> ' , JSON.stringify(tempListOfPaymentRecords));
        
        this.isPercent = false;
        this.showSpinner = true;
        /* let tempListOfPaymentRecords = [];
        tempListOfPaymentRecords = tempListOfPaymentRecords.concat(this.listofPayments);
        tempListOfPaymentRecords.push(this.defaultPaymentSchedule); */
        insertRecords({
            paymentStructure: JSON.stringify(tempListOfPaymentRecords),
            paymentPlan: this.paymentPlanToInsert,
            monthlypaymentoption: JSON.stringify(this.monthlyPaymentPlanObj)
        })
            .then(result => {
                //console.log('::Result::' + JSON.stringify(result));
                const event = new ShowToastEvent({
                    title: 'Success',
                    message: 'Payment plans created Successfully',
                    variant: 'success'
                });
                this.dispatchEvent(event);
                this.showSpinner = false;
                // refresh the standard related list
                this.dispatchEvent(new RefreshEvent());
                this.closeModal();
            })
            .catch(err => {
                console.log('::Error::' + JSON.stringify(err));
                const event = new ShowToastEvent({
                    title: 'Error',
                    message: 'Error occured!',
                    variant: 'error'
                });
                this.dispatchEvent(event);
                this.showSpinner = false;
                // refresh the standard related list
                this.dispatchEvent(new RefreshEvent());
                
                this.closeModal();
            });
    }else if(!this.validatePercentValue()){
        console.log('inside handle save else');
        this.isPercent = true;
    }
    }
        
    //console.log('outside else ispercent::: '+ JSON.stringify(this.isPercent));
}

validateFields() {
    var isValid = true;
    this.template.querySelectorAll('.validate').forEach(element => {
        if ((element.value == '' || element.value == undefined)) {
            //console.log(':::::report validity::::');
            element.reportValidity();
            isValid = false;
        }
    });
    //console.log('::isvalid::', isValid);
    return isValid;
}
validateForcastDate(){
    var foundEmpty = true;
    
    this.listofPayments.forEach((paymentPlan, index) => {
        if (!paymentPlan.forcastDateDisable && (paymentPlan.Forecast_Payment_Date__c == null)) {
            const elements = this.template.querySelectorAll('.othersforcastDate');
            if (elements[index]) {
                elements[index].reportValidity();
            }
            foundEmpty = false;
        }
    });

    if (!this.defaultPaymentSchedule.forcastDateDisable && (this.defaultPaymentSchedule.Forecast_Payment_Date__c == null)) {
        const element = this.template.querySelector('.ImmediateforcastDate');
        if (element) {
            element.reportValidity();
        }
        foundEmpty = false;
    }

    return foundEmpty;
}
validatePercentValue(){
    
    let totalpercent;
    let defaultpercent = this.defaultPaymentSchedule.Percent__c;
    //console.log('default percent: '+defaultpercent);
    if(defaultpercent != null){
        totalpercent = defaultpercent;
    }
    else{
        totalpercent = 0;
    }
    this.listofPayments.forEach((item) => {
        totalpercent = Number(totalpercent) + Number(item.Percent__c);
    });
    //console.log('total percent: '+totalpercent);
    if (totalpercent == 100) {
           this.isCorrect = true;
    }
    else{
        this.isCorrect = false;
    }
    //console.log('IScorrect Value inside function'+this.isCorrect);
    return this.isCorrect;  
}

closeModal() {
    this.dispatchEvent(new CloseActionScreenEvent());
}

}