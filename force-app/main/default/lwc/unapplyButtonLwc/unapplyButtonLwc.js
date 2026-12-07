import { LightningElement,api,track } from 'lwc';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import REC_CUSTOMER_NAME from '@salesforce/schema/Receipt__c.Customer_Name__c';
import REC_CUSTOMER_UNIT from '@salesforce/schema/Receipt__c.Customer_Unit__c';
import REC_RECEIPT_TYPE from '@salesforce/schema/Receipt__c.Receipt_Type__c';
import REC_RECEIPT_DATE  from '@salesforce/schema/Receipt__c.Receipt_Date__c';
import REC_RECEIPT_AMOUNT  from '@salesforce/schema/Receipt__c.Receipt_Amount_Project_Currency__c';
import REC_APPLIED_AMOUNT  from '@salesforce/schema/Receipt__c.Applied_Amount_Number__c';
import REC_PROJECT_NAME  from '@salesforce/schema/Receipt__c.Project_Name__c';
import REC_NAME from '@salesforce/schema/Receipt__c.Name';
import REC_UNAPPLIED_AMOUNT from '@salesforce/schema/Receipt__c.Unapplied_Amount__c';

import ADV_CUSTOMER_UNIT from '@salesforce/schema/Advance__c.Customer_Unit__c';
import ADV_Allocated_Amount from '@salesforce/schema/Advance__c.Allocated_Amount_Number__c';
import ADV_Mode_of_Payment  from '@salesforce/schema/Advance__c.Mode_of_Payment__c';
import ADV_Unallocated_Amount  from '@salesforce/schema/Advance__c.Unallocated_Amount__c';
import ADV_Adv_Amount  from '@salesforce/schema/Advance__c.Advance_Amount_Project_Currency__c';
import ADV_Pay_By__c  from '@salesforce/schema/Advance__c.Pay_By__c';
import ADV_NAME from '@salesforce/schema/Advance__c.Name';
import ADV_CUSTOMER_NAME from '@salesforce/schema/Advance__c.Customer_Name__c';
import ADV_Project_Name from '@salesforce/schema/Advance__c.Project_Name__c';

import CM_Applied_Amount from '@salesforce/schema/Credit_Memo__c.Applied_Amount_Number__c';
import CM_Bank_Master from '@salesforce/schema/Credit_Memo__c.Bank_Master__c';
import CM_Unapplied_Amount  from '@salesforce/schema/Credit_Memo__c.Unapplied_Amount__c';
import CM_Customer_Unit  from '@salesforce/schema/Credit_Memo__c.Customer_Unit__c';
import CM_Credit_Amount  from '@salesforce/schema/Credit_Memo__c.Credit_Amount_Number__c';
import CM_Name  from '@salesforce/schema/Credit_Memo__c.Name';
import CM_Project_Name from '@salesforce/schema/Credit_Memo__c.Project_Name__c';
import CM_CUSTOMER_NAME from '@salesforce/schema/Advance__c.Customer_Name__c';

import getInvoiceItems from '@salesforce/apex/ApplyUnapplyButtonLwcController.getInvoiceItems';
import createTransactionRecord from '@salesforce/apex/ApplyUnapplyButtonLwcController.createTransactionRecord';
import createTransactionRecordDebitMemo from '@salesforce/apex/ApplyUnapplyButtonLwcController.createTransactionRecordDebitMemo';

export default class UnapplyButtonLwc extends NavigationMixin(LightningElement) {

    @api recordId;
    @track objectApiName;
    loading;
    openModal = false;

    @track invItemList;
    @track debitMemoList;

    @track fieldsReceipt = [REC_NAME,REC_PROJECT_NAME,REC_CUSTOMER_NAME,REC_CUSTOMER_UNIT,REC_RECEIPT_DATE,REC_RECEIPT_AMOUNT,REC_APPLIED_AMOUNT,REC_UNAPPLIED_AMOUNT,REC_RECEIPT_TYPE];
    @track fieldsAdvance = [ADV_NAME,ADV_CUSTOMER_NAME,ADV_Project_Name,ADV_CUSTOMER_UNIT,ADV_Pay_By__c,ADV_Mode_of_Payment,ADV_Adv_Amount,ADV_Allocated_Amount,ADV_Unallocated_Amount];
    @track fieldsCreditMemo = [CM_Name,CM_CUSTOMER_NAME,CM_Project_Name,CM_Customer_Unit,CM_Bank_Master,CM_Credit_Amount,CM_Applied_Amount,CM_Unapplied_Amount];

