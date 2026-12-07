public class TerminationSchemaUtils {

    /**
     * Build a map of placeholders → values from a Termination_Schema__c record.
     * Placeholders are wrapped with {{}} for easy replacement in condition text.
     */
    public static Map<String, Object> buildSOQLPlaceholderMap(Termination_Schema__c schemaRec) {
        Map<String, Object> placeholderMap = new Map<String, Object>();

        // Get all fields dynamically
        Map<String, SObjectField> allFields = schemaRec.getSObjectType().getDescribe().fields.getMap();

        
        // List of fields you want
        List<String> requiredFields = new List<String>{
            'Project_Completion__c',
                'Overdue_Percentage__c',
                'Completion__c',
                'Completion_Paid__c',
                'Booking_Date_Reservation_Date__c'
                
                };
                    
                    // Build filtered map
                    Map<String, SObjectField> fieldMap = new Map<String, SObjectField>();           
        
        for (String fieldName : requiredFields) {
            if (allFields.containsKey(fieldName)) {
                fieldMap.put(fieldName, allFields.get(fieldName));
            }
        }
        
        for (String fieldAPI : fieldMap.keySet()) {
            Object value = schemaRec.get(fieldAPI);

            if (value != null) {
               placeholderMap.put('{{' + fieldAPI + '}}', value);
            }
        }
        system.debug('placeholderMap ' + placeholderMap);
        return placeholderMap;
    }

    /**
     * Replace all placeholders in conditionText with proper SOQL literals
     */
    public static String replacePlaceholders(String conditionText, Map<String, Object> placeholderMap) {
        if (String.isBlank(conditionText) || placeholderMap.isEmpty()) return conditionText;

        for (String placeholder : placeholderMap.keySet()) {
            Object value = placeholderMap.get(placeholder);
            String replacement = toSOQLLiteral(value);
            system.debug('replacement ' + replacement);
            conditionText = conditionText.replace(placeholder, replacement);
        }
        system.debug('conditionText ' + conditionText);
        return conditionText;
    }

    /**
     * Converts a value to a proper SOQL literal for use in a query
     */
    public static String toSOQLLiteral(Object value) {
        if (value == null) return 'null';

        if (value instanceof String) {
              system.debug('string ' );
            return '\'' + String.escapeSingleQuotes((String)value) + '\'';
        } else if (value instanceof Decimal || value instanceof Double || value instanceof Integer) {
              system.debug('decimal ' );
            // Decimal also covers percentage fields
            return String.valueOf(value);
        } else if (value instanceof Boolean) {
            return String.valueOf(value);
        } else if (value instanceof Date) {
            return '\'' + ((Date)value).format() + '\'';
        } else if (value instanceof Datetime) {
            return '\'' + ((Datetime)value).formatGMT('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'') + '\'';
        } else {
            system.debug('unexp ' );
            // fallback for unexpected types
         return '\'' + String.escapeSingleQuotes(String.valueOf(value)) + '\'';
        }
    }
}