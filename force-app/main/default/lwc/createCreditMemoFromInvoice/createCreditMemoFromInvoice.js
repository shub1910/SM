import { LightningElement, track, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getInvoiceLineItemByInvoiceId from '@salesforce/apex/CreateCreditMemoFromInvoiceController.getInvoiceLineItemByInvoiceId';
import createCreditMemo from '@salesforce/apex/CreateCreditMemoFromInvoiceController.createCreditMemo';
import getTransactionTypes from '@salesforce/apex/CreateCreditMemoFromInvoiceController.getTransactionTypes';

export default class CreateCreditMemoFromInvoice extends NavigationMixin(LightningElement) {
    @api recordId;
    @track invLineItemList;
    @track projectId;
    @track transactionTypesData = [];
    @track transactionTypeOptions = [];
    @track columnDetails = [
        {'name':'Invoice Item Name'},
        {'name':'Invoice Name'},
        {'name':'Item Type'},
        {'name':'Invoice Due Date'},
        {'name':'Due Amount'},
        {'name':'VAT%'},
        {'name':'Due Amount (Incl. VAT)'},
        {'name':'Balance to Pay'},
        {'name':'Paid Amount'},
        {'name':'Adjusted Amount'},
        {'name':'Status'},
        {'name':'Adjust Amount'}
    ];
    loadTable = false;
    _recordId;
    showTable = false;
    isSavedisabled = true;
    showError = false;
    
    connectedCallback(){
        const param = 'invRecordId';
        this.recordId = this.getUrlParamValue(window.location.href, param);
        console.log(this.recordId);
        if(this.recordId != null && this.recordId != '' && this.recordId != undefined){
            this.getInvoiceLineItems(this.recordId);
        }
    }

    getUrlParamValue(url, key) {
        return new URL(url).searchParams.get(key);
    }

    stepDecimal;
    getInvoiceLineItems(recId){
        this.loadTable = true;
        getInvoiceLineItemByInvoiceId({InvoiceId: recId})
        .then((result) => {
            console.log(result);
            if(result.length > 0){
                this.loadTable = false;
                this.invLineItemList = result;
                if(this.invLineItemList[0].projCurrency.includes('OMR')) {
                    this.stepDecimal = "0.001";
                } else {
                    this.stepDecimal = "0.01";
                }
                if(this.invLineItemList[0].projectId != null && this.invLineItemList[0].projectId != '' && this.invLineItemList[0].projectId != undefined) {
                    this.projectId = this.invLineItemList[0].projectId;
                    this.fetchTransactionTypeRecs();
                }
                console.log('this.projectId >> ',this.projectId);
                this.showTable = true;
                this.isSavedisabled = true;
                this.showError = false;
            } else {
                this.loadTable = false;
                this.invLineItemList = null;
                this.showTable = false;
                this.showError = true;
                this.isSavedisabled = true;
            }

        }).catch((error) => {
            this.showTable = false;
            console.log(error);
        });
    }

    fetchTransactionTypeRecs() {
        this.transactionTypesData = [];
        getTransactionTypes({ projectId: this.projectId })
        .then(data => {
            this.transactionTypesData = data;
            this.transactionTypeOptions = data.map(type => {
                return { label: type.SF_Transaction_Type_Name__c, value: type.Id };
            });
            console.log('this.transactionTypesData >> ',this.transactionTypesData);
            console.log('this.transactionTypeOptions >> ',this.transactionTypeOptions);

        }).catch(error => {
            console.error('Error fetching transaction type details', error);
        });
    }

    handleAmountChange(event){
        console.log('due AMT:',this.invLineItemList[event.target.dataset.index].balanceToPay);
        console.log('index ',event.target.dataset.index);
        console.log('val ',event.target.value);
        
        var indx = event.target.dataset.index;
        var val = parseFloat(event.target.value);
        console.log('Float ',val);
        if(val && val <= this.invLineItemList[indx].balanceToPay && val > 0){
            this.invLineItemList[indx].adjustAmount = val;
            this.isSavedisabled = false;
        } else {
            this.invLineItemList[indx].adjustAmount = null;
            //this.isSavedisabled = true;
        }
        if(val && val > this.invLineItemList[indx].balanceToPay){
            this.handleToastMessage('Error','You can enter maximum upto '+this.invLineItemList[indx].balanceToPay);
            this.isSavedisabled = true;
        }
    }

    handleTransactionTypeChange(event) {
        console.log('selectedTransactionType:', this.invLineItemList[event.target.dataset.index].selectedTransactionType);
        console.log('index ',event.target.dataset.index);
        console.log('val ',event.target.value);
        
        var indx = event.target.dataset.index;
        if (this.invLineItemList[indx].selectedTransactionType) {
            this.invLineItemList[indx].selectedTransactionTypeId = event.target.value;
            if(this.invLineItemList[indx].adjustAmount != null){
                this.isSavedisabled = false;
            }
        }else {
            this.invLineItemList[indx].selectedTransactionTypeId = null;
            this.isSavedisabled = true;
        } 
        console.log('this.invLineItemList 2 >> ',this.invLineItemList);

    }

    handleSave(){
        let total = 0;
        let resInvoice = [];
        var selectionMade = false;
        if(this.invLineItemList){
            this.invLineItemList.forEach((item,index) => {
                if(item.adjustAmount != null && item.adjustAmount != 0){
                    selectionMade = true;
                    total = total + parseFloat(item.adjustAmount);
                    resInvoice.push({itemId:item.invoiceItemId , adjAmount : parseFloat(item.adjustAmount)});
                }
            })
        }else{
            selectionMade = false;
        }
        if(selectionMade){
            this.loadTable = true;
            createCreditMemo({InvoiceId: this.recordId, InvData: resInvoice, TotalAmt: total, invoiceLineItemWithTransactionType: JSON.stringify(this.invLineItemList)})
                .then((result) => {
                    console.log('createCreditMemo result',result);
                    if(result != 'Error'){
                        this.loadTable = false;
                        this.handleToastMessage('Success','Credit Memo Successfully Created.');
                        this.navigateToRecord(result);
                    }  
                })
                .catch((error) =>{
                    this.loadTable = false;
                    if(error.body != null && error.body.message != null && error.body.message != ''){
                        if(error.body.message.includes('GL Period is not Open')){
                            this.handleToastMessage('Error', 'GL Period is not Open for given GL Date.');
                        }else if(error.body.message.includes('GL Date does not lie')){
                            this.handleToastMessage('Error', 'GL Date does not lie between GL Period start-end Date.');
                        }else{
                            this.handleToastMessage('Error','Error Creating Credit Memo. '+JSON.stringify(error.body.message));
                        }
                        
                    }else{
                        this.handleToastMessage('Error','Error Creating Credit Memo. '+JSON.stringify(error));
                    }
                    
                    console.log('Error Creating Credit Memo. '+JSON.stringify(error));
                });
        }else{
            this.loadTable = false;
            this.handleToastMessage('Error','Please select the amount to adjust for each invoice line item.');
        }
    }



    handleCancel(){
        this.navigateToRecord(this.recordId);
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

    navigateToRecord(recId){
        this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: recId,
                    actionName: 'view'
                }
            });
    }
}