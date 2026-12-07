import { LightningElement, api, track} from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
export default class CreateInvoiceFromCase extends NavigationMixin(LightningElement) {

    @api recordId;
    @track loading = false;
    connectedCallback() {
        // this.loading = true;
        try{
            setTimeout(() => {
                if (this.recordId) {
                    this.navigateToTargetLWC();
                } else {
                    console.error('recordId is not available');
                    this.loading = false;
                }
            }, 200);
        } catch(error){
            this.loading = false;
        }
    }
    navigateToTargetLWC() {
        const salesBookingId = 'a0Cdx00001D7odBEAR'; // Replace with real ID

        this[NavigationMixin.GenerateUrl]({
            type: 'standard__component',
            attributes: {
                componentName: 'c__createInvoiceAndInvoiceItemsLwc'
            },
            state: {
                salesBookingId: 'a0Cdx00001D7odBEAR'
                // You can add other c__advanceId or c__receiptId here if needed
            }
        }).then(url => {
            window.location.href = url;
        });
    }
}