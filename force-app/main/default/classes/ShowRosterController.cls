public class ShowRosterController {
    
    @Auraenabled
    public static list<Roster__c> getRosters(Filter filterObj){
        system.debug('valuess > '+filterObj);
        string query = 'SELECT Id, Name, Start_Date__c, End_Date__c, Period__c ,User__c, ';
        query += 'User__r.Name, Manager_Name__c, User__r.Country__c, Status__c FROM Roster__c ';
        
        List<String> conditions = new List<String>();
        if(!String.isBlank(filterObj.Manager)){
            String cnd = ' User__r.ManagerId = \'' + filterObj.Manager + '\'';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.User)){
            String cnd = ' User__c =  \'' + filterObj.User + '\'';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.Month)){
            String cnd = ' Period__c =  \'' + String.escapeSingleQuotes(filterObj.Month) + '\'';
            conditions.add(cnd);
        }
        if(filterObj.Start_Date != null && filterObj.End_Date != null){
            Date sDT = filterObj.Start_Date;
            String cndStartDate = ' (Start_Date__c >= : sDT ';
            conditions.add(cndStartDate);
            System.debug('Start Date '+sDT);
            Date eDT = filterObj.End_Date;
            System.debug('End Date '+eDT);
            String cndEndDate = ' Start_Date__c <= : eDT) ';
            conditions.add(cndEndDate);
        }
        if(filterObj.Start_Date != null && filterObj.End_Date == null){
            System.debug('2');
            Date strtdt = Date.valueOf(filterObj.Start_Date);
            String cnd = ' Start_Date__c = : strtdt';
            conditions.add(cnd);
        }
        if(filterObj.End_Date != null && filterObj.Start_Date == null){
            System.debug('3');
            Date endDt = Date.valueOf(filterObj.End_Date);
            String cnd = 'End_Date__c = : endDt';
            conditions.add(cnd);
        }
        if(!String.isBlank(filterObj.Country)){
            String cnd = ' User__r.Country__c  =  \'' + String.escapeSingleQuotes(filterObj.Country) + '\'';
            conditions.add(cnd);
        }
        System.debug( String.join(conditions, ' AND '));
        query += conditions.size() > 0 ? ' WHERE ' + String.join(conditions, ' AND ') : '';
        System.debug(query);
        return Database.query(query);
        
    }
    
    @AuraEnabled(cacheable=true)
    public static List<PicklistFieldDetails> getPicklistFieldsValueset(){  
        List<PicklistFieldDetails> lstPicklistField = new List<PicklistFieldDetails>();
        
        /*PicklistFieldDetails user = new PicklistFieldDetails('User');
        user.picklistValueSet.add(new pickListValueSet('None', ''));
        for(User u : [SELECT Id , Name, ManagerId FROM User WHERE isActive = true AND userRole.name like 'Property Consultant%']) {
            user.picklistValueSet.add(new pickListValueSet(u.Name, u.Id));
        }
        lstPicklistField.add(user);*/
        
        PicklistFieldDetails manager = new PicklistFieldDetails('Manager');
        Set<Id> managerIdSet = new Set<Id>();
        Set<String> managerRoles = new Set<string>(New List<String>(System.label.Manager_Roles.split(',')));

        for(User u :[SELECT Id, Name, ManagerId FROM User WHERE isActive =true AND userRole.name IN: managerRoles]) {//Add by labels
            if(u.ManagerId != null){
                managerIdSet.add(u.Id);
            }
        }
        
        manager.picklistValueSet.add(new pickListValueSet('None', ''));
        for(User u : [SELECT Id , Name, ManagerId FROM User WHERE isActive = true and Id IN : managerIdSet]) {
            manager.picklistValueSet.add(new pickListValueSet(u.Name, u.Id));
            System.debug('Adding'+ u.Name);
        }
        lstPicklistField.add(manager);
        System.debug('managers ==>'+ JSON.serialize(lstPicklistField));
        
        Schema.DescribeFieldResult fieldResult; 
        List<Schema.PicklistEntry> ple; 
        
        PicklistFieldDetails country = new PicklistFieldDetails('country');
        ple = Lead.Country_of_Residence__c.getDescribe().getPicklistValues();
        country.picklistValueSet.add(new pickListValueSet('None', ''));
        for(Schema.PicklistEntry pe : ple) {
            country.picklistValueSet.add(new pickListValueSet(pe.getLabel(), pe.getValue()));
        }
        lstPicklistField.add(country);
        
        PicklistFieldDetails rosterUsers = new PicklistFieldDetails('rosterUsers');
        List<Roster__c> lstRoster = [SELECT Id, User__c, start_Date__c FROM Roster__c 
                                     WHERE Start_Date__c =: System.today()];
        Set<Id> rosterUsrId = new Set<Id>();
        for(Roster__c ros : lstRoster){
            rosterUsrId.add(ros.User__c);
        }
        
        for(User u : [SELECT Id , Name FROM User WHERE isActive = true AND Id NOT IN :rosterUsrId
                      AND ManagerId IN: managerIdSet]) {
                          rosterUsers.picklistValueSet.add(new pickListValueSet(u.Name, u.Id));
                      }
        lstPicklistField.add(rosterUsers);
        
        return lstPicklistField;
    }

    @AuraEnabled(cacheable=true)
    public static List<PickListValueSet> getPropertyConsultantPicklistValues(String managerId){  
        List<PickListValueSet> listPicklistValues = new List<PickListValueSet>();
        List<User> propertyConsultantList = new List<User>();
        String queryString = 'SELECT Id, Name, ManagerId FROM User WHERE isActive = true';
        if(String.isNotBlank(managerId)){
            queryString += ' AND ManagerId = \'' + managerId + '\'';
        }
        System.debug('queryString ::::: '+ queryString);
        propertyConsultantList = Database.query(queryString);
        listPicklistValues.add(new pickListValueSet('None', ''));
        for(User u : propertyConsultantList) {
            listPicklistValues.add(new pickListValueSet(u.Name, u.Id));
        }
        return listPicklistValues;
    }
    
    @AuraEnabled
    public static void updateRostersStatus(List<Roster__c> lstRosters){
        if(lstRosters.size() > 0){
            Database.update(lstRosters);
        }
    }
    
    @AuraEnabled
    public static Boolean createRostersForSpecificUser(Id userId){
        Integer forMonth = Date.today().month();
        Integer forYear = Date.today().year();
        Integer daysInMonth = Date.daysInMonth(forYear, forMonth);
        
        User u = [SELECT Id , country__c FROM User WHERE Id = :userId];
        
        List<Roster__c> lstRosterToInsert = new List<Roster__c>();
        for(Integer forDay = Date.today().day(); forDay <= daysInMonth; forDay++){
            DateTime tempDate = DateTime.newInstance(forYear, forMonth, forDay, 4, 4, 4);
            String dayOfWeek = tempDate.format('E');
            Date startEndDate = Date.newInstance(forYear, forMonth, forDay);
            Roster__c roster = new Roster__c();
            roster.Start_Date__c = startEndDate;
            roster.End_Date__c = startEndDate;
            roster.User__c = userId;
            roster.Country__c = u.Country__c;
            if(u.Country__c == 'Oman' || u.Country__c == 'Qatar'){
                roster.Status__c = (dayOfWeek != 'Fri' && dayOfWeek != 'Sat') ? 'Available' : 'Not Available';
            }else{
                roster.Status__c = (dayOfWeek != 'Sun' && dayOfWeek != 'Sat') ? 'Available' : 'Not Available';
            }
            
            lstRosterToInsert.add(roster);
        }
        try{
            if(lstRosterToInsert.size() > 0){
                Database.insert(lstRosterToInsert);
                return true;
            }
        }catch(Exception e){
            System.debug('Exception raised '+e);
            return false;
        }
        return true;
    }
    
    public class Filter{
        @AuraEnabled
        public String Manager{get;set;}
        @AuraEnabled
        public String User{get;set;}
        @AuraEnabled
        public String Month{get;set;}
        @AuraEnabled
        public Date Start_Date{get;set;}
        @AuraEnabled
        public Date End_Date{get;set;}
        @AuraEnabled
        public String Country{get;set;}  
    }

    public class PicklistFieldDetails{
        @AuraEnabled public String fieldLabel;
        @AuraEnabled public List<pickListValueSet> picklistValueSet = new List<pickListValueSet>();
        
        public PicklistFieldDetails(String fieldLabel){
            this.fieldLabel = fieldLabel;
        } 
    }
    
    public class pickListValueSet{
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        
        public pickListValueSet(String label, String value){
            this.label = label;
            this.value = value;
        }
    }
}