import { LightningElement, api, wire } from 'lwc';
import getTranslationApiAESKey from '@salesforce/apex/GoogleTranslate.getTranslationApiAESKey';


export default class GoogleTranslate extends LightningElement {

    LANG = 'ar'; //Default language
    aesKey;

    @wire(getTranslationApiAESKey)
    wiredConfig({ data, error }) {
        if (data) {
            this.aesKey = data;
        } else if (error) { console.error(error); }
    }


    @api
    async translate(text, targetLang = this.LANG) {
        if (!text || text.trim() === '') return '';

        try {
            const [translated] = await this.translateJS([text], targetLang);
            return translated || '';
        } catch (error) {
            console.error('Direct translation failed:', error);
            return '';
        }
    }

    @api
    async translateObject(record, fieldMap, replace = false, lang = this.LANG) {
        if (!record) return null;

        await this.translateListOfObjects([record], fieldMap, replace, lang);
        return record;
    }



    @api
    async translateListOfObjects(records = [], fieldMap = {}, replace = false, lang = this.LANG) {
        if (!records.length || Object.keys(fieldMap).length === 0) return records;

        const allTexts = [];
        const recordRefs = [];
        const targetFields = [];

        const getValue = (record, fieldApi) => {
            if (fieldApi.includes('.')) {
                const parts = fieldApi.split('.');
                const related = record[parts[0]];
                return related ? related[parts[1]] : null;
            }
            return record[fieldApi];
        };

        records.forEach(record => {
            Object.keys(fieldMap).forEach(srcField => {
                const trgField = fieldMap[srcField];
                const srcVal = getValue(record, srcField);
                const trgVal = record[trgField];

                if (!srcVal || srcVal.toString().trim() === '') return;
                if (!replace && trgVal && trgVal.toString().trim() !== '') return;

                allTexts.push(srcVal.toString());
                recordRefs.push(record);
                targetFields.push(trgField);
            });
        });

        if (!allTexts.length) return records;

        try {
            const translatedList = await this.translateJS(allTexts, lang);

            translatedList.forEach((translated, i) => {
                recordRefs[i][targetFields[i]] = translated;
            });

        } catch (e) {
            console.error('translateListOfObjectsToAr failed', e);
        }

        return records;
    }


    @api
    async handleTranslation(event, parentComponent) {

        const el = event.target;
        if (!el.dataset.tra && !el.dataset.lang) return;

        if (!el.dataset.tra && el.dataset.lang && el.value.trim()) {
            return;
        }

        const dataId = el.dataset.id;
        const fieldName = el.dataset.tra || el.dataset.name;
        const targetLangDefault = el.dataset.lang || this.LANG;
        if (!fieldName) return;

        const selectors = [`lightning-input[data-name="${fieldName}"]`, `lightning-input-field[data-name="${fieldName}"]`, `[data-tra="${fieldName}"]`
        ].map(sel => dataId ? `${sel}[data-id="${dataId}"]` : sel).join(',');

        const elements = parentComponent.querySelectorAll(selectors);
        if (!elements.length) return;

        let sourceField, targetField;

        elements.forEach(el => {
            if (el.hasAttribute('data-tra')) sourceField = el;
            else targetField = el;
        });

        if (!sourceField || !targetField) return;

        const sourceText = sourceField.value?.trim();
        if (!sourceText) return;

        const key = dataId ? `${fieldName}_${dataId}` : fieldName;
        await this.translateAndUpdate({ [key]: sourceText }, targetField.dataset.lang || targetLangDefault, parentComponent);
    }


    async translateAndUpdate(fieldsMap, targetLang, parentComponent) {
        try {
            const translatedMap = await this.translateFieldMap(fieldsMap, targetLang);

            for (const [key, translatedText] of Object.entries(translatedMap)) {
                const [fieldName, dataId] = key.split('_');

                let selector = `lightning-input[data-name="${fieldName}"]`;
                if (dataId) selector += `[data-id="${dataId}"]`;

                selector += `, lightning-input-field[data-name="${fieldName}"]`;
                if (dataId) selector += `[data-id="${dataId}"]`;

                const targets = parentComponent.querySelectorAll(selector);

                targets.forEach(target => {
                    target.value = translatedText;
                    target.dispatchEvent(new CustomEvent('change', { bubbles: true, composed: true }));
                });
            }

            console.log('Translation completed:', Object.keys(translatedMap));
        } catch (err) {
            console.error('Translation failed:', err);
        }
    }


    async translateFieldMap(fieldMap, targetLang = this.LANG) {
        if (!fieldMap || Object.keys(fieldMap).length === 0) {
            return {};
        }

        const keys = Object.keys(fieldMap);
        const texts = keys.map(k => fieldMap[k]);

        let translatedList = [];

        try {
            translatedList = await this.translateJS(texts, targetLang);
        } catch (e) {
            console.error('Translation failed:', e);
            return {};
        }

        const result = {};
        keys.forEach((k, i) => {
            result[k] = translatedList[i];
        });

        return result;
    }


    async translateJS(texts = [], targetLang = this.LANG) {
        if (!texts || texts.length === 0) return [];

        const sanitizedTexts = texts.map(t => (t ?? '').toString());

        const body = {
            q: sanitizedTexts,
            target: targetLang,
            format: 'text'
        };

        const apiKey = this.aesKey;

        if (!apiKey) {
            console.error('Google Translate API key is not set.');
            return [];
        }

        const endpoint = `https://translation.googleapis.com/language/translate/v2?key=${apiKey}`;

        try {
            const response = await fetch(endpoint, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(body)
            });

            if (!response.ok) {
                throw new Error(
                    `Translation API error: ${response.status} - ${await response.text()}`
                );
            }

            const result = await response.json();
            return (result?.data?.translations || []).map(t => t.translatedText);

        } catch (error) {
            console.error("Translation failed:", error);
        }
    }

}