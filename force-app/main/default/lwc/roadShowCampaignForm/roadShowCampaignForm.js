Author: "Muhammed Shafeen"
Version: "1.0"
Date: "2026-02-13"
Description: "Roadshow Campaign Form (JSON) & fields, validation and file uploads"
Modification: 
   Version: "1.1";   Date: "13 to 2026-02-17";   Description: "Initial Component Devlopment & Enhancement"

import { LightningElement, track } from 'lwc';
import { reduceErrors } from 'c/ldsUtils';
import getCampaignFormJson from '@salesforce/apex/CampaignPageController.getCampaignFormJson';
import createRoadShowCampaign from '@salesforce/apex/CampaignPageController.createRoadShowCampaign';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class RoadShowCampaignForm extends NavigationMixin(LightningElement) {
      @track isCreating = false;
      @track isLoading = true;
      @track campaignJson = [];

      connectedCallback() {
         this.loadCampaignJson();
      }

      loadCampaignJson() {
         getCampaignFormJson()
            .then(result => {
                  this.campaignJson = JSON.parse(result);
            })
            .catch(error => {
                  this.showToast('Error', reduceErrors(error).join(', '), 'error');
            })
            .finally(() => {
                  this.isLoading = false;
            });
      }

      handleSubmit() {
         const childCmp = this.template.querySelector('c-create-dyna-record');
         if (!childCmp) return;

         const isValid = childCmp.validate();
         if (!isValid) return;

         const recordData = childCmp.getRecord();
         const jsonPayload = JSON.stringify(this.preparePayload(recordData));

         this.isCreating = true;

         createRoadShowCampaign({ jsonPayload })
            .then(result => {
                  this.showToast('Success', 'Campaign created successfully.', 'success');
                  this.navigateToRecord(result, 'Campaign__c');
            })
            .catch(error => {
                  this.showToast('Error', reduceErrors(error).join(', '), 'error');
            })
            .finally(() => {
                  this.isCreating = false;
            });
      }

      preparePayload(recordData) {
         return {
            campaign: this.extractRecord(recordData),
            campaignFiles: recordData.files || [],
            marketingMaterials: this.prepareRelatedRecords(recordData.Marketing_material__r),
            agencyCampaigns: this.prepareRelatedRecords(recordData.Campaign_Agency__r)
         };
      }

      extractRecord(recordData) {
         const exclude = ['Marketing_material__r', 'Campaign_Agency__r', 'files'];
         const campaign = {};
         for (let key in recordData) {
            if (!exclude.includes(key)) {
                  campaign[key] = recordData[key] === '' ? null : recordData[key];
            }
         }
         return campaign;
      }

      prepareRelatedRecords(records) {
         if (!records) return [];
         return records
            .filter(record => {
                  const { files, ...fields } = record;
                  Object.keys(fields).forEach(f => {
                     if (fields[f] === '') fields[f] = null;
                  });
                  return Object.values(fields).some(value => value !== null && value !== undefined);
            })
            .map(record => {
                  const { files, ...rest } = record;
                  Object.keys(rest).forEach(f => {
                     if (rest[f] === '') rest[f] = null;
                  });
                  return { record: rest, files: files || [] };
            });
      }

      showToast(title, message, variant) {
         this.dispatchEvent(new ShowToastEvent({ title, message, variant, mode: 'dismissable' }));
      }

      navigateToRecord(recordId, objectApiName, actionName = 'view') {
         this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId, objectApiName, actionName }
         });
      }
}