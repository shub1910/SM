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
//import CM_Credit_Amount  from '@salesforce/schema/Credit_Memo__c.Credit_Amount_Number__c';
import CM_Credit_Memo_Amount_Project_Currency from '@salesforce/schema/Credit_Memo__c.Credit_Memo_Amount_Project_Currency__c';
import CM_Name  from '@salesforce/schema/Credit_Memo__c.Name';
import CM_Project_Name from '@salesforce/schema/Credit_Memo__c.Project_Name__c';
import CM_CUSTOMER_NAME from '@salesforce/schema/Advance__c.Customer_Name__c';

import getInvoiceItems from '@salesforce/apex/ApplyUnapplyButtonLwcController.getInvoiceItems';
import createTransactionRecord from '@salesforce/apex/ApplyUnapplyButtonLwcController.createTransactionRecord';
import createTransactionRecordDebitMemo from '@salesforce/apex/ApplyUnapplyButtonLwcController.createTransactionRecordDebitMemo';

export default class ApplyButtonLwc extends NavigationMixin(LightningElement) {

    @api recordId;
    @track objectApiName;
    loading;
    openModal = false;
    receiptModeList = [{label: '--None--', value: ''},
        {label : 'Resale', value : 'Resale'},
        {label : 'Fund Transfer', value : 'Fund Transfer'}
    ];
    receiptModeValue = '';
    @track invItemList;
    @track debitMemoList;

    @track fieldsReceipt = [REC_NAME,REC_PROJECT_NAME,REC_CUSTOMER_NAME,REC_CUSTOMER_UNIT,REC_RECEIPT_DATE,REC_RECEIPT_AMOUNT,REC_APPLIED_AMOUNT,REC_UNAPPLIED_AMOUNT,REC_RECEIPT_TYPE];
    @track fieldsAdvance = [ADV_NAME,ADV_CUSTOMER_NAME,ADV_Project_Name,ADV_CUSTOMER_UNIT,ADV_Pay_By__c,ADV_Mode_of_Payment,ADV_Adv_Amount,ADV_Allocated_Amount,ADV_Unallocated_Amount];
    @track fieldsCreditMemo = [CM_Name,CM_CUSTOMER_NAME,CM_Project_Name,CM_Customer_Unit,CM_Bank_Master,CM_Credit_Memo_Amount_Project_Currency,CM_Applied_Amount,CM_Unapplied_Amount];/*CM_Credit_Amount*/

    @track filterValue = {'customerName':''};
    @track extraAmountToAdjust;
    projCurrency;
    receiptMode = false;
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

    get isRec(){
        if(this.objectApiName == 'Receipt__c'){
            return true;
        }else{
            return false;
        }
    }



