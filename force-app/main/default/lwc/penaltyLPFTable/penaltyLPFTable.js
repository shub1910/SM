import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

export default class penaltyLPFTable extends NavigationMixin(LightningElement) {
    @api isAllChecked = false;
    @api totalAmount = 0;

    @track _invoices = [];
    selectedInvoiceCount = 0;

    @api
    get invoices() {
        return this._invoices;
    }
    set invoices(value) {
        let selectedCount = 0; // add this
        // Deep copy to avoid mutating parent's array directly
        this._invoices = value ? value.map(inv => ({ ...inv })) : [];
         this._invoices.forEach(inv => {
            if (inv.isChecked) {
                 selectedCount++; // add this
            } else {
                this.isAllChecked = false;
            }
        });
        this.selectedInvoiceCount = selectedCount; // add this
    }

    handleMasterCheckbox(event) {
        const val = event.target.checked;
        this._invoices = this._invoices.map(inv => ({ ...inv, isChecked: val }));
        this._fireSelectionChange();
    }

    handleInvoiceCheckbox(event) {
        const invId = event.target.name;
        const isChecked = event.target.checked;
        this._invoices = this._invoices.map(inv =>
            inv.Id === invId ? { ...inv, isChecked } : { ...inv }
        );
        this._fireSelectionChange();
    }

    _fireSelectionChange() {
        let totalAmount = 0;
        let isAllChecked = true;
        let selectedCount = 0; // add this

        this._invoices.forEach(inv => {
            if (inv.isChecked) {
                totalAmount += inv.penaltyAmount ? inv.penaltyAmount : 0;
                 selectedCount++; // add this
            } else {
                isAllChecked = false;
            }
        });
        this.selectedInvoiceCount = selectedCount; // add this
        this.dispatchEvent(new CustomEvent('selectionchange', {
            detail: {
                invoices: this._invoices,
                totalAmount,
                isAllChecked
            }
        }));
    }

    redirectToInvoiceHandler(event) {
        this[NavigationMixin.GenerateUrl]({
            type: 'standard__recordPage',
            attributes: {
                recordId: event.currentTarget.dataset.id,
                actionName: 'view'
            }
        }).then(url => {
            window.open(url, '_blank');
        });
    }
}