import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import DER_TEAM from '@salesforce/label/c.DER_Team';
import USER_ID from '@salesforce/user/Id';
import getDealExceptionRequestSummary from '@salesforce/apex/CrmDERSummaryPageController.getDealExceptionRequestSummary';
import processApproval from '@salesforce/apex/CrmDERSummaryPageController.processApproval';
import getApprovalHistory from '@salesforce/apex/CrmDERSummaryPageController.getApprovalHistory';
import AGENCY_CORPORATE_COMMISSION from '@salesforce/label/c.Agency_Corperate_Commision';
import AGENCY_INDIVIDUAL_COMMISSION from '@salesforce/label/c.Agency_Individual_Commission';
import isUserInDERQueue from '@salesforce/apex/CrmDERSummaryPageController.isUserInDERQueue'; //MS-V1


export default class CrmDERSummaryPage extends NavigationMixin(LightningElement) {
    @api recordId;
    @track dealExceptionRequest;
    @track derUnits;
    @track originalPaymentPlan = [];
    @track modifiedPaymentPlan = [];
    @track originalPaymentPlanSummary = {};
    @track modifiedPaymentPlanSummary = {};
    @track isLoading = false;
    @track error;
    @track summaryMetrics = {
        totalListPrice: 0,
        totalRequestedPrice: 0,
        totalFurniturePrice: 0,
        totalCommission: 0,
        totalCommissionDiscount: 0,
        commissionPayoutAmount: 0,
        totalFinalPrice: 0,
        totalDiscount: 0,
        averageDiscount: 0,
        totalUnits: 0,
        //adarsh | 14-11-2025
        totalFurniturePriceAfterDiscount: 0,
        totalFurnitureDiscount: 0,
        totalFurnitureVAT: 0
    };
    
    // Approval related properties
    @track isCurrentUserApprover = false;
    @track approverRole = '';
    @track workItemId;
    @track approvalComments = '';
    @track showApprovalModal = false;
    @track approvalAction = '';
    @track estimatedCompletionDate;

    paymentPlanColumns = [
        { 
            label: 'Installment',
            fieldName: 'installment',
            type: 'text'
        },
        {
            label: 'Due Type',
            fieldName: 'dueType',
            type: 'text'
        },
        {
            label: 'Due Date',
            fieldName: 'dueDate',
            type: 'date',
            typeAttributes: {
                year: 'numeric',
                month: 'long',
                day: '2-digit'
            }
        },
        {
            label: 'Percentage',
            fieldName: 'percentage',
            type: 'number',
            typeAttributes: {
                minimumFractionDigits: 2,
                maximumFractionDigits: 2
            },
            cellAttributes: {
                alignment: 'left'
            },
            formatter: (value) => `${value}%`
        }
    ];

 

    columns = [
        { 
            label: 'Unit Name',
            fieldName: 'inventoryUrl',
            type: 'url',
            sortable: true,
            typeAttributes: { 
                label: { fieldName: 'unitCode' }, 
                target: '_blank' 
            },
            cellAttributes: { class: 'slds-text-color_strong' }
        },
        { 
            label: 'Unit Type',
            fieldName: 'unitType',
            type: 'text',
            sortable: true,
            initialWidth: 150, 
            cellAttributes: { class: 'slds-text-color_strong' }
        },
        { 
            label: 'List Price',
            fieldName: 'listPrice',
            type: 'number',
            typeAttributes: { minimumFractionDigits: 0 , maximumFractionDigits: 0 },
            sortable: true,
            initialWidth: 150, 
            cellAttributes: { alignment: 'left' }
     
        },
        { 
            label: 'Sqft',
            fieldName: 'grossArea',
            type: 'number',
            typeAttributes: { minimumFractionDigits: 0 , maximumFractionDigits: 0},
            sortable: true,
            initialWidth:  90,
            cellAttributes: { alignment: 'left' }
        },
        { 
            label: 'LP PSF',
            fieldName: 'psf',
            type: 'number',
            typeAttributes: { minimumFractionDigits: 0 , maximumFractionDigits: 0},
            sortable: true,
            initialWidth: 90,
            cellAttributes: { alignment: 'left' }
        },
        { 
            label: 'SP PSF',
            fieldName: 'spsf',
            type: 'number',
            typeAttributes: { minimumFractionDigits: 0 , maximumFractionDigits: 0},
            sortable: true,
            initialWidth:  90,
            cellAttributes: { alignment: 'left' }
        },
        { 
            label: 'Requested Price',
            fieldName: 'Requested_Price__c',
            type: 'number',
            typeAttributes: { minimumFractionDigits: 0 , maximumFractionDigits: 0 },
            sortable: true,
            initialWidth: 150,
            cellAttributes: { alignment: 'left' }

        },
        { 
            label: 'Furniture Package',
            fieldName: 'furniturePackageName',
            type: 'text',
            initialWidth: 150
        },
        { 
            label: 'Furniture Price',
            fieldName: 'furniturePriceAfterDiscount', //Adarsh
            type: 'number',
            typeAttributes: { minimumFractionDigits: 0 , maximumFractionDigits: 0},
            initialWidth: 140,
            cellAttributes: { alignment: 'left' }
        },
        { 
            label: 'Commission as Discount to Cx',
            fieldName: 'commissionOfferedAsDiscount',
            type: 'number',
            typeAttributes: { minimumFractionDigits: 0 , maximumFractionDigits: 0 },
            initialWidth: 130,
            cellAttributes: { alignment: 'left' }
        },
        { 
            label: 'Final Price',
            fieldName: 'sellingPrice',
            type: 'number',
            typeAttributes: { minimumFractionDigits: 0 , maximumFractionDigits: 0},
            sortable: true,
   
            cellAttributes: { class: 'slds-text-color_success slds-text-title_bold',alignment: 'left' }
        }
    ];

    

