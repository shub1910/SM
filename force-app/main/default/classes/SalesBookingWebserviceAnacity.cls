@RestResource(urlMapping='/samanaSFDC/newsalesbookings/*')
global with sharing class SalesBookingWebserviceAnacity {
    @TestVisible
    private static List<Sales_Booking__c> testBookingsOverride;

    @HttpGet
    global static void getSalesBookings() {
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json');

        try {
            List<Sales_Booking__c> bookings =
                Test.isRunningTest() && testBookingsOverride != null
                ? testBookingsOverride
                : NewSalesBookingBatchAnacity.fetchYesterdaySoldBookings();

            AnacityIntegrationWrapper.SalesBookingResponseWrapper resp =
                new AnacityIntegrationWrapper.SalesBookingResponseWrapper();

            resp.success = true;

            if (bookings.isEmpty()) {
                resp.total   = 0;
                resp.records = new List<AnacityIntegrationWrapper.SalesBookingWrapper>();
                res.statusCode   = 200;
                res.responseBody = Blob.valueOf(JSON.serialize(resp, true));
                return;
            }

            List<AnacityIntegrationWrapper.SalesBookingWrapper> bookingDtos =
                new List<AnacityIntegrationWrapper.SalesBookingWrapper>();

            for (Sales_Booking__c sbook : bookings) {

                AnacityIntegrationWrapper.SalesBookingWrapper dto =
                    new AnacityIntegrationWrapper.SalesBookingWrapper();

                dto.SalesBookingId   = sbook.Id;
                dto.SalesBookingName = sbook.Name;
                dto.InventoryId      = sbook.Inventory__c;
                dto.InventoryName    = (sbook.Inventory__r != null) ? sbook.Inventory__r.Name : null;
                dto.ProjectId        = sbook.Project__c;
                dto.ProjectName      = (sbook.Project__r != null) ? sbook.Project__r.Name : null;
                dto.CustomerUnitId   = sbook.Customer_Unit_Id__c;
                dto.CustomerUnitName = sbook.Customer_Unit_Id__c; 

                // Account info
                dto.Accounts = new List<AnacityIntegrationWrapper.AccountWrapper>();
                if (sbook.Account__r != null) {
                    AnacityIntegrationWrapper.AccountWrapper acc =
                        new AnacityIntegrationWrapper.AccountWrapper();

                    acc.accountid                  = sbook.Account__r.Id;
                    //acc.externalId                 = sbook.Account__r.UUID_External_Id__c;
                    acc.email                      = sbook.Account__r.Email_Address__c;
                    acc.phone                      = sbook.Account__r.Phone;
                    acc.firstName                  = sbook.Account__r.First_Name__c;
                    acc.lastName                   = sbook.Account__r.Last_Name__c;
                    acc.middleName                 = sbook.Account__r.Middle_Name__c;
                    acc.arabicFirstName            = sbook.Account__r.Arabic_First_Name__c;
                    acc.arabicLastname             = sbook.Account__r.Arabic_Last_Name__c;
                    acc.addressLine1               = sbook.Account__r.BillingStreet;
                    acc.addressLine2               = sbook.Account__r.Address_Line_2__c;
                    acc.addressLine3               = sbook.Account__r.Address_Line_3__c;
                    acc.addressLine4               = sbook.Account__r.Address_Line_4__c;
                    acc.city                       = sbook.Account__r.BillingCity;
                    acc.countryOfResidence         = sbook.Account__r.Country_of_Residence__c;
                    acc.country                    = sbook.Account__r.BillingCountry;
                    acc.DOB                        = sbook.Account__r.Date_of_Birth__c;
                    acc.passport                   = sbook.Account__r.Passport_Number__c;
                    acc.passportIssueDate          = sbook.Account__r.Passport_Issue_Date__c;
                    acc.passportExpiryDate         = sbook.Account__r.Passport_Expiry_Date__c;
                    acc.passportIssuePlace         = sbook.Account__r.Passport_Issue_Place__c;
                    acc.emiratesId                 = sbook.Account__r.EID_Number__c;
                    acc.emiratesIdExpiryDate       = sbook.Account__r.EID_Expiry_Date__c;
                    acc.emiratesIdIssueDate        = sbook.Account__r.EID_Issue_Date__c;
                    acc.emiratesidIssuePlace       = sbook.Account__r.EID_Issue_Place__c;
                    acc.TradeLicenseNumber         = sbook.Account__r.Trade_License_Number__c;
                    acc.tradeLicenseExpiryDate     = sbook.Account__r.Trade_License_Expiry_Date__c;
                    acc.tradeLicenseIssueCountry   = sbook.Account__r.Trade_License_Issue_Country__c;

                    dto.Accounts.add(acc);
                }

                bookingDtos.add(dto);
            }

            resp.total   = bookingDtos.size();
            resp.records = bookingDtos;

            res.statusCode   = 200;
            res.responseBody = Blob.valueOf(JSON.serialize(resp, true));

        } catch (Exception ex) {
            sendError(500, ex.getMessage());
        }
    }

    @HttpPost
    global static void startBatchJob() {
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json');

        // ---- DELTA START ----
        List<Sales_Booking__c> deltaBookings = [
            SELECT Id, Deal_Status__c, Account__c, Name
            FROM Sales_Booking__c
            WHERE Deal_Status__c IN ('Cancelled', 'Resale completed', 'Rejected')
              AND LastModifiedDate = LAST_N_DAYS:20
            ORDER BY LastModifiedDate DESC
        ];

        if (!deltaBookings.isEmpty()) {
            // Build raw lists
            List<Map<String,Object>> newUsersListRaw = new List<Map<String,Object>>();
            List<Map<String,Object>> ownershipChangedListRaw = new List<Map<String,Object>>();
            List<Map<String,Object>> profileUpdatesListRaw = new List<Map<String,Object>>();

            // STEP A — Build "new_users" from all delta bookings
            for (Sales_Booking__c sbook : deltaBookings) {
                Sales_Booking__c fullSB = NewSalesBookingBatchAnacity.loadBookingWithMetadata(sbook);
                Map<String, Object> row = NewSalesBookingBatchAnacity.buildDeltaRow(fullSB, 'NEW');
                newUsersListRaw.add(row);
            }

            // STEP B — Fetch all modified accounts (LAST_N_DAYS:20)
            List<Account> changedAccounts = [
                SELECT Id, LastModifiedDate
                FROM Account
                WHERE LastModifiedDate = LAST_N_DAYS:20
            ];
            Set<Id> changedAccountIds = new Set<Id>();
            for (Account a : changedAccounts) changedAccountIds.add(a.Id);

            // STEP C — Build ownership_changed IF booking's Account was modified
            for (Sales_Booking__c sbook : deltaBookings) {
                if (changedAccountIds.contains(sbook.Account__c)) {
                    Sales_Booking__c fullSB = NewSalesBookingBatchAnacity.loadBookingWithMetadata(sbook);
                    Map<String, Object> changedRow = NewSalesBookingBatchAnacity.buildDeltaRow(fullSB, 'OWNERSHIP');
                    ownershipChangedListRaw.add(changedRow);
                }
            }

            // Normalize lists
            List<Map<String,Object>> newUsers = new List<Map<String,Object>>();
            for (Map<String,Object> r : newUsersListRaw) {
                newUsers.add(normalizeMapForJson(r));
            }
            List<Map<String,Object>> ownershipChanged = new List<Map<String,Object>>();
            for (Map<String,Object> r : ownershipChangedListRaw) {
                ownershipChanged.add(normalizeMapForJson(r));
            }
            List<Map<String,Object>> profileUpdates = new List<Map<String,Object>>();
            for (Map<String,Object> r : profileUpdatesListRaw) {
                profileUpdates.add(normalizeMapForJson(r));
            }

            // STEP D — Create final response
            Map<String, Object> finalResp = new Map<String, Object>();

            finalResp.put('status_code', 200);
            finalResp.put('status', 'success');
            finalResp.put('last_sync_used',
                Datetime.now().addDays(-1).formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'')
            );
            finalResp.put('sync_timestamp_generated',
                Datetime.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'')
            );

            finalResp.put('new_users', newUsers);
            finalResp.put('ownership_changed', ownershipChanged);
            finalResp.put('profile_updates', profileUpdates);

            finalResp.put('delta_summary', new Map<String,Object>{
                'new_users'         => newUsers.size(),
                'ownership_changed' => ownershipChanged.size(),
                'profile_updates'   => profileUpdates.size()
            });

            res.statusCode = 200;
            res.responseBody = Blob.valueOf(JSON.serializePretty(finalResp));
            return;
        }
        // ---- DELTA END ----

        try {
            Id jobId = NewSalesBookingBatchAnacity.startBatch(200);

            Map<String, Object> resp = new Map<String, Object>{
                'success' => true,
                'message' => 'Batch started',
                'jobId'   => jobId
            };

            res.statusCode   = 202; // Accepted
            res.responseBody = Blob.valueOf(JSON.serialize(resp, true));

        } catch (Exception ex) {
            sendError(500, ex.getMessage());
        }
    }

    // Helper to normalize keys and format dates for JSON output
    private static Map<String,Object> normalizeMapForJson(Map<String,Object> input) {
        Map<String,Object> out = new Map<String,Object>();
        if (input == null) return out;

        for (String k : input.keySet()) {
            Object v = input.get(k);
            String target = k;

            // Decide if key likely already is a desired key name (contains underscores or is lowercase)
            Boolean looksLikeKeyName = (target.indexOf('_') > -1) || target == target.toLowerCase();
            if (!looksLikeKeyName) {
                // Convert camelCase / PascalCase to snake_case
                String targetBuilder = '';
                for (Integer i = 0; i < target.length(); i++) {
                    String ch = target.substring(i, i+1);
                    if (ch == '.' || ch == ' ') {
                        if (targetBuilder.length() > 0 && targetBuilder.substring(targetBuilder.length()-1) != '_') {
                            targetBuilder += '_';
                        }
                        continue;
                    }
                    Boolean isUpper = (ch == ch.toUpperCase() && ch != ch.toLowerCase());
                    if (isUpper) {
                        if (targetBuilder.length() > 0) targetBuilder += '_';
                        targetBuilder += ch.toLowerCase();
                    } else {
                        targetBuilder += ch;
                    }
                }
                target = targetBuilder;
            } else {
                target = target.replace('.', '_').toLowerCase();
            }

            // sanitize common patterns (strip __r/__c artifacts if present)
            target = target.replace('__r_', '_');
            target = target.replace('__c_', '_');
            target = target.replace('__r', '');
            target = target.replace('__c', '');

            // Normalize value types
            if (v == null) {
                out.put(target, null);
            } else if (v instanceof Datetime) {
                out.put(target, ((Datetime)v).formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\''));
            } else if (v instanceof Date) {
                out.put(target, ((Date)v).format()); // yyyy-MM-dd
            } else if (v instanceof Boolean || v instanceof Integer || v instanceof Long || v instanceof Decimal) {
                out.put(target, v);
            } else {
                // primitive/string fallback
                out.put(target, String.valueOf(v));
            }
        }
        return out;
    }

    // =======================
    //    Common Error JSON
    // =======================
    private static void sendError(Integer statusCode, String message) {
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json');

        Map<String, Object> errorResult = new Map<String, Object>{
            'success' => false,
            'error'   => message
        };

        res.statusCode   = statusCode;
        res.responseBody = Blob.valueOf(JSON.serializePretty(errorResult));
    }
}