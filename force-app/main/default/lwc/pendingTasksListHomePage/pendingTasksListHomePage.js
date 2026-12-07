import { LightningElement, track, api, wire } from 'lwc';
import getUserTasks from '@salesforce/apex/PendingTasksListTabController.getUserTasks';
import getProfileIdsByNames from '@salesforce/apex/PendingTasksListTabController.getProfileIdsByNames';

export default class PendingTasksListHomePage extends LightningElement {
    @track taskList = [];
    showContent = false;
    showSpinner;
    @api profilesVisibility;
    error;

    connectedCallback() {
        this.showSpinner = true;
        getUserTasks().then(result => {
            
            this.showSpinner = false;
            console.log("taskList ==>", result);
            this.taskList = result.tasks;
            
        }).catch(error => {
            this.showSpinner = false;
        })
    }

    @wire(getProfileIdsByNames, { profileConstant: '$profilesVisibility' })
    wiredResult({ data, error }) {
        if (data) {
            console.log('data: ', data);
            this.showContent = data;
            this.error = undefined;
        } else {
            this.error = error;
        }
    }
}