import { LightningElement, api, wire, track } from 'lwc';
import getCommissionDetails from '@salesforce/apex/CommissionSummaryViewController.getCommissionDetails';
import getCommissionsForSalesBooking from '@salesforce/apex/CommissionSummaryViewController.getCommissionsForSalesBooking';
import getCommissionsForAgency from '@salesforce/apex/CommissionSummaryViewController.getCommissionsForAgency';
import getcustomerCommissions from '@salesforce/apex/CommissionSummaryViewController.getcustomerCommissions';
import getPaymentTermsTop from '@salesforce/apex/CommissionSummaryViewController.getPaymentTermsTop';
import getPaymentTermsBottom from '@salesforce/apex/CommissionSummaryViewController.getPaymentTermsBottom';
import getTaskHistory from '@salesforce/apex/TaskHistoryController.getTaskHistory';
import updateTaskStatus from '@salesforce/apex/TaskHistoryController.updateTaskStatus';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class CommissionSummary extends LightningElement {
    @api recordId;
    @track commissionData;
    @track isLoading = true;
    @track error;
    @track activeTab = 'details';
    @track salesBookingCommissions = [];
    @track agencyCommissions = [];
    @track customerCommissions = [];
    @track paymentTermsTop = [];
    @track paymentTermsBottom = [];
    @track customerId;
    @track inventoryId;
    @track modalHeaderText = '';
    @track taskAction = '';
    @track taskComments = '';
    @track selectedTaskId = '';
    @track showTaskModal = false;
    @track isSubmitting = false;
    @track activeTaskSubject = '';
    @track statusTobeChecked = ['Completed', 'Rejected'];

    @track selectedCommissionRecordId;
    @track commissionOptions;
    @track istaskLoading;
    // Task history properties
    @track taskHistory = [];
    @track taskHistoryColumns = [
        {
            label: 'Subject',
            fieldName: 'subject',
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
            label: 'Description',
            fieldName: 'description',
            type: 'text',
            wrapText: true
        },
        {
            label: 'Due Date',
            fieldName: 'activityDate',
            type: 'date',
            typeAttributes: {
                year: 'numeric',
                month: 'long',
                day: '2-digit'
            },
            sortable: true
        },
        {
            label: 'Owner',
            fieldName: 'ownerName',
            type: 'text',
            wrapText: true
        }
    ];

    salesBookingId;
    agencyId;

    // Computed properties for CSS classes
    get computedAccessClass10() {
        return this.commissionData && this.commissionData.isAccess10 ?
            'slds-form-element__static positive-value' :
            'slds-form-element__static negative-value';
    }

    get computedAccessClass15() {
        return this.commissionData && this.commissionData.isAccess15 ?
            'slds-form-element__static positive-value' :
            'slds-form-element__static negative-value';
    }

    // Task related getters
    get hasTaskHistory() {
        console.log('Checking hasTaskHistory:', this.taskHistory, Array.isArray(this.taskHistory), this.taskHistory?.length);
        return Array.isArray(this.taskHistory) && this.taskHistory.length > 0;
    }

    get hasActiveTask() {
        if (!this.taskHistory) return false;
        const activeTask = this.taskHistory.find(task =>
            !this.statusTobeChecked.includes(task.status) &&
            task.canUpdate
        );
        return activeTask !== undefined;
    }

    get activeTaskSubject() {
        if (!this.taskHistory) return '';
        const activeTask = this.taskHistory.find(task =>
            task.status !== 'Completed' &&
            task.canUpdate
        );
        return activeTask ? activeTask.subject : '';
    }

    async connectedCallback() {
        try {
            const currentURL = new URL(window.location.href);
            const urlParams = currentURL.searchParams;
            this.recordId = urlParams.get('recordId') || this.recordId;

            // Load main commission data first
            await this.loadCommissionData();
            let options;
            // After main data is loaded, load related data
            await Promise.all([

                this.loadCommissionsForSalesBooking(),
                this.loadComissionForCustomer(),
                this.loadPaymentTermsTop(),
                this.loadPaymentTermsBottom(),
                //this.loadCommissionsForAgency(),
                //  this.fetchTaskHistory()

            ]).then(() => {
                this.handleTabActive({ target: { value: 'commission-details' } });
                this.fetchTaskHistory();
                setTimeout(() => {
                    this.isLoading = false;
                }, 1000);
            });
        } catch (error) {
            this.error = error;
            this.isLoading = false;
            console.error('Error in initialization:', error + '==' + JSON.stringify(error));
        }
    }

    async loadCommissionData() {
        if (this.recordId) {
            try {
                const result = await getCommissionDetails({ recordId: this.recordId });
                // Make sure we're passing the entire result object 
                this.commissionData = this.processCommissionData(result);
            } catch (error) {
                this.error = error;
                this.isLoading = false;
                console.error('Error loading commission data:', error);
                console.error('Error stack:', error.stack);
                throw error;
            }
        }
    }

    async loadCommissionsForSalesBooking() {
        if (this.salesBookingId) {
            try {
                let commissions = await getCommissionsForSalesBooking({
                    salesBookingId: this.salesBookingId
                });

                this.salesBookingCommissions = commissions.map((commission, index) => {
                    return {
                        ...commission,
                        indexPlusOne: index + 1,
                        recordUrl: `/${commission.Id}`,
                        accountUrl: commission.Customer && commission.Customer.Id ?
                            `/${commission.Customer.Id}` : '#'
                    };
                });
            } catch (error) {
                console.error('Error loading sales booking commissions:', error);
            }
        }
    }

    async loadComissionForCustomer() {
        if (this.inventoryId) {
            try {
                let commissions = await getcustomerCommissions({
                    inventoryId: this.inventoryId
                });
                this.customerCommissions = commissions.map((commission, index) => {
                    return {
                        ...commission,
                        indexPlusOne: index + 1,
                        recordUrl: `/${commission.Id}`,
                        salesBookingUrl: `/${commission.SalesBookingId}`,
                        salesBookingName: commission.SalesBookingName,
                        accountUrl: commission.Customer && commission.Customer.Id ?
                            `/${commission.Customer.Id}` : '#'
                    };
                });
            } catch (error) {
                console.error('Error loading Comission For Customer:', error + '==' + JSON.stringify(error));
            }
        }
    }

    async loadPaymentTermsTop() {
        if (this.customerId) {
            try {
                let commissions = await getPaymentTermsTop({
                    customerId: this.customerId
                });
                this.paymentTermsTop = commissions.map((commission, index) => {
                    return {
                        ...commission,
                        indexPlusOne: index + 1,
                        recordUrl: `/${commission.Id}`,
                        Installment: commission.Installment__c,
                        Percent: commission.Percent__c,
                        Due_Type: commission.Due_Type__c,
                        Payment_Date: commission.Payment_Date__c,
                        Active: commission.Active__c,
                        Final_Amount: commission.Final_Amount__c,
                        VAT_Rate: commission.VAT_Rate__c,
                        VAT_Amount: commission.VAT_Amount__c,
                        Invoice_Generated: commission.Invoice_Generated__c
                    };
                });
            } catch (error) {
                console.error('Error loading Comission For Customer:', error + '==' + JSON.stringify(error));
            }
        }
    }

    async loadPaymentTermsBottom() {
        if (this.customerId) {
            try {
                let commissions = await getPaymentTermsBottom({
                    customerId: this.customerId
                });
                this.paymentTermsBottom = commissions.map((commission, index) => {
                    return {
                        ...commission,
                        indexPlusOne: index + 1,
                        recordUrl: `/${commission.Id}`,
                        Installment: commission.Installment__c,
                        Percent: commission.Percent__c,
                        Due_Type: commission.Due_Type__c,
                        Payment_Date: commission.Payment_Date__c,
                        Active: commission.Active__c,
                        Final_Amount: commission.Final_Amount__c,
                        VAT_Rate: commission.VAT_Rate__c,
                        VAT_Amount: commission.VAT_Amount__c,
                        Invoice_Generated: commission.Invoice_Generated__c
                    };
                });
            } catch (error) {
                console.error('Error loading Comission For Customer:', error + '==' + JSON.stringify(error));
            }
        }
    }

    async loadCommissionsForAgency() {
        if (this.agencyId) {
            try {
                let commissions = await getCommissionsForAgency({
                    agencyId: this.agencyId
                });

                this.agencyCommissions = commissions.map((commission, index) => {
                    return {
                        ...commission,
                        indexPlusOne: index + 1,
                        accountUrl: commission.Customer && commission.Customer ?
                            `/${commission.Customer}` : '#',
                        recordUrl: `/${commission.Id}`
                    };
                });
            } catch (error) {
                console.error('Error loading agency commissions:', error);
            }
        }
    }

    handleCommissionChange(event) {
        this.selectedCommissionRecordId = event.target.value;
        this.fetchTaskHistory();

    }
    async fetchTaskHistory() {
        try {
            this.istaskLoading = true;
            const history = await getTaskHistory({
                recordId: this.selectedCommissionRecordId//this.recordId
            });

            if (Array.isArray(history)) {
                this.taskHistory = history.map(task => {
                    // Add CSS class based on status
                    let statusClass = '';
                    if (task.status === 'Completed') {
                        statusClass = 'slds-text-color_success';
                    } else if (task.status === 'Rejected') {
                        statusClass = 'slds-text-color_error';
                    } else if (task.status === 'In Progress') {
                        statusClass = 'slds-text-color_warning';
                    } else {
                        statusClass = 'slds-text-color_weak';
                    }

                    // Format description for display - truncate if too long
                    let truncatedDescription = task.description;
                    if (truncatedDescription && truncatedDescription.length > 100) {
                        truncatedDescription = truncatedDescription.substring(0, 100) + '...';
                    }

                    return {
                        ...task,
                        statusClass,
                        description: truncatedDescription || 'No description'
                    };
                });

                // Check for active tasks
                const activeTask = this.taskHistory.find(task =>
                    task.status !== 'Completed' &&
                    task.canUpdate
                );

                this.activeTaskSubject = activeTask ? activeTask.subject : '';
            } else {
                this.taskHistory = [];
                this.activeTaskSubject = '';
            }
        } catch (error) {
            this.handleError(new Error('Error fetching task history: ' + error.message));
        } finally {
            this.istaskLoading = false;
        }
    }

    // Task action methods
    handleTaskAction(event) {
        const action = event.target.dataset.action;
        this.taskAction = action;
        this.modalHeaderText = `${action} Task`;
        this.taskComments = '';

        // Find the active task
        const activeTask = this.taskHistory.find(task =>
            task.status !== 'Completed' &&
            task.canUpdate
        );

        if (activeTask) {
            this.selectedTaskId = activeTask.taskId;
            this.showTaskModal = true;
        }
    }

    handleCommentsChange(event) {
        this.taskComments = event.target.value;
    }

    handleCloseModal() {
        this.showTaskModal = false;
        this.isSubmitting = false;
    }

    async handleSubmitTask() {
        try {
            // Show the spinner
            this.isSubmitting = true;

            console.log('Submitting task:', {
                taskId: this.selectedTaskId,
                action: this.taskAction,
                comments: this.taskComments
            });

            // Call the apex method
            const result = await updateTaskStatus({
                taskId: this.selectedTaskId,
                action: this.taskAction,
                comments: this.taskComments
            });

            console.log('Result from server:', result);

            // Show a success toast
            this.showToast('Success', 'Task has been ' + this.taskAction.toLowerCase() + ' successfully', 'success');

            // Close the modal
            this.showTaskModal = false;

            // Refresh the task history
            await this.fetchTaskHistory();

        } catch (error) {
            console.error('Error submitting task:', error);
            this.showToast('Error', 'Failed to complete task: ' + (error.message || error), 'error');
        } finally {
            // Hide the spinner
            this.isSubmitting = false;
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
        console.error('Error in Commission Summary:', error);
        this.error = error.message || 'An unexpected error occurred';
        this.isLoading = false;
    }

    handleTabActive(event) {
        this.activeTab = event.target.value;
        let options;
        this.selectedCommissionRecordId = [];
        this.commissionOptions = [];
        if (this.activeTab == 'commission-details') {
            this.commissionOptions.push({ label: this.commissionData.commissionName, value: this.recordId });
        } else if (this.activeTab == 'booking-commissions') {
            options = this.salesBookingCommissions.map(item => ({ label: item.Name, value: item.Id }));
            this.commissionOptions = [...new Set(options.map(item => JSON.stringify(item)))].map(item => JSON.parse(item));

        } else if (this.activeTab == 'customer-commissions') {
            options = this.customerCommissions.map(item => ({ label: item.Name, value: item.Id }));
            this.commissionOptions = [...new Set(options.map(item => JSON.stringify(item)))].map(item => JSON.parse(item));

        }
        if (this.commissionOptions != null && this.commissionOptions.length) {
            this.selectedCommissionRecordId = this.commissionOptions[0].value;
        }
    }

    processCommissionData(result) {
        console.log('processCommissionData called with result:', JSON.stringify(result).substring(0, 200) + '...');

        try {
            // Check if result exists
            if (!result) {
                console.error('Result is undefined or null');
                throw new Error('Result is undefined or null');
            }

            // Extract commission data from result
            console.log('Accessing result.commission');
            const data = result.commission;
            console.log('result.commission exists:', data ? 'Yes' : 'No');

            if (!data) {
                console.error('Commission data is undefined');
                throw new Error('Commission data is undefined');
            }

            console.log('Accessing Sales_Booking__c and Agency__c');
            this.salesBookingId = data.Sales_Booking__c;
            this.agencyId = data.Agency__c;
            this.customerId = data.Customer_Unit__c;
            this.inventoryId = data.Customer_Unit__r?.Inventory__c;
            console.log('SalesBookingId:', this.salesBookingId, 'AgencyId:', this.agencyId);

            // Define ALL helper functions first - Fix for formatCurrency not defined
            console.log('Defining helper functions');

            const formatDate = (dateString) => {
                if (!dateString || dateString === "null" || dateString === "undefined") {
                    return '';
                }

                const date = new Date(dateString);

                if (isNaN(date.getTime()) || date.getFullYear() === 1970) {
                    return '';
                }

                return date.toLocaleDateString('en-GB', { day: '2-digit', month: '2-digit', year: 'numeric' });
            };

            const formatCurrency = (amount) => {
                if (amount === undefined || amount === null) return '';
                return new Intl.NumberFormat('en-AE', {
                    minimumFractionDigits: 2,
                    maximumFractionDigits: 2
                }).format(amount);
            };

            const formatPercentage = (value) => {
                if (value === undefined || value === null) return '';
                return value.toFixed(2);
            };

            const calculateDaysSince = (dateString) => {
                if (!dateString) return '';
                const invoiceDate = new Date(dateString);
                const today = new Date();
                const diffTime = Math.abs(today - invoiceDate);
                return Math.ceil(diffTime / (1000 * 60 * 60 * 24));
            };

            // Extract common data
            console.log('Extracting common data references');
            const salesBooking = data.Sales_Booking__r || {};
            const customerUnit = data.Customer_Unit__r || {};
            const agency = data.Agency__r || {};
            const project = salesBooking.Project__r || {};
            const account = salesBooking.Account__r || {};
            const receipts = result.receipts || [];
            const creditMemoLst = result?.creditMemoLst || [];
            const debitMemoLst = result?.debitMemoLst || [];

            console.log('Accessing result properties');
            console.log('Result properties available:',
                'totalCommissionPaid:', result.totalCommissionPaid ? 'Yes' : 'No',
                'latestInvoiceDate:', result.latestInvoiceDate ? 'Yes' : 'No',
                'commissionPayables:', Array.isArray(result.commissionPayables) ? 'Yes' : 'No',
                'payableByUserIdMap:', result.payableByUserIdMap ? 'Yes' : 'No',
                'payableByAgencyIdMap:', result.payableByAgencyIdMap ? 'Yes' : 'No'
            );

            // Get commission payable maps
            const payableByUserIdMap = result.payableByUserIdMap || {};
            const payableByAgencyIdMap = result.payableByAgencyIdMap || {};
            const paidByUserIdMap = result.paidByUserIdMap || {};
            const paidByAgencyIdMap = result.paidByAgencyIdMap || {};

            // Get base data
            console.log('Getting base data');
            const agentDiscount = salesBooking.Deal_Exception_Request__r?.Commission_as_Discount_Percentage__c || 0;
            const sellingPrice = customerUnit.Selling_Price_Number__c || 0;
            const vatRate = data.VAT_Percentage__c || 0;

            // Calculate basic financial information
            console.log('Calculating financial information');
            const downPaymentAmount = customerUnit.Down_payment_amount__c || 0;
            const downPaymentPercent = sellingPrice > 0 ? (downPaymentAmount / sellingPrice) * 100 : 0;

            //New Changes            
            let collectedAmount = 0;
            let reciptTotal = 0;
            let creditTotal = 0;
            let debitTotal = 0;
            let paidAmount = 0;
            paidAmount = customerUnit.Realise_Collection__c == null ? 0 : customerUnit.Realise_Collection__c;
            let unsecuredAmount = 0;
            let totalCollectionsStatus2 = ['CLEARED', 'REMITTED'];

            receipts.forEach(receipt => {
                //New Changes 
                if (totalCollectionsStatus2.includes(receipt.Oracle_Receipt_Status__c)) {
                    reciptTotal += receipt.Receipt_Amount_Number__c;
                }
                if (receipt.Oracle_Receipt_Status__c == 'REMITTED' && receipt.Mode_of_Payment__c == 'Cheque'
                    && receipt.Cheque_Type__c == 'PDC') {
                    unsecuredAmount += receipt.Receipt_Amount_Number__c;
                }
            });
            //New Changes 
            creditMemoLst.forEach(creditMemo => {
                creditTotal += creditMemo.Credit_Amount_inclusive_vat__c;
            });
            debitMemoLst.forEach(debitMemo => {
                debitTotal += debitMemo.Debit_Amount_Number__c;
            });
            collectedAmount = reciptTotal + creditTotal - debitTotal;


            // Get total paid from Commission Payable records
            console.log('Getting commission payable information');
            const totalCommissionPaid = result.totalCommissionPaid || 0;

            // For fallback values if no specific payable found
            const latestInvoiceDate = formatDate(result.latestInvoiceDate);
            const latestCommissionPayableNumber = result.latestCommissionPayableNumber || '';
            const daysSinceInvoiced = calculateDaysSince(result.latestInvoiceDate);

            // Base processed data with common fields
            let processedData = {
                // Commission details
                commissionName: data.Name || 'N/A',
                commissionLink: '/' + (data.Id || this.recordId),
                // Customer and property details
                customerName: account.Name || 'N/A',
                uae_Residence: account.UAE_Residence__c ? 'Yes ✅' : 'No ❌',
                national_ID: account.Nationality__c,
                country_of_residence: account.Country_of_Residence__c || 'N/A', //added by namira for US-29968
                //national_ID: result.buyerNationality, //US-29968: read from primitive to bypass FLS
                //country_of_residence: result.buyerCountryOfResidence || 'N/A', //US-29968: read from primitive to bypass FLS
                customerNameLink: '/' + (account.Id || 'N/A'),
                project: project.Name || 'N/A',
                property: customerUnit.Name || 'N/A',
                propertyLink: '/' + (customerUnit.Id || ''),
                unitType: customerUnit.Unit_Type__c || 'N/A',
                //unitarea: customerUnit.Internal_Area_Sqft__c, //commented by namira-US-29968
                unitarea: customerUnit.Gross_Area_Sq_Ft__c, //added by namira-US-29968
                relatedSPALink: '/' + (salesBooking.Id || ''),
                relatedSPA: salesBooking.Name || 'N/A',
                bookingDate: formatDate(salesBooking.CreatedDate),
                spaStatus: salesBooking.SPA_Status__c || 'N/A',
                oqoodStatus: salesBooking.Oqood_Status__c || 'N/A',
                premiumCategory: salesBooking.Premium_Category__c || 'N/A',

                // Financial details
                totalSalePrice: formatCurrency(sellingPrice),
                downPaymentPercent: formatPercentage(downPaymentPercent),
                downPaymentAmount: formatCurrency(downPaymentAmount),
                totalCollections: `${formatCurrency(collectedAmount)} | ${formatPercentage(collectedAmount / sellingPrice * 100)}%`,
                amountReceived: `${formatCurrency(paidAmount)} | ${formatPercentage(paidAmount / sellingPrice * 100)}%`,
                unsecuredCollections: `${formatCurrency(unsecuredAmount)} | ${formatPercentage(unsecuredAmount / sellingPrice * 100)}%`,

                // Dates
                dpCompletedDate: formatDate(salesBooking.DP_Paid_Date__c),

                spaSignedByClientDate: formatDate(salesBooking.SPA_Signed_by_Buyer_Date__c),
                fullyExecutedSPADate: formatDate(salesBooking.SPA_Signed_by_Final_Authority_Date__c),

                // Commission Eligibility calculations
                commissionEligibility10Percent: formatCurrency(sellingPrice * 0.10),
                commissionEligibility15Percent: formatCurrency(sellingPrice * 0.15),
                oqoodAndAdmin: `${formatCurrency(sellingPrice * 0.04)} | ${formatCurrency(4200)}`,
                total10Percent: formatCurrency((sellingPrice * 0.10) + (sellingPrice * 0.04) + 4200),
                total15Percent: formatCurrency((sellingPrice * 0.15) + (sellingPrice * 0.04) + 4200),

                // Access calculations
                amountReceivedWRT10: `${formatCurrency(paidAmount)} | ${formatPercentage(paidAmount / ((sellingPrice * 0.10) + (sellingPrice * 0.04) + 4200) * 100)}%`,
                amountReceivedWRT15: `${formatCurrency(paidAmount)} | ${formatPercentage(paidAmount / ((sellingPrice * 0.15) + (sellingPrice * 0.04) + 4200) * 100)}%`,
                accessShort10: formatCurrency(paidAmount - ((sellingPrice * 0.10) + (sellingPrice * 0.04) + 4200)),
                accessShort15: formatCurrency(paidAmount - ((sellingPrice * 0.15) + (sellingPrice * 0.04) + 4200)),
                isAccess10: paidAmount > ((sellingPrice * 0.10) + (sellingPrice * 0.04) + 4200),
                isAccess15: paidAmount > ((sellingPrice * 0.15) + (sellingPrice * 0.04) + 4200)
            };

            // ======== PREPARE COMMISSION ROLES ========
            console.log('Processing commission roles');

            // Define all role existence flags at the beginning
            const hasAgency = !!data.Agency__c;
            const hasPC = !!data.Prop_Consultant__c;
            const hasVP = !!data.Sales_VP__c;
            const hasDirector = !!data.Sales_Director_User__c;
            console.log('data.Property_Consultant_2__c==' + data.Property_Consultant_2__c);
            const hasPC2 = !!data.Property_Consultant_2__c;
            const hasVP2 = !!data.VP_of_Sales_2__c;
            const hasDirector2 = !!data.Sales_Director_2__c;
            console.log('data.Property_Consultant_3__c==' + data.Property_Consultant_3__c);
            const hasPC3 = !!data.Property_Consultant_3__c;
            const hasVP3 = !!data.Sales_VP_3__c;
            const hasDirector3 = !!data.Sales_Director_3__c;

            const hasCSO = !!data.Chief_Sales_Officer__c;

            // 1. Agency Commission
            console.log('Processing Agency commission');
            if (hasAgency) {
                console.log('Agency commission exists');
                const agencyCommissionPercent = data.Broker_Commission_Percent__c + agentDiscount || 0;
                const agencyNetCommissionPercent = data.Broker_Commission_Percent__c;
                const agencyCommissionAmount = sellingPrice * (agencyNetCommissionPercent / 100);
                const agencyVatAmount = agencyCommissionAmount * (vatRate / 100);
                const agencyCommissionWithVAT = agencyCommissionAmount + agencyVatAmount;

                // Find the commission payable for this agency
                const agencyId = data.Agency__c;
                const agencyPayable = payableByAgencyIdMap[agencyId];

                // Get agency payment from paidByAgencyIdMap if available, otherwise estimate
                const agencyPaid = paidByAgencyIdMap[agencyId] || 0;
                // FIX: Add null check for agencyPayable before accessing its properties
                const agencyBalance = agencyPayable ?
                    (agencyPayable.Broker_Commission_Amount_With_VAT__c - agencyPaid) :
                    (agencyCommissionWithVAT - agencyPaid);

                console.log('agencyPayable==' + agencyPayable);
                processedData.showAgencyCommission = true;
                let agencyCommissionlatestInvoiceDate = data.Supplier_Invoice_Date__c ? formatDate(data.Supplier_Invoice_Date__c) : '';
                processedData.agencyCommission = {
                    name: agency.Name || 'N/A',
                    commissionType: 'External',
                    commissionPercent: formatPercentage(agencyCommissionPercent),
                    agentDiscount: formatPercentage(agentDiscount),
                    netCommissionPercent: formatPercentage(agencyNetCommissionPercent),
                    totalCommissionAmount: formatCurrency(agencyCommissionAmount),
                    vatRate: vatRate,
                    vatAmount: formatCurrency(agencyVatAmount),
                    totalCommissionAmountWithVAT: formatCurrency(agencyCommissionWithVAT),
                    commissionPaidPercent: formatPercentage(agencyPaid / sellingPrice * 100),
                    unpaidCommissionPercent: formatPercentage(agencyBalance / sellingPrice * 100),
                    // Use the specific payable's invoice date
                    latestInvoiceDate: agencyCommissionlatestInvoiceDate,//agencyPayable ? formatDate(agencyPayable.CreatedDate) : '',
                    invoiceAmount: agencyPayable ? formatCurrency(agencyPayable.Broker_Commission_Amount_With_VAT__c) : formatCurrency(agencyCommissionWithVAT),
                    totalCommissionPaid: formatCurrency(agencyPaid),
                    balanceCommission: formatCurrency(agencyBalance),
                    // Commission payable specific fields - use the specific payable
                    commissionPayableAdviseNumber: agencyPayable ? agencyPayable.Name : '',
                    commissionPayableAdviseStatus: agencyPayable ? agencyPayable.Status__c : 'Pending',
                    commissionPayableAdviseAmount: agencyPayable ? formatCurrency(agencyPayable.Broker_Commission_Amount_With_VAT__c) : formatCurrency(agencyCommissionWithVAT),
                    commissionPayableAdviseDate: agencyPayable ? formatDate(agencyPayable.CreatedDate) : '',
                    commissionPayableAdviseUrl: agencyPayable ? '/' + agencyPayable.Id : ''
                };
            } else {
                processedData.showAgencyCommission = false;
            }

            // 2. Property Consultant Commission
            console.log('Processing PC commission');
            if (hasPC) {
                console.log('PC commission exists');
                const pcCommissionPercent = data.Property_Consultant__c || 0;
                const pcCommissionAmount = data.PC_Commission__c || 0;
                const pcVatAmount = pcCommissionAmount * (vatRate / 100);
                const pcCommissionWithVAT = pcCommissionAmount;

                // Find the commission payable for this user
                const pcUserId = data.Prop_Consultant__c;
                const pcPayable = payableByUserIdMap[pcUserId];

                // Get PC payment from paidByUserIdMap if available, otherwise estimate
                const pcPaid = paidByUserIdMap[pcUserId] || 0;
                const pcBalance = pcCommissionAmount - pcPaid;
                console.log('pcPayable==' + JSON.stringify(pcPayable));
                processedData.hasPC = true;
                processedData.pcCommission = {
                    name: data.Prop_Consultant__r?.Name || 'N/A',
                    commissionPercent: formatPercentage(pcCommissionAmount / sellingPrice * 100),
                    commissionType: 'Internal',
                    commissionPerSellingPrice: formatPercentage(pcCommissionAmount / sellingPrice * 100),
                    agentDiscount: formatPercentage(0), // Internal roles don't have discounts typically
                    netCommissionPercent: formatPercentage(pcCommissionAmount / sellingPrice * 100),
                    totalCommissionAmount: formatCurrency(pcCommissionAmount),
                    vatRate: formatPercentage(0),
                    vatAmount: '',// formatCurrency(pcVatAmount)
                    totalCommissionAmountWithVAT: formatCurrency(pcCommissionWithVAT),
                    commissionPaidPercent: formatPercentage(pcPaid / sellingPrice * 100),
                    unpaidCommissionPercent: formatPercentage(pcBalance / sellingPrice * 100),
                    // Use the specific payable's invoice date
                    latestInvoiceDate: pcPayable ? formatDate(pcPayable.CreatedDate) : '',
                    invoiceAmount: pcPayable ? formatCurrency(pcPayable.Broker_Commission_Amount_With_VAT__c) : formatCurrency(pcCommissionWithVAT),
                    totalCommissionPaid: formatCurrency(pcPaid),
                    balanceCommission: formatCurrency(pcBalance),
                    // Commission payable specific fields - use the specific payable
                    commissionPayableAdviseNumber: pcPayable ? pcPayable.Name : '',
                    commissionPayableAdviseStatus: pcPayable ? pcPayable.Status__c : 'Pending',
                    commissionPayableAdviseAmount: pcPayable ? formatCurrency(pcPayable.Broker_Commission_Amount_With_VAT__c) : '',
                    commissionPayableAdviseDate: pcPayable ? formatDate(pcPayable.CreatedDate) : '',
                    commissionPayableAdviseUrl: pcPayable ? '/' + pcPayable.Id : '',
                    Resignation_Date: data.Prop_Consultant__r.Resignation_Date__c != null ? data.Prop_Consultant__r.Resignation_Date__c : '',
                    Notification_Date: data.Prop_Consultant__r.Notification_Date__c != null ? data.Prop_Consultant__r.Notification_Date__c : '',
                    Termination_Date: data.Prop_Consultant__r.Termination_Date__c != null ? data.Prop_Consultant__r.Termination_Date__c : '',
                    Resignation_Notification_Date: data.Prop_Consultant__r.Resignation_Notification_Date__c != null ? data.Prop_Consultant__r.Resignation_Notification_Date__c : ''

                };
            } else {
                processedData.hasPC = false;
            }

            // 3. VP of Sales Commission
            console.log('Processing VP commission');
            if (hasVP) {
                console.log('VP commission exists');
                const vpCommissionPercent = data.VP_of_Sales__c || 0;
                const vpCommissionAmount = data.VP_of_Sales_Amount__c || 0;
                const vpVatAmount = vpCommissionAmount * (vatRate / 100);
                const vpCommissionWithVAT = vpCommissionAmount + vpVatAmount;

                // Find the commission payable for this user
                const vpUserId = data.Sales_VP__c;
                const vpPayable = payableByUserIdMap[vpUserId];

                // Get VP payment from paidByUserIdMap if available, otherwise estimate
                const vpPaid = paidByUserIdMap[vpUserId] || 0;
                const vpBalance = vpCommissionAmount - vpPaid;

                processedData.hasVP = true;
                processedData.vpCommission = {
                    name: data.Sales_VP__r?.Name || 'N/A',
                    commissionType: 'Internal',
                    commissionPercent: formatPercentage(vpCommissionAmount / sellingPrice * 100),
                    agentDiscount: formatPercentage(0),
                    netCommissionPercent: formatPercentage(vpCommissionAmount / sellingPrice * 100),
                    totalCommissionAmount: formatCurrency(vpCommissionAmount),
                    vatRate: vatRate,
                    vatAmount: formatCurrency(vpVatAmount),
                    totalCommissionAmountWithVAT: formatCurrency(vpCommissionWithVAT),
                    commissionPaidPercent: formatPercentage(vpPaid / sellingPrice * 100),
                    unpaidCommissionPercent: formatPercentage(vpBalance / sellingPrice * 100),
                    // Use the specific payable's invoice date
                    latestInvoiceDate: vpPayable ? formatDate(vpPayable.CreatedDate) : '',
                    invoiceAmount: vpPayable ? formatCurrency(vpPayable.Broker_Commission_Amount_With_VAT__c) : formatCurrency(vpCommissionWithVAT),
                    totalCommissionPaid: formatCurrency(vpPaid),
                    balanceCommission: formatCurrency(vpBalance),
                    // Commission payable specific fields - use the specific payable
                    commissionPayableAdviseNumber: vpPayable ? vpPayable.Name : '',
                    commissionPayableAdviseStatus: vpPayable ? vpPayable.Status__c : 'Pending',
                    commissionPayableAdviseAmount: vpPayable ? formatCurrency(vpPayable.Broker_Commission_Amount_With_VAT__c) : '',
                    commissionPayableAdviseDate: vpPayable ? formatDate(vpPayable.CreatedDate) : '',
                    commissionPayableAdviseUrl: vpPayable ? '/' + vpPayable.Id : '',
                    Resignation_Date: data.Sales_VP__r.Resignation_Date__c != null ? data.Sales_VP__r.Resignation_Date__c : '',
                    Notification_Date: data.Sales_VP__r.Notification_Date__c != null ? data.Sales_VP__r.Notification_Date__c : '',
                    Termination_Date: data.Sales_VP__r.Termination_Date__c != null ? data.Sales_VP__r.Termination_Date__c : '',
                    Resignation_Notification_Date: data.Sales_VP__r.Resignation_Notification_Date__c != null ? data.Sales_VP__r.Resignation_Notification_Date__c : ''
                };
            } else {
                processedData.hasVP = false;
            }

            // 4. Sales Director Commission
            console.log('Processing Director commission');
            if (hasDirector) {
                console.log('Director commission exists');
                const directorCommissionPercent = 0;
                const directorCommissionAmount = data.Sales_Director_Amount__c || 0;
                const directorVatAmount = directorCommissionAmount * (vatRate / 100);
                const directorCommissionWithVAT = directorCommissionAmount + directorVatAmount;

                // Find the commission payable for this user
                const directorUserId = data.Sales_Director_User__c;
                const directorPayable = payableByUserIdMap[directorUserId];

                // Get Director payment from paidByUserIdMap if available, otherwise estimate
                const directorPaid = paidByUserIdMap[directorUserId] || 0;
                const directorBalance = directorCommissionAmount - directorPaid;

                processedData.hasDirector = true;
                processedData.directorCommission = {
                    name: data.Sales_Director_User__r?.Name || 'N/A',
                    commissionType: 'Internal',
                    commissionPercent: formatPercentage(directorCommissionAmount / sellingPrice * 100),
                    agentDiscount: formatPercentage(0),
                    netCommissionPercent: formatPercentage(directorCommissionAmount / sellingPrice * 100),
                    totalCommissionAmount: formatCurrency(directorCommissionAmount),
                    vatRate: vatRate,
                    vatAmount: formatCurrency(directorVatAmount),
                    totalCommissionAmountWithVAT: formatCurrency(directorCommissionWithVAT),
                    commissionPaidPercent: formatPercentage(directorPaid / sellingPrice * 100),
                    unpaidCommissionPercent: formatPercentage(directorBalance / sellingPrice * 100),
                    // Use the specific payable's invoice date
                    latestInvoiceDate: directorPayable ? formatDate(directorPayable.CreatedDate) : '',
                    invoiceAmount: directorPayable ? formatCurrency(directorPayable.Broker_Commission_Amount_With_VAT__c) : '',
                    totalCommissionPaid: formatCurrency(directorPaid),
                    balanceCommission: formatCurrency(directorBalance),
                    // Commission payable specific fields - use the specific payable
                    commissionPayableAdviseNumber: directorPayable ? directorPayable.Name : '',
                    commissionPayableAdviseStatus: directorPayable ? directorPayable.Status__c : 'Pending',
                    commissionPayableAdviseAmount: directorPayable ? formatCurrency(directorPayable.Broker_Commission_Amount_With_VAT__c) : '',
                    commissionPayableAdviseDate: directorPayable ? formatDate(directorPayable.CreatedDate) : '',
                    commissionPayableAdviseUrl: directorPayable ? '/' + directorPayable.Id : '',
                    Resignation_Date: data.Sales_Director_User__r.Resignation_Date__c != null ? data.Sales_Director_User__r.Resignation_Date__c : '',
                    Notification_Date: data.Sales_Director_User__r.Notification_Date__c != null ? data.Sales_Director_User__r.Notification_Date__c : '',
                    Termination_Date: data.Sales_Director_User__r.Termination_Date__c != null ? data.Sales_Director_User__r.Termination_Date__c : '',
                    Resignation_Notification_Date: data.Sales_Director_User__r.Resignation_Notification_Date__c != null ? data.Sales_Director_User__r.Resignation_Notification_Date__c : ''
                };
            } else {
                processedData.hasDirector = false;
            }

            // 5. Property Consultant 2 Commission
            console.log('Processing PC2 commission');
            if (hasPC2) {
                console.log('PC2 commission exists');
                const pc2CommissionPercent = 0;
                const pc2CommissionAmount = data.Property_Consultant_2_Amount__c || 0;
                const pc2VatAmount = pc2CommissionAmount * (vatRate / 100);
                const pc2CommissionWithVAT = pc2CommissionAmount + pc2VatAmount;

                // Find the commission payable for this user
                const pc2UserId = data.Property_Consultant_2__c;
                const pc2Payable = payableByUserIdMap[pc2UserId];
                console.log('pc2Payable==' + JSON.stringify(pc2Payable));
                // Get PC2 payment from paidByUserIdMap if available, otherwise estimate
                const pc2Paid = paidByUserIdMap[pc2UserId] || 0;
                const pc2Balance = pc2CommissionAmount - pc2Paid;

                processedData.hasPC2 = true;
                processedData.pc2Commission = {
                    name: data.Property_Consultant_2__r?.Name || 'N/A',
                    commissionType: 'Internal',
                    commissionPercent: formatPercentage(pc2CommissionAmount / sellingPrice * 100),
                    agentDiscount: formatPercentage(0),
                    netCommissionPercent: formatPercentage(pc2CommissionAmount / sellingPrice * 100),
                    totalCommissionAmount: formatCurrency(pc2CommissionAmount),
                    vatRate: vatRate,
                    vatAmount: formatCurrency(pc2VatAmount),
                    totalCommissionAmountWithVAT: formatCurrency(pc2CommissionWithVAT),
                    commissionPaidPercent: formatPercentage(pc2Paid / sellingPrice * 100),
                    unpaidCommissionPercent: formatPercentage(pc2Balance / sellingPrice * 100),
                    // Use the specific payable's invoice date
                    latestInvoiceDate: pc2Payable ? formatDate(pc2Payable.CreatedDate) : '',
                    invoiceAmount: pc2Payable ? formatCurrency(pc2Payable.Broker_Commission_Amount_With_VAT__c) : '',
                    totalCommissionPaid: formatCurrency(pc2Paid),
                    balanceCommission: formatCurrency(pc2Balance),
                    // Commission payable specific fields - use the specific payable
                    commissionPayableAdviseNumber: pc2Payable ? pc2Payable.Name : '',
                    commissionPayableAdviseStatus: pc2Payable ? pc2Payable.Status__c : 'Pending',
                    commissionPayableAdviseAmount: pc2Payable ? formatCurrency(pc2Payable.Broker_Commission_Amount_With_VAT__c) : '',
                    commissionPayableAdviseDate: pc2Payable ? formatDate(pc2Payable.CreatedDate) : '',
                    commissionPayableAdviseUrl: pc2Payable ? '/' + pc2Payable.Id : '',
                    Resignation_Date: data.Property_Consultant_2__r.Resignation_Date__c != null ? data.Property_Consultant_2__r.Resignation_Date__c : '',
                    Notification_Date: data.Property_Consultant_2__r.Notification_Date__c != null ? data.Property_Consultant_2__r.Notification_Date__c : '',
                    Termination_Date: data.Property_Consultant_2__r.Termination_Date__c != null ? data.Property_Consultant_2__r.Termination_Date__c : '',
                    Resignation_Notification_Date: data.Property_Consultant_2__r.Resignation_Notification_Date__c != null ? data.Property_Consultant_2__r.Resignation_Notification_Date__c : ''
                };
            } else {
                processedData.hasPC2 = false;
            }

            // 6. VP of Sales 2 Commission
            console.log('Processing VP2 commission');
            if (hasVP2) {
                console.log('VP2 commission exists');
                const vp2CommissionPercent = 0;
                const vp2CommissionAmount = data.VP_of_Sales2_Amount__c || 0;
                const vp2VatAmount = vp2CommissionAmount * (vatRate / 100);
                const vp2CommissionWithVAT = vp2CommissionAmount + vp2VatAmount;

                // Find the commission payable for this user
                const vp2UserId = data.VP_of_Sales_2__c;
                const vp2Payable = payableByUserIdMap[vp2UserId];

                // Get VP2 payment from paidByUserIdMap if available, otherwise estimate
                const vp2Paid = paidByUserIdMap[vp2UserId] || 0;
                const vp2Balance = vp2CommissionAmount - vp2Paid;

                processedData.hasVP2 = true;
                processedData.vp2Commission = {
                    name: data.VP_of_Sales_2__r?.Name || 'N/A',
                    commissionType: 'Internal',
                    commissionPercent: formatPercentage(vp2CommissionAmount / sellingPrice * 100),
                    agentDiscount: formatPercentage(0),
                    netCommissionPercent: formatPercentage(vp2CommissionAmount / sellingPrice * 100),
                    totalCommissionAmount: formatCurrency(vp2CommissionAmount),
                    vatRate: vatRate,
                    vatAmount: formatCurrency(vp2VatAmount),
                    totalCommissionAmountWithVAT: formatCurrency(vp2CommissionWithVAT),
                    commissionPaidPercent: formatPercentage(vp2Paid / sellingPrice * 100),
                    unpaidCommissionPercent: formatPercentage(vp2Balance / sellingPrice * 100),
                    // Use the specific payable's invoice date
                    latestInvoiceDate: vp2Payable ? formatDate(vp2Payable.CreatedDate) : '',
                    invoiceAmount: vp2Payable ? formatCurrency(vp2Payable.Broker_Commission_Amount_With_VAT__c) : formatCurrency(vp2CommissionWithVAT),
                    totalCommissionPaid: formatCurrency(vp2Paid),
                    balanceCommission: formatCurrency(vp2Balance),
                    // Commission payable specific fields - use the specific payable
                    commissionPayableAdviseNumber: vp2Payable ? vp2Payable.Name : '',
                    commissionPayableAdviseStatus: vp2Payable ? vp2Payable.Status__c : 'Pending',
                    commissionPayableAdviseAmount: vp2Payable ? formatCurrency(vp2Payable.Broker_Commission_Amount_With_VAT__c) : '',
                    commissionPayableAdviseDate: vp2Payable ? formatDate(vp2Payable.CreatedDate) : '',
                    commissionPayableAdviseUrl: vp2Payable ? '/' + vp2Payable.Id : '',
                    Resignation_Date: data.VP_of_Sales_2__r.Resignation_Date__c != null ? data.VP_of_Sales_2__r.Resignation_Date__c : '',
                    Notification_Date: data.VP_of_Sales_2__r.Notification_Date__c != null ? data.VP_of_Sales_2__r.Notification_Date__c : '',
                    Termination_Date: data.VP_of_Sales_2__r.Termination_Date__c != null ? data.VP_of_Sales_2__r.Termination_Date__c : '',
                    Resignation_Notification_Date: data.VP_of_Sales_2__r.Resignation_Notification_Date__c != null ? data.VP_of_Sales_2__r.Resignation_Notification_Date__c : ''
                };
            } else {
                processedData.hasVP2 = false;
            }

            // 7. Sales Director 2 Commission
            console.log('Processing Director2 commission');
            if (hasDirector2) {
                console.log('Director2 commission exists');
                const director2CommissionPercent = 0;
                const director2CommissionAmount = data.Sales_Director_2_Amount__c || 0;
                const director2VatAmount = director2CommissionAmount * (vatRate / 100);
                const director2CommissionWithVAT = director2CommissionAmount + director2VatAmount;

                // Find the commission payable for this user
                const director2UserId = data.Sales_Director_2__c;
                const director2Payable = payableByUserIdMap[director2UserId];

                // Get Director2 payment from paidByUserIdMap if available, otherwise estimate
                const director2Paid = paidByUserIdMap[director2UserId] || 0;
                const director2Balance = director2CommissionAmount - director2Paid;

                processedData.hasDirector2 = true;
                processedData.director2Commission = {
                    name: data.Sales_Director_2__r?.Name || 'N/A',
                    commissionType: 'Internal',
                    commissionPercent: formatPercentage(director2CommissionAmount / sellingPrice * 100),
                    agentDiscount: formatPercentage(0),
                    netCommissionPercent: formatPercentage(director2CommissionAmount / sellingPrice * 100),
                    totalCommissionAmount: formatCurrency(director2CommissionAmount),
                    vatRate: vatRate,
                    vatAmount: formatCurrency(director2VatAmount),
                    totalCommissionAmountWithVAT: formatCurrency(director2CommissionWithVAT),
                    commissionPaidPercent: formatPercentage(director2Paid / sellingPrice * 100),
                    unpaidCommissionPercent: formatPercentage(director2Balance / sellingPrice * 100),
                    // Use the specific payable's invoice date
                    latestInvoiceDate: director2Payable ? formatDate(director2Payable.CreatedDate) : '',
                    invoiceAmount: director2Payable ? formatCurrency(director2Payable.Broker_Commission_Amount_With_VAT__c) : formatCurrency(director2CommissionWithVAT),
                    totalCommissionPaid: formatCurrency(director2Paid),
                    balanceCommission: formatCurrency(director2Balance),
                    // Commission payable specific fields - use the specific payable
                    commissionPayableAdviseNumber: director2Payable ? director2Payable.Name : '',
                    commissionPayableAdviseStatus: director2Payable ? director2Payable.Status__c : 'Pending',
                    commissionPayableAdviseAmount: director2Payable ? formatCurrency(director2Payable.Broker_Commission_Amount_With_VAT__c) : '',
                    commissionPayableAdviseDate: director2Payable ? formatDate(director2Payable.CreatedDate) : '',
                    commissionPayableAdviseUrl: director2Payable ? '/' + director2Payable.Id : '',
                    Resignation_Date: data.Sales_Director_2__r.Resignation_Date__c != null ? data.Sales_Director_2__r.Resignation_Date__c : '',
                    Notification_Date: data.Sales_Director_2__r.Notification_Date__c != null ? data.Sales_Director_2__r.Notification_Date__c : '',
                    Termination_Date: data.Sales_Director_2__r.Termination_Date__c != null ? data.Sales_Director_2__r.Termination_Date__c : '',
                    Resignation_Notification_Date: data.Sales_Director_2__r.Resignation_Notification_Date__c != null ? data.Sales_Director_2__r.Resignation_Notification_Date__c : ''
                };
            } else {
                processedData.hasDirector2 = false;
            }

            // 8. Property Consultant 3 Commission
            console.log('Processing PC3 commission');
            if (hasPC3) {
                console.log('PC3 commission exists');
                const pc3CommissionPercent = 0;
                const pc3CommissionAmount = data.Property_Consultant_3_Amount__c || 0;
                const pc3VatAmount = pc3CommissionAmount * (vatRate / 100);
                const pc3CommissionWithVAT = pc3CommissionAmount + pc3VatAmount;

                // Find the commission payable for this user
                const pc3UserId = data.Property_Consultant_3__c;
                const pc3Payable = payableByUserIdMap[pc3UserId];

                // Get PC3 payment from paidByUserIdMap if available, otherwise estimate
                const pc3Paid = paidByUserIdMap[pc3UserId] || 0;
                const pc3Balance = pc3CommissionAmount - pc3Paid;

                processedData.hasPC3 = true;
                processedData.pc3Commission = {
                    name: data.Property_Consultant_3__r?.Name || 'N/A',
                    commissionType: 'Internal',
                    commissionPercent: formatPercentage(pc3CommissionAmount / sellingPrice * 100),
                    agentDiscount: formatPercentage(0),
                    netCommissionPercent: formatPercentage(pc3CommissionAmount / sellingPrice * 100),
                    totalCommissionAmount: formatCurrency(pc3CommissionAmount),
                    vatRate: vatRate,
                    vatAmount: formatCurrency(pc3VatAmount),
                    totalCommissionAmountWithVAT: formatCurrency(pc3CommissionWithVAT),
                    commissionPaidPercent: formatPercentage(pc3Paid / sellingPrice * 100),
                    unpaidCommissionPercent: formatPercentage(pc3Balance / sellingPrice * 100),
                    // Use the specific payable's invoice date
                    latestInvoiceDate: pc3Payable ? formatDate(pc3Payable.CreatedDate) : '',
                    invoiceAmount: pc3Payable ? formatCurrency(pc3Payable.Broker_Commission_Amount_With_VAT__c) : formatCurrency(pc3CommissionWithVAT),
                    totalCommissionPaid: formatCurrency(pc3Paid),
                    balanceCommission: formatCurrency(pc3Balance),
                    // Commission payable specific fields - use the specific payable
                    commissionPayableAdviseNumber: pc3Payable ? pc3Payable.Name : '',
                    commissionPayableAdviseStatus: pc3Payable ? pc3Payable.Status__c : 'Pending',
                    commissionPayableAdviseAmount: pc3Payable ? formatCurrency(pc3Payable.Broker_Commission_Amount_With_VAT__c) : '',
                    commissionPayableAdviseDate: pc3Payable ? formatDate(pc3Payable.CreatedDate) : '',
                    commissionPayableAdviseUrl: pc3Payable ? '/' + pc3Payable.Id : '',
                    Resignation_Date: data.Property_Consultant_3__r.Resignation_Date__c != null ? data.Property_Consultant_3__r.Resignation_Date__c : '',
                    Notification_Date: data.Property_Consultant_3__r.Notification_Date__c != null ? data.Property_Consultant_3__r.Notification_Date__c : '',
                    Termination_Date: data.Property_Consultant_3__r.Termination_Date__c != null ? data.Property_Consultant_3__r.Termination_Date__c : '',
                    Resignation_Notification_Date: data.Property_Consultant_3__r.Resignation_Notification_Date__c != null ? data.Property_Consultant_3__r.Resignation_Notification_Date__c : ''
                };
            } else {
                processedData.hasPC3 = false;
            }

            // 9. VP of Sales 3 Commission
            console.log('Processing VP3 commission');
            if (hasVP3) {
                console.log('VP3 commission exists');
                const vp3CommissionPercent = 0;
                const vp3CommissionAmount = data.Sales_VP_3_Amount__c || 0;
                const vp3VatAmount = vp3CommissionAmount * (vatRate / 100);
                const vp3CommissionWithVAT = vp3CommissionAmount + vp3VatAmount;

                // Find the commission payable for this user
                const vp3UserId = data.Sales_VP_3__c;
                const vp3Payable = payableByUserIdMap[vp3UserId];

                // Get VP3 payment from paidByUserIdMap if available, otherwise estimate
                const vp3Paid = paidByUserIdMap[vp3UserId] || 0;
                const vp3Balance = vp3CommissionAmount - vp3Paid;

                processedData.hasVP3 = true;
                processedData.vp3Commission = {
                    name: data.Sales_VP_3__r?.Name || 'N/A',
                    commissionType: 'Internal',
                    commissionPercent: formatPercentage(vp3CommissionWithVAT / sellingPrice * 100),
                    agentDiscount: formatPercentage(0),
                    netCommissionPercent: formatPercentage(vp3CommissionWithVAT / sellingPrice * 100),
                    totalCommissionAmount: formatCurrency(vp3CommissionAmount),
                    vatRate: vatRate,
                    vatAmount: formatCurrency(vp3VatAmount),
                    totalCommissionAmountWithVAT: formatCurrency(vp3CommissionWithVAT),
                    commissionPaidPercent: formatPercentage(vp3Paid / sellingPrice * 100),
                    unpaidCommissionPercent: formatPercentage(vp3Balance / sellingPrice * 100),
                    // Use the specific payable's invoice date
                    latestInvoiceDate: vp3Payable ? formatDate(vp3Payable.CreatedDate) : '',
                    invoiceAmount: vp3Payable ? formatCurrency(vp3Payable.Broker_Commission_Amount_With_VAT__c) : formatCurrency(vp3CommissionWithVAT),
                    totalCommissionPaid: formatCurrency(vp3Paid),
                    balanceCommission: formatCurrency(vp3Balance),
                    // Commission payable specific fields - use the specific payable
                    commissionPayableAdviseNumber: vp3Payable ? vp3Payable.Name : '',
                    commissionPayableAdviseStatus: vp3Payable ? vp3Payable.Status__c : 'Pending',
                    commissionPayableAdviseAmount: vp3Payable ? formatCurrency(vp3Payable.Broker_Commission_Amount_With_VAT__c) : formatCurrency(vp3CommissionWithVAT),
                    commissionPayableAdviseDate: vp3Payable ? formatDate(vp3Payable.CreatedDate) : '',
                    commissionPayableAdviseUrl: vp3Payable ? '/' + vp3Payable.Id : '',
                    Resignation_Date: data.Sales_VP_3__r.Resignation_Date__c != null ? data.Sales_VP_3__r.Resignation_Date__c : '',
                    Notification_Date: data.Sales_VP_3__r.Notification_Date__c != null ? data.Sales_VP_3__r.Notification_Date__c : '',
                    Termination_Date: data.Sales_VP_3__r.Termination_Date__c != null ? data.Sales_VP_3__r.Termination_Date__c : '',
                    Resignation_Notification_Date: data.Sales_VP_3__r.Resignation_Notification_Date__c != null ? data.Sales_VP_3__r.Resignation_Notification_Date__c : ''
                };
            } else {
                processedData.hasVP3 = false;
            }

            // 10. Sales Director 3 Commission
            console.log('Processing Director3 commission');
            if (hasDirector3) {
                console.log('Director3 commission exists');
                const director3CommissionPercent = 0;
                // const director3CommissionPercent = data.Sales_Director_3__c || 0;
                const director3CommissionAmount = data.Sales_Director_3_Amount__c || 0;
                const director3VatAmount = director3CommissionAmount * (vatRate / 100);
                const director3CommissionWithVAT = director3CommissionAmount + director3VatAmount;

                // Find the commission payable for this user
                const director3UserId = data.Sales_Director_3__c;
                const director3Payable = payableByUserIdMap[director3UserId];

                // Get Director3 payment from paidByUserIdMap if available, otherwise estimate
                const director3Paid = paidByUserIdMap[director3UserId] || 0;
                const director3Balance = director3CommissionAmount - director3Paid;

                processedData.hasDirector3 = true;
                processedData.director3Commission = {
                    name: data.Sales_Director_3__r?.Name || 'N/A',
                    commissionType: 'Internal',
                    commissionPercent: formatPercentage(director3CommissionAmount / sellingPrice * 100),
                    agentDiscount: formatPercentage(0),
                    netCommissionPercent: formatPercentage(director3CommissionAmount / sellingPrice * 100),
                    totalCommissionAmount: formatCurrency(director3CommissionAmount),
                    vatRate: vatRate,
                    vatAmount: formatCurrency(director3VatAmount),
                    totalCommissionAmountWithVAT: formatCurrency(director3CommissionWithVAT),
                    commissionPaidPercent: formatPercentage(director3Paid / sellingPrice * 100),
                    unpaidCommissionPercent: formatPercentage(director3Balance / sellingPrice * 100),
                    // Use the specific payable's invoice date
                    latestInvoiceDate: director3Payable ? formatDate(director3Payable.CreatedDate) : '',
                    invoiceAmount: director3Payable ? formatCurrency(director3Payable.Broker_Commission_Amount_With_VAT__c) : formatCurrency(director3CommissionWithVAT),
                    totalCommissionPaid: formatCurrency(director3Paid),
                    balanceCommission: formatCurrency(director3Balance),
                    // Commission payable specific fields - use the specific payable
                    commissionPayableAdviseNumber: director3Payable ? director3Payable.Name : '',
                    commissionPayableAdviseStatus: director3Payable ? director3Payable.Status__c : 'Pending',
                    commissionPayableAdviseAmount: director3Payable ? formatCurrency(director3Payable.Broker_Commission_Amount_With_VAT__c) : formatCurrency(director3CommissionWithVAT),
                    commissionPayableAdviseDate: director3Payable ? formatDate(director3Payable.CreatedDate) : '',
                    commissionPayableAdviseUrl: director3Payable ? '/' + director3Payable.Id : '',
                    Resignation_Date: data.Sales_Director_3__r.Resignation_Date__c != null ? data.Sales_Director_3__r.Resignation_Date__c : '',
                    Notification_Date: data.Sales_Director_3__r.Notification_Date__c != null ? data.Sales_Director_3__r.Notification_Date__c : '',
                    Termination_Date: data.Sales_Director_3__r.Termination_Date__c != null ? data.Sales_Director_3__r.Termination_Date__c : '',
                    Resignation_Notification_Date: data.Sales_Director_3__r.Resignation_Notification_Date__c != null ? data.Sales_Director_3__r.Resignation_Notification_Date__c : ''
                };
            } else {
                processedData.hasDirector3 = false;
            }

            // 11. CSO Commission
            console.log('Processing CSO commission');
            if (hasCSO) {
                const csoCommissionPercent = data.CSO_Commission__c || 0;
                const csoCommissionAmount = data.CSO_Commission_Amount__c || 0;
                const csoVatAmount = csoCommissionAmount * (vatRate / 100);
                const csoCommissionWithVAT = csoCommissionAmount + csoVatAmount;

                // Find the commission payable for this user
                const csoUserId = data.Chief_Sales_Officer__c;
                const csoPayable = payableByUserIdMap[csoUserId];

                // Get CSO payment from paidByUserIdMap if available, otherwise estimate
                const csoPaid = paidByUserIdMap[csoUserId] || 0;
                const csoBalance = csoCommissionAmount - csoPaid;

                processedData.hasCSO = true;
                processedData.csoCommission = {
                    name: data.Chief_Sales_Officer__r?.Name || 'N/A',
                    commissionType: 'Internal',
                    commissionPercent: formatPercentage(csoCommissionAmount / sellingPrice * 100),
                    agentDiscount: formatPercentage(0),
                    netCommissionPercent: formatPercentage(csoCommissionAmount / sellingPrice * 100),
                    totalCommissionAmount: formatCurrency(csoCommissionAmount),
                    vatRate: vatRate,
                    vatAmount: formatCurrency(csoVatAmount),
                    totalCommissionAmountWithVAT: formatCurrency(csoCommissionWithVAT),
                    commissionPaidPercent: formatPercentage(csoPaid / sellingPrice * 100),
                    unpaidCommissionPercent: formatPercentage(csoBalance / sellingPrice * 100),
                    // Use the specific payable's invoice date
                    latestInvoiceDate: csoPayable ? formatDate(csoPayable.CreatedDate) : '',
                    invoiceAmount: csoPayable ? formatCurrency(csoPayable.Broker_Commission_Amount_With_VAT__c) : formatCurrency(csoCommissionWithVAT),
                    totalCommissionPaid: formatCurrency(csoPaid),
                    balanceCommission: formatCurrency(csoBalance),
                    // Commission payable specific fields - use the specific payable
                    commissionPayableAdviseNumber: csoPayable ? csoPayable.Name : '',
                    commissionPayableAdviseStatus: csoPayable ? csoPayable.Status__c : 'Pending',
                    commissionPayableAdviseAmount: csoPayable ? formatCurrency(csoPayable.Broker_Commission_Amount_With_VAT__c) : '',
                    commissionPayableAdviseDate: csoPayable ? formatDate(csoPayable.CreatedDate) : '',
                    commissionPayableAdviseUrl: csoPayable ? '/' + csoPayable.Id : '',
                    Resignation_Date: data.Chief_Sales_Officer__r.Resignation_Date__c != null ? data.Chief_Sales_Officer__r.Resignation_Date__c : '',
                    Notification_Date: data.Chief_Sales_Officer__r.Notification_Date__c != null ? data.Chief_Sales_Officer__r.Notification_Date__c : '',
                    Termination_Date: data.Chief_Sales_Officer__r.Termination_Date__c != null ? data.Chief_Sales_Officer__r.Termination_Date__c : '',
                    Resignation_Notification_Date: data.Chief_Sales_Officer__r.Resignation_Notification_Date__c != null ? data.Chief_Sales_Officer__r.Resignation_Notification_Date__c : ''
                };
            } else {
                processedData.hasCSO = false;
            }

            // Set summary flags
            console.log('Setting summary flags');

            // Log the processed data commission flags
            console.log('Primary Commission Flags:');
            console.log('- hasPC:', hasPC);
            console.log('- hasVP:', hasVP);
            console.log('- hasDirector:', hasDirector);
            console.log('- processedData.hasPrimaryCommissions:', processedData.hasPrimaryCommissions);

            console.log('\nSplit2 Commission Flags:');
            console.log('- hasPC2:', hasPC2);
            console.log('- hasVP2:', hasVP2);
            console.log('- hasDirector2:', hasDirector2);
            console.log('- processedData.hasSplit2Commissions:', processedData.hasSplit2Commissions);

            console.log('\nSplit3 Commission Flags:');
            console.log('- hasPC3:', hasPC3);
            console.log('- hasVP3:', hasVP3);
            console.log('- hasDirector3:', hasDirector3);
            console.log('- processedData.hasSplit3Commissions:', processedData.hasSplit3Commissions);

            processedData.hasPrimaryCommissions = hasPC || hasVP || hasDirector || hasCSO;
            processedData.hasSplit2Commissions = hasPC2 || hasVP2 || hasDirector2;
            processedData.hasSplit3Commissions = hasPC3 || hasVP3 || hasDirector3;

            console.log('ProcessCommissionData completed successfully');
            return processedData;
        } catch (error) {
            console.error('Error in processCommissionData:', error);
            console.error('Error stack:', error.stack);
            throw error;
        }
    }

    // Calculate days since a given date
    calculateDaysSince(dateString) {
        if (!dateString) return '';
        const date = new Date(dateString);
        const today = new Date();
        const diffTime = Math.abs(today - date);
        return Math.ceil(diffTime / (1000 * 60 * 60 * 24));
    }

    handleReturn() {
        window.location = "/" + this.recordId;
    }
}