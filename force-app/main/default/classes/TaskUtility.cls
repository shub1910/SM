public with sharing class TaskUtility {
    public static Map<String, Sales_Booking_Task_SLAs__mdt> getAllSLAMetadataRecords() {
        // Fetch all custom metadata records
        Map<String, Sales_Booking_Task_SLAs__mdt> slaRecordsMap = Sales_Booking_Task_SLAs__mdt.getAll();
        //return metadata records as map of label, record.
        Map<String, Sales_Booking_Task_SLAs__mdt> mp=new Map<String, Sales_Booking_Task_SLAs__mdt>();
        for(String str:slaRecordsMap.keyset()){
            // mp.put(slaRecordsMap.get(str).Process_Name__c+'-'+slaRecordsMap.get(str).Task_Name__c, slaRecordsMap.get(str));
            mp.put(slaRecordsMap.get(str).Task_Name__c+'-'+slaRecordsMap.get(str).Process_Name__c, slaRecordsMap.get(str));
        }
        return mp;
    }
    public static Map<String, SB_Mode_of_Payment_SLAs__mdt> getModeOfPaymentsMetadata() {
        // Fetch all custom metadata records
        Map<String, SB_Mode_of_Payment_SLAs__mdt> slaRecordsMap = SB_Mode_of_Payment_SLAs__mdt.getAll();
        //return metadata records as map of label, record.
        Map<String, SB_Mode_of_Payment_SLAs__mdt> mp=new Map<String, SB_Mode_of_Payment_SLAs__mdt>();
        for(String str:slaRecordsMap.keyset()){
            mp.put(slaRecordsMap.get(str).Mode_Of_Payment__c, slaRecordsMap.get(str));
        }
        return mp;
    }
    public static Map<Id, List<String>> getGroupMemberEmails(List<Id> groupIds) {
        Map<Id, List<String>> groupEmailMap = new Map<Id, List<String>>();

        // Query GroupMember records to get User IDs and corresponding Group IDs
        Map<Id, List<Id>> groupToUserIds = new Map<Id, List<Id>>();
        for (GroupMember gm : [
            SELECT GroupId, UserOrGroupId 
            FROM GroupMember 
            WHERE GroupId IN :groupIds
        ]) {
            if (!groupToUserIds.containsKey(gm.GroupId)) {
                groupToUserIds.put(gm.GroupId, new List<Id>());
            }
            groupToUserIds.get(gm.GroupId).add(gm.UserOrGroupId);
        }

        // Collect all User IDs for a single query
        Set<Id> userIds = new Set<Id>();
        for (List<Id> ids : groupToUserIds.values()) {
            userIds.addAll(ids);
        }

        // Query Users for emails
        Map<Id, String> userEmails = new Map<Id, String>();
        for (User user : [
            SELECT Id, Email 
            FROM User 
            WHERE Id IN :userIds AND Email != null
        ]) {
            userEmails.put(user.Id, user.Email);
        }

        // Populate the groupEmailMap with GroupId and corresponding member emails
        for (Id groupId : groupToUserIds.keySet()) {
            List<String> emails = new List<String>();
            for (Id userId : groupToUserIds.get(groupId)) {
                if (userEmails.containsKey(userId)) {
                    emails.add(userEmails.get(userId));
                }
            }
            groupEmailMap.put(groupId, emails);
        }

        return groupEmailMap;
    }
    public static Map<Id, String> getUserEmails(List<Id> userIds) {
        Map<Id, String> userEmailMap = new Map<Id, String>();
        
        // Query Users and populate the map
        for (User user : [
            SELECT Id, Email 
            FROM User 
            WHERE Id IN :userIds AND Email != null
        ]) {
            userEmailMap.put(user.Id, user.Email);
        }
        
        return userEmailMap;
    }
    public static Map<Id, String> getGroupEmails(List<Id> groupIds) {
        Map<Id, String> groupEmailMap = new Map<Id, String>();
        
        // Query Users and populate the map
        for (Group grp : [
            SELECT Id, Email 
            FROM Group 
            WHERE Id IN :groupIds AND Email != null
        ]) {
            groupEmailMap.put(grp.Id, grp.Email);
        }
        
        return groupEmailMap;
    }
    public static Map<Id, String> getUserManagerEmails(List<Id> userIds) {
        Map<Id, String> userEmailMap = new Map<Id, String>();
        
        // Query Users and populate the map
        for (User user : [
            SELECT Id, Manager.Email 
            FROM User 
            WHERE Id IN :userIds AND Manager.Email != null
        ]) {
            userEmailMap.put(user.Id, user.Manager.Email);
        }
        
        return userEmailMap;
    }

    public static List<String> splitStringByComma(String input) {
        if (String.isBlank(input) || String.isEmpty(input)) {
            return new List<String>(); // Return an empty list if the input is blank
        }
        List<String> trimmedList = new List<String>();
        for (String item : input.split(',')) {
            trimmedList.add(item.trim());
        }
        return trimmedList;
    }
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getBuyerInfo(String recordId) {
        Buyer__c buyerRecord = [SELECT Id,Country_of_Residence__c,Buyer_Type__c from Buyer__c  WHERE Id = :recordId LIMIT 1];
        
        // Create a map to return buyer type and subsection
        Map<String, String> buyerInfo = new Map<String, String>();
        
        if (buyerRecord != null) {
            buyerInfo.put('buyerType', buyerRecord.Buyer_Type__c); // Assuming Buyer_Type__c is a field in Account
            if(buyerRecord.Buyer_Type__c == 'Individual'){
                if(buyerRecord.Country_of_Residence__c == 'United Arab Emirates'){
                    buyerInfo.put('subSection', 'United Arab Emirates'); // Assuming Sub_Section__c is a field in Account
                }else{
                    buyerInfo.put('subSection', 'International'); // Assuming Sub_Section__c is a field in Account
                }
            }else if(buyerRecord.Buyer_Type__c == 'Corporate'){
                if(buyerRecord.Company_Trade_License_Registration_Type__c == 'Free zone' || buyerRecord.Company_Trade_License_Registration_Type__c =='DMCC' || buyerRecord.Company_Trade_License_Registration_Type__c =='RAK'){
                    buyerInfo.put('subSection', 'DMCC/RAK/Freezone Company'); // Assuming Sub_Section__c is a field in Account
                }else if(buyerRecord.Company_Trade_License_Registration_Type__c == 'Registered in DED'){
                    buyerInfo.put('subSection', 'Registered in DED'); // Assuming Sub_Section__c is a field in Account
                }
            }
            
        }
        
        return buyerInfo;
    }


}