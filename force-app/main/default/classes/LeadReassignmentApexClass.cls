/******************************************************************************************************************************
 * Classname        : LeadReassignmentApexClass
 * TestClasses      : 
 * Author           : deepak.patil@dxfuturetech.com
 * ==================================================================================================================
 * ver      Date            Author              Description
 * 1.0      2-Sep-2024    Arundhati Bhure      Class Creation for Lead Reassignment functionality
 * 1.1      20-10-2025    Adarsh Puthalath     Added filter for Lead Status in getPicklistFieldsValueset method
 * 1.2      22-10-2025    Adarsh Puthalath     limited the number of records to 50000. Hitting SOQL query limit. Temporary fix
 *******************************************************************************************************************************/

public with sharing class LeadReassignmentApexClass {
    @AuraEnabled(cacheable=true)
    public static List<PicklistFieldDetails> getPicklistFieldsValueset(){        
        List<PicklistFieldDetails> lstPicklistField = new List<PicklistFieldDetails>();
        
        Schema.DescribeFieldResult fieldResult; 
        List<Schema.PicklistEntry> ple; 
    
        PicklistFieldDetails leadSource = new PicklistFieldDetails('LeadSource');
        fieldResult = Lead.LeadSource.getDescribe();
        ple = fieldResult.getPicklistValues();
        leadSource.picklistValueSet.add(new pickListValueSet('None', ''));
        for( Schema.PicklistEntry pe : ple) {
            leadSource.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(leadSource);

        PicklistFieldDetails nationality = new PicklistFieldDetails('Nationality');
        fieldResult = Lead.Nationality__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        nationality.picklistValueSet.add(new pickListValueSet('None', ''));
        for(Schema.PicklistEntry pe : ple) {
            nationality.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(nationality);
        
      

        // Language Prefered

        PicklistFieldDetails languagePrefered = new PicklistFieldDetails('Preferred Language');
        fieldResult = Lead.Preferred_Language__c.getDescribe();
        ple = fieldResult.getPicklistValues();
        languagePrefered.picklistValueSet.add(new pickListValueSet('None', ''));
        for(Schema.PicklistEntry pe : ple) {
            languagePrefered.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(languagePrefered);
        
        PicklistFieldDetails user = new PicklistFieldDetails('User');
        for(User u : [Select Id, name from User Where IsActive = true and Profile.Name IN ('Property Consultant' ,'Sales Manager', 'Telesales Agents') and Catogory__c != 'Indirect Sales']){
            user.picklistValueSet.add(new pickListValueSet(u.name, u.id));
        }
        lstPicklistField.add(user);
        
        PicklistFieldDetails queue = new PicklistFieldDetails('Queue');
        for(QueueSobject q : [SELECT QueueId, Queue.Name, SobjectType FROM QueueSobject Where SobjectType = 'Lead' ]){
            queue.picklistValueSet.add(new pickListValueSet(q.Queue.Name == null? 'no name': q.Queue.Name , q.QueueId));
        }
        lstPicklistField.add(queue);

        //v1.1 Start
        PicklistFieldDetails leadStatus = new PicklistFieldDetails('Status');
        fieldResult = Lead.Status.getDescribe();
        ple = fieldResult.getPicklistValues();
        leadStatus.picklistValueSet.add(new pickListValueSet('None', ''));
        for( Schema.PicklistEntry pe : ple) {
            //v1.2 Start
            if(!Constants.leadReassignmentExcludeStatus.contains(pe.getValue())){
                leadStatus.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
            }
            //v1.2 End
        }
        lstPicklistField.add(leadStatus);   
        //v1.1 End    
        
        
        return lstPicklistField;
    }
    @AuraEnabled
    public static List<Lead> getFilteredList(Filter filterObj){
        System.debug('Check filtered obj '+ filterObj);
        String query = 'Select Id,CreatedDate, Name, LeadSource, Rating, Email_Address_Masked__c, Mobile_Number_Masked__c, Mobile_Country_Code__c, Status, ';
        query+= ' Duplicate_Lead__c, Nationality__c, Country_Of_Residence__c, Unregistered_Broker_Name__c, Agency__c, Assigned_Date__c, Campaign__c, Campaign__r.Name, ';
        query+= ' Agency__r.Name, Preferred_Language__c, Owner.Name, OwnerId from Lead'; 
       
        
        List<String> conditions = new List<String>();
        if(!String.isBlank(filterObj.Leadsource)){
            String cnd = 'LeadSource = \'' + filterObj.Leadsource + '\'';
            conditions.add(cnd);
        }
       
        if(filterObj.Owners != null && filterObj.Owners.size() > 0){
            Set<String> setOwnerIds = new Set<String>(filterObj.Owners);
            
            String cnd = ' OwnerId in : setOwnerIds ' ;//+ filterObj.Owners + '';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.Nationality)){
            String cnd = ' Nationality__c =  \'' + filterObj.Nationality + '\'';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.PreferredLanguage)){
            String cnd = ' Preferred_Language__c =  \'' + filterObj.PreferredLanguage + '\'';
            conditions.add(cnd);
        }
           
        if(!String.isBlank(filterObj.Project)){
            String cnd = ' Interested_Project__c =  \'' + filterObj.Project + '\'';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.Campaign)){
            String cnd = ' Campaign__c =  \'' + filterObj.Campaign + '\'';
            conditions.add(cnd);
            system.debug('Campaign Value '+filterObj.Campaign);
        }
       
        if(!String.isBlank(filterObj.LeadId)){
            String cnd = ' Lead_Id__c like  \'%' + String.escapeSingleQuotes(filterObj.LeadId) + '%\'';
            conditions.add(cnd);
        }

        //v1.1 Start
        if(!String.isBlank(filterObj.Status)){
            String cnd = 'Status = \'' + filterObj.Status + '\'';
            conditions.add(cnd);
        }
        //v1.1 End

        //v1.2 Start
        String statusList = '';
        for(String status : Constants.leadReassignmentExcludeStatus){
            statusList += '\'' + status + '\',';
        }

        statusList = statusList.removeEnd(',');
        if(statusList != ''){
            String cnd = 'Status NOT IN (' + statusList +')';
            conditions.add(cnd);
        }       
        //v1.2 End
       
        System.debug( String.join(conditions, ' AND '));
        query += conditions.size() > 0 ? ' Where ' + String.join(conditions, ' AND ') : '';

        String aggQuery = 'Select count() from Lead';
        aggQuery += conditions.size() > 0 ? ' Where ' + String.join(conditions, ' AND ') : '';

        Integer countVal = Database.countQuery(aggQuery);
        if (countVal > 50000) {
            throw new AuraHandledException('Too many results found. Please apply filters to narrow down your search.');
        }

        query += ' order by CreatedDate DESC limit 50000'; //v1.2
        System.debug((query));
        
        return Database.query(query);
    }
    public class PicklistFieldDetails{
        @AuraEnabled
        public String fieldLabel;
        @AuraEnabled
        public List<pickListValueSet> picklistValueSet= new List<pickListValueSet>();
        
        public PicklistFieldDetails(String fieldLabel){
            this.fieldLabel = fieldLabel;
        } 
    }
    
    public class pickListValueSet{
        @AuraEnabled
        public String label;
        @AuraEnabled
        public String value;
        
        public pickListValueSet(String label, String value){
            this.label = label;
            this.value = value;
        }
    }
    
    public class Filter{
        @AuraEnabled
        public String Leadsource{get;set;}
        @AuraEnabled
        public List<String> Owners{get;set;}
        @AuraEnabled
        public String Nationality{get;set;}
        @AuraEnabled
        public String Project{get;set;}
        @AuraEnabled
        public String LeadId{get;set;}
        @AuraEnabled
        public String PreferredLanguage{get;set;}
        @AuraEnabled
        public String CreatedDate{get;set;}
        @AuraEnabled
        public String Campaign{get;set;}
        
        //v1.1 Start
        @AuraEnabled
        public String Status{get;set;}
        //v1.1 End
    }
    
}