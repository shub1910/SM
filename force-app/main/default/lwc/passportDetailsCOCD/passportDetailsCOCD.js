import { LightningElement, api } from 'lwc';

export default class PassportDetailsCOCD extends LightningElement {
    @api buyerDetails = {};
    @api documentList = {};
    data = {};
    isPassportValueChanged = false;


    handlePassChange(event) {
        console.log('here');
        console.log('value' + event.target.value);
        console.log('event.target.name' + event.target.name);
        this.data[event.target.name] = event.target.value;
        console.log('this.data' + this.data);
        try {
            Object.entries(this.buyerDetails).forEach(([key, value]) => {
                console.log('key' + key);
                console.log('value' + value);

                if (this.data[event.target.name] == '') this.data[event.target.name] = null;

                if (this.buyerDetails[event.target.name] != this.data[event.target.name]) {
                    this.isPassportValueChanged = true;
                }
                else {
                    this.isPassportValueChanged = false;
                }
            });
            // this.dispatchEvent(new CustomEvent('valuechange', { detail: this.isPassportValueChanged }));
            this.dispatchEvent(new CustomEvent('casevaluechange', { detail: this.data }));
            if (event.target.name == 'Passport_Expiry_Date__c') {
                this.pastDateCheckHandler(event.target.value);
            }
            if (event.target.name == 'Passport_Issue_Date__c') {
                this.futureDateCheckHandler(event.target.value);
            }
        } catch (e) {
            console.log('e ==>', e)
        }
    }

    pastDateCheckHandler(passportDate) {
        if (passportDate != '' && passportDate != undefined && passportDate != null) {
            const tempDate = new Date(passportDate);
            const currentDate = new Date();
            const firstYear = tempDate.getFullYear();
            const firstMonth = tempDate.getMonth();
            const firstDay = tempDate.getDate();
            const secondYear = currentDate.getFullYear();
            const secondMonth = currentDate.getMonth();
            const secondDay = currentDate.getDate();
            console.log('tempDate ==> ', tempDate);
            if (firstYear < secondYear || (firstYear === secondYear && firstMonth < secondMonth) || (firstYear === secondYear && firstMonth === secondMonth && firstDay < secondDay)) {
                console.log('currentDate ==>', currentDate);
                console.log('less date detected');
                let elm = this.template.querySelector('.expDate');
                elm.setCustomValidity('Please select a date that is not in the past');
                elm.reportValidity();
                return false;
            } else {
                let elm = this.template.querySelector('.expDate');
                elm.setCustomValidity('');
                elm.reportValidity();
                return true;
            }
        }
    }

    futureDateCheckHandler(passportDate) {
        if (passportDate != '' && passportDate != undefined && passportDate != null) {
            const tempDate = new Date(passportDate);
            const currentDate = new Date();
            const firstYear = tempDate.getFullYear();
            const firstMonth = tempDate.getMonth();
            const firstDay = tempDate.getDate();
            const secondYear = currentDate.getFullYear();
            const secondMonth = currentDate.getMonth();
            const secondDay = currentDate.getDate();
            console.log('tempDate ==> ', tempDate);
            if (firstYear > secondYear || (firstYear === secondYear && firstMonth > secondMonth) || (firstYear === secondYear && firstMonth === secondMonth && firstDay >= secondDay)) {
                console.log('currentDate ==>', currentDate);
                console.log('future date detected');
                let elm = this.template.querySelector('.issueDate');
                elm.setCustomValidity('Please select a date in the past.');
                elm.reportValidity();
                return false;
            } else {
                let elm = this.template.querySelector('.issueDate');
                elm.setCustomValidity('');
                elm.reportValidity();
                return true;
            }
        }
    }

    @api
    validateDate(passportDetails) {
        var validIssueDate = true;
        var validExpiryDate = true;
        if (!!passportDetails.Passport_Issue_Date__c) {
            validIssueDate = this.futureDateCheckHandler(passportDetails.Passport_Issue_Date__c);
        }
        if (!!passportDetails.Passport_Expiry_Date__c) {
            validExpiryDate = this.pastDateCheckHandler(passportDetails.Passport_Expiry_Date__c);
        }
        return (validIssueDate && validExpiryDate) ? true : false;
    }
    @api
    async handleResetForm(isReset) {
        if (isReset) {
            this.template.querySelectorAll('.inputs').forEach(input => {
                input.value = '';
            });

            // // Reset comboboxes
            // this.template.querySelectorAll('lightning-combobox').forEach(combobox => {
            //     combobox.value = '';
            // });

            // console.log('Form has been reset.');
        }
    }
}