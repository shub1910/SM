import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { reduceErrors } from 'c/ldsUtils';
import { updateRecord } from 'lightning/uiRecordApi';
import getRecordAndFieldMap from '@salesforce/apex/GoogleTranslate.getRecordAndFieldMap';

export default class TranslateRecord extends LightningElement {
    @api recordId;
    @api objectApiName;
    @track isLoading = false;

    GT;
    renderedCallback() {
        if (!this.GT) {
                this.GT = this.template.querySelector('c-google-translate');
           }
      }

      @api
      async invoke() {
         if (!this.recordId || !this.objectApiName) {
               this.showToast('Error', 'Record context is missing', 'error');
               return;
         }

         try {
               this.isLoading = true;

               const result = await getRecordAndFieldMap({
                  recordId: this.recordId,
                  objectApiName: this.objectApiName
               });

               var record = result.record;
               const fieldMap = result.fieldMap;

               if (!fieldMap || Object.keys(fieldMap).length === 0) {
                  this.showToast('Info', 'No active translation config found', 'info');
                  return;
               }

               record = await this.GT.translateObject(record, fieldMap, false,'ar');

               const fieldsToUpdate = { Id: this.recordId };
               Object.values(fieldMap).forEach(trgField => {
                  fieldsToUpdate[trgField] = record[trgField];
               });

               await updateRecord({ fields: fieldsToUpdate });

         } catch (error) {
               this.showToast( 'Error', 'Translation failed: ' + reduceErrors(error).join(', '), 'error');
         }finally {
              this.isLoading = false;
         }
      }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({ title, message, variant })
        );
    }
}