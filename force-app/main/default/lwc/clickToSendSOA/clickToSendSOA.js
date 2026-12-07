// soaButton.js
import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import generateAndEmailPDF from '@salesforce/apex/SendSOAHandlerFromCallingList.generateAndEmailPDF';



export default class ClickToSendSOA extends LightningElement {
    @api recordId;
    isLoading = false;

    async handleClick() {
        this.isLoading = true;
        try {
            const result = await generateAndEmailPDF({ recordId: this.recordId });

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Email Status',
                    message: result,
                    variant: result.includes('successfully') ? 'success' : 'error'
                })
            );
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error.body?.message || 'Unknown error occurred',
                    variant: 'error'
                })
            );
        } finally {
            this.isLoading = false;
        }
    }



   
}