import { LightningElement, api, wire, track } from 'lwc';
import getReceiptData from '@salesforce/apex/CreateFTHomePageController.getCaseJSONData';
import { NavigationMixin } from 'lightning/navigation';

export default class CaseReceiptTable extends NavigationMixin(LightningElement) {
    @api recordId;
    receiptList = [];
    apInvoiceList = [];
    error;
    totalAmount = 0;
    title = 'Related Receipts (0)';
    @track columns = [];
    @track isFundTransfer = false;;
    @track isRefund = false;
    @track isMultiAllocation = false;
    @track isPOP = false;
    @track showReceiptTable = false;
    @track isFGRFundTransfer = false;
    @wire(getReceiptData, { caseId: '$recordId' })
    wiredReceipts({ error, data }) {
        if (data) {
            try {
                let total = 0;
                this.receiptList = data.map((item, index) => {
                    const isCreditMemo = item.CreditMemoId && !item.Id;
                    this.isFundTransfer = item.RecType === 'Fund_Transfer';
                    this.isRefund = item.RecType === 'Refund';
                    this.isMultiAllocation =  item.RecType === 'Receipt_Multi_Allocation';
                    this.isPOP = item.RecType === 'POP';
                    this.isFGRFundTransfer = item.RecType === 'FGR_Fund_Transfer';
                    this.showReceiptTable = this.isFundTransfer || this.isRefund;
                    const recordId = isCreditMemo ? item.CreditMemoId : item.Id;
                    const recordUrl = isCreditMemo
                        ? `/lightning/r/Credit_Memo__c/${recordId}/view`
                        : item.isAPInvoice ? `/lightning/r/AP_Invoice__c/${recordId}/view` : `/lightning/r/Receipt__c/${recordId}/view`;
                    const fgrpsrecordUrl = `/lightning/r/FGR_Payment_Schedule__c/${item.fgrPaymentScheduleId}/view`;
                    const amount = item.amountToTransfer
                    total += parseFloat(amount) || 0;
                    if(this.isMultiAllocation || this.isPOP) {
                        return {
                            key: recordId + '-' + index,
                            Id: recordId,
                            Name: item.Name,
                            recordUrl: recordUrl,
                            amount: amount || 0,
                            Applied_Amount_Number__c: item.AppliedAmount || 0,
                            Unapplied_Amount__c: item.UnappliedAmount || 0,
                            Sales_Booking__c :item.SalesBookingId,
                            Customer_Unit__c :item.CustomerUnitId,
                            amountToTransfer: item.amountToTransfer || 0,
                            SalesBookingName:item.SalesBookingName,
                            SalesBookingUrl:`/lightning/r/Sales_Booking__c/${item.SalesBookingId}/view`
                        };
                    }
                    else if(this.isFGRFundTransfer) {
                        return {
                            key: recordId + '-' + index,
                            Id: recordId,
                            Name: item.Name,
                            fgrpsName: item.fgrPSName,
                            recordUrl: recordUrl,
                            fgrpsrecordUrl: fgrpsrecordUrl,
                            Due_Amount__c: item.UnappliedAmount || 0,
                            Amount_Paid__c: item.ReceiptAmount || 0,
                            Balance_To_Pay__c: item.AppliedAmount || 0,
                            amountToTransfer: item.amountToTransfer || 0
                        };
                    } 
                    else {
                        return {
                            key: recordId + '-' + index,
                            Id: recordId,
                            Name: item.Name,
                            recordUrl: recordUrl,
                            amount: amount || 0,
                            Applied_Amount_Number__c: item.AppliedAmount || 0,
                            Unapplied_Amount__c: item.UnappliedAmount || 0,
                            amountToTransfer: item.amountToTransfer || 0
                        };

                    }

                });
                console.log('Receipt List:', this.receiptList);
                this.totalAmount = total;
                this.title = `Related Receipts (${this.receiptList.length})`;
                if(this.isFGRFundTransfer) {
                    this.title = `Related AP Invoices (${this.receiptList.length})`;
                }
                this.error = undefined;
            } catch (err) {
                console.error('Parsing error:', err);
                this.error = 'Error parsing data';
                this.receiptList = [];
            }
        } else if (error) {
            console.error('Wire error:', error);
            this.error = error;
            this.receiptList = [];
        }
    }
}