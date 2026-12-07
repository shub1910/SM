import { LightningElement,api,track,wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import MY_CUSTOM_OBJECT from '@salesforce/schema/Receipt__c';
import savereceipts from '@salesforce/apex/CreateEOIReceiptCtrl.SaveReceiptdetails';
import getdetails from '@salesforce/apex/CreateEOIReceiptCtrl.getEoiDetails';
import geteoidetails from '@salesforce/apex/CreateEOIReceiptCtrl.getEOItoreceiptDetails';
import getReceiptMethods from '@salesforce/apex/CreateEOIReceiptCtrl.getReceiptMethods';
import createReceipt from '@salesforce/apex/CreateEOIReceiptCtrl.createReceipt';
import customurl from "@salesforce/label/c.CreateEOIReceiptUrl";
//import getReceiptMethodsByOperatingUnit from '@salesforce/apex/CreateEOIReceiptCtrl.getReceiptMethodsByOperatingUnit';
import { RefreshEvent } from 'lightning/refresh';
import pickListValueDynamically from '@salesforce/apex/CreateEOIReceiptCtrl.pickListValueDynamically';


export default class createEOIReceipt extends NavigationMixin(LightningElement)
{
  @api recordId;
    @api generrecPId;
    EOId;
    EOIopValue;
    filtId;
    @api list_EoIds;
    receiptId;
    selctedmdpymnt;
    modeOfPayment;
    EOIAccountName;
    projCurrency = 'AED';
    recamnt =0;
    modpymt;
    objempdtls = MY_CUSTOM_OBJECT;
    @track idCheck = false;
    caseRecordPageRef;
    url;
    disblecshfld = true;
    disblebnkfld = true;
    disblechefld = true;
    reqcshfld;
    reqbnkfld;
    reqchefld;
    selmdpymnt;
    paymentlist = [];
    defaultModeOfPayment = 'Bank Transfer';
    decriptin;
    pymnt;
    bnktrsfrdt;
    bnktrns;
    authcode;
    cheqdt;
    cheq;
    paymntref;
    descrp;
    bnkmas;
    selpymnt;
    opdisable = false;
    oprequired = true;
    @track receiptMethodList=[];
    @track projectId;
    @track receiptMethodValue ;
    @track receiptMethodName ;
    @track isReceiptMethodDisabled = true;
    @api fieldString;
    @track newReceiptId;
    @track showError = false;
    NewReceiptAmount=0;

    ShowExchangeRateType = false;
    showExchangeRate=false;

    connectedCallback() 
    {
        console.log('this.list_EoIds '+this.list_EoIds);
        if(this.list_EoIds != null && this.list_EoIds != undefined) 
        {
            console.log('this.list_EoIds> '+this.list_EoIds);
            getdetails({ list_EoIds: this.list_EoIds})
            .then((result) => {
                console.log('result '+result);
                this.EOId = result;
                this.filtId = result;
                this.idCheck = true;
                this.disblecshfld = true;
                this.disblebnkfld = false;
                this.disblechefld = true;
                //this.decriptin = true;
                //this.pymnt = true;
                this.selctedmdpymnt = 'Bank Transfer';
            })
            .catch((error) => {
                console.log(' error'+JSON.stringify(error));
            });

            
            this.getReceiptdetails();
            this.getPicklistValues({ 'sobjectType': 'Receipt__c' }, 'Mode_of_Payment__c');            
        }
        
    }

    handleUploadFinished(event) 
    {
        this.dispatchEvent(new RefreshEvent());
    }


    
    // handleBUValueChange(event) {
    //     this.opValue = event.target.value;
    // }

     /*handleBUValueChange(event) {
        this.opValue = event.target.value;

        // Call Apex to get Receipt Methods
        if (this.opValue) {
            getReceiptMethodsByOperatingUnit({ operatingUnitId: this.opValue, 'paymentMode' : this.modeOfPayment  })
                .then((data) => {
                    this.receiptMethodList = data.map((method) => ({
                        label: method.Name,
                        value: method.Id,
                    }));
                    this.isReceiptMethodDisabled = false; // Enable combobox
                })
                .catch((error) => {
                    console.error('Error fetching Receipt Methods:', error);
                });
        } else {
            this.receiptMethodList = [];
            this.isReceiptMethodDisabled = true; // Disable combobox
        }
    }*/

    
    handleReceiptDateChange(event) {
        const selectedDate = new Date(event.target.value); // Get selected date
        const today = new Date(); // Get today's date

        today.setHours(0, 0, 0, 0);
        selectedDate.setHours(0, 0, 0, 0);

        if (selectedDate > today) {
            this.template.querySelector('c-custom-notification').showToast('error','The Receipt Date cannot be future date.');
             event.target.value = '';
        }
    }

    @track chequeType; 
    @track cheqdt;


    handleChequeTypeChange(event) {
        this.chequeType = event.target.value;
        console.log('Cheque Type:', this.chequeType);
    }

    handleChequeDateChange(event) {
        const chequeDate = new Date(event.target.value); 
        const today = new Date(); 
        today.setHours(0, 0, 0, 0);
        chequeDate.setHours(0, 0, 0, 0);

        if (this.chequeType === 'CDC') {
            
            if (chequeDate > today) {
                this.template.querySelector('c-custom-notification').showToast('error', 'For CDC, the Cheque Date cannot be a future date.');
                event.target.value = '';
            }
        } else if (this.chequeType === 'PDC') {
           
            if (chequeDate < today) {
                this.template.querySelector('c-custom-notification').showToast('error', 'For PDC, the Cheque Date cannot be a past date.');
                event.target.value = ''; 
            }
        }
    }

    getPicklistValues(objName, fieldName) 
    {
        pickListValueDynamically({ customObjInfo: objName, selectPicklistApi: fieldName })
            .then(result => {
                if (fieldName == 'Mode_of_Payment__c') {
                    this.paymentlist = result;
                }
            })
            .catch(err => {
                console.log('::;error in picklist' + JSON.stringify(err));
            });
    }

    handleonCurrencyChange(event){
        this.projCurrency = event.target.value;
        this.handleCurrChange(event);
    }
    handleCurrChange(event) {
        this.projCurrency = event.target.value;
        console.log('projCurrency', this.projCurrency);
        if (this.projCurrency != null && this.projCurrency != undefined && this.projCurrency != '') {
            this.showError = false;
        }
        if(this.projCurrency != 'AED'){
            this.ShowExchangeRateType =true;
        }else{
            this.ShowExchangeRateType=false;
        }
    }
    handleExchangeRateTypeChange(event){
        console.log('event.target.valuue :::: ' + event.target.value);
        if (event.target.value == 'Corporate'){
            this.showExchangeRate =false;
        }else{
            this.showExchangeRate =true;
        }
    }

    getReceiptdetails(event)
    {
        geteoidetails({ list_EoId : this.list_EoIds})
            .then((result) => {
                
                this.newReceiptAmount = result.Deposit_Amount__c;
                this.recamnt = result.Deposit_Amount__c;
                var pynmt = result.Mode_of_Payment__c;
                this.modeOfPayment = result.Mode_of_Payment__c;
                this.EOIAccountName = result.Account__r.Name;
                this.EOIopValue = result.Project__r.Operating_Unit__c;
               // this.modpymt = result.Mode_of_Payment__c;
                this.bnktrsfrdt = result.Bank_Transfer_Date__c;
                this.bnktrns =result.Bank_Trxn__c;
                this.authcode = result.Authorization_Code__c;
                this.cheqdt =result.Cheque_Date__c;
                this.cheq = result.Cheque__c;
                this.paymntref = result.Payment_Reference__c;
                this.descrp = result.Remarks__c;
                this.bnkmas = result.Bank_Master__c;
                this.projectId = result.Project__c;

                if(pynmt == 'Cash')
                {
                        this.disblecshfld = false;
                        this.disblebnkfld = true;
                        this.disblechefld = true;
                }
                else if(pynmt == 'Bank Transfer')
                {
                        this.disblecshfld = true;
                        this.disblebnkfld = false;
                        this.disblechefld = true;
                }
                else if(pynmt == 'Cheque')
                {
                        this.disblecshfld = true;
                        this.disblebnkfld = true;
                        this.disblechefld = false;
                }
                else if(pynmt == '')
                {
                    
                        this.disblecshfld = true;
                        this.disblebnkfld = true;
                        this.disblechefld = true;
                        
                }

                if(pynmt == 'Cash')
                {
                        this.reqcshfld = true;
                        this.reqbnkfld = false;
                        this.reqchefld = false;
                }
                else if(pynmt == 'Bank Transfer')
                {
                    
                        this.reqcshfld = false;
                        this.reqbnkfld = true;
                        this.reqchefld = false;
                }
                else if(pynmt == 'Cheque')
                {
                    
                        this.reqcshfld = false;
                        this.reqbnkfld = false;
                        this.reqchefld = true;
                }
                else if(pynmt == '')
                {
                        this.reqcshfld = false;
                        this.reqbnkfld = false;
                        this.reqchefld = false;
                        
                }
                // console.log('Project --> ' , this.projectId);
                // if (this.projectId != null && this.projectId != '' && this.projectId != undefined)
                // {
                //     console.log('Inside Project');
                //     this.opdisable = true;
                //     this.oprequired = false;
                // }
                // else {
                //     this.opdisable = false;
                //     this.oprequired = true;
                // }
               

                this.getReceiptMethodsForEOI();
                    
            })
            .catch((error) => {
                console.log(' error'+JSON.stringify(error));
            });

    }

    getReceiptMethodsForEOI(){
        console.log('inside getReceiptMethodsForEOI mereceiptMethodValue >> ',this.receiptMethodValue);
        console.log('inside getReceiptMethodsForEOI receiptMethodName >> ',this.receiptMethodName);
        console.log('getReceiptMethod this.projectId>> ',this.projectId);
        console.log('getReceiptMethod this.modeOfPayment>> ', this.modeOfPayment);
        console.log('getReceiptMethod this.EOIopValue>> ', this.EOIopValue);
        this.receiptMethodList = [];
        if(this.modeOfPayment !='' && this.modeOfPayment != null ){
            this.isReceiptMethodDisabled = false;
        }
        this.receiptMethodValue = '';
        this.receiptMethodName = '';
        //this.isReceiptMethodDisabled = true;
        getReceiptMethods({ 'projectId' : this.projectId , 'paymentMode' : this.modeOfPayment })
            .then((result)=>{
                console.log('check result', result);
                if(result.responseMsg == 'success'){
                    //this.isReceiptMethodDisabled = false;
                    console.log('result :::::'+ JSON.stringify(result));
                    if(result.receiptMethods.length == 1){
                        this.receiptMethodList.push({
                            label : result.receiptMethods[0].Name ,
                            value : result.receiptMethods[0].Receipt_Method_ID__c
                        });
                        this.receiptMethodValue =  result.receiptMethods[0].Receipt_Method_ID__c;
                        this.receiptMethodName = result.receiptMethods[0].Name;
                    } else{
                        this.receiptMethodList = [{label : '--None--', value : ''}];
                        result.receiptMethods.forEach((method)=>{
                            this.receiptMethodList.push({
                                label : method.Name,
                                value : method.Receipt_Method_ID__c
                            });
                        })
                    }
                    console.log('Receipt ', this.receiptMethodName)
                    if (this.receiptMethodName != null && this.receiptMethodName != undefined){
                        console.log('Inside Receipt');
                        this.opdisable = true;
                        this.oprequired = false;
                    }

                    this.receiptMethodList = JSON.parse(JSON.stringify(this.receiptMethodList));
                    console.log('End getReceiptMethodsForEOI mereceiptMethodValue >> ',this.receiptMethodValue);
                    console.log('End getReceiptMethodsForEOI receiptMethodName >> ',this.receiptMethodName);

                } else{
                    //this.isReceiptMethodDisabled = true;
                    console.log('error > ',result);
                }
            }
            ).catch((error)=>{
                console.log('error from ',error);
            });
    }

    handleReceiptMethodChange(event){
        this.receiptMethodValue = event.target.value;
        // this.receiptMethodName = event.target.label;
        const selectedOption = this.receiptMethodList.find(option => option.value === this.receiptMethodValue);

        console.log('receiptMethodName >> >>', this.receiptMethodName);
        console.log('receiptMethodValue >> >>', this.receiptMethodValue);
        console.log('selectedOption >> >>', selectedOption);
        console.log('receiptMethodList >> >>', this.receiptMethodList);

    }
/*
    handleRecamntChange(event){
        this.recamnt = event.target.value;
        console.log('recamnt >> >>', this.recamnt);
    }*/

    handlenewReceiptAmountChange(event){
        this.newReceiptAmount = event.target.value;
        console.log('newReceiptAmount >> >>', this.newReceiptAmount);
    }

    

    showToastAlert(title, type, msg){    
        const evt = new ShowToastEvent({
            title: title,
            message: msg,
            variant: type,
          });
          console.log('Before Dispatch ');
          this.dispatchEvent(evt);
          console.log('After Dispatch ');
          /*setTimeout(() => {
            //window.location.reload();
            this.navigateToRecordPage();
          }, 2000);*/
    }

    navigateToRecordPage() {
        console.log('::::: inside navigateToRecordPage ::::: ');
        console.log('::::: inside this.newReceiptId ::::: ', this.newReceiptId);
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.newReceiptId,
                actionName: 'view'
            }
        });
    }
    //                objectApiName: 'Receipt__c',

    handleSubmit(event) {
        console.log('::::: inside handleSubmit ::::: ');
        console.log('::this.receiptMethodValue:: ',this.receiptMethodValue);
        console.log('::this.receiptMethodName:: ',this.receiptMethodName);
        console.log('::this.showError:: ',this.showError);
        this.showError = false;
        event.preventDefault();
        if(this.receiptMethodValue == null || this.receiptMethodValue == '' || this.receiptMethodValue == undefined){
            console.log('handleSubmit receiptMethodValue blank ');
            //setTimeout(() => {
                //this.showToastAlert('Reciept Creation', 'error', 'Please Select Receipt Method');
                this.template.querySelector('c-custom-notification').showToast('error','Please Select Receipt Method');
           // }, 2000);
            
            this.showError = true;
            //return false;
        }
        console.log('::this.showError 2:: ',this.showError);
        if(this.showError == false){
            const fields = event.detail.fields;
            console.log('handleSubmit fields::::: ', event.detail.fields);

            fields['Unidentified__c'] = true;
            const today = new Date().toISOString().split('T')[0];
            fields['GL_Date__c'] = today;
            fields['Receipt_Category__c'] = 'EOI';
            
            if(this.EOId != '' && this.EOId != null && this.EOId != undefined){
                fields['EOI__c'] = this.EOId;
            }
            
            if(this.modeOfPayment != null && this.modeOfPayment != undefined){
                fields['Mode_of_Payment__c'] = this.modeOfPayment;
            }
            
            if(this.recamnt != null && this.recamnt != undefined){
                fields['Receipt_Amount_Number__c'] = this.recamnt;
               
            }
            if(this.receiptMethodName != null && this.receiptMethodName != undefined){
                fields['Receipt_Method_Name__c'] = this.receiptMethodName;
            }
                
            if(this.receiptMethodValue != null && this.receiptMethodValue != undefined){
                fields['Receipt_Method_ID__c'] = this.receiptMethodValue;
            }
            

            console.log('handleSubmit Final string ::::: ' + JSON.stringify(fields));
            this.fieldString = JSON.stringify(fields);

            createReceipt({ 'newReceiptString': this.fieldString, 'selectedReceiptMethodValue': this.receiptMethodValue, 'ReceiptAmount': this.newReceiptAmount })
                .then((result) => {
                    console.log('check result', result);
                    if (result.responseMsg == 'success') {
                        console.log('result :::::' + result);
                        this.newReceiptId = result.IdOrErrorMsg;
                        console.log('newReceiptId ::::: ' + this.newReceiptId);
                        /*this.showToastAlert('Reciept Creation', 'success', 'Receipt created Successfully.');
                        setTimeout(() => {
                            this.navigateToRecordPage();
                        }, 3000);   */

                        this.template.querySelector('c-custom-notification').showToast('success','Receipt Created successfully');
                        var receptd = this.newReceiptId;
                        var view = '/view';
                        window.location.replace(customurl+receptd+view);
                    } else {
                        console.log('error > ', result);
                        //this.showToastAlert('Reciept Creation', 'error', 'Receipt creation failed');
                        this.template.querySelector('c-custom-notification').showToast('error','Receipt creation failed.'+ result.IdOrErrorMsg);
                    }
                }
                ).catch((error) => {
                    console.log('error from ', error);
                    //this.showToastAlert('Reciept Creation', 'error', 'Receipt creation failed');
                    this.template.querySelector('c-custom-notification').showToast('error','Receipt creation failed'+result.IdOrErrorMsg);
                });
        }    

    }    

    onbnktrnsfr(event)
    {
      this.reqbnkfld = false;
      this.handlebankTranDateChange(event)
    }

    handlebankTranDateChange(event){
        this.reqbnkfld = false;
        const selectedDate = new Date(event.target.value); 
        this.bnktrsfrdt = selectedDate;
        var today = new Date();
        console.log('Today--> ', today);
        if (selectedDate > today) {
            this.template.querySelector('c-custom-notification').showToast('error','The bank transferdate cannot be future date.');
            // this.showToastAlert1('error', 'The bank transferdate cannot be future date.');
            event.target.value = '';
            bnktrsfrdt='';
        }
    }
    showToastAlert1(type, msg) {
        console.log('Toast Triggered:', type, msg);
        const evt = new ShowToastEvent({
            title: type === 'error' ? 'Error' : 'Success',
            message: msg,
            variant: type,
        });
        console.log('Dispatching event:', evt);
        this.dispatchEvent(evt);
    }
    
    @track showChequeFields = false;
    @track showBankTransferFields = false;
    @track showCreditDetails = false;

    handleonPayment(event)
    {
        this.reqcshfld = false;
        this.reqbnkfld = false;
        this.reqchefld = false;
        //var mdpt = event.detail.value;
        this.modeOfPayment = event.detail.value;
        this.isReceiptMethodDisabled = false;

        this.showChequeFields = false;
        this.showBankTransferFields = false;
        this.showCreditDetails = false;
        this.showEPortalDetails = false;

        console.log('modeOfPayment>>'+this.modeOfPayment);

       
         if(this.modeOfPayment == 'E-Portal'){
            this.showEPortalDetails=true;
         }
        else if(this.modeOfPayment == 'Cash'){
                this.disblecshfld = false;
                this.disblebnkfld = true;
                this.disblechefld = true;
                this.reqcshfld = true;
                this.reqbnkfld = false;
                this.reqchefld = false;
        }
        else if(this.modeOfPayment == 'Bank Transfer'){
                this.showBankTransferFields = true
                this.disblecshfld = true;
                this.disblebnkfld = false;
                this.disblechefld = true;
                this.reqcshfld = false;
                this.reqbnkfld = true;
                this.reqchefld = false;
        }
        else if(this.modeOfPayment == 'Cheque'){
                this.showChequeFields = true;
                this.disblecshfld = true;
                this.disblebnkfld = true;
                this.disblechefld = false;
                this.reqcshfld = false;
                this.reqbnkfld = false;
                this.reqchefld = true;
        }
        else if(this.modeOfPayment == 'Credit Card'){ 
                this.showBankTransferFields = true;
                this.showCreditDetails = true;
                this.disblecshfld = true;
                this.disblebnkfld = false;
                this.disblechefld = true;
                this.reqcshfld = false;
                this.reqbnkfld = true;
                this.reqchefld = false;
        }
        else if(this.modeOfPayment == 'Wire Transfer'){   
            this.disblecshfld = true;
            this.disblebnkfld = true;
            this.disblechefld = true;
            this.reqcshfld = false;
            this.reqbnkfld = false;
            this.reqchefld = false;
        }
        else if(this.modeOfPayment == ''){   
            this.disblecshfld = true;
            this.disblebnkfld = true;
            this.disblechefld = true;
            this.reqcshfld = false;
            this.reqbnkfld = false;
            this.reqchefld = false;
            this.isReceiptMethodDisabled = true;
        }
        this.getReceiptMethodsForEOI();
    }
    
    closepopup(event)
    {
        setTimeout(
            function() {
                window.history.back();
            },
            1000
        );
    }
    handleSuccess(event) 
    {   
        this.receiptId = event.detail.id;
        this.generrecPId = event.detail.id;
        console.log('Handling success...');

    
        /*if(this.modpymt != null && this.selctedmdpymnt == undefined)
        {
            this.selpymnt = this.modpymt;
        }
        else{
            this.selpymnt = this.selctedmdpymnt;
        }

        if(this.modpymt == null && this.selctedmdpymnt == undefined)
        {
            this.template.querySelector('c-custom-notification').showToast('error','Please choose Mode of Payment'); 
        }
        else{*/
        
        /*savereceipts({ ReceiptId : this.receiptId,EOIds : this.EOId, str_mdpymnt : this.modeOfPayment, depositAmount : this.recamnt, receiptMethodId : this.receiptMethodValue, receiptMethodName : this.receiptMethodName})
        .then((result) => {
            if (result == 'success') 
            {
                
                this.template.querySelector('c-custom-notification').showToast('success','Receipt Created successfully');
                var receptd = this.generrecPId;
                var view = '/view';
                window.location.replace(customurl+receptd+view);
            }
            else
            {
                this.template.querySelector('c-custom-notification').showToast('error',result);
            }
        })
        .catch((error) => {
           this.showToast('Error',error.body.message,'error')
        });

        const inputFields = this.template.querySelectorAll(
            'lightning-input-field'
        );
        if (inputFields) {
            inputFields.forEach(field => {
                field.reset();
            });
        }*/
        //}

    }

    showToast(title,message,variant) 
    {
        const evt = new ShowToastEvent({
            title,
            message,
            variant,
            mode: 'sticky'
        });
        this.dispatchEvent(evt);
    }


}