    @api invoke() {
        var compDefinition = {
            componentDef: "c:applyButtonLwc",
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
    navigateToRecordIdPropoved(recId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recId,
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

    handleReceiptModeChange(event){
        console.log('rcpt Mode',event.target.value);
        if(event.target.value != undefined && event.target.value != null){
            console.log('Inside recMode');
            this.receiptModeValue = event.target.value;
            this.getInvoiceItemData(false);
        }
    }
    stepDecimal = "0.001";
    getInvoiceItemData(firstTimeLoading){
        console.log('testFilet ', this.filterValue);
        getInvoiceItems({'recordId':this.recordId,
                         'isFirstTimeLoading' : firstTimeLoading,
                         'isUnapplyCase' : false ,
                         'filterObj': this.filterValue,
                         'recModeValue' : this.receiptModeValue
                        }).then(data=>{
                        console.log('check the data ', data);
                        this.invItemList = data.invoiceItemWrapper;
                        this.debitMemoList = data.debitMemoWrapper;
                        this.extraAmountToAdjust = data.extraAmountToAdjust;
                        this.projCurrency = data.projCurrency;
                       /* if(this.projCurrency.includes('OMR')){
                            this.stepDecimal = "0.001";
                        }else{*/
                            this.stepDecimal = "0.01";
                        //}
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
        if(this.projCurrency != '' && this.projCurrency != null && this.projCurrency != undefined && this.projCurrency.includes('OMR')){
            return "0.001";
        }else{
            return "0.01";
        }
    }*/

    handleCheckboxChange(event){
        var indx = event.target.dataset.index;
        this.invItemList[event.target.dataset.index].disableAmount = !event.target.checked;
        if(!event.target.checked){
            this.invItemList[indx].adjustAmount = null
        }else{
            if(this.invItemList[indx].remainingAmount <= this.extraAmountToAdjustRemaining){
                this.invItemList[indx].adjustAmount = this.invItemList[indx].remainingAmount;
            }else{
                this.invItemList[indx].adjustAmount = this.extraAmountToAdjustRemaining;
            }
        }
        
    }

    handleCheckboxChangeDM(event){
        var indx = event.target.dataset.index;
        this.debitMemoList[event.target.dataset.index].disableAmount = !event.target.checked;
        if(!event.target.checked){
            this.debitMemoList[indx].adjustAmount = null
        }else{
            if(this.debitMemoList[indx].remainingAmount <= this.extraAmountToAdjustRemaining){
                this.debitMemoList[indx].adjustAmount = this.debitMemoList[indx].remainingAmount;
            }else{
                this.debitMemoList[indx].adjustAmount = this.extraAmountToAdjustRemaining;
            }
        }
        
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
        this.invItemList[indx].adjustAmount = val;
        if(val && (0 <= this.extraAmountToAdjustRemaining && val <= this.invItemList[indx].remainingAmount) 
           && val > 0){
            this.invItemList[indx].adjustAmount = val;
        }else if(val){
            this.invItemList[indx].adjustAmount = null;
            var valueMax = Math.min(this.invItemList[indx].remainingAmount,this.extraAmountToAdjustRemaining);
            this.handleToastMessage('Error','You can enter maximum upto '+valueMax)
        }else{
            this.invItemList[indx].adjustAmount = null;
        }
    }

    handleAmountChangeDM(event){
        var indx = event.target.dataset.index;
        var val = event.target.value;
        this.debitMemoList[indx].adjustAmount = val;
        if(val && (0 <= this.extraAmountToAdjustRemaining && val <= this.debitMemoList[indx].remainingAmount) 
           && val > 0){
            this.debitMemoList[indx].adjustAmount = val;
        }else if(val){
            this.debitMemoList[indx].adjustAmount = null;
            var valueMax = Math.min(this.debitMemoList[indx].remainingAmount,this.extraAmountToAdjustRemaining);
            this.handleToastMessage('Error','You can enter maximum upto '+valueMax)
        }else{
            this.debitMemoList[indx].adjustAmount = null;
        }
    }

    get extraAmountToAdjustRemaining(){
        var totalAmountApplied = 0;
        //Invoice item
        this.invItemList.forEach(item =>{
            if(!item.disableAmount){
                if(item.adjustAmount){
                    totalAmountApplied += parseFloat(item.adjustAmount);
                }
            }
        })

        //Debit Memo
        this.debitMemoList.forEach(item =>{
            if(!item.disableAmount){
                if(item.adjustAmount){
                    totalAmountApplied += parseFloat(item.adjustAmount);
                }
            }
        })
       
        return parseFloat(this.extraAmountToAdjust) - parseFloat(totalAmountApplied);
    }

    handleApply(){
        var someSelectionMade = false;
        this.invItemList.forEach(item =>{
            if(!item.disableAmount && item.adjustAmount ){
                someSelectionMade = true;
            }
        })

        this.debitMemoList.forEach(memo =>{  
            if(!memo.disableAmount && memo.adjustAmount){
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
            if(!item.disableAmount && item.adjustAmount){
                var temp = {invoiceItemId:item.invItemId,amountApplied:item.adjustAmount,dueDate:item.dueDate,glDate:item.glDate}
                invItemChangeList.push(temp);
            }
        })
        console.log('invItemChangeList', invItemChangeList);

        var debitMemoChangeList = [];

        this.debitMemoList.forEach(memo =>{
            if(!memo.disableAmount && memo.adjustAmount){
                var temp = {memoId:memo.debitMemoId, amountApplied:memo.adjustAmount,dueDate:memo.dueDate,glDate:memo.glDate}
                debitMemoChangeList.push(temp);
            }
        })
        console.log('debitMemoChangeList', debitMemoChangeList);

        /*createTransactionRecord({transactionRecordWrapper :invItemChangeList, recordId:this.recordId, isUnApplyCase:false}).then((result)=>{
            this.loading = false;
            notifyRecordUpdateAvailable([{recordId: this.recordId}]);
            this.navigateToRecord();
        });*/

        /*setTimeout(()=>{
            createTransactionRecord({transactionRecordWrapper :invItemChangeList, recordId:this.recordId, isUnApplyCase:false})
            .then(data =>{
                //this.loading = false;
                if(data){
                   // debugger;
                    this.handleToastMessage('Error','Bank account does not match.')
                }
                console.log('After createTransactionRecord');
                if(debitMemoChangeList.length > 0){
                    console.log('before createTransactionRecordDebitMemo');
                    createTransactionRecordDebitMemo({transactionRecordWrapper :debitMemoChangeList, recordId:this.recordId, isUnApplyCase:false})
                    .then(data =>{
                        this.handleToastMessage('Success','Amount Applied on Selected Items')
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
           
        },1000)*/

        if(invItemChangeList.length > 0){
            setTimeout(()=>{
                createTransactionRecord({transactionRecordWrapper :invItemChangeList, recordId:this.recordId, isUnApplyCase:false})
                .then(data =>{
                    //this.loading = false;
                    if(data){
                    // debugger;
                        this.handleToastMessage('Error','Bank account does not match.')
                    }
                    console.log('After createTransactionRecord');
                    if(debitMemoChangeList.length > 0){
                        console.log('before createTransactionRecordDebitMemo');
                        createTransactionRecordDebitMemo({transactionRecordWrapper :debitMemoChangeList, recordId:this.recordId, isUnApplyCase:false})
                        .then(data =>{
                            this.handleToastMessage('Success','Amount Applied on Selected Items')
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
            createTransactionRecordDebitMemo({transactionRecordWrapper :debitMemoChangeList, recordId:this.recordId, isUnApplyCase:false})
            .then(data =>{
                this.handleToastMessage('Success','Amount Applied on Selected Items')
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
// handleAmountChange(event){
    //     var indx = event.target.dataset.index;
    //     //var val = event.target.value;
    //     var val = parseFloat(event.target.value)
    //     if (isNaN(val) || val <= 0) {
    //         this.invItemList[indx].adjustAmount = null;
    //         this.handleToastMessage('Error', 'Please enter a valid positive number.');
    //         return;
    //     }
    
    //     var remainingAmount = this.invItemList[indx].remainingAmount;
    //     var extraAmountToAdjustRemaining = this.extraAmountToAdjustRemaining;
    
    //     if (val <= remainingAmount && val <= extraAmountToAdjustRemaining) {
    //         this.invItemList[indx].adjustAmount = val;
    //     } else {
    //         this.invItemList[indx].adjustAmount = null;
    //         var valueMax = Math.min(remainingAmount, extraAmountToAdjustRemaining);
    //         this.handleToastMessage('Error', `You can enter a maximum of up to ${valueMax.toFixed(2)}`);
    //     }
    // }

    // get extraAmountToAdjustRemaining(){
    //     var totalAmountApplied = 0;
    //     //Invoice item
    //     this.invItemList.forEach(item =>{
    //         if(!item.disableAmount){
    //             if(item.adjustAmount && item.adjustAmount){
    //                 totalAmountApplied += parseFloat(item.adjustAmount);
    //             }
    //         }
    //     })
       
    //     return parseFloat(this.extraAmountToAdjust) - parseFloat(totalAmountApplied);
    // }

}