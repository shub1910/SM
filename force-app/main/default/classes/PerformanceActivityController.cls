public with sharing class PerformanceActivityController {
    
    private static Activity_Planner_Access__mdt CFG;
    
    private static Activity_Planner_Access__mdt getConfig() {
        if (CFG == null) {
            CFG = Activity_Planner_Access__mdt.getInstance('Default');
        }
        return CFG;
    }
    
    private static String norm(String val) {
        return val == null ? null : val.trim().toUpperCase();
    }
    
    @AuraEnabled(cacheable=true)
    public static List<Agency__c> searchAgencies(String searchKey) {
        if (String.isBlank(searchKey)) return new List<Agency__c>();
        
        return [
            SELECT Id, Name
            FROM Agency__c
            WHERE Name LIKE :('%' + searchKey + '%')
        ];
    }
    
    @AuraEnabled(cacheable=true)
    public static List<Project__c> searchProjects(String searchKey) {
        if (String.isBlank(searchKey)) return new List<Project__c>();
        
        return [
            SELECT Id, Name
            FROM Project__c
            WHERE Name LIKE :('%' + searchKey + '%')
        ];
    }
    
    private static Id getDefaultUnregisteredAgencyId() {
        List<Agency__c> agencies = [
            SELECT Id
            FROM Agency__c
            WHERE Name = 'Unregistered Agency'
        ];
        
        if (agencies.isEmpty()) {
            throw new AuraHandledException(
                'Default "Unregistered Agency" record is missing. Contact Admin.'
            );
        }
        
        return agencies[0].Id;
    }
    
    @AuraEnabled(cacheable=true)
    public static Agency__c getAgencyById(Id agencyId) {
        if (agencyId == null) return null;
        
        List<Agency__c> agencies = [
            SELECT Id, Name
            FROM Agency__c
            WHERE Id = :agencyId
        ];
        
        return agencies.isEmpty() ? null : agencies[0];
    }
    
    private static Id getRecordTypeIdByActivityType(String activityType) {
        
        if (String.isBlank(activityType)) return null;
        
        Activity_Planner_Access__mdt cfg = getConfig();
        if (cfg == null) return null;
        
        Set<String> agencyTypes = new Set<String>();
        for (String s : cfg.Agency_Activity_Types__c.split(',')) {
            agencyTypes.add(norm(s));
        }
        
        Set<String> trainingTypes = new Set<String>();
        for (String s : cfg.Training_Activity_Types__c.split(',')) {
            trainingTypes.add(norm(s));
        }
        
        String at = norm(activityType);
        String rtDevName;
        
        if (agencyTypes.contains(at)) {
            rtDevName = 'Agency_Activity';
        } else if (trainingTypes.contains(at)) {
            rtDevName = 'Training_Activity';
        } 
        
       if (rtDevName == null) return null;

        List<RecordType> rts = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Work_Log_Activity__c'
            AND DeveloperName = :rtDevName
            LIMIT 1
        ];

        return rts.isEmpty() ? null : rts[0].Id;
    }
    
    @AuraEnabled(cacheable=true)
    public static Integer getMeetingPastDaysLimit() {
        
        Activity_Planner_Access__mdt cfg = getConfig();
        
        if (cfg == null || cfg.Meeting_Past_Days_Limit__c == null) {
            return 4;
        }
        
        return Integer.valueOf(cfg.Meeting_Past_Days_Limit__c);
    }
    
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getRestrictedActivityConfig() {
        
        Activity_Planner_Access__mdt cfg = getConfig();
        
        Map<String, Object> result = new Map<String, Object>{
            'profiles' => new List<String>(),
                'categories' => new List<String>(),
                'departments' => new List<String>(),
                'activityTypes' => new List<String>()
                };
                    
                    if (cfg == null) return result;
        
        if (!String.isBlank(cfg.Restricted_Profiles__c)) {
            result.put('profiles', cfg.Restricted_Profiles__c.split(','));
        }
        
        if (!String.isBlank(cfg.Restricted_Categories__c)) {
            result.put('categories', cfg.Restricted_Categories__c.split(','));
        }
        
        if (!String.isBlank(cfg.Restricted_Departments__c)) {
            result.put('departments', cfg.Restricted_Departments__c.split(','));
        }
        
        if (!String.isBlank(cfg.Restricted_Activity_Types__c)) {
            List<String> types = new List<String>();
            for (String s : cfg.Restricted_Activity_Types__c.split(',')) {
                types.add(s.trim());
            }
            result.put('activityTypes', types);
        }
        
        return result;
    }
    
    @AuraEnabled
    public static void linkFilesToRecord(
        Id recordId,
        List<Id> contentDocumentIds
    ) {
        if (recordId == null || contentDocumentIds == null || contentDocumentIds.isEmpty()) {
            return;
        }
        
        List<ContentDocumentLink> links = new List<ContentDocumentLink>();
        
        for (Id docId : contentDocumentIds) {
            links.add(new ContentDocumentLink(
                ContentDocumentId = docId,
                LinkedEntityId = recordId,
                ShareType = 'V',
                Visibility = 'AllUsers'
            ));
        }
        
        insert links;
    }
    
    @AuraEnabled
    public static Id createRecord(
        Id agencyId,
        String subject,
        String agencyIfNotAny,
        String personYouMet,
        String designation,
        String email,
        String modeOfMeeting,
        Datetime meetingStart,
        Datetime meetingEnd,
        String activityStatus,
        String activityType,
        Integer attendants,
        String FutureProjects,
        String remarks,
        String selectedProjects,
        String country
    ) {
        
        Activity_Planner_Access__mdt cfg = getConfig();
        if (cfg == null) {
            throw new AuraHandledException('Configuration missing. Contact Admin.');
        }
        
        if (!hasAccess()) {
            throw new AuraHandledException(cfg.Err_No_Access__c);
        }
        
        if (agencyId == null && String.isBlank(agencyIfNotAny)) {
            throw new AuraHandledException(cfg.Err_Agency_Required__c);
        }
        
        if (String.isBlank(subject)) {
            throw new AuraHandledException(cfg.Err_Subject_Required__c);
        }
        
        if (String.isBlank(activityType)) {
            if (!String.isBlank(cfg.Agency_Meeting_Activity__c)) {
                activityType = cfg.Agency_Meeting_Activity__c;
            }
        }
        
        if (String.isBlank(activityType)) {
            throw new AuraHandledException(cfg.Err_Activity_Type_Required__c);
        }
        
        if (String.isBlank(activityStatus)) {
            throw new AuraHandledException(cfg.Err_Activity_Status_Required__c);
        }
        
        String at = norm(activityType);
        String agencyMeeting = norm(cfg.Agency_Meeting_Activity__c);
        String siteVisit = norm(cfg.Site_Visit_Activity__c);
        
        if (at == agencyMeeting && String.isBlank(modeOfMeeting)) {
            throw new AuraHandledException(cfg.Err_Mode_Required__c);
        }
        
        if (
            at == siteVisit &&
            String.isBlank(selectedProjects) &&
            String.isBlank(FutureProjects)
        ) {
            throw new AuraHandledException(cfg.Err_Project_Required__c);
        }
        
        if (
            at == siteVisit &&
            (meetingStart == null || meetingEnd == null)
        ) {
            throw new AuraHandledException(cfg.Err_Meeting_Dates_Required__c);
        }
        
        if (meetingStart != null && meetingEnd != null && meetingEnd < meetingStart) {
            throw new AuraHandledException(cfg.Err_Meeting_Dates_Invalid__c);
        }
        
        Work_Log_Activity__c record = new Work_Log_Activity__c();
        
        record.Subject__c = subject;
        
        if (agencyId != null) {
            record.Agency__c = agencyId;
            record.Agency_Name_If_Not_Any__c = null;
        } else {
            record.Agency__c = getDefaultUnregisteredAgencyId();
            record.Agency_Name_If_Not_Any__c = agencyIfNotAny;
        }
        
        record.Person_You_Met__c = personYouMet;
        record.Designation__c = designation;
        record.Email__c = email;
        record.Mode_of_Meeting__c = modeOfMeeting;
        record.Meeting_Start_Date__c = meetingStart;
        record.Meeting_End_Date__c = meetingEnd;
        record.Activity_Status__c = activityStatus;
        record.Activity_Type__c = activityType;
        record.Number_of_Attendants__c = attendants;
        record.Projects_If_Not_Any__c = FutureProjects;
        record.Remarks__c = remarks;
        record.Selected_Projects__c = selectedProjects;
        record.Country__c = country;
        
        Id recordTypeId = getRecordTypeIdByActivityType(activityType);
        if (recordTypeId != null) {
            record.RecordTypeId = recordTypeId;
        }
        
        insert record;
        return record.Id;
    }
    
    @AuraEnabled
    public static void updateComments(Id recordId, String comments) {
        
        if (recordId == null) return;
        
        List<Work_Log_Activity__c> recs = [
            SELECT Id, Comments__c
            FROM Work_Log_Activity__c
            WHERE Id = :recordId
        ];
        
        if (recs.isEmpty()) {
            return; 
        }
        
        Work_Log_Activity__c rec = recs[0];
        rec.Comments__c = comments;
        update rec;
    }
    
    
    
    @AuraEnabled
    public static Boolean validateAndDeleteFile(Id contentDocumentId, Integer maxSizeBytes) {
        
        ContentVersion cv = [
            SELECT ContentSize, ContentDocumentId
            FROM ContentVersion
            WHERE ContentDocumentId = :contentDocumentId
            ORDER BY CreatedDate DESC LIMIT 1
        ];
        
        if (cv.ContentSize > maxSizeBytes) {
            delete [
                SELECT Id
                FROM ContentDocument
                WHERE Id = :cv.ContentDocumentId
            ];
            return false;
        }
        return true;
    }
    
    @AuraEnabled
    public static void deleteContentDocument(Id contentDocumentId) {
        delete [
            SELECT Id
            FROM ContentDocument
            WHERE Id = :contentDocumentId
        ];
    }
    
    @AuraEnabled(cacheable=true)
    public static Boolean hasAccess() {
        
        User u = [
            SELECT Profile.Name, Catogory__c, Department_Division__c
            FROM User
            WHERE Id = :UserInfo.getUserId()
        ];
        
        Activity_Planner_Access__mdt cfg = getConfig();
        if (cfg == null) return false;
        
        Set<String> allowedProfiles = new Set<String>();
        for (String p : cfg.Allowed_Profiles__c.split(',')) {
            allowedProfiles.add(p.trim());
        }
        
        Boolean validProfile = allowedProfiles.contains(u.Profile.Name);
        
        Boolean validCategory =
            String.isBlank(cfg.Allowed_Categories__c) ||
            cfg.Allowed_Categories__c == u.Catogory__c;

        Boolean validDepartment =
            String.isBlank(cfg.Allowed_Departments__c) ||
            cfg.Allowed_Departments__c == u.Department_Division__c;
        
        return validProfile && (validCategory || validDepartment);
    }
    
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getUserContext() {
        User u = [
            SELECT Profile.Name, Catogory__c, Department_Division__c
            FROM User
            WHERE Id = :UserInfo.getUserId()
        ];
        
        return new Map<String, String>{
            'profile' => u.Profile.Name,
                'category' => u.Catogory__c,
                'department' => u.Department_Division__c
                };
                    }
    
}