    @track approvalHistory = [];
    @track approvalHistoryColumns = [
        { 
            label: 'Approver',
            fieldName: 'approver',
            type: 'text',
            sortable: true
        },
        { 
            label: 'Status',
            fieldName: 'status',
            type: 'text',
            sortable: true,
            cellAttributes: { 
                class: { fieldName: 'statusClass' }
            }
        },
        { 
            label: 'Comments',
            fieldName: 'comment',
            type: 'text',
            wrapText: true,
            cellAttributes: { 
                alignment: 'left'
            },
            typeAttributes: {
                tooltip: { fieldName: 'comment' }
            }
        },
        { 
            label: 'Date',
            fieldName: 'createdDate',
            type: 'date',
            typeAttributes: {
                year: 'numeric',
                month: 'long',
                day: '2-digit',
                hour: '2-digit',
                minute: '2-digit'
            },
            sortable: true
        }
    ];

   
    get sldcolumns() {
        if (this.hasAgencyInvolved) {
            return "slds-col slds-size_1-of-1 slds-medium-size_1-of-4 slds-p-around_x-small"
        }
        return "slds-col slds-size_1-of-1 slds-medium-size_1-of-3 slds-p-around_x-small";
    }

    get sldcolumnPayment() {
        if (this.hasModifiedPaymentPlan) {
            return "slds-col slds-size_1-of-1 slds-large-size_1-of-3 slds-p-around_x-small"
        }
        return "slds-col slds-size_1-of-1 slds-large-size_1-of-2 slds-p-around_x-small";
    }

    // Getters for null checks
    get hasData() {
        return this.dealExceptionRequest && Object.keys(this.dealExceptionRequest).length > 0;
    }

    get hasUnits() {
        return Array.isArray(this.derUnits) && this.derUnits.length > 0;
    }

    get accountName() {
        return this.dealExceptionRequest?.Account__r?.Name || 'N/A';
    }

    get dealStatus() {
        return this.dealExceptionRequest?.Status__c || 'Unknown';
    }

    get hasCEOApproval() {
        return !!this.dealExceptionRequest?.CEO_Approval_Date__c;
    }

    get hasCOOApproval() {
        return !!this.dealExceptionRequest?.COO_approval_Date__c;
    }

    get hasProofOfPayment() {
        return !!this.dealExceptionRequest?.Proof_of_Payment__c;
    }

    get hasRMRemarks() {
        return !!this.dealExceptionRequest?.RM_Remarks__c;
    }

    get hasOriginalPaymentPlan() {
        return Array.isArray(this.originalPaymentPlan) && this.originalPaymentPlan.length > 0;
    }

    get hasOriginalPaymentPlanSummary() {
        return this.originalPaymentPlanSummary && Object.keys(this.originalPaymentPlanSummary).length > 0;
    }

