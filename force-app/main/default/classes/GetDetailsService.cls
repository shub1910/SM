global class GetDetailsService {

    public static DetailsResponseWrapper getSBNumberDetails(String sbNumber) {
        try {
            if (String.isBlank(sbNumber)) {
                return new DetailsResponseWrapper(400, 'sbNumber cannot be blank', null);
            }

            List<Customer_Unit__c> units = [SELECT Id, Name,Account__r.Name,Project__c, Project__r.Name, 
                                            Project__r.Operating_Unit__r.MID__c,Sales_Booking__c,
                                            Project__r.Operating_Unit__r.Name,Project__r.Operating_Unit__r.Business_Unit_Id__c
                                            FROM Customer_Unit__c
                                            WHERE Sales_Booking__r.SB_Number__c = :sbNumber];

            if (units.isEmpty()) {
                return new DetailsResponseWrapper(404, 'No Customer Unit found for SB Number: ' + sbNumber, null);
            }

            List<UnitDetail> details = new List<UnitDetail>();
            for (Customer_Unit__c unit : units) {
                UnitDetail detail = new UnitDetail();
                detail.customerUnitName = unit.Name;
                detail.customerName = unit.Account__r.Name;
                detail.projectName = unit.Project__r != null ? unit.Project__r.Name : null;
                detail.midNumber = (unit.Project__r != null && unit.Project__r.Operating_Unit__r != null)
                    ? unit.Project__r.Operating_Unit__r.MID__c
                    : null;
                detail.customerUnitId = unit.Id;
                detail.salesBookingId = unit.Sales_Booking__c;
                detail.operatingUnitId = unit.Project__r.Operating_Unit__r.Business_Unit_Id__c;
                detail.operatingUnitName = unit.Project__r.Operating_Unit__r.Name;

                details.add(detail);
            }

            return new DetailsResponseWrapper(200, 'Success', details);

        } catch (Exception e) {
            return new DetailsResponseWrapper(500, 'Error retrieving SB Number details: ' + e.getMessage(), null);
        }
    }

    public static DetailsResponseWrapper getProjectDetails(String projectName, String projectCode) {
        try {
            if (String.isBlank(projectName) || String.isBlank(projectCode)) {
                return new DetailsResponseWrapper(400, 'projectName and projectCode cannot be blank', null);
            }

            List<Project__c> projects = [SELECT Id, Name, Operating_Unit__r.MID__c,Operating_Unit__r.Business_Unit_Id__c,
                                                Operating_Unit__r.Name
                                         FROM Project__c
                                         WHERE Name = :projectName
                                         AND Project_Code__c = :projectCode
                                         LIMIT 1];

            if (projects.isEmpty()) {
                return new DetailsResponseWrapper(404, 'No Project found with name: ' + projectName + ' and code: ' + projectCode, null);
            }

            Project__c project = projects[0];

            String midNumber = project.Operating_Unit__r != null ? project.Operating_Unit__r.MID__c : null;

            ProjectDetail detail = new ProjectDetail();
            detail.projectName = project.Name;
            detail.midNumber = midNumber;
            detail.operatingUnitId = project.Operating_Unit__r.Business_Unit_Id__c;
            detail.operatingUnitName = project.Operating_Unit__r.Name;

            return new DetailsResponseWrapper(200, 'Success', detail);

        } catch (Exception e) {
            return new DetailsResponseWrapper(500, 'Error retrieving Project details: ' + e.getMessage(), null);
        }
    }

    public static DetailsResponseWrapper getUserDetails(String emailAddress) {
        try {
            if (String.isBlank(emailAddress) ) {
                return new DetailsResponseWrapper(400, 'emailAddress cannot be blank', null);
            }

            List<User> userList = [SELECT Id,Name,IsActive,Email,Username,Alias,
                                          Profile.Name,Samana_Pay_Access__c
                                   FROM User
                                   WHERE Email =: emailAddress
                                   LIMIT 1];

            if (userList.isEmpty()) {
                return new DetailsResponseWrapper(404, 'No User Found: ', null);
            }

            UserDetail detail = new UserDetail();
            detail.Name = userList[0].Name;
            detail.Profile = userList[0].Profile.Name;
            detail.EmpNumber = userList[0].Alias;
            detail.isActive = userList[0].IsActive;
            detail.samanaPayAccess = userList[0].Samana_Pay_Access__c;
            return new DetailsResponseWrapper(200, 'Success', detail);

        } catch (Exception e) {
            return new DetailsResponseWrapper(500, 'Error retrieving Project details: ' + e.getMessage(), null);
        }
    }
    
    public static DetailsResponseWrapper getEOIDetails(String eoiNumber) {
        try {
            if (String.isBlank(eoiNumber)) {
                return new DetailsResponseWrapper(400, 'eoiNumber cannot be blank', null);
            }

            List<EOI__c> eoiList =         [SELECT Id,Account__c,Account__r.Name,Project__c,Project__r.Name,
                                                   Project__r.Operating_Unit__r.MID__c,Project__r.Operating_Unit__r.Name,
                                                   Project__r.Operating_Unit__r.Business_Unit_Id__c,
                                                   Project__r.Project_Code__c 
                                            FROM EOI__c 
                                            WHERE Name =:eoiNumber];

            if (eoiList.isEmpty()) {
                return new DetailsResponseWrapper(404, 'No EOI Found: ' + eoiNumber, null);
            }

            List<EOIDetail> details = new List<EOIDetail>();
            for (EOI__c objEOI : eoiList) {
                EOIDetail detail = new EOIDetail();
                detail.customerName = objEOI.Account__r.Name;
                detail.projectName = objEOI.Project__r != null ? objEOI.Project__r.Name : null;
                detail.midNumber = (objEOI.Project__r != null && objEOI.Project__r.Operating_Unit__r != null)
                    ? objEOI.Project__r.Operating_Unit__r.MID__c
                    : null;
                detail.operatingUnitId = objEOI.Project__r.Operating_Unit__r.Business_Unit_Id__c;
                detail.operatingUnitName = objEOI.Project__r.Operating_Unit__r.Name;
                detail.eoiId = objEOI.Id;
                detail.projectCode = objEOI.Project__r.Project_Code__c;

                details.add(detail);
            }

            return new DetailsResponseWrapper(200, 'Success', details);

        } catch (Exception e) {
            return new DetailsResponseWrapper(500, 'Error retrieving SB Number details: ' + e.getMessage(), null);
        }
    }

     public class UserDetail {
        public String name;
        public String profile;
        public String empNumber;
        public Boolean isActive;
        public Boolean samanaPayAccess;

    }

    public class UnitDetail {
        public String customerUnitName;
        public String customerName;
        public String projectName;
        public String midNumber;
        public String customerUnitId;
        public String salesBookingId;
        public String operatingUnitName;
        public String operatingUnitId;
    }

    public class ProjectDetail {
        public String projectName;
        public String midNumber;
        public String operatingUnitName;
        public String operatingUnitId;
    }
    
    public class EOIDetail {
        public String customerName;
        public String projectName;
        public String projectCode;
        public String midNumber;
        public String operatingUnitName;
        public String operatingUnitId;
        public String eoiId;
    }

    global class DetailsResponseWrapper {
        public Integer status_code;
        public String status_message;
        public Object data;

        public DetailsResponseWrapper(Integer status_code, String status_message, Object data) {
            this.status_code = status_code;
            this.status_message = status_message;
            this.data = data;
        }
    }
}