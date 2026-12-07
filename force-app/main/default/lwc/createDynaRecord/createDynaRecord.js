Author: "Muhammed Shafeen"
Version: "1.0"
Date: "2026-02-13"
Description: "Render Dynamic Record with support for nested related lists and file uploads"
Modification:
    Version: "1.1"; Date: "13 to 2026-02-17"; Description: "Initial Component Devlopment & Enhancement"
    Version: "1.2"; ModifiedBy: "Muhammed Shafeen"; Date: "2026-03-05"; Description: "DynaPicklist"
    Version: "1.3"; ModifiedBy: "Muhammed Shafeen"; Date: "2026-03-07"; Description: "Rule Engine"


import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';


export default class CreateDynaRecord extends LightningElement {

    @api objectApiName;
    @api recordTypeId;
    @api recordId;
    @api heading;
    @api parentApi;
    @api isrelatedlist;
    @api rowData;
    @api rowIndex;
    @api parentRecordData;

    @api
    get fieldsConfig() { return this._fieldsConfig; }
    set fieldsConfig(value) {
        if (value && !Array.isArray(value) && value.fieldsConfig) {
            this._rawRules = value.rules || null;
            this._fieldsConfig = value.fieldsConfig;
        } else {
            this._fieldsConfig = value;
        }
        this._rebuildRulesFn();
    }

    @api
    get inheritedRulesFn() { return this._inheritedRulesFn; }
    set inheritedRulesFn(fn) {
        this._inheritedRulesFn = fn;
        this._rebuildRulesFn();
    }

    get _rulesFn() { return this.__rulesFn || null; }

    _rebuildRulesFn() {
        const base = this._inheritedRulesFn || null;
        const own = {};
        if (this._rawRules && typeof this._rawRules === 'object') {
            Object.assign(own, this._rawRules);
        }
        if (Array.isArray(this._fieldsConfig)) {
            this._fieldsConfig.forEach(section => {
                if (section.rules && typeof section.rules === 'object') {
                    Object.assign(own, section.rules);
                }
            });
        }
        this.__rulesFn = RulesEngine.compile(Object.keys(own).length ? own : null, base);
    }

    _fieldsConfig;
    _rawRules;
    _inheritedRulesFn;
    __rulesFn;

    @track recordData = {};
    @track expandedSections = new Set();

    connectedCallback() {
        if (this._fieldsConfig && Array.isArray(this._fieldsConfig)) {
            this.expandedSections = new Set();
            this.initializeSections(this._fieldsConfig);
        }
        if (this.rowData) this.recordData = { ...this.rowData };
    }

    get containerClass() {
        return this.isrelatedlist ? 'related-list-container' : 'custom-accordion';
    }

    initializeSections(sections) {
        if (!sections) return;
        sections.forEach(section => {
            this.expandedSections.add(section.label);
            (section.fields || []).forEach(field => {
                if (field.relatedList && field.required) {
                    if (!this.recordData[field.api] || !Array.isArray(this.recordData[field.api])) {
                        this.recordData[field.api] = [{}];
                    }
                }
                if (field.fieldsConfig) this.initializeSections(field.fieldsConfig);
            });
        });
    }

    handleAccordionToggle(event) {
        const s = event.currentTarget.dataset.section;
        if (this.expandedSections.has(s)) this.expandedSections.delete(s);
        else this.expandedSections.add(s);
        this.expandedSections = new Set(this.expandedSections);
    }