    get hasModifiedPaymentPlanSummary() {
        return this.modifiedPaymentPlanSummary && Object.keys(this.modifiedPaymentPlanSummary).length > 0;
    }

    get hasAgencyInvolved() {
        // Check if there's any agency commission data
        return this.dealExceptionRequest?.Agent_Commission_Percentage__c > 0;
    }

 
    get standardAgencyComm() {
        if (!this.hasAgencyInvolved) return 0;
        const recordTypeName = this.dealExceptionRequest?.Agency__r?.RecordType?.Name;

        if (recordTypeName === 'Corporate') {
            return Number(AGENCY_CORPORATE_COMMISSION);
        } else if (recordTypeName === 'Individual') {
            return Number(AGENCY_INDIVIDUAL_COMMISSION);
        } else {
            return 0; 
        }
    }

    get showReqAgencyComm() {
        return this.standardAgencyComm !== this.dealExceptionRequest?.Agent_Commission_Percentage__c;
    }

    
    get agencyName() {
        return this.dealExceptionRequest?.Agency__r?.Name ?? 'N/A';
    }
    

    // Approval related getters
    get showApprovalSection() {
        return this.isCurrentUserApprover && this.workItemId;
    }

    get approverRoleDisplay() {
        return this.approverRole || 'Approver';
    }

    get modalHeaderText() {
        return this.approvalAction === 'Approve' ? 'Approve Request' : 'Reject Request';
    }

    get modalButtonVariant() {
        return this.approvalAction === 'Approve' ? 'brand' : 'destructive';
    }

    get hasApprovalHistory() {
        return Array.isArray(this.approvalHistory) && this.approvalHistory.length > 0;
    }

    get originalPaymentPlanColumns() {
        let hasDueDate = false;
        let paymentPlanColumns = [];
        if(this.hasOriginalPaymentPlan){
            //Due Date
            this.originalPaymentPlan.forEach(itr=>{
                if(itr.dueDate) hasDueDate = true;
            });

            this.paymentPlanColumns.forEach(itr=>{
                if(itr.label == 'Due Date' && !hasDueDate){
                    paymentPlanColumns.push({
                        label: 'Milestone Event',
                        fieldName: 'paymentMilestoneName',
                        type: 'text'
                    });
                }else{
                    paymentPlanColumns.push(itr);
                }
            });
        }else{
            paymentPlanColumns = this.paymentPlanColumns;
        }
        return paymentPlanColumns;
    }

    get hasModifiedPaymentPlan() {
        return Array.isArray(this.modifiedPaymentPlan) && this.modifiedPaymentPlan.length > 0;
    }

    get modifiedPaymentPlanColumns() {
        let hasDueDate = false;
        let paymentPlanColumns = [];
        if(this.hasModifiedPaymentPlan){
            //Due Date
            this.modifiedPaymentPlan.forEach(itr=>{
                if(itr.dueDate) hasDueDate = false;
            });

            this.paymentPlanColumns.forEach(itr=>{
                if(itr.label == 'Due Date' && !hasDueDate){
                    paymentPlanColumns.push({
                        label: 'Milestone Event',
                        fieldName: 'paymentMilestoneName',
                        type: 'text'
                    });
                }else{
                    paymentPlanColumns.push(itr);
                }
            });
        }else{
            paymentPlanColumns = this.paymentPlanColumns;
        }
        return paymentPlanColumns;
    }

    // Modified the getter to implement the behavior shown in screenshot 1
    get showPaymentPlanComparison() {
        // Original behavior was: return this.hasOriginalPaymentPlan && this.hasModifiedPaymentPlan;
        // New behavior: If modified payment plan is not present, still show the section with only original plan
        return this.hasOriginalPaymentPlan;
    }

    // Initialize component
    connectedCallback() {
        this.initializeComponent();
    }
    @track isCurrentUserInDERTeam = false;
    async initializeComponent() {
        this.isLoading = true;
        try {
            const currentURL = new URL(window.location.href);
            const urlParams = currentURL.searchParams;
            this.recordId = urlParams.get('strRecordId');
            
            if (!this.recordId) {
                throw new Error('Record ID is missing from URL');
            }

            await this.fetchDERData();
            this.isCurrentUserInDERTeam = DER_TEAM.includes(USER_ID);
        } catch (error) {
            this.handleError(error);
        } finally {
            this.isLoading = false;
        }
    }

