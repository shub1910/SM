public without sharing class AllocateInventoryController {
    
    @AuraEnabled(cacheable=true)
    public static string getLoggedInUserRole(){
        User currentUser = [SELECT Id,userrole.Id,userrole.name FROM User WHERE Id = :userInfo.getUserId()];
        return currentUser.userrole.name;
    }
    
    @AuraEnabled(cacheable=true)
    public static Boolean checkCurrentUserProfile(){
        User currentUser = [SELECT Id,Profile.Name FROM User WHERE Id = :userInfo.getUserId()];
        return currentUser.Profile.Name == 'Sales VP' ? true : false;
    }
    
    @AuraEnabled(cacheable=true)
    public static list<PicklistFieldDetails> getCountryValues(){
        List<PicklistFieldDetails> listOfPicklistFieldValues = new List<PicklistFieldDetails>();
        
        list<Inventory_sharing__mdt> listOperatingUnits = [SELECT Id, Country__c ,Role_Name__c  FROM Inventory_sharing__mdt];
        PicklistFieldDetails opratingUnits = new PicklistFieldDetails('Country');
        for(Inventory_sharing__mdt op : listOperatingUnits){
            opratingUnits.picklistValueSet.add(new PickListValueSet(op.Country__c, op.Country__c));
        }
        listOfPicklistFieldValues.add(opratingUnits);
        return listOfPicklistFieldValues;
    }
    
    @AuraEnabled(cacheable=true)
    public static list<PicklistFieldDetails> getRoleValues(){
        List<PicklistFieldDetails> listOfPicklistFieldValues = new List<PicklistFieldDetails>();
        Id roleId = [SELECT UserRoleId FROM User WHERE Id = :userInfo.getUserId()].UserRoleId;
        Set<Id> allSubRoleIds = getAllSubRoleIds(new Set<ID>{roleId});
        
        list<UserRole> listOperatingUnits = [SELECT Id,Name FROM userRole WHERE ID IN :allSubRoleIds OR Id = :roleId];
        PicklistFieldDetails opratingUnits = new PicklistFieldDetails('role');
        for(UserRole op : listOperatingUnits){
            opratingUnits.picklistValueSet.add(new PickListValueSet(op.Name, op.Id));
        }
        listOfPicklistFieldValues.add(opratingUnits);
        return listOfPicklistFieldValues;
    }
    
    private static Set<ID> getAllSubRoleIds(Set<ID> roleIds){
        Set<ID> currentRoleIds = new Set<ID>();
        set<Id> childRoleIds = new Set<ID>();
        for(UserRole userRole :[select Id from UserRole where ParentRoleId IN :roleIds]){
            currentRoleIds.add(userRole.Id);
        }
        if(!currentRoleIds.isEmpty()){
            for(UserRole userRole :[select Id from UserRole where ParentRoleId IN :currentRoleIds]){
                childRoleIds.add(userRole.Id);
            }
        }
        currentRoleIds.addAll(childRoleIds);
        return currentRoleIds;
    }
    
    public class inventoryAllocations{
        @auraEnabled public string Id {get;set;}
        @auraEnabled public string agency {get;set;}
        @auraEnabled public string name {get;set;}
        @auraEnabled public string inventory {get;set;}
        @auraEnabled public string user {get;set;}
        @auraEnabled public string sharingType {get;set;}
        @auraEnabled public boolean genericInventory {get;set;}
        @auraEnabled public boolean publishToAll {get;set;}
    }
    @AuraEnabled
    public static list<inventoryAllocations> getInventoryAllocationRecords(string invId){
        List<Inventory_Allocation__c> lstInventoryAllocations = new List<Inventory_Allocation__c>();
        list<inventoryAllocations> inventoryAllocationRecords = new list<inventoryAllocations>();
        for(Inventory_Allocation__c all : [SELECT Id,Agency__r.Name,User__c,User__r.name, Inventory__c,Inventory__r.Publish_to_Broker__c ,Inventory__r.Generic_Inventory__c, Sharing_Type__c,Name FROM Inventory_Allocation__c WHERE Inventory__c = : invId]){
            inventoryAllocations inv = new inventoryAllocations();
            inv.Id = all.Id;
            inv.agency = all.Agency__r.Name;
            inv.name = all.Name;
            inv.inventory = all.User__r.name;
            inv.user = all.User__c;
            inv.sharingType = all.Sharing_Type__c;
            inv.genericInventory = all.Inventory__r.Generic_Inventory__c ;
            inv.publishToAll = all.Inventory__r.Publish_to_Broker__c ;
            inventoryAllocationRecords.add(inv);
        }
        system.debug('inventoryAllocationRecords > '+inventoryAllocationRecords);
        if(!inventoryAllocationRecords.isEmpty()){
            return inventoryAllocationRecords;
        }
        else{
            return null;
        }
    }
    
    @AuraEnabled
    public static string deleteInventoryAllocationRecords(string invId){
        try{
            Inventory_Allocation__c iA = [SELECT Id,Sharing_Type__c,Inventory__r.Id,Inventory__r.ownerId,User__r.Id FROM Inventory_Allocation__c WHERE Id = :invId];
            if(iA.Sharing_Type__c == 'Owner Sharing'){
                Inventory__c inv = new Inventory__c(Id = iA.Inventory__r.Id);
                inv.ownerId = userInfo.getuserId();
                update inv;
                delete iA;
            }
            else if(iA.Sharing_Type__c == 'Broker Sharing'){
                delete iA;
            }
            else if(iA.Sharing_Type__c == 'Apex Sharing'){
                /*list<Inventory__Share> iShare = [SELECT Id FROM Inventory__Share WHERE Parentid = :iA.Inventory__r.Id AND userOrGroupId = :iA.User__r.Id];
                if(!iShare.isempty()){
                    delete iShare;
                }*/
                delete iA;
            }
            else{
                delete iA;
            }
            return 'success';
        }
        catch(exception e){
            system.debug('error deleting'+e.getmessage());
            return 'error';
        }
    }
    
    @AuraEnabled
    public static string updateCheckboxesOnInventory(string invId, boolean generic, boolean publish){
        try{
            string returnMessage = '';
            if(generic == null && publish == null){
                return 'no change';
            }
            else{
                Inventory__c inv = [SELECT Id,ownerId,Publish_to_Broker__c,Generic_Inventory__c,Broker_Name__c,Broker_Name__r.Name FROM Inventory__c WHERE Id = :invId];
                if(generic != null){
                    inv.Generic_Inventory__c = generic;
                    if(generic == false){
                        list<Inventory_Allocation__c> lstInventoryAllocation = [SELECT Id FROM Inventory_Allocation__c WHERE Inventory__c = :invId AND Sharing_Type__c = 'Owner Sharing'];
                        inv.ownerId = userInfo.getuserId();
                        if(lstInventoryAllocation.isEmpty()){
                            system.debug('here');
                            Inventory_Allocation__c invAllocate = new Inventory_Allocation__c();
                            invAllocate.Inventory__c = invId;
                            invAllocate.OwnerId = userInfo.getUserId();
                            invAllocate.Sharing_Type__c = 'Owner Sharing';
                            invAllocate.user__c = userInfo.getUserId();
                            invAllocate.Agency__c = inv.Broker_Name__c;
                            insert invAllocate;
                            returnMessage = 'success';
                        } else{
                            system.debug('here1');
                            returnMessage = 'No Inventory Allocation record created.';
                        }
                        update inv;
                    }
                    if(generic == true){
                        system.debug('here2');
                        inv.OwnerId = [SELECT Id FROM Group WHERE TYPE = 'Queue' AND DeveloperName = 'Generic_Inventory_Queue'].Id;
                        update inv;
                        returnMessage = 'success';
                    }
                }
                if(publish != null){
                    system.debug('here3');
                    inv.Publish_to_Broker__c  = publish;
                    update inv;
                    returnMessage = 'success';
                }
                return returnMessage;
            }
            
        }
        catch(exception e){
            return e.getmessage();
        }
    }
    
    @AuraEnabled
    public static string markInventoriesUnreleased(list<inventoryIds> Ids){
        system.debug('Ids '+Ids);
        set<Id> invIds = new set<Id>();
        for(inventoryIds inv : ids){
            invIds.add(inv.Id);
        }
        try{
            list<Inventory__c> updateInventories = new list<Inventory__c>();
            For(Inventory__c  inv : [SELECT Id,Inventory_Status__c FROM Inventory__c WHERE Id IN: invIds]){
                inv.Inventory_Status__c = 'Unreleased';
                inv.OwnerId = userinfo.getuserId();
                updateInventories.add(inv);
            }
            if(!updateInventories.isEmpty()){
                update updateInventories;
            }
            return 'success';
        }
        catch(exception e){
            system.debug('error '+e.getmessage());
            return 'error';
        }
    }
    
    @AuraEnabled
    public static string updateMultipleOwnerVisibility(list<inventoryIds> Ids, list<string> userIds, Map<String, DateTime> dates){
        system.debug('Ids > '+Ids+' userIds > '+userIds);
        list<Inventory__c> invList = new list<Inventory__c>();
        list<Inventory_Allocation__c > lstInventoryAllocation = new list<Inventory_Allocation__c >();
        list<Inventory__Share> iSharelist = new list<Inventory__Share>();
        set<Id> invIds = new set<Id>();
        for(inventoryIds inv : ids){
            invIds.add(inv.Id);
        }
        For(Inventory__c  inv : [SELECT Id,Publish_to_Broker__c,Broker_Name__c,Sales_Executive__c,User__c FROM Inventory__c  WHERE Id IN: invIds]){
            for(string s : userIds){
                Inventory_Allocation__c invAllocate = new Inventory_Allocation__c();
                invAllocate.Inventory__c = inv.Id;
                invAllocate.OwnerId = s;
                invAllocate.User__c = s;
                invAllocate.Sharing_Type__c = 'Apex Sharing';
                lstInventoryAllocation.add(invAllocate);
                /*Inventory__Share iShare = new Inventory__Share();
                iShare.ParentId = inv.Id;
                iShare.UserOrGroupId = s;
                iShare.AccessLevel = 'Edit';
                iShare.RowCause = Schema.Inventory__Share.RowCause.manual;
                iSharelist.add(iShare);*/
            }
            
            if(userIds != null && !userIds.isEmpty()){
                if(dates != null){
                    inv.Allocate_start_date_time__c = dates.get('startDatetime');
                    inv.Allocate_end_date_time__c = dates.get('endDatetime');
                }
                inv.Inventory_Status__c = 'Assigned';
                invList.add(inv);
            }
            
        }
        if(!invList.isEmpty()){
            update invList;
        }
        if(!lstInventoryAllocation.isEmpty())
        {
            insert lstInventoryAllocation;
            /*if(!iSharelist.isEmpty())
            {
                insert iSharelist;
            }*/
            return 'success';
        }
        else{
            return 'error';
        }
    }
    
    @AuraEnabled
    public static list<PicklistFieldDetails> getUserOntheBasisOfRolesCountries(string role, list<string> country){
        List<PicklistFieldDetails> listOfPicklistFieldValues = new List<PicklistFieldDetails>();
        string roleName = role?.substring(0,(role.length()-1));
        list<string> countries = new list<string>();
        countries.addAll(country);
        string userRoleHeadOfSales = 'Head of Sales%';
        PicklistFieldDetails project = new PicklistFieldDetails('userRole');
        string userQuery = '';
        
        if(role != null && !role.contains('None') && countries.isEmpty()){
            userQuery += 'SELECT Id, Name,userRoleId FROM User WHERE UserRole.Name like \'' + roleName+'%' + '\'' ;
        }
        if(!countries.isEmpty() && (role == null || role.contains('None'))){
            userQuery += 'SELECT Id, Name,userRoleId FROM User WHERE Country__c in :country AND UserRole.Name like \'' + userRoleHeadOfSales+ '\'' ;
        }
        if(role != null && !role.contains('None') && !countries.isEmpty()){
            userQuery += 'SELECT Id, Name,userRoleId FROM User WHERE UserRole.Name like \'' + roleName+'%' + '\''+' AND Country__c in :country';
        }
        system.debug('userQuery > '+userQuery);
        set<Id> userRoleIds = new set<Id>();
        list<User> lstUsers = new list<User>();
        if(userQuery != '')
            lstUsers = database.query(userQuery);
        If(!lstUsers.isEmpty()){
            for(User us : lstUsers){
                userRoleIds.add(us.userRoleId);
                project.picklistValueSet.add(new PickListValueSet(us.Name, us.Id));
            }
        }
        
        if(!userRoleIds.isEmpty()){
            set<Id> getSubRoles = getAllSubRoleIds(userRoleIds);
            list<User> listOperatingUnits = [SELECT Id,Name FROM user WHERE userRoleId IN :getSubRoles AND Country__c IN :country];
            for(User op : listOperatingUnits){
                project.picklistValueSet.add(new PickListValueSet(op.Name, op.Id));
            }
        }
        listOfPicklistFieldValues.add(project);
        if(!listOfPicklistFieldValues.isEmpty()){
            return listOfPicklistFieldValues;
        }
        else{
            return null;
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static list<PicklistFieldDetails> getBrokerValues(){
        List<PicklistFieldDetails> listOfPicklistFieldValues = new List<PicklistFieldDetails>();
        
        list<agency__c> listOperatingUnits = [select id, name from agency__c where Status__c = 'Active'];
        PicklistFieldDetails opratingUnits = new PicklistFieldDetails('broker');
        for(agency__c op : listOperatingUnits){
            opratingUnits.picklistValueSet.add(new PickListValueSet(op.Name, op.Id));
        }
        listOfPicklistFieldValues.add(opratingUnits);
        return listOfPicklistFieldValues;
    }
    
    @AuraEnabled(cacheable=true)
    public static list<PicklistFieldDetails> getUserValuesOfUserPropertyConsultants(){
        List<PicklistFieldDetails> listOfPicklistFieldValues = new List<PicklistFieldDetails>();
        
        list<User> listOperatingUnits = [SELECT id, name FROM User WHERE Profile.Name LIKE 'Property Consultant%' AND IsActive = TRUE];
        PicklistFieldDetails opratingUnits = new PicklistFieldDetails('propertyConsultants');
        for(User op :listOperatingUnits){
            opratingUnits.picklistValueSet.add(new PickListValueSet(op.Name, op.Id));
        }
        listOfPicklistFieldValues.add(opratingUnits);
        return listOfPicklistFieldValues;
    }
    
    @AuraEnabled(cacheable=true)
    public static list<PicklistFieldDetails> getUserValues(string userRole){
        List<PicklistFieldDetails> listOfPicklistFieldValues = new List<PicklistFieldDetails>();
        
        list<User> listOperatingUnits = [SELECT Id, Name, Profile.Name  FROM User WHERE Profile.Name LIKE 'Property Consultant' AND IsActive = TRUE];
        PicklistFieldDetails opratingUnits = new PicklistFieldDetails('HeadofSales');
        for(User op : listOperatingUnits){
            opratingUnits.picklistValueSet.add(new PickListValueSet(op.Name, op.Id));
        }
        listOfPicklistFieldValues.add(opratingUnits);
        return listOfPicklistFieldValues;
    }
    
    public class inventoryIds{
        @auraEnabled public string Id {get;set;}
    }
    
    @AuraEnabled
    public static string updatePublishAllInventories(list<inventoryIds> Ids, Map<String, DateTime> dates){
        list<Inventory__c> invList = new list<Inventory__c>();
        set<Id> invIds = new set<Id>();
        for(inventoryIds inv : ids){
            invIds.add(inv.Id);
        }
        For(Inventory__c  inv : [SELECT Id,Publish_to_Broker__c FROM Inventory__c  WHERE Id IN: invIds]){
            inv.Publish_to_Broker__c = true;
            if(dates != null){
                inv.Allocate_start_date_time__c = dates.get('startDatetime');
                inv.Allocate_end_date_time__c = dates.get('endDatetime');
            }
            invList.add(inv);
        }
        if(!invList.isEmpty()){
            update invList;
            return 'success';
        }
        else{
            return 'error';
        }
    }
    
    @auraEnabled
    public static string updatePublishToWebsiteOnInventories(list<inventoryIds> Ids, Map<String, DateTime> dates){
        list<Inventory__c> invList = new list<Inventory__c>();
        set<Id> invIds = new set<Id>();
        for(inventoryIds inv : ids){
            invIds.add(inv.Id);
        }
        For(Inventory__c  inv : [SELECT Id,Publish_to_Website__c FROM Inventory__c  WHERE Id IN: invIds]){
            inv.Publish_to_Website__c = true;
            if(dates != null){
                inv.Allocate_start_date_time__c = dates.get('startDatetime');
                inv.Allocate_end_date_time__c = dates.get('endDatetime');
            }
            invList.add(inv);
        }
        if(!invList.isEmpty()){
            update invList;
            return 'success';
        }
        else{
            return 'error';
        }
    }
    
    @AuraEnabled
    public static string updatePublishSpecificInventories(list<inventoryIds> Ids, Id broker, Map<String, DateTime> dates){
        system.debug('Ids' +Ids+' broker'+broker);
        list<Inventory__c> invList = new list<Inventory__c>();
        list<Inventory__share> invListToShare = new list<Inventory__share>();
        list<Inventory_Allocation__c > lstInventoryAllocation = new list<Inventory_Allocation__c >();
        set<Id> invIds = new set<Id>();
        for(inventoryIds inv : ids){
            invIds.add(inv.Id);
        }
        List<Agency__c> agencyRecord = [SELECT Id,Name,User__c,User__r.Id FROM Agency__c WHERE Id = :broker];
        
        list<Inventory_Allocation__c> alreadyExistingOwnerAllocations = [SELECT Id FROM Inventory_Allocation__c WHERE Sharing_Type__c = 'Owner Sharing' AND Inventory__c IN :invIds ];
        if(!alreadyExistingOwnerAllocations.isEmpty()){
            delete alreadyExistingOwnerAllocations;
        }
        
        For(Inventory__c  inv : [SELECT Id,Publish_to_Broker__c,Broker_Name__c,Last_Allocated_Date__c,Sales_Executive__c,User__c,Generic_Inventory__c FROM Inventory__c  WHERE Id IN: invIds]){
            //inv.Publish_to_Broker__c = true;
            if(!agencyRecord.isEmpty()){
                inv.User__c = agencyRecord[0].User__c;
                inv.Broker_Name__c = agencyRecord[0].Id;
                if(agencyRecord[0].User__c != null)
                    inv.ownerId = agencyRecord[0].User__r.Id;
                else
                    return 'error';
                inv.Last_Allocated_Date__c  = date.today();
                inv.Generic_Inventory__c   = false;
                Inventory_Allocation__c invAllocate = new Inventory_Allocation__c();
                invAllocate.Agency__c = agencyRecord[0].Id;
                invAllocate.Inventory__c = inv.Id;
                invAllocate.OwnerId = agencyRecord[0].User__r.Id;
                invAllocate.Sharing_Type__c = 'Owner Sharing';
                invAllocate.User__c = agencyRecord[0].User__r.Id;
                if(dates != null){
                    inv.Allocate_start_date_time__c = dates.get('startDatetime');
                    inv.Allocate_end_date_time__c = dates.get('endDatetime');
                }
                lstInventoryAllocation.add(invAllocate);
            }
            invList.add(inv);
        }
        if(!invList.isEmpty()){
            try{
                update invList;
                if(!lstInventoryAllocation.isEmpty())
                {
                    insert lstInventoryAllocation;
                }
                return 'success';
            }
            catch(exception e){
                return e.getMessage();
            }
            
        }
        else{
            return 'error';
        }
    }
    
    @AuraEnabled
    public static string updatePublishSpecificInventoriesWithSales(list<inventoryIds> Ids,Id broker,Id user, Map<String, DateTime> dates){
        system.debug('Ids' +Ids+' broker'+broker);
        list<Inventory__c> invList = new list<Inventory__c>();
        list<Inventory__share> invListToShare = new list<Inventory__share>();
        list<Inventory_Allocation__c > lstInventoryAllocation = new list<Inventory_Allocation__c >();
        set<Id> invIds = new set<Id>();
        for(inventoryIds inv : ids){
            invIds.add(inv.Id);
        }
        List<Agency__c> agencyRecord = [SELECT Id,Name,User__c ,User__r.Id FROM Agency__c WHERE Id = :broker];
        list<Inventory_Allocation__c> alreadyExistingOwnerAllocations = [SELECT Id FROM Inventory_Allocation__c WHERE Sharing_Type__c = 'Owner Sharing' AND Inventory__c IN :invIds ];
        if(!alreadyExistingOwnerAllocations.isEmpty()){
            delete alreadyExistingOwnerAllocations;
        }
        
        For(Inventory__c  inv : [SELECT Id,Publish_to_Broker__c,Broker_Name__c,Last_Allocated_Date__c,Sales_Executive__c,User__c,ownerId,Generic_Inventory__c FROM Inventory__c  WHERE Id IN: invIds]){
            //inv.Publish_to_Broker__c = true;
            if(!agencyRecord.isEmpty()){
                inv.User__c = user;
                inv.Broker_Name__c = agencyRecord[0].Id;
                inv.Inventory_Status__c = 'Assigned';
                // inv.ownerId = user;
                inv.Generic_Inventory__c = false;
                if(dates != null){
                    inv.Allocate_start_date_time__c = dates.get('startDatetime');
                    inv.Allocate_end_date_time__c = dates.get('endDatetime');
                }
                inv.Last_Allocated_Date__c  = date.today();
                Inventory_Allocation__c invAllocate = new Inventory_Allocation__c();
                invAllocate.Agency__c = agencyRecord[0].Id;
                invAllocate.Inventory__c = inv.Id;
                invAllocate.OwnerId = user;
                invAllocate.Sharing_Type__c = 'Owner Sharing';
                invAllocate.User__c = user;
                lstInventoryAllocation.add(invAllocate);
                //invListToShare.add(new Inventory__share(ParentId = inv.Id, UserOrGroupId = user, AccessLevel = 'Edit', RowCause = Schema.Inventory__Share.RowCause.Manual));
                
            }
            invList.add(inv);
        }
        if(!invList.isEmpty()){
            update invList;
            if(!lstInventoryAllocation.isEmpty()) {
                insert lstInventoryAllocation;
            }
            /*try {
                List<Database.SaveResult> sr = Database.insert(invListToShare, false);
            } catch (Exception expobj) {
                System.debug('Error Message :' + expobj.getMessage() + ' : Line Number : ' + expobj.getLineNumber());
            }*/
            return 'success';
        } else {
            return 'error';
        }
    }
    
    @AuraEnabled
    public static string deleteAllValuesFromInventories(list<inventoryIds> Ids,string restrictionReason , String ristrictionCategory ,Map<String, DateTime> dates , String restrictedByUser){
        list<Inventory__c> invList = new list<Inventory__c>();
        set<Id> invIds = new set<Id>();
        for(inventoryIds inv : ids){
            invIds.add(inv.Id);
        }
        For(Inventory__c  inv : [SELECT Id,Publish_to_Broker__c,Broker_Name__c,Sales_Executive__c,User__c,Generic_Inventory__c,Inventory_Status__c,Restriction_Reason__c,Publish_to_Website__c,OwnerId FROM Inventory__c  WHERE Id IN: invIds]){
            inv.Publish_to_Broker__c = false;
            inv.Broker_Name__c = null;
            inv.User__c = null;
            inv.Generic_Inventory__c = false;
            inv.Inventory_Status__c = 'Restricted';
            inv.Restriction_Reason__c  = restrictionReason;
            //mo
            inv.Restriction_Category__c  =  ristrictionCategory;
            if(dates != null){
                inv.Restriction_Start_Date__c = dates.get('startDatetime');
                inv.Restriction_End_Date__c = dates.get('endDatetime');
            }
            if(restrictedByUser != null)
                inv.Restricted_By_User__c = restrictedByUser;
            //mo
            inv.Publish_to_Website__c = false;
            inv.OwnerId = userInfo.getUserId();//ask
            invList.add(inv);
        }
        system.debug('invList > '+invList);
        if(!invList.isEmpty()){
            update invList;
            return 'success';
        }
        else{
            return 'error';
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static list<PicklistFieldDetails> getOperatingUnits(){
        List<PicklistFieldDetails> listOfPicklistFieldValues = new List<PicklistFieldDetails>();
        
        list<Operating_Units__c> listOperatingUnits = [SELECT Id, Name FROM Operating_Units__c];
        PicklistFieldDetails opratingUnits = new PicklistFieldDetails('OpratinngUnits');
        //opratingUnits.picklistValueSet.add(new pickListValueSet('None', ''));
        for(Operating_Units__c op : listOperatingUnits){
            opratingUnits.picklistValueSet.add(new PickListValueSet(op.Name, op.Id));
        }
        listOfPicklistFieldValues.add(opratingUnits);
        return listOfPicklistFieldValues;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<PicklistFieldDetails> getValueSets(string operatingUnit,string country){
        List<PicklistFieldDetails> listOfPicklistFieldValues = new List<PicklistFieldDetails>();
        PicklistFieldDetails project = new PicklistFieldDetails('Project');
        project.picklistValueSet.add(new pickListValueSet('None', ''));
        Set<String> inventoryStatus = new Set<String> {'Available', 'Restricted', 'Cancelled Bin', 'Unreleased'};
        List<Building__c> buildingList = [SELECT Id, Project__c, (SELECT Id FROM Inventories__r WHERE (Inventory_Status__c IN:inventoryStatus AND Is_Under_Approval__c = FALSE) OR (Generic_Inventory__c = TRUE AND Inventory_Status__c IN:inventoryStatus AND Is_Under_Approval__c = FALSE)) FROM Building__c WHERE Project__r.Active_Property__c = TRUE];
        Set<String> projectIdSet = new Set<String> ();
        if(!buildingList.isEmpty()) {
            for (Building__c building :buildingList) {
                if(building.Inventories__r.size() > 0) {
                    projectIdSet.add(building.Project__c);
                }
            }
        }
        string projectQuery = 'SELECT Id, Name, Operating_Unit__c,Country__c FROM Project__c WHERE Id IN :projectIdSet';
        
        if(operatingUnit != null && country == null){
            projectQuery += ' AND Operating_Unit__c =\'' + operatingUnit + '\'' ;
        }
        if(country != null && operatingUnit == null){
            projectQuery += ' AND Country__c = \'' + country + '\'';
        }
        if(operatingUnit != null && country != null){
            projectQuery += ' AND Operating_Unit__c =\'' + operatingUnit + '\''+' AND Country__c = \'' + country + '\'';
        }
        
        system.debug('projectQuery > '+projectQuery);
        list<Project__c> lstProjects = database.query(projectQuery);
        for(Project__c proj : lstProjects) {
            project.picklistValueSet.add(new PickListValueSet(proj.Name, proj.Id));
        }
        listOfPicklistFieldValues.add(project);
        
        PicklistFieldDetails user = new PicklistFieldDetails('User');
        Set<Id> setHeadOfSalesUserRoleIds = new Set<Id>();
        User currentUser = [SELECT Id,userrole.Id,userrole.name,profile.name FROM User WHERE Id = :userInfo.getUserId()];
        if(currentUser.profile.name  == 'Sales Admin' || currentUser.profile.name  == '	System Administrator'){
            for(UserRole role :[Select Id from userRole Where name like 'Property Consultant%']){
                setHeadOfSalesUserRoleIds.add(role.Id);
            }
            for(User u : [Select Id, name from User Where userRoleId in : setHeadOfSalesUserRoleIds]){
                user.picklistValueSet.add(new pickListValueSet(u.name, u.id));
            }
            listOfPicklistFieldValues.add(user);
        }
        else if(currentUser.userrole.name != null && currentUser.userrole.name.contains('Head of Sales'))
        {
            for(UserRole role :[Select Id from userRole Where name like 'Head of Sales%']){
                setHeadOfSalesUserRoleIds.add(role.Id);
            }
            
            Map<Id, UserRole> mapUserRoleToId = new Map<Id, UserRole>([Select Id, name, parentRoleId from userRole]);
            Set<Id> userRoleIds = new Set<Id>();
            for(UserRole urole : mapUserRoleToId.values()){
                if(AllocateInventoryController.isUnderHeadOfSalesGeneration(urole.Id, mapUserRoleToId, setHeadOfSalesUserRoleIds)){
                    userRoleIds.add(urole.Id);
                }
            }
            for(User u : [Select Id, name from User Where userRoleId in : userRoleIds]){
                user.picklistValueSet.add(new pickListValueSet(u.name, u.id));
            }
            listOfPicklistFieldValues.add(user);
        }
        
        system.debug('listOfPicklistFieldValues > '+listOfPicklistFieldValues);
        if(!listOfPicklistFieldValues.isEmpty())
            return listOfPicklistFieldValues;
        else
            return null;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<PickListValueSet> findBuildingList(String projectId){
        List<PickListValueSet> buildingPicklistValues = new List<PickListValueSet>();
        String queryString = 'SELECT Id, Name,Building_Code__c , Project__c FROM Building__c';
        if(!projectId.equalsIgnoreCase('None')){
            queryString += ' WHERE Project__c  = \'' + projectId + '\'';
        }
        System.debug('queryString ::::: '+ queryString);
        List<Building__c> buildingList = Database.query(queryString);
        System.debug('buildingList ::::: '+ buildingList);
        for(Building__c build : buildingList) {
            buildingPicklistValues.add(new PickListValueSet(build.Name+' - '+build.Building_Code__c, build.Id));
        }
        
        return buildingPicklistValues;
    }
    
    @AuraEnabled
    public static List<Inventory__c> findInventory(Filter filterRec){
        List<Inventory__c> inventoryList = new List<Inventory__c>();
        String queryCondition = '';
        String statusCondition = '';
        String queryString;
        user userDetails = [SELECT Id,profile.Name,UserRoleId,UserRole.Name FROM User WHERE Id = :userInfo.getUserId()];
        Id userHosId = userDetails.Id;
        if(userDetails != null && userDetails.UserRoleId != null && userDetails.UserRole.Name.Contains('Head of Sales')){
            queryString = 'SELECT Id, Name,Unit_Code__c,Allocate_end_date_time__c,Allocate_start_date_time__c, Unit_Name__c,Last_Allocated_Date__c ,Unit_Type__c, Restriction_Reason__c ,Publish_to_Website__c ,Floor__c,Generic_Inventory__c, OwnerId,Owner.Name,Broker_Name__c,Broker_Name__r.Name,Publish_to_Broker__c,Floor__r.Name, Area_sqft__c, Area_sqmt1__c, No_of_Bedrooms__c, Inventory_Status__c,'
                + ' Unit_View__c, User__c, User__r.Name, Building__c, Project__c, Building__r.Name, Project__r.Name'
                +' FROM Inventory__c WHERE Inventory_Status__c = \'Available\' AND OwnerId = :userHosId AND  ';
        }
        else{
            queryString = 'SELECT Id, Name,Unit_Code__c,Unit_Name__c,Allocate_end_date_time__c,Allocate_start_date_time__c,Last_Allocated_Date__c,Unit_Type__c,Restriction_Reason__c ,Publish_to_Website__c , Floor__c,Generic_Inventory__c, OwnerId,Owner.Name,Broker_Name__c,Broker_Name__r.Name,Publish_to_Broker__c,Floor__r.Name, Area_sqft__c, Area_sqmt1__c, No_of_Bedrooms__c, Inventory_Status__c,'
                + ' Unit_View__c, User__c, User__r.Name, Building__c, Project__c, Building__r.Name, Project__r.Name'
                +' FROM Inventory__c WHERE Is_Under_Approval__c = FALSE '; /*WHERE (Inventory_Status__c = \'Available\' OR Inventory_Status__c = \'Restricted\')*/
            if(filterRec != NULL && String.isNotBlank(filterRec.invStatus)){
                statusCondition += ' AND Inventory_Status__c = \''+filterRec.invStatus+'\'';
            }
            if(filterRec != NULL && String.isNotBlank(filterRec.RestrictionCategory) && String.isNotBlank(filterRec.invStatus) && filterRec.invStatus == 'Restricted'){
                statusCondition += ' AND Restriction_Category__c = \''+filterRec.RestrictionCategory +'\'';
            }
            /* Filter added by Rahul */
            if(filterRec != NULL && (filterRec.isGenericInv != null && filterRec.isGenericInv != false)){
                statusCondition += ' AND Generic_Inventory__c = TRUE ';
                // Id queueId = [SELECT id,name,Type from Group where type = 'Queue' AND name = 'Generic Inventory Queue'].Id;
                // if(queueId != null){
                    // statusCondition += ' AND OwnerId = \''+queueId+'\'';
                // }
            } else {
                statusCondition += ' AND Generic_Inventory__c = FALSE ';
            }
            if(String.isNotBlank(statusCondition)){
                queryString += statusCondition;
            }
            
        }
        
        if(filterRec != NULL){
            if(String.isNotBlank(filterRec.project)){
                queryCondition += ' Project__c = \'' + filterRec.project + '\'';
            }
            if(String.isNotBlank(filterRec.building)){
                if(String.isNotBlank(queryCondition)){
                    queryCondition += ' AND';
                }
                queryCondition += ' Building__c = \'' + filterRec.building + '\'';
            }
        }
        if(String.isNotBlank(queryCondition)){
            queryString += ' AND' + queryCondition;
        }
        queryString += ' WITH SECURITY_ENFORCED ORDER BY Unit_Name__c';
        System.debug('queryString ::::: '+ queryString);
        inventoryList = Database.query(queryString);
        return inventoryList;
    }
    
    @AuraEnabled
    public static String updateSelectedInventoriesToGeneric(list<inventoryIds> Ids){
        List<Inventory__c> inventoryToBeUpdated = new List<Inventory__c>();
        list<Inventory_Allocation__c > lstInventoryAllocation = new list<Inventory_Allocation__c >();
        Set<Id> inventoryIdSet = new Set<Id>();
        for (inventoryIds wrapperRecord : Ids) {
            inventoryIdSet.add(wrapperRecord.id);
        }
        Id queueId = [SELECT Id FROM Group WHERE type = 'queue' and DeveloperName= 'Generic_Inventory_Queue'].Id;
        List<Inventory__c> inventoryList = [SELECT Id, Name, Building__c, Project__c,Generic_Inventory__c,Publish_to_Broker__c,Publish_to_Website__c,Inventory_Status__c,OwnerId,Restriction_Reason__c,user__c,Broker_Name__c,Last_Allocated_Date__c FROM Inventory__c WHERE Id IN :inventoryIdSet];
        for(Inventory__c inventoryRec : inventoryList){
            inventoryRec.Generic_Inventory__c = true;
            inventoryRec.Publish_to_Broker__c = false;
            inventoryRec.Publish_to_Website__c = false;
            inventoryRec.Inventory_Status__c = 'Available';
            inventoryRec.OwnerId = queueId;
            inventoryRec.Restriction_Reason__c = '';
            inventoryRec.user__c = null;
            inventoryRec.Broker_Name__c = null;
            inventoryRec.Last_Allocated_Date__c = date.today();
            //mo
            inventoryRec.Allocate_start_date_time__c = null;
            inventoryRec.Allocate_end_date_time__c = null;
            //mo
            inventoryToBeUpdated.add(inventoryRec);
        }
        if(inventoryToBeUpdated.size() > 0){
            try{
                update inventoryToBeUpdated;
                return 'success';
            }
            catch(exception e){
                return e.getmessage();
            }
        }
        else{
            return 'error';
        }
    }
    
    @AuraEnabled
    public static String updateSelectedInventoriesToAvailable(list<inventoryIds> Ids){
        try{
            List<Inventory__c> inventoryToBeUpdated = new List<Inventory__c>();
            Set<Id> inventoryIdSet = new Set<Id>();
            for (inventoryIds wrapperRecord : Ids) {
                inventoryIdSet.add(wrapperRecord.id);
            }
            List<Inventory__c> inventoryList = [SELECT Id, Name, Inventory_Status__c,Generic_Inventory__c,Publish_to_Broker__c,Publish_to_Website__c FROM Inventory__c WHERE Id IN :inventoryIdSet];
            for(Inventory__c inv: inventoryList){
                inv.Inventory_Status__c = 'Available';
                inv.OwnerId = userInfo.getUserId();
                inv.User__c = null;
                inventoryToBeUpdated.add(inv);
            }
            if(inventoryToBeUpdated.size() > 0){
                update inventoryToBeUpdated;
            }
            return 'success';
        }catch(exception e){
            return e.getmessage();
        }
    }
    
    @AuraEnabled
    public static String updateSelectedInventories(List<InventoryWrapper> inventoryWrapperList, String salesExecutive,string assignment, Map<String, DateTime> dates, Boolean isAutoReleased , String reasonForAssignment){
        
        List<Inventory__c> inventoryToBeUpdated = new List<Inventory__c>();
        list<Inventory_Allocation__c > lstInventoryAllocation = new list<Inventory_Allocation__c >();
        list<Inventory__share> invListToShare = new list<Inventory__share>();
        Set<Id> inventoryIdSet = new Set<Id>();
        for (InventoryWrapper wrapperRecord : inventoryWrapperList) {
            inventoryIdSet.add(wrapperRecord.id);
        }
        Id queueId = [SELECT Id FROM Group WHERE type = 'queue' and DeveloperName= 'Generic_Inventory_Queue'].Id;
        List<Inventory__c> inventoryList = [SELECT Id, Name, Building__c,Last_Allocated_Date__c, Project__c, User__c,Generic_Inventory__c,Inventory_Status__c,OwnerId FROM Inventory__c WHERE Id IN :inventoryIdSet];
        if(assignment == 'GenericAssignment'){
            for(Inventory__c inventoryRec : inventoryList){
                inventoryRec.Generic_Inventory__c = true;
                inventoryRec.Inventory_Status__c = 'Available';
                inventoryRec.OwnerId = queueId;
                inventoryRec.Last_Allocated_Date__c = date.today();
                inventoryToBeUpdated.add(inventoryRec);
            }
        }
        else if(assignment == 'SalesTeamAssignment'){
            list<Inventory_Allocation__c> alreadyExistingOwnerAllocations = [SELECT Id FROM Inventory_Allocation__c WHERE Sharing_Type__c = 'Owner Sharing' AND Inventory__c IN :inventoryIdSet ];
            if(!alreadyExistingOwnerAllocations.isEmpty()){
                delete alreadyExistingOwnerAllocations;
            }
            for(Inventory__c inventoryRec : inventoryList){
                system.debug('in '+inventoryRec.User__c );
                system.debug('inn '+String.isNotBlank(salesExecutive));
                if(inventoryRec.User__c != salesExecutive && String.isNotBlank(salesExecutive)){
                    system.debug('here');
                    inventoryRec.User__c = salesExecutive;
                    inventoryRec.Generic_Inventory__c = false;
                    // inventoryRec.OwnerId = salesExecutive;//confirm
                    //invListToShare.add(new Inventory__share(ParentId = inventoryRec.Id, UserOrGroupId = salesExecutive, AccessLevel = 'Edit', RowCause = Schema.Inventory__Share.RowCause.Manual));
                    Inventory_Allocation__c invAllocate = new Inventory_Allocation__c();
                    invAllocate.Inventory__c = inventoryRec.Id;
                    invAllocate.OwnerId = userInfo.getUserId();
                    invAllocate.User__c = salesExecutive;
                    invAllocate.Sharing_Type__c = 'Owner Sharing';
                    // inventoryRec.Inventory_Status__c = 'Unreleased';
                    inventoryRec.Inventory_Status__c = 'Assigned';
                    inventoryRec.Last_Allocated_Date__c = date.today();
                    if(dates != null){
                        inventoryRec.Allocate_start_date_time__c = dates.get('startDatetime');
                        inventoryRec.Allocate_end_date_time__c = dates.get('endDatetime');
                    }
                    if(reasonForAssignment != null)
                        inventoryRec.Reason_of_Assignment__c = reasonForAssignment;
                    
                    inventoryRec.Auto_Release__c = isAutoReleased;
                    
                    lstInventoryAllocation.add(invAllocate);
                    inventoryToBeUpdated.add(inventoryRec);
                }
            }
        }
        if(!inventoryToBeUpdated.isEmpty()){
            try{
                Database.saveresult[] sr = Database.update(inventoryToBeUpdated, false);
                //System.debug('invListToShare: '+JSON.serialize(invListToShare));
                //Database.saveresult[] sr1 = Database.insert(invListToShare, false);
                if(!lstInventoryAllocation.isEmpty())
                {
                    insert lstInventoryAllocation;
                }
                return 'success';
            }catch(Exception e){
                System.debug('Exception occurred ::::: '+e.getMessage());
                return 'error';
            }
        }
        else{
            return 'error';
        }
    }
    
    public static Boolean isUnderHeadOfSalesGeneration(Id childId, Map<Id, userRole> mapUserRole, Set<Id> setHeadOfSalesIds){
        userRole temp = mapUserRole.get(childId);
        if(temp.parentRoleId != null && setHeadOfSalesIds.contains(temp.parentRoleId)){
            return true;
        }else if(temp.parentRoleId != null && !setHeadOfSalesIds.contains(temp.parentRoleId)){
            return isUnderHeadOfSalesGeneration(temp.parentRoleId , mapUserRole, setHeadOfSalesIds);
        }
        return false;
    }
    
    // Wrapper class to represent select options
    public class UserOption {
        @AuraEnabled
        public String label { get; set; }
        
        @AuraEnabled
        public String value { get; set; }
        
        // Constructor
        public UserOption(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static List<UserOption> getUsersByProfiles() {
        try {
            // Fetch profile names from the custom label
            String profileNames = Label.Profile_Inv_allocations;
            
            // Split the profile names into a list and trim whitespace
            List<String> profiles = new List<String>();
            for(String profileName : profileNames.split(',')) {
                profiles.add(profileName.trim());
            }
            
            // Query users who belong to any of these profiles and are active
            List<User> users = [SELECT Id, Name FROM User WHERE Profile.Name IN :profiles AND IsActive = true ORDER BY Name];
            
            // Convert the user list to List<UserOption>
            List<UserOption> options = new List<UserOption>();
            for(User user : users) {
                options.add(new UserOption(user.Name, user.Id));
            }
            return options;
        } catch (Exception ex) {
            // Log the error for debugging purposes
            System.debug('Error fetching users: ' + ex.getMessage());
            throw new AuraHandledException('Error fetching users: ' + ex.getMessage());
        }
    }
    
    /*   @AuraEnabled
    public static List<Inventory__c> searchInventory(String searchText, String projectId, String buildingId, String inventoryStatus) {
        String query = '%' + searchText + '%';
        return [
            SELECT Id, Name, Unit_Name__c, Project__r.Name, Building__r.Name, Last_Allocated_Date__c, Building__c, Area_sqft__c, No_of_Bedrooms__c
            FROM Inventory__c
            WHERE (Name LIKE :query OR Project__r.Name LIKE :query)
            AND Project__c =: ProjectId
            AND Building__c = :buildingId
            AND Inventory_Status__c = :inventoryStatus
            LIMIT 100
        ];
    }
    
    
    
    @AuraEnabled
    public static List<Inventory__c> searchInventoryWithFilters(String searchText, String projectId, String buildingId, String inventoryStatus) {
        String query = '%' + searchText + '%';
        
        return [
        SELECT Id, Name, Unit_Name__c, Project__r.Name, Building__r.Name, Last_Allocated_Date__c, Building__c, Area_sqft__c, No_of_Bedrooms__c, Inventory_Status__c
        FROM Inventory__c
        WHERE (Name LIKE :query OR Project__r.Name LIKE :query)
        AND (Project__c = :projectId OR :projectId = null)
        AND (Building__c = :buildingId OR :buildingId = null)
        AND (Inventory_Status__c = :inventoryStatus OR :inventoryStatus = null)
        LIMIT 100
    ];
    }*/
    
    @AuraEnabled
    public static String updateSelectedInventoriesExtensionDateAndReason(list<inventoryIds> Ids , Datetime endDateTime , String reasonForExtension){
        try{
            List<Inventory__c> inventoryToBeUpdated = new List<Inventory__c>();
            Set<Id> inventoryIdSet = new Set<Id>();
            for (inventoryIds wrapperRecord : Ids) {
                inventoryIdSet.add(wrapperRecord.id);
            }
            List<Inventory__c> inventoryList = [SELECT Id FROM Inventory__c WHERE Id IN :inventoryIdSet];
            for(Inventory__c inv: inventoryList){
                inv.Allocate_end_date_time__c = endDateTime;
                inv.Reason_For_Alocated__c = reasonForExtension;
                inventoryToBeUpdated.add(inv);
            }
            if(inventoryToBeUpdated.size() > 0){
                update inventoryToBeUpdated;
            }
            return 'success';
        }catch(exception e){
            return e.getmessage();
        }
    }
    
    //mo change
    @AuraEnabled(cacheable=true)
    public static List<Configurable_dates_for_Inventory_Mngmt__mdt> getMetadataRecords() {
        return [SELECT DeveloperName, MasterLabel, hours__c FROM Configurable_dates_for_Inventory_Mngmt__mdt];
    }
    
    @AuraEnabled(cacheable=true)
    public static List<UserOption> getUsersByProfilesNamesForRestriction() {
        try {
            // Fetch profile names from the custom label
            String profileNames = Label.Profile_for_Restricted_By_User;
            
            // Split the profile names into a list and trim whitespace
            List<String> profiles = new List<String>();
            for(String profileName : profileNames.split(',')) {
                profiles.add(profileName.trim());
            }
            
            // Query users who belong to any of these profiles and are active
            List<User> users = [
                SELECT Id, Name
                FROM User
                WHERE Profile.Name IN :profiles
                AND IsActive = true
                ORDER BY Name
            ];
            
            // Convert the user list to List<UserOption>
            List<UserOption> options = new List<UserOption>();
            for(User user : users) {
                options.add(new UserOption(user.Name, user.Id));
            }
            return options;
        } catch (Exception ex) {
            // Log the error for debugging purposes
            System.debug('Error fetching users: ' + ex.getMessage());
            throw new AuraHandledException('Error fetching users: ' + ex.getMessage());
        }
    }
    //mo change end
    
    public class InventoryWrapper {
        @AuraEnabled public Id Id {get;set;}
        @AuraEnabled public Id SalesExecutive {get;set;}
    }
    
    public class Filter {
        @AuraEnabled public String project{ get;set; }
        @AuraEnabled public String building{ get;set; }
        @AuraEnabled public String invStatus{get;set; }
        @AuraEnabled public Boolean isGenericInv{get;set; }
        @AuraEnabled public String RestrictionCategory{get;set; }
        
    }
    
    public class PicklistFieldDetails {
        @AuraEnabled public String fieldLabel;
        @AuraEnabled public List<PickListValueSet> picklistValueSet = new List<PickListValueSet>();
        
        public PicklistFieldDetails(String fieldLabel) {
            this.fieldLabel = fieldLabel;
        }
    }
    
    public class OperatingUnits {
        @AuraEnabled public String fieldLabel;
        @AuraEnabled public Id unitId;
    }
    
    public class PickListValueSet {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        public PickListValueSet(String label, String value){
            this.label = label;
            this.value = value;
        }
    }
}