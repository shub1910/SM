public without sharing class LeadCreationController {

    @AuraEnabled(cacheable=true)
    public static User getLoggedInUserProfile(){
        User pn = [SELECT Id, Profile.Name, Catogory__c FROM User WHERE Id =:Userinfo.getUserId()];
        return pn;
    }

    @AuraEnabled(cacheable=true)
    public static String getPersonLeadRecordTypeId() {
        return Schema.SObjectType.Lead.getRecordTypeInfosByName().get('Person Lead').getRecordTypeId();
    }

    @AuraEnabled(cacheable=true)
    public static String getBusinessLeadRecordTypeId() {
        return Schema.SObjectType.Lead.getRecordTypeInfosByName().get('Business Lead').getRecordTypeId();
    }

    @AuraEnabled(cacheable=true)
    public static String getBrokerCorporateRecordTypeId() {
        return Schema.SObjectType.Lead.getRecordTypeInfosByName().get('Broker Corporate').getRecordTypeId();
    }

    @AuraEnabled(cacheable=true)
    public static String getBrokerIndividualRecordTypeId() {
        return Schema.SObjectType.Lead.getRecordTypeInfosByName().get('Broker Individual').getRecordTypeId();
    }

    @AuraEnabled(cacheable=true)
    public static List<Lead> findDuplicateLeads(String emailVal,String countryCode, String phoneVal){
        List<Lead> leadRecs = new List<Lead>();
        try{
            leadRecs = [SELECT Id, Name, Email_Address_Masked__c, Mobile_Number_Masked__c FROM Lead WHERE Email =: emailVal OR (Mobile_Country_Code__c =: countryCode AND MobilePhone =: phoneVal)];
        } catch (Exception e) {
           System.debug('exception caught ==>'+ e.getMessage()); 
           throw new AuraHandledException(e.getMessage());
        }
        return leadRecs;
    }
   
    @AuraEnabled(cacheable=true)
    public static Boolean notToTriggerAutoAssignmentRule(){
        Id userId = UserInfo.getUserId();
        List<String> roles = System.Label.Not_to_trigger_auto_assignment_rule_roles.split(',');
        List<User> usrList = [SELECT Id, name FROM User WHERE id = :userId AND (userRole.Name LIKE 'Property Consultant%' OR userRole.Name LIKE 'Sales Manager%')];
        /* List<User> usrList = [SELECT Id, name FROM User WHERE id = :userId AND userRole.Name in : roles]; */
        User u =  usrList.size() >0 ?  usrList[0]: null ;
        
        System.debug(u);
        return u != null ? true : false ;
    }

    @AuraEnabled(cacheable=true)
    public static salesPersonWrapper getLoggedInUsersRoleName() {
        try {
            User userRoleName = [SELECT id, name, userRole.name,profile.name FROM user WHERE id =: UserInfo.getUserId()];
            system.debug('UserRoleName '+userRoleName);
            if(userRoleName.userRole != null && userRoleName.userRole.name.startsWith('Receptionist')) {
                system.debug('i am Receptionist');
                salesPersonWrapper salesPerson = new salesPersonWrapper();
                salesPerson.isReceptionist = true;
                salesPerson.isOtherUser = false;
                salesPerson.leadQueueId = [SELECT Id,Type FROM Group WHERE type = 'Queue' AND Name = 'Lead Queue'].Id;
                return salesPerson;
            } else if(userRoleName.userRole != null && system.label.User_Roles_for_Lead_Creations.split(',').contains(userRoleName.userRole.name) || userRoleName.profile.name == 'System Administrator') {
                system.debug('I am Sys Admin');
                system.debug('userRoleName.profile.name '+userRoleName.profile.name);
                String LeadQueueRecId=[SELECT Id,Type FROM Group WHERE type = 'Queue' AND Name = 'Lead Queue'].Id;
                system.debug('Lead Queue '+LeadQueueRecId);
                salesPersonWrapper salesPerson = new salesPersonWrapper();
                salesPerson.isReceptionist = false;
                salesPerson.isOtherUser = true;
               
                salesPerson.leadQueueId = [SELECT Id,Type FROM Group WHERE type = 'Queue' AND Name = 'Lead Queue'].Id;
                return salesPerson;
            } else {
                return null;
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static Boolean checkDuplicateLeadByPhone(String phoneNumber) {
        Boolean duplicateFound = false;
        List<Lead> ExistingLeads = [SELECT Id, Name, Email, Phone,MobilePhone 
                                    FROM Lead 
                                    WHERE Phone =: phoneNumber OR MobilePhone =: phoneNumber];
        if(!ExistingLeads.isEmpty()) {
            duplicateFound = true;
        }
		return duplicateFound;
    }
    
    @AuraEnabled
    public static string insertLeadRecordsForGuestUser(Lead obj ,String salesPerson) {
        system.debug('obj > '+obj + 'salesPerson ==> ' + salesPerson);
        try{
            obj.Lead_From_Site__c = true;
            INSERT obj;
            return 'success';
        } catch(exception e){
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static string insertLeadRecords(Lead obj) {
        system.debug('obj > '+obj);
        try{
            INSERT obj;
            return obj.Id;
        } catch(exception e){
            throw new AuraHandledException(e.getMessage());
        }
    }

    public class salesPersonWrapper{
        @AuraEnabled public boolean isReceptionist{get;set;}
        @AuraEnabled public boolean isOtherUser{get;set;}
        @AuraEnabled public String leadQueueId{get;set;}
    }

    
    @AuraEnabled
    public static Lead getLeadById(Id recordId) {
        if(recordId == null) return null;
        String query = getSOQL('Lead', 'Id = \'' + recordId + '\'');
        return Database.query(query);
    }

      @AuraEnabled
    public static Constants__mdt getConstant(String type) {
        if (String.isEmpty(type)) {
            return null;
        }

        Constants__mdt config = [
            SELECT JSON__c,JSON_2__c, Number__c, Text__c  FROM Constants__mdt  WHERE Type__c = :type 
            LIMIT 1
        ];

       return config;
    }


    @AuraEnabled
    public static Constants__mdt getConstantAndValidate(String type, Id leadId) {
        if (String.isEmpty(type)) {
            return null;
        }

        Constants__mdt config = getConstant(type);

        if (config == null) {
            return null;
        }

        List<String> inactiveStatuses = parseListString(config.JSON_2__c);


        List<Deal_Exception_Request__c> derRecords = [
            SELECT Status__c, Name  FROM Deal_Exception_Request__c  WHERE Lead__c = :leadId
        ];

        for (Deal_Exception_Request__c der : derRecords) {
            if (!inactiveStatuses.contains(der.Status__c)) { 
                throw new AuraHandledException(
                    'Cannot proceed: This lead related ' + der.Name + ' is in status ' + der.Status__c
                );
            }
        }

        List<Sales_Booking__c> sbRecords = [
            SELECT Deal_Status__c, Name   FROM Sales_Booking__c  WHERE Lead__c = :leadId
        ];

        for (Sales_Booking__c sb : sbRecords) {
            if (!inactiveStatuses.contains(sb.Deal_Status__c)) {
                throw new AuraHandledException(
                    'Cannot proceed: This lead related ' + sb.Name + ' is in status ' + sb.Deal_Status__c
                );
            }
        }

        return config;
    }

    private static List<String> parseListString(String jsonValue) {
        if (String.isEmpty(jsonValue)) {
            return new List<String>();
        }
        return (List<String>) JSON.deserialize(jsonValue, List<String>.class);
    }

    public static String getSOQL(String objectName, String whereClause) {
        Map<String, Schema.SObjectField> fields = Schema.getGlobalDescribe().get(objectName.toLowerCase()).getDescribe().fields.getMap();
        List<String> selectFields = new List<String>();
        
        for (Schema.SObjectField f : fields.values()) {
            if (f.getDescribe().isAccessible()) selectFields.add(f.getDescribe().getName());
        }
        if (!selectFields.contains('Id')) selectFields.add('Id');
        
        String query = 'SELECT ' + String.join(selectFields, ',') + ' FROM ' + objectName;
        if (!String.isBlank(whereClause)) query += ' WHERE ' + whereClause;
        
        return query;
    }
    
    @AuraEnabled
    public static void updateCallingListWithLead(String callingListId, String leadId) {
        try {
            Calling_List__c callingList = [SELECT Id, Lead__c FROM Calling_List__c WHERE Id = :callingListId LIMIT 1];
            callingList.Lead__c = leadId;
            update callingList;
            System.debug('Updated Calling List ' + callingListId + ' with Lead ' + leadId);
        } catch (Exception e) {
            throw new AuraHandledException('Error updating Calling List with Lead: ' + e.getMessage());
        }
    }
}