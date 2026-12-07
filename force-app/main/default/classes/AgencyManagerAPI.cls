@RestResource(urlMapping='/api/AgencyManagers/*')
global with sharing class AgencyManagerAPI {

    @HttpGet
    global static List<UserInfo> getActiveAgencyManagers() {

        List<User> users = [
            SELECT Id, Name, Profile.Name 
            FROM User 
            WHERE IsActive = TRUE AND 
            Profile.Name = 'Agency Relation Manager'
            ORDER BY Name
        ];

        List<UserInfo> result = new List<UserInfo>();

        for(User u : users){
            result.add(new UserInfo(u.Id, u.Name));
        }

        return result;
    }

    global class UserInfo {
        public Id id;
        public String name;

        public UserInfo(Id i, String n){
            this.id = i;
            this.name = n;
        }
    }
}