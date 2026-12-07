import { LightningElement, wire, track, api } from 'lwc';
import OBJECT_INFO from '@salesforce/schema/Buyer__c';
import getPicklistValueSet from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.getPicklistValueSet';
import getDocumentsToUpload from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.getDocumentsToUpload';
//import { getRecord } from 'lightning/uiRecordApi';
import createBuyer from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.createBuyer';
//import saveDraft from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.saveDraft';
import getExistingBuyers from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.getExistingBuyers';
//import getDraftBuyersDetails from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.getDraftBuyersDetails';
import getDependantValuesOfPlatformSource from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.getDependantValuesOfPlatformSource';
import getDependantValuesOfChannel from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.getDependantValuesOfChannel';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import getJointBuyerForUnit from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.getJointBuyerForUnit';
import getAccountRecordType from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.getAccountRecordType';
import getSalesBookingSPAStatus from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.getSalesBookingSPAStatus';
//import USER_ID from '@salesforce/user/Id';
//import PROFILE_NAME_FIELD from '@salesforce/schema/User.Profile.Name';
import isSalesAdmin from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.isSalesAdmin';
import getAccountIdAndUnitId from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.getAccountIdAndUnitId';
import getOQOODDetails from '@salesforce/apex/CreateNewBuyerAdditionOfJBController.getOQOODDetails';
import associateCaseNContentVersions from '@salesforce/apex/LWCUtilController.associateCaseNContentVersions';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import CITY_FIELD from '@salesforce/schema/Buyer__c.AllCities__c';
import { CurrentPageReference } from 'lightning/navigation';

export default class CreateNewBuyersForAdditionOfJB extends NavigationMixin(LightningElement) {

    @api recordId;
    @api accountId;
    @api additionJointBuyer = []
    @api customerUnitId;
    @api caseRecordType;
    @api cuDetails = {};
    @api doclistComplaint = [];
    @track today
    @track documentmap = new Map();
    @track dob;
    @track age;
    showSpinner = false;
    @track isPassportReq = true
    @track isPassportReqJb = true
    showDetails = false;
    @track regexPattern = '';
    showScreen1 = true;
    showScreen2 = false;
    salesBookingId = '';
    oldCustomerUnitId;
    @track buyerPrimaryData = { 'noOfJointBuyer': '1' }; // to save buyer data from primary form

    get dateType() {
        if (this.buyerPrimaryData.Buyer_Type__c == 'Individual') {
            return 'Date Of Birth';
        }
        if (this.buyerPrimaryData.Buyer_Type__c == 'Corporate') {
            return 'Company Registration Date';
        }
    }

    @track buyerTypeValueSet;
    selectedBuyerType;
    @track buyerCountryValueSet;
    @track jbBuyerCountryValueSet
    selectedBuyerCountry;
    @track buyerNationalityValueSet;
    selectedBuyerNationality;
    @track realtionTypeValueSet;
    @track minorAgeCheck = '21'
    @track jbCountValueSet;
    selectedJbCount;
    unitPresent = false
    // @track isNextVisible = true
    @track isEditVisible = false
    disablePrimaryFormfields = false;
    @track mobileCountryCodeValueSet;
    // @track requestTypeValueSet;
    // @track requestSubTypeValueSet;
    @track channelValueSetForPrimaryBuyer = [];
    @track platformSourceValueSetForPrimaryBuyer = [];
    @track mediumValueSetForPrimaryBuyer = [];
    @track channelValueSetForJointBuyer = [];
    @track platformSourceValueSetForJointBuyer = [];
    @track mediumValueSetForJointBuyer = [];
    @track normalValue = [{ 'label': 'Add Joint Buyer', 'value': 'Add Joint Buyer' }, { 'label': 'Remove Joint Buyer', 'value': 'Remove Joint Buyer' }, { 'label': 'Resale', 'value': 'Resale' }];
    @track successorValue = [{ 'label': 'Resale', 'value': 'Resale' }];
    @track lstJointBuyers = new Array();
    trigger = 0;
    @track primaryBuyer = { 'Channel__c': 'Self' }; // to store data of primary buyer 
    @track showIndivFields = false;
    @track showCorpField = false;
    @track titleValueSet = [];
    @track docList = [];
    @track docListIndividual = [];
    @track docListCorporate = [];
    @track docListAdditional = [];
    @track uploadedDocList = [];
    @track mapDoc = new Map();
    @track reqSubTypeAction = { 'showReqSubType': false };
    @track cityOptions = [];
    totalPercentCount = 0;
    totalPercentExistingCount = 0;

    listOfBuyersExistingPlusNew;
    tableHeaders = ['Name', 'Email', 'Action Type', 'Ownership Percentage'];

    showExistingBuyer = false;

    isCustomerPOA = false;
    @track isOqoodCopy = false


    isSPAExecuted = false;

    get individualBuyer() {
        this.trigger = 0;
        console.log('test individualBuyer');

        if (this.buyerPrimaryData.Buyer_Type__c == 'Individual') {
            this.showIndivFields = true;
            this.showCorpField = false;

        } else {
            this.showIndivFields = false;
        }

        if (this.buyerPrimaryData.Buyer_Type__c == 'Individual' && this.disablePrimaryFormfields) {
            return true;
        } else {
            return false;
        }
    }
    /*getUnitDetails(){
        getUnitDetailsSF({
            'unitId' :
             this.customerUnitId
            }).then((data)=>{
                console.log('Buyers Details', JSON.stringify(data));
                this. = data; // F
            }).catch((error)=>{
                console.log('Error ', error);
            });
    }*/
    @api salesBookingId = "";
    @track isAdmin = false;

    @wire(isSalesAdmin)
    wiredIsSalesAdmin({ error, data }) {
        console.log('wiredIsSalesAdmin data =>', data);
        if (data) {
            this.isAdmin = data;
            console.log('User is Sales Admin:', this.isAdmin);
        } else if (error) {
            console.error('Error fetching profile:', error);
        }
    }
   
    getBuyersDetails() {
        getJointBuyerForUnit({
            'salesBookingId':
                this.salesBookingId
        }).then((data) => {
            console.log('Buyers Details', JSON.stringify(data));
            this.listOfBuyersExistingPlusNew = data; // From Existing DAta (Retained)

            let buyerObj = {};
            buyerObj.EmailId = this.primaryBuyer.Email__c;
            buyerObj.OwnershipPercent = Number(this.primaryBuyer.Ownership_Percentage__c);
            console.log('Corporate buyer ==>', this.primaryBuyer.Name)
            if (this.primaryBuyer.First_Name__c == undefined && this.primaryBuyer.Last_Name__c == undefined) {
                buyerObj.Name = this.primaryBuyer.Name
            } else {
                buyerObj.Name = this.primaryBuyer.First_Name__c + ' ' + this.primaryBuyer.Last_Name__c;
            }
            buyerObj.actionType = 'Added';
            buyerObj.buyerMobile = this.primaryBuyer.Mobile__c;
            this.listOfBuyersExistingPlusNew.push(buyerObj); // Primary joint buyer (default one)

            this.lstJointBuyers.forEach(currentItem => { // add all joint buyer (additional add buyer)
                let currentItemObj = {};
                currentItemObj.EmailId = currentItem.Email__c;
                currentItemObj.OwnershipPercent = Number(currentItem.Ownership_Percentage__c);
                if (currentItem.First_Name__c == undefined && currentItem.Last_Name__c == undefined) {
                    currentItemObj.Name = currentItem.Name
                } else {
                    currentItemObj.Name = currentItem.First_Name__c + ' ' + currentItem.Last_Name__c;
                }
                currentItemObj.actionType = 'Added';
                currentItemObj.buyerMobile = currentItem.Mobile__c;
                this.listOfBuyersExistingPlusNew.push(currentItemObj);
            });
            /*this.totalPercentExistingCount = 0;
            for(let i=0; i<this.listOfBuyersExistingPlusNew.length;i++) {
                this.totalPercentExistingCount += this.listOfBuyersExistingPlusNew[i].OwnershipPercent;
            }*/
            this.calculateTotalOwnershipPercentage();
        }).catch((error) => {
            console.log('Error ', error);
        });
    }

    handleOwnershipChange(event) {
        const buyerId = event.target.dataset.id;
        console.log('buyerId=====>', buyerId)
        const buyerMobile = event.target.dataset.mobile;
        console.log('buyerMobile=====>', buyerMobile)
        console.log('ownership percentage ', event.target.value)
        let newOwnershipPercent
        //Changes added by Arundhati on 28-Nov-2024 to make ownership percent 0 if its field is kept empty
        if (event.target.value == '' || event.target.value <= '0') {
            //this.showToast('Ownership Percentage Error', 'Ownership percentage should be greater than 0', 'error');
            this.checkOwnershipPercent()
        } else {
            newOwnershipPercent = parseFloat(event.target.value);
        }
        //Changes added by Arundhati on 28-Nov-2024 to make ownership percent 0 if its field is kept empty
        this.listOfBuyersExistingPlusNew = this.listOfBuyersExistingPlusNew.map(buyer => {
            if ((!buyerId && buyerMobile && buyerMobile === buyer.buyerMobile) || (buyerId && buyer.buyerId === buyerId)) {
                buyer.OwnershipPercent = newOwnershipPercent;
                console.log('new ownership percentage ', newOwnershipPercent)
            }
            return buyer;
        });

        this.calculateTotalOwnershipPercentage();
    }

    calculateTotalOwnershipPercentage() {
        console.log('Calculating total ownership percentage...');
        this.totalPercentExistingCount = this.listOfBuyersExistingPlusNew.reduce((total, buyer) => {
            return total + (buyer.OwnershipPercent ? parseFloat(buyer.OwnershipPercent) : 0);
        }, 0);
        console.log('Total Ownership Percentage:', this.totalPercentExistingCount);

        if (this.totalPercentExistingCount > 100) {
            //  this.showToast('Ownership Percentage Error', 'Ownership percentage should be 100 exactly', 'error');
        }


        //this.showToast('Ownership Percentage Error', 'Ownership percentage should be greater than 0', 'error');


    }

    get corporateBuyer() {
        this.trigger = 0;
        console.log('coportate  individualBuyer');

        if (this.buyerPrimaryData.Buyer_Type__c == 'Corporate') {
            this.showIndivFields = false;
            this.showCorpField = true;
        } else {
            this.showCorpField = false;

        }

        if (this.buyerPrimaryData.Buyer_Type__c == 'Corporate' && this.disablePrimaryFormfields) {
            return true;
        } else {
            return false;
        }
    }

    get disableAddJB() {
        console.log('no of byrs ', this.buyerPrimaryData.noOfJointBuyer);
        console.log('current  ', this.lstJointBuyers.length);
        if (this.buyerPrimaryData.noOfJointBuyer > 1 && this.buyerPrimaryData.noOfJointBuyer - 1 > this.lstJointBuyers.length) {
            return false;
        }
        return true;
    }

    get maxDate() {
        const today = new Date();
        let year;
        if (this.dateType == 'Date Of Birth') {
            year = today.getFullYear() - 1;
        } else if (this.dateType == 'Company Registration Date') {
            year = today.getFullYear();
        }

        const month = String(today.getMonth() + 1).padStart(2, '0');
        const day = String(today.getDate()).padStart(2, '0');

        let maxDate = `${year}-${month}-${day}`;

        return maxDate;
    }

    mapBuyerAndDocs = new Map();

    @track agencyDetails = {};

    @track POADetail = {};
    //@track lstBuyerPOA = [{'docName' : 'Buyer Power Of Atorney' , 'required' : true}];
    //@track lstSellerPOA = [{'docName' : 'Seller Power Of Atorney' , 'required' : true}];

    @track showButtons = false;

    // get showCourtOrders(){
    //     if(this.buyerPrimaryData.Request_Type__c == 'Successor'){
    //         return true;
    //     }
    //     return false;
    // }

    // get assignmentFees(){
    //     if(this.buyerPrimaryData.Request_Type__c == 'Normal'){
    //         return this.cuDetails.Project__r.Assignment_Fee_Off_Plan__c;
    //     }else if(this.buyerPrimaryData.Request_Type__c == 'Successor'){
    //         return 0;
    //     }else{
    //         return '';
    //     }
    // }

