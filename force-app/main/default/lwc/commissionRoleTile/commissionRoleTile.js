// commissionRoleTile.js
import { LightningElement, api, track } from 'lwc';

export default class CommissionRoleTile extends LightningElement {
    @api commission;
    @api roleType;
    @api splitNumber = '';
    @api unhideparam = '';
    @track unhideOption = {
        showAgentDiscountPercentage:    false,
        showVatPercentage:  false,
        showWithVat:    false,
        showInvoiceAmount: false,
        showvatAmount: false,
    };

    get title() {
        const splitPrefix = this.splitNumber ? `Split ${this.splitNumber} ` : '';
        
        switch(this.roleType) {
            case 'agency':
                return 'Agency ';
            case 'pc':
                return `${splitPrefix}Property Consultant `;
            case 'vp':
                return `${splitPrefix}Vice Presedent `;
            case 'director':
                return `${splitPrefix}Sales Director `;
            case 'cso':
                return `${splitPrefix}Chief Sales Officer `;
            default:
                return 'Commission Detail';
        }
    }
    
    get iconName() {
        switch(this.roleType) {
            case 'agency':
                return 'custom:custom51';
            case 'pc':
                return 'custom:custom16';
            case 'vp':
                return 'custom:custom63';
            case 'director':
                return 'custom:custom86';
            default:
                return 'custom:custom57';
        }
    }
    
    get nameLabel() {
        switch(this.roleType) {
            case 'agency':
                return 'Agency Name';
            case 'pc':
                return 'Consultant Name';
            case 'vp':
                return 'VP Name';
            case 'director':
                return 'Director Name';
            case 'cso':
                return 'CSO Name';
            default:
                return 'Name';
        }
    }
    
    get commissionType() {
        return this.roleType === 'agency' ? 'External' : 'Internal';
    }
    
    get tileClass() {
        let roleClass = '';
        switch(this.roleType) {
            case 'agency':
                roleClass = 'agency-tile';
                break;
            case 'pc':
                roleClass = 'pc-tile';
                break;
            case 'vp':
                roleClass = 'vp-tile';
                break;
            case 'director':
                roleClass = 'director-tile';
                break;
            case 'cso':
                roleClass = 'cso-tile';
                break;
            default:
                roleClass = '';
        }
        
        const splitClass = this.splitNumber ? `split-${this.splitNumber}` : '';
        
        return `commission-role-tile ${roleClass} ${splitClass}`;
    }

    connectedCallback(){
        console.log('unhideparam: ',this.unhideparam);
        if(this.unhideparam && this.unhideparam.length > 1){
            this.unhideparam.split(',')?.forEach(itr=>{
                let name = itr.trim();
                switch (name.toLowerCase()) {
                    case 'agent discount':
                        this.unhideOption.showAgentDiscountPercentage = true;
                        break;
                    case 'vat':
                        this.unhideOption.showVatPercentage = true;
                        break;
                    case 'with vat':
                        this.unhideOption.showWithVat = true;
                        break;
                    case 'invoice amount':
                        this.unhideOption.showInvoiceAmount = true;
                        break;
                    case 'latest invoice date':
                        this.unhideOption.showLatestInvoiceDate = true;
                        break;
                    case 'VAT Amount':
                        this.unhideOption.showvatAmount = true;
                        break;
                    default:
                        break;
                }
            });
        }
    }
}