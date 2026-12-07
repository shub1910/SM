import { LightningElement, track, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import fetchSalesBookingDetails from '@salesforce/apex/UpdateMultiAllocationCtrl.fetchSalesBookingDetails';
import updateCase from '@salesforce/apex/UpdateMultiAllocationCtrl.updateCase';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';

export default class UpdateMultiAllocation extends LightningElement {
    @track salesBookings = [];
    @track receiptData = {};
    @api recordId;
    @track isLoading = false;
    originalData;

    @wire(fetchSalesBookingDetails, { recordId: '$recordId' })
    wiredData({ error, data }) {
      if (data) {
            const { salesBookings, receiptData } = JSON.parse(JSON.stringify(data));
            this.originalData = JSON.parse(JSON.stringify(data));
            this.salesBookings = salesBookings;
            this.receiptData = receiptData;
      } else if (error) {
         console.error('Error:', error);
      }
    }

    get identified() {
        return !!this.receiptData?.identified;
    }

    get displayFields() {
        return !!this.receiptData?.displayFields;
    }

    get chargesBornByCustomer() {
        return this.receiptData?.chargesBornByCustomer;
    }

    get chargesBornByCustomerBool() {
        return this.receiptData?.chargesBornByCustomer == 'Yes';
    }

    get totalAmt() {
        return this.receiptData?.totalAmt || 0;
    }

    get creditCardAmt() {
        return this.receiptData?.creditCardAmt || 0;
    }

    get unAppliedAmt() {
        return this.receiptData?.unAppliedAmt || 0;
    }

    get isReceiptCleared() {
        return !!this.receiptData?.cleared;
    }
 
    get grandTotal() {
        if (!this.salesBookings) return 0;
        return this.salesBookings.reduce((total, row) => {
            return total + (parseFloat(row.amountToTransfer) || 0);
        }, 0);
    }
 
    handleAmountChange(event) {
       const index = event.target.dataset.index;
        const value = event.target.value;
        
        this.salesBookings = this.salesBookings.map(row => {
            if (row.index == index) {
                return { ...row, amountToTransfer: parseFloat(value) || 0 };
            }
            return row;
        });
    }

    async handleSave() {
        /*const hasInvalidAmount = this.salesBookings.some(sb => sb.amountToTransfer <= 0);
        if (hasInvalidAmount) {
            this.showToast('Error', 'All rows must have an Amount > 0', 'error');
            return;
        }*/
        this.isLoading = true;
        const updatedJSON = [];
        let totalAmount = 0;
        let nonPrimarySum = 0;
    (this.salesBookings || []).forEach(item => {
        if (!item.isPrimary) {
            nonPrimarySum += parseFloat(item.amountToTransfer) || 0;
        }
    });
    if (nonPrimarySum <= 0) {
        this.showToast('Error', 'At least one non-primary unit must have an amount greater than 0.', 'error');
        this.isLoading = false;
        return;
    }

        
        (this.salesBookings || []).forEach((item) => {
            totalAmount += +item.amountToTransfer || 0;
            if (item.json) {
                const rowJSON = JSON.parse(item.json);
                rowJSON.amountToTransfer = item.amountToTransfer;
                updatedJSON.push(rowJSON);
            }
        });
        
        try {
            await updateCase({ recordId: this.recordId, updatedJSON: JSON.stringify(updatedJSON), totalAmount, uiLimit: this.unAppliedAmt });

            // Prepare data for Apex
            console.log('Final Data:', JSON.stringify(this.salesBookings));
            this.showToast('Success', 'Allocation Data Update', 'success');
            this.isLoading = false;
            await notifyRecordUpdateAvailable([{ recordId: this.recordId }]);
            //window.location.reload();
            this.dispatchEvent(new CloseActionScreenEvent());
        } catch (error) {
            let errorMessage = 'Some error occurred in updating allocation.';
            if (error.body.message) {
                errorMessage = error.body.message;
            }
            this.showToast('Error', errorMessage, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}