    @track cseObj = {};
    @track mode;
    @track isDraftMode = false;

    @api set draftedCase(obj) {

        this.cseObj = obj;
        console.log('Check case setting ', JSON.stringify(obj));
        if (obj.Id != undefined) {
            this.mode = 'draft';
        } else {
            this.mode = 'normal';
        }


    }

    get draftedCase() {
        return this.obj;
    }

    @track mapSafeToSubmit = new Map();

    get disableOwnershipPercentage() {
        if (Number(this.buyerPrimaryData.noOfJointBuyer) == 0) {
            this.primaryBuyer.Ownership_Percentage__c = 100;
            return true;
        } else {
            return false;
        }
    }

    setDlt = new Set();

    /*get showPOASection(){
        if(this.buyerPrimaryData.Buyer_POA || this.buyerPrimaryData.Seller_POA){
            return true;
        }
        return false;
    }*/

    @track isFirst = true;

    get showArabicNames() {
        if (this.cuDetails.Project__r != undefined && this.cuDetails.Project__r != null && this.cuDetails.Project__r != '') {
            if (this.cuDetails.Project__r.Country__c == 'United Arab Emirates' || this.cuDetails.Project__r.Country__c == 'Qatar' || this.cuDetails.Project__r.Country__c == 'Oman' || this.cuDetails.Project__r.Country__c == 'Saudi Arabia') {
                return true;
            } else {
                return false;
            }
        }
        return false;
    }

    /*constructor() {
        super();
        console.log('Constructor in action ');

        this.initializeComponent();

    }*/
        getUrlParamValue(url, key) {
            return new URL(url).searchParams.get(key);
        }
    connectedCallback() {

       // console.log("362 salesBookingId==>", this.salesBookingId);
        this.initializeComponent();
        // getbuyers
        //

       
        // this.today = new Date().toISOString().slice(0, 10);
      //   console.log(this.customerUnitId + 'UnitId');
       //  this.fetchCustomerUnitData();
        // console.log('recordId ===> ', this.recordId)
        const param = 'salesBookingId';
        console.log('window.location.href ::::: ' + window.location.href);
        this.strRecordId = this.getUrlParamValue(window.location.href, param);
        this.salesBookingId = this.getUrlParamValue(window.location.href, 'salesBookingId');
        this.accountId = this.getUrlParamValue(window.location.href, 'accountId');
        console.log('recordId ===> ', this.strRecordId)
         console.log('this.salesBookingId ===> ', this.salesBookingId)
         if(this.salesBookingId){
            this.fetchAccountRecordType();
         }
         getSalesBookingSPAStatus({ 'salesBookingRecId': this.salesBookingId }).then((data) => {
            console.log('getSalesBookingSPAStatus====>', data);
            if(data){
                this.unitPresent = true
            }
           
        })
        .catch(error => {
            console.error('Error: ', error);
            // this.showToast('Error', error.body.message, 'error');
            this.unitPresent = false;
        });
    }

    /*@wire(getObjectInfo, { objectApiName: OBJECT_INFO })
    objectInfo({ data, error }) {
        if (data) {
            this.objectInfoData = data;
            console.log('Object Info Data:', JSON.stringify(this.objectInfoData));
        } else if (error) {
            console.error('Error fetching object info:', error);
        }
    }*/

