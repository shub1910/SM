import { LightningElement, api, track } from 'lwc';

export default class CustomNotification extends LightningElement 
{
    @track type;
    @track message;
    @track showToastBar = false;
    @api autoCloseTime = 80000;
    @track closeTime;

    @api
    showToast(type, message) {
        this.type = type;
        this.message = message;
        this.showToastBar = true;
        setTimeout(() => {
            this.closeModel();
        }, this.autoCloseTime);
    }

    @api
    showToast1(type, message,closeTime) {
        this.type = type;
        this.message = message;
        this.closeTime = closeTime;
        this.showToastBar = true;
        setTimeout(() => {
            this.closeModel();
        }, this.closeTime);
    }

    closeModel() {
        this.showToastBar = false;
        this.type = '';
        this.message = '';
	}

    get getIconName() {
        return 'utility:' + this.type;
    }

    get innerClass() {
        return 'slds-icon_container slds-icon-utility-' + this.type + ' slds-icon-utility-success slds-m-right_small slds-no-flex slds-align-top';
    }

    get outerClass() {
        return 'slds-notify slds-notify_toast slds-theme_' + this.type;
    }

}