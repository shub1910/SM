@RestResource(urlMapping='/api/AgencyAPI/*')
global without sharing class AgencyAPI {

    @HttpGet
    global static void handleGetRequests() {
        ResponseWrapper returnResponse = new ResponseWrapper();
        RestRequest req = RestContext.request;
        String path = req.requestURI;
        String pageNumStr  = req.params.get('page');
        String limitStr = req.params.get('limit');
        String requestType = req.params.get('requestType');
        String documentId = req.params.get('documentId');
        Integer pageNum = String.isNotBlank(pageNumStr) ? Integer.valueOf(pageNumStr) : 1;
        Integer limitToPage = String.isNotBlank(limitStr) ? Integer.valueOf(limitStr) : null;

        try {
            if(path.endsWith('/Agency')){
                returnResponse = getAgency(pageNum,limitToPage);
            } else if (path.endsWith('/AgencyEmployee')){
                returnResponse = getAgencyEmployee();
            } else if(path.endsWith('/AgencyBankInfo')){
                returnResponse = getAgencyBankDetails();
            } else if(path.endsWith('/AgencyDocuments')){
                returnResponse = getAgencyDocuments();
            } else if(path.endsWith('/AgencyOnboardingByEmail')){
                returnResponse = getAgencyOnboardingByEmail();
            }else if(path.endsWith('/AgencyRoleStatusByEmail')){
                returnResponse = getRoleAndStatusByEmail();
            }
            else if(path.endsWith('/AgentServiceRequest')){
                returnResponse = getAgencyOnbaording(pageNum, limitToPage);
            } else if(path.endsWith('/ServiceRequestDetail')){
                returnResponse = getAllServiceRequest();
            }else if(path.endsWith('/AgencyDocumentBlob')){
                returnResponse = getAgencyDocumentBlob();
            } else {
                returnResponse.isSuccess = false;
                returnResponse.statusCode = 400;
                returnResponse.message = 'Invalid endpoint.';
                returnResponse.TotalRecords = 0;
            }
        } catch(Exception e) {
            returnResponse.setErrorResponse(e);
        }
        RestResponse res = RestContext.response;
        res.responseBody = Blob.valueOf(JSON.serializePretty(returnResponse)); //Added by Sujata
        res.addHeader('Content-Type', 'application/json');
    }

    @HttpPost
    global static ResponseResults handlePostRequests() {
        ResponseResults returnResponse = new ResponseResults();
        RestRequest req = RestContext.request;
        String path = req.requestURI;
        String requestType = req.params.get('requestType');

        try {
            if(path.endsWith('/AgencyOnboarding')){
                returnResponse = createAgencyOnbaording(requestType);
            } else if(path.endsWith('/UploadAgencyOnboardingFiles')){
                returnResponse = uploadFiles();
            } else {
                returnResponse.isSuccess = false;
                returnResponse.statusCode = 400;
                returnResponse.message = 'Invalid endpoint.';
            }
        } catch(Exception e) {
            returnResponse.isSuccess = false;
            returnResponse.statusCode = 400;
            returnResponse.message = 'Failure: ' + e.getMessage();
            Logger.createLog('EXCEPTION', null, e, null,null, 'Failure',null);
        }
        return returnResponse;
    }

    // Create Agency Onboarding Request of: |Agency Registration|Agency Details Update|Bank Details Update.
    public static ResponseResults createAgencyOnbaording(String requestType){
    ResponseResults returnResponse = new ResponseResults();

    try {
        RestRequest req = RestContext.request;
        if (req == null || req.requestBody == null){
            returnResponse.message = 'Request body is empty';
            returnResponse.statusCode = 400;
            returnResponse.isSuccess = false;
            return returnResponse;
        }
        String requestBodyStr = req.requestBody.toString();
        AgencyOnbaordingWrapper onboardingWrapper;

        try {
            onboardingWrapper = (AgencyOnbaordingWrapper) System.JSON.deserialize(requestBodyStr, AgencyOnbaordingWrapper.class);
        } catch(Exception e) {
            returnResponse.message = 'Invalid JSON format: ' + e.getMessage();
            returnResponse.statusCode = 400;
            returnResponse.isSuccess = false;
            return returnResponse;
        }

        if(onboardingWrapper == null){
            returnResponse.message = 'Deserialized request is null';
            returnResponse.statusCode = 400;
            returnResponse.isSuccess = false;
            return returnResponse;
        } else {
            Agency_Onboarding__c agentOnboardings = new Agency_Onboarding__c();
            Id recordTypeId = getRecordTypeId(requestType);
            if (recordTypeId == null) {
                returnResponse.message = 'Invalid Record Type';
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
                return returnResponse;
            }
            String recordTypeName = getRecordTypeName(requestType);
            if(recordTypeId != null){
                agentOnboardings.RecordTypeId = recordTypeId;
            }

            if(recordTypeName == 'Agency Registration'){

                // FIXED: Use the passportNumber variable we extracted, not onboardingWrapper.Passport_Number
                String passportNumber = null;
                if(onboardingWrapper.partnersList != null && !onboardingWrapper.partnersList.isEmpty()) {
                    AgencyPartnerWrapper firstPartner = onboardingWrapper.partnersList[0];
                    if(firstPartner.Passport != null) {
                        passportNumber = firstPartner.Passport;
                    } else if(firstPartner.Passport_No != null) {
                        passportNumber = firstPartner.Passport_No;
                    }
                }

                Map<String, Object> duplicateCheckResult = AgencyDetailsUpdateHelper.checkAgencyDetails(
                    onboardingWrapper.Trade_License_Number,
                    onboardingWrapper.Company_Email,
                    passportNumber  // FIXED: Use passportNumber instead of onboardingWrapper.Passport_Number
                );

                if(duplicateCheckResult.containsKey('validation') && duplicateCheckResult.get('validation') == false){
                    returnResponse.message = (String)duplicateCheckResult.get('Message');
                    returnResponse.statusCode = 409; //HTTP 409 for duplicate
                    returnResponse.isSuccess = false;
                    return returnResponse;
                }
                agentOnboardings.Status__c = 'Under Approval';
                agentOnboardings.RecordTypeId = recordTypeId;

                // Basic Agency Information
                if (onboardingWrapper.Agency_Name != null)
                    agentOnboardings.Agency_Name__c = onboardingWrapper.Agency_Name;
                
                // Added by Manju
                
                if (onboardingWrapper.how_To_Know_Samana != null)
                  agentOnboardings.Source_of_Registration__c = onboardingWrapper.how_To_Know_Samana;
                
                if (String.isNotBlank(onboardingWrapper.Agency_ManagerId) // Added by Manju
                   && onboardingWrapper.Agency_ManagerId instanceOf Id) {
					agentOnboardings.Agency_Account_Manager__c = onboardingWrapper.Agency_ManagerId;
				}
                
                if (onboardingWrapper.Agency_Type != null)
                    agentOnboardings.Agency_Type__c = onboardingWrapper.Agency_Type;

                if (onboardingWrapper.Agency_Sub_Type != null)
                    agentOnboardings.Agency_Sub_Type__c = onboardingWrapper.Agency_Sub_Type;

                if (onboardingWrapper.Trade_License_Number != null)
                    agentOnboardings.Trade_License_Number__c = onboardingWrapper.Trade_License_Number;

                if (onboardingWrapper.Trade_License_Expiry != null)
                    agentOnboardings.Trade_License_Expiry__c = onboardingWrapper.Trade_License_Expiry;

                // Company Trade License Registration Type
                if (onboardingWrapper.Company_Trade_License_Registration_Type != null)
                    agentOnboardings.Company_Trade_License_Registration_Type__c = onboardingWrapper.Company_Trade_License_Registration_Type;

                // RERA Information - CORRECTED MAPPINGS
                if (onboardingWrapper.Company_RERA_Registration_No != null)
                    agentOnboardings.RERA_Number__c = onboardingWrapper.Company_RERA_Registration_No;

                if (onboardingWrapper.Company_RERA_Registration_Exp_Date != null)
                    agentOnboardings.RERA_Registration_Exp_Date__c = onboardingWrapper.Company_RERA_Registration_Exp_Date;// updated by Manju

                // Contact Information
                if (onboardingWrapper.Company_Phone != null)
                    agentOnboardings.Company_Phone__c  = onboardingWrapper.Company_Phone;
                	agentOnboardings.Phone__c = onboardingWrapper.Company_Phone; // Added by Manju

                if (onboardingWrapper.Company_Email != null)
                    agentOnboardings.Email__c = onboardingWrapper.Company_Email;

                // Address Information - CORRECTED MAPPINGS
                if (onboardingWrapper.Address_Line1 != null)
                    agentOnboardings.Address_Line_1__c  = onboardingWrapper.Address_Line1;

                if (onboardingWrapper.Address_Line2 != null)
                    agentOnboardings.Address_Line_2__c = onboardingWrapper.Address_Line2;

                if (onboardingWrapper.City != null)
                    agentOnboardings.Cities__c = onboardingWrapper.City;

                if (onboardingWrapper.Country_Code != null)
                    agentOnboardings.Country_Code__c = onboardingWrapper.Country_Code;

                if (onboardingWrapper.Country != null)
                    agentOnboardings.Country1__c = onboardingWrapper.Country;

                if (onboardingWrapper.Po_Box != null)
                    agentOnboardings.PO_Box__c = onboardingWrapper.Po_Box;

                // TRN Information - CORRECTED MAPPING
                if (onboardingWrapper.haveTRN != null)
                agentOnboardings.TRN__c = onboardingWrapper.haveTRN;

                if (onboardingWrapper.TRN_Number != null)
                    agentOnboardings.TRN_No__c = onboardingWrapper.TRN_Number;

                //below added by Debayan 20/08/2025
                if(onboardingWrapper.Property_Consultant != null && onboardingWrapper.Property_Consultant != '')
                    agentOnboardings.Preferred_Sales_Person__c = onboardingWrapper.Property_Consultant;

                // Bank Information
                if(onboardingWrapper.Bank_Name != null)
                    agentOnboardings.Bank_Name__c = onboardingWrapper.Bank_Name;

                if(onboardingWrapper.Bank_Account_No != null)
                    agentOnboardings.Bank_Account_No__c = onboardingWrapper.Bank_Account_No;

                if(onboardingWrapper.Beneficiary_Name != null)
                    agentOnboardings.Beneficiary_Name__c = onboardingWrapper.Beneficiary_Name;

                 if(onboardingWrapper.Designation != null) //Added by Manju
                     agentOnboardings.Role__c = onboardingWrapper.Designation; //Added by Manju

                if(onboardingWrapper.IBAN_Number != null)
                    agentOnboardings.IBAN_Number__c = onboardingWrapper.IBAN_Number;

                if(onboardingWrapper.Swift_Code != null)
                    agentOnboardings.Swift_Code__c = onboardingWrapper.Swift_Code;

                if(onboardingWrapper.Currency_Code != null)
                    agentOnboardings.Currency__c = onboardingWrapper.Currency_Code;

                if(onboardingWrapper.Bank_Branch_Name != null)
                    agentOnboardings.Bank_Branch_Name__c = onboardingWrapper.Bank_Branch_Name;

                if(onboardingWrapper.Bank_Address != null)
                    agentOnboardings.Bank_Address__c = onboardingWrapper.Bank_Address;

                agentOnboardings.Role__c = onboardingWrapper.Designation;

                // Process Partners List for Individual Details - CORRECTED MAPPINGS
                if(onboardingWrapper.partnersList != null && !onboardingWrapper.partnersList.isEmpty()) {
                    if (onboardingWrapper.partnersList != null) {
                        agentOnboardings.Number_Of_Partners__c = String.valueOf(onboardingWrapper.partnersList.size());
                    }

                    AgencyPartnerWrapper firstPartner = onboardingWrapper.partnersList[0];

                    if(firstPartner.First_Name != null)
                        agentOnboardings.First_Name__c = firstPartner.First_Name;

                    if(firstPartner.Last_Name != null)
                        agentOnboardings.Last_Name__c = firstPartner.Last_Name;

                    if(firstPartner.Nationality != null)
                        agentOnboardings.Nationality__c = firstPartner.Nationality;
                    if(!String.isEmpty(firstPartner.National_Id))
                        agentOnboardings.National_Id__c = firstPartner.National_Id;
                    if(!String.isEmpty(firstPartner.National_Id_Expiry))
                        agentOnboardings.National_Id_Expiry__c = Date.valueOf(firstPartner.National_Id_Expiry);

                    // EID Information - using correct field names from payload
                    if(firstPartner.EID_Number != null)
                        agentOnboardings.ID_Number__c = firstPartner.EID_Number;
                    else if(firstPartner.Emirates_ID != null)
                        agentOnboardings.ID_Number__c = firstPartner.Emirates_ID;

                    if(firstPartner.EID_Expiry_Date != null)
                        agentOnboardings.ID_Expiry_Date__c = firstPartner.EID_Expiry_Date;

                    // Passport Information - using correct field names from payload
                    if(firstPartner.Passport != null)
                        agentOnboardings.Passport__c = firstPartner.Passport;
                    else if(firstPartner.Passport_No != null)
                        agentOnboardings.Passport__c = firstPartner.Passport_No;

                    if(firstPartner.Passport_Exp_Date != null)
                        agentOnboardings.Passport_Exp_Date__c = firstPartner.Passport_Exp_Date;

                    // Visa Information (if available)
                    if(firstPartner.Visa_No != null)
                        agentOnboardings.Visa_No__c = firstPartner.Visa_No;

                    if(firstPartner.Visa_Expiry != null)
                        agentOnboardings.Visa_Expiry__c = firstPartner.Visa_Expiry;

                    // Contact Information
                    if(firstPartner.Phone != null)
                        agentOnboardings.Signatory_Mobile__c = firstPartner.Phone;

                    if(firstPartner.Country_Code != null)
                        agentOnboardings.Signatory_Country_Code__c = firstPartner.Country_Code; // added by Manju

                    if(firstPartner.Signatory_Email != null)
                        agentOnboardings.Signatory_Email__c = firstPartner.Signatory_Email;

                    // RERA Information
                    if(firstPartner.Broker_RERA_Registration_No != null)
                        agentOnboardings.Signatory_RERA_Registration_No__c = firstPartner.Broker_RERA_Registration_No;

                    if(firstPartner.Broker_RERA_Registration_Exp_Date != null)
                        agentOnboardings.Signatory_RERA_Registration_Exp_Date__c = firstPartner.Broker_RERA_Registration_Exp_Date;
                }

                // Handle Ownership Type
                if(onboardingWrapper.Ownership != null) {
                    if(onboardingWrapper.Ownership == 'Sole Proprietary'){
                        agentOnboardings.Sole_Proprietary1__c = true;
                    } else if(onboardingWrapper.Ownership == 'Partnership'){
                        agentOnboardings.Partnership__c = true;
                    }
                }

            }
            else if(recordTypeName == 'Agent Details Update'){
                agentOnboardings.RecordTypeId = recordTypeId;
                if(onboardingWrapper.Agency_Id != null) agentOnboardings.Agency__c = onboardingWrapper.Agency_Id;
                if(onboardingWrapper.Agency_Name != null) agentOnboardings.Agency_Name__c = onboardingWrapper.Agency_Name;
                if(onboardingWrapper.Company_Trade_License_Registration_Type != null) agentOnboardings.Company_Trade_License_Registration_Type__c = onboardingWrapper.Company_Trade_License_Registration_Type;
                if(onboardingWrapper.Trade_License_Number != null) agentOnboardings.Trade_License_Number__c = onboardingWrapper.Trade_License_Number;
                if(onboardingWrapper.Trade_License_Expiry != null) agentOnboardings.Trade_License_Expiry__c = onboardingWrapper.Trade_License_Expiry; // FIXED: Remove Date.valueOf()
                if(onboardingWrapper.Company_Email != null) agentOnboardings.Email__c = onboardingWrapper.Company_Email;
                if(onboardingWrapper.Company_Phone != null) agentOnboardings.Phone__c = onboardingWrapper.Company_Phone;
                if(onboardingWrapper.Property_Consultant != null) agentOnboardings.Preferred_Sales_Person__c = onboardingWrapper.Property_Consultant;
                if(onboardingWrapper.Address != null) agentOnboardings.Address_Line_1__c = onboardingWrapper.Address;
                if(onboardingWrapper.Address_Line2 != null) agentOnboardings.Address_Line_2__c = onboardingWrapper.Address_Line2;
                if(onboardingWrapper.Country != null) agentOnboardings.Country__c = onboardingWrapper.Country;
                if(onboardingWrapper.City != null) agentOnboardings.City__c = onboardingWrapper.City;
                if(onboardingWrapper.PO_Box != null) agentOnboardings.PO_Box__c = onboardingWrapper.PO_Box;
                if(onboardingWrapper.Broker_RERA_Registration_No != null) agentOnboardings.RERA_Number__c = onboardingWrapper.Broker_RERA_Registration_No;
                if(onboardingWrapper.Broker_RERA_Registration_Exp_Date != null) agentOnboardings.RERA_Registration_Exp_Date__c = onboardingWrapper.Broker_RERA_Registration_Exp_Date; // FIXED: Remove Date.valueOf()
                if(onboardingWrapper.TRN_Number != null) agentOnboardings.TRN_No__c = onboardingWrapper.TRN_Number;
                if(onboardingWrapper.Ownership == 'Sole Proprietary'){
                    agentOnboardings.Sole_Proprietary1__c = true;
                } else if(onboardingWrapper.Ownership == 'Partnership'){
                    agentOnboardings.Partnership__c =  true;
                }
            }
            else if(recordTypeName == 'Bank Detail Update'){
                agentOnboardings.RecordTypeId = recordTypeId;
                if(onboardingWrapper.Agency_Id != null) agentOnboardings.Agency__c = onboardingWrapper.Agency_Id;
                if(onboardingWrapper.Bank_Name != null) agentOnboardings.Bank_Name__c = onboardingWrapper.Bank_Name;
                if(onboardingWrapper.Bank_Account_No != null) agentOnboardings.Bank_Account_No__c = onboardingWrapper.Bank_Account_No;
                if(onboardingWrapper.Beneficiary_Name != null) agentOnboardings.Beneficiary_Name__c = onboardingWrapper.Beneficiary_Name;
                if(onboardingWrapper.IBAN_Number != null) agentOnboardings.IBAN_Number__c = onboardingWrapper.IBAN_Number;
                if(onboardingWrapper.Swift_Code != null) agentOnboardings.Swift_Code__c = onboardingWrapper.Swift_Code;
                if(onboardingWrapper.Currency_Code != null) agentOnboardings.Currency__c = onboardingWrapper.Currency_Code;
                if(onboardingWrapper.Bank_Branch_Name != null) agentOnboardings.Bank_Branch_Name__c = onboardingWrapper.Bank_Branch_Name;
                if(onboardingWrapper.Bank_Address != null) agentOnboardings.Bank_Address__c = onboardingWrapper.Bank_Address;
                if(onboardingWrapper.Trade_License_Number != null) agentOnboardings.Trade_License_Number__c = onboardingWrapper.Trade_License_Number;
                if(onboardingWrapper.Agency_Name != null) agentOnboardings.Agency_Name__c = onboardingWrapper.Agency_Name;
                if(onboardingWrapper.Agency_Type != null) agentOnboardings.Agency_Type__c = onboardingWrapper.Agency_Type;
                if(onboardingWrapper.Agency_Sub_Type != null) agentOnboardings.Agency_Sub_Type__c = onboardingWrapper.Agency_Sub_Type;
            }
            else if(recordTypeName == 'Add Employees'){
                agentOnboardings.RecordTypeId = recordTypeId;
                if(onboardingWrapper.Agency_Id != null) agentOnboardings.Agency__c = onboardingWrapper.Agency_Id;
                if(onboardingWrapper.First_Name != null) agentOnboardings.First_Name__c = onboardingWrapper.First_Name;
                if(onboardingWrapper.Last_Name != null) agentOnboardings.Last_Name__c = onboardingWrapper.Last_Name;
                if(onboardingWrapper.Designation != null) agentOnboardings.Role__c = onboardingWrapper.Designation;
                if(onboardingWrapper.Emirates_ID != null) agentOnboardings.ID_Number__c = onboardingWrapper.Emirates_ID;
                if(onboardingWrapper.EID_Expiry_Date != null) agentOnboardings.EID_Expiry_Date__c = onboardingWrapper.EID_Expiry_Date; // FIXED: Remove Date.valueOf()
                if(onboardingWrapper.Nationality != null) agentOnboardings.Nationality__c = onboardingWrapper.Nationality;
                if(onboardingWrapper.Passport_Number != null) agentOnboardings.Passport__c = onboardingWrapper.Passport_Number;
                if(onboardingWrapper.Passport_Expiry_Date != null) agentOnboardings.Passport_Exp_Date__c = onboardingWrapper.Passport_Expiry_Date; // FIXED: Remove Date.valueOf()
                if(onboardingWrapper.Signatory_Mobile != null) agentOnboardings.Signatory_Mobile__c = onboardingWrapper.Signatory_Mobile;
                if(onboardingWrapper.Signatory_Email != null) agentOnboardings.Signatory_Email__c = onboardingWrapper.Signatory_Email;
                if(onboardingWrapper.Broker_RERA_Registration_No != null) agentOnboardings.Signatory_RERA_Registration_No__c = onboardingWrapper.Broker_RERA_Registration_No;
                if(onboardingWrapper.Broker_RERA_Registration_Exp_Date != null) agentOnboardings.Signatory_RERA_Registration_Exp_Date__c = onboardingWrapper.Broker_RERA_Registration_Exp_Date; // FIXED: Remove Date.valueOf()
            }

            try {
                insert agentOnboardings;
                Agency_Onboarding__c agentOnboard = [
                    SELECT Id, Name, RecordType.Name, RecordType_Name__c, Registration_Request_Formula__c,
                    Status__c, CreatedDate, Agency__c, Agency_Name__c,
                    Trade_License_Number__c, Trade_License_Expiry__c, Email__c, Phone__c,
                    Address_Line_1__c, Address_Line_2__c, Country__c,
                    Company_RERA_Registration_Number__c, Company_RERA_Registration_Exp_Date__c,
                    TRN_No__c,
                    First_Name__c, Last_Name__c, Role__c, Nationality__c,
                    EID_Number__c, EID_Expiry_Date__c,
                    Passport__c, Passport_Exp_Date__c,
                    Visa_No__c, Visa_Expiry__c
                    FROM Agency_Onboarding__c
                    WHERE Id = :agentOnboardings.Id LIMIT 1];

                if(agentOnboard != null){
                    if(agentOnboard.RecordType_Name__c == 'Agency Registration' || agentOnboard.RecordType_Name__c == 'Agent Details Update' || agentOnboard.RecordType_Name__c == 'Bank Detail Update'){
                        if(onboardingWrapper.agencyAttachments != null){
                            // FIXED: Handle agencyAttachments as List<Object> instead of List<AttachmentWrapper>
                            List<AttachmentWrapper> attachments = (List<AttachmentWrapper>) onboardingWrapper.agencyAttachments;
                            for(AttachmentWrapper attachment : attachments){
                                String base64Data = attachment.base64;
                                String fileName = attachment.fileName;
                                String documentType = attachment.documentType;

                                AgencyDetailsUpdateHelper.handleAttachments(base64Data, fileName, documentType, agentOnboard.Id);
                            }
                        }
                    }
                    if(onboardingWrapper.partnersList != null && !onboardingWrapper.partnersList.isEmpty()){
                        List<Agency_Partner__c> insertedPartners = AgencyDetailsUpdateHelper.insertMultiplePartners(agentOnboard.Id, onboardingWrapper.partnersList);
                        List<Map<String, String>> insertedPartnersList = new List<Map<String, String>>();
                        for (Agency_Partner__c partner : insertedPartners) {
                            insertedPartnersList.add(new Map<String, String>{
                                'Id' => String.valueOf(partner.Id),
                                'Email' => partner.Email__c
                            });
                        }
                        returnResponse.partnersList = insertedPartnersList;
                    }
                }
                returnResponse.OnboardId = agentOnboard.Id;
                returnResponse.SR_Number = agentOnboard.Registration_Request_Formula__c;
                returnResponse.message = 'Request Processed Successfully for ' + agentOnboard.RecordType.Name;
                returnResponse.statusCode = 200;
                returnResponse.isSuccess = true;
            } catch(DmlException dmlEx) {
                returnResponse.message = 'Request body is empty or invalid: ' + dmlEx.getMessage();
                returnResponse.statusCode = 400;
                returnResponse.isSuccess = false;
            }
            return returnResponse;
        }
    } catch(Exception e) {
        returnResponse.isSuccess = false;
        returnResponse.message = 'Failure: ' + e.getMessage();
        returnResponse.statusCode = 400;
        Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
    }
    return returnResponse;
}

    // Method to handle uploaded documents for Individual and Corporate Agency Onboarding registration and Agency_Partners as well.
    public static ResponseResults uploadFiles() {
        ResponseResults returnResponse = new ResponseResults();
        RestRequest req = RestContext.request;
        String requestBodyStr = req.requestBody.toString();
        AttachmentWrapper attachment;
        try {
            attachment = (AttachmentWrapper) System.JSON.deserialize(requestBodyStr, AttachmentWrapper.class);

            if (attachment == null || String.isBlank(attachment.recordId)) {
                throw new IllegalArgumentException('Invalid request: Attachment or recordId is missing.');
            }
            AgencyDetailsUpdateHelper.handleAttachments(attachment.base64, attachment.fileName, attachment.documentType, attachment.recordId);

            try {
                Id recordId = Id.valueOf(attachment.recordId);
                String objectApiName = recordId.getSObjectType().getDescribe().getName();

                if(objectApiName == 'Agency_Onboarding__c'){
                    List<Agency_Onboarding__c> agentOnboard = [SELECT Id, Name FROM Agency_Onboarding__c WHERE Id = :attachment.recordId LIMIT 1];
                    List<Task> relatedTasks = [SELECT Id,Status FROM Task WHERE Subject = 'Agent Profile Review'  AND Status != 'Open' AND WhatId = :attachment.recordId LIMIT 1];
                    if(!relatedTasks.isEmpty()){
                        relatedTasks[0].Status = 'Open';
                        update relatedTasks[0];
                    }

                    if (!agentOnboard.isEmpty()) {

                        returnResponse.OnboardId = agentOnboard[0].Id;
                        returnResponse.SR_Number = agentOnboard[0].Name;
                    } else {
                        throw new IllegalArgumentException('No Agency_Onboarding record found with Id: ' + attachment.recordId);
                    }
                } else if(objectApiName == 'Agency_Partner__c'){
                    List<Agency_Partner__c> partner = [SELECT Id, Name, Email__c FROM Agency_Partner__c WHERE Id = :attachment.recordId LIMIT 1];

                    if(!partner.isEmpty()){
                        returnResponse.OnboardId = partner[0].Id;
                        returnResponse.SR_Number = partner[0].Name;
                    } else {
                        throw new IllegalArgumentException('No Agency_Partner record found with Id: ' + attachment.recordId);
                    }
                } else if(objectApiName == 'Sales_Booking__c'){
                    List<Sales_Booking__c> salesbooking = [SELECT Id, Name FROM Sales_Booking__c WHERE Id = :attachment.recordId LIMIT 1];

                    if(!salesbooking.isEmpty()){
                        returnResponse.SalesBookingId = salesbooking[0].Id;
                    } else {
                        throw new IllegalArgumentException('No Sales_Booking record found with Id: ' + attachment.recordId);
                    }
                } else {
                    throw new IllegalArgumentException('Unsupported object type: ' + objectApiName);
                }
            } catch (Exception e) {
                throw new IllegalArgumentException('Invalid recordId format: ' + e.getMessage());
            }

            returnResponse.message = 'Attachments are Processed Successfully';
            returnResponse.statusCode = 200;
            returnResponse.isSuccess = true;
        } catch(Exception e) {
            returnResponse.isSuccess = false;
            returnResponse.message = 'Failure: ' + e.getMessage();
            returnResponse.statusCode = 400;
            Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
        }
        return returnResponse;
    }

    // Method to get all Agency Onboarding requests except Agency Registrations.
    public static ResponseWrapper getAgencyOnbaording(Integer pageNum, Integer limitToPage) {
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<AgentServiceRequestWrapper> listData = new List<AgentServiceRequestWrapper>();

        RestRequest req = RestContext.request;
        String email = req.params.get('email');
        String role = req.params.get('role');

        try {
            if(pageNum == null || pageNum <= 0) {
            }
            if(limitToPage == null || limitToPage <= 0) {
                limitToPage = 30;
            }

            Integer offsetNum = (pageNum - 1) * limitToPage;

            String baseQueryCondition = 'Status__c IN (\'Under Approval\', \'Approved\', \'Rejected\') ' +
                'AND RecordType_Name__c != \'Agency Registration\' ';

            List<String> additionalFilters = new List<String>();
            if (!String.isBlank(email)) {
                additionalFilters.add('Agency__r.Email__c = :email');
            }
            if (!String.isBlank(role)) {
                additionalFilters.add('Agency__r.Role__c = :role');
            }

            if (!additionalFilters.isEmpty()) {
                String filterString = String.join(additionalFilters, ' OR ');
                baseQueryCondition += ' AND (' + filterString + ')';
            }

            String countQuery = 'SELECT COUNT() FROM Agency_Onboarding__c WHERE ' + baseQueryCondition;
            Integer totalRecords = Database.countQuery(countQuery);
            returnResponse.TotalRecords = totalRecords;

            String query = 'SELECT Id, Agency__c, Name, Registration_Request_Formula__c, RecordType_Name__c, Status__c, CreatedDate ' +
                'FROM Agency_Onboarding__c ' +
                'WHERE ' + baseQueryCondition +
                ' ORDER BY CreatedDate DESC ' +
                'LIMIT :limitToPage OFFSET :offsetNum';

            List<Agency_Onboarding__c> agentOnboardingList = Database.query(query);

            if(!agentOnboardingList.isEmpty()) {
                for(Agency_Onboarding__c onboarding : agentOnboardingList) {
                    AgentServiceRequestWrapper onBoardWrapper = new AgentServiceRequestWrapper();
                    onBoardWrapper.AgentOnboarding_Id = onboarding.Id;
                    onBoardWrapper.Company_Id = onboarding.Agency__c;
                    onBoardWrapper.Name = onboarding.Registration_Request_Formula__c;
                    onBoardWrapper.RequestType = onboarding.RecordType_Name__c;
                    onBoardWrapper.Status = onboarding.Status__c;
                    onBoardWrapper.Created_Date = onboarding.CreatedDate;
                    listData.add(onBoardWrapper);
                }
            }

            Integer totalPages = (Integer)Math.ceil((Decimal)totalRecords / limitToPage);

            if(!listData.isEmpty()) {
                returnResponse.setSuccessResponse(listData, 'Success', pageNum, limitToPage, totalPages, totalRecords);
            } else {
                returnResponse.setSuccessResponse(new List<AgentServiceRequestWrapper>(), 'No records found', pageNum, limitToPage, totalPages, totalRecords);
            }

        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }

        return returnResponse;
    }

    // Method to return the status of agency onboarding records on the basis of emails
    public static ResponseWrapper getAgencyOnboardingByEmail() {
        ResponseWrapper returnResponse = new ResponseWrapper();
        RestRequest req = RestContext.request;
        String email = req.params.get('email');

        if (String.isBlank(email)) {
            returnResponse.isSuccess = false;
            returnResponse.message = 'Failure: Missing required parameter: email';
            returnResponse.statusCode = 400;
            returnResponse.TotalRecords = 0;
            return returnResponse;
        }

        try {
            List<Agency_Onboarding__c> records = [
                SELECT Id, Email__c, Status__c, Agency__c, Role__c
                FROM Agency_Onboarding__c
                WHERE Email__c = :email
                ORDER BY CreatedDate DESC
            ];

            List<SimpleAgencyData> simpleDataList = new List<SimpleAgencyData>();

            for (Agency_Onboarding__c rec : records) {
                SimpleAgencyData simpleData = new SimpleAgencyData();
                simpleData.email = rec.Email__c;
                simpleData.status = rec.Status__c;
                simpleData.agencyId = rec.Agency__c;
                simpleData.role = rec.Role__c;

                simpleDataList.add(simpleData);
            }

            if (!simpleDataList.isEmpty()) {
                returnResponse.setSimpleSuccessResponse(simpleDataList, 'Success', simpleDataList.size());
            } else {
                returnResponse.setSimpleSuccessResponse(new List<SimpleAgencyData>(), 'No records found', 0);
            }
        } catch (Exception e) {
            returnResponse.isSuccess = false;
            returnResponse.message = 'Failure: ' + e.getMessage();
            returnResponse.statusCode = 400;
            returnResponse.TotalRecords = 0;
        }

        return returnResponse;
    }
    //Method to get Role and status by email-amar mishra
   public static ResponseWrapper getRoleAndStatusByEmail() {
        ResponseWrapper returnResponse = new ResponseWrapper();
        RestRequest req = RestContext.request;
        String email = req.params.get('email');

        if (String.isBlank(email)) {
            returnResponse.isSuccess = false;
            returnResponse.message = 'Failure: Missing required parameter: email';
            returnResponse.statusCode = 400;
            returnResponse.TotalRecords = 0;
            return returnResponse;
        }

        try {
            List<Agency_Onboarding__c> records = [
                SELECT Id, Agency_Name__c, Agency__c, Status__c, Role__c, Agency_Type__c, Email__c, Signatory_Email__c,First_Name__c,Last_Name__c,
                    (SELECT Id, Documents_Required__c, Status
                        FROM Tasks
                        WHERE Subject LIKE '%Agent Profile Review%'
                        ORDER BY CreatedDate DESC)
                FROM Agency_Onboarding__c
                WHERE Email__c = :email OR Signatory_Email__c = :email
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            if (records.isEmpty()) {
                returnResponse.isSuccess = false;
                returnResponse.message = 'No agency onboarding record found for the given email';
                returnResponse.statusCode = 404;
                returnResponse.TotalRecords = 0;
                return returnResponse;
            }

            Agency_Onboarding__c record = records[0];
                SimpleAgencyData simpleData = new SimpleAgencyData();
                simpleData.firstName = record.First_Name__c;
                simpleData.lastName = record.Last_Name__c;
                simpleData.email = email;
                simpleData.status = record.Tasks.size() > 0 ? record.Tasks[0].Status : record.Status__c;
                //below 2 lines modified by debayan 24 07
                simpleData.role = record.Role__c;

                simpleData.agencyId = record.Agency__c;
                simpleData.agencyName = record.Agency_Name__c;
            if (record.Tasks.size() > 0) {
                String documentsRequiredString = record.Tasks[0].Documents_Required__c;
                simpleData.DocumentsRequired = !String.isEmpty(documentsRequiredString) ? new List<String>(documentsRequiredString.split(';')) : new List<String>();
            }
            List<SimpleAgencyData> simpleDataList = new List<SimpleAgencyData>{simpleData};


                //returnResponse.data = simpleDataList;
                returnResponse.simpleAgencyData = simpleDataList;
                returnResponse.isSuccess = true;
                returnResponse.message = 'Success';
                returnResponse.statusCode = 200;
                returnResponse.TotalRecords = 1;

            } catch (Exception e) {
                returnResponse.isSuccess = false;
                returnResponse.message = 'Failure: ' + e.getMessage();
                returnResponse.statusCode = 500;
                returnResponse.TotalRecords = 0;
            }

            return returnResponse;
    }
    //end of the changes
    // Get All Agency Onboarding Request Records
    public static ResponseWrapper getAllServiceRequest() {
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<AgencyInfoWrapper> agencylist = new List<AgencyInfoWrapper>();
        List<AgencyBankInfoWrapper> bankList = new List<AgencyBankInfoWrapper>();
        List<AgencyEmployeeWrapper> employeeList = new List<AgencyEmployeeWrapper>();
        List<AgencyRegistrationWrapper> agencyRegistrationList = new List<AgencyRegistrationWrapper>();

        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');
        String email = req.params.get('email');
        String role = req.params.get('role');

        try {
            // Build the base query
            String query = 'SELECT Id, Name, Agency_Type__c, Agency_Sub_Type__c, Agency_Name__c, First_Name__c, Last_Name__c, '
                + 'ID_Expiry_Date__c, Passport__c, Passport_Exp_Date__c, Country1__c, Country_Code__c, Phone__c, Email__c, '
                + 'Address_Line_1__c, Signatory_Email__c, Visa_No__c, Visa_Expiry__c, Bank_Name__c, Bank_Account_No__c, Status__c, '
                + 'Beneficiary_Name__c, IBAN_Number__c, Swift_Code__c, Currency__c, Sole_Proprietary1__c, Bank_Branch_Name__c, '
                + 'Bank_Address__c, Broker_RERA_Registration_No__c, Broker_RERA_Registration_Exp_Date__c, City__c, Partnership__c, '
                + 'Company_Trade_License_Registration_Type__c, Trade_License_Number__c, Trade_License_Expiry__c, Agency__c, CreatedDate, '
                + 'Sales_Consultant_Name__c, Preferred_Sales_Person__c, Address_Line_2__c, Country__c, PO_Box__c, TRN__c, TRN_No__c, EID_Number__c, RecordType_Name__c, '
                + 'EID_Expiry_Date__c, Signatory_Mobile__c, Signatory_RERA_Registration_No__c, Signatory_RERA_Registration_Exp_Date__c, RERA_Number__c, '
                + 'RERA_Registration_Exp_Date__c, Company_RERA_Registration_Number__c, Company_RERA_Registration_Exp_Date__c, Role__c, '
            	+ 'Nationality__c, ID_Number__c FROM Agency_Onboarding__c';

            // Add filters
            List<String> whereConditions = new List<String>();

            if (!String.isEmpty(recordId)) {
                whereConditions.add('Id = :recordId');
            }

            // Add email and role filters if provided
            List<String> agencyFilters = new List<String>();
            if (!String.isBlank(email)) {
                agencyFilters.add('Agency__r.Email__c = :email');
            }
            if (!String.isBlank(role)) {
                agencyFilters.add('Agency__r.Role__c = :role');
            }

            // Combine agency filters if any exist
            if (!agencyFilters.isEmpty()) {
                String agencyFilterString = String.join(agencyFilters, ' OR ');
                whereConditions.add('(' + agencyFilterString + ')');
            }

            // Add WHERE clause if there are conditions
            if (!whereConditions.isEmpty()) {
                query += ' WHERE ' + String.join(whereConditions, ' AND ');
            }

            List<Agency_Onboarding__c> agentOnboardingList = Database.query(query);

            if (!agentOnboardingList.isEmpty()) {
                for (Agency_Onboarding__c agent : agentOnboardingList) {
                    if (agent.RecordType_Name__c == 'Agent Details Update') {
                        AgencyInfoWrapper agencyInfo = new AgencyInfoWrapper();
                        agencyInfo.AgentOnboarding_Id = agent.Id;
                        agencyInfo.Name = agent.Name;
                        agencyInfo.RequestType = agent.RecordType_Name__c;
                        agencyInfo.Status = agent.Status__c;
                        agencyInfo.Created_Date = agent.CreatedDate;
                        agencyInfo.Agency_Id = agent.Agency__c;
                        agencyInfo.Agency_Name = agent.Agency_Name__c;
                        agencyInfo.Trade_License_Number = agent.Trade_License_Number__c;
                        agencyInfo.Trade_License_Expiry = String.valueOf(agent.Trade_License_Expiry__c);
                        agencyInfo.Company_Email = agent.Email__c;
                        agencyInfo.Phone = agent.Phone__c;
                        agencyInfo.Address = agent.Address_Line_1__c;
                        agencyInfo.Address_Line = agent.Address_Line_2__c;
                        agencyInfo.Country = agent.Country__c;
                        agencyInfo.Broker_RERA_Registration_No = agent.RERA_Number__c;
                        agencyInfo.Broker_RERA_Registration_Exp_Date = String.valueOf(agent.RERA_Registration_Exp_Date__c);
                        agencyInfo.TRN_No = agent.TRN_No__c;
                        agencyInfo.Ownership = agent.Sole_Proprietary1__c ? 'Sole Property' : agent.Partnership__c ? 'Partnership' : '';
                        agencyInfo.Emirates = agent.City__c;
                        agencyInfo.Property_Consultant_Name = agent.Preferred_Sales_Person__c; //added by Debayan 20/08/2025
                        agencyInfo.PO_Box = agent.PO_Box__c;
                        agencylist.add(agencyInfo);
                    } else if (agent.RecordType_Name__c == 'Bank Detail Update') {
                        AgencyBankInfoWrapper bankInfo = new AgencyBankInfoWrapper();
                        bankInfo.AgentOnboarding_Id = agent.Id;
                        bankInfo.Name = agent.Name;
                        bankInfo.RequestType = agent.RecordType_Name__c;
                        bankInfo.Status = agent.Status__c;
                        bankInfo.Created_Date = agent.CreatedDate;
                        bankInfo.Agency_Id = agent.Agency__c;
                        bankInfo.Bank_Account_No = agent.Bank_Account_No__c;
                        bankInfo.Bank_Address = agent.Bank_Address__c;
                        bankInfo.Bank_Name = agent.Bank_Name__c;
                        bankInfo.Bank_Branch_Name = agent.Bank_Branch_Name__c;
                        bankInfo.Beneficiary_Name = agent.Beneficiary_Name__c;
                        bankInfo.IBAN_Number = agent.IBAN_Number__c;
                        bankInfo.Swift_Code = agent.Swift_Code__c;
                        bankInfo.Currency_Code = agent.Currency__c;
                        bankList.add(bankInfo);
                    } else if (agent.RecordType_Name__c == 'Agency Registration') {
                        AgencyRegistrationWrapper registrationInfo = new AgencyRegistrationWrapper();
                        registrationInfo.AgentOnboarding_Id = agent.Id;
                        registrationInfo.Name = agent.Name;
                        registrationInfo.RequestType = agent.RecordType_Name__c;
                        registrationInfo.Status = agent.Status__c;
                        registrationInfo.Created_Date = agent.CreatedDate;
                        registrationInfo.Agency_Id = agent.Agency__c;
                        registrationInfo.Agency_Name = agent.Agency_Name__c;
                        registrationInfo.Trade_License_Number = agent.Trade_License_Number__c;
                        registrationInfo.Trade_License_Expiry = String.valueOf(agent.Trade_License_Expiry__c);
                        registrationInfo.Company_Email = agent.Email__c;
                        registrationInfo.Phone = agent.Phone__c;
                        registrationInfo.Address = agent.Address_Line_1__c;
                        registrationInfo.Address_Line = agent.Address_Line_2__c;
                        registrationInfo.Country = agent.Country__c;
                        registrationInfo.Company_RERA_Registration_No = agent.Company_RERA_Registration_Number__c;
                        registrationInfo.Company_RERA_Registration_Exp_Date = agent.Company_RERA_Registration_Exp_Date__c != null ? String.valueOf(agent.Company_RERA_Registration_Exp_Date__c) : null;
                        registrationInfo.TRN_No = agent.TRN_No__c;
                        registrationInfo.First_Name = agent.First_Name__c;
                        registrationInfo.Last_Name = agent.Last_Name__c;
                        registrationInfo.Designation = agent.Role__c; 
                        registrationInfo.Nationality = agent.Nationality__c;
                        registrationInfo.EID_Number = agent.EID_Number__c;
                        registrationInfo.EID_Expiry_Date = agent.EID_Expiry_Date__c != null ? String.valueOf(agent.EID_Expiry_Date__c) : null;
                        registrationInfo.Passport = agent.Passport__c;
                        registrationInfo.Passport_Exp_Date = agent.Passport_Exp_Date__c != null ? String.valueOf(agent.Passport_Exp_Date__c) : null;
                        registrationInfo.Visa_No = agent.Visa_No__c;
                        registrationInfo.Visa_Expiry = agent.Visa_Expiry__c != null ? String.valueOf(agent.Visa_Expiry__c) : null;

                        agencyRegistrationList.add(registrationInfo);
                    } else if (agent.RecordType_Name__c == 'Add Employees') {
                        AgencyEmployeeWrapper employeeInfo = new AgencyEmployeeWrapper();
                        employeeInfo.AgentOnboarding_Id = agent.Id;
                        employeeInfo.Name = agent.Name;
                        employeeInfo.RequestType = agent.RecordType_Name__c;
                        employeeInfo.Status = agent.Status__c;
                        employeeInfo.Created_Date = agent.CreatedDate;
                        employeeInfo.Agency_Id = agent.Agency__c;
                        employeeInfo.Agency_EmpId = agent.Id;
                        employeeInfo.First_Name = agent.First_Name__c;
                        employeeInfo.Last_Name = agent.Last_Name__c;
                        employeeInfo.EID_Number = agent.ID_Number__c;
                        employeeInfo.EID_Expiry_Date = String.valueOf(agent.EID_Expiry_Date__c);
                        employeeInfo.Passport_Number = agent.Passport__c;
                        employeeInfo.Passport_Expiry_Date = String.valueOf(agent.Passport_Exp_Date__c);
                        employeeInfo.Signatory_Mobile = agent.Signatory_Mobile__c;
                        employeeInfo.Signatory_Email = agent.Signatory_Email__c;
                        employeeInfo.Broker_RERA_Registration_No = agent.Signatory_RERA_Registration_No__c;
                        employeeInfo.Broker_RERA_Registration_Exp_Date = String.valueOf(agent.Signatory_RERA_Registration_Exp_Date__c);
                        employeeList.add(employeeInfo);
                    }
                }
            }

            if (!agencylist.isEmpty()) {
                returnResponse.setSuccessResponse(agencylist, 'Success');
            } else if (!bankList.isEmpty()) {
                returnResponse.setSuccessResponse(bankList, 'Success');
            } else if (!agencyRegistrationList.isEmpty()) {
                returnResponse.setSuccessResponse(agencyRegistrationList, 'Success');
            } else if (!employeeList.isEmpty()) {
                returnResponse.setSuccessResponse(employeeList, 'Success');
            } else {
                returnResponse.setSuccessResponse(new List<Object>(), 'No records found');
            }
        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }

        return returnResponse;
    }

    public static ResponseWrapper getAgency(Integer pageNum, Integer limitToPage) {
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<AgencyInfoWrapper> listData = new List<AgencyInfoWrapper>();
        List<String> whereConditions = new List<String>();
        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');
        String role = req.params.get('role');
        String email = req.params.get('email');
        String query;
        Integer totalPages;

        try {
            if (!String.isEmpty(role)) whereConditions.add('Role__c = :role');
            if (!String.isEmpty(email)) whereConditions.add('(Company_Email__c = :email OR Email__c = :email)');
            if (!String.isEmpty(recordId)) whereConditions.add('Id = :recordId');

            // Combine WHERE clauses
            String whereClause = '';
            if (!whereConditions.isEmpty()){
                whereClause = ' WHERE ' + String.join(whereConditions, ' AND ');
            }
            String countQuery = 'SELECT COUNT() FROM Agency__c' + whereClause;
            Integer totalRecords = Database.countQuery(countQuery);

            query = 'SELECT Id, Name, Trade_License_Number__c, Country__c, Country_of_Registration__c, City1__c,Trade_License_Expiry__c, Company_Email__c, Phone_Number__c, Total_No_Sales_Booking__c, '
                + 'Address_Line_1__c, Address_Line_2__c, Country1__c, Country_Code__c,RERA_Number__c, RERA_License_Expiry__c, TRN__c, Company_Trade_License_Registration_Type__c, '
                + 'Sole_Proprietary__c, Partnership__c, Sales_Representative__c, Cities__c, Company_Name__c, Bank_Name__c, Bank_Account_Number__c, PO_Box__c, Sum_of_Selling_Price_AED__c, '
                + 'Beneficiary_Name__c, IBAN_Number__c, Swift_Code__c, Currency__c, Bank_Branch_Name__c, Bank_Address__c, Commission__c, Company_Phone__c, Role__c '
                + ' FROM Agency__c ' + whereClause;

            // Added Pagination Only If limitToPage is Provided
            if(limitToPage != null){
                Integer offsetValue = (pageNum - 1) * limitToPage;
                query += ' ORDER BY CreatedDate DESC LIMIT ' + String.valueOf(limitToPage) + ' OFFSET ' + String.valueOf(offsetValue);
            } else {
                query += ' ORDER BY CreatedDate DESC';
            }

            List<Agency__c> agencyList = Database.query(query);
            if (agencyList.isEmpty()){
                returnResponse.isSuccess = false;
                returnResponse.message = 'No matching Agency found for the provided role or email.';
                returnResponse.statusCode = 400;
                return returnResponse;
            }
            returnResponse.TotalRecords = agencyList.size();

            for (Agency__c ag : agencyList){
                AgencyInfoWrapper agency = new AgencyInfoWrapper();
                agency.Agency_Id = ag.Id;
                agency.Agency_Name = ag.Name;
                agency.Type = ag.Company_Trade_License_Registration_Type__c;
                agency.Trade_License_Number = ag.Trade_License_Number__c;
                agency.Trade_License_Expiry = ag.Trade_License_Expiry__c != null ? String.valueOf(ag.Trade_License_Expiry__c) : '';
                agency.Company_Email = ag.Company_Email__c;
                agency.Phone = ag.Company_Phone__c;
                agency.Address = ag.Address_Line_1__c;
                agency.Address_Line = ag.Address_Line_2__c;
                agency.Country = ag.Country1__c;
                agency.Country_code = ag.Country_Code__c;
                agency.Broker_RERA_Registration_No = ag.RERA_Number__c;
                agency.Broker_RERA_Registration_Exp_Date = ag.RERA_License_Expiry__c != null ? String.valueOf(ag.RERA_License_Expiry__c) : '';
                agency.TRN_No = ag.TRN__c;
                agency.Ownership = ag.Sole_Proprietary__c != null && ag.Sole_Proprietary__c ? 'Sole Proprietary' : (ag.Partnership__c != null && ag.Partnership__c ? 'Partnership' : '');
                agency.Emirates = ag.Cities__c;
                agency.Property_Consultant_Name = ag.Sales_Representative__c;
                agency.Company_Trade_License_Registration_Type = ag.Company_Trade_License_Registration_Type__c;
                agency.PO_Box = ag.PO_Box__c;
                agency.No_of_Bookings = ag.Total_No_Sales_Booking__c;
                agency.Total_Price = ag.Sum_of_Selling_Price_AED__c;
                agency.Profile_Name = ag.Role__c;
                agency.Total_Commission = ag.Commission__c;

                listData.add(agency);
            }
            if(!listData.isEmpty()){
                if (limitToPage != null && pageNum != null) {
                    totalPages = (Integer)Math.ceil((Decimal)totalRecords / limitToPage);
                    returnResponse.setSuccessResponse(listData, 'Success', pageNum, limitToPage, totalPages, totalRecords);
                } else {
                    returnResponse.setSuccessResponse(listData, 'Success');
                }
            }
        } catch (Exception e){
            returnResponse.setErrorResponse(e);
        }
        return returnResponse;
    }

    public static ResponseWrapper getAgencyBankDetails() {
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<AgencyBankInfoWrapper> listData = new List<AgencyBankInfoWrapper>();
        List<String> whereConditions = new List<String>();
        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');
        String role = req.params.get('role');
        String email = req.params.get('email');
        String query;

        try {
            if (!String.isEmpty(role)) whereConditions.add('Role__c = :role');
            if (!String.isEmpty(email)) whereConditions.add('(Company_Email__c = :email OR Email__c = :email)');
            if (!String.isEmpty(recordId)) whereConditions.add('Id = :recordId');
            String whereClause = '';
            if (!whereConditions.isEmpty()){
                whereClause = ' WHERE ' + String.join(whereConditions, ' AND ');
            }
            String countQuery = 'SELECT COUNT() FROM Agency__c' + whereClause;
            Integer totalRecords = Database.countQuery(countQuery);

            query = 'SELECT Id, Bank_Account_Number__c, Bank_Address__c, Bank_Branch_Name__c, Bank_Name__c, Bank_Currency__c,Beneficiary_Name__c, '
                + 'Currency__c, IBAN_Number__c, Swift_Code__c, Trade_License_Number__c, Email__c FROM Agency__c ' + whereClause;

            List<Agency__c> agencyBankDetailsList = Database.query(query);
            returnResponse.TotalRecords = agencyBankDetailsList.size();

            for(Agency__c ag: agencyBankDetailsList){
                AgencyBankInfoWrapper agency = new AgencyBankInfoWrapper();
                agency.Agency_Id = ag.Id;
                agency.Bank_Name = ag.Bank_Name__c != null ? String.valueOf(ag.Bank_Name__c) : '';
                agency.Bank_Account_No = ag.Bank_Account_Number__c;
                agency.Beneficiary_Name = ag.Beneficiary_Name__c;
                agency.IBAN_Number = ag.IBAN_Number__c;
                agency.Swift_Code = ag.Swift_Code__c;
                agency.Currency_Code = ag.Bank_Currency__c;
                agency.Bank_Branch_Name = ag.Bank_Branch_Name__c;
                agency.Bank_Address = ag.Bank_Address__c;
                agency.Company_Email = ag.Email__c;
                agency.Trade_License_Number = ag.Trade_License_Number__c;
                listData.add(agency);
            }
            if(!listData.isEmpty()) returnResponse.setSuccessResponse(listData, 'Success');
        } catch (Exception e){
            returnResponse.setErrorResponse(e);
        }
        return returnResponse;
    }

    public static ResponseWrapper getAgencyDocuments() {
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<AgencyDocumentWrapper> listData = new List<AgencyDocumentWrapper>();
        RestRequest req = RestContext.request;
        String recordId = req.params.get('id');
        String agencyId = req.params.get('agency_id');
        String role = req.params.get('role');
        String email = req.params.get('email');


        try {
            // Build filters for Agency__c based on role, email, and recordId
            List<String> whereConditions = new List<String>();
            if (!String.isEmpty(role)) whereConditions.add('Role__c = :role');
            if (!String.isEmpty(email)) whereConditions.add('(Company_Email__c = :email OR Email__c = :email)');
            if (!String.isEmpty(recordId)) whereConditions.add('Id = :recordId');
            if(!String.isEmpty(agencyId)) whereConditions.add('Id = :agencyId');

            String whereClause = '';
            if (!whereConditions.isEmpty()) {
                whereClause = ' WHERE ' + String.join(whereConditions, ' AND ');
            }

            // Querying filtered agencies
            List<Agency__c> filteredAgencies = Database.query('SELECT Id, Name FROM Agency__c' + whereClause);
            if (filteredAgencies.isEmpty()) {
                returnResponse.isSuccess = true;
                returnResponse.message = 'No matching agencies found.';
                returnResponse.statusCode = 200;
                returnResponse.TotalRecords = 0;
                returnResponse.agencyDocuments = listData;
                return returnResponse;
            }

            Set<Id> agencyIds = new Set<Id>();
            for (Agency__c ag : filteredAgencies) {
                agencyIds.add(ag.Id);
            }

            // Querying ContentDocumentLink for filtered agencies only
            List<ContentDocumentLink> documentLinks = [SELECT ContentDocumentId, LinkedEntityId
                                                    FROM ContentDocumentLink
                                                    WHERE LinkedEntityId IN :agencyIds];

            if (documentLinks.isEmpty()) {
                returnResponse.isSuccess = true;
                returnResponse.message = 'No documents found.';
                returnResponse.statusCode = 200;
                returnResponse.TotalRecords = 0;
                returnResponse.agencyDocuments = listData;
                return returnResponse;
            }

            // Mapping LinkedEntityId to ContentDocumentIds
            Map<Id, List<Id>> agencyToDocumentMap = new Map<Id, List<Id>>();
            for (ContentDocumentLink link : documentLinks) {
                if (!agencyToDocumentMap.containsKey(link.LinkedEntityId)) {
                    agencyToDocumentMap.put(link.LinkedEntityId, new List<Id>());
                }
                agencyToDocumentMap.get(link.LinkedEntityId).add(link.ContentDocumentId);
            }

            // Querying ContentVersions for all documents
            List<Id> allDocumentIds = new List<Id>();
            for (List<Id> docIds : agencyToDocumentMap.values()) {
                allDocumentIds.addAll(docIds);
            }

            List<ContentVersion> versions = [SELECT Id, Title, FileType, ContentDocumentId, ContentSize, ContentUrl
                                            FROM ContentVersion
                                            WHERE ContentDocumentId IN :allDocumentIds AND IsLatest = true];

            String baseUrl = System.URL.getOrgDomainUrl().toExternalForm();

            // Mapping agency Id to Agency__c for name lookup
            Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>(filteredAgencies);

            for (ContentVersion version : versions) {
                for (Id agId : agencyToDocumentMap.keySet()) {
                    if (agencyToDocumentMap.get(agId).contains(version.ContentDocumentId)) {
                        Agency__c agency = agencyMap.get(agId);
                        AgencyDocumentWrapper doc = new AgencyDocumentWrapper();
                        doc.Document_Id = version.ContentDocumentId;
                        doc.Document_Name = version.Title;
                        doc.Document_Type = version.FileType;
                        doc.Size_in_Bytes = version.ContentSize;
                        doc.Agency_Id = agency.Id;
                        doc.Agency_Name = agency.Name;
                        doc.Document_URL = baseUrl + '/sfc/servlet.shepherd/document/download/' + version.ContentDocumentId;
                        listData.add(doc);
                    }
                }
            }

            if (!listData.isEmpty()) {
                returnResponse.setSuccessResponse(listData, 'Success');
            }
        } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }

        return returnResponse;
    }

    public static ResponseWrapper getAgencyEmployee() {
        ResponseWrapper returnResponse = new ResponseWrapper();
        List<AgencyEmployeeWrapper> listData = new List<AgencyEmployeeWrapper>();
        RestRequest req = RestContext.request;

        String agencyId = req.params.get('agencyId'); // Accepting Agency Id from query param
        String signatoryEmail = req.params.get('Signatory_Email');

        try {
            String query = 'SELECT Id, First_Name__c, Last_Name__c, EID_Number__c, EID_Expiry_Date__c, Passport__c, ' +
                        'Passport_Expiry_Date__c, Signatory_Mobile__c, Mobile_Number__c, Signatory_Email__c, Signatory_RERA_Number__c, ' +
                        'RERA_License_Expiry__c, Agent__c FROM Agency_Employee__c';

            List<String> filters = new List<String>();
            if (!String.isBlank(agencyId)) {
                filters.add('Agent__c = :agencyId');
            }
            if(!String.isBlank(signatoryEmail)){
                filters.add('Signatory_Email__c = :signatoryEmail');
            }
            if (!filters.isEmpty()) {
                query += ' WHERE ' + String.join(filters, ' AND ');
            }

            List<Agency_Employee__c> agencyEmployeeList = Database.query(query);
            returnResponse.TotalRecords = agencyEmployeeList.size();

            for (Agency_Employee__c ag : agencyEmployeeList) {
                AgencyEmployeeWrapper employee = new AgencyEmployeeWrapper();
                employee.Agency_Id = ag.Agent__c;
                employee.Agency_EmpId = ag.Id;
                employee.First_Name = ag.First_Name__c;
                employee.Last_Name = ag.Last_Name__c;
                employee.EID_Number = ag.EID_Number__c;
                employee.EID_Expiry_Date = ag.EID_Expiry_Date__c != null ? String.valueOf(ag.EID_Expiry_Date__c) : '';
                employee.Passport_Number = ag.Passport__c;
                employee.Passport_Expiry_Date = ag.Passport_Expiry_Date__c != null ? String.valueOf(ag.Passport_Expiry_Date__c) : '';
                employee.Signatory_Mobile = ag.Signatory_Mobile__c;
                employee.Signatory_Email = ag.Signatory_Email__c;
                employee.Broker_RERA_Registration_No = ag.Signatory_RERA_Number__c;
                employee.Broker_RERA_Registration_Exp_Date = ag.RERA_License_Expiry__c != null ? String.valueOf(ag.RERA_License_Expiry__c) : '';
                listData.add(employee);
            }

            if (!listData.isEmpty()) {
                returnResponse.setSuccessResponse(listData, 'Success');
            } else {
                returnResponse.setSuccessResponse(new List<AgencyEmployeeWrapper>(), 'No records found');
            }

            } catch (Exception e) {
            returnResponse.setErrorResponse(e);
        }
        return returnResponse;
    }

    // Method to determine the RecordTypeId based on requestType
    public static Id getRecordTypeId(String requestType) {
        Map<String, Id> recordTypeMap = new Map<String, Id>();

        for(RecordType rt : [SELECT Id, Name FROM RecordType WHERE SObjectType = 'Agency_Onboarding__c']){
            recordTypeMap.put(rt.Name, rt.Id);
        }
        String recordTypeName = getRecordTypeName(requestType);
        return recordTypeMap.get(recordTypeName);
    }

    // Method to determine the RecordTypeName based on requestType
    public static String getRecordTypeName(String requestType) {
        if(requestType == 'agencyRegistration'){
            return 'Agency Registration';
        } else if(requestType == 'updateCompany' || requestType == 'updateCompanyDocument' || requestType == 'getCompanyDetails'){
            return 'Agent Details Update';
        } else if(requestType == 'updateBank' || requestType == 'updateBankDocument' || requestType == 'getBankDetails'){
            return 'Bank Detail Update';
        } else if(requestType == 'updateAgentDetail' || requestType == 'getAgentDetail'){
            return 'Agent Details Update';
        }
        return '';
    }

    //Added by Sujata
    global static ResponseWrapper getAgencyDocumentBlob() {
        ResponseWrapper response = new ResponseWrapper();

        // Get documentId from request parameters
        String documentId = RestContext.request.params.get('documentId');
        if (String.isBlank(documentId)) {
            response.isSuccess = false;
            response.statusCode = 400;
            response.message = 'Missing required parameter: documentId';
            return response;
        }

        try {
            // Query ContentVersion by Id (VersionData contains the file binary)
            ContentVersion cv = [
                SELECT Id, Title, FileType, VersionData
                FROM ContentVersion
                WHERE ContentDocumentId  = :documentId ORDER BY VersionNumber DESC
                LIMIT 1
            ];

            // Create the DocumentWrapper with base64 encoded blob
            DocumentWrapper doc = new DocumentWrapper();
            doc.contentVersionId = cv.Id;
            doc.fileName = cv.Title;
            doc.fileType = cv.FileType;
            doc.documentBlobBase64 = EncodingUtil.base64Encode(cv.VersionData);

            List<DocumentWrapper> docList = new List<DocumentWrapper>();
            docList.add(doc);
            response.setSuccessResponse(docList, 'Success');
            // Set success response fields
            response.isSuccess = true;
            response.statusCode = 200;
            response.message = 'Success';
            response.TotalRecords = 1;

        } catch (QueryException qe) {
            response.isSuccess = false;
            response.statusCode = 404;
            response.message = 'No document found for the provided Id';
        } catch (Exception e) {
            response.isSuccess = false;
            response.statusCode = 500;
            response.message = 'Error: ' + e.getMessage();
        }

        return response;
    }

    global class ResponseResults {
        global boolean isSuccess;
        global Integer statusCode;
        global String message;
        global String OnboardId;
        global String SR_Number;
        global String SalesBookingId;
        global List<Map<String, String>> partnersList;
    }

    global class ResponseWrapper {
        global List<DocumentWrapper> data;
        global boolean isSuccess;
        global Integer statusCode;
        global String message;
        global Integer TotalRecords;
        global Integer totalPages;
        global Integer limitToPage;
        global Integer pageNumber;
        global List<AgencyInfoWrapper> agencyDetails;
        global List<AgencyEmployeeWrapper> agencyEmployee;
        global List<AgencyBankInfoWrapper> agencyBankDetails;
        global List<AgencyDocumentWrapper> agencyDocuments;
        global List<AgentServiceRequestWrapper> serviceRequests;
        global List<AgencyOnbaordingWrapper> agentOnboardingDetails;
        public List<SimpleAgencyData> simpleAgencyData;

        public ResponseWrapper() {
            this.isSuccess = false;
            this.message = '';
            this.statusCode = 400;
            this.TotalRecords = 0;
            this.data = new List<DocumentWrapper>();
        }

        public void setSuccessResponse(Object data, String successMessage) {
            this.isSuccess = true;
            this.message = successMessage;
            this.statusCode = 200;

            if(data instanceof List<AgencyInfoWrapper>){
                this.agencyDetails = (List<AgencyInfoWrapper>) data;
                this.TotalRecords = this.agencyDetails.size();
            } else if(data instanceof List<AgencyEmployeeWrapper>){
                this.agencyEmployee = (List<AgencyEmployeeWrapper>) data;
                this.TotalRecords = this.agencyEmployee.size();
            } else if(data instanceof List<AgencyBankInfoWrapper>){
                this.agencyBankDetails = (List<AgencyBankInfoWrapper>) data;
                this.TotalRecords = this.agencyBankDetails.size();
            } else if(data instanceof List<AgencyDocumentWrapper>){
                this.agencyDocuments = (List<AgencyDocumentWrapper>) data;
                this.TotalRecords = this.agencyDocuments.size();
            } else if(data instanceof List<AgencyOnbaordingWrapper>){
                this.agentOnboardingDetails = (List<AgencyOnbaordingWrapper>) data;
                this.TotalRecords = this.agentOnboardingDetails.size();
            }else if(data instanceof List<DocumentWrapper>){
                this.data = (List<DocumentWrapper>) data;
                this.TotalRecords = this.data.size();
            }
        }

        public void setSuccessResponse(Object data, String successMessage, Integer pageNumber, Integer limitToPage, Integer totalPages, Integer totalRecords) {
            this.isSuccess = true;
            this.message = successMessage;
            this.statusCode = 200;
            this.pageNumber = pageNumber;
            this.limitToPage = limitToPage;
            this.totalPages = totalPages;
            this.TotalRecords = totalRecords;

            if(data instanceof List<AgentServiceRequestWrapper>){
                this.serviceRequests = (List<AgentServiceRequestWrapper>) data;
            } else if(data instanceof List<AgencyInfoWrapper>){
                this.agencyDetails = (List<AgencyInfoWrapper>) data;
            }
        }

        public void setSimpleSuccessResponse(List<SimpleAgencyData> simpleDataList, String successMessage, Integer totalRecords) {
            this.isSuccess = true;
            this.message = successMessage;
            this.statusCode = 200;
            this.TotalRecords = totalRecords;

        }

        public void setErrorResponse(Exception e) {
            this.isSuccess = false;
            this.message = 'Failure: ' + e.getMessage();
            this.statusCode = 400;
            this.TotalRecords = 0;
            this.data = null;
            Logger.createLog('EXCEPTION', null, e, null, null, 'Failure', null);
        }

        public String toJson() {
            Map<String, Object> responseMap = new Map<String, Object>();
            if(this.isSuccess != null) responseMap.put('isSuccess', this.isSuccess);
            if(this.message != null) responseMap.put('message', this.message);
            if(this.statusCode != null) responseMap.put('statusCode', this.statusCode);
            if(this.TotalRecords != null) responseMap.put('totalRecords', this.TotalRecords);
            if(this.pageNumber != null) responseMap.put('pageNumber', this.pageNumber);
            if(this.limitToPage != null) responseMap.put('limitToPage', this.limitToPage);
            if(this.totalPages != null) responseMap.put('totalPages', this.totalPages);
            if(this.agencyDetails != null) responseMap.put('agencyDetails', this.agencyDetails);
            if(this.agencyEmployee != null) responseMap.put('agencyEmployee', this.agencyEmployee);
            if(this.agencyBankDetails != null) responseMap.put('agencyBankDetails', this.agencyBankDetails);
            if(this.agencyDocuments != null) responseMap.put('agencyDocuments', this.agencyDocuments);
            if(this.serviceRequests != null) responseMap.put('serviceRequests', this.serviceRequests);
            if(this.agentOnboardingDetails != null) responseMap.put('agentOnboardingDetails', this.agentOnboardingDetails);
            if(this.data != null) responseMap.put('data', this.data);

            return JSON.serialize(responseMap);
        }
    }

    public class AgencyInfoWrapper {
        public String Agency_Id;
        public String Country_code;
        public String Agency_Name;
        public String Agency_Type;
        public String Agency_Sub_Type;
        public String Trade_License_Number;
        public String Type;
        public String Trade_License_Expiry;
        public String Company_Email;
        public String Phone;
        public String Address;
        public String Address_Line;
        public String Country;
        public String Broker_RERA_Registration_No;
        public String Broker_RERA_Registration_Exp_Date;
        public String TRN_No;
        public String Ownership;
        public String Emirates;
        public String Property_Consultant_Name;
        public String Company_Trade_License_Registration_Type;
        public String PO_Box;
        public Decimal No_of_Bookings;
        public Decimal Total_Price;
        public String Profile_Name;
        public Decimal Total_Commission;
        public String AgentOnboarding_Id;
        public DateTime Created_Date;
        public String Name;
        public String RequestType;
        public String Status;
    }

    public class AgencyBankInfoWrapper {
        public String Agency_Id;
        public String Bank_Account_No;
        public String Bank_Address;
        public String Bank_Name;
        public String Bank_Branch_Name;
        public String Beneficiary_Name;
        public String IBAN_Number;
        public String Swift_Code;
        public String Currency_Code;
        public String AgentOnboarding_Id;
        public DateTime Created_Date;
        public String Name;
        public String RequestType;
        public String Status;
        public String Trade_License_Number;
        public String Company_Email;
    }

    public class AgencyDocumentWrapper {
        public String Document_Id;
        public String Document_Name;
        public String Document_Type;
        public Integer Size_in_Bytes;
        public String Status;
        public String Sub_Type;
        public String Document_URL;
        public String Agency_Id;
        public String Agency_Name;
    }

    public class AgencyEmployeeWrapper {
        public String Agency_Id;
        public String Agency_EmpId;
        public String First_Name;
        public String Last_Name;
        public String EID_Number;
        public String EID_Expiry_Date;
        public String Passport_Number;
        public String Passport_Expiry_Date;
        public String Signatory_Mobile;
        public String Signatory_Email;
        public String Broker_RERA_Registration_No;
        public String Broker_RERA_Registration_Exp_Date;
        public String AgentOnboarding_Id;
        public DateTime Created_Date;
        public String Name;
        public String RequestType;
        public String Status;
        List<EmployeeDocumentsWrapper> EmpldocumentsList;
    }

    public class AgencyRegistrationWrapper {
        public String AgentOnboarding_Id;
        public String Name;
        public String RequestType;
        public String Status;
        public DateTime Created_Date;
        public String Agency_Id;
        public String Agency_Name;
        public String Trade_License_Number;
        public String Trade_License_Expiry;
        public String Company_Email;
        public String Phone;
        public String Address;
        public String Address_Line;
        public String Country;
        public String Company_RERA_Registration_No;
        public String Company_RERA_Registration_Exp_Date;
        public String TRN_No;
        public String First_Name;
        public String Last_Name;
        public String Designation;
        public String Nationality;
        public String EID_Number;
        public String EID_Expiry_Date;
        public String Passport;
        public String Passport_Exp_Date;
        public String Visa_No;
        public String Visa_Expiry;
    }

    public class EmployeeDocumentsWrapper {
        public String base64;
        public String fileName;
        public String documentType;
        public String recordId;
    }

    public class AgencyOnbaordingWrapper {
        public String Agency_Id;
        public String how_To_Know_Samana;// Added by Manju
        public String Agency_ManagerId; // Added by Manju
        public String Agency_EmpId;
        public String Registration_Number;
        public String Agency_Name;
        public String Agency_Type;
        public String Agency_Sub_Type;
        public String Trade_License_Number;
        public Date Trade_License_Expiry;
        public String Company_Trade_License_Registration_Type;
        public Date Company_RERA_Registration_Exp_Date;
        public String Company_RERA_Registration_No;
        public String Company_Phone;
        public String Company_Email;
        public String Address_Line1;
        public String Address_Line2;
        public String City;
        public String Country_Code;
        public String Country;
        public String PO_Box;
        public String haveTRN;
        public String TRN_Number;
        public String Property_Consultant;
        public String Ownership;
        public String Address;
        //Bank Fields
        public String Bank_Name;
        public String Bank_Account_No;
        public String Beneficiary_Name;
        public String IBAN_Number;
        public String Swift_Code;
        public String Currency_Code;
        public string noOfPartners;
        public String Bank_Branch_Name;
        public String Bank_Address;
        //Employee fields
        public String First_Name;
        public String Last_Name;
        public String Designation;
        public String Signatory_Mobile;
        public String Signatory_Email;
        public String Emirates_ID;
        public Date EID_Expiry_Date;
        public String Passport_Number;
        public Date Passport_Expiry_Date;
        public String Broker_RERA_Registration_No;
        public Date Broker_RERA_Registration_Exp_Date;
        public String Visa_No;
        public String Visa_Expiry;
        public String Nationality;
        public String National_ID;
        public Date National_ID_Expiry;
        public String RequestType; // Maps to RecordType_Name__c
        public String Status;      // Maps to Status__c
        public DateTime Created_Date; // Maps to CreatedDate
        public String Address_Line;
        public String Phone;
        public List<AttachmentWrapper> agencyAttachments;
        public List<AgencyDocumentWrapper> agencyDocuments;
        public List<AgencyEmployeeWrapper> employeeList;
        public List<AgencyPartnerWrapper> partnersList;
    }

    public class SimpleAgencyData {
        public String email;
        public String role;
        public String status;
        public String agencyId;
        public String agencyName;
        public List<String> DocumentsRequired;
        public String firstName;
        public String lastName;
    }

    public class InsertedPartners {
        public String id;
        public String email;
    }

    public class AttachmentWrapper {
        public String base64;
        public String fileName;
        public String documentType;
        public String recordId;
    }

    public class AgentServiceRequestWrapper {
        public String AgentOnboarding_Id;
        public String Company_Id;//Added by Debayan 26/08/2025
        public String Name;
        public String RequestType;
        public String Status;
        public DateTime Created_Date;
    }

    global class AgencyPartnerWrapper {
        public String AgentOnboarding_Id;
        public String First_Name;
        public String Last_Name;
        public String Nationality;
        public String Phone;
        public String Signatory_Email;
        public String Country_Code;
        public String Role;
        public String Passport_No;
        public Date Passport_Exp_Date;
        public String Emirates_ID;
        public Date EID_Expiry_Date;
        public String Broker_RERA_Registration_No;
        public Date Broker_RERA_Registration_Exp_Date;
        public String Designation;
        public String Visa_No;
        public Date Visa_Expiry;
        public String Passport;
        public String EID_Number;
        public String National_Id;
        public String National_Id_Expiry;
        public List<PartenersAttachmentWrapper> partnerDocuments;
    }

    global class PartenersAttachmentWrapper {
        public String base64;
        public String fileName;
        public String documentType;
        public String recordId;
    }
     global class DocumentWrapper {
        public String fileName;
        public String fileType;
        public Id contentVersionId;
        public String documentBlobBase64;
    }
}