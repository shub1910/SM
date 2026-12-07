import { LightningElement, track, wire, api } from 'lwc';
import { getObjectInfos } from 'lightning/uiObjectInfoApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import handleDMLOperation from '@salesforce/apex/DataImportExportControler.handleDMLOperation';
import getFieldData from '@salesforce/apex/DataImportExportControler.getFieldData';
import getOption from '@salesforce/apex/DataImportExportControler.getOptions';
import { reduceErrors } from 'c/ldsUtils';


export default class DataImportExportComponent extends LightningElement {
    // Action options for the dropdown
    @track actionOptions = [
        { label: 'Insert', value: 'Insert' },
        { label: 'Update', value: 'Update' },
    ];

    // Object options for the dropdown
    @track objectOptions = [];
    @track importOptions = [];
    @track exportOptions = [];
    // Import Component state
    @track selectedAction = '';
    @track selectedObject = '';
    @track pastedData = '';
    @track parsedData = [];
    @track headers;
    @track fieldMappings = [];
    @track formattedDataForDisplay = '';
    @track isAllFieldsValid = false;
    @track records = [];
    @track initRecords = [];
    @track fieldInfoMap = {};
    @track objectFieldAPIs = {};
    @track objectFieldAPIWithNames = {};
    @track skippedapi = [];
    @track showSpinner = false;
    @track isReadOnly = false;
    // Export Component state
    @track selectedExportObject = '';
    @track availableFields = [];
    @track selectedFields = [];
    @track filterConditions = [];
    @track previewQuery = '';
    @track exportResults = null;
    @track formattedExportData = '';
    @track recordCount = 0;
    @track showNoResults = false;
    @track conditionCounter = 0;

    // Enhanced export features
    @track filterLogic = '';
    @track queryLimit = '';
    @track isCustomQuery = false;
    @track customQuery = '';
    fieldtoavoid = ['Id', 'CloneSourceId'];

    // Options for boolean fields
    @track booleanOptions = [
        { label: 'True', value: 'true' },
        { label: 'False', value: 'false' }
    ];

    // Success/Error tracking
    @track showSuccess = false;
    @track showError = false;

    get disableData() {
        return !(this.selectedAction && this.selectedObject);
    }

    // Computed properties for import
    get disableRun() {
        const allSkipped = this.fieldMappings.length > 0 && this.fieldMappings.every(f => f.isSkipped);
        const missingRequiredInputs = !this.selectedAction || !this.selectedObject;
        return missingRequiredInputs || !this.isAllFieldsValid || allSkipped || this.isReadOnly ||this.showTypError;
    }

    get getoptions() {
        const fieldMap = this.objectFieldAPIWithNames[this.selectedObject] || {};
        return Object.keys(fieldMap).map(fieldApiName => {
            const fieldName = fieldMap[fieldApiName];
            return {
                label: `${fieldName} (${fieldApiName})`,
                value: fieldApiName
            };
        });
    }

    // Computed properties for export
    get availableFieldsForCondition() {
        return this.availableFields.map(field => ({
            label: `${field.label} (${field.value})`,
            value: field.value
        }));
    }


    get availableFieldsForSelect() {
        return this.availableFields
            .filter(field => !this.fieldtoavoid.includes(field.value)) // skip unwanted
            .map(field => ({
                label: `${field.label} (${field.value})`,
                value: field.value
            }));
    }


    get hasConditions() {
        return this.filterConditions && this.filterConditions.length > 0;
    }

    get disableExport() {
        return !this.selectedExportObject || this.selectedFields.length === 0;
    }

    get dynamicButtonLabel() {
        const actionLabels = {
            'Insert': 'Run Insert',
            'Upsert': 'Run Upsert',
            'Update': 'Run Update',
            'Delete': 'Run Delete'
        };
        return actionLabels[this.selectedAction] || 'Run Operation';
    }

    objectApiNames = [];

