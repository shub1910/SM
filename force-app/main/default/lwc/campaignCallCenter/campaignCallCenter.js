import { LightningElement, track } from 'lwc';
import getCallingRecordsPaginated from '@salesforce/apex/CampaignCallService.getCallingRecordsPaginated';
import getAllSelectableRecordIds from '@salesforce/apex/CampaignCallService.getAllSelectableRecordIds';
import getImportantNotes from '@salesforce/apex/CampaignCallService.getImportantNotes';
import startCampaign from '@salesforce/apex/CampaignCallService.startCampaign';
import getCallOutcomePicklistValues from '@salesforce/apex/CampaignCallService.getCallOutcomePicklistValues';
import getOverdueBucketValues from '@salesforce/apex/CampaignCallService.getOverdueBucketValues';
import initiateCampaignCSV from '@salesforce/resourceUrl/Initiate_Campaign_CSV';
import { getFocusedTabInfo, openSubtab } from 'lightning/platformWorkspaceApi';

import { NavigationMixin } from 'lightning/navigation';

const DEFAULT_CAMPAIGN_OPTIONS = [
    { label: 'Preview - Campaign', value: 'Preview - Campaign' },
    { label: 'Robo - Advance Promo Accounts', value: 'Robo - Advance Promo Accounts' },
    { label: 'Robocall Overdue + Current Due', value: 'Robocall Overdue + Current Due' },
    { label: 'AI Robo - Advance Promo Accounts', value: 'AI Robo - Advance Promo Accounts' },
    { label: 'AI Robocall Overdue + Current Due', value: 'AI Robocall Overdue + Current Due' },
    { label: 'Fresh', value: 'Fresh' },
    { label: 'Intermediate', value: 'Intermediate' },
    { label: 'Churn', value: 'Churn' },
    { label: 'Unreachable', value: 'Unreachable' }
];

const EMPTY_VALUE = '-';
const SELECTABLE_COMPLETED_STATUS = 'Campaign Completed';
const MAX_RECORDS_TO_SELECT = 50000;

function debounce(func, delay) {
    let timeoutId;
    return function (...args) {
        clearTimeout(timeoutId);
        timeoutId = setTimeout(() => {
            func.apply(this, args);
        }, delay);
    };
}

export default class CampaignCallCenter extends NavigationMixin(LightningElement) {
    campaignOptions = [...DEFAULT_CAMPAIGN_OPTIONS];
    selectedCampaign = '';
    selectedMode = 'manual';
    isProcessing = false;

    @track displayedRecords = [];
    currentOffset = 0;
    pageSize = 50;
    isLoading = false;
    hasMoreRecords = true;
    totalFilteredCount = 0;
    showCallingList = false;
    importantNotes = '';
    processingMessage = '';

    @track selectedRecordIds = new Set();

    filterProject = '';
    filterCustomerName = '';
    filterCustomerUnit = '';
    filterCollectionManager = '';

    @track callOutcomeOptions = [];
    selectedOutcomeValues = [];
    showOutcomeDropdown = false;

    @track overdueBucketOptions = [];
    selectedOverdueBucketValues = [];
    showOverdueBucketDropdown = false;

    overdueOperator = '>=';
    overdueAmount = '';

    actualFilterProject = '';
    actualFilterCustomerName = '';
    actualFilterCustomerUnit = '';
    actualFilterCollectionManager = '';
    actualFilterCallOutcome = '';
    actualFilterOverdueBucket = '';
    actualOverdueOperator = '';
    actualOverdueAmount = '';

    selectAllChecked = false;
    searchDebounced;
    overdueDebounced;
    boundHandleOutsideClick;

    showToast = false;
    toastMessage = '';
    toastVariant = '';
    toastTimeout = null;

    campaignStatusColorMap = {};
    campaignStatusColorIndex = 0;

    csvRecordNames = [];
    csvUploadedRecords = [];
    csvOffset = 0;  // NEW: tracks pagination offset for CSV mode

    get modeClass() {
        return {
            manual: this.selectedMode === 'manual' ? 'tab active' : 'tab',
            import: this.selectedMode === 'import' ? 'tab active' : 'tab'
        };
    }

    get selectedCampaignOption() {
        return this.campaignOptions.find(option => option.value === this.selectedCampaign);
    }

    get selectedCampaignLabel() {
        return this.selectedCampaignOption?.label || '';
    }

    get showWelcomeState() {
        return !this.showCallingList;
    }

    get isManualMode() {
        return this.selectedMode === 'manual';
    }

    get isImportMode() {
        return this.selectedMode === 'import';
    }

    get hasRecordsToShow() {
        return this.displayedRecords && this.displayedRecords.length > 0;
    }

    get selectedCount() {
        return this.selectedRecordIds.size;
    }

