public class AgencyDetailsUpdateHelper {

    //Check duplicate Agency
    public static Map<String, Object> checkAgencyDetails(String tradeLicense, String companyEmail, String passport) {
        Map<String, Object> response = new Map<String, Object>();

        if (String.isBlank(tradeLicense) && String.isBlank(companyEmail) && String.isBlank(passport)) {
            response.put('Message', 'At least one of Trade License Number, Email, or Passport No must be provided');
            response.put('Key', 'ERROR');
            response.put('validation', false);
            return response;
        }

        String queryStr = 'SELECT Id, Agent__r.Name, Agent__r.Trade_License_Number__c, ' + 'Agent__r.Company_Email__c, Agent__r.Passport_Number__c ' +
                            'FROM Agency_Employee__c WHERE ';
        List<String> conditions = new List<String>();
        List<Object> bindVars = new List<Object>();

        if (!String.isBlank(tradeLicense)) {
            conditions.add('Agent__r.Trade_License_Number__c = :tradeLicense');
        }
        if (!String.isBlank(companyEmail)) {
            conditions.add('Agent__r.Company_Email__c = :companyEmail');
        }
        if (!String.isBlank(passport)) {
            conditions.add('Agent__r.Passport_Number__c = :passport');
        }
        queryStr += String.join(conditions, ' OR ') + ' LIMIT 1';

        List<Agency_Employee__c> agencyEmp = Database.query(queryStr);

        if (agencyEmp.isEmpty()) {
            //no duplicates found, validation pass
            response.put('Message', 'No Agency exists with provided details');
            response.put('Key', 'ERROR');
            response.put('validation', true);
        } else {
            Agency_Employee__c existingAgency = agencyEmp[0];
            String duplicateMessage = 'Duplicate record found for agency "' + existingAgency.Agent__r.Name + '": ';
            List<String> duplicateFields = new List<String>();

            if (!String.isBlank(tradeLicense) && existingAgency.Agent__r.Trade_License_Number__c == tradeLicense) {
                duplicateFields.add('Trade License Number');
                response.put('RERA_No', 'Trade License Number');
            }
            if (!String.isBlank(companyEmail) && existingAgency.Agent__r.Company_Email__c == companyEmail) {
                duplicateFields.add('Company Email');
                response.put('Company_Email', 'Duplicate Email');
            }
            if (!String.isBlank(passport) && existingAgency.Agent__r.Passport_Number__c == passport) {
                duplicateFields.add('Passport Number');
                response.put('Passport_No', 'Duplicate Passport Number');
            }
            duplicateMessage += String.join(duplicateFields, ', ') + ' already exists in the system.';
            response.put('Key', 'ERROR');
            response.put('validation', false);
        }

        return response;
    }


    //Check Bank details
    public static List<Agency__c> checkBankDetails(String tradeLicense, String companyEmail) {
        if (String.isBlank(tradeLicense) && String.isBlank(companyEmail)) {
            throw new IllegalArgumentException('Trade License and Email cannot be null or blank.');
        }
        List<Agency__c> agencyList = [
            SELECT Id
            FROM Agency__c
            WHERE Trade_License_Number__c = :tradeLicense
            AND Company_Email__c = :companyEmail
            AND Status__c != 'TERMINATED'
            LIMIT 1
        ];

        if (agencyList.isEmpty()) {
            throw new IllegalArgumentException('No Trade License or Email Id exists for the given Agency.');
        }

        return agencyList;
    }

    //Check existing employee details
    public static List<Agency_Employee__c> checkAgencyEmployee(String agencyEmpId, String agencyId){
        if (String.isBlank(agencyEmpId)) {
            throw new IllegalArgumentException('Agency Employee Id cannot be null');
        }
        List<Agency_Employee__c> employeeList = [
            SELECT Id, Agent__c
            FROM Agency_Employee__c
            WHERE Id = :agencyEmpId AND Agent__c = :agencyId];
        if (employeeList.isEmpty()) {
            throw new IllegalArgumentException('The specified employee does not belong to the given agency.');
        }
        return employeeList;
    }

