/* 
 * 
 * 
 * 
 *  URI Test : All Users: /services/apexrest/CommissionsAPI/commissionusers?limit=10&offset=2
 *             SelectedUser: /services/apexrest/CommissionsAPI/selectedUser?userId=005Vo00000N8IuAIAV
*/
@RestResource(urlMapping='/CommissionsAPI/*')
global without sharing class CommissionsAPI{
    
    @HttpGet
    global static void handleGetRequests(){
        RestRequest req = RestContext.request;
        RestResponse returnRes = RestContext.response;
        String path = req.requestURI;
        System.debug('::path::' + path);
        try{
            if(path.endsWith('/commissionusers')){
                returnRes = getUsers(); 
            }else if (path.endswith('/selectedUser')){
                returnRes = getSelectedUser();
            }
        }
        catch(Exception ex){
            returnRes.statusCode = 500;
            returnRes.responseBody = Blob.valueOf(ex.getMessage());
        }
    }

    public static RestResponse getUsers(){
        RestResponse res = RestContext.response;
        RestRequest req = RestContext.request;
        String reqLimit = req.params.get('limit');
        String reqOffSet = req.params.get('offset');

        Integer limitSize  = String.isNotBlank(reqLimit) ? Integer.valueOf(reqLimit) : 50; //Display 50
        Integer offsetSize = String.isNotBlank(reqOffSet) ? Integer.valueOf(reqOffSet) : 0;  //First Page
        List<CommissionUser> userList = new List<CommissionUser>();
        List<User> users = [ SELECT Id, Name, Profile.Name, 
                                Manager.Name, ManagerId,Manager.Profile.Name,  
                                Manager.Manager.Name, Manager.Manager.Id, Manager.Manager.Profile.Name   
                            FROM User 
                            WHERE IsActive = True AND 
                                    Catogory__c = 'Indirect Sales' AND 
                                    Profile.Name in ('Property Consultant', 'Sales Manager') 
                                    Order by Name ASC
                            LIMIT : limitSize
                            OFFSET : offsetSize];
          
        for (User u : users){
            CommissionUser user = new CommissionUser();
            user.userId = u.Id;
            user.userName = u.Name; 
            user.userProfile = u.Profile.Name;
            userList.add(user);
            
            //starts
            if(u.Profile.Name == 'Property Consultant')
            {
                user.manager = new ManagerInfo(u.ManagerId, u.Manager.Name, u.Manager.Profile.Name);
                user.hod = new ManagerInfo(u.Manager.ManagerId, u.Manager.Manager.Name, u.Manager.Manager.Profile.Name);
            }
            else if (u.Profile.Name == 'Sales Manager'){
               user.manager = new ManagerInfo(u.ManagerId, u.Manager.Name, u.Manager.Profile.Name);
               user.hod = new ManagerInfo(u.ManagerId, u.Manager.Name, u.Manager.Profile.Name);
            }
            //ends
        }
        System.debug('::userList::' + userList);

        String baseUrl = String.valueOf(System.URL.getOrgDomainUrl());
        String nextUrl;
        Integer totalCount = [SELECT count() 
                        FROM User 
                                WHERE IsActive = True AND 
                                    Catogory__c = 'Indirect Sales' AND 
                                    Profile.Name in ('Property Consultant', 'Sales Manager')];

        if ((offsetSize + limitSize) < totalCount && offsetSize + limitSize <= 2000) {
            nextUrl = baseUrl+ '/services/apexrest/CommissionsAPI/?limit=' + limitSize + '&offset=' + (offsetSize + limitSize);//Fix the url
        } else {
            nextUrl = null;
        }

       // Build output JSON
       Map<String, Object> resultSet = new Map<String, Object>();
       resultSet.put('totalCount', totalCount);
       resultSet.put('limit', limitSize);
       resultSet.put('offset', offsetSize);
       resultSet.put('nextPage', nextUrl);
       resultSet.put('records', userList);

        res.responseBody = Blob.valueOf(JSON.serialize(resultSet));
        return res;
    }

    public static RestResponse getSelectedUser(){
        RestRequest req = RestContext.request;
        String recordId = req.params.get('userId');
        RestResponse res = RestContext.response;
        CommissionUser selectedUser = new CommissionUser();
        if(String.isNotBlank(recordId)){
            User u = [SELECT Id, Name, Profile.Name, 
                          ManagerId, Manager.Name, Manager.Profile.Name,  
                          Manager.ManagerId, Manager.Manager.Name, Manager.Manager.Profile.Name   
                      FROM User
                      WHERE Id =: recordId];
            
            selectedUser.userId = u.Id;
            selectedUser.userName = u.Name; 
            selectedUser.userProfile = u.Profile.Name;
            
            //SE -> SM -> HOD  - This case PC - > SM -> HOD
            if(u.Profile.Name == 'Property Consultant')
            {
                selectedUser.manager = new ManagerInfo(u.ManagerId, u.Manager.Name, u.Manager.Profile.Name);
                selectedUser.hod = new ManagerInfo(u.Manager.ManagerId, u.Manager.Manager.Name, u.Manager.Manager.Profile.Name);
            }
            else if (u.Profile.Name == 'Sales Manager'){ // SM -> HOD -> HOD - - This case SM -> HOD -> HOD
               selectedUser.manager = new ManagerInfo(u.ManagerId, u.Manager.Name, u.Manager.Profile.Name);
               selectedUser.hod = new ManagerInfo(u.ManagerId, u.Manager.Name, u.Manager.Profile.Name);
            }
            
        }  
        res.responseBody = Blob.valueOf(JSON.serialize(selectedUser));
        return res;
    }

    global class CommissionUser {
        public Id userId;
        public String userName;
        public String userProfile;
        public ManagerInfo manager;
        public ManagerInfo hod;
    }

    global class ManagerInfo {
        public Id managerId;
        public String managerName;
        public String managerProfile;

        public ManagerInfo(Id managerId, String managerName, String managerProfile) {
            this.managerId = managerId;
            this.managerName = managerName;
            this.managerProfile = managerProfile;
        }
    }
}