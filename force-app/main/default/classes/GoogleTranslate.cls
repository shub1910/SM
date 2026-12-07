public with sharing class GoogleTranslate {

        @AuraEnabled
    public static Map<String, Object> getRecordAndFieldMap(String recordId, String objectApiName) {
        if (String.isBlank(recordId) || String.isBlank(objectApiName)) throw new AuraHandledException('RecordId or ObjectApiName missing');

        Map<String, Object> result = new Map<String, Object>();

        List<Translation_Config__c> configs = [SELECT Source_Field__c, Target_Field__c  FROM Translation_Config__c WHERE Target_Object__c = :objectApiName   AND Active__c = true];

        if (configs.isEmpty()) return result;

        Map<String, String> fieldMap = new Map<String, String>();
        Set<String> fields = new Set<String>();

        for (Translation_Config__c tc : configs) {
            if (!String.isBlank(tc.Source_Field__c) && !String.isBlank(tc.Target_Field__c)) {
                fields.add(tc.Source_Field__c);
                fields.add(tc.Target_Field__c);
                fieldMap.put(tc.Source_Field__c, tc.Target_Field__c);
            }
        }

        result.put('fields', fields);
        result.put('fieldMap', fieldMap);

        if (!fields.isEmpty())
        {
            String soql = 'SELECT ' + String.join(new List<String>(fields), ',') + ' FROM ' + objectApiName + ' WHERE Id = :recordId';
            SObject record = Database.query(soql);
            result.put('record', record);
        }

        return result;
    }

    
    @AuraEnabled(cacheable=true)
    public static String getTranslationApiAESKey() {
        Integration_Config__mdt config = [SELECT AES_Key__c  FROM Integration_Config__mdt  WHERE DeveloperName = 'TranslationApi' LIMIT 1];

        return config.AES_Key__c;
    }

    //Same Actions Present in JS , keep it here for future Referance
/* 
    public static String translateToAr(String text) {
        List<String> r = translate(new List<String>{text}, 'ar');
        if (r.isEmpty()) { return null; }
        else { return r[0]; }
    }

    public static SObject translateSobjectToAr(SObject sobj, Map<String,String> fieldMap, Boolean replace) {
        if (sobj == null) { return null; }
        translateListOfSobjectToAr(new List<SObject>{sobj}, fieldMap, replace);
        return sobj;
    }

    public static List<SObject> translateListOfSobjectToAr(List<SObject> records, Map<String,String> fieldMap, Boolean replace) {
        if (records == null || records.isEmpty() || fieldMap.isEmpty()) { return records; }

        List<String> allTexts = new List<String>();
        List<SObject> sObjectRefs = new List<SObject>();
        List<String> targetFields = new List<String>();

        for (SObject sobj : records) {
            for (String src : fieldMap.keySet()) {
                String trg = fieldMap.get(src);
                Object val = sobj.get(src);
                Object exist = sobj.get(trg);

                if (val == null || String.valueOf(val).trim() == '') { continue; }
                if (!replace && exist != null && String.valueOf(exist).trim() != '') { continue; }

                allTexts.add(String.valueOf(val));
                sObjectRefs.add(sobj);
                targetFields.add(trg);
            }
        }

        if (!allTexts.isEmpty()) {
            List<String> translated = translate(allTexts, 'ar');
            for (Integer i = 0; i < translated.size(); i++) {
                sObjectRefs[i].put(targetFields[i], translated[i]);
            }
        }

        return records;
    }

    @AuraEnabled
    public static List<String> translate(List<String> texts, String targetLang) {

        System.debug('texts ' + texts);
        

        if (texts == null || texts.isEmpty()) return new List<String>();
        if (String.isBlank(targetLang)) targetLang = 'ar';

        String endpoint = getTranslationApiAESKey();;
        String apiKey = 'AIzaSyBg6JqyP9emw2UdMOl4bI7XVFCAAHJ88uE'; 


        endpoint += '?key=' + apiKey;

        HttpRequest req = new HttpRequest();
        req.setMethod('POST');
        req.setEndpoint(endpoint);
        req.setHeader('Content-Type', 'application/json');

        Map<String, Object> body = new Map<String, Object>{
            'q' => texts,
            'target' => targetLang,
            'format' => 'text'
        };
        req.setBody(JSON.serialize(body));

        Http http = new Http();
        List<String> translatedList = new List<String>();

        try {
            HttpResponse res = http.send(req);
            if (res.getStatusCode() == 200) {
                Map<String, Object> result = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                Map<String, Object> data = (Map<String, Object>) result.get('data');
                List<Object> translations = (List<Object>) data.get('translations');

                for (Object t : translations) {
                    Map<String, Object> translationMap = (Map<String, Object>) t;
                    translatedList.add((String) translationMap.get('translatedText'));
                }
            } else {
                throw new AuraHandledException('Translation API error: ' + res.getStatusCode() + ' - ' + res.getBody());
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error during translation: ' + e.getMessage());
        }

        return translatedList;
    }
 */
  
}