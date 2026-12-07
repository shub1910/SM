@RestResource(urlMapping='/createLead/*')
global class LeadCreationExternalAPI {
    @HttpPost
    global static void LeadCreationAPIMethod() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        List<ResponseWrapper> responseList = new List<ResponseWrapper>();
        List<Lead> leadInsertList = new List<Lead>();

        try {
            List<RequestBodyData> requestDataList = (List<RequestBodyData>) JSON.deserialize(req.requestBody.toString(), List<RequestBodyData>.class);
            List<String> labelValues = System.Label.API_Callout_Limit.split('/');
            Integer maxAllowedLeads = labelValues.size() > 0 ? Integer.valueOf(labelValues[0]) : 20;
            Integer timeSpan = labelValues.size() > 1 ? Integer.valueOf(labelValues[1]) : 1;

            // Get leads created by the current user in the last 'timeSpan' minutes
            DateTime timeLimit = System.now().addMinutes(-timeSpan);
            List<Lead> webLeads = [SELECT Id FROM Lead WHERE CreatedById = :UserInfo.getUserId() AND CreatedDate >= :timeLimit LIMIT :maxAllowedLeads];

            Integer sumOfIncomingWithWebLeads = webLeads.size() + requestDataList.size();
            // If maximum leads have been created within the allowed time frame
            if (sumOfIncomingWithWebLeads > maxAllowedLeads) {
                responseList.add(new ResponseWrapper('Failure', 400, 'Maximum number of leads creation allowed is ' + maxAllowedLeads + ' per ' + timeSpan + ' minutes', ''));
            }

            Boolean sfIdMissingFlag = false;

            if (!requestDataList.isEmpty() && sumOfIncomingWithWebLeads <= maxAllowedLeads) {
                for (RequestBodyData bodyData : requestDataList) {
                    Lead newobj = new Lead();
                    ResponseWrapper resp;

                    String name = bodyData.firstName + bodyData.lastName + bodyData.middleName;
                    if (String.isNotBlank(name) || (String.isNotBlank(bodyData.email) && String.isNotBlank(bodyData.mobile))) {
                        Boolean validMobile = Pattern.matches('[1-9][0-9]{7,}', bodyData.mobile);
                        Boolean validEmail = Pattern.matches('^[\\w.-]+@[\\w.-]+\\.[a-zA-Z]{2,}$', bodyData.email);
                        
                        if (!validMobile || !validEmail) {
                            String msg = 'Invalid ';
                            if (!validMobile) msg += 'Mobile ';
                            if (!validEmail) msg += 'Email';
                            resp = new ResponseWrapper('Failure', 400, msg.trim(), '');
                            responseList.add(resp);
                            continue;
                        }

                        // Assign values to the Lead object
                        newobj.Firstname = bodyData.firstName;
                        newobj.Lastname = bodyData.lastName;
                        newobj.Middlename = bodyData.middleName;
                        newobj.Email = bodyData.email;
                        newobj.MobilePhone = bodyData.mobile;
                        newobj.Company = bodyData.companyName;
                        newobj.State = bodyData.stateProvince;
                        newobj.Description = bodyData.description;
                        newobj.Preferred_Language__c = bodyData.preferredLanguage;
                        newobj.Budget__c = bodyData.Budget;
                        newobj.Mobile_Country_Code__c = bodyData.mobileCountryCode;
                        newobj.Product_Requirements__c = bodyData.propertyRequirement;
                        newobj.Property_Stage__c = bodyData.PropertyStage;
                        newobj.Location_Constraints__c = bodyData.LocationConstraints;
                        newobj.LeadSource = bodyData.leadSource;
                        newobj.utm_campaign__c = bodyData.utm_campaign;
                        newobj.utm_source__c = bodyData.utm_source;
                        newobj.utm_medium__c = bodyData.utm_medium;
                        newobj.utm_content__c = bodyData.utm_content;
                        newobj.utm_term__c = bodyData.utm_term;
                        newobj.utm_device__c = bodyData.utm_device;
                        newobj.utm_network__c = bodyData.utm_network;
                        newobj.ch_campaign_id__c = bodyData.ch_campaign_id;
                        newobj.campaign_id__c = bodyData.campaign_id;
                        newobj.adgroup_id__c = bodyData.adgroup_id;
                        newobj.extension_id__c = bodyData.extension_id;
                        newobj.match_type__c = bodyData.match_type;
                        
                        if (!String.isBlank(bodyData.gclid)) {
    					newobj.g_click__c = bodyData.gclid.length() > 255 
       					? bodyData.gclid.substring(0, 255) 
       					: bodyData.gclid;
						}
                        newobj.g_keyword__c = bodyData.keyword;
                        newobj.ad_position__c = bodyData.ad_position;
                        newobj.activation_name__c = bodyData.activation_name;
                        newobj.Mkgt_URL__c = bodyData.mkgt_url;
                        newobj.Source_Unique_ID__c = bodyData.sourceUniqueId;
                        // --- Hardcoded configuration for Web API Leads ---pruthvi 21/10/2025
                        newobj.RecordTypeId = Schema.SObjectType.Lead.getRecordTypeInfosByName().get('Telesales Leads').getRecordTypeId();
                        newobj.Is_Web_to_Lead__c = true;
                        newobj.utm_ad_id__c = bodyData.utm_ad_id;
                        newobj.utm_adset__c = bodyData.utm_adset;
                        newobj.utm_adset_id__c = bodyData.utm_adset_id;
                        newobj.utm_country__c = bodyData.utm_country;
                        newobj.utm_language__c = bodyData.utm_language;
                        newobj.Interested_Property_Type__c = bodyData.InterestedPropertyType;
                        newobj.Property_Interested_In__c = bodyData.PropertyInterestedIn;
                        newobj.Purpose_to_Invest__c = bodyData.PurposetoInvest;
                        newobj.Buying_Period__c = bodyData.BuyingPeriod;
                        newobj.Residence_Status__c = bodyData.ResidenceStatus;
                        newobj.Preferred_Payment_Mode__c = bodyData.PreferredPaymentMode;
                        newobj.Interested_Project__c = bodyData.InterestedProject;


                        // Handle callback datetime
                        if (bodyData.CallBackDateTime != null && String.isNotBlank(bodyData.CallBackDateTime)) {
                            try {
                                newobj.Call_Back_Date_Time__c = DateTime.parse(bodyData.CallBackDateTime);
                            } catch (Exception e) {
                                System.debug('Error parsing CallBackDateTime: ' + e.getMessage());
                            }
                        }

                        // Add the lead to the list
                        leadInsertList.add(newobj);
                    } else {
                        if (!sfIdMissingFlag) {
                            String errorMessage = 'Name, Email or Mobile are mandatory fields for Lead Creation.';
                            resp = new ResponseWrapper('Failure', 400, errorMessage, '');
                            responseList.add(resp);
                            sfIdMissingFlag = true;
                        }
                    }
                }
            }

            // If there are valid leads to insert
            if (!leadInsertList.isEmpty()) {
                Database.SaveResult[] uResults = Database.insert(leadInsertList, false);

                // Handle the insert results
                for (Integer i = 0; i < uResults.size(); i++) {
                    if (uResults[i].isSuccess()) {
                        String resMessage = 'Lead Inserted Successfully.';
                        responseList.add(new ResponseWrapper('Success', 200, resMessage, leadInsertList[i].Id));
                    } else {
                        String resMessage = uResults[i].getErrors().toString();
                        responseList.add(new ResponseWrapper('Failure', 400, resMessage, uResults[i].getId()));
                    }
                }
            }

        } catch (Exception ex) {
            System.debug('ex >> ' + ex.getMessage());
            String resMessage = ex.getMessage();
            responseList.add(new ResponseWrapper('Failure', 400, resMessage, ''));
        } finally {
            System.debug('final responseList >> ' + responseList);
            res.addHeader('Content-Type', 'application/json');
            res.responseBody = Blob.valueOf(JSON.serialize(responseList));
        }
    }

    // Class to capture request data structure
    global class RequestBodyData {
        String salutation;
        String firstName;
        String middleName;
        String lastName;
        String fullNameInArabic;
        String birthdate;
        String gender;
        String maritalStatus;
        String mobileCountryCode;
        String mobile;
        String leadSource;
        String email;
        String preferredLanguage;
        String Budget;
        String propertyRequirement;
        String PropertyStage;
        String LocationConstraints;
        String stateProvince;
        String CallBackDateTime;
        String description;
        String companyName;
        String tradeLicenseNumber;
        String tradeLicenseExpiryDate;
        String emiratesId;
        String eidExpiryDate;
        String nationality;
        String passport;
        String passportExpiryDate;
        String passportIssuePlace;
        String utm_campaign;
        String utm_source;
        String utm_medium;
        String utm_content;
        String utm_term;
        String utm_device;
        String utm_network;
        String campaign_id;
        String ch_campaign_id;
        String adgroup_id;
        String extension_id;
        String match_type;
        String gclid;
        String keyword;
        String ad_position;
        String activation_name;
        String mkgt_url;
        String sourceUniqueId;
        String utm_ad_id;
        String utm_adset;
        String utm_adset_id;
        String utm_country;
        String utm_language;
		string iswebToLead;
        String InterestedPropertyType;
        String PropertyInterestedIn;
        String PurposetoInvest;
        String BuyingPeriod;
        String ResidenceStatus;
        String PreferredPaymentMode;
        String InterestedProject;
    }

    // Response wrapper to return result status
    global class ResponseWrapper {
        global String status;
        global Integer statusCode;
        global String message;
        global String SFID;

        global ResponseWrapper() {}

        global ResponseWrapper(String status, Integer statusCode, String message, String SFID) {
            this.status = status;
            this.statusCode = statusCode;
            this.Message = message;
            this.SFID = SFID;
        }
    }
}