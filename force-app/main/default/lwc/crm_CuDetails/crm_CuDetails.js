import { LightningElement, api, track } from 'lwc';
import generateSOA from '@salesforce/apex/SOAController.generateSOA';
import staticResourceURL from '@salesforce/resourceUrl/DG_CRF_Form_ENG';

export default class Crm_CuDetails extends LightningElement {
    @api canProceed;
    @api cuDetails ={'Project__r' : {}, 'Sales_Booking__r' :{}, 'Inventory__r' : {}, 'Building__r' :{}, 'Payment_Plan__c':{}};
    @api downloadFile;

    handleGenerateSOA() {
        console.log('SOA customer unit Id-->',this.cuDetails.Id);
        let downloadedFileName = this.cuDetails.Name +'_'+ 'SOA.pdf';
        generateSOA({
            customerUnitId: this.cuDetails.Id
        }).then(content => {
                console.log('Inside then SOA Content!');
                this.downloadSOA(content, downloadedFileName);
                console.log('Successfully downloaded SOA!');
            })
            .catch(error => {
                console.log('Inside Catch Block handleGenerateSOA ');
                console.error('Error:--> ', JSON.stringify(error));
            });
    }

    downloadSOA(content, fileName) {
        console.log('In crm_cu_details--> '+content);
        var binaryString = window.atob(content);
        var bytes = new Uint8Array(binaryString.length);
        for (var i = 0; i < binaryString.length; i++) {
            bytes[i] = binaryString.charCodeAt(i);
        }
        var blob = new Blob([bytes], {type: 'application/pdf'});
        var link = document.createElement('a');
        link.href = window.URL.createObjectURL(blob);
        link.download = fileName; //'SOA.pdf';
        link.click();
    }

    handleCRFFormClick(){
        // Create a link element
        const link = document.createElement('a');
        link.href = staticResourceURL;
        link.target = '_blank';
        link.download = 'CRF_Form.pdf'; // Set the desired file name
      // link.download = 'CRF_Form.docx'; // Set the desired file name
        // Append the link to the body (necessary for Firefox)
        document.body.appendChild(link);
 
        // Programmatically click the link to trigger the download
        link.click();
 
        // Remove the link from the document
        document.body.removeChild(link);
    }
}