    get finalRecord() {
        if (!this._fieldsConfig || !Array.isArray(this._fieldsConfig)) return [];

        return this._fieldsConfig.filter(section => this.isSectionVisible(section)) .map((section, si) => {
            
            const isExpanded = this.isrelatedlist ? true : this.expandedSections.has(section.label);
            const sectionKey = this.isrelatedlist
                ? `${this.parentApi}-${this.rowIndex}-section-${si}`
                : `section-${si}`;

            return {
                key: sectionKey,
                label: section.label,
                iconName: section.iconName || (isExpanded ? 'utility:chevrondown' : 'utility:chevronright'),
                chevronClass: isExpanded ? 'accordion-chevron expanded' : 'accordion-chevron',
                bodyClass: this.isrelatedlist
                    ? 'related-list-body'
                    : (isExpanded ? 'accordion-body expanded' : 'accordion-body collapsed'),
                fields: (section.fields || []).map((f, fi) => ({
                    ...f,
                    key: `${sectionKey}-field-${fi}`,
                    childRows: f.relatedList ? this.getChildRowsWithDelete(f) : [],
                    hasChildRows: f.relatedList ? (this.recordData[f.api] || []).length > 0 : false,
                    value: this.computedValue(f),
                    show: this.isFieldVisible(f),
                    required: this.isRequired(f),
                    disabled: this.isFieldDisabled(f),
                    error: this.validateField(f),
                    files: f.isFile ? (this.recordData.files?.find(g => g.label === f.label)?.files || []) : undefined,
                    variant: f.label ? (f.variant ? f.variant + ' ' : '') + 'label-hidden' : '',
                    controllerValue: (f.isPc || f.isDpPc) ? (this.recordData[f.controllerApi] ?? '') : undefined,
                    parentRecordData: (f.isPc || f.isDpPc) ? this.recordData : undefined,
                }))
            };
        });
    }

    getChildRowsWithDelete(field) {
        const prefix = this.isrelatedlist
            ? `${this.parentApi}-${this.rowIndex}-${field.api}`
            : field.api;
        return (this.recordData[field.api] || []).map((rowData, index) => ({
            key: `${prefix}-${index}`,
            data: rowData,
            index,
            displayIndex: index + 1,
            canDelete: !field.required || index > 0
        }));
    }

    _exec(expression) {
        return exec(expression, this.recordData, this.parentRecordData || {}, this._rulesFn);
    }

    computedValue(field) {
        if (field.computedValue) return this._exec(field.computedValue);
        return this.recordData[field.api] ?? field.value ?? '';
    }

    isRequired(field) {
        if (!field.conditionalRequired) return field.required ?? false;
        return this._exec(field.conditionalRequired);
    }

    isFieldDisabled(field) {
        if (!field.conditionalDisabled) return field.disabled ?? false;
        return this._exec(field.conditionalDisabled);
    }

    isFieldVisible(field) {
        if (field.conditionalVisible == null) return true;
        return this._exec(field.conditionalVisible);
    }

    isSectionVisible(section) {
    if (section.conditionalVisible == null) return true;
    return this._exec(section.conditionalVisible);
   }

    validateField(field) {
        if (!field.validate || !Array.isArray(field.validate)) return '';
        const errors = [];
        for (const rule of field.validate) {
            try {
                if (this._exec(rule.expression)) errors.push(rule.message);
            } catch (e) {
                console.warn('[validateField]', e);
            }
        }
        return errors.join(', ');
    }

    fieldchange(event) {
        const fieldName = event.detail?.fieldName ?? event.target?.fieldName ?? event.target?.dataset?.field;
        const fieldValue = event.detail?.value ?? event.detail?.recordId ?? event.target?.value;
        if (!fieldName) return;

        let rec = { ...this.recordData, [fieldName]: fieldValue };
        rec = this._clearDependentFields(rec, fieldName);
        this.recordData = rec;

        if (this.isrelatedlist && this.parentApi !== undefined && this.rowIndex !== undefined) {
            this.dispatchEvent(new CustomEvent('childrecordchange', {
                detail: { parentApi: this.parentApi, rowIndex: this.rowIndex, recordData: this.recordData },
                bubbles: true,
                composed: true
            }));
        }
    }

    _clearDependentFields(record, changed) {
        (this._fieldsConfig || [])
            .flatMap(s => s.fields || [])
            .filter(f => f.isDpPc && f.controllerApi === changed)
            .forEach(f => { record[f.api] = ''; });
        return record;
    }