    @track selectedNextApprover = '';
    @track nextApproverOptions = [
        { label: 'VP Authority', value: 'VP Authority' },
        { label: 'Need Higher Approval', value: 'Need Higher Approval' }
    ];

    nextApproverOptionChange(event) {
        this.selectedNextApprover = event.detail.value;
    }

    async fetchDERData() {
        try {

            const data = await getDealExceptionRequestSummary({
                dealExceptionRequestId: this.recordId
            });
            
            if (!data) {
                throw new Error('No data received from server');
            }

            this.dealExceptionRequest = data.dealExceptionRequest || {};
            this.derUnits = this.processUnits(data.derUnits);

            if (this.derUnits && this.derUnits.length > 0 && 
                this.derUnits[0].Inventory__r && 
                this.derUnits[0].Inventory__r.Building__r) {
                this.estimatedCompletionDate = this.derUnits[0].Inventory__r.Building__r.Estimated_Completion_Date__c;
            }
            
            // Process original payment plan
            this.originalPaymentPlan = (data.originalPaymentPlan || []).map(plan => ({
                ...plan,
                percentage: plan.percentage / 100 // Convert to decimal for proper display
            }));

            // Process modified payment plan
            if (this.dealExceptionRequest.Modified_Payment_Plan_Json__c) {
                try {
                    const parsedPlans = JSON.parse(this.dealExceptionRequest.Modified_Payment_Plan_Json__c);
                    this.modifiedPaymentPlan = data.modifiedPaymentPlan.map(plan => ({
                        installment: plan.installment,
                        dueType: plan.dueType || 'Date Based',
                        dueDate: plan.dueDate,
                        paymentMilestoneName: plan.paymentMilestoneName,
                        percentage: Number(plan.percentage) // Already in correct percentage format
                    }));
                } catch (error) {
                    this.handleError(new Error('Error calculating metrics: ' + error.message));
                    this.resetMetrics();
                }
            } else {
                this.modifiedPaymentPlan = [];
            }
            
            // Set payment plan summaries
            this.originalPaymentPlanSummary = data.originalPaymentPlanSummary || {};
            this.modifiedPaymentPlanSummary = data.modifiedPaymentPlanSummary || {};
            
            // Set approval-related properties
            this.isCurrentUserApprover = data.isCurrentUserApprover || false;
            this.approverRole = data.approverRole || '';
            this.workItemId = data.workItemId || null;
            
            this.calculateSummaryMetrics();
            
            // Fetch approval history
            await this.fetchApprovalHistory();
        } catch (error) {
            this.handleError(error);
        }
    }

    

    async fetchApprovalHistory() {
        try {
            const history = await getApprovalHistory({
                recordId: this.recordId
            });
            
            if (Array.isArray(history)) {
                this.approvalHistory = history.map(entry => {
                    // Add CSS class based on status
                    let statusClass = '';
                    if (entry.status === 'Approved') {
                        statusClass = 'slds-text-color_success';
                    } else if (entry.status === 'Rejected') {
                        statusClass = 'slds-text-color_error';
                    } else if (entry.status === 'Pending') {
                        statusClass = 'slds-text-color_weak';
                    }
                    
                    return {
                        ...entry,
                        statusClass
                    };
                });
            } else {
                this.approvalHistory = [];
            }
        } catch (error) {
            this.handleError(new Error('Error fetching approval history: ' + error.message));
        }
    }