    connectedCallback() {
        this.showSpinner = true;
        this.loadOptions();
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

    loadOptions() {
        getOption()
            .then(result => {
                this.objectOptions = result.All;
                this.importOptions = result.Import;
                this.exportOptions = result.Export;
                this.objectApiNames = this.objectOptions.map(option => option.value);
                this.showSpinner = false;
            })
            .catch(error => {
                console.error('Error loading action options:', error);
                this.showSpinner = false;
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: 'An error occurred during the operation',
                    variant: 'error'
                }));
            });
    }

    // Wire to get object information
    isObjectEnabled = false;
    @wire(getObjectInfos, { objectApiNames: '$objectApiNames' })
    objectInfos({ data, error }) {
        if (data) {
            console.log('Schema', JSON.stringify(data.results));

            const results = data.results;
            this.fieldInfoMap = {};
            results.forEach((entry, index) => {
                const objectApi = this.objectOptions[index].value;

                if (entry.statusCode === 200 && entry.result?.fields) {
                    const fields = Object.values(entry.result.fields).map(field => ({
                        apiName: field.apiName,
                        label: field.label,
                        dataType: field.dataType,
                        required: field.required,
                        updateable: field.updateable,
                        picklistValues: field.picklistValues?.map(p => p.label)
                    }));
                    this.fieldInfoMap[objectApi] = fields;
                } else {
                    this.fieldInfoMap[objectApi] = 'Error or No Access';
                }
            });
            this.isObjectEnabled = true;
        } else if (error) {
            console.error('getObjectInfos error:', error);
        }
    }

    renderedCallback() {
        if (!this.isfieldset && this.isObjectEnabled) {
            this.setfieldInfo();
        }
    }

    isfieldset = false;
    setfieldInfo() {
        if (this.isObjectEnabled && this.fieldInfoMap) {
            this.objectFieldAPIs = {};
            this.objectFieldAPIWithNames = {};

            Object.keys(this.fieldInfoMap).forEach(objectApi => {
                const fields = this.fieldInfoMap[objectApi];

                if (Array.isArray(fields)) {
                    this.objectFieldAPIs[objectApi] = [];
                    this.objectFieldAPIWithNames[objectApi] = {};

                    fields.forEach(field => {
                        this.objectFieldAPIs[objectApi].push(field.apiName);
                        this.objectFieldAPIWithNames[objectApi][field.apiName] = field.label;
                    });
                }
            });
            this.isfieldset = true;
        }
    }

    // ===== IMPORT FUNCTIONALITY =====

    // Handle action selection change
    handleActionChange(event) {
        this.selectedAction = event.detail.value;
        this.validateAllFields();
    }

    // Handle object selection change
    handleObjectChange(event) {
        this.selectedObject = event.detail.value;
        try {
            this.records = this.generateTypedRecordList(this.headers, this.parsedData);
             this.checkFieldCompatibility(this.records);
        } catch (error) {
            console.error('Error generating typed record list:', error);
        }
        this.validateFieldMappings();
    }

    // Handle data paste in textarea
    handleDataPaste(event) {
        const pastedText = event.target.value;
        if (pastedText && pastedText.trim()) {
            this.processExcelData(pastedText);
            event.target.value = '';
            setTimeout(() => {
                event.target.value = '';
            }, 100);
        }
    }

    // Process pasted Excel data
    processExcelData(data) {
        try {
            this.isReadOnly = false;
            this.records = {};
            this.initRecords = {};
            this.fieldMappings = [];
            this.parsedData = [];

            const lines = data.trim().split('\n');
            if (lines.length === 0) return;

            const headers = this.parseTabDelimitedLine(lines[0]);
            this.headers = headers;
            const dataRows = lines.slice(1).map(line =>
                this.parseTabDelimitedLine(line)
            ).filter(row => row.some(cell => cell.trim()));

            this.parsedData = dataRows;
            this.createFieldMappings(headers);
            this.initRecords = this.generateTypedRecordList(headers, dataRows);
            this.records = [...this.initRecords];
            this.formatDataForDisplay(this.initRecords);
            this.showSuccess = false;
            this.showError = false;

            
            this.checkFieldCompatibility(this.records);
        } catch (error) {
            console.error('Error processing Excel data:', error);
            this.dispatchEvent(new CustomEvent('showtoast', {
                detail: {
                    title: 'Error',
                    message: 'Failed to process pasted data. Please ensure data is in proper Excel format.',
                    variant: 'error'
                }
            }));
        }
    }

    @track showTypError = false;
    checkFieldCompatibility(record) {
    
    let records = [...record];


    if (records?.length > 0 && this.skippedapi?.length > 0) {
        records = records.map(record => {
            const newRecord = { ...record };
            this.skippedapi.forEach(fieldapi => {
                delete newRecord[fieldapi];
            });
            return newRecord;
        });
    }

    this.showTypError = false;

    for (let i = 0; i < records.length; i++) {
         const record = records[i];
        for (const field in record) {
            const fieldType = this.getFieldType(field); 
            const originalValue = record[field];

            const converted = this.convertValueByTypeTest(originalValue, fieldType);

            if (converted !== originalValue) {
                // Means conversion failed silently and returned original value
                this.errorMsg = `Invalid value "${originalValue}" for field "${field}" on row ${i + 1}`;
                this.showTypError = true;
            }
        }
    }
}



    // Get the data type of a field based on the selected object
    getFieldType(fieldApiName) {
        // Use selectedExportObject for export functionality, selectedObject for import
        const objectToUse = this.selectedExportObject || this.selectedObject;
        const fields = this.fieldInfoMap[objectToUse] || [];
        const field = fields.find(f => f.apiName === fieldApiName);
        return field ? field.dataType : null;
    }


    convertValueByTypeTest(value, type) {
        if (value === null || value === undefined) return null;

        const trimmed = value.toString().trim();

        switch (type) {
            case 'Boolean':
                return ['true', '1', 'yes'].includes(trimmed.toLowerCase());
            case 'Double':
            case 'Currency':
            case 'Percent': {
                const num = parseFloat(trimmed);
                // If NaN, return null or empty string
                return isNaN(num) ? null : num;
            }
            case 'Integer':
                const intVal = Number(trimmed);
                return Number.isInteger(intVal) ? intVal : null;
            case 'Date':
                return /^\d{4}-\d{2}-\d{2}$/.test(trimmed) ? trimmed : null;
            case 'Datetime':
                return trimmed;
            case 'Picklist':
            case 'String':
            default:
                return trimmed;
        }
    }



    // Convert a value based on its Salesforce field type
    convertValueByType(value, type) {
    if (value === null || value === undefined || value === '') return null;

    const trimmed = value.toString().trim();

    switch (type) {
        case 'Boolean': {
            const lower = trimmed.toLowerCase();
            return ['true', '1', 'yes'].includes(lower) ? true :
                   ['false', '0', 'no'].includes(lower) ? false :
                   value; // return original if invalid
        }

        case 'Double':
        case 'Currency':
        case 'Percent': {
            const num = parseFloat(trimmed);
            return isNaN(num) ? value : num;
        }

        case 'Integer': {
            const intVal = Number(trimmed);
            return Number.isInteger(intVal) ? intVal : value;
        }

        case 'Date': {
            const isValidDate = /^\d{4}-\d{2}-\d{2}$/.test(trimmed);
            return isValidDate ? trimmed : value;
        }

        case 'Datetime': {
            // Optional: add stricter validation if needed
            return trimmed;
        }

        case 'Picklist':
        case 'String':
        default:
            return trimmed;
    }
}


    // Wrapper to get type and convert a value
    convertFieldValue(fieldApiName, value) {
        const type = this.getFieldType(fieldApiName);
        return this.convertValueByType(value, type);
    }

    // Generates typed records from headers and raw row values
    generateTypedRecordList(headers, rows) {
        return rows.map(row => {
            const record = {};
            headers.forEach((header, index) => {
                const rawValue = row[index];
                const converted = this.convertFieldValue(header, rawValue);
                record[header] = converted;
            });
            return record;
        });
    }

    // Parse tab-delimited line handling quoted values
    parseTabDelimitedLine(line) {
        const result = [];
        let current = '';
        let inQuotes = false;

        for (let i = 0; i < line.length; i++) {
            const char = line[i];

            if (char === '"') {
                inQuotes = !inQuotes;
            } else if (char === '\t' && !inQuotes) {
                result.push(current.trim());
                current = '';
            } else {
                current += char;
            }
        }

        result.push(current.trim());
        return result;
    }

    // Create field mappings based on headers
    fieldmap;

    createFieldMappings(headers) {
        const availableFields = this.objectFieldAPIs[this.selectedObject] || [];
        this.fieldmap = this.fieldmap || {};

        this.fieldMappings = headers.map((header, index) => {
            const isValid = availableFields.includes(header);

            if (!(header in this.fieldmap)) {
                this.fieldmap[header] = index;
            }

            return {
                id: index,
                label: header,
                value: header,
                checkedKey: header === 'Id' ? true : false,
                keyvalue: header,
                isValid: isValid,
                isSkipped: false,
                errorMessage: isValid ? '' : 'Error: Unknown field name',
                availableOptions: availableFields.map(field => ({ label: field, value: field })),
                // New properties for search functionality
                searchValue: header, // Initialize with the header name
                filteredOptions: [],
                showDropdown: false
            };
        });

        this.validateAllFields();
    }

    // Format data for display in the Data Information section
