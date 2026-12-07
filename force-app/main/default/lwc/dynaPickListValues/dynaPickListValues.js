import { LightningElement, api, track, wire } from 'lwc';
import { getPicklistValuesByRecordType } from 'lightning/uiObjectInfoApi';

const MASTER_RECORD_TYPE_ID = '012000000000000AAA';
const NONE_OPTION = { label: '--None--', value: '' };

export default class DynaPickListValues extends LightningElement {

    @api objectApiName;
    @api recordTypeId;
    @api controllerFieldApiName;
    @api controllerFieldLabel;
    @api dependentFieldApiName;
    @api dependentFieldLabel;
    @api hlpTxt;
    @api required = false;
    @api disabled = false;
    @api variant;
    @api mode; // 'controller' | 'dependent'

    @api
    get bypassValues() { return this._bypassValues; }
    set bypassValues(val) {
        this._bypassValues = Array.isArray(val)
            ? val
            : (val ? val.split(',').map(v => v.trim()) : []);
    }
    _bypassValues = [];

    @api
    get controllerValue() { return this._controllerValue; }
    set controllerValue(val) {
        const newVal = val ?? '';
        const changed = newVal !== this._controllerValue;
        this._controllerValue = newVal;
   
        if (this._picklistData) {
            if (this.mode === 'dependent') {
                this._buildDependentOptions(newVal);
                if (changed) this._dependentValue = '';
            }
        }
    }
    _controllerValue = '';

    @api
    get dependentValue() { return this._dependentValue; }
    set dependentValue(val) { this._dependentValue = val ?? ''; }
    @track _dependentValue = '';

    @api optionsConfig = [];

    @api
    get parentRecordData() { return this._parentRecordData; }
    set parentRecordData(val) {
        this._parentRecordData = val || {};
        if (this._picklistData) {
            this._buildControllerOptions();
            this._buildDependentOptions(this._controllerValue);
        }
    }
    _parentRecordData = {};

    @track controllingPicklist = [];
    @track dependentOptions = [];

    _picklistData = null;
    @track isReady = false;

    get effectiveRecordTypeId() {
        return this.recordTypeId || MASTER_RECORD_TYPE_ID;
    }

    get hasDependentField() {
        return !!this.dependentFieldApiName;
    }

    // Dependent combobox is disabled if no controller value selected
    get isDependentDisabled() {
        return this.disabled || !this._controllerValue;
    }

    // Show controller combobox
    get isControllerMode() {
        return this.mode === 'controller';
    }

    // Show dependent combobox — always render when mode=dependent (disable via isDependentDisabled)
    // Show dependent combobox only when controller has a value AND options exist
    get isDependentMode() {
        return this.mode === 'dependent' 
            && !!this._controllerValue 
            && this.dependentOptions.length > 1; // > 1 because NONE_OPTION is always present
    }

    @wire(getPicklistValuesByRecordType, {
        objectApiName: '$objectApiName',
        recordTypeId: '$effectiveRecordTypeId'
    })
    wiredPicklist({ error, data }) {
        if (data?.picklistFieldValues) {
            this._picklistData = data.picklistFieldValues;

            if (this.mode === 'controller') {
                this._buildControllerOptions();
            } else if (this.mode === 'dependent') {
                // Seed dependent options if controllerValue already set
                this._buildDependentOptions(this._controllerValue);
            }

            this.isReady = true;
        } else if (error) {
            console.error('[DynaPickListValues]', error);
        }
    }

    _buildControllerOptions() {
        const fieldData = this._picklistData?.[this.controllerFieldApiName];
        if (!fieldData) return;

        const options = [
            NONE_OPTION,
            ...fieldData.values
                .filter(o => !this._bypassValues.includes(o.value))
                .map(o => ({ label: o.label, value: o.value }))
        ];

        this.controllingPicklist = this._applyOptionsConfig(this.controllerFieldApiName, options);
    }

    _buildDependentOptions(controllerVal) {
        if (!this._picklistData) return;

        const depFieldData = this._picklistData[this.dependentFieldApiName];
        if (!depFieldData) return;

        if (controllerVal) {
            const controllerIndex = depFieldData.controllerValues[controllerVal];

            if (controllerIndex !== undefined) {
                const valid = depFieldData.values.filter(o => o.validFor.includes(controllerIndex));
                const options = [
                    NONE_OPTION,
                    ...valid.map(o => ({ label: o.label, value: o.value }))
                ];
                this.dependentOptions = this._applyOptionsConfig(this.dependentFieldApiName, options);
                return;
            }
        }

        // No controller value or no matching index → reset
        this.dependentOptions = [NONE_OPTION];
        this._dependentValue = '';
    }

    _applyOptionsConfig(fieldApiName, options) {
        if (!this.optionsConfig?.length) return options;

        let result = [...options];

        for (const rule of this.optionsConfig) {
            if (rule.field !== fieldApiName) continue;
            if (rule.condition && !this._eval(rule.condition)) continue;

            if (rule.action === 'add') {
                const existing = new Set(result.map(o => o.value));
                rule.options.forEach(o => {
                    if (!existing.has(o.value)) result.push(o);
                });
            } else if (rule.action === 'remove') {
                const toRemove = new Set(rule.options.map(o => o.value));
                result = result.filter(o => !toRemove.has(o.value));
            }
        }

        return result;
    }

    _eval(expression) {
        try {
            return new Function('rec', `return ${expression}`)(this._parentRecordData);
        } catch (e) {
            console.warn('[DynaPickListValues] optionsConfig condition error:', e);
            return false;
        }
    }

    handleControllerChange(event) {
        const val = event.detail.value;
        this._controllerValue = val;
        this._fire(this.controllerFieldApiName, val);
    }

    handleDependentChange(event) {
        const val = event.detail.value;
        this._dependentValue = val;
        this._fire(this.dependentFieldApiName, val);
    }

    _fire(fieldApiName, value) {
        this.dispatchEvent(new CustomEvent('change', {
            detail: { value, fieldName: fieldApiName },
            bubbles: true,
            composed: true
        }));
    }

    @api
    reportValidity() {
        let valid = true;
        this.template.querySelectorAll('lightning-combobox').forEach(c => {
            if (!c.reportValidity()) valid = false;
        });
        return valid;
    }
}