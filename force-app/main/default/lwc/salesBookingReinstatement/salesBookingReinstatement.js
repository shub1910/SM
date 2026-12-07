import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import getSalesBookingDetails from '@salesforce/apex/ReinstateSalesBookingController.getSalesBookingDetails';
import reinstateSalesBooking from '@salesforce/apex/ReinstateSalesBookingController.reinstateSalesBooking';
import getReasonPicklistValues from '@salesforce/apex/ReinstateSalesBookingController.getReasonPicklistValues';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';

export default class ReinstateSalesBooking extends LightningElement{
    @api recordId;
    @track showLoading = false; 
    @track bookingDetails;
    @track errorMessage;
    @track isValidForReinstatement = false;
    @track isProcessing = false;
    hasInitialized = false;
    @track selectedReason;
    @track selectedFiles = [];
    @track reasonOptions = [];
    @track isFileUploadInProgress = false;

    handleFileSelection(event) {
        event.stopPropagation();
        const files = Array.from(event.target.files);
        this.selectedFiles = files;
        console.log('Files selected:', files.map(f => f.name));
    }
    
    get acceptedFormats(){
        return ['.pdf', '.png', '.jpg', '.jpeg', '.doc', '.docx', '.xls', '.xlsx'];
    }
    
    get isButtonDisabled() {
        return !this.isValidForReinstatement || this.showLoading || this.isProcessing;
    }
    connectedCallback() {
        setTimeout(() => {
            if (this.recordId) {
                refreshApex(this.wiredBookingDetailsResult)
            } else {
                console.error('recordId is not available');
                this.showLoading = false;
            }
        }, 200);
    }

    renderedCallback() {
        if (this.hasInitialized) {
            return;
        }
        const fileInput = this.template.querySelector('[data-id="fileInput"]');
        if(fileInput){
            fileInput.addEventListener('click', (event) => {
                event.stopPropagation();

            });
        }
        console.log('Component rendered with recordId:', this.recordId);
         setTimeout(() => {
            if (this.recordId) {
                this.hasInitialized = true;
            } else {
                console.error('No record ID provided');
                this.errorMessage = 'No record ID provided.';
                this.showLoading = false;
            }
        }, 200);
    }

    @wire(getSalesBookingDetails, { salesBookingId: '$recordId' })
    wiredBookingDetails({ error, data }) {
        console.log('Wire service for booking details fired', { hasData: !!data, hasError: !!error });
        this.showLoading = false;
        if (data) {
            console.log('Booking details received:', JSON.stringify(data));
            this.bookingDetails = data;
            this.validateBookingStatus();
        } else if (error) {
            console.error('Error loading booking details:', JSON.stringify(error));
            this.errorMessage = error.body?.message || 'Unknown error occurred while loading booking details.';
            this.showToast('Error', this.errorMessage, 'error');
        }
    }
   

    @wire(getReasonPicklistValues)
    wiredReasonOptions({ error, data }) {
        console.log('Wire service for reason options fired', { hasData: !!data, hasError: !!error });
        if (data) {
            this.reasonOptions = data.map(item => {
                return { label: item, value: item };
            });
            console.log('Reason options loaded:', JSON.stringify(this.reasonOptions));
        } else if (error) {
            console.error('Error loading reason picklist values:', JSON.stringify(error));
            this.showToast('Error', 'Failed to load reinstatement reasons.', 'error');
        }
    }

    validateBookingStatus() {
        console.log('Validating booking status:', JSON.stringify(this.bookingDetails));
        if (this.bookingDetails) {
            const reinstatementAllowedStatuses = ['KYC Rejected', 'Token Payment Rejected','Auto Rejected','Auto Cancelled','Rejected'];
            const canReinstate = (this.bookingDetails.Deal_Status__c === 'Cancelled' && this.bookingDetails.Inventory__r && this.bookingDetails.Inventory__r.Inventory_Status__c === 'Cancelled Bin') || reinstatementAllowedStatuses.includes(this.bookingDetails.Deal_Status__c);
            
            if (canReinstate){
                this.isValidForReinstatement = true;
                this.errorMessage = null;
                console.log('Booking is valid for reinstatement');
            } else {
                this.errorMessage = 'Booking cannot be reinstated as Deal Status should be cancelled & Inventory Status should be cancelled Bin';
                this.isValidForReinstatement = false;
                console.log('Booking is not valid for reinstatement:', this.errorMessage);
            }
        } else {
            this.errorMessage = 'Unable to retrieve booking details.';
            this.isValidForReinstatement = false;
            console.log('No booking details available');
        }
    }

    handleReasonChange(event) {
        this.selectedReason = event.detail.value;
        console.log('Selected reason:', this.selectedReason);
    }

    // FIXED: Single method to handle reinstatement
    async handleReinstatement(event) {
        console.log('Reinstatement triggered by:', event.target.tagName, event.currentTarget.tagName);
        if (!this.isValidForReinstatement) {
            this.showToast('Error', this.errorMessage, 'error');
            return;
        }
        
        if(!this.selectedReason){
            this.showToast('Error', 'Please select reinstatement reason', 'error');
            return;
        } 

        this.isProcessing = true;
        this.showLoading = true;

        try {
            // Process files to base64
            let fileData = [];
            
            if (this.selectedFiles && this.selectedFiles.length > 0) {
                console.log('Processing files:', this.selectedFiles.length);
                
                for (let file of this.selectedFiles) {
                    try {
                        const maxFileSize = 5 * 1024 * 1024; //adding 5 mb file size limit
                        if(file.size > maxFileSize){
                            this.showToast('Error', `File ${file.name} is too large. Maximum size is 5MB.`, 'error');   
                            this.isProcessing = false;
                            this.showLoading = false;
                            return;
                        }
                        const base64 = await this.fileToBase64(file);
                        fileData.push({
                            filename: file.name,
                            base64Data: base64.split(',')[1], // Remove data:mime;base64, prefix
                            contentType: file.type
                        });
                        console.log('Processed file:', file.name);
                    } catch (fileError) {
                        console.error('Error processing file:', file.name, fileError);
                        this.showToast('Error', `Failed to process file: ${file.name}`, 'error');
                        return;
                    }
                }
            } else {
                console.log('No files selected for upload');
            }
           
            console.log('Calling reinstateSalesBooking with fileData:', fileData.length, 'files');
            
            // Call Apex method
            const result = await reinstateSalesBooking({
                salesBookingId: this.recordId,
                reinstatementReason: this.selectedReason,
                fileData: fileData,
                createInvoices : true
            });

            if (result === 'success') {
                this.showToast('Success', 'Sales Booking reinstated successfully!', 'success');
                this.closeAndRefresh();
            } else {
                this.showToast('Error', 'An error occurred during reinstatement.', 'error');
            }

        } catch(error) {
            console.error('Reinstatement error:', error);
            this.showToast('Error', error.body?.message || 'Unknown error occurred.', 'error');
        } finally {
            this.showLoading = false;
            this.isProcessing = false;
        }
    }

    fileToBase64(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.readAsDataURL(file);
            reader.onload = () => resolve(reader.result);
            reader.onerror = error => reject(error);
        });
    }

    closeAndRefresh() {
        // Close the action screen
        this.dispatchEvent(new CloseActionScreenEvent());
        
       setTimeout(() => {
            window.location.reload();
        }, 500);

    }
            

    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }
}