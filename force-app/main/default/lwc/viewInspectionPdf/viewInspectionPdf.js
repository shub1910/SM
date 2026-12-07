import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getFpIdFromSnag from '@salesforce/apex/ViewInspectionPdfController.getFpId';
import { CurrentPageReference } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class ViewInspectionPdf extends LightningElement {
    @api recordId;
    isLoading = true;

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference){
        if(currentPageReference){
           this.recordId = currentPageReference.state.recordId; 
        }
    }
    connectedCallback(){
        this.fetchFpId();
    }

    fetchFpId(){
        getFpIdFromSnag({caseId: this.recordId})
            .then((fpid) =>{
                if(fpid){
                    this.openPdf(fpid);
                }else{
                    this.showToast('Error', 'Unable to fetch Snag report as FPID does not exist.', 'error');
                    this.isLoading = false;
                    this.dispatchEvent(new CloseActionScreenEvent());
                }
            }).catch((error)=>{
                this.showToast('Error', 'Failed to retrieve FPID.', 'error');
                console.error(error);
                this.isLoading = false;
                this.dispatchEvent(new CloseActionScreenEvent());
            });
    }

    openPdf(fpid){
        const url = `https://samana.onsiteapp.co/parkview/api/OnsiteApi/GetPDFInspection?FPID=${fpid}&key=ATT8GgwOxvLwsriiW%2bYPatPXUoKLrts0`;
        window.open(url, '_blank');
        this.isLoading = false;
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showToast(title, message, variant){
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}