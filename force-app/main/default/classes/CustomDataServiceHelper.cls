public class CustomDataServiceHelper{

    public static List<LeadAPI.leadInfoWrapper> getLeadRecords(List<Lead> leadList){
        Set<String> emailIds = new Set<String>();
        Map<String, Agency_Employee__c> mapOfEmailAndAgents = new Map<String, Agency_Employee__c>();
        for(Lead lead: leadList) {
            if(!String.isEmpty(lead.Created_By_Email_BA__c)) {
                emailIds.add(lead.Created_By_Email_BA__c);
            }
        }

        if(!emailIds.isEmpty()) {
            for(Agency_Employee__c agent: [SELECT Id,First_Name__c,Last_Name__c ,Signatory_Email__c FROM Agency_Employee__c WHERE Signatory_Email__c IN: emailIds]) {
                if(!mapOfEmailAndAgents.containsKey(agent.Signatory_Email__c)) {
                    mapOfEmailAndAgents.put(agent.Signatory_Email__c, agent);
                }
            }
        }

        List<LeadAPI.leadInfoWrapper> listData = new List<LeadAPI.leadInfoWrapper>();
        Map<Id, List<LeadAPI.MarketingDocuments>> documentMap = LeadAPI.getSalesbookingDocuments(new Map<Id, Lead>(leadList).keySet());
        for(Lead lead: leadList){
            LeadAPI.leadInfoWrapper wrapper =new LeadAPI.leadInfoWrapper();

            wrapper.lead_Id = lead.Id;
            wrapper.Lead_Number = lead.Lead_Id__c;
            wrapper.FirstName = lead.FirstName;
            wrapper.LastName = lead.LastName;
            wrapper.middleName = lead.MiddleName;
            wrapper.Email = lead.Email;
            wrapper.MobilePhone = lead.MobilePhone;
            wrapper.LeadSource = lead.LeadSource;
            wrapper.InterestedProjectName = (lead.Interested_Project__c != null ? lead.Interested_Project__r.Name : '');
            wrapper.Project_Id = lead.Interested_Project__c;
            wrapper.budgetRange = lead.Budget__c;
            wrapper.Mobile_Country_Code = lead.Mobile_Country_Code__c;
            wrapper.Country_of_Residence = lead.Country_of_Residence__c;
            wrapper.Country = lead.Country;
            wrapper.Created_Date = lead.CreatedDate.format('yyyy-MM-dd');
            wrapper.Notes = lead.Comments__c;
            wrapper.Preferred_Language = lead.Preferred_Language__c;
            wrapper.Interested_Property_Type = lead.Interested_Property_Type__c;
            wrapper.Email_Address_Masked = lead.Email_Address_Masked__c;
            wrapper.Lead_Sub_Status = lead.Lead_Sub_Status__c;
            wrapper.Mobile_Number_Masked = lead.Mobile_Number_Masked__c;
            wrapper.Status = lead.Status;
            wrapper.RecordTypeName = lead.RecordType.Name;
            wrapper.Campaign_Name = lead.Campaign_Name__c;
            wrapper.AgencyName = (lead.Agency__c != null ? lead.Agency__r.Name :'');
            wrapper.UAE_Resident = lead.UAE_Resident__c;
            wrapper.Gender_Identity = lead.GenderIdentity;
                wrapper.companyRegistrationPlace = String.valueOf(lead.Company_Registration_Place__c);
                wrapper.companyRegistrationDate = String.valueOf(lead.Company_Registration_Date__c);
                wrapper.tradeLicenseNumber = lead.Trade_License_Number__c;
                wrapper.tradeLicenseExpiryDate = String.valueOf(lead.Trade_License_Expiry_Date__c);
                wrapper.arabicCompanyName = lead.Arabic_Company_Name__c;
                wrapper.authorizedPersonName = lead.Authorized_Person_Name__c;
                wrapper.authorizedPersonDesignation = lead.Authorized_Person_Designation__c;
                wrapper.countryOfRegistration = lead.Country_of_Registration__c;
            wrapper.customerDocuments = documentMap.get(lead.Id);
            if(!String.isEmpty(lead.Created_By_Email_BA__c) && mapOfEmailAndAgents.containsKey(lead.Created_By_Email_BA__c)) {
                wrapper.Agent_FirstName = mapOfEmailAndAgents.get(lead.Created_By_Email_BA__c).First_Name__c;
                wrapper.Agent_LastName = mapOfEmailAndAgents.get(lead.Created_By_Email_BA__c).Last_Name__c;
            }
            listData.add(wrapper);
        }
        return listData;

    }

    public static List<RoleEmailInfo> getAgentRolesAndEmails(String email, String role) {
        List<RoleEmailInfo> result = new List<RoleEmailInfo>();
        // Find the employee
        List<Agency_Employee__c> matchedEmployees = [SELECT Id, Role__c, Signatory_Email__c, Agent__c FROM Agency_Employee__c WHERE Role__c = :role AND Signatory_Email__c = :email LIMIT 1];
        if (matchedEmployees.isEmpty()) {
            return result;
        }

        Agency_Employee__c currentEmp = matchedEmployees[0];

        // Get all employees under the same agency based on role
        // Requirment is not clear yet. Hence,As per ask hardcoding roles but moving forward we should get the roles dynamically.
        List<Agency_Employee__c> employeesToInclude;
        if (role == 'Owner') {
            employeesToInclude = [SELECT Id, Role__c, Signatory_Email__c FROM Agency_Employee__c WHERE Agent__c = :currentEmp.Agent__c AND Role__c IN ('Owner', 'Agent')];
        } else if (role == 'Broker Admin'){
            employeesToInclude = [SELECT Id, Role__c, Signatory_Email__c FROM Agency_Employee__c WHERE Agent__c = :currentEmp.Agent__c];
        } else {
            return result;
        }

        // Add the role-email info from employees
        for (Agency_Employee__c emp : employeesToInclude) {
            result.add(new RoleEmailInfo(emp.Role__c, emp.Signatory_Email__c));
        }
        return result;
    }

    public class RoleEmailInfo{
        public String role;
        public String email;

        public RoleEmailInfo(String role, String email){
            this.role = role;
            this.email = email;
        }
    }

}