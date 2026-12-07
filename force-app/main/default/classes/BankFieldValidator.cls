public with sharing class BankFieldValidator {

    public class InputWrapper {
        @InvocableVariable(required=true)
        public SObject record; 
    }

    public class OutputWrapper {
        @InvocableVariable
        public Boolean hasError;
        
    } 

    @InvocableMethod(label='Validate Bank Fields from Metadata')
    public static List<OutputWrapper> validate(List<InputWrapper> inputs) {
        List<OutputWrapper> results = new List<OutputWrapper>();

        // Fetch active metadata records
        List<Bank_Field__mdt> allFieldMetas = [
            SELECT Field_API_Name__c,Local__c,International__c 
            FROM Bank_Field__mdt 
            WHERE Active__c = TRUE
        ];

        for (InputWrapper input : inputs) {
            OutputWrapper result = new OutputWrapper();
            result.hasError = false;
            SObject record = input.record;

            
            
            String subtype = '';
            if (record.get('Agency_SubType__c') != null) {
                subtype = String.valueOf(record.get('Agency_SubType__c')).toLowerCase();
            }

            
            List<Bank_Field__mdt> fieldMetas = new List<Bank_Field__mdt>();
           for (Bank_Field__mdt meta : allFieldMetas) {
                if (subtype.contains('international')) {
                    if (meta.International__c) {
                        fieldMetas.add(meta);
                    }
                } else { 
                    // everything else is treated as local
                    if (meta.Local__c) {
                        fieldMetas.add(meta);
                    }
                }
            }
            
            for (Bank_Field__mdt meta : fieldMetas) {
                String fieldName = meta.Field_API_Name__c;
                Object val = record.get(fieldName);

                if (val == null || String.valueOf(val).trim() == '') {
                    system.debug('meta.Field_API_Name__c ' + meta.Field_API_Name__c);
                    result.hasError = true;
                   // result.errorMessage = 'Please fill all required bank fields.';
                    break;
                }
            }
            results.add(result);
        }
        return results;
    }
}