    @wire(getObjectInfo, { objectApiName: OBJECT_INFO })
    objectInfo;

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: CITY_FIELD })
    cityFieldInfo({ data, error }) {
        if (data) {
            this.cityFieldData = data;
            console.log('In City field' + JSON.stringify(this.cityFieldData));
            let key = this.cityFieldData.controllerValues[this.primaryBuyer.Country_of_Residence__c];
            this.cityOptions = this.cityFieldData.values.filter(opt => opt.validFor.includes(key));
            console.log('cityOptions', JSON.stringify(data.values))
        } else if (error) {
            console.log(error)
        }
    }

    fetchAccountRecordType() {
        getAccountRecordType({ 'salesBookingRecId': this.salesBookingId }).then((data) => {
            console.log('check buyer data ', data);
            if (data) {
                if (data == 'Business_Account') {
                    this.buyerPrimaryData.Buyer_Type__c = 'Corporate';
                } else {
                    this.buyerPrimaryData.Buyer_Type__c = 'Individual';

                }
            }
        }).catch(error=>{
            console.error('getAccountRecordType: ', error);
            // this.showToast('Error', error, 'error');
        })
        getAccountIdAndUnitId({ 'salesBookingRecId': this.salesBookingId }).then((data) => {
            console.log('Successfully got AccountId and Unit Id===> ', data);
           if(data){
            this.accountId =data.Account__c
            console.log('Successfully got AccountId ===> ', this.accountId);
            this.customerUnitId =data.Id
            console.log('Successfully got Unit Id ===> ', this.customerUnitId)
            if(this.customerUnitId!=null){
                console.log('I am called to check unit')
                this.fetchCustomerUnitData()
            }
           }
        }).catch(error=>{
            console.error('getAccountIdAndUnitId: ', error);
            this.showToast('Error', error.body.message, 'error');
            this.unitPresent=false;
        })
      
      
    }

    fetchCustomerUnitData() {
        console.log(this.customerUnitId + 'Unit Id');
        getOQOODDetails({ 'unitId': this.customerUnitId }).then((data) => {
            console.log('check buyer data ', data);
            console.log('Oqood====>',this.showIndivFields)
            if (data) {
                console.log('Data to be entered' + data);
                this.isOqoodCopy = data;
            }
        });
    }

    handleEachfileUpload(event) {
        let receivedDocumentsUpdated = event.detail;
        console.log(JSON.stringify(receivedDocumentsUpdated));
        const record = receivedDocumentsUpdated.contentVersionId;
        console.log("record ==>", record);
        const files = receivedDocumentsUpdated.files
        console.log("files ==>", files);
        console.log(" handleEachfileUpload this.listOfAccounts ==>", JSON.stringify(this.listOfAccounts));
        this.primaryBuyer.docList = this.primaryBuyer.docList.map(element => {
            console.log("element ==>", element);
            if (element.Id === record) {
                return {
                    ...element,
                    docList: files
                }
            } else {
                return {
                    ...element
                }
            }
        });
        console.log('here' + JSON.stringify(this.docList));
    }

    handleFileChange(event) {
        let fileList = [];
        console.log(event.detail);
        const files = event.target.files;
        // Iterate through the selected files
        for (let i = 0; i < files.length; i++) {
            const file = files[i];
            // Add file details to the list
            this.fileList = [
                ...this.fileList,
                {
                    name: file.name,
                    size: file.size,
                    type: file.type,
                }
            ];
        }
        console.log(JSON.stringify(this.fileList));
    }

    async initializeComponent() {
        console.log('Initialize component');

        getPicklistValueSet().then((data) => {
            if (data) {
                console.log('check data ', data);
                data.forEach((item) => {
                    if (item.fieldLabel == 'buyerType') {
                        this.buyerTypeValueSet = item.picklistValueSet;
                    }
                    if (item.fieldLabel == 'nationality') {
                        this.buyerNationalityValueSet = item.picklistValueSet;
                    }
                    if (item.fieldLabel == 'country') {
                        this.buyerCountryValueSet = item.picklistValueSet;
                        this.jbBuyerCountryValueSet = item.picklistValueSet;
                    }
                    if (item.fieldLabel == 'jbCount') {
                        this.jbCountValueSet = [];//item.picklistValueSet;
                        for (let i = 0; i < item.picklistValueSet.length; i++) {
                            if (item.picklistValueSet[i].label != '0') {
                                this.jbCountValueSet.push(item.picklistValueSet[i]);
                            }
                        }
                    }
                    if (item.fieldLabel == 'mobileCodes') {
                        this.mobileCountryCodeValueSet = item.picklistValueSet;
                    }
                    // if(item.fieldLabel == 'requestType'){
                    //     this.requestTypeValueSet = item.picklistValueSet;
                    // }
                    // if(item.fieldLabel == 'requestSubType'){
                    //   //  this.requestSubTypeValueSet = item.picklistValueSet;
                    // }
                    if (item.fieldLabel == 'relationType') {
                        this.realtionTypeValueSet = item.picklistValueSet;
                    }
                    if (item.fieldLabel == 'title') {
                        this.titleValueSet = item.picklistValueSet;
                    }
                    if (item.fieldLabel == 'channel') {
                        this.channelValueSetForPrimaryBuyer = item.picklistValueSet;
                        this.channelValueSetForJointBuyer = item.picklistValueSet;

                    }
                    /*if(item.fieldLabel == 'platformSource'){
                        this.platformSourceValueSet = item.picklistValueSet;
                    }
                    /*if(item.fieldLabel == 'medium'){
                        this.mediumValueSet = item.picklistValueSet;
                    }*/

                });
            }
        }).catch((error) => {
            console.log('Error ', error);
        });
        let data = await getDocumentsToUpload();
        if (data) {
            data.lstIndividual.forEach((rec) => {
                let temp = {};
                //temp['docName'] = rec.Document_Type__c;
                //temp['required'] = rec.Is_Required__c;
                //temp['required'] = rec.Is_Required__c;
                //this.docListIndividual.push(temp);
                if (rec.Document_Type__c == 'Passport') {
                    temp['docName'] = rec.Document_Type__c;
                    temp['required'] = rec.Is_Required__c;
                } else if (rec.Document_Type__c == 'National ID') {
                    temp['docName'] = rec.Document_Type__c;
                    temp['required'] = rec.Person_Type__c == 'UAE National' || rec.Person_Type__c == 'UAE Resident' ? true : false; //|| rec.Person_Type__c == 'UAE Resident'
                } else if (rec.Document_Type__c == 'Visa') {
                    temp['docName'] = rec.Document_Type__c;
                    temp['required'] = rec.Person_Type__c == 'UAE Resident' ? true : false;
                } else if (rec.Document_Type__c == 'Oqood Copy') {
                    temp['docName'] = rec.Document_Type__c;
                    temp['required'] = rec.Document_Type__c == 'Oqood Copy' ? this.isOqoodCopy : rec.Is_Required__c;
                } else {
                    temp['docName'] = rec.Document_Type__c;
                    temp['required'] = rec.Document_Type__c == 'Customer POA' ? this.isCustomerPOA : rec.Is_Required__c;
                }
                this.docListIndividual.push(temp);
            });

            data.lstCorporate.forEach((rec) => {
                let temp = {};
                temp['docName'] = rec.Document_Type__c;
                temp['required'] = rec.Is_Required__c;
                this.docListCorporate.push(temp);
            });
            if (this.docListAdditional.length == 0) {
                JSON.stringify(this.docListAdditional);
                data.lstAdditionalDocs.forEach((rec) => {
                    let temp = {};
                    temp['docName'] = rec.Document_Type__c;
                    temp['required'] = rec.Is_Required__c;
                    temp['recordId'] = rec.Id;
                    console.log('check additional docs ', rec);
                    this.docListAdditional.push(temp);
                    console.log('Populating additinal documents');
                });
            }
        }

        console.log('Constructor execution finished');
        this.oldCustomerUnitId = this.customerUnitId;
        // this.buyerPrimaryData.Request_Type__c = 'Normal';
        // this.reqSubTypeAction = {'showReqSubType' :true};

        // this.buyerPrimaryData.Request_Sub_Type__c = '';
        // this.requestSubTypeValueSet =  this.normalValue;
        // this.reqSubTypeAction['showReqSubType'] = true;
        // this.buyerPrimaryData.Request_Sub_Type__c = 'Add Joint Buyer';

        // this.reqSubTypeAction = {'showReqSubType' :true};
        this.reqSubTypeAction['showResaleField'] = true;
        this.primaryBuyer = {};
        this.lstJointBuyers = new Array();


        if (this.mode == 'draft') {
            this.loadDraftedDetails();
        }

    }
    @api invoke() {
        var compDefinition = {
            componentDef: "c:createNewBuyersForAdditionOfJB",
            attributes: {
                recordId: this.recordId
            }
        };

        var encodedCompDef = btoa(JSON.stringify(compDefinition));
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: '/one/one.app#' + encodedCompDef
            }
        });
    }

    renderedCallback() {
        //alert('this.oldCustomerUnitId :: '+this.oldCustomerUnitId+' | this.customerUnitId :: '+this.customerUnitId);
        if (this.oldCustomerUnitId && this.oldCustomerUnitId != this.customerUnitId) {
            //this.getBuyersDetails();
        }
    }

    buyerDetailChanged(event) {
        console.log('  >>.  >>', event.target.name);
        console.log('  >> type >>  ', event.target.type);
        console.log('Check Unit Id ===> ', this.customerUnitId)

        this.buyerPrimaryData[event.target.name] = event.detail.value;
        console.log('Buyer primary data ', JSON.stringify(this.buyerPrimaryData));
        // this.trigger++;
        if (event.target.type == 'checkbox') {
            this.buyerPrimaryData[event.target.name] = event.detail.checked;
            console.log(' for check box ', event.detail.checked);
            /*if(event.target.name == 'Buyer_POA' && !event.detail.checked){
               
                if(this.lstBuyerPOA[0].document__c){
                    this.setDlt.add(this.lstBuyerPOA[0].document__c);
                    this.lstBuyerPOA[0].document__c = null;
                    this.lstBuyerPOA[0].view = false;
                    this.lstBuyerPOA[0].uploaded = false;
                    this.lstBuyerPOA[0].docFileName =null;

                }
            }   
            if(event.target.name == 'Seller_POA' && !event.detail.checked){
                if(this.lstSellerPOA[0].document__c){
                    this.setDlt.add(this.lstSellerPOA[0].document__c);
                    this.lstSellerPOA[0].document__c = null;
                    this.lstSellerPOA[0].view = false;
                    this.lstSellerPOA[0].uploaded = false;
                    this.lstSellerPOA[0].docFileName =null;

                }
            }*/
        }

        //    if(event.target.name == 'Request_Type__c'){
        //         this.reqSubTypeAction = {'showReqSubType' :true};

        //         this.buyerPrimaryData.Request_Sub_Type__c = '';

        //         if(event.detail.value == 'Normal' ){

        //             this.requestSubTypeValueSet =  this.normalValue;
        //             this.buyerPrimaryData.Request_Sub_Type__c = 'Add Joint Buyer';

        //         }else if(event.detail.value == 'Successor' ){

        //             this.requestSubTypeValueSet =  this.successorValue;
        //             this.buyerPrimaryData.Request_Sub_Type__c = 'Deceased';
        //         }
        //         this.reqSubTypeAction['showResaleField'] =  true;

        //     }

        // if(event.target.name == 'Request_Sub_Type__c'){
        //     this.reqSubTypeAction = {'showReqSubType' :true};
        //     //this.buyerPrimaryData.Request_Sub_Type__c = '';
        //     if(event.detail.value == 'Resale' || event.detail.value == 'Remove Joint Buyer' || event.detail.value == 'Add Joint Buyer' ){ 
        //         this.reqSubTypeAction['showResaleField'] =  true;
        //         this.buyerPrimaryData.Request_Sub_Type__c = event.detail.value;
        //     }else if(event.detail.value == 'Successor' ){
        //     }
        //     console.log('Resetting every buyer detail');
        //     this.primaryBuyer = {};
        //     this.lstJointBuyers = new Array();
        // }

        if (event.target.name == 'Buyer_Type__c') {

            if (this.primaryBuyer.Id != undefined && this.primaryBuyer.Id != null) {
                this.setDlt.add(this.primaryBuyer.Id);
                if (this.primaryBuyer.docList) {
                    this.primaryBuyer.docList.forEach((rec) => {
                        if (rec.document__c != null && rec.document__c != undefined) {
                            this.setDlt.add(rec.document__c);
                        }
                    });
                }
            }

            this.lstJointBuyers.forEach((byr) => {
                if (byr.Id != undefined && byr.Id != null) {
                    this.setDlt.add(byr.Id);
                    if (byr.docList) {
                        byr.docList.forEach((rec) => {
                            if (rec.document__c != null && rec.document__c != undefined) {
                                this.setDlt.add(rec.document__c);
                            }
                        });
                    }
                }
            });

            this.primaryBuyer = {};
            this.lstJointBuyers = new Array();

            if (event.detail.value == 'Individual') {
                this.docList = this.docListIndividual;
                this.primaryBuyer['docList'] = JSON.parse(JSON.stringify(this.docList));
            }
            if (event.detail.value == 'Corporate') {
                this.docList = this.docListCorporate;
                this.primaryBuyer['docList'] = JSON.parse(JSON.stringify(this.docList));
            }
        }


        this.reqSubTypeAction['showReqSubType'] = true;
        console.log('Buyer primary data ', JSON.stringify(this.buyerPrimaryData));

    }
    primarybuyerChannel = 'Self'
    handleChannelChangeForPrimaryBuyer(event) {
        this.primarybuyerChannel = event.detail.value;
        this.primaryBuyer[event.target.name] = this.primarybuyerChannel
        console.log('Channel', this.primaryBuyer[event.target.name])

        this.platformSourceValueSetForPrimaryBuyer = [];
        getDependantValuesOfChannel({ channelValue: event.target.value })
            .then(result => {
                //this.dependentMediumValues = [];
                if (result != null) {
                    console.log('result ', JSON.stringify(result));
                    let values = [];
                    result.forEach(ele => {
                        console.log(ele);
                        values.push({ label: ele, value: ele });

                    })
                    this.platformSourceValueSetForPrimaryBuyer = [...this.platformSourceValueSetForPrimaryBuyer, ...values];
                    this.isLoading = false;
                }
                else {
                    this.isLoading = false;
                }

            }).catch(error => {
                this.isLoading = false;
                console.log('error => ', error);
                this.showToast('', 'Error while fetching Platform Source values from Buyer', 'error');
            });
    }
    jointBuyerChannel = 'Self'
    handleChannelChangeForJointBuyer(event) {
        let index = event.target.dataset.index;
        this.jointBuyerChannel = event.detail.value;
        this.lstJointBuyers[index][event.target.name] = this.jointBuyerChannel

        this.platformSourceValueSetForJointBuyer = [];
        getDependantValuesOfChannel({ channelValue: event.target.value })
            .then(result => {
                //this.dependentMediumValues = [];
                if (result != null) {
                    console.log('result ', JSON.stringify(result));
                    let values = [];
                    result.forEach(ele => {
                        console.log(ele);
                        values.push({ label: ele, value: ele });

                    })
                    this.platformSourceValueSetForJointBuyer = [...this.platformSourceValueSetForJointBuyer, ...values];
                    this.isLoading = false;
                }
                else {
                    this.isLoading = false;
                }

            }).catch(error => {
                this.isLoading = false;
                console.log('error => ', error);
                this.showToast('', 'Error while fetching Platform Source values from Buyer', 'error');
            });
    }

    handlePlatformSourceChangeForPrimaryBuyer(event) {
        this.primaryBuyer[event.target.name] = event.detail.value;
        this.mediumValueSetForPrimaryBuyer = [];
        getDependantValuesOfPlatformSource({ sourceValue: event.target.value })
            .then(result => {
                //this.dependentMediumValues = [];
                if (result != null) {
                    console.log('result ', JSON.stringify(result));
                    let values = [];
                    result.forEach(ele => {
                        console.log(ele);
                        values.push({ label: ele, value: ele });

                    })
                    this.mediumValueSetForPrimaryBuyer = [...this.mediumValueSetForPrimaryBuyer, ...values];
                    this.isLoading = false;
                }
                else {
                    this.isLoading = false;
                }

            }).catch(error => {
                this.isLoading = false;
                console.log('error => ', error);
                this.showToast('', 'Error while fetching Medium values from Buyer', 'error');
            });
    }

    handlePlatformSourceChangeForJointBuyer(event) {
        let index = event.target.dataset.index;
        this.lstJointBuyers[index][event.target.name] = event.detail.value;
        this.mediumValueSetForJointBuyer = [];
        getDependantValuesOfPlatformSource({ sourceValue: event.target.value })
            .then(result => {
                //this.dependentMediumValues = [];
                if (result != null) {
                    console.log('result ', JSON.stringify(result));
                    let values = [];
                    result.forEach(ele => {
                        console.log(ele);
                        values.push({ label: ele, value: ele });

                    })
                    this.mediumValueSetForJointBuyer = [...this.mediumValueSetForJointBuyer, ...values];
                    this.isLoading = false;
                }
                else {
                    this.isLoading = false;
                }

            }).catch(error => {
                this.isLoading = false;
                console.log('error => ', error);
                this.showToast('', 'Error while fetching Medium values from Buyer', 'error');
            });
    }

    handleProceed() {
        const requiredFields = this.template.querySelectorAll('.ReqField');

        let isValid = true;
        // checkEmail(){

        // }
        requiredFields.forEach(field => {
            if (!field.value || !field.checkValidity()) {
                field.classList.add('slds-has-error');
                isValid = false;
            } else {
                field.classList.remove('slds-has-error');
            }
        });

        if (isValid) {
            console.log('All the fields are validated');
            this.showDetails = true;

            this.disablePrimaryFormfields = true;
            this.showButtons = true;

            // console.log('chek buyr dtail ',this.buyerPrimaryData.Request_Sub_Type__c);
            if (this.buyerPrimaryData.Case_type == 'Add Joint Buyer') {
                this.configureFor_Add_Joint_Buyer();
            }
            //  if(this.buyerPrimaryData.Request_Sub_Type__c == 'Resale' || this.buyerPrimaryData.Request_Sub_Type__c == 'Add Joint Buyer' || this.buyerPrimaryData.Request_Sub_Type__c == 'Remove Joint Buyer'){  
            // this.configureFor_Add_Joint_Buyer();
            if (this.buyerPrimaryData.Buyer_Type__c == 'Individual') {

                /* this.primaryBuyer = {
                                      'Date_of_Birth__c' : this.buyerPrimaryData.Date_of_Birth__c,
                                      'Country_of_Residence__c' : this.buyerPrimaryData.Country,
                                      'Nationality__c' : this.buyerPrimaryData.Nationality
                                     
                                     }; */

                //this.primaryBuyer['Date_of_Birth__c'] = this.buyerPrimaryData.Date_of_Birth__c;
                this.primaryBuyer['Country_of_Residence__c'] = this.buyerPrimaryData.Country;
                this.primaryBuyer['Nationality__c'] = this.buyerPrimaryData.Nationality;

                this.disablePrimaryBuyerFields();

                if (!this.isDraftMode || this.primaryBuyer['docList'].length == 0) {
                    console.log('setting list');
                    this.docList = this.docListIndividual;
                    this.primaryBuyer['docList'] = JSON.parse(JSON.stringify(this.docList));

                }


            } else if (this.buyerPrimaryData.Buyer_Type__c == 'Corporate') {

                /* this.primaryBuyer = {'Company_Registration_Date__c' : this.buyerPrimaryData.Date_of_Birth__c,
                                      'Country_of_Registration__c' : this.buyerPrimaryData.Country,
                                      'Nationality__c' : this.buyerPrimaryData.Nationality
                                     }; */
                //this.primaryBuyer['Company_Registration_Date__c'] = this.buyerPrimaryData.Date_of_Birth__c;
                this.primaryBuyer['Country_of_Registration__c'] = this.buyerPrimaryData.Country;
                this.primaryBuyer['Nationality__c'] = this.buyerPrimaryData.Nationality;

                this.disablePrimaryBuyerFields();

                if (!this.isDraftMode || this.primaryBuyer['docList'].length == 0) {
                    this.docList = this.docListCorporate;
                    this.primaryBuyer['docList'] = JSON.parse(JSON.stringify(this.docList));
                }


            }
            console.log('check Indiv >> ', this.primaryBuyer);
            //  }
            console.log('check test cool');
            if (this.disableOwnershipPercentage) {
                this.primaryBuyer.Ownership_Percentage__c = 100;
            }
            console.log('check test cool');

            console.log('Check Buyer Cool');
            if (this.buyerPrimaryData.noOfJointBuyer-1 < this.lstJointBuyers.length) {
                this.handleBuyerSubtracted(this.buyerPrimaryData.noOfJointBuyer-1);
            }

        } else {
            console.error('Please fill in all required fields.');
        }
        this.isFirst = false;
        /*if(this.buyerPrimaryData.noOfJointBuyer > this.lstJointBuyers.length) {
            let countToAdd = this.buyerPrimaryData.noOfJointBuyer - this.lstJointBuyers.length;
            for(let i=0;i<countToAdd;i++) {
                this.addIndividualBuyer();
            }
        }*/

    }

    handleBuyerSubtracted(currentNo) {
        console.log('Buyer subtracted >>', currentNo);
        let noOfElmnts = Number(this.lstJointBuyers.length) - Number(currentNo);
        console.log('check Number of element ', noOfElmnts);
        let indxToDlt = this.lstJointBuyers.length - noOfElmnts;
        let dltdBuyers = this.lstJointBuyers.splice(indxToDlt, noOfElmnts);
        this.lstJointBuyers = JSON.parse(JSON.stringify(this.lstJointBuyers));

        dltdBuyers.forEach((byr) => {
            if (byr.Id != undefined && byr.Id != null && byr.Id != '') {
                this.setDlt.add(byr.Id);
                if (byr.docList) {
                    byr.docList.forEach((rec) => {
                        if (rec.document__c != null && rec.document__c != undefined) {
                            this.setDlt.add(rec.document__c);
                        }
                    });
                }
            }
        });
    }


    disablePrimaryBuyerFields() {
        console.log('disablePrimaryBuyerFields in action >', this.buyerPrimaryData.Country);
        if (this.buyerPrimaryData.Country != null && this.buyerPrimaryData.Country != '' && this.buyerPrimaryData.Country != undefined) {
            this.primaryBuyer['disableCountry'] = true;
        }
        if (this.buyerPrimaryData.Nationality != null && this.buyerPrimaryData.Nationality != '' && this.buyerPrimaryData.Nationality != undefined) {
            this.primaryBuyer['disableNationality'] = true;
        }
        /*if(this.buyerPrimaryData.Date_of_Birth__c != null && this.buyerPrimaryData.Date_of_Birth__c != '' && this.buyerPrimaryData.Date_of_Birth__c != undefined){
            this.primaryBuyer['disableDOB_R'] =true;
        }*/
        console.log(JSON.stringify(this.primaryBuyer));
    }

    handleEdit() {
        this.disablePrimaryFormfields = false;
        //this.lstJointBuyers = new Array();
        //this.primaryBuyer = {};
        this.showDetails = false;
        this.showButtons = false;

    }

    handleAddBuyer(event) {
        this.addIndividualBuyer();
    }

    addIndividualBuyer() {
        let temp = {
            'docList': JSON.parse(JSON.stringify(this.docList))
        };
        console.log('Adding data');
        this.lstJointBuyers.push(temp);
    }

    deleteJointBuyer(event) {
        console.log('Deleting jb');
        let indexToDelete = event.target.dataset.index;
        console.log('Index ', indexToDelete);
        if (this.lstJointBuyers[indexToDelete].Id != undefined && this.lstJointBuyers[indexToDelete].Id != null) {
            this.setDlt.add(this.lstJointBuyers[indexToDelete].Id);
        }

        let newArray = [...this.lstJointBuyers];

        newArray.splice(indexToDelete, 1);

        this.lstJointBuyers = newArray;
    }
    // keyPressHandler(event) {

    //     let fieldName = event.target.name;
    //     if (fieldName == 'Mobile__c') {
    //         console.log('fieldName ', fieldName)
    //         const charCode = event.which ? event.which : event.keyCode;
    //         if (charCode > 31 && (charCode < 48 || charCode > 57)) {
    //             event.preventDefault();
    //         }
    //     }
    // }

    keyPressHandler(event) {
        let fieldName = event.target.name;
        if (fieldName === 'Mobile__c') {
            console.log('Validating Mobile field');
            const charCode = event.which ? event.which : event.keyCode;
            if (charCode > 31 && (charCode < 48 || charCode > 57)) {
                event.preventDefault();
                return;
            }
            // Get the value as the user types
            const value = event.target.value + String.fromCharCode(charCode);

            // Validate the mobile number format
            const isValidMobile = /^[1-9][0-9]{7,}$/.test(value);
            if (!isValidMobile) {
                event.target.setCustomValidity(
                    'Mobile number must not start with 0 and must have at least 8 digits.'
                );
            } else {
                event.target.setCustomValidity('');
            }

            // Report validity to show or clear the error message
            event.target.reportValidity();
        }
    }

    handledPrimaryBuyerDetailChanged(event) {
        console.log('check inp ', event.target.name);

        this.primaryBuyer[event.target.name] = event.detail.value;

        /*if(event.target.name == 'Ownership_Percentage__c') {
            this.totalPercentCount += Number(event.detail.value);
        }*/

        console.log('check input ', event.target.name);

        if (event.target.name === 'Nationality__c') {

            // Show National ID field only if the Nationality is "UAE"
            /* this.primaryBuyer.showNationalID = event.detail.value === 'United Arab Emirates'?true:false
             this.primaryBuyer.isPassportReq = !this.primaryBuyer.showNationalID
             console.log(' this.primaryBuyer.showNationalID',  this.primaryBuyer.showNationalID);
             var tempList = this.primaryBuyer.docList;
             this.primaryBuyer.docList = [];
             //Commented by Arundhati on 22-Jan-2025 doc rendering should happen on Country_of_Residence__c
            for(var i=0; i<tempList.length;i++) {
                 var tempRec = tempList[i];
                 if(tempRec['docName'] == 'National ID') {
                     tempRec['required'] = this.primaryBuyer.showNationalID;
                 }
                 if(tempRec['docName'] == 'Passport') {
                     tempRec['required'] = this.primaryBuyer.isPassportReq;
                 }
                 this.primaryBuyer.docList.push(tempRec);
             }*/
        } else if (event.target.name === 'Country_of_Residence__c') {
            // Show National ID field only if the Nationality is "UAE"
            this.primaryBuyer.showNationalID = event.detail.value === 'United Arab Emirates' ? true : false
            this.primaryBuyer.isPassportReq = !this.primaryBuyer.showNationalID
            console.log(' this.primaryBuyer.showNationalID', this.primaryBuyer.showNationalID);
            this.primaryBuyer.isVisaMandatory = (event.detail.value === 'United Arab Emirates');
            if (this.primaryBuyer.isVisaMandatory) {
                this.regexPattern = "[0-9]{3}-[0-9]{4}-[0-9]{7}-[0-9]{1}";
                this.primaryBuyer.isPassportReq = !this.primaryBuyer.showNationalID
                this.primaryBuyer.showNationalID = true
                this.primaryBuyer['UAE_Residence__c'] = true;
            } else {
                this.regexPattern = '';
                this.primaryBuyer.showNationalID = false
                this.primaryBuyer.isPassportReq = !this.primaryBuyer.showNationalID
                this.primaryBuyer['UAE_Residence__c'] = false;
            }
            var tempList = this.primaryBuyer.docList;
            this.primaryBuyer.docList = [];
            for (var i = 0; i < tempList.length; i++) {
                var tempRec = tempList[i];

                if (tempRec['docName'] == 'Passport') {
                    tempRec['required'] = this.primaryBuyer.isPassportReq;
                }
                if (tempRec['docName'] == 'National ID') {
                    tempRec['required'] = this.primaryBuyer.showNationalID;
                } else if (tempRec['docName'] == 'Visa') {
                    tempRec['required'] = this.primaryBuyer.isVisaMandatory;
                }
                this.primaryBuyer.docList.push(tempRec);
            }
            console.log('hello' + this.cityFieldData);
            console.log('Hello 2' + this.objectInfo);
            let key = this.cityFieldData.controllerValues[event.target.value];
            this.cityOptions = this.cityFieldData.values.filter(opt => opt.validFor.includes(key));

        }
        if (event.target.name == 'National_ID__c' && this.primaryBuyer.showNationalID) {
            this.primaryBuyer.National_ID__c = event.detail.value;

            console.log('Id Number length' + this.primaryBuyer.National_ID__c.length);
            if (this.primaryBuyer.National_ID__c.length == 3) {
                this.primaryBuyer.National_ID__c = this.primaryBuyer.National_ID__c + '-';
                console.log(this.primaryBuyer.National_ID__c);
            }
            if (this.primaryBuyer.National_ID__c.length == 8) {
                this.primaryBuyer.National_ID__c = this.primaryBuyer.National_ID__c + '-';
                console.log(this.primaryBuyer.National_ID__c);
            }
            if (this.primaryBuyer.National_ID__c.length == 16) {
                this.primaryBuyer.National_ID__c = this.primaryBuyer.National_ID__c + '-';
                console.log(this.primaryBuyer.National_ID__c);
            }
        }
        console.log('>>>> ', JSON.stringify(this.primaryBuyer));
        //console.log(' this.primaryBuyer.showNationalID',  this.primaryBuyer.showNationalID);
        if (event.target.name == 'Date_of_Birth__c') {
            this.dob = event.target.value
            console.log('Date of Birth ====> ', this.dob)
            this.calculateAge();
            //     console.log('Age is Minor==')
            if (this.age < this.minorAgeCheck) {
                console.log('Age less than 21')
                this.primaryBuyer.isBuyerMinor = true
            } else if (this.age > this.minorAgeCheck) {
                this.primaryBuyer.isBuyerMinor = false
                console.log('Age greater than 21')
            }
            var tempList = this.primaryBuyer.docList;
            this.primaryBuyer.docList = [];
            for (var i = 0; i < tempList.length; i++) {
                var tempRec = tempList[i];
                if (tempRec['docName'] == 'Guardian Form') {
                    tempRec['required'] = this.primaryBuyer.isBuyerMinor;
                }
                this.primaryBuyer.docList.push(tempRec);
            }
        }
        console.log('Primary buyer details ==> ', JSON.stringify(this.primaryBuyer))
    }
    calculateAge() {
        if (this.dob) {
            const today = new Date();
            const birthDate = new Date(this.dob);
            let age = today.getFullYear() - birthDate.getFullYear();
            const monthDifference = today.getMonth() - birthDate.getMonth();

            // Adjust if the current month and day are before the birth month and day
            if (
                monthDifference < 0 ||
                (monthDifference === 0 && today.getDate() < birthDate.getDate())
            ) {
                age--;
            }

            this.age = age;
            console.log('Age of buyer ===> ', this.age)
        }
    }


    handledSecondaryBuyerDetailChanged(event) {
        console.log('Input Value nation', event.target.value)
        console.log('check inp ', event.target.name);
        console.log('Name-Value', event.target.name, event.target.Value)
        let index = event.target.dataset.index;
        console.log('list of joint buyer', this.lstJointBuyers)
        console.log('index', index)
        console.log('list with index', this.lstJointBuyers[index])
        this.lstJointBuyers[index][event.target.name] = event.detail.value;

        if (event.target.name == 'Nationality__c') {
            /*  this.lstJointBuyers[index]['showNationalID'] = event.detail.value =='United Arab Emirates'?true:false;
              this.isPassportReqJb = !this.lstJointBuyers[index]['showNationalID']
              this.lstJointBuyers[index]['isPassportReqJb'] =! this.lstJointBuyers[index]['showNationalID']
              let docs = JSON.parse(JSON.stringify(this.docList))
              docs.forEach(doc => {
                  if (doc.docName === 'National ID'){
                      doc.required = this.lstJointBuyers[index].showNationalID;
                  }
                  if (doc.docName === 'Passport'){
                      doc.required = this.lstJointBuyers[index].isPassportReqJb;
                  }
              });
              this.lstJointBuyers[index].docList = docs*/
        } else if (event.target.name == 'Country_of_Residence__c') {
            this.lstJointBuyers[index]['showNationalID'] = event.detail.value == 'United Arab Emirates' ? true : false;
            this.isPassportReqJb = !this.lstJointBuyers[index]['showNationalID']
            this.lstJointBuyers[index]['isPassportReqJb'] = !this.lstJointBuyers[index]['showNationalID']
            this.lstJointBuyers[index]['isVisaMandatory'] = event.detail.value == 'United Arab Emirates' ? true : false;
            if (this.lstJointBuyers[index]['isVisaMandatory']) {
                this.lstJointBuyers[index]['showNationalID'] = true
                this.lstJointBuyers[index]['isPassportReqJb'] = false
                this.lstJointBuyers[index]['UAE_Residence__c'] = true;
            } else {
                this.lstJointBuyers[index]['showNationalID'] = false
                this.lstJointBuyers[index]['isPassportReqJb'] = true
                this.lstJointBuyers[index]['UAE_Residence__c'] = false;
            }
            let key = this.cityFieldData.controllerValues[event.target.value];
            this.cityOptions = this.cityFieldData.values.filter(opt => opt.validFor.includes(key));
            let docs = JSON.parse(JSON.stringify(this.docList))
            docs.forEach(doc => {
                if (doc.docName === 'National ID') {
                    doc.required = this.lstJointBuyers[index].showNationalID;
                } else if (doc.docName === 'Visa') {
                    doc.required = this.lstJointBuyers[index].isVisaMandatory;
                } else if (doc.docName === 'Passport') {
                    doc.required = this.lstJointBuyers[index].isPassportReqJb;
                }
            });
            this.lstJointBuyers[index].docList = docs
        }

        if (event.target.name == 'Date_of_Birth__c') {
            this.dob = event.target.value
            console.log('Date of Birth ====> ', this.dob)
            this.calculateAge();
            //     console.log('Age is Minor==')
            if (this.age < this.minorAgeCheck) {
                console.log('Age less than 21 for joint buyer')
                this.lstJointBuyers[index]['isBuyerMinor'] = true
            } else if (this.age > this.minorAgeCheck) {
                this.lstJointBuyers[index]['isBuyerMinor'] = false
                console.log('Age greater than 21 for joint buyer')
            }
            let docs = JSON.parse(JSON.stringify(this.docList))
            docs.forEach(doc => {
                if (doc.docName === 'Guardian Form') {
                    doc.required = this.lstJointBuyers[index].isBuyerMinor;
                }
            })
            this.lstJointBuyers[index].docList = docs
        }
        if (event.target.name == 'National_ID__c' && this.lstJointBuyers[index].showNationalID) {
            this.lstJointBuyers[index].National_ID__c = event.detail.value;

            console.log('Id Number length' + this.lstJointBuyers[index].National_ID__c.length);
            if (this.lstJointBuyers[index].National_ID__c.length == 3) {
                this.lstJointBuyers[index].National_ID__c = this.lstJointBuyers[index].National_ID__c + '-';
                console.log(this.lstJointBuyers[index].National_ID__c);
            }
            if (this.lstJointBuyers[index].National_ID__c.length == 8) {
                this.lstJointBuyers[index].National_ID__c = this.lstJointBuyers[index].National_ID__c + '-';
                console.log(this.lstJointBuyers[index].National_ID__c);
            }
            if (this.lstJointBuyers[index].National_ID__c.length == 16) {
                this.lstJointBuyers[index].National_ID__c = this.lstJointBuyers[index].National_ID__c + '-';
                console.log(this.lstJointBuyers[index].National_ID__c);
            }
        }
        /*if(event.target.name == 'Ownership_Percentage__c') {
            this.totalPercentCount += Number(event.detail.value);
        }*/

        console.log('>>>> New Joint Buyer ', JSON.stringify(this.lstJointBuyers));

    }

    handleSaveBuyer(event) {
        console.log('check button ', event.target.name);
        let isValid = true;

        this.mapSafeToSubmit.forEach((rec) => {
            if (isValid) {
                console.log('Doc map rec', rec)
                if (!rec.safe) {
                    isValid = false;
                }
            }
        });

        if (!isValid) {
            this.showToast('Wait ', 'Document upload in progress', 'error');
            return;
        }
        //const isValid = true;
        console.log('Save buyer doc updated', this.mapSafeToSubmit)
        let cvids = [];
        this.mapSafeToSubmit.forEach((rec) => {
            if (isValid) {
                if (rec.cvId && !cvids.includes(rec.cvId))

                    cvids.push(rec.cvId);
                if (!rec.safe) {
                    isValid = false;
                }
            }
        });
        console.log('cvIdss===>', cvids)
        console.log('check joint buyers count ', this.buyerPrimaryData.noOfJointBuyer, ' >> ', this.lstJointBuyers.length);
        if (Number(this.buyerPrimaryData.noOfJointBuyer - 1) > this.lstJointBuyers.length) {
            this.showToast('Error ', 'Please add joint buyers', 'error');
            return;
        }



        const requiredFields = this.template.querySelectorAll('.ReqDataField');
        //   let isValid = true;
        console.log('check data fields length ', requiredFields.length);
        requiredFields.forEach(field => {
            console.log('check filed validity >>>> ', field.checkValidity());
            if (!field.value || !field.checkValidity()) {
                field.classList.add('slds-has-error');
                isValid = false;
                this.showToast('Invalid Data inputs', 'Please check your provided inputs', 'error');
                return;

            } else {
                field.classList.remove('slds-has-error');
            }
        });


        // return;
        if (this.buyerPrimaryData.Agency_Available == true && isValid) {
            isValid = this.validateAgencyDetails();
            console.log('>>>>>>>  check agency Details  ', isValid);
            if (!isValid) {
                this.showToast('Agency Input needed', 'Please enter agency information', 'error');
                return;
            }
        }

        //console.log('poa validation');

        // if(this.buyerPrimaryData.Buyer_POA == true && isValid){
        //     console.log('poa validation');
        //     let status = this.validateDOCByClass('.BuyerPOA');

        //     isValid =status.allRequiredUploaded;

        //     if(status.allRequiredUploaded){
        //         this.POADetail['buyerPOA'] = status['docList'][0].document__c;
        //     }
        //     console.log( ' chack status ', JSON.stringify(status));
        //     if(!isValid){

        //         this.showToast('Buyer POA error', 'Please Upload buyer POA','error');
        //         return;
        //     }
        // }

        // if(this.buyerPrimaryData.Seller_POA == true && isValid){
        //     let status = this.validateDOCByClass('.SellerPOA');

        //     isValid =status.allRequiredUploaded;
        //     console.log( ' chack status ', JSON.stringify(status));
        //     if(status.allRequiredUploaded){
        //         this.POADetail['sellerPOA'] = status['docList'][0].document__c;
        //     }

        //     if(!isValid){
        //         this.showToast('Seller POA error', 'Please Upload Seller POA','error');
        //         return;
        //     }   
        // }

        this.primaryBuyer.Channel__c = this.primarybuyerChannel;
        console.log('this.primaryBuyer.Channel__c', this.primaryBuyer.Channel__c)
        this.lstJointBuyers.forEach((byr) => {
            byr['Channel__c'] = this.jointBuyerChannel;
        });
        // to check ownership percentage is 100

        console.log('check ownership ');
        if (!isValid) {
            this.showToast('Invalid Data inputs', 'Please check your provided inputs', 'error');

        } else if (!this.checkOwnershipPercent()) {
            isValid = false;
            //  this.showToast('Ownership Percentage Error', 'Ownership percentage should be 100 exactly','error');
        } else if (!this.validateDocUploads()) {
            isValid = false;
            this.showToast('Required Document missing', 'Please upload the mandatory documents', 'error');
        } else if (!isValid) {
            isValid = false;
            this.showToast('Invalid Input', 'Please check for the required field ', 'error');
        } else if (isValid) {
            //this.showSpinner =true;

            this.primaryBuyer['Buyer_Type__c'] = this.buyerPrimaryData.Buyer_Type__c;

            this.lstJointBuyers.forEach((byr) => {
                byr['Buyer_Type__c'] = this.buyerPrimaryData.Buyer_Type__c;
            });

            console.log('Check case record type creating buyers ', this.caseRecordType);
            console.log('check buyer map ', JSON.stringify(this.mapBuyerAndDocs));

            this.mapBuyerAndDocs.forEach((zz, k) => {
                console.log('zz ', JSON.stringify(zz));
                console.log('check k ', k);
            });

            //console.log('cehck primary Data ', JSON.stringify(this.buyerPrimaryData.Buyer_POA));

            let srInfo = {
                'cseId': this.cseObj.Id,
                'buyerType': this.buyerPrimaryData.Buyer_Type__c,
                // 'requestType' : this.buyerPrimaryData.Request_Type__c,
                // 'suRequestType' : this.buyerPrimaryData.Request_Sub_Type__c,
                'relation': this.buyerPrimaryData.RelationType,
                'customerUnitId': this.customerUnitId,
                'caseRecordType': this.caseRecordType,
                'untrackedAgency': this.agencyDetails.untrackedAgency,
                'agencyId': this.agencyDetails.existingAgency,
                'caseStatus': 'Submitted',
                'jointBuyersCount': Number(this.buyerPrimaryData.noOfJointBuyer),
                //'isBuyerPOA' : this.buyerPrimaryData.Buyer_POA == undefined ? false : this.buyerPrimaryData.Buyer_POA,
                //'isSellerPOA' : this.buyerPrimaryData.Seller_POA == undefined ? false : this.buyerPrimaryData.Seller_POA,
                'agencyAvailable': this.buyerPrimaryData.Agency_Available == undefined ? false : this.buyerPrimaryData.Agency_Available,
                'courtOrders': this.buyerPrimaryData.Court_Orders__c == undefined ? false : this.buyerPrimaryData.Court_Orders__c,
                'assignmentFee': Number(this.assignmentFees),
                'balanceToPay': Number(this.cuDetails.Outstanding_Amont__c),
                'assignmentFeeWaveOff': this.buyerPrimaryData.Assignment_Fee_Wave_Off__c ? true : false,
                'isCustomerPOA': this.isCustomerPOA,
                'isOqoodCopy': this.isOqoodCopy
            };

            /*console.log('Check the byr POA >> ', JSON.stringify(this.buyerPrimaryData.Buyer_POA));
             if(this.buyerPrimaryData.Buyer_POA == true){
                 srInfo['buyerPOA'] = this.POADetail.buyerPOA;
                 console.log('Buyer POA Id ', JSON.stringify(this.POADetail.buyerPOA));
                 console.log('Buyer POA Id 2 >> ', JSON.stringify(srInfo['buyerPOA']));
             }
             console.log('Buyer POA Id ', JSON.stringify(this.POADetail.buyerPOA));
             if(this.buyerPrimaryData.Seller_POA == true){
                 srInfo['sellerPOA'] = this.POADetail.sellerPOA;
                 console.log('Seller POA Id ',JSON.stringify(this.POADetail.sellerPOA));
             }
             console.log('Seller POA Id ',JSON.stringify(this.POADetail.sellerPOA));*/
            let additionalDoc = this.template.querySelector('.AdditionalDocs');

            let docStatus = additionalDoc.getStatus();
            console.log('Check doc status for additinal ', JSON.stringify(docStatus));
            let caseRelatedDocs = [];
            if (docStatus.allRequiredUploaded) {
                docStatus.docList.forEach((doc) => {
                    caseRelatedDocs.push(doc.document__c);
                });
            }

            srInfo['additinalDocs'] = caseRelatedDocs;

            let primaryBuyerObj = {
                'buyer': this.primaryBuyer,
                'docList': this.mapBuyerAndDocs.get('primaryBuyer')
            };
            console.log('check primary buyr ', primaryBuyerObj);
            console.log('check primary buyr ', JSON.stringify(primaryBuyerObj));

            let jointBuyers = [];

            this.lstJointBuyers.forEach((byr, indx) => {
                let temp = {
                    'buyer': byr,
                    'docList': this.mapBuyerAndDocs.get(indx)
                };

                jointBuyers.push(temp);
            });

            console.log(JSON.stringify(srInfo));
            this.showSpinner = true;
            createBuyer({
                'primaryBuyer': primaryBuyerObj,
                'lstJointBuyers': jointBuyers,
                'srInfoObj': srInfo,
                'lstDlt': Array.from(this.setDlt),
                'joinBuyerUpdateList': this.listOfBuyersExistingPlusNew
            }).then((data) => {
                console.log('Data ', data);
                /*let caseId = data.caseId
                console.log('CaseID====>', caseId)*/
                //Commented by Arundhati as case creation not needed on 30-Jan-2025
                if (data.success == 'success') {
                   /* if (cvids && cvids.length) {
                        associateCaseNContentVersions({ caseId: caseId, documents: cvids })
                            .then((result) => {
                                console.log('result: ', result);
                                // this.navigatingToCase();
                                // this.isLoading = false;
                                //  this.showToast('Success',this.caseSuccessMessage,'success');
                                // this.showToast('Success', 'Fund Transfer created succesfully.', 'success');
                                this.hideSpinner();
                                // this.showSuccessMessage('Aggregated Payment Line Item created!');
                                // this.navigateToRecordPage(caseId, 'Case');

                            })
                            .catch((error) => {

                            });
                    }*/
                   //Commented by Arundhati as case creation not needed on 30-Jan-2025
                    console.log('Everything done');
                    this.showSpinner = false;
                    this.showToast('Success', 'Buyer created Succesfully', 'success');
                    //this.navigateToCase(data.caseId);//Commented by Arundhati as case creation not needed on 30-Jan-2025
                    this.navigateToCase(this.salesBookingId)
                } else if (data.success == 'error') {
                    console.log('Error Occured');
                    this.showSpinner = false;
                    this.showToast('Error', 'Error Occured in Transaction', 'error');
                }
            }).catch((error) => {
                this.showSpinner = false;
                console.log('Error >> ', error);
                this.showToast('Error', error.body.message, 'error');
            });
        }
    }

    //Manoj
    isCustomerPOAHandler(event) {
        this.isCustomerPOA = event.detail.checked;
        if (this.buyerPrimaryData.Buyer_Type__c == 'Individual') {
            let tempDocListAdditional = JSON.parse(JSON.stringify(this.docListIndividual));
            this.docListIndividual = [];
            tempDocListAdditional.forEach((rec) => {
                let temp = {};
                temp['docName'] = rec.docName;
                temp['required'] = rec.docName == 'Customer POA' ? this.isCustomerPOA : rec.required;
                console.log('check additional docs ', rec);
                this.docListIndividual.push(temp);
                console.log('Populating additinal documents');
            });
            this.docList = this.buyerPrimaryData.Buyer_Type__c == 'Individual' ? this.docListIndividual : this.docListCorporate;

            this.primaryBuyer.docList = JSON.parse(JSON.stringify(this.docList));

        } else {

            let tempDocListAdditional = JSON.parse(JSON.stringify(this.docListCorporate));
            this.docListCorporate = [];
            tempDocListAdditional.forEach((rec) => {
                let temp = {};
                temp['docName'] = rec.docName;
                temp['required'] = rec.docName == 'Customer POA' ? this.isCustomerPOA : rec.required;
                console.log('check additional docs ', rec);
                this.docListCorporate.push(temp);
                console.log('Populating additinal documents');
            });
            this.docList = this.buyerPrimaryData.Buyer_Type__c == 'Individual' ? this.docListIndividual : this.docListCorporate;

            this.primaryBuyer.docList = JSON.parse(JSON.stringify(this.docList));

        }


    }

    isOqoodCopyHandler(event) {
        this.isOqoodCopy = event.detail.checked;
        console.log('this.isOqoodCopy --->', this.isOqoodCopy)
        let tempDocListAdditional = JSON.parse(JSON.stringify(this.docListIndividual));
        this.docListIndividual = [];
        tempDocListAdditional.forEach((rec) => {
            let temp = {};
            temp['docName'] = rec.docName;
            temp['required'] = rec.docName == 'Oqood Copy' ? this.isOqoodCopy : rec.required;
            console.log('check additional docs ', rec);
            this.docListIndividual.push(temp);
            console.log('Populating additinal documents');
        });
        this.docList = this.buyerPrimaryData.Buyer_Type__c == 'Individual' ? this.docListIndividual : this.docListCorporate;

        this.primaryBuyer.docList = JSON.parse(JSON.stringify(this.docList));
    }

    validateDOCByClass(cls) {
        this.template.querySelector(cls).validateInputs();
        return this.template.querySelector(cls).getStatus();
    }

    validateAgencyDetails() {
        if ((this.agencyDetails.untrackedAgency != null && this.agencyDetails.untrackedAgency != undefined && this.agencyDetails.untrackedAgency != '')
            ||
            (this.agencyDetails.existingAgency != null && this.agencyDetails.existingAgency != undefined && this.agencyDetails.existingAgency != '')
        ) {
            return true;
        }
        return false;

    }

    validateDocUploads(m) {
        console.log('validate docs in action');
        let isValid = true;

        const uploadDocsElements = this.template.querySelectorAll('c-crm_-upload-docs');
        console.log('check length ', uploadDocsElements.length);
        for (let i = 0; i < uploadDocsElements.length; i++) {
            let status = uploadDocsElements[i].getStatus();
            console.log('this first loop  and length ', JSON.stringify(status.docList));

            for (let j = 0; j < status.docList.length; j++) {

                if (this.mapBuyerAndDocs.has(status.docList[j].parent)) {
                    console.log('check j ', j);
                    this.mapBuyerAndDocs.get(status.docList[j].parent).push(
                        {
                            'docId': status.docList[j].docId,
                            'docFileName': status.docList[j].docFileName,
                            'docName': status.docList[j].docName,
                            'documentId': status.docList[j].document__c
                        }
                    );
                } else {
                    console.log('check else j ', j);

                    let temp = {
                        'docId': status.docList[j].docId,
                        'docFileName': status.docList[j].docFileName,
                        'docName': status.docList[j].docName,
                        'documentId': status.docList[j].document__c
                    };
                    let lst = [];
                    lst.push(temp);
                    this.mapBuyerAndDocs.set(status.docList[j].parent, lst);
                }
            }
            console.log('check doc validdity ', isValid);
            console.log('this first loop 2 ', status.allRequiredUploaded);

            if (!status.allRequiredUploaded && m != 'draft') {
                console.log('inside if');
                isValid = false;
                this.mapBuyerAndDocs = new Map();
                console.log('Validating inputs by child from parent>>>>>>');
                uploadDocsElements[i].validateInputs();
                // this.showToast('Error', 'Check '+uploadDocsElements[i].parent+' Documents', 'error');
                break;
            }
        }


        console.log('check return value ', isValid);
        return isValid;
    }

    validateFileInputs() {
        const requiredFields = this.template.querySelectorAll('.ReqDocument');

        let isValid = true;
        requiredFields.forEach(field => {
            console.log('Check val ', field.value, ' >>> ', field.required);
            if (!field.value && field.required) {
                field.classList.add('slds-has-error');
                isValid = false;
            } else {
                field.classList.remove('slds-has-error');
            }
        });

        if (isValid) {
            console.log('All the documents are validated');
        } else {
            console.error('Please fill in all required fields.');
        }
        return isValid;
    }

    getDocumentList() {
        console.log('getting document in action');
        this.uploadedDocList = [];

        const docFields = this.template.querySelectorAll('.BuyerDoc');
        console.log('got the list');
        docFields.forEach((fld) => {
            console.log('check length ', fld.files.length);
            console.log('check buyer  >> >> ', fld.dataset.buyer);

            if (fld.files.length > 0) {
                console.log('array added');
                Array.from(fld.files).forEach((fle) => {
                    const reader = new FileReader();

                    reader.onload = (event) => {
                        const fileContent = event.target.result;
                        const base64 = reader.result.split(',')[1];
                        console.log('fine till obj ');
                        let temp = {
                            'fileName': fle.name,
                            'fileContents': base64,
                            'contentType': fle.type
                        };
                        console.log('fine after obj ');
                        let obj = { 'Id': 11, 'fileInfo': temp };
                        console.log('fine on last line');
                        // this.uploadedDocList.push(obj);

                    };

                    reader.readAsText(fle);

                    console.log('Will read t ');
                });
            }
        });
    }

    checkOwnershipPercent() {
        /*let ownrPercentage = Number(this.primaryBuyer['Ownership_Percentage__c']);
        
        this.lstJointBuyers.forEach((byr)=>{
            console.log('Numbered');
            ownrPercentage = Number(ownrPercentage) + Number(byr['Ownership_Percentage__c']);
        });

        this.totalPercentCount = this.totalPercentExistingCount + ownrPercentage;

        console.log('check percentage ', ownrPercentage);
        if(this.totalPercentCount == 100){
            return true;
        }
        return false;*/
        console.log('this.listOfBuyersExistingPlusNew', this.listOfBuyersExistingPlusNew)

        if (this.totalPercentExistingCount === 100) {

            const invalidPercentage = this.listOfBuyersExistingPlusNew.some(item => {
                return item.OwnershipPercent == 0 || item.OwnershipPercent === '' || !item.OwnershipPercent;
            });

            if (invalidPercentage) {
                console.log('Found invalid percentage');
                this.showToast(
                    'Ownership Percentage Error',
                    'Ownership percentage should be greater than 0 for all entries.',
                    'error'
                );
                return false; // Prevent further processing
            }

            console.log('All percentages are valid, total is 100');
            return true; // Validation passed
        } else {
            console.log('Total percentage is not 100');
            this.showToast(
                'Ownership Percentage Error',
                'The total ownership percentage must be exactly 100.',
                'error'
            );
            return false; // Prevent further processing
        }

        // 
        // if(this.totalPercentExistingCount == 100) {
        //     return true;
        // }
        //  console.log('outside loop 1')
    }

    configureFor_Add_Joint_Buyer() {
        console.log('Config for joint buyers addition');
        console.log('check existing ', this.existingBuyers);

        getExistingBuyers({ 'recId': this.customerUnitId }).then((data) => {
            console.log('check buyer data ', data);
            if (data) {

                this.buyerPrimaryData.Buyer_Type__c = data.primaryBuyer.Buyer_Type__c;

                this.primaryBuyer = JSON.parse(JSON.stringify(data.primaryBuyer));

                this.primaryBuyer.disableFields = true;

                this.isSPAExecuted = data.sb.SPA_Status__c && data.sb.SPA_Status__c == 'SPA Executed' ? true : false;
                //alert('this.isSPAExecuted :: '+this.isSPAExecuted);

            }
        }).catch((error) => {
            console.log('Error ', error);
        });
    }

    showToast(title, msg, variant) {
        const evt = new ShowToastEvent({
            'title': title,
            'message': msg,
            'variant': variant
        });
        this.dispatchEvent(evt);
    }

    handleDocUploadFinished(event) {
        console.log('Doc Upload Done');
        console.log('check name', event.detail.files[0].name);
        console.log('check Id ', event.detail.files[0].documentId);
        console.log('check input buyer  ', event.target.dataset.buyer);
    }

    handleCancel() {
        if (this.mode == 'draft') {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.cseObj.Id,
                    objectApiName: 'AccouCasent',
                    actionName: 'view'
                },
            });
        } else {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId:   this.salesBookingId,
                    objectApiName: 'Sales_Booking__c',
                    actionName: 'view'
                },
            });
        }
    }


    handleNext(event) {
        //this.isNextVisible = false

        let isValid = true;
        let index = event.target.dataset.index;

        let secondEmailInput = this.lstJointBuyers.map(buyer => buyer.Email__c);
        console.log('secondEmailInput ', secondEmailInput)
        this.mapSafeToSubmit.forEach((rec) => {
            if (isValid) {
                if (!rec.safe) {
                    isValid = false;
                }
            }
        });
        var isVal = true;
        // checkEmail(){
            
        // }
        console.log('isVal 11==> ', isVal);
        var listOfBuyersEmail = [];
        var listOfBuyersContact = [];
        listOfBuyersEmail.push( this.primaryBuyer.Email__c)
        listOfBuyersContact.push( this.primaryBuyer.Mobile__c)
        this.lstJointBuyers.filter((buyer) => {
            listOfBuyersEmail.push(buyer.Email__c);
            listOfBuyersContact.push(buyer.Mobile__c);
        })
        console.log('listOfBuyersEmail ==> ', JSON.stringify(listOfBuyersEmail));
        console.log('listOfBuyersContact ==> ', JSON.stringify(listOfBuyersContact));
        if (isVal && listOfBuyersEmail.length > 0) {
            console.log('inside listOfBuyersEmail ==> ');
            const uniqueEmails = [];
            const duplicateEmails = [];
            listOfBuyersEmail.forEach(email => {
                if (uniqueEmails.includes(email)) {
                    duplicateEmails.push(email);
                } else {
                    uniqueEmails.push(email);
                }
            })
            console.log('duplicateEmails ==> ', JSON.stringify(duplicateEmails));
            console.log('uniqueEmails ==> ', JSON.stringify(uniqueEmails));
            if (duplicateEmails.length > 0) {
                this.showToast('', 'Duplicate email found : ' + JSON.stringify(duplicateEmails), 'error');
                isVal = false;
              //  this.isLoading = false;
            } else {
                isVal = true;
              //  this.isLoading = false;
            }
        }
        if (isVal && listOfBuyersContact.length > 0) {
            var uniquePhone = [];
            var duplicatePhones = [];
            listOfBuyersContact.forEach(phone => {
                if (uniquePhone.includes(phone)) {
                    duplicatePhones.push(phone);
                } else {
                    uniquePhone.push(phone);
                }
            })
            console.log('duplicatePhones ==> ', JSON.stringify(duplicatePhones));
            console.log('uniquePhone ==> ', JSON.stringify(uniquePhone));
            if (duplicatePhones.length > 0) {
                this.showToast('', 'Duplicate phone found : ' + JSON.stringify(duplicatePhones), 'error');
                isVal = false;
                //this.isLoading = false;
            } else {
                isVal = true;
            }
        }
        
      

        if (!isValid) {
            this.showToast('Wait ', 'Document upload in progress', 'error');
            return;
        }

        console.log('check joint buyers count ', this.buyerPrimaryData.noOfJointBuyer, ' >> ', this.lstJointBuyers.length);
        if (Number(this.buyerPrimaryData.noOfJointBuyer - 1) > this.lstJointBuyers.length) {
            this.showToast('Error ', 'Please add joint buyers', 'error');
            return;
        }




        const requiredFields = this.template.querySelectorAll('.ReqDataField');
        //   let isValid = true;
        console.log('check data fields length ', requiredFields.length);


        requiredFields.forEach(field => {
            console.log('check filed validity >>>> ', field.checkValidity());
            if (!field.value || !field.checkValidity()) {

                field.classList.add('slds-has-error');
                isValid = false;
                this.showToast('Invalid Data inputs', 'Please check your provided inputs', 'error');
                return;
            } else {
                field.classList.remove('slds-has-error');
            }
        });
        let emailInput = this.primaryBuyer.Email__c;
        console.log('Email Input ', emailInput)
        if (emailInput && isValid) {
            const validEmailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,10}(?:\.[a-zA-Z]{2,})*$/;

            const invalidComAfterSpecificDomainRegex = /@([a-zA-Z0-9.-]+)\.com(?!(?:\.[a-zA-Z]{2})?$)/;
            const multipleComRegex = /\.com.*\.com/;

            if (validEmailRegex.test(emailInput)) {
                // event.preventDefault()
                if (invalidComAfterSpecificDomainRegex.test(emailInput) || multipleComRegex.test(emailInput)) {
                    console.log('Invalid Email : invalid trailing characters found. Please verify the domain.');
                    // event.preventDefault()
                    this.showToast('Error', 'Invalid Email : invalid trailing characters found. Please verify the domain.', 'error');

                    // this.lightningAlertHandler('Invalid Email : invalid trailing characters found. Please verify the domain.','error','Error')
                    this.showSpinner = false;
                    isValid = false;
                }
                else {
                    console.log('Valid email');

                }
            }
            else {
                console.log('Invalid: Email format is incorrect');
                this.showToast('Error', 'Please provide a valid email Id', 'error');
                // this.lightningAlertHandler('Please provide a valid email Id','error','Error')
                isValid = false;
                this.showSpinner = false;

            }
        }


        if (secondEmailInput && isValid) {
            const validEmailRegex = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,10}(?:\.[a-zA-Z]{2,})*$/;

            const invalidComAfterSpecificDomainRegex = /@([a-zA-Z0-9.-]+)\.com(?!(?:\.[a-zA-Z]{2})?$)/;
            const multipleComRegex = /\.com.*\.com/;
            for (let email of secondEmailInput) {
                if (validEmailRegex.test(email)) {
                    // event.preventDefault()
                    if (invalidComAfterSpecificDomainRegex.test(email) || multipleComRegex.test(email)) {
                        console.log('Invalid Email : invalid trailing characters found. Please verify the domain.');
                        // event.preventDefault()
                        this.showToast('Error', 'Invalid Email : invalid trailing characters found. Please verify the domain.', 'error');

                        // this.lightningAlertHandler('Invalid Email : invalid trailing characters found. Please verify the domain.','error','Error')
                        this.showSpinner = false;
                        isValid = false;
                    }
                    else {
                        console.log('Valid email');

                    }
                }
                else {
                    console.log('Invalid: Email format is incorrect');
                    this.showToast('Error', 'Please provide a valid email Id', 'error');
                    // this.lightningAlertHandler('Please provide a valid email Id','error','Error')
                    isValid = false;
                    this.showSpinner = false;

                }
            }
        }

        // return;
        if (this.buyerPrimaryData.Agency_Available == true && isValid) {
            isValid = this.validateAgencyDetails();
            console.log('>>>>>>>  check agency Details  ', isValid);
            if (!isValid) {
                this.showToast('Agency Input needed', 'Please enter agency information', 'error');
                return;
            }
        }

        /*console.log('poa validation');

         if(this.buyerPrimaryData.Buyer_POA == true && isValid){
             console.log('poa validation');
             let status = this.validateDOCByClass('.BuyerPOA');
            
             isValid =status.allRequiredUploaded;

             if(status.allRequiredUploaded){
                 this.POADetail['buyerPOA'] = status['docList'][0].document__c;
             }
             console.log( ' chack status ', JSON.stringify(status));
             if(!isValid){

                this.showToast('Buyer POA error', 'Please Upload buyer POA','error');
                 return;
             }
         }

         if(this.buyerPrimaryData.Seller_POA == true && isValid){
             let status = this.validateDOCByClass('.SellerPOA');
          
             isValid =status.allRequiredUploaded;
             console.log( ' chack status ', JSON.stringify(status));
             if(status.allRequiredUploaded){
                 this.POADetail['sellerPOA'] = status['docList'][0].document__c;
             }

             if(!isValid){
                 this.showToast('Seller POA error', 'Please Upload Seller POA','error');
                 return;
             }   
         }*/


        // to check ownership percentage is 100

        console.log('check ownership ');
        if (!isValid) {
            this.showToast('Invalid Data inputs', 'Please check your provided inputs', 'error');

        } /*else if(!this.checkOwnershipPercent() ){
            isValid = false;
            this.showToast('Ownership Percentage Error', 'Ownership percentage should be 100 exactly','error');
        }*/else if (!this.validateDocUploads()) {
            isValid = false;
            this.showToast('Required Document missing', 'Please upload the mandatory documents', 'error');
        } else if (!isValid) {
            isValid = false;
            this.showToast('Invalid Input', 'Please check for the required field ', 'error');
        } else if (isValid && isVal) {
            /*this.showScreen1 = false;
            this.showScreen2 = true;*/
            this.isEditVisible = true
            this.showExistingBuyer = true;
            this.getBuyersDetails();
        }
    }

    handleBack() {
        this.showScreen1 = true;
        this.showScreen2 = false;
    }

    navigateToCase(salesBookingId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: salesBookingId,
                objectApiName: 'Sales_Booking__c',
                actionName: 'view'
            },
        });
    }

    agencyDetailChanged(event) {
        this.agencyDetails[event.target.name] = event.detail.value;
    }

    handleAgencyValueChanged(event) {
        console.log('custom lookup value >> ', JSON.stringify(event.detail.selectedRecord));
        if (event.detail.selectedRecord != null && event.detail.selectedRecord != undefined) {
            this.agencyDetails['existingAgency'] = event.detail.selectedRecord.Id;
        } else {
            this.agencyDetails['existingAgency'] = null;
        }

        console.log('check agency details ', JSON.stringify(this.agencyDetails));
    }

    handleSaveAsDraft(event) {
       /* console.log('check buyer primary Data new >', JSON.stringify(this.buyerPrimaryData));
        console.log('check caseId  ', JSON.stringify(this.cseObj.Id));
        let isValid = true;
        this.mapSafeToSubmit.forEach((rec) => {
            if (isValid) {
                if (!rec.safe) {
                    isValid = false;
                }
            }
        });

        if (!isValid) {
            this.showToast('Wait ', 'Document upload in progress', 'error');
            return;
        }
        //const isValid = true;
        // let cvids = [];
        // this.documentmap.forEach((rec)=>{
        //     if(isValid){
        //         if(rec.cvId && !cvids.includes(rec.cvId))

        //             cvids.push(rec.cvId);
        //         if(!rec.safe){
        //             isValid =false;
        //         }
        //     }
        // });
        // console.log('cvIdss===>',cvids)

        this.showSpinner = true;
        let srInfo = {
            'cseId': this.cseObj.Id,
            'buyerType': this.buyerPrimaryData.Buyer_Type__c,
            // 'requestType' : this.buyerPrimaryData.Request_Type__c,
            // 'suRequestType' : this.buyerPrimaryData.Request_Sub_Type__c,
            'relation': this.buyerPrimaryData.RelationType,
            'customerUnitId': this.customerUnitId,
            'caseRecordType': this.caseRecordType,
            'untrackedAgency': this.agencyDetails.untrackedAgency,
            'agencyId': this.agencyDetails.existingAgency,
            'caseStatus': 'Draft',
            'jointBuyersCount': Number(this.buyerPrimaryData.noOfJointBuyer),
            //'isBuyerPOA' : this.buyerPrimaryData.Buyer_POA == undefined ? false : this.buyerPrimaryData.Buyer_POA,
            //'isSellerPOA' : this.buyerPrimaryData.Seller_POA == undefined ? false : this.buyerPrimaryData.Seller_POA,
            'agencyAvailable': this.buyerPrimaryData.Agency_Available == undefined ? false : this.buyerPrimaryData.Agency_Available,
            'courtOrders': this.buyerPrimaryData.Court_Orders__c == undefined ? false : this.buyerPrimaryData.Court_Orders__c,
            'assignmentFee': Number(this.assignmentFees),
            'balanceToPay': Number(this.cuDetails.Outstanding_Amont__c),
            'assignmentFeeWaveOff': this.buyerPrimaryData.Assignment_Fee_Wave_Off__c ? true : false,
            'isCustomerPOA': this.isCustomerPOA,
            'isOqoodCopy': this.isOqoodCopy
        };
        console.log('this.isOqoodCopy===> ', this.isOqoodCopy)
        this.validateDocUploads('draft');

        let primaryBuyerObj = {
            'buyer': this.primaryBuyer,
            'docList': this.mapBuyerAndDocs.get('primaryBuyer')
        };

        let jointBuyers = [];

        this.lstJointBuyers.forEach((byr, indx) => {
            let temp = {
                'buyer': byr,
                'docList': this.mapBuyerAndDocs.get(indx)
            };

            jointBuyers.push(temp);
        });

        let additionalDoc = this.template.querySelector('.AdditionalDocs');

        let docStatus = additionalDoc.getStatus();
        console.log('Check doc status for additinal ', JSON.stringify(docStatus));
        let caseRelatedDocs = [];

        docStatus.docList.forEach((doc) => {
            if (doc.document__c != null && doc.document__c != undefined) {
                caseRelatedDocs.push(doc.document__c);
            }

        });


        srInfo['additinalDocs'] = caseRelatedDocs;


        /*if(this.buyerPrimaryData.Buyer_POA == true){
            console.log('poa validation');
            let status = this.validateDOCByClass('.BuyerPOA');
            if(status.allRequiredUploaded){
                this.POADetail['buyerPOA'] = status['docList'][0].document__c;
            }
        }
 
        if(this.buyerPrimaryData.Seller_POA == true){
            let status = this.validateDOCByClass('.SellerPOA');
            console.log( ' chack status ', JSON.stringify(status));
            if(status.allRequiredUploaded){
                this.POADetail['sellerPOA'] = status['docList'][0].document__c;
            }
        }

        if(this.buyerPrimaryData.Buyer_POA == true){
            srInfo['buyerPOA'] = this.POADetail.buyerPOA;
            console.log('Buyer POA Id ', JSON.stringify(this.POADetail.buyerPOA));
            console.log('Buyer POA Id 2 >> ', JSON.stringify(srInfo['buyerPOA']));
        }
        console.log('Buyer POA Id ', JSON.stringify(this.POADetail.buyerPOA));
        if(this.buyerPrimaryData.Seller_POA == true){
            srInfo['sellerPOA'] = this.POADetail.sellerPOA;
            console.log('Seller POA Id ',JSON.stringify(this.POADetail.sellerPOA));
        }*/


        /*console.log('check delatable before draft ', JSON.stringify(Array.from(this.setDlt)));
        saveDraft({
            'primaryBuyer': primaryBuyerObj,
            'lstJointBuyers': jointBuyers,
            'srInfoObj': srInfo,
            'lstDlt': Array.from(this.setDlt)
        }).then((data) => {
            console.log('Data ', data);
            if (data.success == 'success') {

                console.log('Draf done');
                this.showSpinner = false;
                this.showToast('Success', 'Drafted Succesfully', 'success');
               // this.navigateToCase(data.caseId);//Commented by Arundhati as case creation not needed on 30-Jan-2025
               this.navigateToCase(this.salesBookingId)
               this.showSpinner = false;

            } else if (data.success == 'success') {
                this.showSpinner = false;
                this.showToast('Error', 'Error in transaction', 'error');
            } else if (data.success == 'error') {
                console.log('Error Occured');
                this.showSpinner = false;
                this.showToast('Error', 'Error Occured in Transaction', 'error');
            }
        }).catch((error) => {
            console.log('Error >> ', error);
            this.showSpinner = false;

        });
        this.mapBuyerAndDocs = new Map();*/
    }

    handleAddToMap(event) {
        console.log('add to map in action', JSON.stringify(event.detail));

        this.mapSafeToSubmit.set(event.detail.docUniqueName, event.detail.cdId);
        console.log('this.mapSafeToSubmit===>', this.mapSafeToSubmit)
        this.documentmap.set(event.detail.cdId, event.detail);
        console.log('this.documentmap===>', this.documentmap)
        console.log('process done on updation ');
    }

    handleUpdateToMap(event) {
        console.log('check update to map clean end ', JSON.stringify(event.detail));
        this.mapSafeToSubmit.set(event.detail.docUniqueName, event.detail);
        console.log('Map while update doc', JSON.stringify(this.mapSafeToSubmit))
        console.log('process clean ended');

        let olddata = this.documentmap.get(event.detail.cdId);
        console.log('Old Data doc===>', JSON.stringify(olddata))
        let newdata = event.detail;
        console.log('New Data====>', JSON.stringify(newdata))
        newdata.cvId = newdata.cvId ? newdata.cvId : olddata.cvId;

        this.documentmap.set(event.detail.cdId, newdata);
        console.log('documentmap===>', this.documentmap)
        const uploadDocComp = this.template.querySelector('c-crm_-upload-docs');
        let obj = uploadDocComp.getStatus();
        if (obj.allRequiredUploaded) {
            this.allRequiredUploaded = true;
        }
        this.additionJointBuyer = uploadDocComp.getStatus().docList;
        console.log('Fund transfer Doc', JSON.stringify(this.additionJointBuyer))
    }

    async loadDraftedDetails() {
        this.showSpinner = true;
        this.isDraftMode = true;
        console.log('check draft details');
        let temp = {};
        // temp.Request_Type__c= this.cseObj.Request_Type__c;

        //  if(temp.Request_Type__c != undefined || temp.Request_Type__c != null || temp.Request_Type__c != ''){
        //  this.reqSubTypeAction.showReqSubType = true;

        let event = {};
        // event.detail ={'value' : this.cseObj.Request_Type__c},
        // event.target ={'name' : 'Request_Type__c'};
        console.log('triggering the event ');

        // this.buyerDetailChanged(event);
        // temp.Request_Type__c= this.cseObj.Request_Type__c;


        // event.detail ={'value' : this.cseObj.Request_Sub_Type__c},
        // event.target ={'name' : 'Request_Sub_Type__c'};
        // console.log('triggering the event 2');

        // this.buyerDetailChanged(event);
        // temp.Request_Sub_Type__c= this.cseObj.Request_Sub_Type__c;

        temp.Buyer_Type__c = this.cseObj.Buyer_Type__c;

        temp.RelationType = this.cseObj.Relation_Type__c;
        temp.Court_Orders__c = this.cseObj.Court_Orders__c;
        //temp.Buyer_POA= this.cseObj.Is_Buyer_POA__c;
        //temp.Seller_POA= this.cseObj.Is_Seller_POA__c;
        temp.Assignment_Fee_Wave_Off__c = this.cseObj.Assignment_Fee_Wave_Off__c;

        // Setting Agency
        temp.Agency_Available = (this.cseObj.Agency__c != null && this.cseObj.Agency__c != undefined) || (this.cseObj.Unregistered_Agency_Name__c != null && this.cseObj.Unregistered_Agency_Name__c != undefined) ? true : false;

        temp.noOfJointBuyer = this.cseObj.No_of_Joint_Buyers__c.toString();
        console.log('check joint buyers ', typeof this.cseObj.No_of_Joint_Buyers__c);
        console.log('check joint buyers stringified ', JSON.stringify(this.jbCountValueSet));

        this.buyerPrimaryData = temp;

        this.agencyDetails = {};
        this.agencyDetails.untrackedAgency = this.cseObj.Unregistered_Agency_Name__c;
        this.agencyDetails.existingAgency = this.cseObj.Agency__c;
        console.log('Check Agency ', this.cseObj.Agency__c);




        // Done loading the primar data

        let buyersData = await getDraftBuyersDetails({ 'cseId': this.cseObj.Id });
        console.log('fine till here new cool'); console.log('buyersData==> ', buyersData)
        console.log('Joint byr ', JSON.stringify(buyersData.jointBuyers));
        if (buyersData.primaryBuyer != undefined) {
            console.log('prim byr ', JSON.stringify(buyersData.primaryBuyer));
            this.primaryBuyer = JSON.parse(JSON.stringify(buyersData.primaryBuyer));
            console.log('Got the buyer data ', this.primaryBuyer);
        }
        if (temp.Buyer_Type__c == 'Individual') {
            if (this.primaryBuyer.Nationality__c != undefined || this.primaryBuyer.Nationality__c != null) {
                temp['Nationality'] = this.primaryBuyer.Nationality__c;
            }
            if (this.primaryBuyer.Nationality__c != undefined || this.primaryBuyer.Nationality__c != null) {
                temp['Country'] = this.primaryBuyer.Country_of_Residence__c;
            }
            temp.Date_of_Birth__c = this.primaryBuyer.Date_of_Birth__c;

        }

        if (temp.Buyer_Type__c == 'Corporate') {
            console.log('Company ', this.primaryBuyer.Company_Registration_Date__c);
            if (this.primaryBuyer.Company_Registration_Date__c != undefined || this.primaryBuyer.Company_Registration_Date__c != null) {
                temp['Date_of_Birth__c'] = this.primaryBuyer.Company_Registration_Date__c;
                console.log('DOne ');
            }
            if (this.primaryBuyer.Nationality__c != undefined || this.primaryBuyer.Nationality__c != null) {
                temp['Country'] = this.primaryBuyer.Country_of_Registration__c;
            }
        }

        console.log('check for document >>> ', JSON.stringify(buyersData.caseDocuments));
        console.log('check additional document list ', JSON.stringify(this.docListAdditional));
        if (buyersData.caseDocuments != null && buyersData.caseDocuments.length > 0) {
            let tempAdditionalDoc = JSON.parse(JSON.stringify(this.docListAdditional));
            console.log('Insode if >>> ');
            tempAdditionalDoc.forEach((doc) => {
                console.log('Looping good');
                for (let i = 0; i < buyersData.caseDocuments.length; i++) {
                    if (doc.docName == buyersData.caseDocuments[i]['Document_Type__c']) {
                        doc.uploaded = true;
                        doc.document__c = buyersData.caseDocuments[i]['Id'];
                        doc.rec = buyersData.caseDocuments[i];
                        console.log('Done upload work >>', JSON.stringify(doc.rec));
                    }
                }

            });
            console.log('check additional doc list ', JSON.stringify(tempAdditionalDoc));

            this.docListAdditional = tempAdditionalDoc;

        }
        console.log('loop clean ended');

        /*if(buyersData.buyerPOA != null && buyersData.buyerPOA != undefined){
            this.lstBuyerPOA[0].document__c = buyersData.buyerPOA.Id;
            this.lstBuyerPOA[0].uploaded =true;
            this.lstBuyerPOA[0].rec =buyersData.buyerPOA;
        }
        if(buyersData.sellerPOA != null && buyersData.sellerPOA != undefined){
            this.lstSellerPOA[0].document__c = buyersData.sellerPOA.Id;
            this.lstSellerPOA[0].uploaded =true;
            this.lstSellerPOA[0].rec = buyersData.sellerPOA;
        }*/


        this.lstJointBuyers = JSON.parse(JSON.stringify(buyersData.jointBuyers));


        this.disablePrimaryFormfields = true;
        this.showButtons = true;
        this.showDetails = true;

        this.docList = this.buyerPrimaryData.Buyer_Type__c == 'Individual' ? this.docListIndividual : this.docListCorporate;

        this.primaryBuyer.docList = JSON.parse(JSON.stringify(this.docList));

        if (this.primaryBuyer.Documents__r != undefined && this.primaryBuyer.Documents__r != null && this.primaryBuyer.Documents__r.length > 0) {
            this.markUploadForDoc(this.primaryBuyer.docList, this.primaryBuyer.Documents__r);
        }


        if (this.lstJointBuyers.length > 0) {
            for (let i = 0; i < this.lstJointBuyers.length; i++) {
                this.lstJointBuyers[i].docList = JSON.parse(JSON.stringify(this.docList));
                if (this.lstJointBuyers[i].Documents__r != undefined && this.lstJointBuyers[i].Documents__r != null && this.lstJointBuyers[i].Documents__r.length > 0) {
                    this.markUploadForDoc(this.lstJointBuyers[i].docList, this.lstJointBuyers[i].Documents__r);
                }

            }
        }


        this.disablePrimaryBuyerFields();

        console.log('Button clicked ', this.docListIndividual.length);


        this.showSpinner = false;

        // }
    }

    markUploadForDoc(allDoc, insertedList) {

        allDoc.forEach((doc) => {
            insertedList.forEach((rec) => {
                if (doc.docName == rec.Document_Type__c) {
                    doc.uploaded = true;
                    doc.document__c = rec['Id'];
                    doc.rec = rec;
                }
            });
        });
    }

    addToDeleteList(event) {
        console.log('check delete event ', JSON.stringify(event.detail));
        this.setDlt.add(event.detail.Id);
        console.log('added for deltion ', JSON.stringify(this.setDlt));
        this.setDlt.forEach((id) => {
            console.log('check Id action >> ', id);
        });
    }

    updateListReference(event) {
        console.log('check ref ', JSON.stringify(event.detail));
        console.log('Check refs includes ', JSON.stringify(event.detail.parent));
        console.log('cool >> >', Number(event.detail.parent));

        if (isNaN(Number(event.detail.parent))) {
            console.log('Inside If');
            if (event.detail.ref.includes('.')) {
                let refs = event.detail.ref.split('.');
                console.log('check refrence ', JSON.stringify(refs));
                let byr = refs[0];
                let docList = refs[1];
                let tempBYR = this[byr];
                console.log('Check cool >', JSON.stringify(this[byr]));
                let documents = tempBYR[docList];
                console.log('check documents ', documents);
                documents[event.detail.index] = event.detail.val;
                console.log('check after process ', JSON.stringify(this.primaryBuyer.docList));
                //this[byr][docList] = event.detail.val;
            } else {
                this[event.detail.ref][event.detail.index] = event.detail.val;
            }
        } else if (!isNaN(Number(event.detail.parent))) {
            console.log('Insode else if >>', Number(event.detail.parent));
            let indx = Number(event.detail.parent)
            let jb = this.lstJointBuyers[indx];
            let documents = jb.docList;
            documents[event.detail.index] = event.detail.val;

        }

        console.log('Process clean ended', event.detail.parent);
        console.log('check if num ', !Number.isNaN(event.detail.parent));


    }


}