    handleFileChange(event) {
        const label = event.detail.label;
        const newFiles = event.detail.files || [];
        const groups = [...(this.recordData.files || [])];
        const idx = groups.findIndex(g => g.label === label);
        if (idx > -1) groups[idx].files = newFiles;
        else groups.push({ label, files: newFiles });
        this.recordData = { ...this.recordData, files: groups };

        if (this.isrelatedlist && this.parentApi !== undefined && this.rowIndex !== undefined) {
            this.dispatchEvent(new CustomEvent('childrecordchange', {
                detail: { parentApi: this.parentApi, rowIndex: this.rowIndex, recordData: this.recordData },
                bubbles: true,
                composed: true
            }));
        }
    }

    handleChildRecordChange(event) {
        const { parentApi, rowIndex, recordData } = event.detail;
        event.stopPropagation();
        if (this.recordData[parentApi] && Array.isArray(this.recordData[parentApi])) {
            const rows = [...this.recordData[parentApi]];
            rows[rowIndex] = recordData;
            this.recordData = { ...this.recordData, [parentApi]: rows };
        }
    }

    addChildRow(event) {
        const api = event.target.dataset.api;
        this.recordData = { ...this.recordData, [api]: [...(this.recordData[api] || []), {}] };
    }

    deleteChildRow(event) {
        const api = event.target.dataset.api;
        const index = parseInt(event.target.dataset.index, 10);
        const rows = [...(this.recordData[api] || [])];
        if (this.isFieldRequired(api) && index === 0 && rows.length === 1) return;
        rows.splice(index, 1);
        this.recordData = { ...this.recordData, [api]: rows };
    }

    isFieldRequired(fieldApi, sections = null) {
        const list = sections || this._fieldsConfig;
        if (!list) return false;
        for (const section of list) {
            for (const field of (section.fields || [])) {
                if (field.api === fieldApi) return field.required || false;
                if (field.fieldsConfig) {
                    const r = this.isFieldRequired(fieldApi, field.fieldsConfig);
                    if (r !== false) return r;
                }
            }
        }
        return false;
    }

    @api
    getRecord() {
        if (!Array.isArray(this.finalRecord)) return {};
        const children = Array.from(this.template.querySelectorAll('c-create-dyna-record'));
        return this.finalRecord.reduce((rec, section) => {
            (section.fields || []).forEach(f => {
                if (f.relatedList) {
                    rec[f.api] = children
                        .filter(c => c.parentApi === f.api)
                        .map(c => c.getRecord?.())
                        .filter(d => d && Object.keys(d).length > 0);
                } else if (f.isFile) {
                    rec['files'] = [...(this.recordData?.files || [])];
                } else if (f.isDpPc) {
                    rec[f.controllerApi] = this.recordData?.[f.controllerApi] ?? '';
                    rec[f.api] = this.recordData?.[f.api] ?? '';
                } else if (f.api) {
                    rec[f.api] = this.recordData?.[f.api] ?? f.value ?? '';
                }
            });
            return rec;
        }, {});
    }

    @api
    validate() {
        const ok = this.validateAll();
        if (!ok) this.expandedSections = new Set(this.finalRecord.map(s => s.label));
        return ok;
    }

    validateAll() {
        if (!this.isInputValid()) return false;
        const children = Array.from(this.template.querySelectorAll('c-create-dyna-record'));
        const uploads = Array.from(this.template.querySelectorAll('c-dyna-file-upload'));

        for (const section of (this.finalRecord || [])) {
            for (const f of (section.fields || [])) {
                if (f.relatedList) {
                    for (const c of children.filter(c => c.parentApi === f.api)) {
                        if (!c.validate()) return false;
                    }
                } else if (f.isFile) {
                    for (const u of uploads.filter(u => u.label === f.label)) {
                        const { isValid } = u.validate();
                        if (!isValid) {
                            this.showToast('Error', 'Please upload required files for ' + f.label, 'error');
                            return false;
                        }
                    }
                } else if (f.error) {
                    this.showToast('Error', f.error, 'error');
                    return false;
                }
            }
        }
        return true;
    }

