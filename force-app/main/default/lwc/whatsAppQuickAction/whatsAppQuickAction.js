import { LightningElement, api } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import checkUserPermission from '@salesforce/apex/CTI_WhatsAppQuickActionController.checkUserPermission';
import getPhoneNumbers from '@salesforce/apex/CTI_WhatsAppQuickActionController.getPhoneNumbers';
import getActiveTemplates from '@salesforce/apex/CTI_WhatsAppQuickActionController.getActiveTemplates';
import getMessagePreview from '@salesforce/apex/CTI_WhatsAppQuickActionController.getMessagePreview';
import sendWhatsAppMessage from '@salesforce/apex/CTI_WhatsAppQuickActionController.sendWhatsAppMessage';

export default class WhatsAppQuickAction extends LightningElement {
    @api recordId;

    hasPermission = false;
    permissionChecked = false;
    isLoading = true;

    // Phone Number properties
    phoneNumberOptions = [];
    selectedPhoneNumber = '';
    selectedNumberLabel = '';
    phoneNumbersLoaded = false;

    // Template properties
    templateOptions = [];
    selectedTemplate = '';
    selectedTemplateLabel = '';
    templatesLoaded = false;

    // Preview properties
    showPreview = false;
    isLoadingPreview = false;
    previewMessage = '';

    // Status properties
    isSending = false;
    isSuccess = false;
    isError = false;
    errorMessage = '';

    get showNoPermission() {
        return this.permissionChecked && !this.hasPermission && !this.isLoading;
    }

    get showErrorState() {
        return this.hasPermission && this.isError && !this.isLoading && !this.isLoadingPreview;
    }

    get showNoNumbersMessage() {
        return this.hasPermission && 
               !this.isLoading && 
               this.phoneNumbersLoaded && 
               this.phoneNumberOptions.length === 0;
    }

    get showNoTemplatesMessage() {
        return this.hasPermission && 
               !this.isLoading && 
               this.templatesLoaded && 
               this.templateOptions.length === 0;
    }

    get templateDisabled() {
        return !this.selectedPhoneNumber;
    }

    get canShowPreview() {
        return this.selectedPhoneNumber && this.selectedTemplate;
    }

    connectedCallback() {
        console.log('=== WhatsAppQuickAction connectedCallback ===');
        console.log('recordId:', this.recordId);
        this.checkPermission();
    }

    checkPermission() {
        console.log('Checking permission...');
        this.isLoading = true;
        this.isError = false;
        
        checkUserPermission()
            .then(result => {
                console.log('Permission check result:', result);
                this.hasPermission = result === true;
                this.permissionChecked = true;
                
                if (this.hasPermission) {
                    console.log('User has permission, loading phone numbers and templates...');
                    Promise.all([
                        this.loadPhoneNumbers(),
                        this.loadTemplates()
                    ]).then(() => {
                        this.isLoading = false;
                        
                        // If both phone number and template are selected (template auto-selected), load preview
                        if (this.canShowPreview) {
                            this.loadPreview();
                        }
                    }).catch(error => {
                        console.error('Error in Promise.all:', error);
                        this.isLoading = false;
                    });
                } else {
                    this.isLoading = false;
                }
            })
            .catch(error => {
                console.error('Permission check error:', error);
                this.hasPermission = false;
                this.permissionChecked = true;
                this.isLoading = false;
                this.errorMessage = 'Error checking permissions: ' + (error.body?.message || 'Unknown error');
                this.isError = true;
            });
    }

    loadPhoneNumbers() {
        console.log('Loading phone numbers for recordId:', this.recordId);
        
        return new Promise((resolve, reject) => {
            if (!this.recordId) {
                console.error('No recordId provided');
                this.errorMessage = 'No record ID found';
                this.isError = true;
                this.phoneNumbersLoaded = true;
                resolve();
                return;
            }
            
            getPhoneNumbers({ recordId: this.recordId })
                .then(result => {
                    console.log('Phone numbers loaded:', result);
                    
                    if (result && result.length > 0) {
                        this.phoneNumberOptions = result.map(item => ({
                            label: item.displayLabel,
                            value: item.fullPhoneNumber
                        }));
                        console.log('Phone number options:', JSON.stringify(this.phoneNumberOptions));
                    } else {
                        console.log('No phone numbers found');
                        this.phoneNumberOptions = [];
                    }

                    this.phoneNumbersLoaded = true;
                    resolve();
                })
                .catch(error => {
                    console.error('Error loading phone numbers:', error);
                    this.errorMessage = error.body?.message || 'Error loading phone numbers';
                    this.isError = true;
                    this.phoneNumbersLoaded = true;
                    this.phoneNumberOptions = [];
                    resolve();
                });
        });
    }

