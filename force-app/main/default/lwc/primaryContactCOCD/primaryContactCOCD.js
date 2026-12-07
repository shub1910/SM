import { LightningElement , api } from 'lwc';

export default class PrimaryContactCOCD extends LightningElement {
    @api buyerDetails;
    @api countryCodeList;
    @api countryList;
    data = {};

    handleChange(event){
        console.log('here');
        console.log('here'+event.target.value);
        this.data[event.target.name] = event.target.value;
        console.log(JSON.stringify(this.data));

        this.dispatchEvent(new CustomEvent('casevaluechange', { detail: this.data }));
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