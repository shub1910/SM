import { LightningElement, track,api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getSORecordsForSelectedInventories from '@salesforce/apex/GeneratePdfAndSendEmailController.getSORecordsForSelectedInventories';
export default class ViewGeneratedSOComponent extends LightningElement {
    @track isLoading = false;
    @api soData = [];
    @api soIds = [];
    @track soInventoriesList = [];
    @track recordsNotFound = false;
    @track salesOffers = [];
    intervalId;
    connectedCallback(){
        console.log('ViewGeneratedSOComponent ==> connectedCallback ==> soData ==> ' , JSON.stringify(this.soData));
        /* if(this.soData.length > 0){
            this.soData.filter((so) =>{
                this.soInventoriesList.push(so.itemId);
            })
        } */
        if(this.soIds.length > 0){
            
            console.log('need to fetch documents for these inventories ==> ' , JSON.stringify(this.soInventoriesList));
            this.soRecordsForSelectedInventories();
        }else{
            this.recordsNotFound = true;
        }
    }
    soRecordsForSelectedInventories(){
        this.isLoading = false;
        
        
            this.intervalId = setInterval(() => {
                getSORecordsForSelectedInventories({
                    salesOffersIds : this.soIds
                }).then(result =>{
                    if(result != null){
                        var counter = 0;
                        this.recordsNotFound = false;
                        this.salesOffers = result;
                        this.salesOffers.filter((so)=>{
                            if(so.isDocUploaded){
                                ++counter;
                            }
                        })
                        console.log('result ==> ' , result);
                        if(counter > 0){
                            this.isLoading = false;
                        }
                        console.log('counter ==> ', counter , ' this.soIds.length ==> ' , this.soIds.length);
                        if(counter >= this.soIds.length){
                            clearInterval(this.intervalId);
                            console.log('clear interval called')
                        }
                    }else{
                        this.recordsNotFound = true;
                        this.isLoading = false;
                    }
                    
                }).catch(error =>{
                    console.log('ViewGeneratedSOComponent ==> connectedCallback ==> getSORecordsForSelectedInventories ==> error ==> ' , JSON.stringify(error));
                    this.isLoading = false;
                })
            }, 5000);
        
        
        
        
    }
    disconnectedCallback() {
        // Clear the interval when the component is destroyed
        console.log('inside disconnected callback');
        clearInterval(this.intervalId);
    }
    soPreviewHandler(event){
        console.log('so id ==> ' , event.currentTarget.dataset.id);
        console.log('preview url ==> ' , event.target.dataset.url);
        let downloadLink = '/sfc/servlet.shepherd/document/download'+event.currentTarget.dataset.url
        /* var htmlString = event.target.dataset.url;
        var hrefRegex = /href="([^"]*)"/;
        var hrefValue = hrefRegex.exec(htmlString)[1];
        var cleanedUrl = hrefValue.replace(/&amp;/g, '&'); */
        window.open(downloadLink);
    }
    refreshHandler(){
        this.soRecordsForSelectedInventories();
    }
    closeModal(){
        this.dispatchEvent(new CustomEvent('close' , {detail : {isClose : true}}));
    }
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title,message,variant,mode : 'dismissible'})
        );
    }
}