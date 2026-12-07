import { LightningElement, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getInitValues from '@salesforce/apex/CrmCreateSalesBookingFromDERController.getInitValues';
import submitHandler from '@salesforce/apex/CrmCreateSalesBookingFromDERController.submitHandler';

export default class CrmCreateSalesBookingFromDER extends NavigationMixin(LightningElement) {

    @track recordId;

    // Constants and options
    @track CONSTANTS = {
        TRUE: true,
        FALSE: false
    };
    @track isLoading = false;

    @track leadInfo = {};
    // {"Email":"test@test.com","Address_Line_1__c":"etst","UAE_Resident__c":false,"FirstName":"test","Interested_Project__c":"a03D5000007ZAkuIAG","Mobile_Country_Code__c":"United Arab Emirates: 971","MobilePhone":"22222222","Name":"test test","Country_of_Residence__c":"United Arab Emirates","City__c":"Abu Dhabi","LeadSource":"Self","Id":"00QOt00000H4jhVMAR","LastName":"test"}
    @track buyersList = [];
    @track showLeadScreen = false;
    @track salesbookingId;
    @track projectId;
    disableLeadcreation = true;

    async connectedCallback() {
        const urlParams = new URL(window.location.href).searchParams;
        this.recordId = urlParams.get('strRecordId');
        if (!this.recordId) {
            this.showToast('Error', 'Record Id is required', 'error');
            return;
        }

        let result = await getInitValues({
            recordId: this.recordId
        });

        if (result.success) {
            if(result.payload && (result.payload.length || result.payload.size ))this.showToast('Success', result.payload, 'success');
            this.showLeadScreen = true;
            this.salesbookingId = result.salesbookingId;
            this.projectId = result.projectId;
            this.leadInfo = result.leadInfo;
            if(result.redirectRecordId)
                this.navigateToRecordPage(result.redirectRecordId);
        }else if(result.error){
            this.showToast(
                'Error',
                result.payload,
                'error'
            );
        }
    }

    async tokenPaymentDetailsHandler(event){
        this.isLoading = true;
        this.leadInfo = event.detail.entireLeadInfo;
        this.buyersList = event.detail.listOfBuyers;
        let buyerIds = [];
        this.buyersList.forEach((itr)=>{
            buyerIds.push(itr.Id);
        });

        // [{"index":1,"firstName":"test","lastName":"test","Email":"test@test.com","buyerName":"test test","mobile":"22222222","primaryParty":true,"countryCode":"United Arab Emirates: 971","buyerType":"Individual","ownershipPercentage":100,"uaeResidence":false,"passportcheck":true,"passportNumber":"1234567890","passportExpiryDate":"2025-02-08","passportIssueDate":"2024-12-02","countryOfResidence":"United Arab Emirates","buyerNation":"Afghanistan","buyerChanel":"Self","Id":"a0ROt0000050xbVMAQ","isDisabled":true,"isDisplayDocs":true,"buyerDob":"1974-01-11","buyerAddressLine1":"etst","showDeleteButton":true,"setWholeObjectDisabled":true,"showCompanyRelatedMandate":false,"showCompanyRelatedFields":true,"buyerDocsList":"[{\"docName\":\"Screenshot at Aug 09 12-26-03.png\",\"documentType\":\"Emirates Id\",\"isRequired\":true,\"fileUploaded\":true,\"index\":1,\"contentDocumentId\":\"069Ot0000074E8PIAU\",\"contentVersionId\":\"068Ot000007AIpFIAW\",\"recordId\":\"a0ROt0000050xbVMAQ\"},{\"docName\":\"Passport\",\"documentType\":\"Passport\",\"isRequired\":false,\"fileUploaded\":false,\"index\":2,\"contentDocumentId\":\"\",\"contentVersionId\":\"\",\"recordId\":\"a0ROt0000050xbVMAQ\"},{\"docName\":\"Screenshot at Aug 09 12-26-03.png\",\"documentType\":\"Visa\",\"isRequired\":true,\"fileUploaded\":true,\"index\":3,\"contentDocumentId\":\"069Ot0000074EBdIAM\",\"contentVersionId\":\"068Ot000007AIsTIAW\",\"recordId\":\"a0ROt0000050xbVMAQ\"}]"}]
        console.log('this.buyersList: ',JSON.parse(JSON.stringify(this.buyersList)));
        if(!buyerIds || (!buyerIds.length && !buyerIds.size)){
            this.showToast(
                'Error',
                'Error while creating buyer',
                'error'
            );
            this.isLoading = false;
            return;
        }
        let result = await submitHandler({recordId: this.recordId, buyerIds: buyerIds});
        if (result.success) {
            this.showToast('Success', result.payload, 'success');
            if(result.redirectRecordId)
                this.navigateToRecordPage(result.redirectRecordId);
        }else if(result.error){
            this.showToast(
                'Error',
                result.payload,
                'error'
            );
        }
        this.isLoading = false;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant,
            mode: 'dismissable'
        }));
    }

    navigateToRecordPage(redirectRecordId) {
        const baseUrl = window.location.origin;
        redirectRecordId = redirectRecordId ? redirectRecordId : this.recordId;
        window.location.assign(`${baseUrl}/${redirectRecordId}`);
    }

}