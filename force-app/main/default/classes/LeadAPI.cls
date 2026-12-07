@RestResource(urlMapping='/api/LeadAPI/*')
global without sharing class LeadAPI {


    @HttpGet
    global static ResponseWrapper fetchLeads() {
        ResponseWrapper returnResponse = new ResponseWrapper();
        RestRequest req = RestContext.request;
        String recordType = req.params.get('recordType');
        String recordId = req.params.get('id');
        String email = req.params.get('email');
        String role = req.params.get('role');
        List<leadInfoWrapper> listData = new List<leadInfoWrapper>();
        List<String> whereConditions = new List<String>();
        String recordTypeName = getRecordTypeName(recordType);


        try {
            if (!String.isEmpty(recordId)) {
                whereConditions.add('Id = :recordId');
            }
            if (!String.isEmpty(recordTypeName)) {
                whereConditions.add('RecordType.Name = :recordTypeName');
            }


            String whereClause = '';

            if (!String.isEmpty(email)) {
                if(role?.toLowerCase() == 'owner') {
                    whereConditions.add('Agency__r.Company_Email__c = :email');
                }else {
                    whereConditions.add('Created_By_Email_BA__c = :email');
                }
            }else{
                Id currentUserId = UserInfo.getUserId();
                whereConditions.add('CreatedById = :currentUserId');
            }
            whereConditions.add('Duplicate_Lead__c = false');
            if(!whereConditions.isEmpty()) {
                whereClause = ' WHERE ' + String.join(whereConditions, ' AND ');
            }

            // Count total records
            String countQuery = 'SELECT COUNT() FROM Lead' + whereClause;
            Integer totalRecords = Database.countQuery(countQuery);

            // Build main query
            String query = 'SELECT Id, Account__c, Arabic_Nationality__c, Created_By_Email_BA__c, Budget__c, Contact_Details_Available__c, '
                + 'GenderIdentity, Country_of_Residence__c, Date_Of_Birth__c, Email_Address_Masked__c, Address_Line_1__c, '
                + 'FirstName, Interested_Project__r.Name, Interested_Project__c, MiddleName, Lead_Name__c, LastName, Lead_Id__c, Lead_Sub_Status__c, LeadSource, Arabic_First_Name__c, Arabic_Last_Name__c, '
                + 'Mobile_Country_Code__c, Mobile_Number_Masked__c, MobilePhone, Nationality__c, Owner_Name__c, Passport__c, City__c, UAE_Resident__c, '
                + 'Passport_Expiry_Date__c, Platform_Source__c, Rating, Status, Preferred_Language__c, Company, RecordType.Name, Company_Registration_Place__c, '
                + 'Company_Registration_Date__c, Trade_License_Number__c, Trade_License_Expiry_Date__c, Campaign_Name__c, Agency__r.Name, Agency__r.Email__c, Unregistered_Broker_Name__c, '
                + 'Arabic_Company_Name__c, Authorized_Person_Name__c, Authorized_Person_Designation__c, Country_of_Registration__c, Account__r.Name, Agency__c, '
                + 'Passport_Issue_Date__c, Proof_of_KYC__c, Passport_Issue_Place__c, National_Id_Expiry_Date__c, National_ID_Issue_Date__c, National_Id__c, CreatedDate, '
                + 'Interested_Property_Type__c, Comments__c, Country, Email FROM Lead' + whereClause;

            query += ' ORDER BY CreatedDate DESC';

            List<Lead> leadList = Database.query(query);

            // Handle empty results
            if (leadList.isEmpty()) {
                returnResponse.isSuccess = true;
                returnResponse.message = 'No leads found.';
                returnResponse.statusCode = 200;
                returnResponse.leadDetails = new List<leadInfoWrapper>();
                return returnResponse;
            }

            returnResponse.totalRecords = totalRecords;

            // Get lead IDs to query related sales bookings
            Set<Id> leadIds = new Map<Id, Lead>(leadList).keySet();
            List<Sales_Booking__c> relatedSalesBookings = [SELECT Id, Lead__c FROM Sales_Booking__c WHERE Lead__c IN :leadIds];

            // Map of lead id to list of sales booking ids
            Map<Id, List<Id>> leadToBookingsMap = new Map<Id, List<Id>>();
            Set<Id> allBookingIds = new Set<Id>();

            for (Sales_Booking__c booking : relatedSalesBookings) {
                if (!leadToBookingsMap.containsKey(booking.Lead__c)) {
                    leadToBookingsMap.put(booking.Lead__c, new List<Id>());
                }
                leadToBookingsMap.get(booking.Lead__c).add(booking.Id);
                allBookingIds.add(booking.Id);
            }

            // Getting documents for all sales bookings
            Map<Id, List<MarketingDocuments>> documentMap = getSalesbookingDocuments(allBookingIds);

            // Process lead records
            if (!leadList.isEmpty()) {
                listData = CustomDataServiceHelper.getLeadRecords(leadList);
            }

            if (!listData.isEmpty()) {
                for (leadInfoWrapper wrapper : listData) {
                    if (String.isNotBlank(wrapper.firstName) && String.isNotBlank(wrapper.lastName)) {
                        if (String.isNotBlank(wrapper.MiddleName)) {
                            wrapper.fullName = wrapper.firstName + ' ' + wrapper.MiddleName + ' ' + wrapper.lastName;
                        } else {
                            wrapper.fullName = wrapper.firstName + ' ' + wrapper.lastName;
                        }
                    } else {
                        wrapper.fullName = (wrapper.firstName != null ? wrapper.firstName : wrapper.lastName);
                    }

                    Id leadId = wrapper.lead_Id;
                    if (wrapper.customerDocuments == null) {
                        wrapper.customerDocuments = new List<MarketingDocuments>();
                    }
                    // Adding documents from all related sales bookings
                    if (leadToBookingsMap.containsKey(leadId)) {
                        for (Id bookingId : leadToBookingsMap.get(leadId)) {
                            if (documentMap.containsKey(bookingId)) {
                                wrapper.customerDocuments.addAll(documentMap.get(bookingId));
                            }
                        }
                    }
                }
            }

            if (!listData.isEmpty()) {
                returnResponse.setSuccessResponse(listData, 'Success');
            }
        } catch (Exception e) {
            returnResponse.isSuccess = false;
            returnResponse.message = 'Failure: ' + e.getMessage();
            returnResponse.statusCode = 400;
            returnResponse.leadDetails = listData;
        }

        return returnResponse;
    }
    @HttpPost
    global static ResponseResult createLeads() {
        ResponseResult returnResponse = new ResponseResult();

        try {
            RestRequest request = RestContext.request;
            String agentEmail = request.params.get('agentEmail');

            if (request.requestBody == null || String.isEmpty(request.requestBody.toString())) {
                returnResponse.message = 'Request body is empty or invalid';
                returnResponse.status  = 'Failure';
                return returnResponse;
            }

            LeadWrapper wrapperLead = (LeadWrapper) System.JSON.deserialize(request.requestBody.toString(), LeadWrapper.class);
            if (wrapperLead == null) {
                returnResponse.message = 'Invalid JSON structure';
                returnResponse.status  = 'Failure';
                return returnResponse;
            }

            Lead leadObj = new Lead();

            if (!String.isEmpty(wrapperLead.firstName)) leadObj.FirstName = wrapperLead.firstName;
            if (!String.isEmpty(wrapperLead.middleName)) leadObj.MiddleName  = wrapperLead.middleName;
            if (!String.isEmpty(wrapperLead.lastName)) leadObj.LastName = wrapperLead.lastName;
            if (!String.isEmpty(wrapperLead.leadSource)) leadObj.LeadSource = wrapperLead.leadSource;
            if (!String.isEmpty(wrapperLead.email)) leadObj.Email = wrapperLead.email;
            if (!String.isEmpty(wrapperLead.mobilePhone)) leadObj.MobilePhone = wrapperLead.mobilePhone;
            if (!String.isEmpty(wrapperLead.countryCode)) leadObj.Mobile_Country_Code__c = wrapperLead.countryCode;
            if (!String.isEmpty(wrapperLead.preferredLanguage)) leadObj.Preferred_Language__c = wrapperLead.preferredLanguage;
            if (!String.isEmpty(wrapperLead.notes)) leadObj.Comments__c = wrapperLead.notes;
            if (wrapperLead.budgetRange != null) leadObj.Budget__c = wrapperLead.budgetRange;
            if (!String.isEmpty(wrapperLead.countryOfResident)) leadObj.Country_of_Residence__c = wrapperLead.countryOfResident;
            if (!String.isEmpty(wrapperLead.interestedPropertyType)) leadObj.Interested_Property_Type__c = wrapperLead.interestedPropertyType;

            String projectId = !String.isEmpty(wrapperLead.interestedProjects)
                ? wrapperLead.interestedProjects
                : wrapperLead.Project_Id;
            if (!String.isEmpty(projectId)) {
                leadObj.Interested_Project__c = projectId;
            }

            if (!String.isEmpty(wrapperLead.Agency_Id)) leadObj.Agency__c = wrapperLead.Agency_Id;
            if (!String.isEmpty(wrapperLead.campaign)) leadObj.Campaign_Name__c = wrapperLead.campaign;
            if (!String.isEmpty(wrapperLead.createdByEmailBA)) {
                leadObj.Created_By_Email_BA__c = wrapperLead.createdByEmailBA;

                List<Agency_Employee__c> agents = [SELECT Id,First_Name__c,Last_Name__c ,Signatory_Email__c FROM Agency_Employee__c WHERE Signatory_Email__c =: wrapperLead.createdByEmailBA AND Agent__c =: wrapperLead.Agency_Id];
                if(!agents.isEmpty()){
                    leadObj.Agent_RepresentativeBroker__c = agents[0].Id;
                }
            }

            if (!String.isEmpty(wrapperLead.recordTypeDeveloperName)) {
                Id rtId = Lead.SObjectType.getDescribe().getRecordTypeInfosByDeveloperName()?.get(wrapperLead.recordTypeDeveloperName)?.getRecordTypeId();
                if (rtId != null) {
                    leadObj.RecordTypeId = rtId;
                    if (wrapperLead.recordTypeDeveloperName == 'Broker_Corporate') {
                        leadObj.Trade_License_Expiry_Date__c = wrapperLead.TradeLicenseExpiryDate;
                        leadObj.Trade_License_Number__c = wrapperLead.TradeLicenseNumber;
                        leadObj.Company = wrapperLead.Company;
                    }
                }
            }

            leadObj.From_App__c = true;
            insert leadObj;

            leadObj = [SELECT Id, Lead_Id__c FROM Lead WHERE Id = :leadObj.Id];
            returnResponse.Lead_Id  = leadObj.Lead_Id__c;
            returnResponse.LeadId = leadObj.Id;
            returnResponse.message  = 'Lead created successfully';
            returnResponse.status   = 'Success';

        } catch (DmlException dmlEx) {
            returnResponse.message = 'DML Exception: ' + dmlEx.getMessage();
            returnResponse.status  = 'Failure';
        } catch (Exception ex) {
            returnResponse.message = 'Exception: ' + ex.getMessage();
            returnResponse.status  = 'Failure';
        }

        return returnResponse;
    }

    public static Id getRecordTypeId(String recordType) {
        Map<String, Schema.RecordTypeInfo> rtInfoMap =
            Lead.SObjectType.getDescribe().getRecordTypeInfosByName();
        if (rtInfoMap.containsKey(recordType)) {
            return rtInfoMap.get(recordType).getRecordTypeId();
        }

        return null;
    }

    // Method to determine the RecordTypeName based on recordType
    public static String getRecordTypeName(String recordType){
        if(recordType == 'corporate'){
            return 'Broker Corporate';
        }else if(recordType == 'individual'){
            return 'Broker Individual';
        }else if(recordType == 'business'){
            return 'Business Lead';
        }else if(recordType == 'person'){
            return 'Person Lead';
        }
        return '';
    }

    public static Map<Id, List<LeadAPI.MarketingDocuments>> getSalesbookingDocuments(Set<Id> salesbookingId){

        Map<Id, List<LeadAPI.MarketingDocuments>> documentsMap = new Map<Id, List<LeadAPI.MarketingDocuments>>();

        try {
            if(salesbookingId == null || salesbookingId.isEmpty()){
                return documentsMap;
            }

            String documentLinkQuery = 'SELECT ContentDocumentId, LinkedEntityId ' +
                'FROM ContentDocumentLink ' +
                'WHERE LinkedEntityId IN :salesbookingId';
            List<ContentDocumentLink> documentLinks = Database.query(documentLinkQuery);

            if(documentLinks.isEmpty()){
                return documentsMap;
            }
            Map<Id, List<Id>> salesBookingToDocumentMap = new Map<Id, List<Id>>();

            for(ContentDocumentLink link : documentLinks){
                if(!salesBookingToDocumentMap.containsKey(link.LinkedEntityId)){
                    salesBookingToDocumentMap.put(link.LinkedEntityId, new List<Id>());
                }
                salesBookingToDocumentMap.get(link.LinkedEntityId).add(link.ContentDocumentId);
            }
            List<Id> allDocumentIds = new List<Id>();
            for(List<Id> documentIds : salesBookingToDocumentMap.values()){
                allDocumentIds.addAll(documentIds);
            }

            String versionQuery = 'SELECT Id, Title, FileType, ContentDocumentId,ContentUrl, ContentSize ' +
                'FROM ContentVersion ' +
                'WHERE ContentDocumentId IN :allDocumentIds AND IsLatest = true';

            List<ContentVersion> versions = Database.query(versionQuery);
            String baseUrl = System.URL.getOrgDomainUrl().toExternalForm();
            for(ContentVersion version : versions){
                for(Id bookingId : salesBookingToDocumentMap.keySet()){
                    if (salesBookingToDocumentMap.get(bookingId).contains(version.ContentDocumentId)){
                        LeadAPI.MarketingDocuments wrapper = new LeadAPI.MarketingDocuments();
                        wrapper.Document_Id = version.Id;
                        wrapper.Document_Name = version.Title;
                        wrapper.Document_Type = version.FileType;
                        wrapper.Document_URL = baseUrl + '/sfc/servlet.shepherd/document/download/' + version.ContentDocumentId;
                        wrapper.Size_in_Bytes = version.ContentSize;
                        wrapper.recordId = bookingId;

                        if(!documentsMap.containsKey(bookingId)){
                            documentsMap.put(bookingId, new List<LeadAPI.MarketingDocuments>());
                        }
                        documentsMap.get(bookingId).add(wrapper);
                    }
                }
            }

        }catch (Exception e){
            Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
        }
        return documentsMap;
    }

    global class ResponseWrapper{
        global boolean isSuccess;
        global Integer statusCode;
        global String message;
        global Integer TotalRecords;
        global Integer totalPages;
        global Integer limitToPage;
        global Integer pageNumber;
        global Map<String, String> links;
        global list<leadInfoWrapper> leadDetails;

        global ResponseWrapper(){
            this.leadDetails = new List<leadInfoWrapper>();
            this.links = new Map<String, String>();
            this.isSuccess = false;
            this.message = '';
            this.statusCode = 400;
            this.TotalRecords = 0;
        }

        global void setSuccessResponse(Object data, String successMessage){
            this.isSuccess = true;
            this.message = successMessage;
            this.statusCode = 200;
            if(data instanceof list<leadInfoWrapper>){
                this.leadDetails = (list<leadInfoWrapper>) data;
                this.TotalRecords = this.leadDetails.size();
            }
        }
        public void setSuccessResponse(List<leadInfoWrapper> data, String message,
                                       Integer pageNumber, Integer limitToPage,
                                       Integer totalPages, Integer totalRecords) {
                                           setSuccessResponse(data, message);
                                           this.pageNumber = pageNumber;
                                           this.limitToPage = limitToPage;
                                           this.totalPages = totalPages;
                                           this.totalRecords = totalRecords;
                                       }

        public void setErrorResponse(Exception e){
            this.isSuccess = false;
            this.message = 'Failure: ' + e.getMessage();
            this.statusCode = 400;
            this.TotalRecords = 0;
            Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
        }

        // Response for Service Request Pagination
        public void setSuccessResponse(Object data, String successMessage, Integer pageNumber, Integer limitToPage, Integer totalPages, Integer totalRecords){
            this.isSuccess = true;
            this.message = successMessage;
            this.statusCode = 200;
            this.pageNumber = pageNumber;
            this.limitToPage = limitToPage;
            this.totalPages = totalPages;
            this.totalRecords = totalRecords;

            if(data instanceof list<leadInfoWrapper>){
                this.leadDetails = (list<leadInfoWrapper>) data;
            }

        }
        public String toJson(){
            Map<String, Object> responseMap = new Map<String, Object>();
            responseMap.put('isSuccess', this.isSuccess);
            responseMap.put('message', this.message);
            responseMap.put('statusCode', this.statusCode);
            responseMap.put('TotalRecords', this.TotalRecords);

            // Dynamically add only non-null fields
            if(this.isSuccess != null) responseMap.put('isSuccess', this.isSuccess);
            if(this.message != null) responseMap.put('message', this.message);
            if(this.statusCode != null) responseMap.put('statusCode', this.statusCode);
            if(this.TotalRecords != null) responseMap.put('TotalRecords', this.TotalRecords);
            if(this.pageNumber != null) responseMap.put('pageNumber', this.pageNumber);
            if(this.limitToPage != null) responseMap.put('limitToPage', this.limitToPage);
            if(this.totalPages != null) responseMap.put('totalPages', this.totalPages);
            if(this.leadDetails != null) responseMap.put('leadDetails', this.leadDetails);
            return JSON.serialize(responseMap);
        }
    }
    global class ResponseResult {
        public String message {get; set;}
        public String status  {get; set;}
        public String Lead_Id {get; set;}
        public String LeadId {get; set;}
    }

    public class leadInfoWrapper{

        public String lead_Id;
        public string project_Id;
        public string arabicCountryOfResidence;
        public string arabicNationality;
        public string budgetRange;
        public string countryOfResidence;
        public string createdbyUserProfile;
        public String date_Of_Birth;
        public string email;
        public string email_Address_Masked;
        public string firstName;
        public string middleName;
        public String fullName;
        public string interestedProjectName;
        public string lastName;
        public string lead_Number;
        public string lead_Sub_Status;
        public string leadSource;
        public string line_Manager;
        public string mobile_Country_Code;
        public string mobile_Number_Masked;
        public string mobilePhone;
        public string nationality;
        public string owner_Name;
        public string passport;
        public string passport_Expiry_Date;
        public string platform_Source;
        public string rating;
        public String role1;
        public String status;
        public string preferred_Language;
        public string company;
        public string recordTypeName;
        public string campaign_Name;
        public string agencyName;
        public string unregistered_Broker_Name;
        public string accountName;
        public String address_Line;
        public String city;
        public String country_of_Residence;
        public String arabicFirstName;
        public String arabicLastName;

        //Company details to be added if the lead type is company
        public String companyRegistrationPlace;
        public String companyRegistrationDate;
        public String tradeLicenseNumber;
        public String tradeLicenseExpiryDate;
        public String arabicCompanyName;
        public String authorizedPersonName;
        public String authorizedPersonDesignation;
        public String countryOfRegistration;
        //KYC detaisl
        public Boolean UAE_Resident;
        public String National_Id;
        public String National_ID_Issue_Date;
        public String National_Id_Expiry_Date;
        public String Passport_Issue_Place;
        public String Proof_of_KYC;
        public String Gender_Identity;
        public String Passport_No;
        public String Passport_Issue_Date;
        public String Created_Date;
        public String Notes;
        public String Country;
        public String Interested_Property_Type;
        public String Agent_FirstName;
        public String Agent_LastName;
        public List<MarketingDocuments> customerDocuments;
        public override String toString() {
            return JSON.serialize(this, true); // true = suppress nulls
        }
    }

    public class MarketingDocuments{
        public String Document_Id;
        public String Document_Name;
        public String Document_Type;
        public String Document_URL;
        public String Project_Name;
        public Integer Size_in_Bytes;
        public String recordId;
    }

    public class LeadWrapper {
        public String firstName;
        public String middleName;
        public String lastName;
        public String fullName;
        public String email;
        public String mobilePhone;
        public String countryCode;
        public String preferredLanguage;
        public String leadSource;
        public String notes;
        public String budgetRange;
        public String countryOfResident;
        public String interestedPropertyType;
        public String interestedProjects;
        public String Project_Id;
        public String Agency_Id;
        public String campaign;
        public String createdByEmailBA;
        public String recordTypeDeveloperName;
        public Date TradeLicenseExpiryDate;
        public String TradeLicenseNumber;
        public String Company;
    }
}