    @track isFurniturePPToShown = false;
    processUnits(units) {
        if (!Array.isArray(units)) return [];
        
        return units.map(unit => {
            // Prioritize DB fields if they have values
            const commissionAmount = unit.Commission_Amount_DB__c != null ? 
                unit.Commission_Amount_DB__c : 
                (unit.Commission_Amount__c != null ? unit.Commission_Amount__c : 0);
                
            const commissionOfferedAsDiscount = unit.Commission_Offered_as_Discount_DB__c != null ? 
                unit.Commission_Offered_as_Discount_DB__c : 
                (unit.Commission_Offered_as_Discount__c != null ? unit.Commission_Offered_as_Discount__c : 0);
                
            const commissionPayoutAmount = unit.Commission_Payout_Amount_DB__c != null ? 
                unit.Commission_Payout_Amount_DB__c : 
                (unit.Commission_Payout_Amount__c != null ? unit.Commission_Payout_Amount__c : 0);
                
            const sellingPrice = unit.Selling_Price_DB__c != null ? 
                unit.Selling_Price_DB__c : 
                (unit.Selling_Price__c != null ? unit.Selling_Price__c : 0);
                
            const finalAmount = unit.FinalAmount_DB__c != null ? 
                unit.FinalAmount_DB__c : sellingPrice;

            //adarsh | 14-11-2025
            const furniturePaymentPlan = unit.Furniture_Payment_Plan_JSON__c ? JSON.parse(unit.Furniture_Payment_Plan_JSON__c) : null;

            let furniturePriceAfterDiscount = 0;
            let furnitureDiscount = 0;
            //let furnitureVATRate = 0;
            let furnitureVATRatePer = 0;
            let furTotAftDiscTotIncVAT = 0;

            if (furniturePaymentPlan) {
                this.isFurniturePPToShown = true;
                furniturePriceAfterDiscount = furniturePaymentPlan[0].totFPDiscPrice || 0;
                furnitureDiscount = furniturePaymentPlan[0].discPer || 0;
                furnitureVATRatePer = furniturePaymentPlan[0].furVAT || 0;
                furTotAftDiscTotIncVAT = furniturePriceAfterDiscount + (furniturePriceAfterDiscount * furnitureVATRatePer / 100);
            }
                
            return {
                ...unit,
                unitCode: unit.Inventory__r?.Unit_Name__c ||  unit.Inventory__r?.Unit_Code__c || unit.Name || 'N/A',
                inventoryUrl: '/lightning/r/Inventory__c/' + unit.Inventory__c + '/view',
                unitType: unit.Inventory__r?.Unit_Type__c || 'N/A',
                uniturl: '/'+unit.Id,
                listPrice: unit.List_Price__c || 0,
                furniturePackageName: unit.Furniture_Package__r?.Name || 'None',
                furniturePrice: unit.Furniture_Package__r?.Price__c || 0,
                paymentPlanUrl: `/lightning/r/Payment_Plan__c/${unit.Payment_Plan__c}/view`, 
                paymentPlanName: unit.Payment_Plan__r?.Name || '',
                grossArea:  unit.Inventory__r?.Gross_Area__c || 0,
                psf: (unit.Inventory__r?.Gross_Area__c  ? ( unit.List_Price__c || 0) / unit.Inventory__r.Gross_Area__c  : 0).toFixed(2),
                spsf: (unit.Inventory__r?.Gross_Area__c  ? ( unit.Selling_Price__c || 0) / unit.Inventory__r.Gross_Area__c  : 0).toFixed(2),
                paymentPlanLink: '/'+unit.Payment_Plan__c || '',
                Requested_Price__c: unit.Requested_Price__c || 0,
                commissionAmount: commissionAmount,
                commissionOfferedAsDiscount: commissionOfferedAsDiscount,
                commissionPayoutAmount: commissionPayoutAmount,
                sellingPrice: sellingPrice,
                finalAmount: finalAmount,

                //adarsh | 20-11-2025
                furniturePriceAfterDiscount: furniturePriceAfterDiscount,
                furnitureDiscount: furnitureDiscount,
                furnitureVATRate: furTotAftDiscTotIncVAT - furniturePriceAfterDiscount, //furnitureVATRate, //Adarsh
                furnitureJSON: furniturePaymentPlan,
                furTotAftDiscTotIncVAT: furTotAftDiscTotIncVAT
            };
        });
    }

    //adarsh
    get getFurniturePackageYesList() {
        return this.derUnits.filter(row => row?.Furniture_Payment_Plan_JSON__c);
    }


    // MS-V1: Added for DP Split

    showDPSplitSection;
    @wire(isUserInDERQueue) wired({ data }) { this.showDPSplitSection = !!data; }

    @track DualValueOptions = [
        { label: 'Yes', value: 'Yes' },
        { label: 'No', value: 'No' }
    ];
    

    get isDPSplitYes() {
        return this.dealExceptionRequest.DP_Split__c === 'Yes';
    }

    get dPSplitValue() {
        return this.dealExceptionRequest.DP_Split__c || 'No';
    }

    handleDPChange(event) {
        const value = event.detail.value;
    
        this.dealExceptionRequest = {
            ...this.dealExceptionRequest,
            DP_Split__c: value,
            DP_Split_Percentage__c: value === 'Yes'
                ? this.dealExceptionRequest.DP_Split_Percentage__c
                : null
        };
    }
    
