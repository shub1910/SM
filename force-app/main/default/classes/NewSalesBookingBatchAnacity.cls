global class NewSalesBookingBatchAnacity implements Database.Batchable<SObject> {

    // MAIN BATCH ENTRY
    global Database.QueryLocator start(Database.BatchableContext bc) {
        try {
            return Database.getQueryLocator(buildQuery());
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in start(): ' + e.getMessage());
            throw e; 
        }
    }

    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        try {
            if (scope.isEmpty()) {
                return;
            }

            List<Sales_Booking__c> bookings = (List<Sales_Booking__c>)scope;

            // for (Sales_Booking__c booking : bookings) {
            //     // do work
            // }

        } catch (Exception e) {
            System.debug(
                LoggingLevel.ERROR,
                'Error in execute(): ' + e.getMessage() +
                ' | Scope size: ' + scope.size()
            );
        }
    }

    global void finish(Database.BatchableContext bc) {
        try {

        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in finish(): ' + e.getMessage());
        }
    }

    public static Id startBatch(Integer scopeSize) {
        if (scopeSize == null || scopeSize <= 0) {
            scopeSize = 200;
        }
        return Database.executeBatch(new NewSalesBookingBatchAnacity(), scopeSize);
    }

    // ---------- QUERY BUILDER ----------
    private static String buildQuery() {
        List<String> fields = getFieldsFromMetadata();

        // Ensure commonly accessed relationship/display fields are included
        // (Make sure this list contains every field your REST wrapper reads)
        List<String> ensureTokens = new List<String>{
            'Name',
            'Inventory__c',
            'Inventory__r.Name',
            'Project__c',
            'Project__r.Name',
            'Customer_Unit_Id__c',
            'Account__c',
            'Account__r.Id',
            'Account__r.Email_Address__c',
            'Account__r.Phone',
            'Account__r.First_Name__c',
            'Account__r.Last_Name__c',
            'Account__r.Middle_Name__c',
            'Account__r.Arabic_First_Name__c',
            'Account__r.Arabic_Last_Name__c',
            'Account__r.BillingStreet',
            'Account__r.Address_Line_2__c',
            'Account__r.Address_Line_3__c',
            'Account__r.Address_Line_4__c',
            'Account__r.BillingCity',
            'Account__r.Country_of_Residence__c',
            'Account__r.BillingCountry',
            'Account__r.Date_of_Birth__c',
            'Account__r.Passport_Number__c',
            'Account__r.Passport_Issue_Date__c',
            'Account__r.Passport_Expiry_Date__c',
            'Account__r.Passport_Issue_Place__c',
            'Account__r.EID_Number__c',
            'Account__r.EID_Expiry_Date__c',
            'Account__r.EID_Issue_Date__c',
            'Account__r.EID_Issue_Place__c',
            'Account__r.Trade_License_Number__c',
            'Account__r.Trade_License_Expiry_Date__c',
            'Account__r.Trade_License_Issue_Country__c'
        };

        for (String t : ensureTokens) {
            if (!fields.contains(t)) fields.add(t);
        }

        // Defensive final dedupe (in case other code modified list)
        List<String> finalFields = new List<String>();
        Set<String> finalSeen = new Set<String>();
        for (String f : fields) {
            if (String.isBlank(f)) continue;
            if (!finalSeen.contains(f)) {
                finalFields.add(f);
                finalSeen.add(f);
            } else {
                System.debug(LoggingLevel.WARN, 'Duplicate field removed before SOQL: ' + f);
            }
        }

        if (finalFields.isEmpty()) {
            finalFields.add('Id');
        }

        String soql =
            'SELECT ' + String.join(finalFields, ',') +
            ' FROM Sales_Booking__c ' +
            ' WHERE Deal_Status__c = \'Sold\' ' +
            ' AND LastModifiedDate = LAST_MONTH';

        System.debug(LoggingLevel.DEBUG, 'SalesBookingBatch SOQL: ' + soql);
        return soql;
    }

    private static List<String> getFieldsFromMetadata() {
        List<String> fieldsOrdered = new List<String>();
        Set<String> seen = new Set<String>();

        try {
            for (Sales_Booking_Field__mdt cfg :
                [SELECT Field_API_Name__c, Active__c, Sort_Order__c, New_Users_Category__c,
                 Ownership_Changed_Category__c, Key_Name__c
                 FROM Sales_Booking_Field__mdt
                 WHERE Active__c = true
                 ORDER BY Sort_Order__c NULLS LAST, Field_API_Name__c]) {

                if (String.isBlank(cfg.Field_API_Name__c)) continue;

                String apiName = cfg.Field_API_Name__c.trim();

                if (!seen.contains(apiName)) {
                    fieldsOrdered.add(apiName);
                    seen.add(apiName);
                } else {
                    System.debug(LoggingLevel.WARN, 'Duplicate CMDT field skipped: ' + apiName);
                }
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error loading CMDT fields: ' + e.getMessage());
        }

        // Guarantee Id and Name present (these are required by code)
        if (!seen.contains('Id')) {
            fieldsOrdered.add('Id');
            seen.add('Id');
        }
        if (!seen.contains('Name')) {
            fieldsOrdered.add('Name');
            seen.add('Name');
        }

        return fieldsOrdered;
    }

    // For REST method support
    public static List<Sales_Booking__c> fetchYesterdaySoldBookings() {
        return Database.query(buildQuery());
    }

    // -- Created by Suresh
    //  *************** START DELTA  ***************
    public static Map<String, Object> buildDeltaResponse(Sales_Booking__c sb) {

          sb = loadBookingWithMetadata(sb);

        Map<String,Object> response = new Map<String,Object>();

        response.put('status_code', 200);
        response.put('status', 'success');
        response.put('sync_timestamp_generated',
            Datetime.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'')
        );

        List<Sales_Booking_Field__mdt> mdtFields = [
            SELECT Field_API_Name__c, Sort_Order__c, Key_Name__c, Ownership_Changed_Category__c, New_Users_Category__c
            FROM Sales_Booking_Field__mdt
            WHERE Active__c = true
            ORDER BY Sort_Order__c
        ];

        Map<String,Object> userData = new Map<String,Object>();

        for (Sales_Booking_Field__mdt m : mdtFields) {
            try {
                Object val;
                try {
                    if (m.Field_API_Name__c.contains('.')) {
                        String[] parts = m.Field_API_Name__c.split('\\.');
                        SObject currentObj = sb;

                        for (Integer i = 0; i < parts.size(); i++) {
                            String fieldName = parts[i];

                            if (i == parts.size() - 1) {
                                val = currentObj.get(fieldName);
                            } else {
                                currentObj = (SObject) currentObj.getSObject(fieldName);
                                if (currentObj == null) break;
                            }
                        }
                    } else {
                        val = sb.get(m.Field_API_Name__c);
                    }
                } catch (Exception ex) {
                    val = null;
                }
                userData.put(m.Field_API_Name__c, val);

            } catch (Exception e) {
                userData.put(m.Field_API_Name__c, null);
            }
        }

        response.put('new_users', new List<Object>{ userData });

        response.put('delta_summary', new Map<String,Object>{
            'new_users' => 1,
            'ownership_changed' => 0,
            'profile_updates' => 0
        });

        return response;
    }
    // -- Created by Suresh

    public static Sales_Booking__c loadBookingWithMetadata(Sales_Booking__c sb) {
        if (sb == null || sb.Id == null) return sb;

        // Use deduped fields from CMDT
        List<String> fields = getFieldsFromMetadata();

        // Ensure commonly accessed relationship/display fields are included
        // (add additional tokens here if your webservice reads more)
        Set<String> ensure = new Set<String>{ 'Inventory__r.Name', 'Project__r.Name',
            'Account__r.Email_Address__c',
            'Account__r.BillingStreet', 'Account__r.BillingCity', 'Account__r.BillingCountry' };
        for (String token : ensure) {
            if (!fields.contains(token)) fields.add(token);
        }

        // Final dedupe and clean
        List<String> finalFields = new List<String>();
        Set<String> seen = new Set<String>();
        for (String f : fields) {
            if (String.isBlank(f)) continue;
            if (!seen.contains(f)) {
                finalFields.add(f);
                seen.add(f);
            } else {
                System.debug(LoggingLevel.WARN, 'Duplicate field removed (loadBooking): ' + f);
            }
        }

        if (!seen.contains('Id')) {
            finalFields.add('Id');
        }

        // Build SOQL using explicit Id value (safe)
        String soql =
    'SELECT ' + String.join(finalFields, ',') +
    ', Project__r.Id' +
    ' FROM Sales_Booking__c WHERE Id = \'' + String.valueOf(sb.Id) + '\' LIMIT 1';


        return (Sales_Booking__c) Database.query(soql);
    }

    // *************** BUILD ONE DELTA ROW ***************
    public static Map<String,Object> buildDeltaRow(Sales_Booking__c sb, String category) {

        Map<String,Object> row = new Map<String,Object>();

        List<Sales_Booking_Field__mdt> mdtFields;

        if (category == 'NEW') {
            mdtFields = [
                SELECT Field_API_Name__c, Sort_Order__c, Key_Name__c, Ownership_Changed_Category__c, New_Users_Category__c
                FROM Sales_Booking_Field__mdt
                WHERE Active__c = true
                  AND New_Users_Category__c = true
                ORDER BY Sort_Order__c NULLS LAST, Field_API_Name__c
            ];
        } else if (category == 'OWNERSHIP') {
            mdtFields = [
                SELECT Field_API_Name__c, Sort_Order__c, Key_Name__c, Ownership_Changed_Category__c, New_Users_Category__c
                FROM Sales_Booking_Field__mdt
                WHERE Active__c = true
                  AND Ownership_Changed_Category__c = true
                ORDER BY Sort_Order__c NULLS LAST, Field_API_Name__c
            ];
        } else {
            // Fallback: no category filter
            mdtFields = [
                SELECT Field_API_Name__c, Sort_Order__c, Key_Name__c, Ownership_Changed_Category__c, New_Users_Category__c
                FROM Sales_Booking_Field__mdt
                WHERE Active__c = true
                ORDER BY Sort_Order__c NULLS LAST, Field_API_Name__c
            ];
        }

        for (Sales_Booking_Field__mdt m : mdtFields) {
            Object val;

            try {
                if (m.Field_API_Name__c.contains('.')) {
                    String[] parts = m.Field_API_Name__c.split('\\.');
                    SObject currentObj = sb;

                    for (Integer i = 0; i < parts.size(); i++) {
                        String fieldName = parts[i];

                        if (i == parts.size() - 1) {
                            val = currentObj.get(fieldName);
                        } else {
                            currentObj = currentObj.getSObject(fieldName);
                            if (currentObj == null) break;
                        }
                    }
                } else {
                    val = sb.get(m.Field_API_Name__c);
                }
            } catch (Exception e) {
                val = null;
            }

            // Use Key_Name__c if provided; otherwise fall back to Field_API_Name__c
            String keyName = String.isNotBlank(m.Key_Name__c) ? m.Key_Name__c.trim() : m.Field_API_Name__c;
            row.put(keyName, val);
        }
        
 if (category == 'NEW') {

    List<Map<String, Object>> buildings = getBuildingData(sb);

    if (!buildings.isEmpty()) {
        row.put('building_id', buildings[0].get('building_id'));
        row.put('building_name', buildings[0].get('building_name'));
    }
}



        return row;
    }

    // *************** END LOAD FULL BOOKING ***************
private static List<Map<String, Object>> getBuildingData(Sales_Booking__c sb) {
    List<Map<String, Object>> buildings = new List<Map<String, Object>>();

    if (sb == null || sb.Project__c == null) {
        return buildings;
    }

    for (Building__c b : [
        SELECT Id, Name
        FROM Building__c
        WHERE Project__c = :sb.Project__c
    ]) {
        buildings.add(new Map<String, Object>{
            'building_id'   => b.Id,
            'building_name' => b.Name
        });
    }

    return buildings;
}


}