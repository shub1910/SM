public class CountryTimezoneHelper {
    
    public static Map<String, String> timezoneCache;
    
    public static void updateTimezoneForRecords(List<SObject> records) {
        if (records == null || records.isEmpty()) {
            return;
        }
        
        Map<String, String> countryTimezoneMap = getCountryTimezoneMap();
        Map<Id, SObject> recordsToUpdate = new Map<Id, SObject>();
        
        for (SObject record : records) {
            String country = (String) record.get('Country_of_Residence__c');
            
            if (String.isNotBlank(country)) {
                
                if (countryTimezoneMap.containsKey(country)) {
                    String timezone = countryTimezoneMap.get(country);
                    SObject recordToUpdate = record.getSObjectType().newSObject(record.Id);
                    recordToUpdate.put('Preferred_Timezone__c', timezone);
                    recordsToUpdate.put(record.Id, recordToUpdate);
                }
            }
        }
        if (!recordsToUpdate.isEmpty()) {
             Database.SaveResult[] results = Database.update(recordsToUpdate.values(), false);
        }
    }
    
    public static Map<String, String> getCountryTimezoneMap() {
        if (timezoneCache != null) {
            return timezoneCache;
        }
        
        timezoneCache = new Map<String, String>();
        
        for (Country_Timezone_Mapping__mdt mapping : [SELECT Country_Name__c, Timezone_Id__c FROM Country_Timezone_Mapping__mdt]) {
            if (String.isNotBlank(mapping.Country_Name__c) && 
                String.isNotBlank(mapping.Timezone_Id__c)) {
                    timezoneCache.put(mapping.Country_Name__c.trim(), mapping.Timezone_Id__c);
                }
        }
        
        return timezoneCache;
    }
}