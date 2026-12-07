import { LightningElement, track, api, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { loadStyle, loadScript } from 'lightning/platformResourceLoader';
import pickListValueDynamically from '@salesforce/apex/PaymentPlanCreationController.pickListValueDynamically';
import getPaymentEvents from '@salesforce/apex/PaymentPlanCreationController.getPaymentEvents';
import getInventory from '@salesforce/apex/PaymentPlanCreationController.getAllInventoryForBuilding';
import getArabicPaymentEvents from '@salesforce/apex/PaymentPlanCreationController.getArabicPaymentEvents';
import insertRecords from '@salesforce/apex/PaymentPlanCreationController.insertRecordsMultipleBuildings';
import { RefreshEvent } from 'lightning/refresh';
import { getRecord } from 'lightning/uiRecordApi';
const FIELDS = ['Building__c.Name', 'Building__c.Project__c'];
import getEligibileDiscountForBuilding from '@salesforce/apex/PaymentPlanCreationController.getEligibileDiscountForBuilding';
import getInitValues from '@salesforce/apex/PaymentPlanCreationController.getInitValues';
import getBuildingValues from '@salesforce/apex/PaymentPlanCreationController.getBuildingDetails';


export default class CreatePaymentPlanTab extends LightningElement {


    @api recordId;
    @track showSpinner = false;
    @track planTypeOptions = [];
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
    @track milesStoneRecs = [];
    @track arabicLabel = '';
    @track defaultPaymentSchedule = {};
    @track endDate;
    @track startDate;
    @track playmentPlanType = 'Date Based';
    @track showDPPlanSection = false;
    @track isDPPlanChecked = false;
    defaultPaymentPlan;
    isCorrect = true;
    isPercent = false;
    isButtonDisabled = false
    @track milestoneMap = new Map();
    @track buildingIdList; //mo
    @track buildingIds = new Set(); //mo
    @track listofDP = [];

    @track pdcPlanType = '';
    @track pdcPlanTypeOptions = [];
    @track isFGRChecked = false;// added by vikas

    

    get showPrimaryDueDate(){
        if(this.defaultPaymentSchedule?.Due_Type__c && this.defaultPaymentSchedule.Due_Type__c == 'Date Based'){
            return this.isDPPlanChecked;
        }else{
            return false;
        }
    }


    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            let buildingId = currentPageReference.state.recordId;
            if (buildingId != null && buildingId != undefined) {
                this.recordId = buildingId;
            }
        }
    }

    @track projectId = ''
    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    building({ data, error }) {
        if (data) {
            this.projectId = data.fields.Project__c.value;
            console.log('data ==>',JSON.stringify(data))
        } else {
            console.log('error ==>',JSON.stringify(error))
        }
    }

    duetypeparam = '';
    @wire(getPaymentEvents, { duetype: '$duetypeparam' })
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
            let modal = document.querySelectorAll(".slds-modal__container");
            console.log('modal ===>', modal);
            // const modalElements = this.template.querySelectorAll(".slds-modal__container");
            // console.log(modalElements);
            // modalElements.forEach(element => console.dir(element));

            const modalElements = this.template.querySelectorAll(".slds-modal__container");
            modalElements.forEach((element, index) => {
                console.log(`Element ${index + 1}:`, element.outerHTML);
            });

            // modal[0].style.minWidth = "90rem";
        } else if (error) {
            //console.log('::Error::' + JSON.stringify(error));
        }
    }
    processMilestones(milestones) {
        console.log('milestones stringify ==> ', JSON.stringify(milestones));
        this.milesStoneRecs = milestones
        milestones.forEach((mile) => {
            let milestoneEntry = { 'label': mile.Milestone_Event__c, 'value': mile.Name };
            this.eventsMapData[mile.Name] = mile.Id;
            if (mile.Milestone_Event__c == 'Immediate') {
                this.milestoneMap.get('Date Based') ? 
                    this.milestoneMap.set('Date Based', [...this.milestoneMap.get('Date Based'),milestoneEntry]) : 
                this.milestoneMap.set('Date Based', [milestoneEntry]);
                this.milestoneMap.get('Construction Based') ? 
                    this.milestoneMap.set('Construction Based', [...this.milestoneMap.get('Construction Based'),milestoneEntry]) : 
                this.milestoneMap.set('Construction Based', [milestoneEntry]);
            }
            else {
                if (this.milestoneMap.has(mile.Type__c)) {
                    console.log('milestoneEntry ==> ', JSON.stringify(milestoneEntry));
                    this.milestoneMap.get(mile.Type__c).push(milestoneEntry);
                } else {
                    this.milestoneMap.set(mile.Type__c, [milestoneEntry]);
                }
            }
        });
        const constructionMilestones = this.milestoneMap.get('Construction Based') || [];
        this.milestoneMap.set('Construction Based', this.orderConstructionMilestones(constructionMilestones));
        this.defaultPaymentSchedule.listOfMilestones = this.milestoneMap.get('Date Based');
        const dateBasedMilestones = this.milestoneMap.get('Date Based');
        const immediateMilestone = dateBasedMilestones.find(milestone => milestone.label === 'Immediate');
        this.defaultPaymentSchedule['Milestone_Event__c'] = immediateMilestone.value
        this.defaultPaymentSchedule['Due_Type__c'] = this.playmentPlanType;
        this.defaultPaymentSchedule['Payment_Milestone__c'] = this.eventsMapData[immediateMilestone.value];
        this.defaultPaymentSchedule['Milestone_Event_Arabic__c'] = this.paymentEventArabicOptions[immediateMilestone.value];
        console.log('this.defaultPaymentSchedule ==> ', JSON.stringify(this.defaultPaymentSchedule));
        let listofPayments = [];
        this.createRow(listofPayments);
        this.listofPayments = listofPayments;
    }

    orderConstructionMilestones(milestones) {
        const list = Array.isArray(milestones) ? [...milestones] : [];
        const immediate = [];
        const middle = [];
        const onCompletion = [];

        list.forEach((ms) => {
            const label = ms?.label?.toLowerCase?.();
            if (label === 'immediate') {
                immediate.push(ms);
            } else if (label === 'on completion') {
                onCompletion.push(ms);
            } else {
                middle.push(ms);
            }
        });

        return [ ...middle, ...onCompletion];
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
    @track inventorySize;

    @track eligibleDiscountOptions = [];
    @track eligibleDiscountRecordId = [];
    connectedCallback() {
        //console.log('::building Id' + this.recordId);
        //Changes added by Arundhati on 25-Oct-2024 for payment plan creation button before inventory approval
        getInventory({ recordId: this.recordId })
            .then(result => {
                console.log('Result of inventory===> ', result);
                console.log('Result length of inventory--> ', result.length)
                if (result.length > 0) {
                    getEligibileDiscountForBuilding({ recordId: this.recordId })
                        .then((eligibleDiscounts => {
                            if (eligibleDiscounts && eligibleDiscounts.length) {
                                const eligibleDiscountOptions = [];
                                eligibleDiscounts.forEach(itr => {
                                    eligibleDiscountOptions.push({ label: itr.Discount__r.Name, value: (itr.Id ? itr.Id : itr.id) });
                                });
                                this.eligibleDiscountOptions = eligibleDiscountOptions;
                                console.log('this.eligibleDiscountOptions: ', JSON.stringify(this.eligibleDiscountOptions));
                            }

                        }))
                        .catch(error => {
                            console.log('Error ===> ', error);
                        });
                    this.isButtonDisabled = false
                } else {
                }
            }).catch(error => {
                console.log('Error ===> ', error);
            })

        //Changes added by Arundhati on 25-Oct-2024 for payment plan creation button before inventory approval
        this.getPicklistValues({ 'sobjectType': 'Payment_Plan__c' }, 'Payment_Plan_Type__c');
        this.getPicklistValues({ 'sobjectType': 'Payment_Schedule__c' }, 'Installment__c');
        this.getPicklistValues({ 'sobjectType': 'Payment_Schedule__c' }, 'Due_Type__c');
        this.getPicklistValues({ 'sobjectType': 'Payment_Plan__c' }, 'Type__c');

        this.listofDP = [];
        this.defaultPaymentSchedule.index = 1;
        this.defaultPaymentSchedule.showDpSplit = false;
        this.defaultPaymentSchedule.Name = null;
        this.defaultPaymentSchedule.Installment__c = 'DP';
        this.defaultPaymentSchedule.Due_Type__c = '';
        this.defaultPaymentSchedule.Percent__c = null;
        this.defaultPaymentSchedule.Milestone_Event__c = 'Immediate';
        if(this.listofDP.length === 0) this.listofDP.push(this.defaultPaymentSchedule);
        console.log("listofDP ===>", JSON.stringify(this.listofDP));
        this.monthlyPaymentPlanObj = { 'IsMonthlyIsntallmentPlan': false, 'NumberOfMonths': 0, 'PercentForMonthlyInstallment': 0, 'IsProceedDisabled': true };
        
    }


    @track isDPSplit;
 
    addDPSplitRow(event) {
        let rowIndex = event?.target?.dataset?.index ? parseInt(event.target.dataset.index, 10) : this.listofDP.length - 1;
        let newRow = JSON.parse(JSON.stringify(this.defaultPaymentSchedule));
        let showDueDate = this.isDPPlanChecked && this.playmentPlanType == 'Date Based';
        newRow.showDueDate = showDueDate;
        this.listofDP.splice(rowIndex + 1, 0, newRow);
    

        this.listofDP = this.listofDP.map((dp, idx) => {
            return { ...dp, showDpSplit: idx !== 0, index: idx };
        });
    }
    

    removeDPSplitRow(event) {
        const rowIndex = parseInt(event.target.dataset.index, 10);
        this.listofDP.splice(rowIndex, 1);
        this.listofDP = this.listofDP.map((dp, idx) => ({ ...dp, index: idx }));
        if (this.listofDP.length === 1) {
            this.isDPSplit = false;
        }
    }
    
    @track buildingMap = {};
    handleBuildingChange(event) {
        const recordId = event.target.dataset.id; 
        const fieldName = event.target.name; 
        const fieldValue = event.target.value;
        if (!this.buildingMap[recordId]) {
            this.buildingMap[recordId] = {};
        }
        this.buildingMap[recordId][fieldName] = fieldValue;
    }

    createRow(listofPayments) {
        let paymentStructure = {};
        paymentStructure.index = listofPayments.length > 0 ? listofPayments[listofPayments.length - 1].index + 1 : 1;
        paymentStructure.Name = null;
        paymentStructure.Percent__c = null;
        paymentStructure.Due_Type__c = this.playmentPlanType;        
        paymentStructure.showDueDate = this.isDPPlanChecked && this.playmentPlanType == 'Date Based';
        if(paymentStructure.showDueDate){
            console.log('init due date');
            // this.listofPayments[i]['Date__c'] = null;
        }
        paymentStructure.Installment__c = 'I' + String(paymentStructure.index).padStart(4, '0');  
        paymentStructure.Is_Bullet_Payment__c = false; //added by Adarsh to render Bullet Payment checkbox  
        console.log('New payment structure:', paymentStructure);
        listofPayments.push(paymentStructure);
        this.updateMileStone(paymentStructure);
    }
    
    updateMileStone(paymentStructure) {
        const index = paymentStructure.index;
        console.log('Updating milestone for index:', paymentStructure);

        const milestoneRecord = this.milesStoneRecs.find((mile) => mile.Milestone_Event__c === 'Immediate');
        if (milestoneRecord) {
            paymentStructure.Milestone_Event__c = milestoneRecord.Name;
            paymentStructure.Milestone_Event_Arabic__c = this.paymentEventArabicOptions[milestoneRecord.Name];
            paymentStructure.listOfMilestones = this.playmentPlanType === 'Date Based' 
                ? this.milestoneMap.get('Date Based') 
                : this.milestoneMap.get('Construction Based');            
        } else {
            console.log('this.defaultPaymentSchedule ==>',JSON.stringify(this.defaultPaymentSchedule))
            paymentStructure.Milestone_Event__c = this.defaultPaymentSchedule.Name;
            paymentStructure.Milestone_Event_Arabic__c = this.paymentEventArabicOptions[this.defaultPaymentSchedule.Name];
            paymentStructure.listOfMilestones = this.playmentPlanType === 'Date Based' 
                ? this.milestoneMap.get('Date Based') 
                : this.milestoneMap.get('Construction Based');
            console.log('No matching milestone record found for "Immediate".');
        }
    console.log('Milestone updated for index:', index, paymentStructure);
    }

    updateOptions(value) {
        let mileOptions = value === 'Date Based'  
            ? this.milestoneMap.get('Date Based') 
            : this.milestoneMap.get('Construction Based'); 
        this.listofPayments = this.listofPayments.map(payment => {
            return {
                ...payment,
                listOfMilestones: mileOptions
            };
        });
    
        console.log('Updated listOfPayments with listOfMilestones:', this.listofPayments);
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
            listofPayments[i].Installment__c = this.generateIncrementalId("I", i);
        }
        console.log("listofPayments Updated ==>", JSON.stringify(listofPayments));
        this.listofPayments = listofPayments;
    }

    generateIncrementalId(base, lastNumber) {
        console.log("base ==>", base);
        console.log("lastNumber ==>", lastNumber);
        const incrementedNumber = lastNumber + 1; 
        const numberStr = incrementedNumber.toString().padStart(4, '0'); 
        return `${base}${numberStr}`; 
    }

    getPicklistValues(objName, fieldName) {
        pickListValueDynamically({ customObjInfo: objName, selectPicklistApi: fieldName })
            .then(result => {
                //console.log('===>result' + JSON.stringify(result));
                if (fieldName == 'Payment_Plan_Type__c') {
                    this.planTypeOptions = result;
                }
                if (fieldName == 'Installment__c') {
                    this.installmentOptions = result;
                }
                if (fieldName == 'Due_Type__c') {
                    this.dueTypeOptions = result;
                }
                if(fieldName == 'Type__c'){
                  this.pdcPlanTypeOptions = result;
               }
             })
            .catch(err => {
                //console.log(':::error in picklist' + JSON.stringify(err));
            });
    }
    handleMonthlyInstallmentPlan(event) {
        if (event.target.name == 'monthlyInstallment') {
            this.monthlyPaymentPlanObj.IsMonthlyIsntallmentPlan = event.target.checked;
            const checkbox = this.template.querySelector('input[name="Default_Plan__c"]');
            if (checkbox) {
                checkbox.checked = false;
            }
            //console.log('monthly installment check clicked');
        }
        if (event.target.name == 'numberOfMonths') {
            this.monthlyPaymentPlanObj.NumberOfMonths = event.target.value;
            //console.log('numberOfMonths clicked');
        }
        if (event.target.name == 'monthlyPercentage') {
            this.monthlyPaymentPlanObj.PercentForMonthlyInstallment = event.target.value;
            //console.log('monthlyPercentage clicked');
        }
        if (this.monthlyPaymentPlanObj.IsMonthlyIsntallmentPlan && this.monthlyPaymentPlanObj.NumberOfMonths > 0 && this.monthlyPaymentPlanObj.PercentForMonthlyInstallment > 0) {
            this.monthlyPaymentPlanObj.IsProceedDisabled = false;
        } else {
            this.monthlyPaymentPlanObj.IsProceedDisabled = true;
        }
    }
    proceedMonthlyInstallment() {
        //console.log('proceed clicked');
        this.listofPayments = [];
        for (var i = 0; i < this.monthlyPaymentPlanObj.NumberOfMonths; i++) {
            this.createRowForMonthlyInstallments();
        }

    }
    createRowForMonthlyInstallments() {
        let paymentStructure = {};
        if (this.listofPayments.length > 0) {
            paymentStructure.index = this.listofPayments[this.listofPayments.length - 1].index + 1;
        } else {
            paymentStructure.index = 1;
        }
        let installmentLength = this.listofPayments.length + 1;
        let installmentValue = 'I' + installmentLength.toString().padStart(4, '0');

        // let installmentValue = (installmentLength > 0 && installmentLength < 10) ? 'I000' + (parseInt(this.listofPayments.length) + 1) : (installmentLength >= 10 && installmentLength < 100) ? 'I00' + (parseInt(this.listofPayments.length) + 1) : 'I0' + (parseInt(this.listofPayments.length) + 1);
        
        paymentStructure.Name = null;
        paymentStructure.Installment__c = installmentValue;
        paymentStructure.Due_Type__c = this.playmentPlanType;
        paymentStructure.Percent__c = this.monthlyPaymentPlanObj.PercentForMonthlyInstallment;
        paymentStructure.listOfMilestones = this.milestoneMap.get(this.playmentPlanType);
        paymentStructure.Milestone_Event__c = 'Due On';
        paymentStructure.Milestone_Event_Arabic__c = this.paymentEventArabicOptions['Due On'];
        paymentStructure.disableInstallment = (installmentValue != undefined && installmentValue != null && installmentValue != '') ? false : true; //added by ravi to render Installment mode
        this.listofPayments.push(paymentStructure);
        // this.monthlyPaymentPlanObj.IsProceedDisabled = this.listofPayments.length > 2 ? true : false;
    }
    handleDefaultPaymentChange(event) {
        console.log('inside handleDefaultPaymentChange');
        let value = event.target.value;
        let fieldName = event.target.name;
        this.defaultPaymentSchedule[fieldName] = value;
        if (fieldName == 'Milestone_Event__c') {
            this.defaultPaymentSchedule['Milestone_Event__c'] = value;
            this.defaultPaymentSchedule['Payment_Milestone__c'] = this.eventsMapData[value];
            this.defaultPaymentSchedule['Milestone_Event_Arabic__c'] = this.paymentEventArabicOptions[value];
        }

        if (fieldName == 'Due_Type__c') {
            this.defaultPaymentSchedule.listOfMilestones = this.milestoneMap.has(value) ? this.milestoneMap.get(value) : null;
        }
        if (fieldName == 'Date__c') {
            this.defaultPaymentSchedule.Date__c = value;
        }

    }

    handlePaymentChange(event) {
        let index = event.target.dataset.id;
        let fieldName = event.target.name;
        let value = event.target.value;
        if (fieldName == 'Due_Type__c') {
            this.listofPayments.filter((item) => {
                if (item.index === parseInt(index)) {
                    console.log('index found ==> ', item.index);
                    this.milesStoneRecs.forEach((mile) => {
                        if (mile.Milestone_Event__c == 'Immediate') {
                            this.listofPayments[parseInt(index) - 1]['Milestone_Event__c'] = mile.Name;
                            this.listofPayments[parseInt(index) - 1]['Milestone_Event_Arabic__c'] = this.paymentEventArabicOptions[mile.Name];
                            this.listofPayments[parseInt(index) - 1].listOfMilestones = value == 'Date Based' ? this.milestoneMap.get('Date Based') : this.milestoneMap.get('Construction Based');
                        }
                    })

                }
            })
        }
        for (let i = 0; i < this.listofPayments.length; i++) {
            if (this.listofPayments[i].index === parseInt(index)) {
                this.listofPayments[i][fieldName] = value;
                if(fieldName == 'Due_Type__c'){
                    this.listofPayments[i]['showDueDate'] = (this.isDPPlanChecked && value == 'Date Based');
                }
                else if(fieldName == 'Date__c'){
                    this.listofPayments[i]['Date__c'] = value;
                }
                if (fieldName == 'Milestone_Event__c') {
                    this.listofPayments[i]['Payment_Milestone__c'] = this.eventsMapData[value];
                    this.listofPayments[i]['Sequence__c'] = i + 1;
                    this.listofPayments[i]['Milestone_Event_Arabic__c'] = this.paymentEventArabicOptions[value];
                }

            }
        }
        console.log(':::payments::' + JSON.stringify(this.listofPayments));
    }

    handlePaymentChangeDP(event) {
        const fieldName = event.target.name;
        const rowId = event.target.dataset.id;
        const value = event.target.value;
    
        const dpIndex = this.listofDP.findIndex(dp => dp.index == rowId);
        if (dpIndex === -1) return;
    
        this.listofDP[dpIndex][fieldName] = value;
    
        if (fieldName === 'Milestone_Event__c') {
            this.listofDP[dpIndex]['Payment_Milestone__c'] = this.eventsMapData[value];
            this.listofDP[dpIndex]['Milestone_Event_Arabic__c'] = this.paymentEventArabicOptions[value];
        }
    
        if (fieldName === 'Due_Type__c') {
            this.listofDP[dpIndex].showDueDate = (this.isDPPlanChecked && value == 'Date Based');
            this.listofDP[dpIndex].listOfMilestones = this.milestoneMap.has(value) 
                ? this.milestoneMap.get(value) 
                : [];
        }
    }
    


    showToastFunction(title, msg, theme) {
        const event = new ShowToastEvent({
            title: title,
            message: msg,
            variant: theme,

        });
        this.dispatchEvent(event);
    }

    handleChange(event) {
        //console.log('::inside handleChange:::');
        let fieldName = event.target.name;
        let fieldValue = event.target.value;
        //console.log('defaultPaymentPlan ::::: '+ this.defaultPaymentPlan);
        if (fieldName == 'Payment_Plan_Type__c') {
            this.playmentPlanType = fieldValue;
            this.listofPayments = this.listofPayments.map(data => {
                data.Due_Type__c = fieldValue;
                data.showDueDate = (fieldValue == 'Date Based');
                console.log('data.showDueDate: ',data.showDueDate,'  this.playmentPlanType: ', fieldValue, ' this.playmentPlanType == Date Based', (fieldValue == 'Date Based'));
                return data;
            });
            this.updateOptions(fieldValue);

            this.listofDP = this.listofDP.map(data => {
                data.Due_Type__c = fieldValue;
                data.showDueDate = (fieldValue == 'Date Based');
                data.listOfMilestones = this.milestoneMap.get(fieldValue);
                return data;
            });

        }
        if (fieldName == 'End_Date__c') {
            this.endDate = fieldValue;
        }
        if (fieldName == 'Start_Date__c') {
            this.startDate = fieldValue;
        }
        if (fieldName == 'withRoi') {
            console.log('100% with EOI changed: ', event.target.checked);
            this.paymentPlanToInsert['X100_With_ROI__c'] = event.target.checked;
        }
        this.paymentPlanToInsert['sobjectType'] = 'Payment_Plan__c';
        this.paymentPlanToInsert['Building__c'] = this.recordId;
        this.paymentPlanToInsert['Project__c'] = this.projectId;        
        this.paymentPlanToInsert['Active__c'] = false;
        if (this.defaultPaymentPlan === 'on' || this.defaultPaymentPlan == true) {
            this.paymentPlanToInsert['Default_Plan__c'] = true;
        } else {
            this.paymentPlanToInsert['Default_Plan__c'] = false;
        }
        this.paymentPlanToInsert['DP_Plan__c'] = this.isDPPlanChecked;
        if (fieldName != 'Default_Plan__c') {
            this.paymentPlanToInsert[fieldName] = fieldValue;
        }
        // added by vikas
        if(fieldName == 'is_FGR__c'){
            this.isFGRChecked = event.target.checked;
            this.paymentPlanToInsert['is_FGR__c'] = event.target.checked;
        }
    }

    handleDefaultChange(event) {
        //console.log('::::: handleDefaultChangeONE ::::: '+event.target.checked);
        //console.log('::::: handleDefaultChange TWO ::::: '+event.target.value);
        this.defaultPaymentPlan = event.target.checked;
        const checkbox = this.template.querySelector('input[name="monthlyInstallment"]');
        if (checkbox) {
            checkbox.checked = false;
            this.monthlyPaymentPlanObj.IsMonthlyIsntallmentPlan = false;
            this.monthlyPaymentPlanObj.NumberOfMonths = 0;
            this.monthlyPaymentPlanObj.PercentForMonthlyInstallment = 0;
            this.monthlyPaymentPlanObj.IsProceedDisabled = false;
            this.handleRendering();
        }
        this.handleChange(event);
    }
    handleRendering(){
        this.listofPayments = this.listofPayments.filter(item => 
            item.Installment__c === 'DP' || item.Installment__c === 'I0001'
        );
    }

    get showdefaultCheck(){
        if(this.dpPlanValue == 'No'){
            return true;
        }else{
            return false;
        }
    }

    get dpPlanOptions() {
        return [
            { label: 'Yes', value: 'Yes' },
            { label: 'No', value: 'No' }
        ];
    }
    dpPlanValue;
    handleDPPlanListChange(event) {
        this.dpPlanValue = event.detail.value;

        this.isDPPlanChecked = this.dpPlanValue === 'Yes';

        if(this.isDPPlanChecked){
            this.listofDP = [];
            this.listofDP.push(this.defaultPaymentSchedule);

        }
    
        this.handleChange(event);
    }


    handleDPPlanChange(event) {
        //console.log('::::: handleDefaultChangeONE ::::: '+event.target.checked);
        //console.log('::::: handleDefaultChange TWO ::::: '+event.target.value);
        this.isDPPlanChecked = event.target.checked;
        this.handleChange(event);
    }
    removeTempObj(tempObj) {
        delete tempObj.listOfMilestones;
        return tempObj;
    }
    handleSave() {
        console.log('::this.paymentPlanToInsert::', JSON.stringify(this.paymentPlanToInsert));
        console.log('this.validateFields() ==> ', this.validateFields());
        console.log('this.validateFields() ==> ', this.validateFields(), ' this.validatePercentValue() ==> ', this.validatePercentValue());
        if (this.validateFields() && this.validatePercentValue()) {
            console.log('inside handle save if');
            console.log('before insert this.listofPayments ==> ', JSON.stringify(this.listofPayments));
            let tempListOfPaymentRecords = [];

            const mappedlistofDP = this.listofDP.map(record => {
                let newRecord = { ...record };
                delete newRecord.listOfMilestones;
                delete newRecord.showDueDate;
                return newRecord;
            });
            
            this.paymentPlanToInsert.DP_Split__c = this.listofDP.length > 1 ? 'Yes' : 'No';

            tempListOfPaymentRecords.push(...mappedlistofDP);


            const listOfPaymentRecords = this.listofPayments.map(record => {
                let newRecord = { ...record };
                delete newRecord.listOfMilestones;
                delete newRecord.showDueDate;
                return newRecord;
            });

            tempListOfPaymentRecords.push(...listOfPaymentRecords);

            console.log('after remove tempListOfPaymentRecords 11==> ', JSON.stringify(tempListOfPaymentRecords));
            console.log('before insert this.defaultPaymentSchedule ==> ', JSON.stringify(this.defaultPaymentSchedule));
          
            console.log('after remove tempListOfPaymentRecords 22==> ', JSON.stringify(tempListOfPaymentRecords));
            if (this.endDate) {
                const givenDate = new Date(this.endDate);
                const today = new Date();
                givenDate.setHours(0, 0, 0, 0);
                today.setHours(0, 0, 0, 0);
                const startDate = new Date(this.startDate);
                startDate.setHours(0, 0, 0, 0);
                console.log('givenDate...' + givenDate);
                console.log('today...' + today);
                if (givenDate < today) {
                    console.log('before show');
                    this.showToastFunction('Error', 'End Date cannot be in the past', 'error');
                    console.log('after show');
                    this.isLoading = false;
                    return;
                } else if (givenDate < startDate) {
                    this.showToastFunction('Error', 'End Date cannot be less than start date', 'error');
                    this.isLoading = false;
                    return;
                }
            }

            this.isPercent = false;
            this.showSpinner = true;
            this.isButtonDisabled = true;
            /* let tempListOfPaymentRecords = [];
            tempListOfPaymentRecords = tempListOfPaymentRecords.concat(this.listofPayments);
            tempListOfPaymentRecords.push(this.defaultPaymentSchedule); */

            insertRecords({
                paymentStructure: JSON.stringify(tempListOfPaymentRecords),
                paymentPlan: this.paymentPlanToInsert,
                monthlypaymentoption: JSON.stringify(this.monthlyPaymentPlanObj),
                buildingIds : Array.from(this.buildingIds),
                buildingMap : this.buildingMap
            })
                .then(result => {
                    //console.log('::Result::' + JSON.stringify(result));
                    const event = new ShowToastEvent({
                        title: 'Success',
                        message: 'Payment plans created Successfully',
                        variant: 'success',
                        mode: 'sticky'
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
                    this.isButtonDisabled = false;
                 
                  
                });
        } else if (!this.validatePercentValue()) {
            console.log('inside handle save else');
            this.isPercent = true;
        }
        //console.log('outside else ispercent::: '+ JSON.stringify(this.isPercent));
    }

    validateFields() {
        var isValid = true;
        
        this.template.querySelectorAll('.validate').forEach(element => {
            if ((element.value == '' || element.value == undefined)) {
                console.log(':::::report validity::::');
                element.reportValidity();
                isValid = false;
            }
            else {
            element.setCustomValidity('');
            element.reportValidity();
        }
        });
        //console.log('::isvalid::', isValid);
        return isValid;
    }

    @track totalPercentage = 0;
    validatePercentValue() {

        let totalpercent = 0;
      
        this.listofDP.forEach(item => {
            totalpercent += Number(item.Percent__c) || 0;
        });

        this.listofPayments.forEach((item) => {
            totalpercent = Number(totalpercent) + Number(item.Percent__c);
        });
        //console.log('total percent: '+totalpercent);
        if (totalpercent == 100) {
            this.isCorrect = true;
        }
        else {
            this.isCorrect = false;
        }
        //console.log('IScorrect Value inside function'+this.isCorrect);
        this.totalPercentage = totalpercent;
        return this.isCorrect;
    }

    closeModal() {
        location.reload(true);
        this.dispatchEvent(new CloseActionScreenEvent());
    }
    get listOfPaymentSize(){
        if(Array.isArray(this.listofPayments) && this.listofPayments.length > 0){
            if (this.paymentPlanToInsert.hasOwnProperty('X100_With_ROI__c')) {
                this.paymentPlanToInsert['X100_With_ROI__c'] = false;
                console.log('X100_With_ROI__c becomes false');
            }
            return false;
        }else{
            return true;
        }
        // Array.isArray(this.listofPayments) && this.listofPayments.length > 0 ? true : false;

    }
    //mo change
    handlebuildingChange(event){
        console.log(event.detail.recordId);
        if(event.detail.recordId){
            this.buildingIds.add(event.detail.recordId);
            this.addBuildingRow();
         }
        
    }

    displayInfo = {
        primaryField: 'Name',
        additionalFields: ['Building_Code__c'],
    };


    addBuildingRow(event){
        console.log(this.buildingIds.size);
        if(this.buildingIds.size > 0) {
            getBuildingValues({ buildingIds : Array.from(this.buildingIds) })
            .then(result => {
                console.log(JSON.stringify(result));
                this.buildingIdList = result;
                console.log(JSON.stringify(this.buildingIdList));
            })
            .catch(error => {
                console.log('Error ===> ', error);
            });
        } 
    }

    removeBuildingRow(event){
        let toBeDeletedRowId = event.target.name;
        let buildingIdList = [];
        for (let i = 0; i < this.buildingIdList.length; i++) {
            let tempRecord = Object.assign({}, this.buildingIdList[i]); //cloning object
            if (tempRecord.Id !== toBeDeletedRowId) {
                buildingIdList.push(tempRecord);
            }
        }
        this.buildingIds.delete(toBeDeletedRowId);

        this.buildingIdList = buildingIdList;
    }

    
}