    handleDPSPercentageChange(event) {
        this.dealExceptionRequest = {
            ...this.dealExceptionRequest,
            DP_Split_Percentage__c: event.target.value
        };
    }
    

    calculateSummaryMetrics() {
        if (!Array.isArray(this.derUnits)) return;

        const metrics = {
            totalListPrice: 0,
            totalRequestedPrice: 0,
            totalFurniturePrice: 0,
            totalCommission: 0,
            totalCommissionDiscount: 0,
            commissionPayoutAmount: 0,
            totalFinalPrice: 0,
            totalDiscount: 0,
            averageDiscount: 0,
            totalUnits: this.derUnits?.length || 0,

            //adarsh | 14-11-2025
            totalFurniturePriceAfterDiscount: 0,
            totalFurnitureDiscount: 0,
            totalFurnitureVAT: 0
        };

        try {
            this.derUnits.forEach(unit => {
                metrics.totalListPrice += Number(unit.listPrice) || 0;
                metrics.totalRequestedPrice += Number(unit.Requested_Price__c) || 0;
                metrics.totalFurniturePrice += Number(unit.furniturePrice) || 0;
                metrics.totalCommission += Number(unit.commissionAmount) || 0;
                metrics.totalCommissionDiscount += Number(unit.commissionOfferedAsDiscount) || 0;
                metrics.commissionPayoutAmount += Number(unit.commissionPayoutAmount) || 0;
                metrics.totalFinalPrice += Number(unit.sellingPrice) || 0;

                //adarsh | 14-11-2025
                metrics.totalFurniturePriceAfterDiscount += Number(unit.furniturePriceAfterDiscount) || 0;
                //metrics.totalFurnitureDiscount += Number(unit.furnitureDiscount) || 0;
                metrics.totalFurnitureVAT += Number(unit.furnitureVATRate) || 0;
            });

            metrics.totalFurnitureDiscount = metrics.totalFurniturePrice? ((metrics.totalFurniturePrice - metrics.totalFurniturePriceAfterDiscount)/ metrics.totalFurniturePrice) * 100 : 0;
            metrics.totalDiscount = metrics.totalListPrice - metrics.totalRequestedPrice;
            metrics.averageDiscount = metrics.totalListPrice > 0 ? 
                (metrics.totalDiscount / metrics.totalListPrice) * 100 : 0;

            this.summaryMetrics = metrics;
        } catch (error) {
            this.handleError(new Error('Error calculating metrics: ' + error.message));
            this.resetMetrics();
        }
    }

    get formattedMetrics() {
        try {
            const formatter = new Intl.NumberFormat('en-AE', {
            minimumFractionDigits: 0,
            maximumFractionDigits: 0
        });


            return {
                totalListPrice: formatter.format(this.summaryMetrics?.totalListPrice || 0),
                totalRequestedPrice: formatter.format(this.summaryMetrics?.totalRequestedPrice || 0),
                totalFurniturePrice: formatter.format(this.summaryMetrics?.totalFurniturePrice || 0),
                totalCommission: formatter.format(this.summaryMetrics?.totalCommission || 0),
                totalCommissionDiscount: formatter.format(this.summaryMetrics?.totalCommissionDiscount || 0),
                commissionPayoutAmount: formatter.format(this.summaryMetrics?.commissionPayoutAmount || 0),
                totalFinalPrice: formatter.format(this.summaryMetrics?.totalFinalPrice || 0),
                totalDiscount: formatter.format(this.summaryMetrics?.totalDiscount || 0),
                averageDiscount: `${(this.summaryMetrics?.averageDiscount || 0).toFixed(2)}%`,

                //adarsh | 20-11-2025
                totalFurniturePriceAfterDiscount: formatter.format(this.summaryMetrics?.totalFurniturePriceAfterDiscount || 0),
                totalFurnitureDiscount: `${(this.summaryMetrics?.totalFurnitureDiscount || 0).toFixed(2)}%`,
                totalFurnitureVAT: formatter.format(this.summaryMetrics?.totalFurnitureVAT || 0)
            };
        } catch (error) {
            this.handleError(new Error('Error formatting metrics: ' + error.message));
            return this.getDefaultFormattedMetrics();
        }
    }

