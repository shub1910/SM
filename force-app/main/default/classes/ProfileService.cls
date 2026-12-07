public with sharing class ProfileService {
    @AuraEnabled(cacheable=true)
    public static Boolean getProfileIdsByNames(String profileConstant) {
        List<String> profileNames;
        if(profileConstant == 'commonProfiles'){
            profileNames = Samana_Constants.commonProfiles;
        }else if(profileConstant == 'createLeads'){
            profileNames = Samana_Constants.createLeads;
        }
        if (profileNames == null || profileNames.isEmpty()) {
            return false; // Return an empty list if no names provided
        }
        
        // Query profile IDs based on the provided names
        List<Profile> profiles = [SELECT Id FROM Profile WHERE Name IN :profileNames];
        
        // Convert list of profiles to a list of profile IDs
        List<String> profileIds = new List<String>();
        for (Profile profile : profiles) {
            profileIds.add(profile.Id);
        }
        
        return profileIds.contains(UserInfo.getProfileId());
    }
}