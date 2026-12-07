public class DDSSecureCreationBatch implements Database.Batchable<sObject>, Schedulable {

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Start_Date__c, End_Date__c, Type__c, Customer_Unit__c,
                   Customer_Unit__r.Sales_Booking__c,
                   Customer_Unit__r.Sales_Booking__r.Name,
                   Customer_Unit__r.Name
            FROM DDS_Mandate__c 
            WHERE Is_Active__c = true 
            AND Customer_Unit__r.Sales_Booking__r.DDS_Secure_Type__c != null
        ]);
    }

    public void execute(Database.BatchableContext bc, List<sObject> scope) {
        processSchedules(scope);
    }

    public static void processSchedules(List<sObject> scope) {
        if (scope.isEmpty()) return;

        Map<Id, DDS_Mandate__c> scheduleByCuId = new Map<Id, DDS_Mandate__c>();
        Set<Id> cuIds = new Set<Id>();
        Map<Id, String> sbNameById = new Map<Id, String>();

        for (sObject obj : scope) {
            DDS_Mandate__c sch = (DDS_Mandate__c)obj;
            if (sch.Customer_Unit__c == null) continue;

            scheduleByCuId.put(sch.Customer_Unit__c, sch);
            cuIds.add(sch.Customer_Unit__c);
            
            Id sbId = sch.Customer_Unit__r != null ? sch.Customer_Unit__r.Sales_Booking__c : null;
            if (sbId != null) {
                String sbName = sch.Customer_Unit__r.Sales_Booking__r.Name;
                if (String.isNotBlank(sbName)) {
                    sbNameById.put(sbId, sbName.replace('-', ''));
                }
            }
        }

        if (cuIds.isEmpty()) return;

        // 1. Query Payment Line Items for Customer Units that have an active schedule
        List<Payment_Line_Item__c> pliList = [
            SELECT Id, Selected_Payment_Plan__r.Customer_Unit__c, 
                   Payment_Date__c, Total_Amount_Incl_VAT__c, Installment__c
            FROM Payment_Line_Item__c 
            WHERE Selected_Payment_Plan__r.Customer_Unit__c IN :cuIds
            AND DDS_Created__c = false
        ];

        if (pliList.isEmpty()) return;

        // 2. Filter PLIs based on the Schedule Start and End Dates
        List<Payment_Line_Item__c> validPlis = new List<Payment_Line_Item__c>();
        Set<Id> finalSbIds = new Set<Id>();
        
        for (Payment_Line_Item__c pli : pliList) {
            Id cuId = pli.Selected_Payment_Plan__r.Customer_Unit__c;
            DDS_Mandate__c sch = scheduleByCuId.get(cuId);
            
            if (sch != null && sch.Start_Date__c != null && sch.End_Date__c != null &&
                pli.Payment_Date__c >= sch.Start_Date__c && pli.Payment_Date__c <= sch.End_Date__c) {
                
                // Type filtering logic based on Payment Line Item's Installment__c field
                if (sch.Type__c == 'DP' && pli.Installment__c != 'DP') {
                    continue;
                }
                
                if (sch.Type__c == 'Installment' && (String.isBlank(pli.Installment__c) || !pli.Installment__c.toUpperCase().startsWith('I'))) {
                    continue;
                }
                
                // Bullet type is currently skipped / pending future value mapping
                
                validPlis.add(pli);
                finalSbIds.add(sch.Customer_Unit__r.Sales_Booking__c);
            }
        }

        if (validPlis.isEmpty()) return;

        // 3. Find max Payment Reference Number for each Sales Booking
        Map<Id, Integer> maxPaymentRefBySbId = new Map<Id, Integer>();
        for (Id sbId : finalSbIds) {
            maxPaymentRefBySbId.put(sbId, 0);
        }

        for (DDS__c existingDds : [SELECT Sales_Booking__c, Payment_Reference_No__c FROM DDS__c WHERE Sales_Booking__c IN :finalSbIds AND Payment_Reference_No__c != null]) {
            try {
                Integer refNum = Integer.valueOf(existingDds.Payment_Reference_No__c.trim());
                if (refNum > maxPaymentRefBySbId.get(existingDds.Sales_Booking__c)) {
                    maxPaymentRefBySbId.put(existingDds.Sales_Booking__c, refNum);
                }
            } catch (Exception e) {
                // Ignore non-numeric payment references
            }
        }

        // 4. Build DDS Records
        List<DDS__c> ddsToInsert = new List<DDS__c>();
        for (Payment_Line_Item__c pli : validPlis) {
            Id cuId = pli.Selected_Payment_Plan__r.Customer_Unit__c;
            DDS_Mandate__c sch = scheduleByCuId.get(cuId);
            Id sbId = sch.Customer_Unit__r.Sales_Booking__c;
            
            // Increment auto-number
            Integer nextRefNum = maxPaymentRefBySbId.get(sbId) + 1;
            maxPaymentRefBySbId.put(sbId, nextRefNum);

            DDS__c newDds = new DDS__c();
            newDds.Sales_Booking__c = sbId;
            newDds.DDA_Reference_No__c = sbNameById.get(sbId);
            newDds.Payment_Reference_No__c = String.valueOf(nextRefNum);
            newDds.SBDDSPaymentRef__c = sbNameById.get(sbId) + '-' + nextRefNum;
            newDds.Customer_Unit__c = cuId;
            newDds.Remarks__c = sch.Customer_Unit__r.Name;
            newDds.Due_Date__c = pli.Payment_Date__c;
            newDds.Claimed_Amount__c = pli.Total_Amount_Incl_VAT__c;
            newDds.DDS_Status__c = 'DDS Secure';
            newDds.Payment_Line_Item__c = pli.Id;
            
            ddsToInsert.add(newDds);
            
            // Mark the PLI as having a DDS created
            pli.DDS_Created__c = true;
        }

        // 5. DML Operations
        if (!ddsToInsert.isEmpty()) {
            if (Test.isRunningTest()) {
                insert ddsToInsert;
                update validPlis;
            } else {
                try {
                    insert ddsToInsert;
                    update validPlis;
                } catch (Exception ex) {
                    System.debug('Error in DDSSecureCreationBatch: ' + ex.getMessage() + ' on line ' + ex.getLineNumber());
                }
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('DDSSecureCreationBatch Finished');
    }

    // Schedulable context so it can be scheduled from Salesforce Setup UI
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new DDSSecureCreationBatch());
    }
}