    get hasSelectedRecords() {
        return this.selectedCount > 0;
    }

    get hasSelectableRecords() {
        if (!this.displayedRecords || this.displayedRecords.length === 0) return false;
        return this.displayedRecords.some(record => record.isSelectable === true);
    }

    get isSelectAllDisabled() {
        return !this.hasSelectableRecords;
    }

    get hasImportantNotes() {
        return this.importantNotes && this.importantNotes.trim().length > 0;
    }

    get importantNotesMarkup() {
        return this.escapeHtml(this.importantNotes || '').replace(/\r?\n/g, '<br/>');
    }

    get isButtonDisabled() {
        if (this.isProcessing) return true;
        if (!this.selectedCampaign) return true;
        return !this.hasSelectedRecords;
    }

    get noRecordsMatch() {
        return !this.isLoading && this.displayedRecords.length === 0 && this.showCallingList;
    }

    get showScrollIndicator() {
        return this.hasMoreRecords && !this.isLoading && this.displayedRecords.length > 0;
    }

    get toastIcon() {
        if (this.toastVariant === 'success') return 'utility:success';
        if (this.toastVariant === 'error') return 'utility:error';
        if (this.toastVariant === 'warning') return 'utility:warning';
        return 'utility:info';
    }

    get selectedOutcomePlaceholder() {
        if (!this.selectedOutcomeValues.length) return 'Select Call Outcome';
        if (this.selectedOutcomeValues.length === 1) return this.selectedOutcomeValues[0];
        return `${this.selectedOutcomeValues.length} Options selected`;
    }

    get multiPicklistButtonClass() {
        return this.showOutcomeDropdown
            ? 'multi-picklist-button multi-picklist-button-open'
            : 'multi-picklist-button';
    }

    get selectedOverdueBucketPlaceholder() {
        if (!this.selectedOverdueBucketValues.length) return 'Select Overdue Bucket';
        if (this.selectedOverdueBucketValues.length === 1) return this.selectedOverdueBucketValues[0];
        return `${this.selectedOverdueBucketValues.length} Options selected`;
    }

    get overdueBucketPicklistButtonClass() {
        return this.showOverdueBucketDropdown
            ? 'multi-picklist-button multi-picklist-button-open'
            : 'multi-picklist-button';
    }

    connectedCallback() {
        this.searchDebounced = debounce(() => {
            if (this.isManualMode) {
                this.actualFilterProject = this.filterProject;
                this.actualFilterCustomerName = this.filterCustomerName;
                this.actualFilterCustomerUnit = this.filterCustomerUnit;
                this.actualFilterCollectionManager = this.filterCollectionManager;
                this.actualFilterCallOutcome = this.selectedOutcomeValues.join(',');
                this.actualFilterOverdueBucket = this.selectedOverdueBucketValues.join(',');
                this.reloadRecords();
            }
        }, 500);

        this.overdueDebounced = debounce(() => {
            if (this.isManualMode) {
                this.actualOverdueOperator = this.overdueOperator;
                this.actualOverdueAmount = this.overdueAmount;
                this.reloadRecords();
            }
        }, 500);

        this.loadImportantNotes();
        this.loadCallOutcomePicklist();
        this.loadOverdueBucketValues();

        this.boundHandleOutsideClick = this.closeAllDropdowns.bind(this);
        document.addEventListener('click', this.boundHandleOutsideClick);
    }

    disconnectedCallback() {
        if (this.boundHandleOutsideClick) {
            document.removeEventListener('click', this.boundHandleOutsideClick);
        }

        if (this.toastTimeout) {
            clearTimeout(this.toastTimeout);
        }
    }

    loadCallOutcomePicklist() {
        getCallOutcomePicklistValues()
            .then(result => {
                this.callOutcomeOptions = (result || []).map(option => {
                    const label = option.label || option;
                    const value = option.value || option;
                    const isSelected = this.selectedOutcomeValues.includes(value);

                    return {
                        label,
                        value,
                        isSelected,
                        cssClass: isSelected ? 'multi-picklist-option selected' : 'multi-picklist-option'
                    };
                });
            })
            .catch(() => {
                this.callOutcomeOptions = [];
                this.showToastMessage('Failed to load Call Outcome values', 'error');
            });
    }

    loadOverdueBucketValues() {
        getOverdueBucketValues()
            .then(result => {
                this.overdueBucketOptions = (result || []).map(option => {
                    const label = option.label || option;
                    const value = option.value || option;
                    const isSelected = this.selectedOverdueBucketValues.includes(value);

                    return {
                        label,
                        value,
                        isSelected,
                        cssClass: isSelected ? 'multi-picklist-option selected' : 'multi-picklist-option'
                    };
                });
            })
            .catch(() => {
                this.overdueBucketOptions = [];
                this.showToastMessage('Failed to load Overdue Bucket values', 'error');
            });
    }

