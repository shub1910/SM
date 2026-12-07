/*************************************************************************************************************************
 * Class Name       : InvoiceDocumentIdentifierService
 * Test Class       : InvoiceDocumentIdentifierServiceTest
 * Description      : Populates Sequence_Number__c and Document_Identifier__c on Invoice__c / Credit_Memo__c (before insert)
 *
 * | Author  :  InfoBeans             |
 * |-----------------------------------------------------------------------------------------------------------
 **************************************************************************************************************************/

public with sharing class InvoiceDocumentIdentifierService {

    private static final Integer MIN_SEQUENCE_LENGTH = 2;
    private static Map<String, Invoice_Sequence_Setting__c> settingCache;

    public static void populateInvoiceIdentifiers(List<Invoice__c> invoices) {
        List<SObject> documents = new List<SObject>();
        documents.addAll(invoices);
        processDocuments(documents, 'Invoice_Sequence_Number__c');
    }
    
    public static void populateCreditMemoIdentifiers(List<Credit_Memo__c> creditMemos) {
        List<SObject> documents = new List<SObject>();
        documents.addAll(creditMemos);
        processDocuments(documents, 'Credit_Memo_Sequence_Number__c');
    }

    private static void processDocuments(List<SObject> documents, String sequenceField) {
        String yy = String.valueOf(System.today().year()).right(2);

        Map<String, Invoice_Sequence_Setting__c> settingsToUpsert = new Map<String, Invoice_Sequence_Setting__c>();

        for (SObject doc : documents) {

            if (String.isNotBlank((String) doc.get('Document_Identifier__c'))) {
                continue;
            }

            Object developerIdValue = doc.get('Operating_Unit_Developer_Id__c');

            if (developerIdValue == null || String.isBlank(String.valueOf(developerIdValue))) {
                continue;
            }

            String developerId = String.valueOf(developerIdValue);
            String businessUnitName = (String) doc.get('Operating_Unit_Name__c');
            String key = yy + '-' + developerId;

            Invoice_Sequence_Setting__c setting = getSetting(key, yy, developerId, businessUnitName);

            // Keep invoice and credit memo counters independent.
            Decimal currentSequence = (Decimal) setting.get(sequenceField);

            if (currentSequence == null) {
                currentSequence = 0;
            }

            Decimal nextSequence = currentSequence + 1;
            setting.put(sequenceField, nextSequence);
            settingsToUpsert.put(key, setting);
            String seq = String.valueOf(nextSequence.intValue()).leftPad(MIN_SEQUENCE_LENGTH, '0');

            doc.put('Sequence_Number__c', nextSequence);
            doc.put('Document_Identifier__c',yy + developerId + seq);
        }

        if (!settingsToUpsert.isEmpty()) {
            upsert settingsToUpsert.values();
        }
    }

    private static Invoice_Sequence_Setting__c getSetting(String key, String yy, String developerId,String businessUnitName) {
        if (settingCache == null) {
            settingCache = new Map<String, Invoice_Sequence_Setting__c>();

            for (Invoice_Sequence_Setting__c setting :Invoice_Sequence_Setting__c.getAll().values()) {
                String settingKey = String.isNotBlank(setting.Developer_Name__c) ? setting.Developer_Name__c : setting.Name;
                settingCache.put(settingKey, setting);
            }
        }

        Invoice_Sequence_Setting__c setting = settingCache.get(key);

        if (setting == null) {
            setting = new Invoice_Sequence_Setting__c(Name = key, Invoice_Sequence_Number__c = 0, Credit_Memo_Sequence_Number__c = 0);

            putTyped(setting, 'Developer_Name__c', key);
            putTyped(setting, 'Year__c', yy);
            putTyped(setting, 'Entity_Id__c', developerId);

            if (String.isNotBlank(businessUnitName)) {
                setting.Operating_Unit_Name__c = businessUnitName;
            }

            settingCache.put(key, setting);

        } else if (String.isBlank(setting.Operating_Unit_Name__c) && String.isNotBlank(businessUnitName)) {
            setting.Operating_Unit_Name__c = businessUnitName;
        }

        if (setting.Invoice_Sequence_Number__c == null) {
            setting.Invoice_Sequence_Number__c = 0;
        }

        if (setting.Credit_Memo_Sequence_Number__c == null) {
            setting.Credit_Memo_Sequence_Number__c = 0;
        }

        return setting;
    }

    private static void putTyped(SObject rec, String fieldName, String value) {
        Schema.DisplayType fieldType = rec.getSObjectType().getDescribe().fields.getMap().get(fieldName).getDescribe().getType();

        if (fieldType == Schema.DisplayType.String) {
            rec.put(fieldName, value);
        } else {
            rec.put(fieldName, Decimal.valueOf(value));
        }
    }
}