import { LightningElement, api, track } from 'lwc';
import getUnitInfo from '@salesforce/apex/CrmDERSummaryPageController.getUnitInfo';
import { reduceErrors } from 'c/ldsUtils';
import { NavigationMixin } from 'lightning/navigation';


export default class DerSubSummery  extends LightningElement {
    @api recordId;
    @api isSummary;
    @track borderCss = 'summary-section';
    @track mainCss = 'container';
    team;
    projectUnitGroups = [];    
    totalListPrice;
    downPayment;
    @api modiPaymentPlan;
    standardDiscountDP;
    totalDiscountRequested;
    ppBeforeModification;
    anticipatedCompletionDate;
    anticipatedHandoverDate
    ppBeforeModificationUrl;
    tokenAmount;
    totalDiscountDisplay;
    buyerLead;
    buyerUrl;
    fthb; //K2

    connectedCallback() {
        if (this.isSummary == 'true') {
            this.borderCss = '';
            this.mainCss = 'maincss';
        }

        this.loadData();
    }

  
    

    loadData() {
        getUnitInfo({ derUnitId: this.recordId })
            .then((result) => {
                this.processUnitData(result);                 
            })
            .catch(error => {
                const messages = reduceErrors(error);
                const msg = Array.isArray(messages) && messages.length > 0
                    ? messages[0]
                    : (error.body?.message || error.message || 'Failed to fetch records.');

                this.showToast('Error', msg, 'error');
            });
    }

    @track derUnit; //MS V1

    get isDpSplit() {
        return this.derUnit?.DP_Split__c === 'Yes';
    }

    get dPSplitValue() {
        return this.derUnit.DP_Split__c || 'No';
    }

    get dpSplitPercentage() {
        return `${this.derUnit?.DP_Split_Percentage__c ?? 0}%`;
    }

    processUnitData(result) {
        const dunit = result.derUnit;
        this.derUnit = dunit;
        this.buyerLead = dunit.Lead__r?.Name;
        this.buyerUrl = dunit.Lead__c ? '/lightning/r/Lead/' + dunit.Lead__c + '/view' : null;
        this.fthb = dunit.FTHB__c?'Yes':'No';//K2
        // Team Hierarchy
        this.team = this.getTeamHierarchy(dunit);

        // Project Unit Groups & Prices
        const { projectUnitGroups, totalPrice, totalRqPrice } = this.getProjectUnitGroups(dunit);
        this.projectUnitGroups = projectUnitGroups;
        this.totalListPrice = this.formatCurrency(totalPrice);

        // Down Payment
        this.downPayment = this.getDownPayment(result.paymentSchedules);

        // Standard Discount
        this.standardDiscountDP = this.getStandardDiscount(result.eligibleDiscount, dunit);

        // First Unit & Discount Calculation
        const firstUnit = dunit?.DER_Units__r?.[0] || {};
        this.totalDiscountDisplay = this.getTotalDiscountDisplay(firstUnit, dunit, result.eligibleDiscount);

        // Payment Plan
        this.ppBeforeModification = firstUnit.Payment_Plan__r?.Name || 'N/A';
        this.ppBeforeModificationUrl = firstUnit.Payment_Plan__c 
            ? '/lightning/r/Payment_Plan__c/' + firstUnit.Payment_Plan__c + '/view' 
            : null;
        this.buildingId = firstUnit.Payment_Plan__r?.Building__c || 'N/A';
        // Token Amount
        this.tokenAmount = this.formatTokenAmount(dunit.Token_Amount_Number__c);

        // Project Dates
        if (dunit.Project__r) {
            this.anticipatedCompletionDate = this.formatDate(dunit.Project__r.Anticipated_Completion_Date__c);
            this.anticipatedHandoverDate = this.formatDate(dunit.Project__r.Anticipated_Handover_Date__c);
        }
    }

    @track buildingId; // store building Id

    openRelatedList() {
        const url = `/lightning/cmp/force__dynamicRelatedListViewAll?force__flexipageId=Building_Record_Page&force__cmpId=lst_dynamicRelatedList7&force__recordId=${this.buildingId}`;
        window.open(url, '_blank');
    }


// Sub-methods with try-catch and error values
getTeamHierarchy(dunit) {
    try {
        const names = [
            dunit.CreatedBy?.Name,
            dunit.CreatedBy?.Manager?.Name,
            dunit.CreatedBy?.Manager?.Manager?.Name
        ].filter(name => name);
        return names.join(' > ') || 'Error: No Team Info';
    } catch (error) {
        console.error('Error in getTeamHierarchy:', error);
        return 'Error: Team Info';
    }
}

getProjectUnitGroups(dunit) {
    try {
        const groupedMap = {};
        let totalPrice = 0;
        let totalRqPrice = 0;

        if (dunit?.DER_Units__r?.length > 0) {
            dunit.DER_Units__r.forEach(unit => {
                const projectName = unit.Inventory__r?.Project_Name__c || dunit.Project__r?.Name || 'N/A';
                if (!groupedMap[projectName]) groupedMap[projectName] = [];

                groupedMap[projectName].push({
                    unitNumber: unit.Unit_Number__c || 'N/A',
                    unitType: unit.Unit_Type__c || 'N/A',
                    listPrice: unit.List_Price__c ? this.formatCurrency(unit.List_Price__c) : 'AED 0',
                });

                totalPrice += Number(unit.List_Price__c) || 0;
                totalRqPrice += Number(unit.Requested_Price__c) || 0;
            });
        }

        return {
            projectUnitGroups: Object.entries(groupedMap).map(([projectName, units]) => ({ projectName, units })),
            totalPrice,
            totalRqPrice
        };
    } catch (error) {
        console.error('Error in getProjectUnitGroups:', error);
        return { projectUnitGroups: [{ projectName: 'Error', units: [] }], totalPrice: 0, totalRqPrice: 0 };
    }
}

//MS V1

