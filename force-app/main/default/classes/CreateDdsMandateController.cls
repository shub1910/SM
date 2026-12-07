public with sharing class CreateDdsMandateController {

    @AuraEnabled
    public static void saveSchedule(Id cuId, Date startDate, Date endDate, String ddsType, String secureType, String originatorRefNo, String originatorIdCode, List<Id> documentIds) {
        try {
            // Enforce Document Upload
            if (documentIds == null || documentIds.isEmpty()) {
                AuraHandledException ahe = new AuraHandledException('Please upload the requirement document before saving.');
                ahe.setMessage('Please upload the requirement document before saving.');
                throw ahe;
            }

            Id sbId = null;
            if (cuId != null) {
                sbId = [SELECT Sales_Booking__c FROM Customer_Unit__c WHERE Id = :cuId LIMIT 1].Sales_Booking__c;
            }

            DDS_Mandate__c sch = new DDS_Mandate__c();
            sch.Customer_Unit__c = cuId;
            sch.Sales_Booking__c = sbId;
            sch.Start_Date__c = startDate;
            sch.End_Date__c = endDate;
            sch.Type__c = ddsType;
            sch.Is_Active__c = true;
            sch.Originators_Reference_Number__c = originatorRefNo;
            sch.Origninators_Identification_Code__c = originatorIdCode;
            insert sch;

            List<ContentDocumentLink> linksToInsert = new List<ContentDocumentLink>();
            for (Id docId : documentIds) {
                ContentDocumentLink cdl = new ContentDocumentLink();
                cdl.ContentDocumentId = docId;
                cdl.LinkedEntityId = sch.Id;
                cdl.ShareType = 'V';
                linksToInsert.add(cdl);
            }
            if (!linksToInsert.isEmpty()) {
                insert linksToInsert;
            }

            // Update Sales Booking with Secure Type
            if (sbId != null) {
                Sales_Booking__c sb = new Sales_Booking__c(Id = sbId);
                sb.DDS_Secure_Type__c = secureType;
                update sb;
            }

        } catch (Exception e) {
            AuraHandledException ahe = new AuraHandledException(e.getMessage());
            ahe.setMessage(e.getMessage());
            throw ahe;
        }
    }
}