    @track filterValue = {'customerName':''};
    @track extraAmountToAdjust;
    //@track invLineTransList;
    get objectName(){
        if(this.objectApiName == 'Receipt__c'){
            return 'Receipt';
        }else if(this.objectApiName == 'Advance__c'){
            return 'Advance';
        }else if(this.objectApiName == 'Credit_Memo__c'){
            return 'Credit Memo';
        }
    }

    get fields(){
        if(this.objectApiName == 'Receipt__c')
            return this.fieldsReceipt;
       else if(this.objectApiName == 'Advance__c')
           return this.fieldsAdvance
        else if(this.objectApiName == 'Credit_Memo__c'){
            return this.fieldsCreditMemo;
        }
    }

    @api invoke() {
        var compDefinition = {
            componentDef: "c:unapplyButtonLwc",
            attributes: {
                recordId : this.recordId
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

    handleCancel(){
        this.navigateToRecord();
    }

    navigateToRecord(){
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId:this.recordId,
                actionName: 'view'
            }
        });
    }

    connectedCallback(){
        this.loading = true;
        this.getInvoiceItemData(true);
    }

    handleChange(event){
        if(!event.target.value){
            this.filterValue[event.target.name] = null
        }else{
            this.filterValue[event.target.name] = event.target.value;
        }
        console.log('check filter >> ', this.filterValue.customerName)
    }

    handleSearchBilling(){
        this.loading = true;
        this.getInvoiceItemData(false);
    }

    projCurrency;
    stepDecimal = "0.001"
    getInvoiceItemData(firstTimeLoading){
        console.log('testFilet ', this.filterValue);
        getInvoiceItems({'recordId':this.recordId,
                         'isFirstTimeLoading' : firstTimeLoading,
                         'isUnapplyCase' : true ,
                         'filterObj': this.filterValue
                        }).then(data=>{
                        console.log('check the data ', data);
                        this.invItemList = data.invoiceItemWrapper;
                        this.debitMemoList = data.debitMemoWrapper;
                        this.extraAmountToAdjust = data.extraAmountToAdjust;
                        this.projCurrency = data.projCurrency;
                        console.log('projCurrency ',this.projCurrency);
                       /* if(this.projCurrency.includes('OMR')){
                            this.stepDecimal = "0.001";
                        }else{*/
                            this.stepDecimal = "0.01";
                        //}
                        /*this.invLineTransList = data.InvLineTransMap;
                        console.log('InvMap: ',JSON.stringify(this.invLineTransList));*/
                        if(firstTimeLoading){
                            this.objectApiName = data.objectApiName;
                            this.filterValue.customerName = data.recptCustomerName;
                           // this.filterValue.billingNumber = data.invoiceRef;
                        }
                        console.log(this.extraAmountToAdjust);
                        this.loading = false;
                    }).catch(err =>{
                        this.loading = false;
                        console.log(err);
                    });

    }
    
    /*get stepDecimal(){
        if(this.projCurrency.includes('OMR')){
            return "0.001";
        }else{
            return "0.01";
        }
    }*/

    handleCheckboxChange(event){
        var indx = event.target.dataset.index;
        //this.invItemList[event.target.dataset.index].disableAmount = !event.target.checked;
        this.invItemList[event.target.dataset.index].isSelected = event.target.checked;
        /*if(!event.target.checked){
            this.invItemList[indx].adjustAmount = null
        }*/
    }
    handleCheckboxChangeDM(event){
        var indx = event.target.dataset.index;
        //this.invItemList[event.target.dataset.index].disableAmount = !event.target.checked;
        this.debitMemoList[event.target.dataset.index].isSelected = event.target.checked;
        /*if(!event.target.checked){
            this.invItemList[indx].adjustAmount = null
        }*/
    }
    dateChangeHandler(event){
        var name = event.target.name;
        if(name == 'dueDate'){
            this.invItemList[event.target.dataset.index].dueDate = event.target.value;
        }
        if(name == 'glDate'){
            this.invItemList[event.target.dataset.index].glDate = event.target.value;
        }
        console.log('this.invItemList ==> ' , JSON.stringify(this.invItemList));
    }
    handleAmountChange(event){
        var indx = event.target.dataset.index;
        var val = event.target.value;
        console.log('val',val);
        console.log('val',typeof(val));
        if(parseFloat(val) && (parseFloat(val) <= this.invItemList[indx].paidAmount) && parseFloat(val) > 0){
            this.invItemList[indx].adjustAmount = parseFloat(val);
            console.log('inside first if');
        }else if(parseFloat(val)){
            this.invItemList[indx].adjustAmount = null;
            var valueMax = this.invItemList[indx].paidAmount
            this.handleToastMessage('Error','You can enter maximum upto '+valueMax)
            console.log('inside else if');
        }else{
            this.invItemList[indx].adjustAmount = null;
            console.log('inside else ');
        }
        console.log('this.invItemList ==> ' , JSON.stringify(this.invItemList));
    }