    isInputValid() {
        let ok = true;
        this.template.querySelectorAll(
            'lightning-input-field, lightning-input, lightning-record-picker, c-dyna-pick-list-values'
        ).forEach(input => {
            if (!input.reportValidity()) {
                ok = false;
                input.focus();
                this.showToast('Error', 'Please complete all required fields.', 'error');
            }
        });
        return ok;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}


// RULES ENGINE

const RulesEngine = {

    compile(ownRules, parentCompiledFn = null) {
        const hasOwn = ownRules && typeof ownRules === 'object' && Object.keys(ownRules).length > 0;

        if (!hasOwn && !parentCompiledFn) return null;
        if (!hasOwn) return parentCompiledFn;

        const normalised = {};
        Object.entries(ownRules).forEach(([name, val]) => {
            if (val && typeof val === 'object' && val.expr) {
                normalised[name] = { expr: val.expr, override: !!val.override };
            } else {
                normalised[name] = { expr: String(val), override: false };
            }
        });

        const parentNames = parentCompiledFn ? Object.keys(parentCompiledFn({}, {})) : [];
        const conflictingNames = new Set();

        Object.entries(normalised).forEach(([name, { override }]) => {
            if (parentNames.includes(name)) {
                if (!override) {
                    console.warn(
                        `[RulesEngine] CONFLICT: Rule "${name}" is already defined by a parent.\n` +
                        `Child rule IGNORED — parent wins.\n` +
                        `To override: { "expr": "...", "override": true }\n` +
                        `To read parent value: parent_${name}`
                    );
                    conflictingNames.add(name);
                } else {
                    console.info(`[RulesEngine] Rule "${name}" intentionally overridden by child.`);
                }
            }
        });

        const effectiveOwn = {};
        Object.entries(normalised).forEach(([name, { expr }]) => {
            if (!conflictingNames.has(name)) effectiveOwn[name] = expr;
        });

        const ordered = this._topoSort(effectiveOwn);

        const compiledFns = ordered.map(([name, expr]) => {
            try {
                const body =
                    'const __k=Object.keys(rules);' +
                    'const __v=__k.map(k=>rules[k]);' +
                    'const __fn=new Function(\'rec\',\'parentRec\',...__k,' +
                    '\'try{return(\' + ' + JSON.stringify(expr) + ' + \')}catch(e){return undefined}\');' +
                    'return __fn(rec,parentRec,...__v);';
                return { name, fn: new Function('rec', 'parentRec', 'rules', body) };
            } catch (e) {
                console.warn('[RulesEngine] Compile failed for "' + name + '":', e);
                return { name, fn: () => undefined };
            }
        });

        return function rulesFn(rec, parentRec) {
            const parentResult = parentCompiledFn ? parentCompiledFn(parentRec, {}) : {};
            const rules = {};
            Object.entries(parentResult).forEach(([name, value]) => {
                rules[name] = value;
                rules['parent_' + name] = value;
            });
            compiledFns.forEach(({ name, fn }) => {
                rules[name] = fn(rec, parentRec, rules);
            });
            return rules;
        };
    },

    _topoSort(rawRules) {
        const names = Object.keys(rawRules);
        const visited = new Set();
        const result = [];
        const visit = (name) => {
            if (visited.has(name)) return;
            visited.add(name);
            const expr = rawRules[name] || '';
            names.forEach(dep => { if (dep !== name && expr.includes(dep)) visit(dep); });
            result.push([name, expr]);
        };
        names.forEach(visit);
        return result;
    }
};

function exec(expression, rec, parentRec, rulesFn) {
    if (expression == null || expression === '') return null;
    try {
        const rules = rulesFn ? rulesFn(rec, parentRec) : {};
        const ruleNames = Object.keys(rules);
        const ruleValues = ruleNames.map(k => rules[k]);
        return new Function('rec', 'parentRec', ...ruleNames, `return (${expression});`)(rec, parentRec, ...ruleValues);
    } catch (e) {
        console.warn('[exec] Error →', expression, e);
        return null;
    }
}