    // Format payment plan summary percentages
    get formattedOriginalPaymentPlanSummary() {
        if (!this.hasOriginalPaymentPlanSummary) return {};
        
        return {
            downPayment: `${this.originalPaymentPlanSummary.downPayment?.toFixed(2) || '0.00'}%`,
            firstYearPercentage: `${this.originalPaymentPlanSummary.firstYearPercentage?.toFixed(2) || '0.00'}%`,
            secondYearPercentage: `${this.originalPaymentPlanSummary.secondYearPercentage?.toFixed(2) || '0.00'}%`,
            thirdYearPercentage: `${this.originalPaymentPlanSummary.thirdYearPercentage?.toFixed(2) || '0.00'}%`,
            fourthYearPercentage: `${this.originalPaymentPlanSummary.fourthYearPercentage?.toFixed(2) || '0.00'}%`,
            fifthYearPercentage: `${this.originalPaymentPlanSummary.fifthYearPercentage?.toFixed(2) || '0.00'}%`,
            sixthYearPercentage: `${this.originalPaymentPlanSummary.sixthYearPercentage?.toFixed(2) || '0.00'}%`,
            seventhYearPercentage: `${this.originalPaymentPlanSummary.seventhYearPercentage?.toFixed(2) || '0.00'}%`,
            remainningYearPercentage: `${this.originalPaymentPlanSummary.remainningYearPercentage?.toFixed(2) || '0.00'}%`,
            postHandoverPercentage: `${this.originalPaymentPlanSummary.postHandoverPercentage?.toFixed(2) || '0.00'}%`,
            preHandoverPercentage: `${this.originalPaymentPlanSummary.preHandoverPercentage?.toFixed(2) || '0.00'}%`,
            totalTerms: this.originalPaymentPlanSummary.totalTerms || 0,
            isFGR: this.originalPaymentPlanSummary.isFGR || false,
            handoverDate: '',//this.originalPaymentPlanSummary.handoverDate ? ` (${this.originalPaymentPlanSummary.handoverDate})` : '',
            downPaymentDate:'', //this.originalPaymentPlanSummary.downPaymentDate ? ` (${this.originalPaymentPlanSummary.downPaymentDate})`: ''

        };
    } 

    get formattedModifiedPaymentPlanSummary() {
        if (!this.hasModifiedPaymentPlanSummary) return {};
        
        return {
            downPayment: `${this.modifiedPaymentPlanSummary.downPayment?.toFixed(2) || '0.00'}%`,
            firstYearPercentage: `${this.modifiedPaymentPlanSummary.firstYearPercentage?.toFixed(2) || '0.00'}%`,
            secondYearPercentage: `${this.modifiedPaymentPlanSummary.secondYearPercentage?.toFixed(2) || '0.00'}%`,
            thirdYearPercentage: `${this.modifiedPaymentPlanSummary.thirdYearPercentage?.toFixed(2) || '0.00'}%`,
            fourthYearPercentage: `${this.modifiedPaymentPlanSummary.fourthYearPercentage?.toFixed(2) || '0.00'}%`,
            fifthYearPercentage: `${this.modifiedPaymentPlanSummary.fifthYearPercentage?.toFixed(2) || '0.00'}%`,
            sixthYearPercentage: `${this.modifiedPaymentPlanSummary.sixthYearPercentage?.toFixed(2) || '0.00'}%`,
            seventhYearPercentage: `${this.modifiedPaymentPlanSummary.seventhYearPercentage?.toFixed(2) || '0.00'}%`,
            remainningYearPercentage: `${this.modifiedPaymentPlanSummary.remainningYearPercentage?.toFixed(2) || '0.00'}%`,
            postHandoverPercentage: `${this.modifiedPaymentPlanSummary.postHandoverPercentage?.toFixed(2) || '0.00'}%`,
            preHandoverPercentage: `${this.modifiedPaymentPlanSummary.preHandoverPercentage?.toFixed(2) || '0.00'}%`,
            totalTerms: this.modifiedPaymentPlanSummary.totalTerms || 0,
            isFGR: this.modifiedPaymentPlanSummary.isFGR || false,
            handoverDate: '',//this.modifiedPaymentPlanSummary.handoverDate ? ` (${this.modifiedPaymentPlanSummary.handoverDate})` : '',
            downPaymentDate:'', //this.modifiedPaymentPlanSummary.downPaymentDate ? ` (${this.modifiedPaymentPlanSummary.downPaymentDate})`  : ''

        };
    }


get paymentPlanComparison() {
    const fields = [
        { key: 'downPayment', label: 'Down Payment' },
        { key: 'preHandoverPercentage', label: 'Pre Handover' },
        { key: 'postHandoverPercentage', label: 'Post Handover' },
        { key: 'firstYearPercentage', label: 'First Year' },
        { key: 'secondYearPercentage', label: 'Second Year' },
        { key: 'thirdYearPercentage', label: 'Third Year' },
        { key: 'fourthYearPercentage', label: 'Fourth Year' },
        { key: 'fifthYearPercentage', label: 'Fifth Year' },
        { key: 'sixthYearPercentage', label: 'Sixth Year' },
        { key: 'seventhYearPercentage', label: 'Seventh Year' },
        { key: 'remainningYearPercentage', label: 'Remaining Year' }
    ];

    return fields.map(f => {
        const original = this.originalPaymentPlanSummary?.[f.key] || 0;
        const modified = this.modifiedPaymentPlanSummary?.[f.key] || 0;

        // Default neutral classes
        let originalClass; //= 'slds-text-color_weak';
        let modifiedClass;// = 'slds-text-color_weak';

        if (this.hasModifiedPaymentPlan) {
            if (modified > original) {
                modifiedClass = 'slds-text-color_success';
                originalClass = 'slds-text-color_success';
            } else if (modified < original) {
                modifiedClass = 'slds-text-color_success';
                originalClass = 'slds-text-color_success';
            }
        }

        return {
            label: f.label,
            original: `${original.toFixed(2)}%`,
            modified: `${modified.toFixed(2)}%`,
            originalClass,
            modifiedClass
        };
    });
}