    toggleOutcomeDropdown(event) {
        event.stopPropagation();
        this.showOutcomeDropdown = !this.showOutcomeDropdown;
        this.showOverdueBucketDropdown = false;
    }

    toggleOverdueBucketDropdown(event) {
        event.stopPropagation();
        this.showOverdueBucketDropdown = !this.showOverdueBucketDropdown;
        this.showOutcomeDropdown = false;
    }

    stopDropdownClose(event) {
        event.stopPropagation();
    }

    closeAllDropdowns() {
        this.showOutcomeDropdown = false;
        this.showOverdueBucketDropdown = false;
    }

    toggleOutcomeOption(event) {
        event.stopPropagation();

        const value = event.currentTarget.dataset.value;

        if (this.selectedOutcomeValues.includes(value)) {
            this.selectedOutcomeValues = this.selectedOutcomeValues.filter(item => item !== value);
        } else {
            this.selectedOutcomeValues = [...this.selectedOutcomeValues, value];
        }

        this.updateOutcomeOptionsSelection();
        this.searchDebounced();
    }

    toggleOverdueBucketOption(event) {
        event.stopPropagation();

        const value = event.currentTarget.dataset.value;

        if (this.selectedOverdueBucketValues.includes(value)) {
            this.selectedOverdueBucketValues = this.selectedOverdueBucketValues.filter(item => item !== value);
        } else {
            this.selectedOverdueBucketValues = [...this.selectedOverdueBucketValues, value];
        }

        this.updateOverdueBucketOptionsSelection();
        this.searchDebounced();
    }

    updateOutcomeOptionsSelection() {
        this.callOutcomeOptions = this.callOutcomeOptions.map(option => {
            const isSelected = this.selectedOutcomeValues.includes(option.value);

            return {
                ...option,
                isSelected,
                cssClass: isSelected ? 'multi-picklist-option selected' : 'multi-picklist-option'
            };
        });
    }

    updateOverdueBucketOptionsSelection() {
        this.overdueBucketOptions = this.overdueBucketOptions.map(option => {
            const isSelected = this.selectedOverdueBucketValues.includes(option.value);

            return {
                ...option,
                isSelected,
                cssClass: isSelected ? 'multi-picklist-option selected' : 'multi-picklist-option'
            };
        });
    }

    loadImportantNotes() {
        getImportantNotes()
            .then(notes => {
                this.importantNotes = notes || '';
            })
            .catch(() => {
                this.importantNotes = '';
            });
    }

