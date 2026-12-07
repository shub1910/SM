import { LightningElement , api} from 'lwc';

export default class AdditionalDetailsCOCD extends LightningElement {
    @api buyerDetails = {};

    data = {};

    handleChange(event){
        this.data[event.target.name] = event.target.value;
        this.dispatchEvent(new CustomEvent('casevaluechange', { detail: this.data }));
    }
    @api
    handleResetForm(isReset) {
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