    // Approval related methods
    handleApprovalAction(event) {
        const action = event.target.dataset.action;
        this.approvalAction = action;
        this.approvalComments = '';
        this.showApprovalModal = true;
    }

    handleCommentsChange(event) {
        this.approvalComments = event.target.value;
    }

    handleCloseModal() {
        this.showApprovalModal = false;
    }

    async handleSubmitApproval() {

        const isValid = [...this.template.querySelectorAll('lightning-input, lightning-combobox')]
        .reduce((valid, inputField) => {
            inputField.reportValidity();
            return valid && inputField.checkValidity();
        }, true);

        if (!isValid) {
            this.showToast('Error', 'Please fill in all required fields', 'error');
            return;
        }



        this.isLoading = true;
        try {
            const result = await processApproval({
                recordId: this.recordId,
                nextApprover: this.selectedNextApprover,
                workItemId: this.workItemId,
                action: this.approvalAction,
                comments: this.approvalComments,
                derReq: this.dealExceptionRequest // MS-V1
            });
            
            this.showApprovalModal = false;
            this.showToast('Success', result, 'success');
            
            // Refresh the page after a short delay
            setTimeout(() => {
                window.location.reload();
            }, 1500);
            
        } catch (error) {
            this.handleError(error);
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        const toastEvent = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(toastEvent);
    }

    handleError(error) {
        console.error('Error in DER Summary:', error);
        this.error = error.message || 'An unexpected error occurred';
        this.isLoading = false;
        
        this.resetState();
    }

    resetState() {
        this.dealExceptionRequest = {};
        this.derUnits = [];
        this.originalPaymentPlan = [];
        this.modifiedPaymentPlan = [];
        this.originalPaymentPlanSummary = {};
        this.modifiedPaymentPlanSummary = {};
        this.resetMetrics();
    }

    resetMetrics() {
        this.summaryMetrics = {
            totalListPrice: 0,
            totalRequestedPrice: 0,
            totalFurniturePrice: 0,
            totalCommission: 0,
            totalCommissionDiscount: 0,
            commissionPayoutAmount: 0,
            totalFinalPrice: 0,
            totalDiscount: 0,
            averageDiscount: 0,
            totalUnits: 0
        };
    }

    getDefaultFormattedMetrics() {
        return {
            totalListPrice: 'AED 0',
            totalRequestedPrice: 'AED 0',
            totalFurniturePrice: 'AED 0',
            totalCommission: 'AED 0',
            totalCommissionDiscount: 'AED 0',
            commissionPayoutAmount: 'AED 0',
            totalFinalPrice: 'AED 0',
            totalDiscount: 'AED 0',
            averageDiscount: '0.00%'
        };
    }

    handleReturn() {
        window.location = "/" + this.recordId;
    }
}