    public static List<Agency_Onboarding__c> checkDuplicates(String tradeLicense){

        List<Agency_Onboarding__c> agentOnboardings = new List<Agency_Onboarding__c>();
        agentOnboardings = [SELECT Id FROM Agency_Onboarding__c WHERE Trade_License_Number__c =: tradeLicense AND Status__c != 'Rejected' AND Status__c != 'Draft'];
        if (!agentOnboardings.isEmpty()) {
            throw new IllegalArgumentException('Duplicate Trade License Found.');
        }
        return agentOnboardings;

    }
    // Get Related Documents of the Object
    public static Map<Id, List<AgencyDetailsUpdateHelper.MarketingDocuments>> getDocuments(Set<Id> recordId){

        Map<Id, List<AgencyDetailsUpdateHelper.MarketingDocuments>> documentsMap = new Map<Id, List<AgencyDetailsUpdateHelper.MarketingDocuments>>();

        try {
            if(recordId == null || recordId.isEmpty()){
                return documentsMap;
            }

            // Query to get ContentDocumentLinks for the Sales Booking Id
            String documentLinkQuery = 'SELECT ContentDocumentId, LinkedEntityId ' +
                'FROM ContentDocumentLink ' +
                'WHERE LinkedEntityId IN :recordId';
            List<ContentDocumentLink> documentLinks = Database.query(documentLinkQuery);

            if(documentLinks.isEmpty()){
                return documentsMap;
            }

            // Map to store LinkedEntityId to ContentDocumentIds
            Map<Id, List<Id>> entityIdToDocumentMap = new Map<Id, List<Id>>();

            for(ContentDocumentLink link : documentLinks){
                if(!entityIdToDocumentMap.containsKey(link.LinkedEntityId)){
                    entityIdToDocumentMap.put(link.LinkedEntityId, new List<Id>());
                }
                entityIdToDocumentMap.get(link.LinkedEntityId).add(link.ContentDocumentId);
            }

            // Collect all ContentDocumentIds into a single list
            List<Id> allDocumentIds = new List<Id>();
            for(List<Id> documentIds : entityIdToDocumentMap.values()){
                allDocumentIds.addAll(documentIds);
            }

            // Query to get ContentVersions for the collected ContentDocumentIds
            String versionQuery = 'SELECT Id, Title, FileType, ContentDocumentId,ContentUrl, ContentSize ' +
                'FROM ContentVersion ' +
                'WHERE ContentDocumentId IN :allDocumentIds AND IsLatest = true';

            List<ContentVersion> versions = Database.query(versionQuery);

            for(ContentVersion version : versions){
                for(Id objId : entityIdToDocumentMap.keySet()){
                    if (entityIdToDocumentMap.get(objId).contains(version.ContentDocumentId)){
                        AgencyDetailsUpdateHelper.MarketingDocuments wrapper = new AgencyDetailsUpdateHelper.MarketingDocuments();
                        wrapper.Document_Id = version.Id;
                        wrapper.Document_Name = version.Title;
                        wrapper.Document_Type = version.FileType;
                        wrapper.Document_URL = '/sfc/servlet.shepherd/document/download/' + version.ContentDocumentId;
                        wrapper.Size_in_Bytes = version.ContentSize;
                        wrapper.recordId = objId;

                        if(!documentsMap.containsKey(objId)){
                            documentsMap.put(objId, new List<AgencyDetailsUpdateHelper.MarketingDocuments>());
                        }
                        documentsMap.get(objId).add(wrapper);
                    }
                }
            }

        }catch (Exception e){
            Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
        }
        return documentsMap;
    }

    //Insert Multiple Parterns
    public static List<Agency_Partner__c> insertMultiplePartners(Id agentOnboardingId, List<AgencyAPI.AgencyPartnerWrapper> partnerWrappers) {
        List<Agency_Partner__c> partnersToInsert = new List<Agency_Partner__c>();

        if (partnerWrappers == null || partnerWrappers.isEmpty()) {
            return partnersToInsert;
        }

        for (AgencyAPI.AgencyPartnerWrapper partnerWrapper : partnerWrappers){
            Agency_Partner__c partnerRecord = new Agency_Partner__c();
            partnerRecord.Agency_Onboarding__c = agentOnboardingId;
            partnerRecord.First_Name__c = partnerWrapper.First_Name;
            partnerRecord.Last_Name__c = partnerWrapper.Last_Name;
            partnerRecord.Nationality__c = partnerWrapper.Nationality;
            partnerRecord.Phone__c = partnerWrapper.Phone;
            partnerRecord.Email__c = partnerWrapper.Signatory_Email;
            partnerRecord.Country_Code__c = partnerWrapper.Country_Code;
            partnerRecord.Role__c = partnerWrapper.Role;
            partnerRecord.Passport__c = partnerWrapper.Passport;
            if(!String.isEmpty(partnerWrapper.Designation)) {
                partnerRecord.Role__c = partnerWrapper.Designation;
            }
            if (partnerWrapper.Passport_Exp_Date != null) {
                partnerRecord.Passport_Exp_Date__c = partnerWrapper.Passport_Exp_Date;
            }
            partnerRecord.ID_Number__c = partnerWrapper.Emirates_ID;

            if (partnerWrapper.EID_Expiry_Date != null) {
                partnerRecord.ID_Expiry_Date__c = partnerWrapper.EID_Expiry_Date;
            }
            partnerRecord.RERA_Number__c = partnerWrapper.Broker_RERA_Registration_No;

            if (partnerWrapper.Broker_RERA_Registration_Exp_Date != null) {
                partnerRecord.RERA_Registration_Exp_Date__c = partnerWrapper.Broker_RERA_Registration_Exp_Date;
            }
            partnerRecord.Role__c = partnerWrapper.Designation;
            partnersToInsert.add(partnerRecord);
        }
        try{
            if(!partnersToInsert.isEmpty()){
                insert partnersToInsert;
            }
        } catch (Exception e) {
        }

        return partnersToInsert;
    }

    public static String handleAttachments(String base64, String filename, String docType, String recordId) {

        ContentVersion cv = createContentVersion(base64, filename, docType);
        ContentDocumentLink cdl = new ContentDocumentLink();
        if(cv != null){
            cdl = createContentLink(cv.Id, recordId);
        }

        if (cv == null || cdl == null) { return null; }
        return cdl.ContentDocumentId;
    }

    public static ContentVersion createContentVersion(String base64, String filename, String docType) {
        ContentVersion cv = new ContentVersion();
        cv.VersionData = EncodingUtil.base64Decode(base64);
        cv.Title = filename;
        cv.Document_Type__c = docType;
        cv.PathOnClient = filename;
        try {
            insert cv;
            return cv;
        } catch(DMLException e) {
            return null;
        }
    }

    public static ContentDocumentLink createContentLink(String contentVersionId, String recordId) {
        if (contentVersionId == null || recordId == null) { return null; }
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = [
            SELECT ContentDocumentId
            FROM ContentVersion
            WHERE Id =: contentVersionId
        ].ContentDocumentId;
        cdl.LinkedEntityId = recordId;
        cdl.ShareType = 'V';
        try {
            insert cdl;
            return cdl;
        } catch(DMLException e) {
            return null;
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
}