    handleUnApply(){
        var someSelectionMade = false;
        this.invItemList.forEach(item =>{
            if(item.isSelected && item.adjustAmount){
                someSelectionMade = true;
            }
        })
        this.debitMemoList.forEach(item =>{
            if(item.isSelected && item.adjustAmount){
                someSelectionMade = true;
            }
        })

        if(someSelectionMade){
            this.openModal = true
        }else{
            this.handleToastMessage('Error','Please select atleast one record and enter amount before proceeding with application.')
        }
       
    }

    handleModalCancel(){
        this.openModal = false;
    }

    handleModalSubmit(){
        this.loading = true;
        var invItemChangeList = [];
        this.invItemList.forEach(item =>{
            if(item.isSelected && item.adjustAmount){
                //console.log('InvValue: ', this.invLineTransList[item.invItemId]);
                var temp = {invoiceItemId:item.invItemId,amountApplied:item.adjustAmount,dueDate:item.dueDate,glDate:item.glDate/*,transList:this.invLineTransList[item.invItemId]*/}
                invItemChangeList.push(temp);
            }
        })
        console.log('invItemChangeList', invItemChangeList);

        var debitMemoChangeList = [];

        this.debitMemoList.forEach(memo =>{
            if(memo.isSelected && memo.adjustAmount){
                var temp = {memoId:memo.debitMemoId, amountApplied:memo.adjustAmount,dueDate:memo.dueDate,glDate:memo.glDate}
                debitMemoChangeList.push(temp);
            }
        })
        console.log('debitMemoChangeList', debitMemoChangeList);
        /*createTransactionRecord({transactionRecordWrapper :invItemChangeList, recordId:this.recordId, isUnApplyCase:true}).then((result)=>{
            this.loading = false;
            notifyRecordUpdateAvailable([{recordId: this.recordId}]);
            this.navigateToRecord();
        });*/
        if(invItemChangeList.length > 0){
            setTimeout(()=>{
                createTransactionRecord({transactionRecordWrapper :invItemChangeList, recordId:this.recordId, isUnApplyCase:true})
                .then(data =>{
                    //this.loading = false;
                    if(data){
                    // debugger;
                        this.handleToastMessage('Error','Bank account does not match.')
                    }
                    console.log('After createTransactionRecord');
                    if(debitMemoChangeList.length > 0){
                        console.log('before createTransactionRecordDebitMemo');
                        createTransactionRecordDebitMemo({transactionRecordWrapper :debitMemoChangeList, recordId:this.recordId, isUnApplyCase:true})
                        .then(data =>{
                            this.handleToastMessage('Success','Amount Un-Applied on Selected Items')
                            this.loading = false;
                            notifyRecordUpdateAvailable([{recordId: this.recordId}]);
                            this.navigateToRecord();
                        }).catch(err =>{
                            console.log('Error1'+err)
                            this.loading = false;
                            this.handleToastMessage('Error', JSON.stringify(err))
                        })
                    }else{
                        this.loading = false;
                        notifyRecordUpdateAvailable([{recordId: this.recordId}]);
                        this.navigateToRecord();
                    }

                }).catch(err=>{
                    console.log('Error2'+err)
                    this.loading = false;
                    this.handleToastMessage('Error',JSON.stringify(err))
                    
                })
            
            },1000)
        } else if(debitMemoChangeList.length > 0){
            console.log(' else if before createTransactionRecordDebitMemo');
            createTransactionRecordDebitMemo({transactionRecordWrapper :debitMemoChangeList, recordId:this.recordId, isUnApplyCase:true})
            .then(data =>{
                this.handleToastMessage('Success','Amount Un-Applied on Selected Items')
                this.loading = false;
                notifyRecordUpdateAvailable([{recordId: this.recordId}]);
                this.navigateToRecord();
            }).catch(err =>{
                console.log('Error1'+err)
                this.loading = false;
                this.handleToastMessage('Error', JSON.stringify(err))
            })
        }else{
            this.loading = false;
            notifyRecordUpdateAvailable([{recordId: this.recordId}]);
            this.navigateToRecord();
        }
        
    }

    handleToastMessage(toastType, message){
        var variant;
        toastType == "Success" ? variant = "success" : (toastType == "Error" ? variant = "error": variant = "");
        const event = new ShowToastEvent({
            title: toastType,
            message: message,
            variant: variant,
            mode: "dismissable"
          });
        this.dispatchEvent(event);
    }


}