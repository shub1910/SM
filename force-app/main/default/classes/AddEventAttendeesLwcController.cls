public class AddEventAttendeesLwcController {
        
    @AuraEnabled(cacheable=true)
    public static ShareInventoryDetails getShareInventoryDetails(Id campaignId){
        System.debug('Campaign Id '+ campaignId);
        PicklistFieldDetails countries = new PicklistFieldDetails('countries');
        Set<String> SetCountries = new Set<String>();
        
        Set<String> setRolesPrefixForLike = new Set<String>();
        Set<String> setRolesPrefix = new Set<String>();
        
        PicklistFieldDetails roles = new PicklistFieldDetails('roles');
        roles.picklistValueSet.add(new pickListValueSet('None', ''));
        for(Roles_Prefix__mdt rol : [SELECT Id, MasterLabel , Prefix__c  FROM Roles_Prefix__mdt]){
            roles.picklistValueSet.add(new pickListValueSet(rol.MasterLabel, rol.Prefix__c));
            setRolesPrefixForLike.add(rol.Prefix__c + '%');
            setRolesPrefix.add(rol.Prefix__c);
            System.debug(rol.Prefix__c);
        }
        
        Set<Id> eventMemberIds = new Set<Id>();
        for(Events_Teams__c team : [SELECT User__c, Name, Id, Campaign__c FROM Events_Teams__c where Campaign__c = :campaignId]){
            eventMemberIds.add(team.User__c);
        }
        
        Map<String, List<User>> mapRolesAndUsers = new Map<String, List<User>>();
        for(User u : [Select Id, Name, userRole.Name, Country__c from User
                      where isActive = true AND userRole.Name like : setRolesPrefixForLike
                      AND Id not in :eventMemberIds ]){
                          
                         SetCountries.add(u.Country__c); 
                          
                          for(String rolePrefix : setRolesPrefix){
                              if(u.userRole.Name.contains(rolePrefix)){
                                  if(mapRolesAndUsers.containsKey(rolePrefix)){
                                      mapRolesAndUsers.get(rolePrefix).add(u);
                                  }else{
                                      mapRolesAndUsers.put(rolePrefix, new List<User>{u});
                                  }
                                  break;
                              }
                          }
                      }
        
        for(String count : SetCountries){
            countries.picklistValueSet.add(new pickListValueSet(count, count));
        }
        
        ShareInventoryDetails obj = new ShareInventoryDetails();
        System.debug('check country size '+ countries.picklistValueSet.size());
        obj.countries = countries;
        obj.roles = roles;
        obj.mapRolesAndUsers = mapRolesAndUsers;
        
        return obj;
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
    
    public class ShareInventoryDetails{
        @AuraEnabled
        public PicklistFieldDetails countries;
        @AuraEnabled
        public PicklistFieldDetails roles;
        @AuraEnabled
        public Map<String, List<User>> mapRolesAndUsers;
    }
}