    getDownPayment(paymentSchedules) {
        try {
            const total = (paymentSchedules || [])
                .reduce((s, r) => s + (r.Percent__c || 0), 0);
            return `${total}%`;
        } catch {
            return 'Error';
        }
    }

    get modifiedPaymentPlan() {
        if (!this.modiPaymentPlan || Object.keys(this.modiPaymentPlan).length === 0) {
            return false;
        }
    
        // const currentDp = this.parsePercent(this.downPayment);
        // const modiDp = this.parsePercent(this.modiPaymentPlan.downPayment);
    
        // return !this.isEqual(currentDp, modiDp); 
    }
    

getStandardDiscount(eligibleDiscounts, dunit) {
    try {
        // const standardDiscountValue = eligibleDiscounts?.length > 0 ? (eligibleDiscounts[0]?.Total_Discount_Percent__c || 0) : 0.00;
        const standardDiscountValue = dunit.Standard_Discount_Percentage__c || 0;

        return `${standardDiscountValue.toFixed(2)}%`;
    } catch (error) {
        console.error('Error in getStandardDiscount:', error);
        return 'Error';
    }
}

 formatNumber(number) {
   let num = Number(number);
    return (num % 1 === 0) 
        ? Number(num.toFixed(0))   // keep integer
        : Number(num.toFixed(2));  // round to 2 decimals
}


getTotalDiscountDisplay(firstUnit, dunit, eligibleDiscounts) {
    try {
     //   const standardDiscountValue = eligibleDiscounts?.length > 0 ? (eligibleDiscounts[0]?.Total_Discount_Percent__c || 0) : 0;
          const standardDiscountValue = dunit.Standard_Discount_Percentage__c || 0;
     //   const totalDiscountRequestedValue = firstUnit.Doscount__c || 0;

            let totalPrice = 0, totalRqPrice = 0;
            if (dunit?.DER_Units__r?.length > 0) {
                dunit.DER_Units__r.forEach(unit => {
                    totalPrice += Number(unit.List_Price__c) || 0;
                    totalRqPrice += Number(unit.Requested_Price__c) || 0;
                });
            }
        const totalDiscountRequestedValue = this.formatNumber(totalPrice > 0  ? ((totalPrice - totalRqPrice) / totalPrice * 100).toFixed(2) : 0);

        const passback = Number(dunit.Commission_as_Discount_Percentage__c || 0);
        let totalPercent  = Number(totalDiscountRequestedValue) + Number(passback) || 0;

        let extra = (totalPercent - (standardDiscountValue + passback)).toFixed(2);
        if (extra < 0) extra = 0;

        const parts = [];
        if (standardDiscountValue > 0 && totalPercent < standardDiscountValue) {
            parts.push(`${totalDiscountRequestedValue}% out of ${standardDiscountValue}% standard on PP`);
        } else if (standardDiscountValue > 0) {
            parts.push(`${standardDiscountValue}% standard on PP`);
        }

        if (passback > 0) parts.push(`${passback}% passback`);
        if (extra > 0) parts.push(`${extra}% extra`);

        
        if ((parts.length === 1 && parts[0].includes("extra")) || parts.length === 0) {
            return `${totalPercent}%`;
        } else {
            return `${totalPercent}% (${parts.join(' + ')})`;
        }
    } catch (error) {
        console.error('Error in getTotalDiscountDisplay:', error);
        return 'Error';
    }
}

formatCurrency(amount) {
    try {
        return new Intl.NumberFormat('en-AE', { style: 'currency', currency: 'AED', minimumFractionDigits: 0, maximumFractionDigits: 0 }).format(amount);
    } catch (error) {
        console.error('Error in formatCurrency:', error);
        return 'Error';
    }
}

formatTokenAmount(amount) {
    try {
        return amount ? this.formatCurrency(amount) : 'AED 0';
    } catch (error) {
        console.error('Error in formatTokenAmount:', error);
        return 'Error';
    }
}

formatDate(rawDate) {
    try {
        if (!rawDate) return 'N/A';
        const options = { year: 'numeric', month: 'short', day: 'numeric' };
        return new Date(rawDate).toLocaleDateString('en-US', options);
    } catch (error) {
        console.error('Error in formatDate:', error);
        return 'Error';
    }
}



    showToast(title, message, variant = 'info', mode = 'dismissable') {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
                mode: mode
            })
        );
    }


   async refresh() {
        this.showSpinner('Refreshing data...');
        await this.loadData();
        setTimeout(() => {
            this.hideSpinner();
        }, 200);
    }


     showSpinner(message) {
        var spinner = this.template.querySelector('c-custom-spinner');
        spinner.show(message);
    }

    hideSpinner() {
        var spinner = this.template.querySelector('c-custom-spinner');
        spinner.hide();
    }


}