    escapeHtml(value) {
        return value
            .replace(/&/g, '&amp;')
            .replace(/</g, '&lt;')
            .replace(/>/g, '&gt;')
            .replace(/"/g, '&quot;')
            .replace(/'/g, '&#39;');
    }

    selectManualMode() {
        if (this.isProcessing || this.isManualMode) return;
        this.selectedMode = 'manual';
        this.selectedRecordIds = new Set();
        this.selectAllChecked = false;
        this.reloadRecords();
    }

    selectImportMode() {
        if (this.isProcessing || this.isImportMode) return;
        this.selectedMode = 'import';
        this.selectedRecordIds = new Set();
        this.selectAllChecked = false;
        this.displayedRecords = [];
        this.hasMoreRecords = false;
        this.isLoading = false;
        this.totalFilteredCount = 0;
        this.csvRecordNames = [];
        this.csvUploadedRecords = [];
        this.csvOffset = 0;  // RESET csv offset when switching to import mode
    }

    handleCampaignChange(event) {
        this.selectedCampaign = event.detail.value;
        this.resetState();

        if (this.selectedCampaign) {
            this.selectedMode = 'manual';
            this.showCallingList = true;
            this.loadInitialData();
        } else {
            this.showCallingList = false;
        }
    }

    handleProjectFilter(event) {
        this.filterProject = event.detail.value;
        this.searchDebounced();
    }

    handleCustomerNameFilter(event) {
        this.filterCustomerName = event.detail.value;
        this.searchDebounced();
    }

    handleCustomerUnitFilter(event) {
        this.filterCustomerUnit = event.detail.value;
        this.searchDebounced();
    }

    handleCollectionManagerFilter(event) {
        this.filterCollectionManager = event.detail.value;
        this.searchDebounced();
    }

    handleOverdueOperatorChange(event) {
        this.overdueOperator = event.target.value;
        this.overdueDebounced();
    }

    handleOverdueAmountChange(event) {
        this.overdueAmount = event.target.value;
        this.overdueDebounced();
    }

    handleClearFilters() {
        this.filterProject = '';
        this.filterCustomerName = '';
        this.filterCustomerUnit = '';
        this.filterCollectionManager = '';
        this.selectedOutcomeValues = [];
        this.selectedOverdueBucketValues = [];
        this.showOutcomeDropdown = false;
        this.showOverdueBucketDropdown = false;
        this.overdueAmount = '';
        this.overdueOperator = '>=';

        this.updateOutcomeOptionsSelection();
        this.updateOverdueBucketOptionsSelection();

        this.actualFilterProject = '';
        this.actualFilterCustomerName = '';
        this.actualFilterCustomerUnit = '';
        this.actualFilterCollectionManager = '';
        this.actualFilterCallOutcome = '';
        this.actualFilterOverdueBucket = '';
        this.actualOverdueOperator = '';
        this.actualOverdueAmount = '';

        this.selectedRecordIds = new Set();
        this.selectAllChecked = false;
        this.reloadRecords();
    }

    handleFileSelect(event) {
        const file = event.target.files[0];
        if (file) {
            this.readCSVFile(file);
        }
        event.target.value = '';
    }

    readCSVFile(file) {
        const reader = new FileReader();
        reader.onload = () => {
            this.parseCSV(reader.result);
        };
        reader.onerror = () => {
            this.showToastMessage('Error reading file', 'error');
        };
        reader.readAsText(file);
    }

    downloadSampleCSV() {
        const link = document.createElement('a');
        link.href = initiateCampaignCSV;
        link.download = 'Initiate Campaign CSV.csv';
        link.target = '_self';

        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);

        this.showToastMessage('Sample CSV downloaded successfully', 'success');
    }

    parseCSV(csvContent) {
        const lines = csvContent.split('\n').filter(line => line.trim());

        if (lines.length < 2) {
            this.showToastMessage('CSV file is empty', 'error');
            return;
        }

        const headers = this.parseCSVLine(lines[0]).map(header => header.trim().toLowerCase());
        const nameIndex = headers.findIndex(header => header === 'calling_list_name');

        if (nameIndex === -1) {
            this.showToastMessage('CSV must contain column: Calling_List_Name', 'error');
            return;
        }

        const recordNames = [];

        for (let i = 1; i < lines.length; i++) {
            const values = this.parseCSVLine(lines[i]);
            const nameValue = values[nameIndex] ? values[nameIndex].trim() : '';

            if (nameValue) {
                recordNames.push(nameValue);
            }
        }

        if (recordNames.length === 0) {
            this.showToastMessage('No valid Calling List Names found in CSV', 'error');
            return;
        }

        this.csvRecordNames = recordNames;
        this.showToastMessage(`Found ${recordNames.length} record name(s) in CSV. Loading first batch...`, 'info');
        this.loadAllImportedRecords(recordNames);
    }

    parseCSVLine(line) {
        const result = [];
        let inQuotes = false;
        let currentValue = '';

        for (let i = 0; i < line.length; i++) {
            const char = line[i];

            if (char === '"') {
                inQuotes = !inQuotes;
            } else if (char === ',' && !inQuotes) {
                result.push(currentValue);
                currentValue = '';
            } else {
                currentValue += char;
            }
        }

        result.push(currentValue);
        return result;
    }

    // CHANGED: no longer fetches all at once — resets state and triggers first paginated batch
    async loadAllImportedRecords(recordNames) {
        this.displayedRecords = [];
        this.selectedRecordIds = new Set();
        this.selectAllChecked = false;
        this.csvUploadedRecords = [];
        this.csvOffset = 0;
        this.hasMoreRecords = true;
        this.isLoading = false;
        this.totalFilteredCount = recordNames.length;

        this.loadMoreCSVRecords();
    }

    // NEW: loads CSV records 50 at a time, triggered on scroll (same as manual mode)
    async loadMoreCSVRecords() {
        if (this.isLoading || !this.hasMoreRecords || !this.isImportMode) return;
        if (!this.csvRecordNames || this.csvRecordNames.length === 0) return;

        this.isLoading = true;

        const batch = this.csvRecordNames.slice(this.csvOffset, this.csvOffset + this.pageSize);

        try {
            const result = await getCallingRecordsPaginated({
                campaignType: this.selectedCampaignLabel || this.selectedCampaign,
                offset: 0,
                limitValue: batch.length,
                searchTerm: '',
                customerNameFilter: '',
                customerUnitFilter: '',
                projectFilter: '',
                collectionManagerFilter: '',
                callOutcomeFilter: '',
                overdueBucketFilter: '',
                specificNames: batch,
                overdueOperator: '',
                overdueAmount: ''
            });

            if (result && result.records && result.records.length > 0) {
                const mappedRecords = result.records.map(record => this.mapCallingRecord(record));
                this.displayedRecords = [...this.displayedRecords, ...mappedRecords];
                this.csvUploadedRecords = [...this.csvUploadedRecords, ...mappedRecords];
            }

            this.csvOffset += batch.length;
            this.hasMoreRecords = this.csvOffset < this.csvRecordNames.length;
            this.isLoading = false;
            this.updateSelectAllCheckbox();

            // Show summary toast only after final batch is loaded
            if (!this.hasMoreRecords) {
                const alreadyPushed = this.displayedRecords.filter(r => !r.isSelectable).length;
                const eligible = this.displayedRecords.filter(r => r.isSelectable).length;

                if (alreadyPushed > 0 && eligible > 0) {
                    this.showToastMessage(`${eligible} eligible, ${alreadyPushed} already pushed (disabled)`, 'warning');
                } else if (alreadyPushed > 0 && eligible === 0) {
                    this.showToastMessage(`All ${alreadyPushed} records already pushed to campaign`, 'error');
                } else if (eligible > 0) {
                    this.showToastMessage(`${eligible} record(s) loaded and ready for campaign`, 'success');
                } else {
                    this.showToastMessage('No matching records found for the provided Calling List Names', 'warning');
                }
            }

        } catch (error) {
            this.isLoading = false;
            this.showToastMessage('Failed to load imported records: ' + this.getErrorMessage(error), 'error');
        }
    }

    getOutcomeClass(outcome) {
        if (!outcome || outcome === '') return 'outcome-pending';
        if (outcome === 'Initiated') return 'outcome-initiated';
        if (outcome === 'Completed') return 'outcome-completed';
        if (outcome === 'Failed') return 'outcome-failed';
        return 'outcome-pending';
    }

    getCampaignStatusStyle(status) {
        const styles = [
            'color:#0b6b3a;background:#dcfce7;border:1px solid #86efac;',
            'color:#1d4ed8;background:#dbeafe;border:1px solid #93c5fd;',
            'color:#9a3412;background:#ffedd5;border:1px solid #fdba74;'
        ];

        const key = status && status.trim() ? status.trim().toLowerCase() : 'blank-status';

        if (!this.campaignStatusColorMap[key]) {
            this.campaignStatusColorMap[key] = styles[this.campaignStatusColorIndex % styles.length];
            this.campaignStatusColorIndex += 1;
        }

        return this.campaignStatusColorMap[key];
    }

    formatDisplayValue(value) {
        return value === null || value === undefined || value === '' ? EMPTY_VALUE : value;
    }

    isRecordSelectable(campaignStatus, callType) {
        if (callType === 'preview') {
            return !campaignStatus || campaignStatus === '' || campaignStatus === SELECTABLE_COMPLETED_STATUS;
        } else {
            return !campaignStatus || campaignStatus === '' || campaignStatus === SELECTABLE_COMPLETED_STATUS;
        }
    }

    mapCallingRecord(record) {
        const campaignLabel = this.selectedCampaignLabel || this.selectedCampaign;
        const isAI = campaignLabel && campaignLabel.toLowerCase().trim().startsWith('ai ');
        const callType = campaignLabel && campaignLabel.toLowerCase().startsWith('preview') ? 'preview' : 'robo';

        let isSelectable = false;
        let campaignStatusValue = '';

        if (isAI) {

            campaignStatusValue = record.AI_Campaign_Status_Robo__c;
            const batchName = record.AI_Campaign_Batch_Robo__c;
            isSelectable = !this.isBatchNameForToday(batchName);
        } else if (callType === 'preview') {
            campaignStatusValue = record.Campaign_Status_Preview__c;
            const batchName = record.Campaign_Batch_Preview__c;
            isSelectable = !this.isBatchNameForToday(batchName);
        } else {
            campaignStatusValue = record.Campaign_Status_Robo__c;
            const batchName = record.Campaign_Batch_Robo__c;
            isSelectable = !this.isBatchNameForToday(batchName);
        }

        return {
            Id: record.Id,
            Name: record.Name,
            RecordLink: '/' + record.Id,
            RecordId: record.Id,
            AccountName: record.Account__r?.Name || EMPTY_VALUE,
            AccountLink: '/' + record.Account__c,
            AccountId: record.Account__c,
            CustomerUnitName: record.Customer_Unit__r?.Name || record.Customer_Unit__c || EMPTY_VALUE,
            ProjectName: record.Project__r?.Name || record.Project__c || EMPTY_VALUE,
            CollectionManagerName: record.Collection_Agent_Manager__r?.Name || EMPTY_VALUE,
            OwnerName: record.Owner?.Name || EMPTY_VALUE,
            CallOutcome: record.Call_Outcome__c || EMPTY_VALUE,
            OverdueBucket: record.Overdue_Bucket_Due_Days__c || EMPTY_VALUE,
            PreviewCampaignCounter: this.formatDisplayValue(record.Preview_Campaign_Counter__c),
            RoboCampaignCounter: this.formatDisplayValue(record.Robo_Campaign_Counter__c),
            CampaignStatus: this.formatDisplayValue(campaignStatusValue),
            CampaignStatusValue: campaignStatusValue || '',
            CampaignStatusStyle: this.getCampaignStatusStyle(campaignStatusValue),
            isSelectable,
            isSelectionDisabled: !isSelectable,
            outcomeClass: this.getOutcomeClass(record.Call_Outcome__c),
            isSelected: this.selectedRecordIds.has(record.Id)
        };
    }

    isBatchNameForToday(batchName) {
        if (!batchName) return false;
        const today = new Date();
        const day = today.getDate();
        const month = today.getMonth() + 1;
        const year = today.getFullYear();

        const todayDateStr = `${day}/${month}/${year}`;

        const parts = batchName.trim().split(' ');
        const lastPart = parts[parts.length - 1];

        return lastPart === todayDateStr;
    }

    // ==================== NAVIGATION METHODS ====================

    isConsoleApp() {
        return (
            (window.sforce && window.sforce.console && typeof window.sforce.console.getEnclosingTabId === 'function') ||
            document.querySelector('.workspace-manager-tabs') !== null ||
            document.querySelector('.oneConsole') !== null ||
            document.querySelector('.consoleTabBar') !== null ||
            window.location.pathname.includes('/console') ||
            (window.sforce && window.sforce.console && window.sforce.console.isInConsole) === true
        );
    }

    async navigateToRecordInConsole(recordId, objectApiName) {
        event?.preventDefault?.();
        event?.stopPropagation?.();

        if (!recordId) return;

        try {
            const isConsole = this.isConsoleApp();

            if (isConsole) {
                try {
                    const focusedTab = await getFocusedTabInfo();
                    if (focusedTab && focusedTab.tabId) {
                        await openSubtab(focusedTab.tabId, {
                            pageReference: {
                                type: 'standard__recordPage',
                                attributes: {
                                    recordId: recordId,
                                    objectApiName: objectApiName || 'Calling_List__c',
                                    actionName: 'view'
                                }
                            },
                            focus: true
                        });
                        return;
                    }
                } catch (e) {
                    console.log('Workspace API failed:', e);
                }

                try {
                    if (window.sforce && window.sforce.console) {
                        window.sforce.console.openPrimaryTab(
                            null,
                            '/lightning/r/' + (objectApiName || 'Calling_List__c') + '/' + recordId + '/view',
                            true,
                            recordId
                        );
                        return;
                    }
                } catch (e) {
                    console.log('Console API failed:', e);
                }
            }

            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: recordId,
                    objectApiName: objectApiName || 'Calling_List__c',
                    actionName: 'view'
                }
            });

        } catch (error) {
            console.error('Navigation failed:', error);
            window.location.href = '/lightning/r/' + (objectApiName || 'Calling_List__c') + '/' + recordId + '/view';
        }
    }

    navigateToRecord(event) {
        event.preventDefault();
        event.stopPropagation();

        const recordId = event.currentTarget.dataset.recordId;
        if (recordId) {
            this.navigateToRecordInConsole(recordId, 'Calling_List__c');
        }
    }

    navigateToAccount(event) {
        event.preventDefault();
        event.stopPropagation();

        const accountId = event.currentTarget.dataset.accountId;
        if (accountId) {
            this.navigateToRecordInConsole(accountId, 'Account');
        }
    }

    // ==================== END NAVIGATION METHODS ====================

    resetState() {
        this.displayedRecords = [];
        this.currentOffset = 0;
        this.hasMoreRecords = true;
        this.filterProject = '';
        this.filterCustomerName = '';
        this.filterCustomerUnit = '';
        this.filterCollectionManager = '';
        this.selectedOutcomeValues = [];
        this.selectedOverdueBucketValues = [];
        this.showOutcomeDropdown = false;
        this.showOverdueBucketDropdown = false;
        this.overdueOperator = '>=';
        this.overdueAmount = '';

        this.updateOutcomeOptionsSelection();
        this.updateOverdueBucketOptionsSelection();

        this.actualFilterProject = '';
        this.actualFilterCustomerName = '';
        this.actualFilterCustomerUnit = '';
        this.actualFilterCollectionManager = '';
        this.actualFilterCallOutcome = '';
        this.actualFilterOverdueBucket = '';
        this.actualOverdueOperator = '';
        this.actualOverdueAmount = '';

        this.selectAllChecked = false;
        this.totalFilteredCount = 0;
        this.selectedMode = 'manual';
        this.selectedRecordIds = new Set();
        this.csvRecordNames = [];
        this.csvUploadedRecords = [];
        this.csvOffset = 0;  // RESET csv offset on full state reset

        this.campaignStatusColorMap = {};
        this.campaignStatusColorIndex = 0;

        const scrollContainer = this.template.querySelector('.table-scroll-container');
        if (scrollContainer) scrollContainer.scrollTop = 0;
    }

    reloadRecords() {
        this.currentOffset = 0;
        this.displayedRecords = [];
        this.hasMoreRecords = true;
        this.selectAllChecked = false;
        this.selectedRecordIds = new Set();
        this.campaignStatusColorMap = {};
        this.campaignStatusColorIndex = 0;
        this.loadMoreRecords();
    }

    loadInitialData() {
        if (!this.selectedCampaign) return;
        this.reloadRecords();
    }

    loadMoreRecords() {
        if (this.isLoading || !this.hasMoreRecords || !this.isManualMode || !this.selectedCampaign) return;

        this.isLoading = true;

        getCallingRecordsPaginated({
            campaignType: this.selectedCampaignLabel || this.selectedCampaign,
            offset: this.currentOffset,
            limitValue: this.pageSize,
            searchTerm: '',
            customerNameFilter: this.actualFilterCustomerName || '',
            customerUnitFilter: this.actualFilterCustomerUnit || '',
            projectFilter: this.actualFilterProject || '',
            collectionManagerFilter: this.actualFilterCollectionManager || '',
            callOutcomeFilter: this.actualFilterCallOutcome || '',
            overdueBucketFilter: this.actualFilterOverdueBucket || '',
            overdueOperator: this.actualOverdueOperator,
            overdueAmount: this.actualOverdueAmount,
            specificNames: null
        })
            .then(result => {
                if (result && result.records) {
                    const newRecords = result.records.map(record => this.mapCallingRecord(record));
                    this.displayedRecords = [...this.displayedRecords, ...newRecords];
                    this.totalFilteredCount = result.totalCount;
                    this.currentOffset += newRecords.length;
                    this.hasMoreRecords = newRecords.length === this.pageSize &&
                        this.displayedRecords.length < this.totalFilteredCount;

                    this.restoreSelectionState();
                }

                this.isLoading = false;
                this.updateSelectAllCheckbox();
            })
            .catch(() => {
                this.isLoading = false;
                this.showToastMessage('Failed to load records', 'error');
            });
    }

    restoreSelectionState() {
        this.displayedRecords = this.displayedRecords.map(record => ({
            ...record,
            isSelected: this.selectedRecordIds.has(record.Id)
        }));
    }

    // CHANGED: now handles both manual and import mode scroll pagination
    handleScroll(event) {
        const target = event.target;

        if (target.scrollTop + target.clientHeight >= target.scrollHeight - 100) {
            if (this.hasMoreRecords && !this.isLoading) {
                if (this.isManualMode) {
                    this.loadMoreRecords();
                } else if (this.isImportMode) {
                    this.loadMoreCSVRecords();
                }
            }
        }
    }

    handleRecordSelect(event) {
        const recordId = event.target.value;
        const isChecked = event.target.checked;

        if (isChecked) {
            this.selectedRecordIds.add(recordId);
        } else {
            this.selectedRecordIds.delete(recordId);
        }

        this.displayedRecords = this.displayedRecords.map(record => {
            if (record.Id === recordId) {
                return { ...record, isSelected: record.isSelectable ? isChecked : false };
            }
            return record;
        });

        this.updateSelectAllCheckbox();
    }

    handleSelectAll(event) {
        this.selectAllChecked = event.target.checked;

        if (this.selectAllChecked) {
            this.selectAllRecords();
        } else {
            this.selectedRecordIds = new Set();
            this.displayedRecords = this.displayedRecords.map(record => ({
                ...record,
                isSelected: false
            }));
            this.updateSelectAllCheckbox();
        }
    }

    async selectAllRecords() {
        if (this.isLoading) return;

        this.isLoading = true;
        this.showToastMessage('Selecting all records...', 'info');

        try {
            let recordIds = await this.getAllSelectableRecordIds();

            if (recordIds.length > MAX_RECORDS_TO_SELECT) {
                this.showToastMessage(
                    `More than ${MAX_RECORDS_TO_SELECT} records found. Limiting selection to ${MAX_RECORDS_TO_SELECT}.`,
                    'warning'
                );
                recordIds = recordIds.slice(0, MAX_RECORDS_TO_SELECT);
            }

            recordIds.forEach(id => this.selectedRecordIds.add(id));

            this.displayedRecords = this.displayedRecords.map(record => ({
                ...record,
                isSelected: record.isSelectable && this.selectedRecordIds.has(record.Id)
            }));

            this.showToastMessage(`Selected ${this.selectedRecordIds.size} records`, 'success');
        } catch (error) {
            this.showToastMessage('Failed to select all records: ' + this.getErrorMessage(error), 'error');
        } finally {
            this.isLoading = false;
            this.updateSelectAllCheckbox();
        }
    }

    async getAllSelectableRecordIds() {
        const campaignType = this.selectedCampaignLabel || this.selectedCampaign;

        const specificNames = this.isImportMode && this.csvRecordNames.length > 0
            ? this.csvRecordNames
            : null;

        const result = await getAllSelectableRecordIds({
            campaignType: campaignType,
            searchTerm: '',
            customerNameFilter: this.actualFilterCustomerName || '',
            customerUnitFilter: this.actualFilterCustomerUnit || '',
            projectFilter: this.actualFilterProject || '',
            collectionManagerFilter: this.actualFilterCollectionManager || '',
            callOutcomeFilter: this.actualFilterCallOutcome || '',
            overdueBucketFilter: this.actualFilterOverdueBucket || '',
            specificNames: specificNames,
            overdueOperator: this.actualOverdueOperator,
            overdueAmount: this.actualOverdueAmount
        });

        return result || [];
    }

    updateSelectAllCheckbox() {
        const selectableRecords = this.displayedRecords.filter(record => record.isSelectable === true);

        if (selectableRecords.length === 0) {
            this.selectAllChecked = false;
            return;
        }

        const allSelected = selectableRecords.every(record => record.isSelected === true);

        this.selectAllChecked = allSelected && this.selectedRecordIds.size === this.totalFilteredCount;
    }

    // ==================== CAMPAIGN INITIATION METHODS ====================

    handleInitiateCall() {
        const selectedIds = Array.from(this.selectedRecordIds);

        if (selectedIds.length === 0) {
            this.showToastMessage('Please select at least one record', 'warning');
            return;
        }
        this.handleCustomCampaignInitiation(selectedIds);
    }

    handleCustomCampaignInitiation(selectedIds) {
        const selectedOption = this.selectedCampaignOption;

        if (!selectedOption) {
            this.showToastMessage('Please select a campaign', 'warning');
            return;
        }

        this.isProcessing = true;
        this.processingMessage = `Initiating campaign for ${selectedIds.length} records...`;
        this.showToastMessage(this.processingMessage, 'info');

        startCampaign({
            optype: selectedOption.label,
            callQueueId: null,
            recordIds: selectedIds
        })
            .then(result => {
                if (result && result.success) {
                    this.showToastMessage(
                        `✅ ${result.processedRecordCount || selectedIds.length} records queued for campaign.`,
                        'success'
                    );
                    this.selectedCampaign = '';
                    this.filterProject = '';
                    this.filterCustomerName = '';
                    this.filterCustomerUnit = '';
                    this.filterCollectionManager = '';
                    this.selectedOutcomeValues = [];
                    this.selectedOverdueBucketValues = [];
                    this.showOutcomeDropdown = false;
                    this.showOverdueBucketDropdown = false;
                    this.overdueAmount = '';
                    this.overdueOperator = '>=';

                    this.actualFilterProject = '';
                    this.actualFilterCustomerName = '';
                    this.actualFilterCustomerUnit = '';
                    this.actualFilterCollectionManager = '';
                    this.actualFilterCallOutcome = '';
                    this.actualFilterOverdueBucket = '';
                    this.actualOverdueOperator = '';
                    this.actualOverdueAmount = '';

                    this.selectedRecordIds = new Set();
                    this.selectAllChecked = false;

                    this.displayedRecords = [];
                    this.totalFilteredCount = 0;
                    this.currentOffset = 0;
                    this.hasMoreRecords = true;

                    this.csvRecordNames = [];
                    this.csvUploadedRecords = [];
                    this.csvOffset = 0;  // RESET csv offset after campaign initiation

                    this.selectedMode = 'manual';

                    this.showCallingList = false;

                    this.campaignStatusColorMap = {};
                    this.campaignStatusColorIndex = 0;

                    this.updateOutcomeOptionsSelection();
                    this.updateOverdueBucketOptionsSelection();

                    const scrollContainer = this.template.querySelector('.table-scroll-container');
                    if (scrollContainer) scrollContainer.scrollTop = 0;

                } else {
                    this.showToastMessage(result?.message || 'Campaign initiation failed', 'error');
                }

                this.isProcessing = false;
                this.processingMessage = '';

            })
            .catch(error => {
                this.showToastMessage(this.getErrorMessage(error), 'error');
                this.isProcessing = false;
                this.processingMessage = '';
            });
    }

    getErrorMessage(error) {
        if (Array.isArray(error?.body)) {
            return error.body.map(item => item.message).join(', ');
        }

        return error?.body?.message || error?.message || 'Failed to initiate campaign';
    }

    showToastMessage(message, variant) {
        if (this.toastTimeout) {
            clearTimeout(this.toastTimeout);
        }

        this.toastMessage = message;
        this.toastVariant = variant;
        this.showToast = true;

        this.toastTimeout = setTimeout(() => {
            this.showToast = false;
        }, 5000);
    }
}