formatDataForDisplay(record) {
    let records = [...record];

    if (!records || records.length === 0) {
        this.formattedDataForDisplay = '<p>No data to display</p>';
        return;
    }

    if (records?.length > 0 && this.skippedapi?.length > 0) {
        records = records.map(record => {
            const newRecord = { ...record };
            this.skippedapi.forEach(fieldapi => {
                delete newRecord[fieldapi];
            });
            return newRecord;
        });
    }

    // Get all unique headers from all records combined
    const headersSet = new Set();
    records.forEach(record => {
        Object.keys(record).forEach(key => headersSet.add(key));
    });
    const headers = Array.from(headersSet);

    let formattedHtml = '<table style="width: 100%; border-collapse: collapse;">';

    // Header row with sticky style
    formattedHtml += '<thead><tr>';
    headers.forEach(header => {
        formattedHtml += `<th style="
            position: sticky;
            top: 0;
            background-color: #f2f2f2;
            border: 1px solid #ddd;
            padding: 8px;
            font-weight: bold;
            z-index: 1;
        ">${header}</th>`;
    });
    formattedHtml += '</tr></thead>';

    // Data rows (uniform td styling)
    formattedHtml += '<tbody>';
    records.forEach(record => {
        formattedHtml += '<tr>';
        headers.forEach(header => {
            const cell = record[header] !== undefined && record[header] !== null ? record[header] : '';
            formattedHtml += `<td style="border: 1px solid #ddd; padding: 8px;">${cell}</td>`;
        });
        formattedHtml += '</tr>';
    });
    formattedHtml += '</tbody>';

    formattedHtml += '</table>';
    this.formattedDataForDisplay = formattedHtml;
}

    // Handle skip field
    handleSkipField(event) {
        const fieldId = parseInt(event.target.dataset.fieldId);
        const fieldlabel = event.target.dataset.fieldlabel;

        let fieldapi;

        this.fieldMappings = this.fieldMappings.map(mapping => {
            if (mapping.label === fieldlabel) {
                fieldapi = mapping.value;
                return {
                    ...mapping,
                    isSkipped: true,
                    isValid: true
                };
            }
            return mapping;
        });

        this.skippedapi.push(fieldapi);
        this.formatDataForDisplay(this.initRecords);
        this.validateAllFields();
        this.checkFieldCompatibility(this.records);
    }

    handleUnskipField(event) {
        const fieldId = parseInt(event.target.dataset.fieldId);
        const fieldlabel = event.target.dataset.fieldlabel;
        let fieldapi;

        this.fieldMappings = this.fieldMappings.map(mapping => {
            if (mapping.label === fieldlabel) {
                fieldapi = mapping.value;
                return {
                    ...mapping,
                    isSkipped: false,
                    isValid: this.checkValidity(fieldapi, this.objectFieldAPIs[this.selectedObject])
                };
            }
            return mapping;
        });
        this.skippedapi = this.skippedapi.filter(api => api !== fieldapi);

        this.formatDataForDisplay(this.initRecords);
        this.validateAllFields();
         this.checkFieldCompatibility(this.records);
    }

    checkValidity(fieldapi, availableFields) {
        return availableFields.includes(fieldapi);
    }

    // Validate field mappings when object changes
    validateFieldMappings() {
        if (this.fieldMappings.length === 0) return;

        const availableFields = this.objectFieldAPIs[this.selectedObject] || [];

        this.fieldMappings = this.fieldMappings.map(mapping => {
            const isValid = availableFields.includes(mapping.value);
            return {
                ...mapping,
                isValid: mapping.isSkipped || isValid,
                errorMessage: (mapping.isSkipped || isValid) ? '' : 'Error: Unknown field name'
            };
        });

        this.validateAllFields();
    }

    // Validate all fields
    validateAllFields() {
        if (this.fieldMappings.length === 0) {
            this.isAllFieldsValid = false;
            return;
        }

        this.isAllFieldsValid = this.fieldMappings.every(mapping => mapping.isValid);
    }

    handleFieldSearch(event) {
        const searchKey = (event.target.value || '').toLowerCase();
        const fieldId = parseInt(event.target.dataset.fieldId);
        const fieldLabel = event.target.dataset.fieldlabel;
        const newValue = event.target.value;

        // Get available options for the selected object
        const availableOptions = this.getoptions || [];

        this.fieldMappings = this.fieldMappings.map(mapping => {
            if (mapping.label === fieldLabel) {
                const filtered = availableOptions.filter(opt =>
                    opt.label.toLowerCase().includes(searchKey)
                );
                const isValid = this.objectFieldAPIs[this.selectedObject].includes(newValue);

                return {
                    ...mapping,
                    searchValue: searchKey,
                    isValid: isValid,
                    errorMessage: isValid ? '' : 'Error: Unknown field name',
                    filteredOptions: filtered,
                    showDropdown: searchKey.length > 0 && filtered.length > 0
                };
            }
            return mapping;
        });

        this.validateAllFields();

    }


    regenerateRecordsFromMapping() {
        return this.parsedData.map(row => {
            const record = {};
            this.fieldMappings.forEach((mapping, index) => {
                if (!mapping.isSkipped && mapping.isValid) {
                    const fieldApi = mapping.value;
                    const rawValue = row[index];
                    const converted = this.convertFieldValue(fieldApi, rawValue);
                    record[fieldApi] = converted;
                }
            });
            return record;
        });
    }



    // CORRECTED: Handle field selection
    handleFieldSelect(event) {
        const newValue = event.currentTarget.dataset.value;
        const label = event.currentTarget.dataset.label;
        const fieldId = parseInt(event.currentTarget.dataset.fieldId);
        const fieldlabel = event.currentTarget.dataset.fieldlabel;

        // Validate the selected field
        const isValid = this.objectFieldAPIs[this.selectedObject] &&
            this.objectFieldAPIs[this.selectedObject].includes(newValue);

        this.fieldMappings = this.fieldMappings.map(mapping => {
            if (mapping.label === fieldlabel) {
                return {
                    ...mapping,
                    value: newValue,
                    searchValue: label, // Display the selected field label
                    isValid: isValid,
                    errorMessage: isValid ? '' : 'Error: Unknown field name',
                    filteredOptions: [], // Clear filtered options
                    showDropdown: false // Hide dropdown after selection
                };
            }
            return mapping;
        });
        this.records = this.regenerateRecordsFromMapping();
        this.checkFieldCompatibility(this.records);

        this.validateAllFields();
    }

    // Additional method to handle clearing search
    handleClearFieldSearch(event) {
        const fieldId = parseInt(event.target.dataset.fieldId);
        const fieldLabel = event.target.dataset.fieldlabel;

        this.fieldMappings = this.fieldMappings.map(mapping => {
            if (mapping.label === fieldLabel) {
                return {
                    ...mapping,
                    searchValue: '',
                    filteredOptions: [],
                    showDropdown: false
                };
            }
            return mapping;
        });
    }

    // Method to handle focus out of search input
    handleFieldSearchBlur(event) {
        // Delay hiding dropdown to allow for selection
        setTimeout(() => {
            const fieldId = parseInt(event.target.dataset.fieldId);
            const fieldLabel = event.target.dataset.fieldlabel;

            this.fieldMappings = this.fieldMappings.map(mapping => {
                if (mapping.id === fieldId && mapping.label === fieldLabel) {
                    return {
                        ...mapping,
                        showDropdown: false
                    };
                }
                return mapping;
            });
        }, 200);
    }

    // Handle DML operation call
    handleDMLOperationCall() {
        this.showSuccess = false;
        this.showError = false;

        let records = [...this.records];

        if (!records || records.length === 0) {
            this.showToast('Error', 'No Records found', 'error', 'sticky');
            return;
        }

        if (records?.length > 0) {
            records = records.map(record => {
                const newRecord = { ...record };

                // Remove skipped fields
                if (this.skippedapi?.length > 0) {
                    this.skippedapi.forEach(fieldapi => {
                        delete newRecord[fieldapi];
                    });
                }

                // Safely remove Id if it's an empty string
                if ('Id' in newRecord && newRecord.Id === '') {
                    delete newRecord.Id;
                }

                // Add sobjectType
                newRecord.sobjectType = this.selectedObject;

                return newRecord;
            });
        }

        this.showSpinner = true;
        handleDMLOperation({
            records: records,
            action: this.selectedAction,
            objectApiName: this.selectedObject,

        })
            .then(result => {
                console.log('Success:', result);
                this.showSpinner = false;
                this.showToast('Success', 'Records ' + this.selectedAction + 'ed successfully!', 'success');
                this.showSuccess = true;
                this.isReadOnly = true;
                this.formatDataForDisplay(result);

            })
            .catch(error => {
                this.showSpinner = false;
                console.error('Error:', error.body ? error.body.message : error.message);

                const messages = reduceErrors(error);

                // Use first message if messages is an array with at least one element
                const msg = Array.isArray(messages) && messages.length > 0
                    ? messages[0]
                    : (error.body?.message || error.message || 'Failed to ' + this.selectedAction + ' records.');

                this.showToast('Error', msg, 'error');
                this.errorMsg = msg;
                this.showError = true;
            });

    }

    // ===== EXPORT FUNCTIONALITY =====

    // Handle export object change
    handleExportObjectChange(event) {
        this.selectedExportObject = event.detail.value;
        this.loadAvailableFields();
        this.clearExportData();
    }

    // Load available fields for the selected object
    loadAvailableFields() {
        if (!this.selectedExportObject) return;

        const fields = this.fieldInfoMap[this.selectedExportObject] || [];

        if (Array.isArray(fields)) {
            this.availableFields = fields.map(field => ({
                label: field.label,
                value: field.apiName,
                selected: false,
                dataType: field.dataType
            }));
        } else {
            this.availableFields = [];
        }

        this.selectedFields = [];
        this.updateQueryPreview();
    }

    // Handle field selection
    handleFieldSelection(event) {
        const fieldName = event.target.dataset.fieldName;
        const isChecked = event.target.checked;

        this.availableFields = this.availableFields.map(field => {
            if (field.value === fieldName) {
                return { ...field, selected: isChecked };
            }
            return field;
        });

        this.selectedFields = this.availableFields
            .filter(field => field.selected)
            .map(field => field.value);

        this.updateQueryPreview();
    }

    // Handle select all fields
    handleSelectAllFields() {

        this.availableFields = this.availableFields.map(field => {
            const isAvoided = this.fieldtoavoid.includes(field.value);
            return {
                ...field,
                selected: !isAvoided
            };
        });

        // Only add selected fields to selectedFields
        this.selectedFields = this.availableFields
            .filter(field => field.selected)
            .map(field => field.value);


        this.updateQueryPreview();
    }

    // Handle clear all fields
    handleClearAllFields() {
        this.availableFields = this.availableFields.map(field => ({
            ...field,
            selected: false
        }));

        this.selectedFields = [];
        this.updateQueryPreview();
    }

    // Handle filter logic change
    handleFilterLogicChange(event) {
        this.filterLogic = event.detail.value;
        this.updateQueryPreview();
    }

    // Handle add condition
    handleAddCondition() {
        this.conditionCounter++;

        const newCondition = {
            id: this.conditionCounter,
            number: this.conditionCounter,
            field: '',
            operator: '',
            value: '',
            fieldType: '',
            operatorOptions: [],
            valueInputType: 'text',
            valueOptions: [],
            showValueInput: true
        };

        this.filterConditions = [...this.filterConditions, newCondition];
        this.updateQueryPreview();
    }

    handleDeleteCondition(event) {
        const conditionId = parseInt(event.target.dataset.conditionId);

        // Filter out the deleted condition
        let updatedConditions = this.filterConditions.filter(condition => condition.id !== conditionId);

        // Re-index both id and number
        updatedConditions = updatedConditions.map((condition, index) => ({
            ...condition,
            id: index + 1,
            number: index + 1
        }));

        this.filterConditions = updatedConditions;
        this.conditionCounter = updatedConditions.length; // ensure counter matches

        this.updateQueryPreview();
    }


    // Handle condition field change - UPDATED FOR DYNAMIC OPERATORS
    handleConditionFieldChange(event) {
        const conditionId = parseInt(event.target.dataset.conditionId);
        const fieldValue = event.detail.value;

        // Get field data type using existing getFieldType method
        const fieldType = this.getFieldType(fieldValue);

        this.filterConditions = this.filterConditions.map(condition => {
            if (condition.id === conditionId) {
                return {
                    ...condition,
                    field: fieldValue,
                    fieldType: fieldType,
                    operator: '',
                    value: '',
                    operatorOptions: this.getOperatorsByFieldType(fieldType),
                    valueInputType: this.getValueInputType(fieldType),
                    valueOptions: this.getValueOptions(fieldType, fieldValue),
                    showValueInput: true
                };
            }
            return condition;
        });

        this.updateQueryPreview();
    }

    // NEW METHOD: Get operators based on field type
    getOperatorsByFieldType(fieldType) {
        switch (fieldType) {
            case 'Boolean':
                return [
                    { label: 'Equals', value: '=' },
                    { label: 'Not Equals', value: '!=' },
                    { label: 'Is Null', value: 'IS_NULL' },
                    { label: 'Is Not Null', value: 'IS_NOT_NULL' }
                ];
            case 'String':
            case 'Textarea':
            case 'TextArea':
            case 'Picklist':
            case 'Email':
            case 'Phone':
            case 'Url':
                return [
                    { label: 'Equals', value: '=' },
                    { label: 'Not Equals', value: '!=' },
                    { label: 'Contains', value: 'LIKE_CONTAINS' },
                    { label: 'Starts With', value: 'LIKE_STARTS' },
                    { label: 'Ends With', value: 'LIKE_ENDS' },
                    { label: 'Is Null', value: 'IS_NULL' },
                    { label: 'Is Not Null', value: 'IS_NOT_NULL' }
                ];
            case 'Double':
            case 'Currency':
            case 'Percent':
            case 'Integer':
                return [
                    { label: 'Equals', value: '=' },
                    { label: 'Not Equals', value: '!=' },
                    { label: 'Greater Than', value: '>' },
                    { label: 'Greater Than or Equal', value: '>=' },
                    { label: 'Less Than', value: '<' },
                    { label: 'Less Than or Equal', value: '<=' },
                    { label: 'Is Null', value: 'IS_NULL' },
                    { label: 'Is Not Null', value: 'IS_NOT_NULL' }
                ];
            case 'Date':
            case 'DateTime':
                return [
                    { label: 'Equals', value: '=' },
                    { label: 'Not Equals', value: '!=' },
                    { label: 'Greater Than', value: '>' },
                    { label: 'Greater Than or Equal', value: '>=' },
                    { label: 'Less Than', value: '<' },
                    { label: 'Less Than or Equal', value: '<=' },
                    { label: 'Is Null', value: 'IS_NULL' },
                    { label: 'Is Not Null', value: 'IS_NOT_NULL' }
                ];
            default:
                return [
                    { label: 'Equals', value: '=' },
                    { label: 'Not Equals', value: '!=' },
                    { label: 'Is Null', value: 'IS_NULL' },
                    { label: 'Is Not Null', value: 'IS_NOT_NULL' }
                ];
        }
    }

    // NEW METHOD: Get value input type based on field type
    getValueInputType(fieldType) {
        switch (fieldType) {
            case 'Boolean':
                return 'combobox';
            case 'Date':
                return 'date';
            case 'DateTime':
                return 'datetime-local';
            case 'Double':
            case 'Currency':
            case 'Percent':
            case 'Integer':
                return 'number';
            default:
                return 'text';
        }
    }

    // NEW METHOD: Get value options for boolean and picklist fields
    getValueOptions(fieldType, fieldApiName) {
        if (fieldType === 'Boolean') {
            return [
                { label: 'True', value: 'true' },
                { label: 'False', value: 'false' }
            ];
        }

        if (fieldType === 'Picklist') {
            const fields = this.fieldInfoMap[this.selectedExportObject] || [];
            const field = fields.find(f => f.apiName === fieldApiName);
            if (field && field.picklistValues) {
                return field.picklistValues.map(value => ({
                    label: value,
                    value: value
                }));
            }
        }

        return [];
    }

    // Handle condition operator change - UPDATED FOR NULL CHECKS
    handleConditionOperatorChange(event) {
        const conditionId = parseInt(event.target.dataset.conditionId);
        const operatorValue = event.detail.value;

        this.filterConditions = this.filterConditions.map(condition => {
            if (condition.id === conditionId) {
                const showValueInput = !['IS_NULL', 'IS_NOT_NULL'].includes(operatorValue);
                return {
                    ...condition,
                    operator: operatorValue,
                    value: showValueInput ? condition.value : '',
                    showValueInput: showValueInput
                };
            }
            return condition;
        });

        this.updateQueryPreview();
    }

    // Handle condition value change
    handleConditionValueChange(event) {
        const conditionId = parseInt(event.target.dataset.conditionId);
        const value = event.detail.value || event.target.value;

        this.filterConditions = this.filterConditions.map(condition => {
            if (condition.id === conditionId) {
                return {
                    ...condition,
                    value: value
                };
            }
            return condition;
        });

        this.updateQueryPreview();
    }

    // Handle query limit change
    handleQueryLimitChange(event) {
        this.queryLimit = event.detail.value;
        this.updateQueryPreview();
    }

    // Handle toggle custom query
    handleToggleCustomQuery() {
        this.isCustomQuery = !this.isCustomQuery;
        if (!this.isCustomQuery) {
            this.customQuery = '';
            this.updateQueryPreview();
        }
    }

    // Handle query preview change (for custom query)
    handleQueryPreviewChange(event) {
        this.customQuery = event.detail.value;
    }

    // Update query preview
    updateQueryPreview() {
        if (this.isCustomQuery) {
            this.previewQuery = this.customQuery;
            return;
        }

        if (!this.selectedExportObject || this.selectedFields.length === 0) {
            this.previewQuery = '';
            return;
        }

        let query = `SELECT Id, ${this.selectedFields.join(', ')} FROM ${this.selectedExportObject}`;

        // Add WHERE clause if conditions exist
        if (this.filterConditions.length > 0) {
            const whereClause = this.buildWhereClause();
            if (whereClause) {
                query += ` WHERE ${whereClause}`;
            }
        }

        // Add LIMIT clause if specified
        if (this.queryLimit && parseInt(this.queryLimit) > 0) {
            query += ` LIMIT ${this.queryLimit}`;
        }

        this.previewQuery = query;
    }

    // Build WHERE clause from conditions - UPDATED FOR PROPER SOQL SYNTAX
    buildWhereClause() {
        const validConditions = this.filterConditions.filter(condition =>
            condition.field && condition.operator && (condition.showValueInput === false || condition.value !== '')
        );

        if (validConditions.length === 0) return '';

        const conditionStrings = validConditions.map(condition => {
            const field = condition.field;
            const operator = condition.operator;
            const value = condition.value;
            const fieldType = condition.fieldType;

            // Handle null checks
            if (operator === 'IS_NULL') {
                return `${field} = NULL`;
            }
            if (operator === 'IS_NOT_NULL') {
                return `${field} != NULL`;
            }

            // Handle LIKE operators for string fields
            if (operator === 'LIKE_CONTAINS') {
                return `${field} LIKE '%${value}%'`;
            }
            if (operator === 'LIKE_STARTS') {
                return `${field} LIKE '${value}%'`;
            }
            if (operator === 'LIKE_ENDS') {
                return `${field} LIKE '%${value}'`;
            }

            // Handle value formatting based on field type
            let formattedValue = value;

            if (['String', 'Textarea', 'TextArea', 'Picklist', 'Email', 'Phone', 'Url', 'Reference'].includes(fieldType)) {
                formattedValue = `'${value}'`;
            } else if (fieldType === 'Boolean') {
                formattedValue = value === 'true' ? 'true' : 'false';
            } else if (fieldType === 'Date') {
                formattedValue = value; // Date should not be quoted in SOQL
            } else if (fieldType === 'DateTime') {
                try {
                    const isoString = new Date(value).toISOString(); // Converts to '2025-07-15T08:11:00.000Z'
                    formattedValue = `${isoString}`;
                } catch (e) {
                    console.error(`Invalid DateTime for field ${field}:`, value);
                    return; // Skip this filter if it's invalid
                }
            } else if (['Double', 'Currency', 'Percent', 'Integer'].includes(fieldType)) {
                formattedValue = value; // Numbers should not be quoted
            }

            return `${field} ${operator} ${formattedValue}`;
        });

        // Use filter logic if provided, otherwise use AND
        if (this.filterLogic && this.filterLogic.trim()) {
            return this.applyFilterLogic(conditionStrings);
        } else {
            return conditionStrings.join(' AND ');
        }
    }

    // Apply custom filter logic
    applyFilterLogic(conditionStrings) {
        let logic = this.filterLogic;

        conditionStrings.forEach((condition, index) => {
            const placeholder = new RegExp(`\\b${index + 1}\\b`, 'g');
            logic = logic.replace(placeholder, `(${condition})`);
        });

        return logic;
    }

    // Handle export data
    handleExportData() {
        if (!this.selectedExportObject || this.selectedFields.length === 0) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'Error',
                message: 'Please select an object and at least one field',
                variant: 'error'
            }));
            return;
        }

        this.showSpinner = true;

        const queryToExecute = this.isCustomQuery ? this.customQuery : this.previewQuery;

        getFieldData({ queryString: queryToExecute })
            .then(result => {
                this.showSpinner = false;

                this.exportResults = result.record;
                this.recordCount = result.record ? result.record.length : 0;
                this.showNoResults = this.recordCount === 0;
                this.formatExportDataForDisplay(result.record);

            })
            .catch(error => {
                this.showSpinner = false;
                console.error('Export Error:', error);
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: 'An error occurred during export',
                    variant: 'error'
                }));
            });
    }

    // Format export data for display
   formatExportDataForDisplay(records) {
    if (!records || records.length === 0) {
        this.formattedExportData = '<p>No data to display</p>';
        return;
    }

    const headersSet = new Set();
    records.forEach(record => {
        Object.keys(record).forEach(key => headersSet.add(key));
    });
    const headers = Array.from(headersSet);

    let formattedHtml = '<table style="width: 100%; border-collapse: collapse;">';

    // Header row
    formattedHtml += '<thead><tr>';
    headers.forEach(header => {
        formattedHtml += `<th style="
            position: sticky;
            top: 0;
            background-color: #f2f2f2;
            border: 1px solid #ddd;
            padding: 8px;
            font-weight: bold;
            z-index: 1;
        ">${header}</th>`;
    });
    formattedHtml += '</tr></thead>';

    // Data rows
    formattedHtml += '<tbody>';
    records.forEach(record => {
        formattedHtml += '<tr>';
        headers.forEach(header => {
            const cell = record[header] !== undefined && record[header] !== null ? record[header] : '';
            formattedHtml += `<td style="border: 1px solid #ddd; padding: 8px;">${cell}</td>`;
        });
        formattedHtml += '</tr>';
    });
    formattedHtml += '</tbody>';

    formattedHtml += '</table>';
    this.formattedExportData = formattedHtml;
}

    // Clear export data
    clearExportData() {
        this.selectedFields = [];
        this.filterConditions = [];
        this.previewQuery = '';
        this.exportResults = null;
        this.formattedExportData = '';
        this.recordCount = 0;
        this.showNoResults = false;
        this.conditionCounter = 0;
    }

    downloadCSV() {
        if (!this.exportResults || this.exportResults.length === 0) {
            this.showToast('Error', 'No data to download', 'error');
            return;
        }

        try {
            // Generate CSV headers
            const headersSet = new Set();
            this.exportResults.forEach(record => {
                Object.keys(record).forEach(key => headersSet.add(key));
            });
            const headers = Array.from(headersSet);
            let csvContent = headers.join(',') + '\n';

            // Add each row
            this.exportResults.forEach(record => {
                const row = headers.map(header => {
                    const value = record[header];
                    if (value === null || value === undefined) return '';
                    let stringValue = value.toString();

                    stringValue = stringValue.replace(/"/g, '""'); // Escape quotes
                    stringValue = stringValue.replace(/\r?\n/g, ' '); // Remove newlines

                    // Wrap in quotes if it contains commas or quotes
                    if (stringValue.includes(',') || stringValue.includes('"')) {
                        stringValue = `"${stringValue}"`;
                    }

                    return stringValue;
                });
                csvContent += row.join(',') + '\n';
            });

            // Create download link
            const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
            const url = URL.createObjectURL(blob);
            const link = document.createElement('a');
            link.setAttribute('href', url);
            link.setAttribute('download', this.fileName || 'data.csv');
            link.style.visibility = 'hidden';

            document.body.appendChild(link);
            link.click();
            document.body.removeChild(link);
        } catch (error) {
            console.error('downloadCSV error:', error);
            this.showToast('Error', 'Failed to download CSV', 'error');
        }
    }


    copyToClipboard() {
        if (!this.exportResults || this.exportResults.length === 0) {
            this.showToast('Error', 'No data to copy', 'error');
            return;
        }

        try {
            const headersSet = new Set();
            this.exportResults.forEach(record => {
                Object.keys(record).forEach(key => headersSet.add(key));
            });
            const headers = Array.from(headersSet);

            let tsvContent = headers.join('\t') + '\n';

            this.exportResults.forEach(record => {
                const row = headers.map(header => {
                    const value = record[header];
                    if (value === null || value === undefined) return '';
                    let stringValue = value.toString();

                    stringValue = stringValue.replace(/\t/g, ' ').replace(/\r?\n/g, ' ');

                    if (/^[=+\-@]/.test(stringValue)) {
                        stringValue = `'${stringValue}`;
                    }

                    if (stringValue.includes('\t')) {
                        stringValue = `"${stringValue}"`;
                    }

                    return stringValue;
                });
                tsvContent += row.join('\t') + '\n';
            });

            if (navigator.clipboard && window.isSecureContext) {
                navigator.clipboard.writeText(tsvContent).then(() => {
                    this.showToast('Success', 'Data copied to clipboard. You can now paste it into Excel.', 'success');
                }).catch(err => {
                    console.error('Clipboard error:', err);
                    this.showToast('Error', 'Failed to copy to clipboard', 'error');
                });
            } else {
                const textArea = document.createElement('textarea');
                textArea.value = tsvContent;
                textArea.style.position = 'fixed';
                textArea.style.left = '-999999px';
                textArea.style.top = '-999999px';
                document.body.appendChild(textArea);
                textArea.focus();
                textArea.select();

                const successful = document.execCommand('copy');
                document.body.removeChild(textArea);

                if (successful) {
                    this.showToast('Success', 'Data copied to clipboard. You can now paste it into Excel.', 'success');
                } else {
                    this.showToast('Error', 'Failed to copy to clipboard', 'error');
                }
            }
        } catch (error) {
            console.error('copyToClipboard error:', error);
            this.showToast('Error', 'An error occurred while copying data', 'error');
        }
    }

}