    loadTemplates() {
        console.log('Loading active templates for recordId:', this.recordId);
        
        return new Promise((resolve, reject) => {
            if (!this.recordId) {
                console.error('No recordId provided for templates');
                this.errorMessage = 'No record ID found';
                this.isError = true;
                this.templatesLoaded = true;
                resolve();
                return;
            }
            
            getActiveTemplates({ recordId: this.recordId })
                .then(result => {
                    console.log('Templates loaded:', result);
                    
                    if (result && result.length > 0) {
                        this.templateOptions = result.map(item => ({
                            label: item.label,
                            value: item.value
                        }));
                        console.log('Template options:', JSON.stringify(this.templateOptions));
                        
                        // Auto-select if only one template is available
                        if (result.length === 1) {
                            this.selectedTemplate = result[0].value;
                            this.selectedTemplateLabel = result[0].label;
                            console.log('Auto-selected template:', this.selectedTemplate);
                        }
                    } else {
                        console.log('No active templates found');
                        this.templateOptions = [];
                    }

                    this.templatesLoaded = true;
                    resolve();
                })
                .catch(error => {
                    console.error('Error loading templates:', error);
                    this.errorMessage = error.body?.message || 'Error loading templates';
                    this.isError = true;
                    this.templatesLoaded = true;
                    this.templateOptions = [];
                    resolve();
                });
        });
    }

    handlePhoneNumberChange(event) {
        this.selectedPhoneNumber = event.detail.value;
        console.log('Selected phone number:', this.selectedPhoneNumber);
        
        const selectedOption = this.phoneNumberOptions.find(
            option => option.value === this.selectedPhoneNumber
        );
        
        if (selectedOption) {
            this.selectedNumberLabel = selectedOption.label;
            console.log('Selected number label:', this.selectedNumberLabel);
        }

        // Hide preview if both selections are not made
        this.showPreview = false;
        
        // Load preview if both are selected
        if (this.canShowPreview) {
            this.loadPreview();
        }
    }

    handleTemplateChange(event) {
        this.selectedTemplate = event.detail.value;
        console.log('Selected template:', this.selectedTemplate);
        
        const selectedOption = this.templateOptions.find(
            option => option.value === this.selectedTemplate
        );
        
        if (selectedOption) {
            this.selectedTemplateLabel = selectedOption.label;
            console.log('Selected template label:', this.selectedTemplateLabel);
        }

        // Hide preview if both selections are not made
        this.showPreview = false;
        
        // Load preview if both are selected
        if (this.canShowPreview) {
            this.loadPreview();
        }
    }

    loadPreview() {
        console.log('Loading preview for number:', this.selectedPhoneNumber, 'and template:', this.selectedTemplate);
        
        this.isLoadingPreview = true;
        this.showPreview = false;
        this.isError = false;
        
        getMessagePreview({
            recordId: this.recordId,
            phoneNumber: this.selectedPhoneNumber,
            templateName: this.selectedTemplate
        })
        .then(result => {
            console.log('Preview result:', result);
            this.isLoadingPreview = false;
            
            if (result && result.success) {
                this.previewMessage = result.previewMessage;
                this.showPreview = true;
            } else {
                this.isError = true;
                this.errorMessage = result?.message || 'Error generating preview';
            }
        })
        .catch(error => {
            console.error('Preview error:', error);
            this.isLoadingPreview = false;
            this.isError = true;
            this.errorMessage = error.body?.message || 'Error generating preview';
        });
    }
    
    handleSendMessage(event) {
        if (event) {
            event.preventDefault();
            event.stopPropagation();
        }
        
        console.log('handleSendMessage called');

        this.isSending = true;
        this.isError = false;
        this.isSuccess = false;

        sendWhatsAppMessage({
            recordId: this.recordId,
            phoneNumber: this.selectedPhoneNumber,
            templateName: this.selectedTemplate
        })
        .then(result => {
            console.log('Send message result:', result);
            this.isSending = false;
            
            if (result && result.success === true) {
                console.log('Success! Message sent');
                this.isSuccess = true;
                this.showPreview = false;
                setTimeout(() => {
                    this.dispatchEvent(new CloseActionScreenEvent());
                }, 1000);
            } else {
                console.log('Failed! Result:', result);
                this.isError = true;
                this.errorMessage = result?.message || 'Unknown error occurred';
            }
        })
        .catch(error => {
            console.error('Send message error:', error);
            this.isSending = false;
            this.isError = true;
            this.errorMessage = error.body?.message || error.message || 'Error sending message';
        });
    }
}