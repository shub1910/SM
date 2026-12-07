public with sharing class CreateDdsScheduleController {
    
    @AuraEnabled
    public static List<Payment_Line_Item__c> getMatchingPLIs(Id mandateId) {
        try {
            DDS_Mandate__c sch = [
                SELECT Id, Start_Date__c, End_Date__c, Type__c, Customer_Unit__c,
                       Customer_Unit__r.Sales_Booking__c,
                       Customer_Unit__r.Sales_Booking__r.DDS_Secure_Type__c
                FROM DDS_Mandate__c 
                WHERE Id = :mandateId
            ];

            if (sch.Customer_Unit__c == null) {
                return new List<Payment_Line_Item__c>();
            }

            if (sch.Start_Date__c == null || sch.End_Date__c == null || String.isBlank(sch.Type__c)) {
                AuraHandledException ahe = new AuraHandledException('Start Date, End Date, and Type must be populated on the DDS Mandate to filter PLIs.');
                ahe.setMessage('Start Date, End Date, and Type must be populated on the DDS Mandate to filter PLIs.');
                throw ahe;
            }

            // The batch only processes if the Secure Type is not blank, let's enforce that here too? 
            // The requirement didn't strictly say it, but it makes sense that they can't create schedules without a secure type.
            if (String.isBlank(sch.Customer_Unit__r.Sales_Booking__r.DDS_Secure_Type__c)) {
                AuraHandledException ahe = new AuraHandledException('DDS Secure Type is not set on the Sales Booking.');
                ahe.setMessage('DDS Secure Type is not set on the Sales Booking.');
                throw ahe;
            }

            List<Payment_Line_Item__c> pliList = [
                SELECT Id, Name, Selected_Payment_Plan__r.Customer_Unit__c, 
                       Payment_Date__c, Total_Amount_Incl_VAT__c, Installment__c
                FROM Payment_Line_Item__c 
                WHERE Selected_Payment_Plan__r.Customer_Unit__c = :sch.Customer_Unit__c
                AND DDS_Created__c = false
                AND Payment_Plan_Name__c != 'DLD Payment Plan'
                AND Payment_Date__c >= :sch.Start_Date__c 
                AND Payment_Date__c <= :sch.End_Date__c
            ];

            List<Payment_Line_Item__c> validPlis = new List<Payment_Line_Item__c>();
            for (Payment_Line_Item__c pli : pliList) {
                // Type filtering logic based on Payment Line Item's Installment__c field
                if (sch.Type__c == 'DP' && pli.Installment__c != 'DP') {
                    continue;
                }
                
                if (sch.Type__c == 'Installment' && (String.isBlank(pli.Installment__c) || !pli.Installment__c.toUpperCase().startsWith('I'))) {
                    continue;
                }
                
                validPlis.add(pli);
            }

            return validPlis;

        } catch (Exception e) {
            AuraHandledException ahe = new AuraHandledException(e.getMessage());
            ahe.setMessage(e.getMessage());
            throw ahe;
        }
    }

    @AuraEnabled
    public static void createDDSForPLIs(Id mandateId, List<Id> pliIds) {
        try {
            if (pliIds.isEmpty()) return;

            DDS_Mandate__c sch = [
                SELECT Id, Customer_Unit__c,
                       Customer_Unit__r.Sales_Booking__c,
                       Customer_Unit__r.Sales_Booking__r.Name,
                       Customer_Unit__r.Name
                FROM DDS_Mandate__c 
                WHERE Id = :mandateId
            ];

            List<Payment_Line_Item__c> validPlis = [
                SELECT Id, Payment_Date__c, Total_Amount_Incl_VAT__c
                FROM Payment_Line_Item__c
                WHERE Id IN :pliIds
            ];

            Id sbId = sch.Customer_Unit__r.Sales_Booking__c;
            String sbName = sch.Customer_Unit__r.Sales_Booking__r.Name;
            String sbNameClean = String.isNotBlank(sbName) ? sbName.replace('-', '') : '';

            // Find max Payment Reference Number for the Sales Booking
            Integer maxPaymentRef = 0;
            for (DDS__c existingDds : [SELECT Payment_Reference_No__c FROM DDS__c WHERE Sales_Booking__c = :sbId AND Payment_Reference_No__c != null]) {
                try {
                    Integer refNum = Integer.valueOf(existingDds.Payment_Reference_No__c.trim());
                    if (refNum > maxPaymentRef) {
                        maxPaymentRef = refNum;
                    }
                } catch (Exception e) {
                    // Ignore non-numeric payment references
                }
            }

            // Build DDS Records
            List<DDS__c> ddsToInsert = new List<DDS__c>();
            for (Payment_Line_Item__c pli : validPlis) {
                maxPaymentRef++;
                Integer nextRefNum = maxPaymentRef;

                DDS__c newDds = new DDS__c();
                newDds.Sales_Booking__c = sbId;
                newDds.DDA_Reference_No__c = sbNameClean;
                newDds.Payment_Reference_No__c = String.valueOf(nextRefNum);
                newDds.SBDDSPaymentRef__c = sbNameClean + '-' + nextRefNum;
                newDds.Customer_Unit__c = sch.Customer_Unit__c;
                newDds.DDS_Mandate__c = mandateId;
                newDds.Remarks__c = sch.Customer_Unit__r.Name;
                newDds.Due_Date__c = pli.Payment_Date__c;
                newDds.Claimed_Amount__c = pli.Total_Amount_Incl_VAT__c;
                newDds.DDS_Status__c = 'DDS Secure';
                newDds.Payment_Line_Item__c = pli.Id;
                
                ddsToInsert.add(newDds);
                
                // Mark the PLI as having a DDS created
                pli.DDS_Created__c = true;
            }

            if (!ddsToInsert.isEmpty()) {
                insert ddsToInsert;
                update validPlis;
                
                sch.DDS_Created__c = true;
                update sch;
            }

        } catch (Exception e) {
            AuraHandledException ahe = new AuraHandledException(e.getMessage());
            ahe.setMessage(e.getMessage());
            throw ahe;
        }
    }
}